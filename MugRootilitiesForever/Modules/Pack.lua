local _,M=...
local R=M.read

M.file("pack",function()
  local db=MRFCharacter.pack or {targets={},keep={}}
  MRFCharacter.pack=db
  local view,inventory,filter,queued,bagFilter
  local marker,markedButton,markedLocation,markerUntil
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
          entry.locations[#entry.locations+1]={bag=bag,slot=slot,count=n,locked=locked,link=link}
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

  local function pick(entry,tab)
    filter=tostring(entry.id)
    view.search:SetText(filter)
    view.search:ClearFocus()
    if tab==6 then bagFilter=nil end
    view.select(tab or 1)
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
          if mouse=="RightButton" then toggleKeep(entry)
          elseif R(IsShiftKeyDown) then pick(entry,6)
          else pick(entry) end
        end,locationText(entry).."\nShift-click for locations. Right-click to toggle Keep.",entry.name,link=entry.link}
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
        local prefix=M.shoppingPriority(id) and "|cffffd477[Priority]|r    " or ""
        rows[#rows+1]={prefix..name(entry).."    •    "..qty.." / "..target.want,note.."    •    "..target.note,
          function(mouse)
            if mouse~="RightButton" and R(IsShiftKeyDown) then M.toggleShoppingPriority(id)
            elseif mouse=="RightButton" and need>0 and M.active.meter then
              view.frame:Hide()
              M.routesOpen({[id]=need})
            else pick(entry) end
          end, target.note.."\n"..locationText(entry)..
            "\nShift-click to toggle priority. Right-click a shortage for saved farm suggestions.",need,
          link=entry.link,progress=min(1,qty/target.want)}
      end
    end
    table.sort(rows,function(a,b) if a[5]==b[5] then return a[1]<b[1] end return a[5]>b[5] end)
    return rows
  end

  local function priorityRows(plans)
    local items,shortages,rows={},{},{}
    local short,check,ready,untracked=0,0,0,0
    for id in pairs(M.shoppingPriorities()) do
      local entry=inventory and inventory.items[id] or meta(id)
      if matches(entry) then
        local target=plans[id]
        local need=target and M.packGoalRemaining(id,target)
        local rank,note
        if not target then
          rank,note=4,"No supply target"
          untracked=untracked+1
        elseif need==nil then
          rank,note=2,"Bag count unavailable"
          check=check+1
        elseif need==0 then
          rank,note=3,"Goal met in bags"
          ready=ready+1
        else
          rank,note=1,("Short %d of %d"):format(need,target.want)
          short=short+1
          shortages[id]=need
        end
        items[#items+1]={id=id,entry=entry,need=need,rank=rank,note=note,target=target}
      end
    end
    local transfers={}
    if next(shortages) and M.active.home and M.transferPlan then
      for _,plan in ipairs(M.transferPlan(shortages)) do transfers[plan.id]=plan end
    end
    table.sort(items,function(a,b)
      if a.rank~=b.rank then return a.rank<b.rank end
      if a.entry.name~=b.entry.name then return a.entry.name<b.entry.name end
      return a.id<b.id
    end)
    for _,item in ipairs(items) do
      local entry,note=item.entry,item.note
      local transfer=transfers[item.id]
      local available=transfer and transfer.want-transfer.left or 0
      if available>0 then note=note.."    •    "..available.." recorded in bank or on alts" end
      if item.target then note=note.."    •    "..item.target.note end
      local tip=note
      if available>0 then tip=tip.."\n"..table.concat(transfer.lines,"\n") end
      local toFarm=transfer and transfer.left or shortages[item.id]
      rows[#rows+1]={name(entry),note,function(mouse)
        if mouse~="RightButton" and R(IsShiftKeyDown) then M.toggleShoppingPriority(item.id)
        elseif mouse=="RightButton" and toFarm and toFarm>0 and M.active.meter and M.routesOpen then
          view.frame:Hide()
          M.routesOpen({[item.id]=toFarm})
        else pick(entry,6) end
      end,tip.."\nClick for bag locations. Shift-click to remove priority. Right-click for farm suggestions.",
        link=entry.link,progress=item.need and (1-item.need/item.target.want) or nil}
    end
    if #rows==0 then
      rows[1]={"No matching priorities","Shift-click a Materials or Supplies goal to prioritize it."}
    end
    if M.active.home and M.centerOpen then
      rows[#rows+1]={"Priority transfers","Group recorded bank and alt stock into a pick list.",function()
        view.frame:Hide()
        M.centerOpen(4,"priority",function() reload(); view.resume() end)
      end}
    end
    local title=("%d short    •    %d to check    •    %d ready    •    %d without a target"):format(
      short,check,ready,untracked)
    return rows,title,"Bank and alt counts are saved snapshots. Shift-click an item to remove its priority."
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

  local function coordinates(loc)
    return loc.bag==0 and ("Backpack, slot %d"):format(loc.slot) or ("Bag %d, slot %d"):format(loc.bag,loc.slot)
  end

  local function buttonMatches(button,loc)
    if not button or not R(button.IsVisible,button) then return false end
    local slot,bag=R(button.GetSlotAndBagID,button)
    if type(slot)~="number" or type(bag)~="number" then
      bag=R(button.GetBagID,button) or R(function() return button.BagID end)
      slot=R(function() return button.SlotID end) or R(button.GetID,button)
    end
    return bag==loc.bag and slot==loc.slot
  end

  local function nativeSlot(frame,loc)
    if not frame or not R(frame.IsVisible,frame) then return end
    if type(frame.Items)=="table" then
      for _,button in ipairs(frame.Items) do
        if buttonMatches(button,loc) then return button end
      end
    elseif type(frame.EnumerateValidItems)=="function" then
      for _,button in frame:EnumerateValidItems() do
        if buttonMatches(button,loc) then return button end
      end
    end
  end

  local function bagButton(loc)
    local elv=ElvUI_ContainerFrame
    local bag=elv and elv.Bags and elv.Bags[loc.bag]
    local button=bag and bag[loc.slot]
    if buttonMatches(button,loc) then return button end
    button=nativeSlot(ContainerFrameCombinedBags,loc)
    if button then return button end
    local frames=ContainerFrameContainer and ContainerFrameContainer.ContainerFrames or {}
    for _,frame in ipairs(frames) do
      button=nativeSlot(frame,loc)
      if button then return button end
    end
  end

  local function locate(entry,loc)
    if R(InCombatLockdown) then M.say("Locate items after combat."); return end
    if marker then marker:Hide() end
    local button=bagButton(loc)
    if not button then R(OpenAllBags); button=bagButton(loc) end
    local id,_,link=R(slotInfo,C_Container or {},loc.bag,loc.slot)
    if id~=entry.id or (loc.link and loc.link~=link) then
      M.say("That slot changed. Check the refreshed locations.")
      reload()
      return
    end
    if not button then M.say(coordinates(loc)..". Open this bag to find the item."); return end
    if not marker then
      marker=M.itemOutline("MRFBagItemMarker")
      marker:SetScript("OnUpdate",function()
        if GetTime()>=markerUntil or not buttonMatches(markedButton,markedLocation) then marker:Hide() end
      end)
    end
    markedButton,markedLocation,markerUntil=button,loc,GetTime()+8
    marker:ClearAllPoints()
    marker:SetAllPoints(button)
    marker:Show()
    view.frame:Hide()
    M.say(coordinates(loc)..".")
  end

  local function locationRows()
    local bagName=bagFilter==0 and "Backpack" or bagFilter and ("Bag "..bagFilter) or "All bags"
    local rows={{"Bag filter    •    "..bagName,"Click to cycle; right-click to reverse.",function(mouse)
      local step=mouse=="RightButton" and -1 or 1
      local nextBag=((bagFilter or -1)+1+step)%6-1
      bagFilter=nextBag>=0 and nextBag or nil
      view.page=1
    end}}
    local slots={}
    for _,entry in pairs(inventory.items) do
      if matches(entry) then
        for _,loc in ipairs(entry.locations) do
          if bagFilter==nil or bagFilter==loc.bag then slots[#slots+1]={item=entry,location=loc} end
        end
      end
    end
    table.sort(slots,function(a,b)
      local x,y=a.location,b.location
      if x.bag==y.bag then return x.slot<y.slot end
      return x.bag<y.bag
    end)
    for _,row in ipairs(slots) do
      local entry,loc=row.item,row.location
      local note=coordinates(loc)..(loc.locked and "    •    Locked" or "")
      rows[#rows+1]={name(entry).." ×"..loc.count,note,function(mouse)
        if mouse~="RightButton" then locate(entry,loc) end
      end,"Click to highlight the slot in your bags.",link=loc.link or entry.link}
    end
    if #rows==1 then rows[2]={"No matching slots","Change the search or choose a different bag."} end
    return rows
  end

  local function build(v)
    local priority=v.tab==7
    local errands=priority and M.active.home and M.errandsOpen
    v.errands:SetShown(not not errands)
    v.supplyRun:SetShown(not errands)
    if priority then return priorityRows(tracked()) end
    if not inventory then return {{"Bags unavailable","Open your bags or wait for loading, then refresh."}},"Bag Desk" end
    local rows,foot,title
    local summary=("%d / %d carried slots    •    %d uncached items"):format(inventory.used,inventory.slots,inventory.uncached)
    if v.tab==1 then
      rows=carried()
      foot="Search name, category or ID. Shift-click for locations. Right-click to keep an item."
    elseif v.tab==2 then
      rows=materialRows(tracked())
      foot="Shift-click to prioritize. Uses the largest tracked target per item."
    elseif v.tab==3 then
      local value
      rows,value=vendorRows(tracked())
      title="Poor-quality review    •    "..money(value).." eligible    •    "..money(inventory.priced).." all priced"
      foot="Kept, tracked, locked and known quest items are excluded. Review each item before selling."
    elseif v.tab==4 then
      local plans={}
      for id,want in pairs(db.targets) do plans[id]={want=want,note="Supply target"} end
      rows=supplyRows(plans)
      foot="Enter item ID and quantity, then click Target. Use 0 to remove. Shift-click for priority."
    elseif v.tab==6 then
      rows=locationRows()
      foot="Click a stack to highlight it in your bags. Search by name, category or ID."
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
      view=M.sheet("Pack","MRF   /   Bag Desk",{"Carried","Materials","Vendor","Supplies","Stacks","Locations","Priorities"},build)
      view.supplyRun=M.btn(view.frame,464,80,128,"Supply Run",function() view.frame:Hide(); M.supplyRunOpen() end)
      view.errands=M.btn(view.frame,464,80,128,"Priority errands",function() view.frame:Hide(); M.errandsOpen(3,true) end)
      view.search=M.entry(view.frame,276,489,128,60)
      view.search:SetScript("OnEnterPressed",applySearch)
      M.btn(view.frame,410,489,59,"Find",applySearch)
      M.btn(view.frame,475,489,56,"Target",setTarget)
      M.btn(view.frame,537,489,57,"Refresh",function() reload(); view.refresh() end)
      local events=CreateFrame("Frame")
      events:RegisterEvent("BAG_UPDATE_DELAYED")
      events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
      events:SetScript("OnEvent",function(_,event,id)
        if event=="BAG_UPDATE_DELAYED" and marker then marker:Hide() end
        if not view.frame:IsVisible() or queued then return end
        if event=="GET_ITEM_INFO_RECEIVED" then
          if view.tab==7 then
            if not M.shoppingPriority(id) then return end
          elseif inventory and inventory.uncached==0 then return end
        end
        if not (C_Timer and C_Timer.After) then reload(); view.refresh(); return end
        queued=true
        C_Timer.After(.25,function()
          queued=false
          if view.frame:IsVisible() then reload(); view.refresh() end
        end)
      end)
    end
    view.search:SetText(query or "")
    if tab==6 then bagFilter=nil end
    filter=cleanQuery(query)
    reload()
    view.open(tab or 1)
  end
  M.actions.pack=M.packOpen
end)
