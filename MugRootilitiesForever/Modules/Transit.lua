local _,M=...
M.file("transit",function()
  local db=MRFCharacter.transit or {}
  MRFCharacter.transit=db
  local stops,byKey,view,pinned={},{},nil,nil
  local strip=M.strip("MRFTransitStrip",db,338,65,0,198)
  local one=M.flat(strip,10,9,318,"GameFontNormal")
  local two=M.flat(strip,10,29,318,"GameFontHighlightSmall")
  local three=M.flat(strip,10,46,318,"GameFontHighlightSmall")
  local icons={ship=134269,zeppelin=132261,tram=134063,air=132261}
  for kind,entries in pairs(M.stops) do
    for _,e in ipairs(entries) do
      for i=4,#e do
        local key=e[1]..":"..e[i]
        if M.times.at[key] then
          local info=M.read(C_Map and C_Map.GetMapInfo,e[1])
          local stop={key=key,kind=kind,name=e[i],zone=info and info.name or "Map "..e[1],map=e[1],x=e[2],y=e[3]}
          stops[#stops+1]=stop
          byKey[key]=stop
          if db.pinned==key then pinned=stop end
        end
      end
    end
  end
  if not pinned then db.pinned=nil end
  table.sort(stops,function(a,b) return a.key<b.key end)
  function M.depart(key,now)
    local best
    for _,ref in ipairs(M.times.at[key] or {}) do
      local r=M.times.routes[ref[1]]
      local a,d=unpack(r[ref[2]])
      local phase=(now%4294967.296)%r.period
      local leave=(d-phase)%r.period
      local wait=math.max(0,leave-(d-a)%r.period)
      if not best or leave<best.leave then best={wait=wait,leave=leave,error=r.q} end
    end
    return best
  end
  local function clock(v) return ("%d:%02d"):format(math.floor(v/60),math.floor(v%60)) end
  local function times(s,t,short)
    if not t then return "Waiting for server clock" end
    local d=M.depart(s.key,t)
    local departure="Leaves "..clock(d.leave).." ±"..d.error.."s"
    if short then return departure end
    return (d.wait==0 and "|cff95e070Docked|r" or "Arrives "..clock(d.wait)).."    "..departure
  end

  function M.transitForStop(p)
    if not p then return end
    if p.transitKey then
      local s=byKey[p.transitKey]
      if s and p.map==s.map then return s end
      return
    end
    if (p.icon or p.kind)~=4 or type(p.x)~="number" or type(p.y)~="number" then return end
    for _,s in ipairs(stops) do
      if p.map==s.map and (p.name=="To "..s.name or p.name=="Dock to "..s.name)
        and math.abs(p.x-s.x/100)+math.abs(p.y-s.y/100)<.001 then return s end
    end
  end

  M.transitTimes=times
  local function map() return M.read(C_Map and C_Map.GetBestMapForUnit,"player") end
  M.transitStops=stops
  local function updateHUD()
    if not (pinned or db.auto) or M.read(InCombatLockdown) then M.hudShow(strip,false); return end
    local t=M.read(GetServerTime)
    if pinned then
      one:SetText(M.icon(icons[pinned.kind]).."Pinned departure    •    "..pinned.zone)
      two:SetText("To "..pinned.name)
      three:SetText(times(pinned,t))
      M.hudShow(strip,true)
      return
    end
    local here=map()
    local pos=here and M.read(C_Map.GetPlayerMapPosition,here,"player")
    local x,y=M.read(pos and pos.GetXY,pos)
    local near={}
    if t and x and y then
      for _,s in ipairs(stops) do
        if s.map==here and (100*x-s.x)^2+(100*y-s.y)^2<1 then near[#near+1]=s end
      end
    end
    M.hudShow(strip,#near>0)
    if #near>0 then
      one:SetText(M.icon(icons[near[1].kind]).."Departures   •   "..near[1].zone)
      for i,label in ipairs({two,three}) do
        local s=near[i]
        label:SetText(s and (s.name:match("^[^,]+").."   "..times(s,t)) or "")
      end
    end
  end

  local function setPin(stop)
    pinned=stop
    db.pinned=stop and stop.key or nil
    updateHUD()
  end

  function M.pinTransitStop(stop)
    setPin(stop)
    if view and view.frame:IsVisible() then view.refresh() end
  end

  local function build(v)
    local rows={}
    local here,t=map(),M.read(GetServerTime)
    v.auto:SetText(db.auto and "Nearby on" or "Nearby off")
    for _,s in ipairs(stops) do
      if v.tab==2 or v.tab==1 and s.map==here or v.tab==3 and db[s.key] or v.tab==4 and pinned==s then
        local function selectStop(mouse)
          if mouse=="RightButton" then db[s.key]=not db[s.key]; return end
          if M.itinerarySave and M.read(IsAltKeyDown) then
            M.itinerarySave({map=s.map,x=s.x/100,y=s.y/100,zone=s.zone,name="Dock to "..s.name,kind=4,transitKey=s.key})
            return
          end
          if M.read(IsShiftKeyDown) then
            if pinned==s then setPin(nil) else setPin(s) end
            return
          end
          if not M.route or not M.route(s.map,s.x/100,s.y/100,"Dock to "..s.name) then
            M.say(("%s  %.1f, %.1f"):format(s.zone,s.x,s.y))
          end
        end
        rows[#rows+1]={M.icon(icons[s.kind])..(pinned==s and "|cff95e070Pinned|r  " or "")..(db[s.key] and "|cffffdd73* |r" or "")..s.zone.."  >  "..s.name,
          times(s,t),selectStop,
          ("%s   •   %.1f, %.1f\n%s"):format(s.kind,s.x,s.y,t and times(s,t) or "")}
      end
    end
    if v.tab==4 then
      if pinned then
        rows[#rows+1]={"Clear pinned departure","Return to the Nearby setting.",function() setPin(nil) end}
      else rows[1]={"No pinned departure","Shift-click any route to pin its timetable estimate.",function() v.select(2) end} end
      return rows,"Pinned departure    •    Server-time estimate","Click the route for directions. Shift-click it to unpin."
    end
    return rows,#rows>0 and "Estimated from server time   •   "..#rows.." connections" or "No matches. Try All routes.",
      "Click to route. Shift-click to pin. Alt-click to save. Right-click to favorite."
  end
  M.actions.transit=function(tab)
    if not view then
      view=M.sheet("Transit","MRF   /   Transit Board",{"Current map","All routes","Favorites","Pinned"},build)
      view.auto=M.btn(view.frame,279,489,142,"Nearby off",function() db.auto=not db.auto; view.refresh(); updateHUD() end)
      M.btn(view.frame,426,489,164,"Travel",function() if M.active.travel then view.frame:Hide(); M.action("travel") end end)
    end
    view.open(tab or 1)
  end
  strip:SetScript("OnMouseUp",function(_,button)
    if button=="RightButton" then M.actions.transit(pinned and 4 or 1) end
  end)
  local function tick()
    if view and view.frame:IsShown() then view.refresh() end
    updateHUD()
  end
  C_Timer.NewTicker(1,tick)
end)
