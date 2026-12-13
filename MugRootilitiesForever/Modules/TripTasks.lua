local _,M=...
local R=M.read
M.file("travel",function()
  local view
  local pendingPins={}
  local routeStatus
  local function routeOptions()
    local itinerary=MRFCharacter.itinerary
    itinerary.taskRoute=itinerary.taskRoute or {}
    return itinerary.taskRoute
  end

  local function questState(stop)
    if stop.questComplete then return "done","Turn-in recorded" end
    if not M.active.quests then return "check","Enable Quest Desk to check the turn-in" end
    local quest=M.questLogEntry(stop.questID)
    if quest then
      if quest.failed then return "check","Quest failed    •    Check your quest log",false end
      if quest.ready then return "open","Ready to turn in" end
      return "open","Quest objectives remain",false
    end
    local completed=C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted or IsQuestFlaggedCompleted
    if R(completed,stop.questID)==true then return "done","Quest completion confirmed" end
    return "check","Turn-in unconfirmed    •    Check your quest log"
  end

  local function supplyState(stop,targets,remaining)
    if not targets then return "check","Enable Bag Desk to check carried supplies" end
    local met,open,check=0,0,0
    for id in pairs(stop.shopping) do
      local target=targets[id]
      if target and remaining[id]==nil then remaining[id]=M.packGoalRemaining(id,target) or false end
      local need=remaining[id]
      if not target or need==false then check=check+1
      elseif need==0 then met=met+1
      else open=open+1 end
    end
    local info=("%d %s met in bags"):format(met,met==1 and "goal" or "goals")
    if open>0 then info=info.."    •    "..open.." short" end
    if check>0 then info=info.."    •    "..check.." untracked or unknown" end
    if open>0 then return "open",info end
    if check>0 or met==0 then return "check",info end
    return "done",info
  end

  function M.tripTaskSnapshot(preferTripOrder)
    local stops,name=M.itineraryCurrent()
    local targets
    local remaining={}
    local tasks,counts={},{open=0,check=0,done=0}
    local currentMap=not preferTripOrder and R(C_Map and C_Map.GetBestMapForUnit,"player")
    local nextTask,best
    for _,stop in ipairs(stops) do
      local function add(kind,state,note,canRoute)
        local task={stop=stop,kind=kind,state=state,note=note,canRoute=canRoute~=false}
        tasks[#tasks+1]=task
        if state=="travel" then return end
        counts[state]=counts[state]+1
        if state=="done" then return end
        local priority=(state=="open" and 2 or 0)+(stop.map==currentMap and 1 or 0)
        if best==nil or priority>best then nextTask,best=task,priority end
      end
      if stop.questID then add("quest",questState(stop)) end
      if stop.shopping then
        if targets==nil then targets=M.active.pack and M.packTargets() end
        add("shop",supplyState(stop,targets,remaining))
      end
      if not stop.questID and not stop.shopping then add("travel","travel","Travel stop") end
    end
    return tasks,counts,name,nextTask
  end

  local function routeDestinations(tasks)
    local options=routeOptions()
    local currentMap=options.localFirst and R(C_Map and C_Map.GetBestMapForUnit,"player")
    local groups,near,away={},{},{}
    for _,task in ipairs(tasks) do
      if task.canRoute and (task.state=="open" or options.includeChecks and task.state=="check") then
        local stop=task.stop
        local group
        for _,candidate in ipairs(groups) do
          local p=candidate.point
          if p.map==stop.map and p.x==stop.x and p.y==stop.y then group=candidate; break end
        end
        if not group then
          group={point=stop,stops={},seen={},details={},open=0,check=0}
          groups[#groups+1]=group
          local list=stop.map==currentMap and near or away
          list[#list+1]=group
        end
        if not group.seen[stop] then
          group.stops[#group.stops+1]=stop
          group.seen[stop]=true
        end
        group[task.state]=group[task.state]+1
        group.details[#group.details+1]=stop.name.."    •    "..task.note
      end
    end
    for _,group in ipairs(away) do near[#near+1]=group end
    return near
  end

  local function routeRows(v,tasks,name)
    local options=routeOptions()
    local route=routeDestinations(tasks)
    local rows={}
    rows[1]={"Route order    •    "..(options.localFirst and "Current map first" or "Itinerary order"),
      "Click to change the order used when launching.",function()
        options.localFirst=not options.localFirst or nil; v.page=1
      end}
    rows[2]={"Include checks    •    "..(options.includeChecks and "Yes" or "No"),
      "Include destinations with uncertain quest or supply status.",function()
        options.includeChecks=not options.includeChecks or nil; v.page=1
      end}
    for i,dest in ipairs(route) do
      local p=dest.point
      local note=("%d open    •    %d to check    •    %s"):format(dest.open,dest.check,p.zone)
      rows[#rows+1]={i..".  "..p.name,note,function() M.navigateStop(p) end,table.concat(dest.details,"\n")}
      pendingPins[#pendingPins+1]={r={map=p.map,x=p.x,y=p.y,zone=p.zone,name=p.name,detail=note,layer="T"}}
    end
    if #route==0 then rows[3]={"No destinations to route","Queue a ready turn-in or supply stop, or enable Include checks."} end
    local ready,status=M.tripRouteAvailability()
    routeStatus=status
    v.launch:SetEnabled(#route>0 and ready)
    v.map:SetEnabled(#route>0)
    local summary=("%s    •    %d route destinations"):format(name,#route)
    return rows,summary,status
  end

  local badge={open="|cffffce73Open|r",check="|cffff9d78Check|r",done="|cff9ce077Done|r",travel="Travel only"}
  local function build(v)
    local tasks,counts,name=M.tripTaskSnapshot()
    pendingPins={}
    v.launch:SetShown(v.tab==4)
    v.refreshButton:SetShown(v.tab~=4)
    v.map:SetText(v.tab==4 and "Map route" or "Map open")
    if v.tab==4 then return routeRows(v,tasks,name) end
    local rows={}
    for _,task in ipairs(tasks) do
      local stop,kind,state=task.stop,task.kind,task.state
      local detail=task.note.."    •    "..(stop.visited and "Visited" or "Unvisited")
      if state=="open" or state=="check" then
        pendingPins[#pendingPins+1]={r={map=stop.map,x=stop.x,y=stop.y,zone=stop.zone,
          name=stop.name,detail=detail,layer="T",tint=state=="check" and {.41,.16,.08,.95} or {.30,.23,.08,.95}}}
      end
      local visible=v.tab==3 or v.tab==2 and state=="done" or v.tab==1 and (state=="open" or state=="check")
      if visible then
        rows[#rows+1]={M.icon(kind=="quest" and 134939 or kind=="shop" and 133784 or 134269)..
            stop.name.."    •    "..badge[state],detail,
          function(mouse)
            if mouse~="RightButton" and kind=="shop" and M.tripShoppingOpen then
              view.frame:Hide(); M.tripShoppingOpen(stop)
            else M.navigateStop(stop) end
          end,stop.zone.."    •    "..detail}
      end
    end
    if #rows==0 then
      local labels={"No open tasks","No completed tasks","No stops in this trip"}
      rows[1]={labels[v.tab],"Add ready turn-ins or vendor stops through Errands to track them here.",
        M.errandsOpen and function() view.frame:Hide(); M.errandsOpen() end}
    end
    v.map:SetEnabled(#pendingPins>0)
    local summary=("%s    •    %d open    •    %d to check    •    %d done"):format(name,counts.open,counts.check,counts.done)
    return rows,summary,"Click a task for details or directions. Right-click any stop for directions."
  end

  function M.tripTasksOpen(tab)
    if not view then
      view=M.sheet("TripTasks","Trip tasks",{"Open","Done","All stops","Route"},build)
      view.map=M.btn(view.frame,276,489,102,"Map open",function()
        if #pendingPins>0 and M.drawMap(pendingPins) then view.frame:Hide() end
      end)
      M.btn(view.frame,382,489,102,"Itinerary",function() view.frame:Hide(); M.itineraryOpen(4) end)
      view.refreshButton=M.btn(view.frame,488,489,102,"Refresh",view.refresh)
      local elapsed=0
      view.frame:SetScript("OnUpdate",function(_,dt)
        if view.tab~=4 then return end
        elapsed=elapsed+dt
        if elapsed<1 then return end
        elapsed=0
        local _,status=M.tripRouteAvailability()
        if status~=routeStatus then view.refresh() end
      end)
      view.launch=M.btn(view.frame,488,489,102,"Start tasks",function()
        local route=routeDestinations(M.tripTaskSnapshot())
        local ok,message=M.launchTripTaskRoute(route)
        M.say(message)
        if ok then view.frame:Hide() else view.refresh() end
      end)
    end
    view.open(tab or 1)
  end

  local events=CreateFrame("Frame")
  for _,event in ipairs({"QUEST_TURNED_IN","QUEST_LOG_UPDATE","BAG_UPDATE_DELAYED","ZONE_CHANGED_NEW_AREA",
      "PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED"}) do events:RegisterEvent(event) end
  events:SetScript("OnEvent",function(_,event,id)
    if event=="QUEST_TURNED_IN" and type(id)=="number" and id>0 then
      for _,stops in ipairs(MRFCharacter.itinerary.trips) do
        for _,stop in ipairs(stops) do
          if stop.questID==id then stop.questComplete=true end
        end
      end
    end
    if view and view.frame:IsVisible() then view.refresh() end
    M.refreshTripTaskHUD()
  end)
end)
