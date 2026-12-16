-- Optional reverse lookup. Never persist provider data or scan during combat.
local _,M=...
M.file("meter",function()
  local R=M.read
  local index,ids,nextIndex,ticker,view,focus,matchName
  local itemID,sourceCreature,returnToItem,sourcePage
  local sourceFilter=1
  local sourceFilters={"All sources","Observed","QuestieDB"}
  local spotLimit=180
  local mapSpots={}
  local draft,draftMap,slot={},nil,nil
  local plannedStops={}
  local nearest=true

  local function clearDraft()
    draft,draftMap,slot={},nil,nil
  end

  local function toggleStop(spot)
    for i,selected in ipairs(draft) do
      if selected.key==spot.key then
        table.remove(draft,i)
        if #draft==0 then draftMap=nil end
        return
      end
    end
    if draftMap and draftMap~=spot.map then
      M.say("Choose farm spots on one map for this batch.")
    elseif #draft>=12 then
      M.say("Choose up to 12 farm spots for this batch.")
    else
      draft[#draft+1]=spot
      draftMap=spot.map
    end
  end

  local function itineraryPoints()
    if not nearest or #draft<2 then return draft end
    local map=R(C_Map and C_Map.GetBestMapForUnit,"player")
    local point=map==draftMap and R(C_Map.GetPlayerMapPosition,map,"player")
    local x,y=R(function() return point:GetXY() end)
    local stops,points={},{}
    for i,spot in ipairs(draft) do stops[i]={r=spot} end
    for i,stop in ipairs(M.nearestStops(stops,map,x,y)) do points[i]=stop.r end
    return points
  end

  local function spotKey(id,map,x,y)
    return ("%d/%d/%d/%d"):format(id,map,math.min(19,math.floor(x*20)),math.min(19,math.floor(y*20)))
  end

  -- Share the meter's confirmed receipt path. Each cell keeps its first receipt point.
  function M.recordItemSpot(run,id,map,x,y,n,zone)
    if type(map)~="number" or map<1 then return end
    run.itemSpots=run.itemSpots or {}
    local key=spotKey(id,map,x,y)
    local spot=run.itemSpots[key]
    if not spot then
      local count=run.itemSpotCount or 0
      if count>=spotLimit then run.itemSpotsCapped=true; return end
      spot={id=id,map=map,x=x,y=y,zone=zone,n=0}
      run.itemSpots[key]=spot
      run.itemSpotCount=count+1
    end
    spot.n=spot.n+n
  end
  local function state()
    if ticker then return ("Indexing   %d%%"):format(math.floor((nextIndex-1)*100/#ids)) end
    return index and "QuestieDB ready" or "Local history"
  end
  local function stop()
    if ticker then ticker:Cancel(); ticker=nil end
    ids=nil
  end
  local function start()
    if ticker or index then stop(); index=nil; view.refresh(); return end
    local item=LibQuestieDB and LibQuestieDB.Item
    if not item or not item.npcDrops or R(InCombatLockdown) then
      M.say("Build outside combat with QuestieDB loaded."); return
    end
    ids=R(item.GetAllIds)
    if type(ids)~="table" or #ids==0 then M.say("QuestieDB item list unavailable."); return end
    nextIndex,index=1,{}
    ticker=C_Timer.NewTicker(.05,function()
      if not ids or R(InCombatLockdown) then return end
      local limit=math.min(nextIndex+99,#ids)
      local startMs=R(debugprofilestop)
      while nextIndex<=limit do
        local id=ids[nextIndex]
        for _,mob in ipairs(R(item.npcDrops,id) or {}) do
          if type(mob)=="number" then
            index[mob]=index[mob] or {}
            index[mob][id]=true
          end
        end
        nextIndex=nextIndex+1
        if startMs and debugprofilestop()-startMs>1.5 then break end
      end
      if nextIndex>#ids then stop() end
      if view.frame:IsShown() and (not ticker or nextIndex%500<100) then view.refresh() end
    end)
    view.refresh()
  end
  local function itemLabel(id)
    local name,_,_,_,_,_,_,_,_,tex,price=R(C_Item and C_Item.GetItemInfo or GetItemInfo,id)
    name=name or R(LibQuestieDB and LibQuestieDB.Item and LibQuestieDB.Item.name,id)
    return M.icon(tex)..(name or "Item #"..id),price
  end
  local function track(id)
    local F=M.goals
    if not M.active.goals or not F.db then M.say("Enable Fieldbook to track drops."); return end
    if not F.db.goals[id] then F.db.goals[id]=1; F.refresh() end
    M.say("Fieldbook goal   •   "..itemLabel(id))
  end
  local function zoneList(zones)
    local result={}
    for zone in pairs(zones) do result[#result+1]=zone end
    table.sort(result)
    return result
  end

  local function itemSources(v,mobs)
    if not itemID then
      return {{"Find creature drop sources","Enter an item ID or paste an item link."}},"Item drop sources"
    end
    local library=LibQuestieDB
    local available=library and library.Item and type(library.Item.npcDrops)=="function"
    local combat=R(InCombatLockdown)
    local possible=available and not combat and R(library.Item.npcDrops,itemID)
    local sources={}
    for _,id in ipairs(type(possible)=="table" and possible or {}) do
      if type(id)=="number" and id>0 and id%1==0 then sources[id]=true end
    end
    for id,mob in pairs(mobs) do if mob.drops[itemID] and not sources[id] then sources[id]=false end end
    local rows={}
    for id,inDatabase in pairs(sources) do
      local mob=mobs[id]
      local quantity=mob and mob.drops[itemID]
      if sourceFilter==1 or (sourceFilter==2 and quantity) or (sourceFilter==3 and inDatabase) then
        local name=mob and mob.name
        if not name or name:match("^NPC #") then
          name=R(library and library.Npc and library.Npc.name,id) or name or ("NPC #"..id)
        end
        local note=quantity and ("Observed ×"..quantity..(inDatabase and "    •    QuestieDB" or "")) or "QuestieDB possible drop"
        local areas=quantity and zoneList(mob.sourceZones) or {}
        if #areas>0 then note=note.."    •    "..table.concat(areas,", ") end
        rows[#rows+1]={M.icon(132155)..name,note,function()
          sourceCreature={id=id,possible=inDatabase,item=itemID}
          sourcePage=v.page
          focus,matchName=id,name
          v.select(2)
        end,note.."\nNPC #"..id.."    •    Click to inspect this creature's drops.",quantity or 0,id}
      end
    end
    table.sort(rows,function(a,b)
      if a[5]~=b[5] then return a[5]>b[5] end
      if a[1]~=b[1] then return a[1]<b[1] end
      return a[6]<b[6]
    end)
    local count=#rows
    if count==0 then rows[1]={"No matching creature sources","Try another item or switch the evidence filter."} end
    local foot="Observed quantities are personal receipts. QuestieDB entries show possible drops."
    if not available then foot="QuestieDB is unavailable. Showing locally recorded receipts."
    elseif combat then foot="QuestieDB lookups resume after combat. Showing locally recorded receipts."
    elseif type(possible)~="table" then foot="QuestieDB returned no usable source list. Showing locally recorded receipts." end
    return rows,itemLabel(itemID).."    •    "..count.." creature sources",foot
  end

  local function spots(v)
    mapSpots={}
    if not itemID then
      return {{"Find recorded farm spots","Enter an item ID or paste an item link."}},"Farm spots"
    end
    local groups,limited={},0
    local db=MRFCharacter.meter
    local function collect(run)
      if not run then return end
      if run.itemSpotsCapped then limited=limited+1 end
      for key,record in pairs(run.itemSpots or {}) do
        if record.id==itemID then
          local spot=groups[key]
          if not spot then
            spot={map=record.map,x=record.x,y=record.y,zone=record.zone,n=0,runs=0,layer="F",key=key}
            groups[key]=spot
            mapSpots[#mapSpots+1]={r=spot}
          end
          spot.n=spot.n+record.n
          spot.runs=spot.runs+1
        end
      end
    end
    collect(db.pending)
    for _,run in ipairs(db.saved) do collect(run) end
    local here=R(C_Map and C_Map.GetBestMapForUnit,"player")
    table.sort(mapSpots,function(a,b)
      local x,y=a.r,b.r
      if (x.map==here)~=(y.map==here) then return x.map==here end
      if x.n~=y.n then return x.n>y.n end
      return x.key<y.key
    end)
    local rows={}
    local label=itemLabel(itemID)
    for _,entry in ipairs(mapSpots) do
      local spot=entry.r
      local coordinates=("%.1f, %.1f"):format(spot.x*100,spot.y*100)
      spot.name=spot.zone.." farm spot ("..coordinates..")"
      spot.detail=("%d attributed units    •    %d sessions"):format(spot.n,spot.runs)
      local mark=""
      for _,chosen in ipairs(draft) do if chosen.key==spot.key then mark="|cff9ad873Selected|r    "; break end end
      rows[#rows+1]={M.icon(132155)..mark..spot.zone.."    •    "..coordinates,spot.detail,function(mouse)
        if mouse=="RightButton" and M.active.travel then toggleStop(spot)
        elseif mouse=="LeftButton" then
          if M.active.travel and R(IsAltKeyDown) then M.itinerarySave(spot)
          else M.navigateStop(spot) end
        end
      end,spot.detail.."\nClick for directions. Right-click to select for Farm trip. Alt-click to save one spot."}
    end
    v.spotMap:SetEnabled(#rows>0)
    if #rows==0 then rows[1]={"No recorded spots for this item","Record an attributable pickup with Session Meter and a readable map position."} end
    local foot=limited>0 and ("%d sessions reached the location limit. Counts reflect retained spots."):format(limited)
      or "Pins show recorded player positions. Right-click spots to select them for Farm trip."
    local count=#mapSpots
    return rows,label.."    •    "..count..(count==1 and " recorded spot" or " recorded spots"),foot
  end

  local function farmTrip(v)
    v.orderStops:SetEnabled(#draft>1 and not not M.active.travel)
    v.orderStops:SetText(nearest and "Nearest first" or "Selection order")
    v.addStops:SetEnabled(false)
    v.batchMap:SetEnabled(false)
    plannedStops={}
    if not M.active.travel then
      return {{"Enable Guide & Travel","This module provides your saved itineraries."}},"Farm trip"
    end
    if #draft==0 then
      return {{"Choose farm spots","Right-click spots on one map to select a batch.",function() v.select(6) end}},"Farm trip"
    end
    local points=itineraryPoints()
    plannedStops=points
    v.batchMap:SetEnabled(true)
    local previews=M.itineraryPreviews(points)
    if not slot then
      for i,entry in ipairs(previews) do if entry.active then slot=i; break end end
    end
    local rows={{"Back to farm spots","Click to edit the batch. Right-click to clear the selection.",function(mouse)
      if mouse=="RightButton" then clearDraft() end
      v.select(6)
    end}}
    for i,preview in ipairs(previews) do
      local title=(i==slot and "|cff9ad873Selected|r    " or "")..preview.name
      local note=("%d / %d used    •    %d fit    •    %d already saved    •    %d left over"):format(
        preview.used,preview.limit,preview.added,preview.existing,preview.pending)
      rows[#rows+1]={title,note,function() slot=i end}
    end
    local plan=previews[slot]
    v.addStops:SetEnabled(plan~=nil and (plan.added+plan.existing)>0)
    for i,spot in ipairs(points) do
      rows[#rows+1]={i..".    "..spot.name,spot.detail}
    end
    return rows,itemLabel(itemID).."    •    "..#points.." selected",
      "Choose an itinerary, review the stop order, then click Save batch."
  end

  local function build(v)
    local byItem=v.tab>=5
    local planning=v.tab==7
    v.orderStops:SetShown(planning)
    v.addStops:SetShown(planning)
    v.batchMap:SetShown(planning)
    v.index:SetShown(not byItem)
    v.target:SetShown(not byItem)
    v.meter:SetShown(not byItem)
    v.input:SetShown(byItem and not planning)
    v.find:SetShown(byItem and not planning)
    v.sourceFilter:SetShown(v.tab==5)
    v.sourceFilter:SetText(sourceFilters[sourceFilter])
    v.spotMap:SetShown(v.tab==6)
    v.spotMap:SetEnabled(false)
    v.returnButton:SetShown(not not ((v.tab>=2 and v.tab<=4 and sourceCreature) or (byItem and returnToItem)))
    v.returnButton:SetText(byItem and "Return to item" or "Back to sources")
    if planning then return farmTrip(v) end
    if v.tab==6 then return spots(v) end
    if byItem and not itemID then return itemSources(v,{}) end
    local mobs={}
    local function scan(s)
      if not s then return end
      for _,r in pairs(s.mobs) do
        local row=mobs[r.id] or {name=r.name,id=r.id,kills=0,drops={},zones={},sourceZones={}}
        mobs[r.id]=row
        row.kills=row.kills+r.n
        row.zones[r.zone]=true
        if not r.name:match("^NPC #") then row.name=r.name end
        if byItem then
          local n=r.drops[itemID]
          if n and n>0 then
            row.drops[itemID]=(row.drops[itemID] or 0)+n
            if r.zone then row.sourceZones[r.zone]=true end
          end
        else
          for id,n in pairs(r.drops) do row.drops[id]=(row.drops[id] or 0)+n end
        end
      end
    end
    local db=MRFCharacter.meter
    if db then
      scan(db.pending)
      for _,s in ipairs(db.saved) do scan(s) end
    end
    if byItem then return itemSources(v,mobs) end
    local list={}
    local top=state()
    v.index:SetText(ticker and "Cancel scan" or index and "Free index" or "Build index")
    if v.tab==1 then
      for _,mob in pairs(mobs) do
        list[#list+1]={M.icon(132155)..mob.name.."   •   "..mob.kills.." group kills",table.concat(zoneList(mob.zones),", "),
          function() sourceCreature=nil; focus,matchName=mob.id,mob.name; v.select(2) end,nil,mob.kills}
      end
      top=top.."    •    "..#list.." creatures in current and saved runs"
    elseif focus then
      local mob=mobs[focus] or {kills=0,drops={}}
      local possible=index and index[focus] or {}
      local knownItem=sourceCreature and sourceCreature.id==focus and sourceCreature.possible and sourceCreature.item
      top=top.."   •   "..(matchName or "NPC #"..focus).."   •   "..mob.kills.." group kills"
      local function row(id,n)
        local label,price=itemLabel(id)
        local evidence=n and ("Observed ×"..n) or "QuestieDB only"
        if n and (possible[id] or knownItem==id) then evidence=evidence.."   •   QuestieDB" end
        local vendor=price and price>0 and ("   •   "..price.." copper each") or ""
        if n and mob.kills>0 then evidence=evidence..("   •   %.2f units/kill"):format(n/mob.kills) end
        local goal=M.active.goals and M.goals.db and M.goals.db.goals[id]
        list[#list+1]={label..(goal and "   |cff9bdb73Tracked|r" or ""),evidence..vendor,
          function() track(id) end,nil,n or 0}
      end
      if v.tab~=3 then for id,n in pairs(mob.drops) do row(id,n) end end
      if v.tab~=4 then
        for id in pairs(possible) do if v.tab==3 or not mob.drops[id] then row(id,mob.drops[id]) end end
        if knownItem and not possible[knownItem] and (v.tab==3 or not mob.drops[knownItem]) then
          row(knownItem,mob.drops[knownItem])
        end
      end
    else top=top.."    •    Target a creature or choose one in History." end
    table.sort(list,function(a,b) if a[5]==b[5] then return a[1]<b[1] end return a[5]>b[5] end)
    if #list==0 then list[1]={"No matching records",v.tab==1 and "Start the meter to collect local history." or "Build the optional QuestieDB index to look up possible drops."} end
    return list,top,"Click an item to track it. Quantities are receipts, not drop chances. Index lasts until reload."
  end
  local function selectTarget()
    local guid=R(UnitGUID,"target")
    local id=type(guid)=="string" and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
    if not id then M.say("Select a creature with a visible ID."); return end
    sourceCreature=nil
    focus,matchName=id,R(UnitName,"target")
    view.select(2)
  end
  local function findItem()
    local id=M.itemInputID(view.input:GetText() or "")
    if not id or id<1 or id>99999999 then
      M.say("Enter one item ID or paste a WoW item link.")
      return
    end
    if id~=itemID then clearDraft() end
    itemID,sourceCreature=id,nil
    view.input:SetText(tostring(id))
    view.input:ClearFocus()
    R(C_Item and C_Item.RequestLoadItemDataByID,id)
    view.select(view.tab==6 and 6 or 5)
  end

  local function ensureView()
    if view then return end
    view=M.sheet("Drops","MRF   /   Drop explorer",{"History","All drops","QuestieDB","Observed","Item sources","Farm spots","Farm trip"},build)
    view.index=M.btn(view.frame,275,489,112,"Build index",start)
    view.target=M.btn(view.frame,392,489,93,"Target",selectTarget)
    view.meter=M.btn(view.frame,490,489,102,"Meter",function() view.frame:Hide(); M.action("meter") end)
    view.input=M.entry(view.frame,277,489,122,512)
    view.input:SetText("")
    view.input:SetScript("OnEnterPressed",findItem)
    view.find=M.btn(view.frame,405,489,69,"Find item",findItem)
    view.sourceFilter=M.btn(view.frame,480,489,112,"All sources",function()
      sourceFilter=sourceFilter%#sourceFilters+1
      view.select(5)
    end)
    view.orderStops=M.btn(view.frame,276,489,102,"Nearest first",function()
      nearest=not nearest
      view.page=1
      view.refresh()
    end)
    view.batchMap=M.btn(view.frame,384,489,100,"Map batch",function()
      if #plannedStops==0 then return end
      local markers={}
      for i,spot in ipairs(plannedStops) do markers[i]={r=spot} end
      M.drawMap(markers)
    end)
    view.addStops=M.btn(view.frame,490,489,102,"Save batch",function()
      if not M.active.travel or not slot or #plannedStops==0 then return end
      local added,_,handled,existing=M.itinerarySaveMany(plannedStops,slot)
      local remaining={}
      for _,spot in ipairs(draft) do
        if not handled[spot] then remaining[#remaining+1]=spot end
      end
      draft=remaining
      if #draft==0 then draftMap=nil end
      M.say(("%d farm stops added. %d already saved. %d still selected."):format(added,existing,#draft))
      view.select(7)
    end)
    view.spotMap=M.btn(view.frame,480,489,112,"Show map",function()
      if #mapSpots>0 and M.drawMap(mapSpots) then view.frame:Hide() end
    end)
    view.returnButton=M.btn(view.frame,331,13,126,"Return to item",function()
      if view.tab>=5 and returnToItem then
        local back=returnToItem
        returnToItem=nil
        view.frame:Hide()
        back()
      else
        sourceCreature=nil
        view.tab,view.page=5,sourcePage or 1
        view.refresh()
      end
    end)
    local events=CreateFrame("Frame")
    for _,event in ipairs({"GET_ITEM_INFO_RECEIVED","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED"}) do events:RegisterEvent(event) end
    events:SetScript("OnEvent",function(_,event,id)
      if view.tab>=5 and view.frame:IsVisible() and (event~="GET_ITEM_INFO_RECEIVED" or id==itemID) then view.refresh() end
    end)
  end

  function M.refreshDropSpots(id)
    if view and view.tab==6 and itemID==id and view.frame:IsVisible() then view.refresh() end
  end

  function M.itemDropOpen(input,onReturn)
    ensureView()
    returnToItem,sourceCreature,sourceFilter=onReturn,nil,1
    local text=input and tostring(input) or ""
    if not itemID or M.itemInputID(text)~=itemID then
      clearDraft()
      itemID=nil
    end
    view.input:SetText(text)
    view.open(5)
    if input then findItem() else view.input:SetFocus() end
  end

  function M.dropOpen(id,name)
    ensureView()
    returnToItem,sourceCreature=nil,nil
    focus,matchName=id,name
    view.open(id and 2 or 1)
    if not id and R(UnitExists,"target") and not R(UnitIsPlayer,"target") then selectTarget() end
  end
end)
