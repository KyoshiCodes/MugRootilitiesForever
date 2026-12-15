local _,M=...
M.file("quests",function()
  local db=MRFCharacter
  local q=C_QuestLog or {}
  db.questWatch=db.questWatch or {}
  local watch=db.questWatch
  local function read(fn,...)
    if type(fn)~="function" then return end
    local ok,a,b,c=pcall(fn,...)
    if ok and not (issecretvalue and (issecretvalue(a) or issecretvalue(b) or issecretvalue(c))) then return a,b,c end
  end
  local function here() return read(C_Map and C_Map.GetBestMapForUnit,"player") end
  local function valid(m,x,y)
    return type(m)=="number" and m>0 and type(x)=="number" and x>=0 and x<=1
      and type(y)=="number" and y>=0 and y<=1 and x+y>0
  end
  local function destination(r,zone,cache,turnInOnly)
    if r.failed or (turnInOnly and not r.ready) then return end
    local map,x,y=read(q.GetNextWaypoint,r.id)
    if not r.ready and valid(map,x,y) then return map,x,y end
    local area=read(GetQuestUiMapID,r.id,true)
    if not area or area<=0 then area=read(GetQuestUiMapID,r.id,false) end
    for _,m in ipairs({area or 0,map or 0,zone or 0}) do
      if m>0 then
        if not cache[m] then cache[m]=read(q.GetQuestsOnMap,m) or {} end
        for _,point in ipairs(cache[m]) do
          if point.questID==r.id and not point.isQuestStart and valid(m,point.x,point.y) then
            return m,point.x,point.y
          end
        end
      end
    end
    if not turnInOnly and valid(map,x,y) then return map,x,y end
    return area
  end
  local function describe(r)
    local texts,complete={},0
    local function add(text,done)
      if not text or text=="" then return end
      done=done==true or done==1
      if done then complete=complete+1
      elseif not r.next then r.next=text end
      texts[#texts+1]=(done and "|cff90d470" or "|cffffffff")..text.."|r"
    end
    local list=read(q.GetQuestObjectives,r.id)
    for _,o in ipairs(list or {}) do add(o.text,o.finished) end
    if #texts==0 and r.index then
      for j=1,read(GetNumQuestLeaderBoards,r.index) or 0 do
        local text,_,done=read(GetQuestLogLeaderBoard,j,r.index)
        add(text,done)
      end
    end
    r.next=r.failed and "Failed" or r.ready and "Ready to turn in" or r.next or "See quest log"
    r.details=table.concat(texts,"\n")
    r.objectiveCount,r.objectivesDone=#texts,complete
    return r
  end
  local function entry(i)
    local id,title,flag,level
    if GetQuestLogTitle then
      local t,l,_,header,_,done,_,key=GetQuestLogTitle(i)
      if header then return end
      id,title,flag,level=key,t,done,l
    else
      local info=read(q.GetInfo,i)
      if not info or info.isHeader or info.isHidden then return end
      id,title,flag,level=info.questID,info.title,info.isComplete,info.level
    end
    if not title or not id or id<=0 then return end
    return {id=id,index=i,title=title,level=level,failed=flag==-1,
      ready=flag==1 or flag==true or read(q.IsComplete,id)==true}
  end
  local function size() return read(GetNumQuestLogEntries or q.GetNumQuestLogEntries) or 0 end
  function M.questPins()
    local list,zone,cache={},here(),{}
    for i=1,size() do
      local r=entry(i)
      if r then
        local map,x,y=destination(r,zone,cache)
        if valid(map,x,y) then
          list[#list+1]={map=map,x=x,y=y,name=r.title,detail=r.ready and "Turn in" or "Quest objective",
            watched=watch[r.id]~=nil,turnIn=r.ready}
        end
      end
    end
    return list
  end
  local function lookup(id,scanned)
    if not id then return end
    local i=read(q.GetLogIndexForQuestID or GetQuestLogIndexByID,id)
    local r=i and i>0 and entry(i)
    if r and r.id==id then return r end
    if not scanned then
      for j=1,size() do
        r=entry(j)
        if r and r.id==id then return r end
      end
    end
    if read(q.IsOnQuest,id) then
      return {id=id,title=read(q.GetTitleForQuestID,id) or ("Quest #"..id),ready=read(q.IsComplete,id)}
    end
  end
  M.questLogEntry=lookup

  function M.questWatchSnapshot()
    local rows,seen={},{}
    if not next(watch) then return rows end
    local function add(r)
      if not r or not watch[r.id] or seen[r.id] then return end
      seen[r.id]=true
      rows[#rows+1]=describe(r)
    end
    for i=1,size() do add(entry(i)) end
    for id in pairs(watch) do
      if not seen[id] then add(lookup(id,true)) end
    end
    table.sort(rows,function(a,b)
      local function rank(r)
        if r.id==db.questPin then return 0 end
        if r.ready then return 1 end
        if r.failed then return 3 end
        return 2
      end
      local x,y=rank(a),rank(b)
      if x~=y then return x<y end
      if a.title~=b.title then return a.title<b.title end
      return a.id<b.id
    end)
    return rows
  end

  -- Only ready quests with a visible, non-start map pin can enter the turn-in route.
  local function turnInStop(row,zone,cache,planned)
    local map,x,y=destination(row,zone,cache,true)
    if not valid(map,x,y) then return end
    local info=read(C_Map and C_Map.GetMapInfo,map)
    return {map=map,x=x,y=y,name=row.title,zone=info and info.name or ("Map "..map),
      kind=2,questID=row.id,detail=planned and "Planned reward    •    Turn in" or "Quest    •    Turn in"}
  end

  function M.readyQuestTurnIns(picks,plannedOnly)
    local list,seen={},{}
    local zone,cache=here(),{}
    for i=1,size() do
      local row=entry(i)
      if row and row.ready and not row.failed and not seen[row.id] then
        local pick=picks and picks[row.id]
        if pick or not plannedOnly then
          seen[row.id]=true
          local stop=turnInStop(row,zone,cache,pick)
          list[#list+1]={id=row.id,title=row.title,pick=pick,stop=stop,near=stop~=nil and stop.map==zone,
            watched=watch[row.id]~=nil}
        end
      end
    end
    table.sort(list,function(a,b)
      if a.near~=b.near then return a.near end
      if (a.stop~=nil)~=(b.stop~=nil) then return a.stop~=nil end
      if a.title~=b.title then return a.title<b.title end
      return a.id<b.id
    end)
    return list
  end

  function M.plannedQuestStops(picks)
    local byID={}
    local zone,cache=here(),{}
    for i=1,size() do
      local row=entry(i)
      if row and picks[row.id] and not byID[row.id] then
        local ready=row.ready and not row.failed
        byID[row.id]={ready=ready,failed=row.failed,stop=ready and turnInStop(row,zone,cache,true) or nil}
      end
    end
    return byID
  end
  function M.questFocus()
    local r=lookup(db.questPin)
    if r then return describe(r) end
  end

  -- Sample XP after event bursts so the level and XP cap have caught up.
  local started,last,cap,level,gained,turns
  local function reset()
    started,last,cap,level,gained,turns=GetTime(),read(UnitXP,"player"),read(UnitXPMax,"player"),UnitLevel("player"),0,0
  end
  local function sample()
    if not started then reset(); return end
    local now,max,l=read(UnitXP,"player"),read(UnitXPMax,"player"),UnitLevel("player")
    if not now or not max then return end
    if last and cap then
      if l==level and now>=last then gained=gained+now-last
      elseif l==level+1 then gained=gained+math.max(0,cap-last)+now end
    end
    last,cap,level=now,max,l
  end
  local function clock(seconds)
    return ("%dh %02dm"):format(math.floor(seconds/3600),math.floor(seconds/60)%60)
  end
  function M.questStats()
    if not started then reset() end
    local elapsed=math.max(0,GetTime()-started)
    local rate=elapsed>=60 and gained*3600/elapsed or 0
    local eta=rate>0 and cap and last and cap>last and clock((cap-last)*3600/rate) or "--"
    return ("%s   •   %d turned in   •   +%d XP   •   %s XP/h   •   Level in %s"):format(
      clock(elapsed),turns,gained,rate>0 and math.floor(rate) or "--",eta)
  end

  local panel,search,summary,stats,prev,nextPage,pages,clear,errands,watchMap
  local rows,filters={},{}
  local page,filter,query=1,"All",""
  local function blocked() return InCombatLockdown and InCombatLockdown() end
  local function line(parent,x,y,w,style)
    local t=M.label(parent,x,y,w,"",style)
    t:SetWordWrap(false)
    if t.SetMaxLines then t:SetMaxLines(1) end
    return t
  end
  local function refresh()
    if not panel or not panel:IsShown() then return end
    local zone,cache=here(),{}
    local items,ready,localCount,total={},0,0,0
    local seen,watched={},0
    local function include(r)
      if not r or seen[r.id] then return end
      seen[r.id]=true
      total=total+1
      if r.unavailable then r.next,r.details="Quest unavailable",""
      else
        describe(r)
        r.map,r.x,r.y=destination(r,zone,cache)
      end
      r.near=zone and r.map==zone
      if r.ready then ready=ready+1 end
      if r.near then localCount=localCount+1 end
      if filter=="In zone" and not r.near or filter=="Turn in" and not r.ready or
        filter=="Active" and (r.ready or r.failed) or
        filter=="Watched" and not watch[r.id] then return end
      if query~="" and not (r.title.." "..r.id.." "..r.details):lower():find(query,1,true) then return end
      items[#items+1]=r
    end
    for i=1,size() do include(entry(i)) end
    if db.questPin and not seen[db.questPin] then include(lookup(db.questPin)) end
    if filter=="Watched" then
      for id,title in pairs(watch) do
        watched=watched+1
        if not seen[id] then include(lookup(id) or {id=id,title=title,unavailable=true}) end
      end
    end
    table.sort(items,function(a,b)
      local function rank(r)
        if r.unavailable then return 8 end
        return (r.id==db.questPin and 0 or 4)+(r.near and 0 or 2)+(r.ready and 0 or 1)
      end
      if rank(a)~=rank(b) then return rank(a)<rank(b) end
      if a.title~=b.title then return a.title<b.title end
      return a.id<b.id
    end)
    local n=math.max(1,math.ceil(#items/#rows))
    page=math.min(page,n)
    pages:SetText(page.." / "..n)
    prev:SetEnabled(page>1); nextPage:SetEnabled(page<n)
    clear:SetEnabled(db.questPin~=nil)
    stats:SetText(M.questStats())
    if filter=="Watched" then
      summary:SetText(watched==0 and "Watch quests from All or In zone." or
        ("%d watched    •    %d shown"):format(watched,#items))
    else
      summary:SetText(#items==0 and (total==0 and "No quests visible. Expand quest log headers and refresh." or
        "No matches. Clear search or choose All.") or
        ("%d visible   •   %d in zone   •   %d ready   •   %d matched"):format(total,localCount,ready,#items))
    end
    for k,b in pairs(filters) do b:SetEnabled(k~=filter) end
    if errands then errands:SetText(filter=="Watched" and "Watched errands" or "Quest errands") end
    if watchMap then watchMap:SetShown(filter=="Watched") end
    for i,row in ipairs(rows) do
      local r=items[(page-1)*#rows+i]
      row.data=r
      row.frame:SetShown(r~=nil)
      if r then
        row.title:SetText((r.level and r.level>0 and ("["..r.level.."]  ") or "")..r.title)
        local progress=filter=="Watched" and r.objectiveCount and r.objectiveCount>0 and ("%d/%d    "):format(r.objectivesDone,r.objectiveCount) or ""
        row.note:SetText((r.near and "|cff39dcffHere|r   " or "")..progress..(r.ready and "|cff99df78" or "")..r.next..(r.ready and "|r" or ""))
        row.watch:SetText(watch[r.id] and "Unwatch" or "Watch")
        row.pin:SetText(db.questPin==r.id and "Unpin" or "Pin")
        row.pin:SetEnabled(not not (M.active.hud and not r.unavailable))
        row.route:SetEnabled(not not (M.active.travel and r.x and ShortestPathForever and ShortestPathForever.API and ShortestPathForever.API.Navigate))
      end
    end
  end
  local function pin(id)
    db.questPin=id
    if id then page=1; M.dock("show") elseif M.updateDock then M.updateDock() end
    refresh()
  end
  function M.pinWatchedQuest(id)
    if blocked() or not watch[id] or not lookup(id) then return end
    if db.questPin==id then pin(nil) else pin(id) end
  end

  local function route(row)
    if blocked() or not row.data or not M.route then return end
    local r=lookup(row.data.id)
    if r then
      local m,x,y=destination(r,here(),{})
      if valid(m,x,y) and M.route(m,x,y,r.title) then return end
    end
    M.say("No route available. Check your quest map."); refresh()
  end
  local function buildRow(i)
    local row={}
    rows[i]=row
    local f=CreateFrame("Frame",nil,panel)
    row.frame=f
    f:SetPoint("TOPLEFT",16,-139-(i-1)*52); f:SetSize(578,49)
    local bg=f:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints(); M.paint(bg,.14,.14,.14,i%2==0 and .65 or .95)
    row.title=line(f,10,7,312,"GameFontNormal")
    row.note=line(f,10,26,312,"GameFontHighlightSmall")
    row.watch=M.btn(f,328,11,71,"Watch",function()
      local r=row.data
      if not r then return end
      if watch[r.id] then watch[r.id]=nil
      else
        local count=0
        for _ in pairs(watch) do count=count+1 end
        if count>=30 then M.say("Unwatch a quest before adding another."); return end
        watch[r.id]=r.title
      end
      refresh()
    end)
    row.pin=M.btn(f,404,11,78,"Pin",function()
      if blocked() or not row.data then return end
      if db.questPin==row.data.id then pin(nil) else pin(row.data.id) end
    end)
    row.route=M.btn(f,487,11,82,"Route",function() route(row) end)
    f:EnableMouse(true)
    f:SetScript("OnEnter",function()
      local r=row.data
      if not r then return end
      GameTooltip:SetOwner(f,"ANCHOR_RIGHT")
      GameTooltip:SetText(r.title.."  #"..r.id)
      GameTooltip:AddLine(r.details~="" and r.details or r.next,1,1,1,true)
      if r.x then
        local area=read(C_Map and C_Map.GetMapInfo,r.map)
        GameTooltip:AddLine(("%s  %.1f, %.1f"):format(area and area.name or "Map "..r.map,r.x*100,r.y*100),.3,.85,1)
      else GameTooltip:AddLine("No map point supplied by the client.",.9,.8,.5) end
      GameTooltip:Show()
    end)
    f:SetScript("OnLeave",function() GameTooltip:Hide() end)
  end
  M.actions.quests=function(initialFilter)
    if not panel then
      panel=M.panel("Quests","MRF   /   Quest Desk",586)
      for i,k in ipairs({"All","In zone","Active","Turn in","Watched"}) do
        filters[k]=M.btn(panel,16+(i-1)*69,52,66,k,function() filter=k; page=1; refresh() end)
      end
      search=M.entry(panel,368,52,155,64)
      local function find()
        query=search:GetText():lower():match("^%s*(.-)%s*$")
        search:ClearFocus(); page=1; refresh()
      end
      search:SetScript("OnEnterPressed",find)
      M.btn(panel,530,52,64,"Find",find)
      summary=line(panel,21,91,478)
      M.btn(panel,500,84,94,"Clear filters",function() search:SetText(""); filter="All"; find() end)
      line(panel,21,116,567,"GameFontHighlightSmall"):SetText("Watch quests for later. Pin one to the dock. Hover for all objectives.")
      for i=1,6 do buildRow(i) end
      prev=M.btn(panel,16,456,86,"Back",function() page=math.max(1,page-1); refresh() end)
      pages=line(panel,113,463,51)
      nextPage=M.btn(panel,166,456,86,"Next",function() page=page+1; refresh() end)
      clear=M.btn(panel,260,456,105,"Clear pin",function() pin(nil) end)
      M.btn(panel,370,456,119,"Stop MRF route",function() if M.cancelRoute and not blocked() then M.cancelRoute() end end):SetEnabled(not not M.active.travel)
      M.btn(panel,494,456,100,"Refresh",refresh)
      line(panel,21,505,100,"GameFontNormal"):SetText("This session")
      if M.worldOpen then
        watchMap=M.btn(panel,123,494,98,"Map watched",function() panel:Hide(); M.worldOpen(4) end)
      end
      if M.active.home and M.errandsOpen then
        errands=M.btn(panel,227,494,115,"Quest errands",function()
          panel:Hide()
          M.errandsOpen(2,nil,filter=="Watched")
        end)
      end
      if M.active.plan and M.rewardOpen then
        M.btn(panel,351,494,115,"Reward turn-ins",function() panel:Hide(); M.rewardOpen(4) end)
      end
      M.btn(panel,474,494,120,"Reset session",function() reset(); refresh() end)
      stats=line(panel,21,532,568)
      line(panel,21,558,568,"GameFontHighlightSmall"):SetText("Rates start after one minute. Reloading resets session totals.")
      panel:SetScript("OnUpdate",function(self,dt)
        self.elapsed=(self.elapsed or 0)+dt
        if self.elapsed>=5 then self.elapsed=0; stats:SetText(M.questStats()) end
      end)
      panel.elapsed=0
    end
    if initialFilter then search:SetText(""); filter,query,page=initialFilter,"",1 end
    panel:Show(); refresh()
  end
  local events=CreateFrame("Frame")
  local pending=false
  for _,e in ipairs({"PLAYER_LOGIN","PLAYER_XP_UPDATE","PLAYER_LEVEL_UP","QUEST_TURNED_IN","QUEST_LOG_UPDATE","ZONE_CHANGED_NEW_AREA","PLAYER_REGEN_ENABLED"}) do events:RegisterEvent(e) end
  events:SetScript("OnEvent",function(_,event,id)
    if event=="PLAYER_LOGIN" then reset(); return end
    if not started then reset() end
    if event=="QUEST_TURNED_IN" then
      turns=turns+1
      if id and not (issecretvalue and issecretvalue(id)) then
        watch[id]=nil
        if db.questPin==id then db.questPin=nil; if not blocked() and M.updateDock then M.updateDock() end end
      end
    end
    if pending then return end
    if event=="QUEST_LOG_UPDATE" and not (panel and panel:IsShown()) then return end
    pending=true
    C_Timer.After(.4,function()
      pending=false; sample()
      if not blocked() then
        refresh()
        if M.updateDock and event=="ZONE_CHANGED_NEW_AREA" then M.updateDock() end
      end
    end)
  end)
end)
