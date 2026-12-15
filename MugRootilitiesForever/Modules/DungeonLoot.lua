local _,M=...
local R=M.read
M.file("plan",function()
  local view,itemID,source,sourceMessage,resolvedLink,pendingSource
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
    local detail
    if mode=="bosses" then detail=(trash and "Trash" or "Boss").."    •    "..(plain(boss) or "See journal")
    elseif mode=="quests" then detail="Quest    •    "..(plain(quest) or "See journal")
    else detail="See the journal for source details." end
    return {zone=zone,detail=detail}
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

  local function canSave(saved)
    return itemID and M.active.home and (not saved or source and saved.provider~="Dungeon Journal")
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
    view.title:SetText(title)
    view.source:SetText(info)
    view.estimate:SetText(estimate or "")
    view.changes:SetText(changes)
    view.status:SetText(saved and "In your Wishlist." or "Stat estimates use your equipped gear and class priorities.")
    view.save:SetText(saved and source and saved.provider~="Dungeon Journal" and "Attach source" or "Save to Wishlist")
    view.save:SetEnabled(not not canSave(saved))
    view.wishlist:SetEnabled(not not M.active.home)
    local journal=provider()
    view.journal:SetEnabled(source~=nil and journal~=nil and type(journal.OpenItemSource)=="function")
  end

  local function choose()
    local text=view.input:GetText() or ""
    local id=M.itemInputID(text)
    if not id or id<1 or id>maxItemID then
      itemID,source,sourceMessage,pendingSource=nil,nil,nil,nil
      render()
      M.say("Enter one item ID or paste a WoW item link.")
      return
    end
    itemID=id
    pendingSource=R(InCombatLockdown)
    source,sourceMessage=resolveSource(id)
    view.input:ClearFocus()
    R(C_Item and C_Item.RequestLoadItemDataByID,id)
    render()
  end

  function M.dungeonLootOpen(input,kind,onReturn)
    compareKind,returnToTargets=kind or 1,onReturn
    if not view then
      local f=M.panel("DungeonLoot","Dungeon loot review",344)
      view={frame=f}
      M.btn(f,443,13,126,"Loot targets",function()
        f:Hide()
        if returnToTargets then returnToTargets() else M.dungeonTargetsOpen() end
      end)
      M.flat(f,22,57,560):SetText("Item ID or item link")
      view.input=M.entry(f,22,78,405,512)
      view.input:SetScript("OnEnterPressed",choose)
      M.btn(f,440,78,147,"Review item",choose)
      view.title=M.flat(f,22,124,565,"GameFontNormalLarge")
      view.source=M.label(f,22,158,562,"")
      view.estimate=M.flat(f,22,205,565)
      view.changes=M.flat(f,22,228,565,"GameFontHighlightSmall")
      view.status=M.flat(f,22,268,565,"GameFontHighlightSmall")
      view.save=M.btn(f,22,303,135,"Save to Wishlist",function()
        if canSave(wish()) and M.addWish(itemID,source and source.detail,source and source.zone,
          source and "Dungeon Journal") then render() end
      end)
      view.journal=M.btn(f,168,303,135,"Open source",function()
        if itemID and M.openDungeonItemSource(itemID) then f:Hide() end
      end)
      view.wishlist=M.btn(f,314,303,130,"Wishlist",function() f:Hide(); M.hubOpen(5) end)
      M.btn(f,455,303,132,"Dungeon prep",function() f:Hide(); M.fieldGuide(3) end)
      local hover=CreateFrame("Frame",nil,f)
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
      events:SetScript("OnEvent",function(_,event,id)
        if not f:IsVisible() or not itemID then return end
        if event=="PLAYER_REGEN_ENABLED" and pendingSource then
          pendingSource=nil
          source,sourceMessage=resolveSource(itemID)
        end
        if event=="PLAYER_REGEN_ENABLED" or id==itemID then render() end
      end)
    end
    view.frame:Show()
    if input then view.input:SetText(tostring(input)); choose() else render() end
  end
end)
