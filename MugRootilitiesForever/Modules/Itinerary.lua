local _,M=...
local R=M.read
M.file("travel",function()
  local char=MRFCharacter
  char.itinerary=char.itinerary or {active=1,trips={{},{},{}}}
  local db=char.itinerary
  local owner="MRF Itinerary"
  local limit=12
  local view,first,allZones,sourceKind,running,resetTrip
  db.hud=db.hud or {mode=1,peaceful=true}
  local hud=db.hud
  db.names=db.names or {}
  local function tripName(slot) return db.names[slot] or ("Itinerary "..slot) end
  local strip,caption,detail,fill,ticker
  local tickInterval,nextTask
  local taskMode=4
  local refreshHUD,makeHUD

  local function trip() return db.trips[db.active] end
  local function valid(p)
    return type(p)=="table" and type(p.name)=="string" and type(p.map)=="number" and p.map>0
      and type(p.x)=="number" and p.x>=0 and p.x<=1 and type(p.y)=="number" and p.y>=0 and p.y<=1
      and p.x+p.y>0
  end

  function M.itineraryCurrent() return trip(),tripName(db.active) end

  local function save(stops,p)
    if not valid(p) then return false end
    for _,old in ipairs(stops) do
      if old.map==p.map and old.name==p.name and math.abs(old.x-p.x)+math.abs(old.y-p.y)<.001
        and (not old.questID or not p.questID or old.questID==p.questID) then
        if p.shopping and old.shopping and p.mergeShopping then
          local merged={}
          for id,quote in pairs(old.shopping) do merged[id]=quote end
          for id,quote in pairs(p.shopping) do merged[id]=quote end
          old.shopping=merged
        elseif p.shopping then old.shopping=p.shopping end
        if p.questID then old.questID=p.questID; old.questComplete=nil end
        local linked=p.transitKey and old.transitKey~=p.transitKey
        if linked then old.transitKey=p.transitKey end
        return false,true,linked
      end
    end
    if #stops>=limit then return false end
    stops[#stops+1]={map=p.map,x=p.x,y=p.y,name=p.name,zone=p.zone or ("Map "..p.map),
      icon=p.kind,detail=p.detail,shopping=p.shopping,questID=p.questID,transitKey=p.transitKey}
    return true
  end

  local function shoppingChanged()
    if M.refreshTripShopping then M.refreshTripShopping() end
  end

  local function applyStops(stops,points)
    local added,existing,handled=0,0,{}
    for _,p in ipairs(points) do
      local saved,alreadyPresent=save(stops,p)
      if saved then added=added+1 end
      if alreadyPresent then existing=existing+1 end
      if saved or alreadyPresent then handled[p]=true end
    end
    return added,existing,handled
  end

  function M.itineraryPreview(points,slot)
    slot=slot or db.active
    local stops,copy=db.trips[slot],{}
    if not stops then return end
    for i,stop in ipairs(stops) do
      local snapshot={}
      for key,value in pairs(stop) do snapshot[key]=value end
      copy[i]=snapshot
    end
    local added,existing=applyStops(copy,points)
    return {name=tripName(slot),used=#stops,limit=limit,added=added,existing=existing,
      pending=#points-added-existing,active=slot==db.active}
  end

  function M.itineraryPreviews(points)
    local previews={}
    for slot=1,#db.trips do previews[slot]=M.itineraryPreview(points,slot) end
    return previews
  end

  function M.itinerarySaveMany(points,slot)
    slot=slot or db.active
    local stops=db.trips[slot]
    if not stops then return 0,0,{},0,limit end
    local added,existing,handled=applyStops(stops,points)
    if slot==db.active then
      if view and view.frame:IsVisible() then view.refresh() end
      if refreshHUD then refreshHUD() end
      shoppingChanged()
    end
    return added,#stops,handled,existing,limit
  end

  function M.itinerarySave(p)
    local added,_,linked=save(trip(),p)
    if added or linked then
      M.say(added and ("Added "..p.name.." to itinerary "..db.active..".") or ("Refreshed transit link for "..p.name.."."))
      if view and view.frame:IsVisible() then view.refresh() end
      if refreshHUD then refreshHUD() end
      shoppingChanged()
      return true
    end
    M.say("Stop unavailable, already saved, or itinerary full (12 stops).")
  end

  local function api() return ShortestPathForever and ShortestPathForever.API or {} end
  local function status()
    local state=R(api().JourneyState)
    if type(state)=="table" then return state end
  end

  local function stillSaved(list,point)
    for _,stop in ipairs(list) do if stop==point then return true end end
    return false
  end

  local function recordArrival(run,index)
    for _,p in ipairs(run.original[index]) do
      if stillSaved(run.list,p) then p.visited=true end
    end
  end

  local function observe(route,run)
    return R(route.ObserveStops,owner,function(phase,index,stop,state)
      if running~=run or phase~="arrived" or type(state)~="table" or state.owner~=owner or state.blocked or state.failure then return end
      local expected=run.submitted[index]
      if run.arrived[index] or not expected or type(stop)~="table" or stop.title~=expected.title or stop.map~=expected.map
        or type(stop.x)~="number" or type(stop.y)~="number"
        or math.abs(stop.x-expected.x)+math.abs(stop.y-expected.y)>.005 then return end
      run.arrived[index]=true
      if run.accepted then recordArrival(run,index) end
      if view and view.frame:IsVisible() and C_Timer and C_Timer.After and not run.refreshQueued then
        run.refreshQueued=true
        C_Timer.After(0,function()
          run.refreshQueued=false
          if view.frame:IsVisible() then view.refresh() end
        end)
      end
    end)
  end

  local function routeGate()
    if R(InCombatLockdown) then return nil,"Start the route after combat." end
    local route=api()
    local state=status()
    if type(route.NavigateRoute)~="function" or not state then return nil,"Shortest Path's multi-stop route interface is unavailable." end
    if state.blocked or state.busy and state.owner~=owner then
      return nil,"Shortest Path is busy. The active route was left alone."
    end
    return route,nil,state.busy and state.owner==owner
  end

  function M.tripRouteAvailability()
    local route,message,active=routeGate()
    if not route then return false,message end
    if active then return true,"Starting tasks replaces the current MRF itinerary." end
    return true,"Shortest Path is ready to start this route."
  end

  local function launch(run)
    local route,message=routeGate()
    if not route then return false,message end
    if #run.submitted==0 then
      if run.tasks then return false,"No eligible task destinations. Check the Route preview." end
      return false,"No unvisited stops in this selection. Check Progress to resume or reset."
    end
    local previous=running
    running=run
    run.unsubscribe=observe(route,run)
    if R(route.NavigateRoute,owner,run.submitted) then
      if previous then R(previous.unsubscribe) end
      run.accepted=true
      for index in pairs(run.arrived) do recordArrival(run,index) end
      if refreshHUD then refreshHUD() end
      if run.tasks then return true,"Started task route with "..#run.submitted.." destinations." end
      return true,"Started itinerary "..db.active.." with "..#run.submitted.." unvisited stops."
    end
    running=previous
    R(run.unsubscribe)
    return false,"Shortest Path declined these stops. Check the saved locations."
  end

  local function addDestination(run,point,stops)
    run.submitted[#run.submitted+1]={map=point.map,x=point.x,y=point.y,title=point.name}
    run.original[#run.original+1]=stops
  end

  function M.launchItinerary()
    local list=trip()
    local run={list=list,submitted={},original={},arrived={}}
    for i=first or 1,#list do
      local p=list[i]
      if valid(p) and not p.visited then addDestination(run,p,{p}) end
    end
    return launch(run)
  end

  function M.launchTripTaskRoute(destinations)
    local list=trip()
    local run={list=list,submitted={},original={},arrived={},tasks=true}
    for _,dest in ipairs(destinations) do
      local stops={}
      for _,stop in ipairs(dest.stops) do
        if stillSaved(list,stop) then stops[#stops+1]=stop end
      end
      if #stops>0 and valid(dest.point) then addDestination(run,dest.point,stops) end
    end
    return launch(run)
  end

  local function etaText(s,info)
    if not info or s.pending or s.blocked or s.failure then return end
    local seconds=info.secondsLeft
    if type(seconds)~="number" or seconds~=seconds or seconds<=0 or seconds>86400 then return end
    seconds=math.ceil(seconds)
    return ("~%d:%02d to stop"):format(math.floor(seconds/60),seconds%60)
  end

  local function taskContent()
    nextTask=nil
    if not M.tripTaskSnapshot then return end
    local _,counts,name,task=M.tripTaskSnapshot(hud.taskOrder,hud.priorityTasks)
    local total=counts.open+counts.check+counts.done
    if total==0 then return end
    if not task then
      if hud.showDone then return "Trip tasks complete",name.."    •    "..counts.done.." done",1 end
      return
    end
    nextTask=task
    local label=task.kind=="quest" and "Quest" or "Supplies"
    if task.priorityOpen>0 then label="Priority supplies" end
    if task.state=="check" then label=task.priorityCheck>0 and "Check priority" or "Check" end
    local note=("%s    •    %d open    •    %d to check"):format(label,counts.open,counts.check)
    return task.stop.name,note,counts.done/total
  end

  local function hudContent()
    if hud.mode==taskMode then return taskContent() end
    local s=status()
    local own=s and s.busy and s.owner==owner
    if hud.mode==2 and not own then return end
    local list=own and running and running.list or trip()
    local slot=db.active
    for i,stops in ipairs(db.trips) do if stops==list then slot=i; break end end
    local n=#list
    if n==0 and not own then return end
    local visited=0
    local pending
    for _,p in ipairs(list) do
      if p.visited then visited=visited+1 elseif not pending then pending=p end
    end
    local label=pending and pending.name or "All stops visited"
    local info
    if own then
      local current=R(api().Journey)
      if type(current)=="table" and current.owner==owner then info=current end
      local index=R(api().CurrentStop,owner)
      local destination=running and index and running.submitted[index]
      pending=nil
      if destination then
        label=destination.title
        pending=running.original[index][1]
      else
        local title=info and type(info.goal)=="table" and info.goal.title
        label=type(title)=="string" and title or "MRF route active"
      end
    end
    local state
    if own then
      state=s.blocked and "Route blocked" or s.failure and "Route needs attention" or s.pending and "Planning route" or "Guiding"
    elseif s and s.busy then state="Another route active"
    elseif not s then state="Manual itinerary"
    else state="Saved itinerary" end
    local eta=etaText(s,info)
    local note=("%s    •    %d / %d visited    •    %s"):format(db.names[slot] or ("Trip "..slot),visited,n,eta or state)
    if own and running and running.tasks then
      local reached=0
      for _ in pairs(running.arrived) do reached=reached+1 end
      local total=#running.submitted
      local routeNote=("Task route    •    %d / %d reached    •    %s"):format(reached,total,eta or state)
      return label,routeNote,reached/total
    end
    if own and not running then
      return label,eta or (state.."    •    Route from an earlier login"),0
    end
    local transit=M.transitForStop and M.transitForStop(pending)
    if transit and (not own or not (s.blocked or s.failure or s.pending)) then
      local times=M.transitTimes(transit,R(GetServerTime),true)
      note=(eta or ("Trip "..slot.."    •    "..visited.."/"..n.." visited")).."    •    "..times
    end
    return label,note,n>0 and visited/n or 0
  end

  refreshHUD=function()
    if not strip then return end
    if hud.mode==1 or (hud.peaceful and R(InCombatLockdown)) then M.hudShow(strip,false); return end
    local title,note,fraction=hudContent()
    if not title then M.hudShow(strip,false); return end
    caption:SetText(M.icon(M.logo,17)..title)
    detail:SetText(note)
    detail:SetShown(not hud.fold)
    fill:SetShown(not hud.fold and fraction>0)
    fill:SetWidth(math.max(1,313*fraction))
    strip:SetHeight(hud.fold and 27 or 48)
    strip.button:SetHeight(hud.fold and 25 or 44)
    M.hudShow(strip,true)
  end

  function M.refreshTripTaskHUD()
    if hud.mode==taskMode then refreshHUD() end
  end

  local function applyHUD()
    local interval=hud.mode==taskMode and 5 or hud.mode~=1 and 1 or nil
    if ticker and interval~=tickInterval then ticker:Cancel(); ticker=nil end
    if interval then
      if not strip then makeHUD() end
      if not ticker and C_Timer and C_Timer.NewTicker then ticker=C_Timer.NewTicker(interval,refreshHUD) end
    end
    tickInterval=interval
    refreshHUD()
  end

  makeHUD=function()
    local function fold()
      hud.fold=not hud.fold
      refreshHUD()
    end
    strip=M.strip("MRFTripHUD",hud,315,48,306,130,fold)
    local button=M.control(strip)
    strip.button=button
    button:SetSize(311,44)
    button:SetPoint("TOPLEFT",2,-2)
    caption=M.flat(button,6,4,298)
    detail=M.flat(button,6,24,298,"GameFontHighlightSmall")
    fill=strip:CreateTexture(nil,"ARTWORK")
    fill:SetPoint("BOTTOMLEFT",1,1); fill:SetHeight(2)
    M.paint(fill,.84,.69,.32,.95)
    button:RegisterForClicks("LeftButtonUp","RightButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetScript("OnDragStart",function() if R(IsShiftKeyDown) then strip:StartMoving() end end)
    button:SetScript("OnDragStop",function()
      local stop=strip:GetScript("OnDragStop")
      if stop then stop(strip) end
    end)
    button:SetScript("OnClick",function(_,mouse)
      if mouse=="RightButton" then fold()
      elseif hud.mode~=taskMode then M.itineraryOpen(4)
      elseif R(IsShiftKeyDown) and nextTask then M.navigateStop(nextTask.stop)
      elseif M.tripTasksOpen then M.tripTasksOpen() end
    end)
    button:SetScript("OnEnter",function()
      if hud.mode~=taskMode then return end
      GameTooltip:SetOwner(button,"ANCHOR_RIGHT")
      if nextTask then
        GameTooltip:SetText(nextTask.stop.name)
        GameTooltip:AddLine(nextTask.note,1,1,1,true)
        GameTooltip:AddLine("Shift-click for directions.",1,.85,.4)
      else GameTooltip:SetText("Trip tasks complete") end
      GameTooltip:AddLine("Click for Trip Tasks. Right-click to fold.",1,.85,.4)
      GameTooltip:Show()
    end)
    button:SetScript("OnLeave",function() GameTooltip:Hide() end)
  end

  local function currentMap()
    return R(C_Map and C_Map.GetBestMapForUnit,"player")
  end

  local function addHere()
    local map=currentMap()
    local pos=map and R(C_Map.GetPlayerMapPosition,map,"player")
    local x,y
    if pos then x,y=R(function() return pos:GetXY() end) end
    if not x or not y then M.say("Your position is unavailable."); return end
    local info=R(C_Map.GetMapInfo,map)
    local zone=info and info.name or "Map "..map
    M.itinerarySave({map=map,x=x,y=y,zone=zone,name=("%.1f, %.1f"):format(x*100,y*100)})
  end

  local icons={134269,134939,133784,134377}
  local function stopNote(p)
    return p.zone..("    •    %.1f, %.1f"):format(p.x*100,p.y*100)
  end

  local function showMap()
    local stops={}
    for i,p in ipairs(trip()) do
      stops[i]={r={name=p.name,zone=p.zone,map=p.map,x=p.x,y=p.y,layer="I",
        detail=stopNote(p).."    •    Stop "..i..(p.visited and "    •    Visited" or ""),
        tint=p.visited and {.12,.38,.16,.96} or nil}}
    end
    if #stops==0 then M.say("Add stops to map the itinerary."); return end
    if M.drawMap(stops) then view.frame:Hide() end
  end

  local function build(v)
    local rows={}
    v.liveTransit=false
    local naming=v.tab==6
    v.nameEntry:SetShown(naming)
    v.rename:SetShown(naming)
    v.launch:SetShown(not naming)
    v.map:SetShown(not naming)
    v.stop:SetShown(not naming)
    if v.tab==1 then
      local stops=trip()
      rows[1]={tripName(db.active).."    •    "..#stops.." / "..limit.." stops",
        "Click to switch among three saved lists on this character.",function()
          db.active=db.active%#db.trips+1; first=1; resetTrip=nil; v.page=1
          v.nameEntry:SetText(db.names[db.active] or "")
          refreshHUD()
          shoppingChanged()
        end}
      local now=R(GetServerTime)
      for i,p in ipairs(stops) do
        local transit=M.transitForStop and M.transitForStop(p)
        if transit then v.liveTransit=true end
        local marker=p.visited and "|cff98d97bVisited|r    •    " or i==(first or 1) and "Start here    •    " or ""
        rows[#rows+1]={M.icon(icons[p.icon] or 134269)..marker..p.name,transit and M.transitTimes(transit,now) or stopNote(p),function(mouse)
          if mouse=="RightButton" then
            table.remove(stops,i); first=1; shoppingChanged()
          elseif transit and R(IsAltKeyDown) then
            M.pinTransitStop(transit)
            M.say("Pinned departure for "..p.name..".")
          elseif R(IsShiftKeyDown) and i>1 then
            stops[i],stops[i-1]=stops[i-1],stops[i]; first=1
          else first=i end
          refreshHUD()
        end,transit and (stopNote(p).."\nAlt-click to pin this departure.") or p.detail}
      end
      if #stops==0 then rows[2]={"Add destinations","Open Sources or alt-click a World atlas location.",function() v.select(2) end} end
    elseif v.tab==2 then
      local map=currentMap()
      rows[1]={allZones and "All recorded zones" or "Current zone","Click to change the area filter.",function()
        allZones=not allZones; v.page=1
      end}
      local kinds={"Farm","Quest","Vendor","Transit"}
      rows[2]={"Source    •    "..(kinds[sourceKind or 0] or "All"),
        "Click to cycle destination types.",function() sourceKind=((sourceKind or 0)+1)%5; v.page=1 end}
      local points=M.worldPoints()
      table.sort(points,function(a,b)
        if a.zone~=b.zone then return a.zone<b.zone end
        if a.kind~=b.kind then return a.kind<b.kind end
        return a.name<b.name
      end)
      for _,p in ipairs(points) do
        if (allZones or p.map==map) and (not sourceKind or sourceKind==0 or sourceKind==p.kind) then
          rows[#rows+1]={M.icon(icons[p.kind])..p.name,stopNote(p),function() M.itinerarySave(p) end,p.detail}
        end
      end
      if #rows==2 then rows[3]={"No matching destinations","Change the filters or enable World atlas layers."} end
    elseif v.tab==4 then
      local list=trip()
      local n=0
      for _,stop in ipairs(list) do if stop.visited then n=n+1 end end
      local title=("%s    •    %d / %d visited"):format(tripName(db.active),n,#list)
      rows[1]={title,resetTrip==list and "Right-click again to clear visit markers for this list." or
        "Click to start from the first unvisited stop. Right-click twice to clear visit markers.",function(mouse)
          if mouse=="RightButton" then
            if resetTrip==list then
              for _,p in ipairs(list) do p.visited=nil end
              resetTrip=nil
            else resetTrip=list end
          else
            first=1
            for i,p in ipairs(list) do if not p.visited then first=i; break end end
            v.select(1)
          end
        end,progress=#list>0 and n/#list or nil}
      for _,p in ipairs(list) do
        rows[#rows+1]={M.icon(icons[p.icon] or 134269)..p.name,
          (p.visited and "Visited" or "Pending").."    •    "..stopNote(p),function(mouse)
            resetTrip=nil
            if mouse=="RightButton" then M.navigateStop(p)
            elseif p.shopping and M.tripShoppingOpen and R(IsShiftKeyDown) then
              view.frame:Hide(); M.tripShoppingOpen(p)
            else p.visited=not p.visited or nil end
          end,p.shopping and "Shift-click for shopping. Click to mark visited. Right-click for directions."
            or "Click to toggle the visit marker. Right-click for directions."}
      end
      rows[#rows+1]={"Trip tasks","Check shopping and quest progress for this itinerary.",function()
        view.frame:Hide(); M.tripTasksOpen()
      end}
      rows[#rows+1]={"Route open tasks","Preview travel for outstanding errands on this trip.",function()
        view.frame:Hide(); M.tripTasksOpen(4)
      end}
      return rows,"Saved itinerary progress","Launch skips visited stops. Verified arrivals can mark stops when Shortest Path supports observation."
    elseif v.tab==5 then
      local modes={"Off","Active route","Saved trip","Open tasks"}
      rows[1]={"Travel HUD    •    "..modes[hud.mode],"Choose route progress, saved stops or trip tasks.",function()
        hud.mode=hud.mode%#modes+1
        applyHUD()
      end}
      rows[2]={"Hide in combat    •    "..(hud.peaceful and "On" or "Off"),"Click to change visibility.",function()
        hud.peaceful=not hud.peaceful; refreshHUD()
      end}
      rows[3]={"Folded    •    "..(hud.fold and "Yes" or "No"),"Click to toggle. Right-click the HUD to fold it.",function()
        hud.fold=not hud.fold; refreshHUD()
      end}
      if hud.mode==taskMode then
        rows[4]={"Show completed trips    •    "..(hud.showDone and "Yes" or "No"),
          "Keep the task HUD visible after every tracked task is done.",function()
            hud.showDone=not hud.showDone or nil; refreshHUD()
          end}
        rows[5]={"Task order    •    "..(hud.taskOrder and "Itinerary order" or "Current map first"),
          "Choose which open task appears. Tasks to check come after confirmed open tasks.",function()
            hud.taskOrder=not hud.taskOrder or nil; refreshHUD()
          end}
        rows[6]={"Priority supplies first    •    "..(hud.priorityTasks and "On" or "Off"),
          "Show confirmed priority shortages ahead of other open tasks.",function()
            hud.priorityTasks=not hud.priorityTasks or nil; refreshHUD()
          end}
      end
      return rows,"Itinerary HUD settings","Shift-drag to move. Open tasks links to the checklist and supports Shift-click directions."
    elseif naming then
      for slot=1,#db.trips do
        rows[slot]={tripName(slot),#db.trips[slot].." stops"..(db.active==slot and "    •    Current" or ""),
          function()
            if db.active~=slot then first=1; resetTrip=nil end
            db.active=slot
            v.nameEntry:SetText(db.names[slot] or "")
            refreshHUD()
            shoppingChanged()
          end}
      end
      return rows,"Itinerary names    •    Choose a list to rename","Leave the field blank to restore the default name."
    else
      rows[1]={"Add current position","Save your current map position to this itinerary.",addHere}
      rows[2]={"Add active farming circuit","Copy saved stops from the Field Desk when available.",function()
        if not (M.active.home and char.desk) then M.say("Enable Dashboard and save a circuit first."); return end
        local count=0
        local stops=trip()
        for _,p in ipairs(char.desk.circuits[char.desk.slot]) do
          if save(stops,p) then count=count+1 end
        end
        M.say("Added "..count.." stops. Duplicate and excess stops were skipped.")
      end}
      rows[3]={"Open World atlas","Alt-click an atlas destination to add it. Shift-click still saves to a farming circuit.",function()
        v.frame:Hide(); M.worldOpen()
      end}
      if M.active.home and M.tripShoppingOpen then
        rows[#rows+1]={"Trip shopping","Review the supply lists attached to the active trip.",function()
          view.frame:Hide(); M.tripShoppingOpen()
        end}
      end
      if M.active.pack and M.supplyRunOpen then
        rows[#rows+1]={"Open merchant catalog","Alt-click a saved merchant to add it.",function()
          v.frame:Hide(); M.supplyRunOpen(4)
        end}
      end
    end
    local s=status()
    local state=not s and "Route status unavailable" or s.blocked and "Routing blocked"
      or s.busy and s.owner==owner and "MRF itinerary active"
      or s.busy and "Another route is active" or "Ready"
    return rows,tripName(db.active).."    •    "..state,
      v.tab==1 and "Click to start here. Shift-click moves up. Right-click removes. Launch preserves this order."
      or "Click a destination to add it. World atlas layer choices determine the available sources."
  end

  function M.itineraryOpen(tab)
    if not view then
      view=M.sheet("Itinerary","MRF   /   Itinerary",{"Trip","Sources","Add stops","Progress","HUD","Names"},build)
      local elapsed=0
      view.frame:SetScript("OnUpdate",function(_,dt)
        if not view.liveTransit then elapsed=0; return end
        elapsed=elapsed+dt
        if elapsed>=1 then elapsed=0; view.refresh() end
      end)
      view.launch=M.btn(view.frame,276,489,101,"Launch",function()
        local _,message=M.launchItinerary()
        M.say(message); view.refresh()
      end)
      view.map=M.btn(view.frame,382,489,101,"Show map",showMap)
      view.stop=M.btn(view.frame,490,489,101,"Stop route",function()
        local state=status()
        if state and state.owner==owner then
          R(api().Cancel,owner)
          local after=status()
          if running and (not after or after.owner~=owner) then R(running.unsubscribe); running=nil end
        else M.say("No active MRF itinerary to stop.") end
        view.refresh()
        refreshHUD()
      end)
      view.nameEntry=M.entry(view.frame,276,489,203,26)
      local function rename()
        local name=(view.nameEntry:GetText() or ""):gsub("[|%c]",""):match("^%s*(.-)%s*$")
        db.names[db.active]=name~="" and name or nil
        view.nameEntry:ClearFocus()
        view.refresh()
        refreshHUD()
      end
      view.nameEntry:SetScript("OnEnterPressed",rename)
      view.rename=M.btn(view.frame,489,489,102,"Save name",rename)
    end
    view.nameEntry:SetText(db.names[db.active] or "")
    resetTrip=nil
    view.open(tab or 1)
  end

  local events=CreateFrame("Frame")
  for _,event in ipairs({"PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_ENTERING_WORLD"}) do
    events:RegisterEvent(event)
  end
  events:SetScript("OnEvent",refreshHUD)
  applyHUD()
end)
