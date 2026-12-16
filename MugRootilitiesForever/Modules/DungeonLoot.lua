local _,M=...
local R=M.read
M.file("plan",function()
  local view,itemID,source,sourceMessage,resolvedLink,pendingSource
  local choices,choice={},1
  local compareKind,returnToTargets=1,nil
  local maxItemID=99999999

  local function provider()
    local journal=ForeverDungeonJournal_NS
    if type(journal)=="table" then return journal end
  end

  local function plain(text)
    if type(text)=="string" then
      local clean=text:gsub("[%c|]",""):match("^%s*(.-)%s*$")
      if clean~="" then return clean end
    end
  end

  local function resolveSource(id)
    if R(InCombatLockdown) then return nil,"Look up the dungeon source after combat." end
    local journal=provider()
    if not journal or type(journal.GetItemSource)~="function" then
      return nil,"Enable Forever Dungeon Journal for source lookup."
    end
    local ok,row=pcall(journal.GetItemSource,id)
    if not ok then return nil,"The journal could not look up this item." end
    if type(row)~="table" or (issecretvalue and issecretvalue(row)) then
      return nil,"No source was found in Forever Dungeon Journal."
    end
    local mode,zone,boss,quest,trash=R(function()
      return row.mode,row.dungeonName,row.bossName,row.questName,row.trash
    end)
    zone=plain(zone)
    if not zone then return nil,"No dungeon name was available from the journal." end
    local name,detail
    if mode=="bosses" then
      name=plain(boss)
      detail=(trash and "Trash" or "Boss").."    •    "..(name or "See journal")
    elseif mode=="quests" then
      name=plain(quest)
      detail="Quest    •    "..(name or "See journal")
    else detail="See the journal for source details." end
    return {zone=zone,detail=detail,named=name~=nil,drop=mode=="bosses" and name or nil}
  end

  function M.openDungeonItemSource(id)
    if R(InCombatLockdown) then M.say("Open the dungeon item source after combat."); return false end
    local journal=provider()
    if not (journal and type(journal.OpenItemSource)=="function") then
      M.say("Enable Forever Dungeon Journal to open this source."); return false
    end
    if R(journal.OpenItemSource,id)==true then return true end
    M.say("This item could not be opened in Forever Dungeon Journal.")
    return false
  end

  local function wish()
    local hub=MRFCharacter.hub
    return itemID and hub and hub.wishes and hub.wishes[itemID]
  end

  local function sharedDrops(journal,id,add)
    if not (journal.SHARED_LOOT_IDS and journal.SHARED_LOOT_IDS[id] and journal.SHARED_BY_BOSS and journal.DB) then return end
    for zone in pairs(journal.SHARED_BY_BOSS) do
      local dungeon=journal.DB[zone]
      if dungeon and not R(journal.IsDungeonLocked,zone) then
        for index,boss in ipairs(dungeon.bosses or {}) do
          if type(boss)=="table" and not boss.childOf and not R(journal.RPGBossHidden,zone,boss) then
            local list=R(journal.GetBossSharedLoot,zone,boss)
            if type(list)=="table" then
              for _,item in ipairs(list) do
                if type(item)=="table" and item[1]==id then add(zone,boss.name,index); break end
              end
            end
          end
        end
      end
    end
  end

  local function lookup()
    choices,choice={},1
    source,sourceMessage=resolveSource(itemID)
    if source then choices[1]=source end
    local journal=provider()
    if not journal or R(InCombatLockdown) then return end
    local seen,alternates={},{}
    if source and source.drop then seen[source.zone.."\n"..source.drop]=true end
    local function add(zone,name,index)
      zone,name=plain(zone),plain(name)
      if not zone or not name then return end
      local key=zone.."\n"..name
      if seen[key] then return end
      seen[key]=true
      alternates[#alternates+1]={zone=zone,detail="Drop    •    "..name,named=true,
        alternate=true,bossIndex=type(index)=="number" and index>=1 and index%1==0 and index or nil}
    end
    local drops=R(journal.ItemDropSources,itemID)
    for _,row in ipairs(type(drops)=="table" and drops or {}) do
      if type(row)=="table" and not (issecretvalue and issecretvalue(row)) then
        add(R(function() return row.dungeon,row.boss,row.index end))
      end
    end
    R(sharedDrops,journal,itemID,add)
    table.sort(alternates,function(a,b)
      if a.zone~=b.zone then return a.zone<b.zone end
      return a.detail<b.detail
    end)
    for _,candidate in ipairs(alternates) do choices[#choices+1]=candidate end
    local saved=wish()
    if M.active.home and saved and saved.provider=="Dungeon Journal" then
      for i,candidate in ipairs(choices) do
        if candidate.zone==saved.zone and candidate.detail==saved.detail then choice=i; break end
      end
    end
    source=choices[choice]
  end

  local function openAlternate(journal)
    if not (journal and source and source.bossIndex and not R(InCombatLockdown)) then return false end
    local frame=ForeverDungeonJournalFrame
    if not frame or type(journal.OpenSearchResult)~="function" then return false end
    if not R(frame.IsShown,frame) then
      if type(journal.ToggleJournal)=="function" then R(journal.ToggleJournal)
      else R(frame.Show,frame) end
    end
    if not R(frame.IsShown,frame) then return false end
    return R(function()
      journal.OpenSearchResult{kind="item",mode="bosses",itemID=itemID,dungeonName=source.zone,bossIndex=source.bossIndex}
      return true
    end)==true
  end

  local function saveAction(saved)
    if not itemID or not M.active.home then return end
    if not saved then return "Save to Wishlist" end
    if not source then return end
    if saved.provider~="Dungeon Journal" then return "Attach source" end
    if source.named and (saved.zone~=source.zone or saved.detail~=source.detail) then return "Update source" end
  end

  local function render()
    local title,info,estimate,changes="Choose an item","","",""
    resolvedLink=nil
    if itemID then
      local itemName,link,_,_,_,_,_,_,_,icon=R(C_Item and C_Item.GetItemInfo or GetItemInfo,itemID)
      resolvedLink=link
      title=M.icon(icon or 134400)..(itemName or ("Item #"..itemID))
      info=source and (source.zone.."    •    "..source.detail) or sourceMessage
      if R(InCombatLockdown) then estimate="Compare gear after combat."
      elseif not link then estimate="Waiting for the item to load."
      else
        local c=MRFCharacter
        local priority=c.gearAuto and M.talentPriority(M.scanTalents()) or c.gearPriority
        local comparison,reason=M.rewardComparison(itemID,link,priority,compareKind)
        if comparison then
          estimate=("Leveling %+.1f    •    PvP %+.1f    •    Replaces %s"):format(comparison.a,comparison.b,comparison.replaces)
          changes=comparison.changes~="" and comparison.changes or "No scored stat change."
          if compareKind==2 then changes="PvP slot choice    •    "..changes end
        else estimate=reason end
      end
    end
    local saved=wish()
    local action=saveAction(saved)
    view.title:SetText(title)
    local target=itemID and M.dungeonTarget(itemID)
    view.title:SetWidth(target and 405 or 565)
    view.hover:SetWidth(target and 405 or 562)
    view.priority:SetShown(target~=nil)
    view.priority:SetText(target and target.dungeonPriority and "Clear priority" or "Mark priority")
    view.source:SetText(info)
    view.source:SetWidth(#choices>1 and 414 or 562)
    view.sources:SetShown(#choices>1)
    view.sources:SetText(("Source %d/%d"):format(choice,#choices))
    view.estimate:SetText(estimate or "")
    view.changes:SetText(changes)
    local status="Stat estimates use your equipped gear and class priorities."
    if action=="Update source" then
      status="Saved source: "..(saved.zone or "Unknown dungeon").."    •    "..(saved.detail or "See journal")
    elseif saved then
      if not source then status="Your saved Wishlist entry is still available."
      elseif saved.provider=="Dungeon Journal" and not source.named then status="Keeping your saved source. The journal did not return a boss or quest name."
      else status="In your Wishlist." end
    end
    view.status:SetText(status)
    view.save:SetText(action or "Save to Wishlist")
    view.save:SetEnabled(action~=nil)
    view.wishlist:SetEnabled(not not M.active.home)
    local journal=provider()
    local canOpen=source and journal and not R(InCombatLockdown) and
      (source.alternate and source.bossIndex and ForeverDungeonJournalFrame and type(journal.OpenSearchResult)=="function"
        or not source.alternate and type(journal.OpenItemSource)=="function")
    view.journal:SetEnabled(not not canOpen)
  end

  local function choose()
    local text=view.input:GetText() or ""
    local id=M.itemInputID(text)
    if not id or id<1 or id>maxItemID then
      itemID,source,sourceMessage,pendingSource=nil,nil,nil,nil
      choices,choice={},1
      render()
      M.say("Enter one item ID or paste a WoW item link.")
      return
    end
    itemID=id
    pendingSource=R(InCombatLockdown)
    lookup()
    view.input:ClearFocus()
    R(C_Item and C_Item.RequestLoadItemDataByID,id)
    render()
  end

  function M.dungeonLootOpen(input,kind,onReturn)
    compareKind,returnToTargets=kind or 1,onReturn
    if not view then
      local f=M.panel("DungeonLoot","Dungeon loot review",344)
      view={frame=f}
      M.btn(f,331,13,126,"Loot targets",function()
        f:Hide()
        if returnToTargets then returnToTargets() else M.dungeonTargetsOpen() end
      end)
      M.flat(f,22,57,560):SetText("Item ID or item link")
      view.input=M.entry(f,22,78,405,512)
      view.input:SetScript("OnEnterPressed",choose)
      M.btn(f,440,78,147,"Review item",choose)
      view.title=M.flat(f,22,124,565,"GameFontNormalLarge")
      view.priority=M.btn(f,440,120,147,"Mark priority",function()
        if itemID then M.toggleDungeonPriority(itemID); render() end
      end)
      view.source=M.label(f,22,158,562,"")
      if view.source.SetMaxLines then view.source:SetMaxLines(2) end
      view.sources=M.btn(f,440,153,147,"Source",function()
        if #choices<2 then return end
        choice=choice%#choices+1
        source=choices[choice]
        render()
      end)
      view.estimate=M.flat(f,22,205,565)
      view.changes=M.flat(f,22,228,565,"GameFontHighlightSmall")
      view.status=M.label(f,22,268,565,"","GameFontHighlightSmall")
      if view.status.SetMaxLines then view.status:SetMaxLines(2) end
      view.save=M.btn(f,22,303,135,"Save to Wishlist",function()
        if saveAction(wish()) and M.addWish(itemID,source and source.detail,source and source.zone,
          source and "Dungeon Journal") then render() end
      end)
      view.journal=M.btn(f,168,303,135,"Open source",function()
        if not itemID then return end
        if source and source.alternate then
          if openAlternate(provider()) then f:Hide()
          else M.say("This drop could not be opened in Forever Dungeon Journal.") end
        elseif M.openDungeonItemSource(itemID) then f:Hide() end
      end)
      view.wishlist=M.btn(f,314,303,130,"Wishlist",function() f:Hide(); M.hubOpen(5) end)
      M.btn(f,455,303,132,"Dungeon prep",function() f:Hide(); M.fieldGuide(3) end)
      local hover=CreateFrame("Frame",nil,f)
      view.hover=hover
      hover:SetPoint("TOPLEFT",22,-119)
      hover:SetSize(562,30)
      hover:EnableMouse(true)
      hover:SetScript("OnEnter",function()
        if not resolvedLink then return end
        GameTooltip:SetOwner(hover,"ANCHOR_RIGHT")
        GameTooltip:SetHyperlink(resolvedLink)
        GameTooltip:Show()
      end)
      hover:SetScript("OnLeave",function() GameTooltip:Hide() end)
      local events=CreateFrame("Frame")
      events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
      events:RegisterEvent("PLAYER_REGEN_ENABLED")
      events:RegisterEvent("PLAYER_REGEN_DISABLED")
      events:SetScript("OnEvent",function(_,event,id)
        if not f:IsVisible() or not itemID then return end
        if event=="PLAYER_REGEN_ENABLED" and pendingSource then
          pendingSource=nil
          lookup()
        end
        if event~="GET_ITEM_INFO_RECEIVED" or id==itemID then render() end
      end)
    end
    view.frame:Show()
    if input then view.input:SetText(tostring(input)); choose() else render() end
  end
end)
