local _,M=...
local R=M.read
M.file("travel",function()
  local char=MRFCharacter
  char.itinerary=char.itinerary or {active=1,trips={{},{},{}}}
  local db=char.itinerary
  local owner="MRF Itinerary"
  local limit=12
  local view,first,allZones,sourceKind

  local function trip() return db.trips[db.active] end
  local function valid(p)
    return type(p)=="table" and type(p.name)=="string" and type(p.map)=="number" and p.map>0
      and type(p.x)=="number" and p.x>=0 and p.x<=1 and type(p.y)=="number" and p.y>=0 and p.y<=1
      and p.x+p.y>0
  end

  local function save(p)
    if not valid(p) then return false end
    local stops=trip()
    for _,old in ipairs(stops) do
      if old.map==p.map and old.name==p.name and math.abs(old.x-p.x)+math.abs(old.y-p.y)<.001 then
        return false
      end
    end
    if #stops>=limit then return false end
    stops[#stops+1]={map=p.map,x=p.x,y=p.y,name=p.name,zone=p.zone or ("Map "..p.map),
      icon=p.kind,detail=p.detail}
    return true
  end

  function M.itinerarySaveMany(points)
    local added=0
    for _,p in ipairs(points) do
      if #trip()>=limit then break end
      if save(p) then added=added+1 end
    end
    if view and view.frame:IsVisible() then view.refresh() end
    return added,#trip()
  end

  function M.itinerarySave(p)
    if save(p) then
      M.say("Added "..p.name.." to itinerary "..db.active..".")
      if view and view.frame:IsVisible() then view.refresh() end
      return true
    end
    M.say("Stop unavailable, already saved, or itinerary full (12 stops).")
  end

  local function api() return ShortestPathForever and ShortestPathForever.API or {} end
  local function status()
    local state=R(api().JourneyState)
    if type(state)=="table" then return state end
  end

  function M.launchItinerary()
    if R(InCombatLockdown) then return false,"Start the route after combat." end
    local route=api()
    local state=status()
    if type(route.NavigateRoute)~="function" or not state then return false,"Shortest Path's multi-stop route interface is unavailable." end
    if state.blocked or state.busy and state.owner~=owner then
      return false,"Shortest Path is busy. The active route was left alone."
    end
    local stops={}
    for i=first or 1,#trip() do
      local p=trip()[i]
      if valid(p) then stops[#stops+1]={map=p.map,x=p.x,y=p.y,title=p.name} end
    end
    if #stops==0 then return false,"Add stops to the itinerary first." end
    if R(route.NavigateRoute,owner,stops) then return true,"Started itinerary "..db.active.." with "..#stops.." stops." end
    return false,"Shortest Path declined these stops. Check the saved locations."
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
        detail=stopNote(p).."    •    Stop "..i}}
    end
    if #stops==0 then M.say("Add stops to map the itinerary."); return end
    if M.drawMap(stops) then view.frame:Hide() end
  end

  local function build(v)
    local rows={}
    if v.tab==1 then
      local stops=trip()
      rows[1]={"Itinerary "..db.active.."    •    "..#stops.." / "..limit.." stops",
        "Click to switch among three saved lists on this character.",function()
          db.active=db.active%#db.trips+1; first=1; v.page=1
        end}
      for i,p in ipairs(stops) do
        local marker=i==(first or 1) and "Start here    •    " or ""
        rows[#rows+1]={M.icon(icons[p.icon] or 134269)..marker..p.name,stopNote(p),function(mouse)
          if mouse=="RightButton" then table.remove(stops,i); first=1
          elseif R(IsShiftKeyDown) and i>1 then
            stops[i],stops[i-1]=stops[i-1],stops[i]; first=1
          else first=i end
        end,p.detail}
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
    else
      rows[1]={"Add current position","Save your current map position to this itinerary.",addHere}
      rows[2]={"Add active farming circuit","Copy saved stops from the Field Desk when available.",function()
        if not (M.active.home and char.desk) then M.say("Enable Dashboard and save a circuit first."); return end
        local count=0
        for _,p in ipairs(char.desk.circuits[char.desk.slot]) do if save(p) then count=count+1 end end
        M.say("Added "..count.." stops. Duplicate and excess stops were skipped.")
      end}
      rows[3]={"Open World atlas","Alt-click an atlas destination to add it. Shift-click still saves to a farming circuit.",function()
        v.frame:Hide(); M.worldOpen()
      end}
      if M.active.pack and M.supplyRunOpen then
        rows[4]={"Open merchant catalog","Alt-click a saved merchant to add it.",function()
          v.frame:Hide(); M.supplyRunOpen(4)
        end}
      end
    end
    local s=status()
    local state=not s and "Route status unavailable" or s.blocked and "Routing blocked"
      or s.busy and s.owner==owner and "MRF itinerary active"
      or s.busy and "Another route is active" or "Ready"
    return rows,"Itinerary "..db.active.."    •    "..state,
      v.tab==1 and "Click to start here. Shift-click moves up. Right-click removes. Launch preserves this order."
      or "Click a destination to add it. World atlas layer choices determine the available sources."
  end

  function M.itineraryOpen()
    if not view then
      view=M.sheet("Itinerary","MRF   /   Itinerary",{"Trip","Sources","Add stops"},build)
      M.btn(view.frame,276,489,101,"Launch",function()
        local _,message=M.launchItinerary()
        M.say(message); view.refresh()
      end)
      M.btn(view.frame,382,489,101,"Show map",showMap)
      M.btn(view.frame,490,489,101,"Stop route",function()
        local state=status()
        if state and state.owner==owner then R(api().Cancel,owner)
        else M.say("No active MRF itinerary to stop.") end
        view.refresh()
      end)
    end
    view.open(1)
  end
end)
