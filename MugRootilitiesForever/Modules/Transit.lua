local _,M=...
M.file("transit",function()
  local db=MRFCharacter.transit or {}
  MRFCharacter.transit=db
  local stops,view={},nil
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
          stops[#stops+1]={key=key,kind=kind,name=e[i],zone=info and info.name or "Map "..e[1],map=e[1],x=e[2],y=e[3]}
        end
      end
    end
  end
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
  local function times(s,t)
    local d=M.depart(s.key,t)
    return (d.wait==0 and "|cff95e070Docked|r" or "Arrives "..clock(d.wait)).."    Leaves "..clock(d.leave).."    ±"..d.error.."s"
  end
  local function map() return M.read(C_Map and C_Map.GetBestMapForUnit,"player") end
  M.transitStops=stops
  local function build(v)
    local rows={}
    local here,t=map(),M.read(GetServerTime)
    v.auto:SetText(db.auto and "Nearby on" or "Nearby off")
    for _,s in ipairs(stops) do
      if v.tab==2 or v.tab==1 and s.map==here or v.tab==3 and db[s.key] then
        local function selectStop(mouse)
          if mouse=="RightButton" then db[s.key]=not db[s.key]; return end
          if M.itinerarySave and M.read(IsAltKeyDown) then
            M.itinerarySave({map=s.map,x=s.x/100,y=s.y/100,zone=s.zone,name="Dock to "..s.name,kind=4})
            return
          end
          if not M.route or not M.route(s.map,s.x/100,s.y/100,"Dock to "..s.name) then
            M.say(("%s  %.1f, %.1f"):format(s.zone,s.x,s.y))
          end
        end
        rows[#rows+1]={M.icon(icons[s.kind])..(db[s.key] and "|cffffdd73* |r" or "")..s.zone.."  >  "..s.name,
          t and times(s,t) or "Waiting for server clock",selectStop,
          ("%s   •   %.1f, %.1f\n%s"):format(s.kind,s.x,s.y,t and times(s,t) or "")}
      end
    end
    return rows,#rows>0 and "Estimated from server time   •   "..#rows.." connections" or "No matches. Try All routes.",
      "Click to route. Alt-click to add to Itinerary. Right-click to favorite."
  end
  M.actions.transit=function()
    if not view then
      view=M.sheet("Transit","MRF   /   Transit Board",{"Current map","All routes","Favorites"},build)
      view.auto=M.btn(view.frame,279,489,142,"Nearby off",function() db.auto=not db.auto; view.refresh(); if not db.auto then M.hudShow(strip,false) end end)
      M.btn(view.frame,426,489,164,"Travel",function() if M.active.travel then view.frame:Hide(); M.action("travel") end end)
    end
    view.open(1)
  end
  local function tick()
    if view and view.frame:IsShown() then view.refresh() end
    if not db.auto or M.read(InCombatLockdown) then M.hudShow(strip,false); return end
    local here,t=map(),M.read(GetServerTime)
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
  C_Timer.NewTicker(1,tick)
end)
