local _,M=...
local R=M.read
M.file("travel",function()
  local view
  local pendingPins={}

  local function questState(stop)
    if stop.questComplete then return "done","Turn-in recorded" end
    if not M.active.quests then return "check","Enable Quest Desk to check the turn-in" end
    local quest=M.questLogEntry(stop.questID)
    if quest then
      if quest.failed then return "check","Quest failed    •    Check your quest log" end
      return "open",quest.ready and "Ready to turn in" or "Quest objectives remain"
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
      local function add(kind,state,note)
        local task={stop=stop,kind=kind,state=state,note=note}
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

  local badge={open="|cffffce73Open|r",check="|cffff9d78Check|r",done="|cff9ce077Done|r",travel="Travel only"}
  local function build(v)
    local tasks,counts,name=M.tripTaskSnapshot()
    local rows={}
    pendingPins={}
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

  function M.tripTasksOpen()
    if not view then
      view=M.sheet("TripTasks","Trip tasks",{"Open","Done","All stops"},build)
      view.map=M.btn(view.frame,276,489,102,"Map open",function()
        if #pendingPins>0 and M.drawMap(pendingPins) then view.frame:Hide() end
      end)
      M.btn(view.frame,382,489,102,"Itinerary",function() view.frame:Hide(); M.itineraryOpen(4) end)
      M.btn(view.frame,488,489,102,"Refresh",view.refresh)
    end
    view.open(1)
  end

  local events=CreateFrame("Frame")
  for _,event in ipairs({"QUEST_TURNED_IN","QUEST_LOG_UPDATE","BAG_UPDATE_DELAYED","ZONE_CHANGED_NEW_AREA"}) do events:RegisterEvent(event) end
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
