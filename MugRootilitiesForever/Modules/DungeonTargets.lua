local _,M=...
local R=M.read
M.file("plan",function()
  local view,chosen,chosenSource,pickupID,scheduling
  local db=MRFCharacter
  local historyLimit=50
  local orders={"By status","Leveling","PvP score"}
  local countKeys={"known","unknown","owned","completed"}

  function M.dungeonTarget(id)
    local hub=M.active.home and db.hub
    local wish=hub and hub.wishes and hub.wishes[id]
    if wish and wish.provider=="Dungeon Journal" and type(wish.zone)=="string" then return wish end
  end

  function M.toggleDungeonPriority(id)
    local wish=M.dungeonTarget(id)
    if wish then wish.dungeonPriority=not wish.dungeonPriority or nil end
  end

  function M.recordDungeonPickup(id,quantity,where,link)
    local wish=M.dungeonTarget(id)
    if not wish then return end
    db.dungeonPickupHistory=db.dungeonPickupHistory or {}
    local list=db.dungeonPickupHistory
    table.insert(list,1,{id=id,quantity=quantity,where=where,source=wish.zone,sourceDetail=wish.detail,link=link,
      priority=wish.dungeonPriority and not wish.done or nil,
      when=R(date,"%Y-%m-%d %H:%M") or "Recent"})
    if #list>historyLimit then table.remove(list) end
    if view and view.frame:IsVisible() and view.tab==4 and (not pickupID or pickupID==id) then view.refresh() end
    return true
  end

  local function instance()
    local name,kind=R(GetInstanceInfo)
    if kind=="party" or kind=="raid" then return name end
  end

  local function zoneLabel(zone)
    local journal=ForeverDungeonJournal_NS
    local name=type(journal)=="table" and R(journal.LocalizeDungeonName,zone)
    return type(name)=="string" and name~="" and name or zone
  end

  local function targets(current)
    local list,groups={},{}
    local hub=M.active.home and db.hub
    local wishes=hub and hub.wishes or {}
    local equipped={}
    for slot=1,19 do
      local id=R(GetInventoryItemID,"player",slot)
      if id then equipped[id]=true end
    end
    local count=C_Item and C_Item.GetItemCount or GetItemCount
    for id in pairs(wishes) do
      local wish=M.dungeonTarget(id)
      if wish then
        local n=R(count,id,false)
        local worn=equipped[id]
        local owned=worn or type(n)=="number" and n>0
        local state=worn and "Equipped" or owned and ("Owned ×"..n) or type(n)=="number" and "Needed" or "Count unavailable"
        local rank=owned and 3 or type(n)=="number" and 1 or 2
        if wish.done then state,rank="Complete",4 end
        local zone=wish.zone
        local group=groups[zone]
        if not group then
          group={name=zoneLabel(zone),known=0,unknown=0,owned=0,completed=0}
          groups[zone]=group
        end
        local countKey=countKeys[rank]
        group[countKey]=group[countKey]+1
        list[#list+1]={id=id,wish=wish,rank=rank,state=state,group=group,
          here=current and (current==zone or current==group.name)}
      end
    end
    return list,groups
  end

  function M.dungeonReadiness()
    local current=instance()
    local list=targets(current)
    local known,unknown,owned,done,priority=0,0,0,0,0
    for _,entry in ipairs(list) do
      if not current or entry.here then
        if entry.wish.dungeonPriority and entry.rank<3 then priority=priority+1 end
        if entry.rank==1 then known=known+1
        elseif entry.rank==2 then unknown=unknown+1
        elseif entry.rank==3 then owned=owned+1
        else done=done+1 end
      end
    end
    return current,known,unknown,owned,done,priority
  end

  local function itemData(entry)
    local name,link,_,_,_,_,_,_,_,icon=R(C_Item and C_Item.GetItemInfo or GetItemInfo,entry.id)
    entry.name,entry.link,entry.icon=name or ("Item #"..entry.id),link,icon
  end

  function M.dungeonPriorityPreview(limit)
    local current=instance()
    local preview,total={},0
    if not current or not M.active.home then return preview,total end
    local list=targets(current)
    for _,entry in ipairs(list) do
      if entry.here and entry.wish.dungeonPriority and entry.rank<3 then
        total=total+1
        itemData(entry)
        preview[#preview+1]=entry
      end
    end
    table.sort(preview,function(a,b)
      if a.rank~=b.rank then return a.rank<b.rank end
      if a.name~=b.name then return a.name<b.name end
      return a.id<b.id
    end)
    for i=#preview,limit+1,-1 do preview[i]=nil end
    return preview,total
  end

  local function evaluate(entry,priority,kind)
    if not entry.link then entry.reason="Waiting for item data"; return end
    local comparison,reason=M.rewardComparison(entry.id,entry.link,priority,kind)
    entry.score=comparison and comparison.rank
    entry.reason=comparison and ("Replaces "..comparison.replaces) or reason
  end

  local function countText(group)
    return ("%d needed    •    %d to check    •    %d owned    •    %d complete"):format(
      group.known,group.unknown,group.owned,group.completed)
  end

  local function groupRows(groups,all,priority,kind)
    if priority then
      for _,entry in ipairs(all) do
        if entry.rank==1 then
          itemData(entry)
          evaluate(entry,priority,kind)
          local group=entry.group
          if entry.score==nil then group.unscored=(group.unscored or 0)+1
          elseif entry.score>0 then
            group.upgrades=(group.upgrades or 0)+1
            local best=group.best
            if not best or entry.score>best.score or entry.score==best.score and entry.id<best.id then
              group.best=entry
            end
          end
        end
      end
    end
    local keys={}
    for zone in pairs(groups) do keys[#keys+1]=zone end
    table.sort(keys,function(a,b)
      local x,y=groups[a],groups[b]
      if priority then
        local bestA,bestB=x.best and x.best.score or 0,y.best and y.best.score or 0
        if bestA~=bestB then return bestA>bestB end
        if x.upgrades~=y.upgrades then return (x.upgrades or 0)>(y.upgrades or 0) end
        if x.known~=y.known then return x.known>y.known end
      end
      if x.name==y.name then return a<b end
      return x.name<y.name
    end)
    local rows={}
    for _,zone in ipairs(keys) do
      local group=groups[zone]
      local title=M.icon(134939)..group.name
      local counts=countText(group)
      local note,tooltip=counts,counts
      if priority then
        note=("%d positive    •    %d unscored    •    %d to check"):format(
          group.upgrades or 0,group.unscored or 0,group.unknown)
        tooltip=note.."\n"..counts
        if group.best then
          title=title..("    |cff90d470%+.1f|r"):format(group.best.score)
          tooltip=tooltip.."\nBest target: "..group.best.name.."    •    "..group.best.reason
        end
      end
      rows[#rows+1]={title,note,function() chosen=zone; view.select(2) end,tooltip}
    end
    return rows
  end

  local function sources(all)
    local byZone,ordered={},{}
    local selected
    for _,entry in ipairs(all) do
      local zone=entry.wish.zone
      local detail=entry.wish.detail
      if type(detail)~="string" or detail=="" then detail="Journal source" end
      byZone[zone]=byZone[zone] or {}
      local group=byZone[zone][detail]
      if not group then
        group={zone=zone,name=entry.group.name,detail=detail,here=entry.here,known=0,unknown=0,owned=0,completed=0}
        byZone[zone][detail]=group
        ordered[#ordered+1]=group
        if chosenSource and chosenSource.zone==zone and chosenSource.detail==detail then selected=group end
      end
      local countKey=countKeys[entry.rank]
      group[countKey]=group[countKey]+1
      entry.source=group
    end
    return ordered,selected
  end

  local function sourceRows(groups)
    table.sort(groups,function(a,b)
      if a.here~=b.here then return not not a.here end
      if a.name~=b.name then return a.name<b.name end
      if a.detail~=b.detail then return a.detail<b.detail end
      return a.zone<b.zone
    end)
    local rows={}
    for _,group in ipairs(groups) do
      local title=M.icon(134939)..group.name.."    •    "..group.detail
      if group.here then title="|cff90d470Here|r    "..title end
      rows[#rows+1]={title,countText(group),function()
        chosenSource={zone=group.zone,detail=group.detail}
        view.select(6)
      end,title.."\n"..countText(group),progress=group.completed/(group.known+group.unknown+group.owned+group.completed)}
    end
    if #rows==0 then rows[1]={"No dungeon sources saved","Attach a journal source to an item in Dungeon Loot Review."} end
    return rows,"Saved dungeon sources","Current instance first. Click a source to see its needed, owned and completed targets."
  end

  local function review(id,kind)
    view.frame:Hide()
    M.dungeonLootOpen(id,kind,view.resume)
  end

  local function historyRows()
    local rows,quantity={},0
    for _,record in ipairs(db.dungeonPickupHistory or {}) do
      if not pickupID or record.id==pickupID then
        local name,link,_,_,_,_,_,_,_,icon=R(C_Item and C_Item.GetItemInfo or GetItemInfo,record.id)
        local source=record.source..(record.sourceDetail and ("    •    "..record.sourceDetail) or "")
        local location=record.when.."    •    Received in "..record.where
        local mark=record.priority and "|cffffd477★|r  " or ""
        if record.priority then location=location.."    •    Priority at pickup" end
        rows[#rows+1]={M.icon(icon)..mark..(name or ("Item #"..record.id)).."    +"..record.quantity,location,function(mouse)
          if mouse=="RightButton" then pickupID=record.id; view.select(4)
          else review(record.id) end
        end,location.."\nWishlist source at pickup    •    "..source,link=record.link or link}
        quantity=quantity+record.quantity
      end
    end
    local recordLabel=#rows==1 and "1 record" or (#rows.." records")
    local title="Dungeon target pickup history    •    "..recordLabel
    if pickupID then
      local name=R(C_Item and C_Item.GetItemInfo or GetItemInfo,pickupID) or ("Item #"..pickupID)
      title=("%s    •    %d received in %s"):format(name,quantity,recordLabel)
    end
    if #rows==0 then
      rows[1]={pickupID and "No retained pickups for this item" or "No recorded target pickups",
        "Loot Receipt records personal pickups for saved dungeon targets."}
    end
    return rows,title,"Right-click to filter by item. Records cover the last 50 tracked pickups."
  end

  local function build(v)
    local rows={}
    if v.tab==4 then
      v.mode:SetText("All pickups")
      v.mode:SetShown(pickupID~=nil)
      v.order:Hide()
      return historyRows()
    end
    local current=instance()
    local all,groups=targets(current)
    v.mode:SetText(db.dungeonTargetsOwned and "Hide owned" or "Show owned")
    if chosen and not groups[chosen] then chosen=nil end
    local selectedSource
    if v.tab==6 then
      local sourceList
      sourceList,selectedSource=sources(all)
      if not selectedSource then
        chosenSource=nil
        v.mode:Hide()
        v.order:Hide()
        if M.active.home then return sourceRows(sourceList) end
      end
    end
    local priorityTab=v.tab==7
    local canOrder=M.active.home and (v.tab<4 or selectedSource~=nil or priorityTab)
    v.mode:SetShown(not not (canOrder and v.tab~=6 and (v.tab~=2 or chosen~=nil)))
    v.order:SetShown(not not canOrder)
    local order=canOrder and db.dungeonTargetOrder or 1
    local kind=order==2 and 1 or order==3 and 2 or nil
    v.order:SetText(orders[order] or orders[1])
    if not M.active.home then
      return {{"Enable Dashboard for Wishlist targets","Use Review loot to inspect an individual item."}},
        "Dungeon targets"
    end
    local blocked=kind and R(InCombatLockdown)
    local priority
    if kind and not blocked then
      priority=db.gearAuto and M.talentPriority(M.scanTalents()) or db.gearPriority
    end
    local sortNote=blocked and "    •    Scores resume after combat" or priority and ("    •    "..priority.." estimate") or ""
    if v.tab==2 and not chosen then
      rows=groupRows(groups,all,priority,kind)
      if #rows==0 then rows[1]={"No dungeon sources saved","Review an item and save it to Wishlist with its journal source."} end
      local hint=priority and "Ranked by best needed item. Hover for the item and slot. Click for all saved targets."
        or "Click a dungeon to see its saved targets."
      return rows,"Choose a dungeon"..sortNote,hint
    end
    if v.tab==2 then
      rows[1]={"Choose another dungeon",groups[chosen].name,function() chosen=nil; v.select(2) end}
    end
    if selectedSource then
      rows[1]={"All dungeon sources",selectedSource.name.."    •    "..selectedSource.detail,function()
        chosenSource=nil
        v.select(6)
      end}
    end
    local first=#rows
    local filtered={}
    for _,entry in ipairs(all) do
      local scope=v.tab==3 or v.tab==2 and entry.wish.zone==chosen or v.tab==1 and entry.here
        or priorityTab and entry.wish.dungeonPriority
      local visible=entry.wish.done and v.tab==5
        or not entry.wish.done and scope and (entry.rank<3 or db.dungeonTargetsOwned)
      if visible or (selectedSource and entry.source==selectedSource) then
        itemData(entry)
        if priority then evaluate(entry,priority,kind) end
        filtered[#filtered+1]=entry
      end
    end
    table.sort(filtered,function(a,b)
      if priorityTab then
        if (not not a.here)~=(not not b.here) then return not not a.here end
        if a.rank~=b.rank then return a.rank<b.rank end
      end
      if selectedSource and (a.rank==4)~=(b.rank==4) then return a.rank~=4 end
      if a.score~=b.score then
        if a.score==nil then return false end
        if b.score==nil then return true end
        return a.score>b.score
      end
      if a.rank~=b.rank then return a.rank<b.rank end
      if a.name~=b.name then return a.name<b.name end
      return a.id<b.id
    end)
    for _,entry in ipairs(filtered) do
      local detail=entry.state.."    •    "..entry.group.name.."    •    "..(entry.wish.detail or "Journal source")
      local mark=entry.wish.dungeonPriority and "|cffffd477★|r  " or ""
      local title=M.icon(entry.icon)..mark..entry.name
      if entry.score then
        local color=entry.score>0 and "|cff90d470" or entry.score<0 and "|cffffa07a" or "|cffffffff"
        title=title..("    %s%+.1f|r"):format(color,entry.score)
      elseif priority then title=title.."    •    "..(entry.reason or "Score unavailable") end
      local tooltip=detail..(entry.reason and ("\n"..entry.reason) or "")
      rows[#rows+1]={title,detail,function(mouse)
        if mouse=="RightButton" then
          if M.openDungeonItemSource(entry.id) then v.frame:Hide() end
        elseif R(IsAltKeyDown) then M.toggleDungeonPriority(entry.id)
        elseif R(IsShiftKeyDown) then entry.wish.done=not entry.wish.done or nil
        else review(entry.id,kind) end
      end,tooltip.."\nAlt-click to toggle priority. Shift-click to complete or reopen.",link=entry.link}
    end
    if #rows==first then
      if v.tab==1 and not current then
        rows[#rows+1]={"Outside a dungeon","Choose a dungeon to check its loot targets.",function() v.select(2) end}
      elseif v.tab==5 then
        rows[#rows+1]={"No completed targets","Shift-click a loot target to mark it complete."}
      elseif priorityTab then
        rows[#rows+1]={"No priority targets shown","Alt-click a saved target to prioritize it. Show owned to include carried gear."}
      elseif not next(groups) then
        rows[#rows+1]={"No dungeon sources saved","Review an item and save it to Wishlist with its journal source."}
      else rows[#rows+1]={"No matching targets","Choose Show owned or select a different dungeon."} end
    end
    local title=v.tab==1 and (current or "Current dungeon") or v.tab==2 and groups[chosen].name
      or v.tab==5 and "Completed targets" or priorityTab and "Priority dungeon targets"
      or selectedSource and selectedSource.name or "All dungeon targets"
    return rows,title.."    •    "..#filtered.." shown"..sortNote,
      "Click to review. Alt-click for priority. Shift-click to complete. Right-click for the source."
  end

  function M.dungeonTargetsOpen(tab,item)
    if not view then
      view=M.sheet("DungeonTargets","Dungeon loot targets",{"Current dungeon","Choose dungeon","All targets","Pickups","Completed","By source","Priority"},build)
      view.mode=M.btn(view.frame,276,489,76,"Open only",function()
        if view.tab==4 then pickupID=nil
        else db.dungeonTargetsOwned=not db.dungeonTargetsOwned or nil end
        view.page=1
        view.refresh()
      end)
      view.order=M.btn(view.frame,355,489,76,orders[1],function()
        db.dungeonTargetOrder=((db.dungeonTargetOrder or 1)%#orders)+1
        view.page=1
        view.refresh()
      end)
      M.btn(view.frame,434,489,76,"Review loot",function() review() end)
      M.btn(view.frame,513,489,77,"Dungeon prep",function() view.frame:Hide(); M.fieldGuide(3) end)
      local events=CreateFrame("Frame")
      for _,event in ipairs({"BAG_UPDATE_DELAYED","PLAYER_EQUIPMENT_CHANGED","ZONE_CHANGED_NEW_AREA","PLAYER_ENTERING_WORLD","GET_ITEM_INFO_RECEIVED",
        "PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_TALENT_UPDATE"}) do
        events:RegisterEvent(event)
      end
      events:SetScript("OnEvent",function(_,event,id)
        if event=="GET_ITEM_INFO_RECEIVED" and view.tab~=4 and not M.dungeonTarget(id) then return end
        if event=="GET_ITEM_INFO_RECEIVED" and view.tab==4 and pickupID and id~=pickupID then return end
        if not view.frame:IsVisible() or scheduling then return end
        if not (C_Timer and C_Timer.After) then view.refresh(); return end
        scheduling=true
        C_Timer.After(0,function()
          scheduling=false
          if view.frame:IsVisible() then view.refresh() end
        end)
      end)
    end
    chosen,chosenSource,pickupID=nil,nil,item
    view.open(tab or (instance() and 1 or 2))
  end
end)
