local _,M=...
local R=M.read

M.file("pack",function()
  local db=MRFCharacter.pack or {targets={},keep={}}
  MRFCharacter.pack=db
  local view,inventory,filter,queued
  local classColors=ITEM_QUALITY_COLORS or {}
  local min=math.min

  local function money(copper)
    if not copper then return "Unknown" end
    return R(GetCoinTextureString,copper) or copper.."c"
  end

  local function meta(id,link)
    local name,canonical,quality,_,_,kind,subtype,stack,slot,icon,price,classID=
      R(C_Item and C_Item.GetItemInfo or GetItemInfo,link or id)
    return {id=id,name=name or ("Item #"..id),link=link or canonical,
      quality=quality,kind=kind,subtype=subtype,stack=stack,slot=slot,
      icon=icon,price=price,classID=classID,cached=name~=nil}
  end

  local function slotInfo(api,bag,slot)
    if api.GetContainerItemInfo then
      local info=api.GetContainerItemInfo(bag,slot)
      if info then
        return info.itemID,info.stackCount,info.hyperlink,info.iconFileID,
          info.isLocked,info.isBound,info.hasNoValue
      end
    elseif GetContainerItemInfo then
      local icon,count,locked,_,_,_,link,_,noValue,id,bound=GetContainerItemInfo(bag,slot)
      return id or (link and tonumber(link:match("item:(%d+)"))),count,link,icon,locked,bound,noValue
    end
  end

  function M.scanPack()
    local api=C_Container or {}
    local countSlots=api.GetContainerNumSlots or GetContainerNumSlots
    if not countSlots or not (api.GetContainerItemInfo or GetContainerItemInfo) then return end
    local data={items={},stacks={},slots=0,used=0,priced=0,uncached=0}
    local metadata={}
    for bag=0,4 do
      local count=countSlots(bag)
      local _,family=R(api.GetContainerNumFreeSlots or GetContainerNumFreeSlots,bag)
      if type(count)~="number" or (bag==0 and count<1) then return end
      data.slots=data.slots+count
      for slot=1,count do
        local id,n,link,icon,locked,bound,noValue=slotInfo(api,bag,slot)
        if id and n and n>0 then
          local key=link or id
          local info=metadata[key]
          if not info then info=meta(id,link); metadata[key]=info end
          data.used=data.used+1
          local entry=data.items[id]
          if not entry then
            entry={}
            for field,value in pairs(info) do entry[field]=value end
            entry.n,entry.value,entry.locations=0,0,{}
            data.items[id]=entry
            if not entry.cached then data.uncached=data.uncached+1 end
          end
          entry.icon=entry.icon or icon
          entry.n=entry.n+n
          entry.locations[#entry.locations+1]={bag=bag,slot=slot,count=n,locked=locked}
          local quest=R(api.GetContainerItemQuestInfo,bag,slot)
          local questID,active
          if not api.GetContainerItemQuestInfo and GetContainerItemQuestInfo then
            local _,idValue,activeValue=R(GetContainerItemQuestInfo,bag,slot)
            questID,active=idValue,activeValue
          end
          local questProtected=type(quest)=="table" and (quest.isQuestItem or quest.questID or quest.isActive) or questID or active
          entry.quest=entry.quest or questProtected
          entry.locked=entry.locked or locked
          if info.price and not noValue then
            local worth=info.price*n
            entry.value=entry.value+worth
            data.priced=data.priced+worth
          end
          if family==0 and link and locked==false and type(bound)=="boolean" and info.stack and info.stack>1 then
            local groupKey=link..tostring(bound)
            local group=data.stacks[groupKey] or {item=info,total=0,count=0,locations={}}
            data.stacks[groupKey]=group
            group.total=group.total+n
            group.count=group.count+1
            group.locations[#group.locations+1]=("Bag %d, slot %d (%d)"):format(bag,slot,n)
          end
        end
      end
    end
    return data
  end

  local function reload()
    inventory=R(M.scanPack)
  end

  local function name(entry)
    local q=classColors[entry.quality]
    local color=q and q.hex or ""
    if color:sub(1,2)~="|c" and color~="" then color="|c"..color end
    return M.icon(entry.icon)..color..entry.name..(color~="" and "|r" or "")
  end

  local function matches(entry)
    if not filter or filter=="" then return true end
    local number=filter:match("^#?(%d+)$")
    if number then return tonumber(number)==entry.id end
    local haystack=table.concat({entry.name,entry.kind or "",entry.subtype or ""}," "):lower()
    return not not haystack:find(filter,1,true)
  end

  local function locationText(entry)
    local text={}
    for _,slot in ipairs(entry.locations or {}) do
      text[#text+1]=("Bag %d, slot %d ×%d%s"):format(slot.bag,slot.slot,slot.count,slot.locked and " (locked)" or "")
    end
    return table.concat(text,"\n")
  end

  local function pick(entry)
    filter=tostring(entry.id)
    view.search:SetText(filter)
    view.search:ClearFocus()
    view.select(1)
  end

  local function toggleKeep(entry)
    db.keep[entry.id]=not db.keep[entry.id] or nil
  end

  local function carried()
    local rows={}
    for _,entry in pairs(inventory.items) do
      if matches(entry) then
        local kept=db.keep[entry.id] and "    •    Kept" or ""
        local loc=entry.locations[1]
        local note=(entry.subtype or entry.kind or "Item data pending")..("    •    Bag %d, slot %d"):format(loc.bag,loc.slot)..kept
        rows[#rows+1]={name(entry).." ×"..entry.n,note,function(mouse)
          if mouse=="RightButton" then toggleKeep(entry) else pick(entry) end
        end,locationText(entry).."\nRight-click to toggle Keep for vendor review.",entry.name,link=entry.link}
      end
    end
    table.sort(rows,function(a,b) return a[5]<b[5] end)
    return rows
  end

  local function tracked()
    local plans={}
    if M.active.goals and M.goals.collect then
      for _,r in ipairs(R(M.goals.collect) or {}) do
        if r.id and r.want>0 then plans[r.id]={want=r.want,note=r.note or "Fieldbook"} end
      end
    end
    if M.active.home and M.active.meter and M.deskStock then
      local stocks=R(M.deskStock,false) or {}
      for _,stock in ipairs(stocks) do
        local r=plans[stock.id]
        if not r or stock.qty>r.want then plans[stock.id]={want=stock.qty,note="Direct crafting and shopping"} end
      end
    end
    for id,n in pairs(db.targets) do
      local r=plans[id]
      if not r or n>r.want then plans[id]={want=n,note="Supply target"} end
    end
    return plans
  end

  M.packTargets=tracked

  function M.packGoalRemaining(id,target)
    local count=R(C_Item and C_Item.GetItemCount or GetItemCount,id,false)
    if type(count)=="number" then return math.max(0,target.want-count) end
  end

  function M.packShortages()
    local short,unknown={},0
    for id,target in pairs(tracked()) do
      local need=M.packGoalRemaining(id,target)
      if not need then unknown=unknown+1
      elseif need>0 then short[id]=need end
    end
    return short,unknown
  end

  local function materialRows(plans)
    local rows={}
    for id,target in pairs(plans) do
      local entry=inventory.items[id] or meta(id)
      if matches(entry) then
        local qty=entry.n or 0
        local need=math.max(0,target.want-qty)
        local note=need==0 and "Ready" or ("Short %d"):format(need)
        rows[#rows+1]={name(entry).."    •    "..qty.." / "..target.want,note.."    •    "..target.note,
          function(mouse)
            if mouse=="RightButton" and need>0 and M.active.meter then
              view.frame:Hide()
              M.routesOpen({[id]=need})
            else pick(entry) end
          end, target.note.."\n"..locationText(entry).."\nRight-click a shortage for saved farm suggestions when Meter is enabled.",need,
          link=entry.link,progress=min(1,qty/target.want)}
      end
    end
    table.sort(rows,function(a,b) if a[5]==b[5] then return a[1]<b[1] end return a[5]>b[5] end)
    return rows
  end

  local function vendorRows(plans)
    local rows,poorValue={},0
    for id,entry in pairs(inventory.items) do
      if entry.quality==0 and entry.value>0 and type(entry.classID)=="number" and entry.classID~=12
        and not entry.quest and not entry.locked and not db.keep[id] and not plans[id] and matches(entry) then
        poorValue=poorValue+entry.value
        rows[#rows+1]={name(entry).." ×"..entry.n.."    •    "..money(entry.value),
          "Vendor estimate    •    Right-click to keep",function(mouse)
            if mouse=="RightButton" then toggleKeep(entry) else pick(entry) end
          end,locationText(entry),entry.value,link=entry.link}
      end
    end
    table.sort(rows,function(a,b) if a[5]==b[5] then return a[1]<b[1] end return a[5]>b[5] end)
    return rows,poorValue
  end

  local function supplyRows(plans)
    local rows=materialRows(plans)
    local free,low=R(M.supplies)
    table.insert(rows,1,{M.icon(132760).."General bag space    •    "..(free or "?").." slots",
      "Lowest equipped durability    •    "..(low and low.."%" or "Unavailable"),
      function() view.select(5) end})
    if M.active.hunter and M.hunter and M.hunter.ammo and M.hunter.ammo.slot then
      local id,n,wrong=R(M.hunter.ammo.slot)
      if id then
        local ammo=inventory.items[id] or meta(id)
        table.insert(rows,2,{name(ammo).."    •    "..(n or "?").." ammo",
          wrong and "Check weapon compatibility" or "Current ammo slot",
          function() pick(ammo) end,nil,link=ammo.link})
      end
    end
    return rows
  end

  local function stackRows()
    local rows,total={},0
    for _,group in pairs(inventory.stacks) do
      local entry=group.item
      local free=group.count-math.ceil(group.total/entry.stack)
      if free>0 and matches(entry) then
        total=total+free
        rows[#rows+1]={name(entry).."    •    "..free.." possible slots",
          group.count.." stacks    •    "..group.total.." items    •    Max "..entry.stack,
          function() pick(entry) end,table.concat(group.locations,"\n"),free,link=entry.link}
      end
    end
    table.sort(rows,function(a,b) if a[5]==b[5] then return a[1]<b[1] end return a[5]>b[5] end)
    return rows,total
  end

  local function build(v)
    if not inventory then return {{"Bags unavailable","Open your bags or wait for loading, then refresh."}},"Bag Desk" end
    local rows,foot,title
    local summary=("%d / %d carried slots    •    %d uncached items"):format(inventory.used,inventory.slots,inventory.uncached)
    if v.tab==1 then
      rows=carried()
      foot="Search by name, category or ID. Click a row for its ID. Right-click to keep it."
    elseif v.tab==2 then
      rows=materialRows(tracked())
      foot="Uses visible Fieldbook and direct shopping targets. When sources overlap, the largest target per item is shown."
    elseif v.tab==3 then
      local value
      rows,value=vendorRows(tracked())
      title="Poor-quality review    •    "..money(value).." eligible    •    "..money(inventory.priced).." all priced"
      foot="Kept, tracked, locked and known quest items are excluded. Review each item before selling."
    elseif v.tab==4 then
      local plans={}
      for id,want in pairs(db.targets) do plans[id]={want=want,note="Supply target"} end
      rows=supplyRows(plans)
      foot="Enter item ID and quantity, then click Target. Use quantity 0 to remove. Targets are per character."
    else
      local free
      rows,free=stackRows()
      title=free.." possible slots from partial stacks    •    "..summary
      foot="Identical links and known binding, unlocked general bags only. Hover for slots."
    end
    if #rows==0 then rows[1]={"No matching items","Clear or change the search. Refresh after bag changes."} end
    return rows,title or summary,foot
  end

  local function cleanQuery(text)
    return text and text:gsub("[|%c]",""):lower():match("^%s*(.-)%s*$"):sub(1,60)
  end

  local function applySearch()
    filter=cleanQuery(view.search:GetText())
    view.search:ClearFocus()
    view.select(view.tab)
  end

  local function setTarget()
    local text=view.search:GetText() or ""
    local rawId,rawQty=text:match("^%s*#?(%d+)%s+(%d+)%s*$")
    local id,qty=tonumber(rawId),tonumber(rawQty)
    if not id or id<1 or id>99999999 or not qty or qty>100000 then
      M.say("Enter an item ID followed by a quantity. Use 0 to remove the target."); return
    end
    db.targets[id]=qty>0 and qty or nil
    filter=nil
    view.search:SetText("")
    view.search:ClearFocus()
    view.select(4)
  end

  function M.packOpen(tab,query)
    if not view then
      view=M.sheet("Pack","MRF   /   Bag Desk",{"Carried","Materials","Vendor","Supplies","Stacks"},build)
      M.btn(view.frame,464,80,128,"Supply Run",function() view.frame:Hide(); M.supplyRunOpen() end)
      view.search=M.entry(view.frame,276,489,128,60)
      view.search:SetScript("OnEnterPressed",applySearch)
      M.btn(view.frame,410,489,59,"Find",applySearch)
      M.btn(view.frame,475,489,56,"Target",setTarget)
      M.btn(view.frame,537,489,57,"Refresh",function() reload(); view.refresh() end)
      local events=CreateFrame("Frame")
      events:RegisterEvent("BAG_UPDATE_DELAYED")
      events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
      events:SetScript("OnEvent",function(_,event)
        if not view.frame:IsVisible() or queued then return end
        if event=="GET_ITEM_INFO_RECEIVED" and inventory and inventory.uncached==0 then return end
        if not (C_Timer and C_Timer.After) then return end
        queued=true
        C_Timer.After(.25,function()
          queued=false
          if view.frame:IsVisible() then reload(); view.refresh() end
        end)
      end)
    end
    view.search:SetText(query or "")
    filter=cleanQuery(query)
    reload()
    view.open(tab or 1)
  end
  M.actions.pack=M.packOpen
end)
