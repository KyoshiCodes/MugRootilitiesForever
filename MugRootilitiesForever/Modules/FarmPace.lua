local _,M=...
local R=M.read
M.file("meter",function()
  local db=MRFCharacter.meter
  local view,history,goal,historyAt,goalAt
  local minSeconds=60

  local function itemLabel(id)
    local name,_,_,_,_,_,_,_,_,icon=R(C_Item and C_Item.GetItemInfo or GetItemInfo,id)
    return M.icon(icon)..(name or ("Item #"..id))
  end

  local function eta(remaining,rate)
    local minutes=math.max(1,math.ceil(60*remaining/rate))
    if minutes<60 then return ("~%d min"):format(minutes) end
    return ("~%d h %02d min"):format(math.floor(minutes/60),minutes%60)
  end

  local function pinnedGoal()
    if not (db.paceItem and M.active.pack) then return end
    local now=GetTime()
    if not goalAt or now-goalAt>=5 then
      goal=M.packTargets()[db.paceItem]
      goalAt=now
    end
    return goal
  end

  local function savedHistory(area)
    local now=GetTime()
    if not historyAt or now-historyAt>=5 then
      local _,groups=M.farmZoneStats(db.paceItem)
      history,historyAt=groups,now
    end
    return history[area]
  end

  local function formatRate(rate,pattern)
    return rate and pattern:format(rate) or "Collecting pace"
  end

  local function nextLevel(active,rate)
    if not active then return "Resume to estimate time to level" end
    local xp,cap=R(UnitXP,"player"),R(UnitXPMax,"player")
    local level,max=R(UnitLevel,"player"),R(GetMaxPlayerLevel)
    if type(level)=="number" and type(max)=="number" and max>0 and level>=max then return "Maximum level" end
    if type(xp)~="number" or type(cap)~="number" or xp<0 or xp>=cap then return "Next-level XP unavailable" end
    if not rate or rate<=0 then return (cap-xp).." XP to level" end
    return eta(cap-xp,rate).." to level"
  end

  local function materialGoal(active,rate)
    local target=pinnedGoal()
    if not target then return "No Bag Desk goal for this item" end
    local need=M.packGoalRemaining(db.paceItem,target)
    if not need then return "Bag count unavailable" end
    if need==0 then return "Goal met in bags" end
    if not active or not rate or rate<=0 then return need.." still needed" end
    return eta(need,rate).." for "..need.." remaining"
  end

  local function repGoal()
    return db.repGoals and db.repGoals[db.paceFaction]
  end

  local function repGoalStatus(target,data)
    local need=target.target-target.net
    if need<=0 then return "Goal reached" end
    if data and data.active and data.repRate and data.repRate>0 then
      return eta(need,data.repRate).." for "..need.." remaining"
    end
    return need.." reputation remaining"
  end

  local function pace()
    local readPace=db.recentPace and M.liveRecentPace or M.liveZonePace
    local data=readPace(db.paceItem,db.paceFaction)
    if not data then return end
    if data.seconds>=minSeconds then
      local factor=3600/data.seconds
      data.xpRate=data.xp*factor
      data.goldRate=data.net*factor/10000
    end
    local itemSeconds=data.materialSeconds or data.seconds
    if itemSeconds>=minSeconds then data.itemRate=data.quantity*3600/itemSeconds end
    if db.paceFaction and data.repSeconds>=minSeconds then
      data.repRate=data.reputation*3600/data.repSeconds
    end
    data.levelETA=nextLevel(data.active,data.xpRate)
    if db.paceItem then data.materialETA=materialGoal(data.active,data.itemRate) end
    return data
  end

  function M.zonePaceHUD(folded)
    local data=folded and M.liveZonePace() or pace()
    if not data then return "Zone pace",{} end
    local header=(data.active and "" or "Paused    •    ")..(db.recentPace and "Recent    •    " or "")..data.name
    if folded then return header,{} end
    local lines={
      M.icon(134939)..formatRate(data.xpRate,"%.0f XP/h").."    •    "..data.levelETA,
      M.icon(133784)..formatRate(data.goldRate,"%.2fg net/h")
    }
    if db.paceItem then lines[#lines+1]=itemLabel(db.paceItem).."    •    "..data.materialETA end
    if db.paceFaction then
      lines[#lines+1]=M.icon(134328)..formatRate(data.repRate,"%+.0f rep/h").."    •    "..db.paceFaction
      local target=repGoal()
      if target then
        lines[#lines+1]=("%d / %d    •    %s"):format(target.net,target.target,repGoalStatus(target,data))
      end
    end
    return header,lines
  end

  local function pin(id)
    db.paceItem=id
    goalAt,historyAt=nil,nil
    M.renderMeter()
  end

  local function pinFaction(name)
    db.paceFaction=name
    M.renderMeter()
  end

  local function factionRows(v)
    local rows={}
    if db.paceFaction then
      rows[1]={"Clear pinned faction",db.paceFaction,function() pinFaction(nil); v.select(1) end}
    end
    local _,names=M.farmReputationStats()
    for name in pairs(M.liveFactionChanges() or {}) do names[name]=true end
    local choices={}
    for name in pairs(names) do choices[#choices+1]=name end
    table.sort(choices)
    for _,name in ipairs(choices) do
      rows[#rows+1]={M.icon(134328)..name,"Click to pin its reputation pace.",function()
        pinFaction(name); v.select(1)
      end}
    end
    if #rows==0 then
      rows[1]={"No tracked factions yet","Record a reputation gain or loss in Session Meter, then refresh."}
    end
    return rows,"Choose a faction","Choose from your current session or qualifying saved zone samples."
  end

  local function build(v)
    local editing=v.tab==4
    local target=repGoal()
    local canEdit=editing and db.paceFaction~=nil
    v.farms:SetShown(not editing)
    v.reload:SetShown(not editing)
    v.goalEntry:SetShown(canEdit)
    v.goalSave:SetShown(canEdit)
    v.goalClear:SetShown(canEdit and target~=nil)
    if canEdit and (not v.editingGoal or v.editingFaction~=db.paceFaction) then
      v.goalEntry:SetText(target and tostring(target.target) or "")
    end
    v.editingGoal,v.editingFaction=editing,db.paceFaction
    if editing then
      if not canEdit then
        return {{"Choose a faction","Pin a faction to set its reputation goal.",function() v.select(3) end}},"Reputation goal"
      end
      local rows={{M.icon(134328)..db.paceFaction,"Enter a target amount for this faction, then choose Set goal."}}
      if target then
        rows[#rows+1]={("%+d / %d net reputation"):format(target.net,target.target),
          repGoalStatus(target,pace()),progress=math.max(0,target.net)/target.target}
      end
      return rows,"Reputation goal","Counts gains and losses while Session Meter records. Progress carries across runs."
    end
    if v.tab==3 then return factionRows(v) end
    if v.tab==2 then
      local rows={}
      if db.paceItem then
        rows[1]={"Clear pinned material",itemLabel(db.paceItem),function() pin(nil); v.select(1) end}
      end
      local goals={}
      for id,qty in pairs(M.active.pack and M.packShortages() or {}) do
        goals[#goals+1]={id=id,title=itemLabel(id),qty=qty}
      end
      table.sort(goals,function(a,b) if a.title==b.title then return a.id<b.id end return a.title<b.title end)
      for _,goalRow in ipairs(goals) do
        rows[#rows+1]={goalRow.title,"Need "..goalRow.qty.." in bags",function() pin(goalRow.id); v.select(1) end}
      end
      if #rows==0 then
        rows[1]={"No confirmed shortages","Set a Bag Desk goal or use /mrf pace followed by an item ID."}
      end
      return rows,"Choose a material","A pinned item stays selected across sessions on this character."
    end

    local rows={{"Meter display    •    "..(db.zonePace and "Zone pace" or "Session totals"),
      "Change the view on the existing Session Meter HUD.",function()
        db.zonePace=not db.zonePace or nil
        M.renderMeter()
      end},
      {"Pace window    •    "..(db.recentPace and "Recent visit" or "Whole zone"),
        "Use up to five minutes from this visit or combine all visits in this run.",function()
          db.recentPace=not db.recentPace or nil
          M.renderMeter()
        end}}
    local data=pace()
    if not data then
      rows[#rows+1]={"No active or paused session","Open Session Meter to start recording.",function()
        view.frame:Hide(); M.action("meter")
      end}
      return rows,"Live zone pace","Record at least a minute of active time in a zone for hourly rates."
    end
    rows[#rows+1]={M.icon(134939)..formatRate(data.xpRate,"%.0f XP/h"),data.levelETA}
    rows[#rows+1]={M.icon(133784)..formatRate(data.goldRate,"%.2fg net/h"),
      ("%.2fg net recorded in this zone"):format(data.net/10000)}
    if db.paceItem then
      rows[#rows+1]={itemLabel(db.paceItem).."    •    "..formatRate(data.itemRate,"%.1f items/h"),data.materialETA,
        function() v.select(2) end}
    else
      rows[#rows+1]={"Pin a material","Show its receipt rate and a Bag Desk shortage estimate.",function() v.select(2) end}
    end
    if db.paceFaction then
      local name=db.paceFaction
      local note=target and repGoalStatus(target,data)
        or ("%+d net reputation    •    %.1f min measured"):format(data.reputation,data.repSeconds/60)
      rows[#rows+1]={M.icon(134328)..name.."    •    "..formatRate(data.repRate,"%+.0f rep/h"),note,function(mouse)
        if mouse=="RightButton" then view.frame:Hide(); M.farmZonesOpen(nil,5,name)
        else v.select(3) end
      end,note.."\nClick to change faction. Right-click for saved zone rankings."}
    end
    local saved=savedHistory(data.name)
    if saved then
      local details=("%.0f XP/h    •    %.2fg net/h"):format(saved.xpRate,saved.goldRate)
      if db.paceItem then details=details..("    •    %.1f items/h"):format(saved.itemRate) end
      local count=#saved.runs
      rows[#rows+1]={"Saved zone pace    •    "..count..(count==1 and " run" or " runs"),details}
    else rows[#rows+1]={"No saved baseline for this zone","Save a qualifying session to build a comparison."} end
    if db.recentPace then
      local whole=M.liveZonePace(db.paceItem)
      local details="One minute of measured time is needed."
      if whole.seconds>=minSeconds then
        local factor=3600/whole.seconds
        details=("%.0f XP/h    •    %.2fg net/h"):format(whole.xp*factor,whole.net*factor/10000)
        if db.paceItem then details=details..("    •    %.1f items/h"):format(whole.quantity*factor) end
      end
      rows[#rows+1]={"Whole-zone pace",details}
    end
    local top=data.name..("    •    %.1f min measured"):format(data.seconds)..(data.active and "" or "    •    Paused")
    local foot=db.recentPace and "Recent pace starts fresh after resuming or changing zones."
      or "Rates combine measured time across visits to this zone."
    return rows,top,foot
  end

  function M.farmPaceOpen(itemID,name,tab)
    if type(itemID)=="number" and itemID>0 then pin(itemID) end
    if type(name)=="string" and name~="" then pinFaction(name) end
    historyAt,goalAt=nil,nil
    if not view then
      view=M.sheet("FarmPace","Live zone pace",{"Pace","Material","Reputation","Rep goal"},build)
      M.btn(view.frame,276,489,102,"Session Meter",function() view.frame:Hide(); M.action("meter") end)
      view.farms=M.btn(view.frame,382,489,102,"Farm zones",function() view.frame:Hide(); M.farmZonesOpen(db.paceItem) end)
      view.reload=M.btn(view.frame,488,489,102,"Refresh",function() historyAt,goalAt=nil,nil; view.refresh() end)
      view.goalEntry=M.entry(view.frame,382,489,72,7)
      local function saveGoal()
        if not db.paceFaction then return end
        local amount=tonumber(view.goalEntry:GetText():match("^%s*(%d+)%s*$"))
        if not amount or amount<1 or amount>1000000 then
          M.say("Enter a reputation goal from 1 to 1,000,000.")
          return
        end
        db.repGoals=db.repGoals or {}
        local target=repGoal() or {net=0}
        target.target=amount
        db.repGoals[db.paceFaction]=target
        view.goalEntry:SetText(tostring(amount))
        view.goalEntry:ClearFocus()
        M.renderMeter()
        view.refresh()
      end
      view.goalEntry:SetScript("OnEnterPressed",saveGoal)
      view.goalSave=M.btn(view.frame,461,489,64,"Set goal",saveGoal)
      view.goalClear=M.btn(view.frame,529,489,61,"Clear",function()
        if not repGoal() then return end
        db.repGoals[db.paceFaction]=nil
        view.goalEntry:SetText("")
        view.goalEntry:ClearFocus()
        M.renderMeter()
        view.refresh()
      end)
    end
    view.open(tab or 1)
  end

  function M.refreshFarmPace()
    if view and view.frame:IsVisible() and (view.tab==1 or view.tab==4) then view.refresh() end
  end

  if db.zonePace then M.renderMeter() end
end)
