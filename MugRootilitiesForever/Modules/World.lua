local _,M=...
local R=M.read
local view,area,questRefreshPending
local kinds={"Farm","Quest","Vendor","Transit"}
local glyph={"F","Q","V","T"}
local tint={{.12,.38,.16,.96},{.55,.34,.03,.96},{.43,.15,.47,.96},{.05,.27,.48,.96}}
local function here() return R(C_Map and C_Map.GetBestMapForUnit,"player") end
local function valid(m,x,y)
  return type(m)=="number" and m>0 and type(x)=="number" and type(y)=="number" and x>=0 and y>=0 and x<=1 and y<=1 and x+y>0
end
local events=CreateFrame("Frame")
for _,event in ipairs({"MERCHANT_SHOW","QUEST_LOG_UPDATE","QUEST_TURNED_IN","ZONE_CHANGED_NEW_AREA"}) do
  events:RegisterEvent(event)
end
events:SetScript("OnEvent",function(_,event)
  if event~="MERCHANT_SHOW" then
    if not view or view.tab~=4 or not view.frame:IsVisible() or questRefreshPending then return end
    questRefreshPending=true
    C_Timer.After(.2,function()
      questRefreshPending=false
      if view.tab==4 and view.frame:IsVisible() then view.refresh() end
    end)
    return
  end
  local db=MRFCharacter and MRFCharacter.atlas
  if not db or not db.record then return end
  local m=here()
  local p=m and R(C_Map.GetPlayerMapPosition,m,"player")
  if not p then return end
  local x,y=R(function() return p:GetXY() end)
  local n=R(UnitName,"npc")
  if not n or not valid(m,x,y) then return end
  for i,s in ipairs(db.vendors) do
    if s.map==m and s.name==n and math.abs(s.x-x)+math.abs(s.y-y)<.01 then table.remove(db.vendors,i); break end
  end
  table.insert(db.vendors,1,{map=m,x=x,y=y,name=n})
  if #db.vendors>80 then table.remove(db.vendors) end
end)
local function settings()
  MRFCharacter.atlas=MRFCharacter.atlas or {vendors={},off={}}
  return MRFCharacter.atlas
end
function M.worldPoints()
  local db=settings()
  local list={}
  local function add(k,m,x,y,n,detail,transitKey)
    if db.off[k] or not valid(m,x,y) then return end
    local info=R(C_Map and C_Map.GetMapInfo,m)
    local zone=info and info.name or "Map "..m
    list[#list+1]={kind=k,layer=glyph[k],map=m,x=x,y=y,name=n,zone=zone,tint=tint[k],transitKey=transitKey,
      detail=detail.."    •    "..zone..(" %.1f, %.1f"):format(x*100,y*100)}
    return list[#list]
  end
  if M.active.meter and not db.off[1] then
    for _,a in ipairs(M.hotspots()) do
      local r=a.r
      add(1,r.map,r.x,r.y,r.name,r.heat.." loot units in "..r.runs.." runs")
    end
  end
  if M.active.quests and not db.off[2] then
    for _,q in ipairs(M.questPins()) do
      local point=add(2,q.map,q.x,q.y,q.name,q.detail)
      if point then point.watched,point.turnIn=q.watched,q.turnIn end
    end
  end
  local catalog=M.active.pack and M.supplyMerchants and M.supplyMerchants() or {}
  for _,s in ipairs(catalog) do add(3,s.map,s.x,s.y,s.name,"Saved supply catalog") end
  for _,s in ipairs(db.vendors) do
    local duplicate=false
    for _,entry in ipairs(catalog) do
      if entry.map==s.map and entry.name==s.name and math.abs(entry.x-s.x)+math.abs(entry.y-s.y)<.01 then
        duplicate=true; break
      end
    end
    if not duplicate then add(3,s.map,s.x,s.y,s.name,"Merchant visit") end
  end
  if M.active.hunter and not db.off[3] then
    local h=M.hunter.ammo
    local id,_,wrong=R(h and h.slot)
    if id and not wrong then
      for _,s in ipairs(R(h.vendors,id) or {}) do add(3,s.m,s.x/100,s.y/100,s.name,"Equipped ammo seller") end
    end
  end
  if M.active.transit then
    local t=R(GetServerTime)
    for _,s in ipairs(M.transitStops) do
      local d=t and M.depart(s.key,t)
      add(4,s.map,s.x/100,s.y/100,"To "..s.name,s.kind..(d and ("    •    Leaves in ~%ds"):format(d.leave) or ""),s.key)
    end
  end
  return list
end
local function display(list,map,first)
  local stops={}
  if first then stops[1]={r=first} end
  for _,p in ipairs(list) do if p.map==map and p~=first then stops[#stops+1]={r=p} end end
  if #stops==0 then M.say("No visible pins on this map. Check Layers or select a different zone."); return end
  if M.drawMap(stops) then view.frame:Hide() end
end
local function locationRow(p,list)
  return {p.layer.."    •    "..p.name,p.detail,function(mouse)
    if M.itinerarySave and R(IsAltKeyDown) then M.itinerarySave(p); return end
    if M.saveStop and R(IsShiftKeyDown) then M.saveStop(p); return end
    if mouse=="RightButton" then display(list,p.map,p) else M.navigateStop(p) end
  end}
end

local function watchedPoints(list,map)
  local watched={}
  for _,p in ipairs(list) do
    if p.watched then watched[#watched+1]=p end
  end
  table.sort(watched,function(a,b)
    if (a.map==map)~=(b.map==map) then return a.map==map end
    if a.turnIn~=b.turnIn then return a.turnIn end
    if a.zone~=b.zone then return a.zone<b.zone end
    if a.name~=b.name then return a.name<b.name end
    if a.map~=b.map then return a.map<b.map end
    if a.x~=b.x then return a.x<b.x end
    return a.y<b.y
  end)
  return watched
end

local function build(v)
  local db,rows=settings(),{}
  local list=M.worldPoints()
  local map=area or here()
  local info=map and R(C_Map and C_Map.GetMapInfo,map)
  local top=info and info.name or "Map "..(map or "?")
  local foot="Click for directions. Right-click to map. Alt-click to add to Itinerary."
  v.map:SetShown(v.tab==1 or v.tab==4)
  if v.tab==1 then
    v.points=list
    for _,p in ipairs(list) do
      if p.map==map then rows[#rows+1]=locationRow(p,list) end
    end
    top=top.."    •    "..#rows.." points"
    if #rows==0 then rows[1]={"No locations on this map","Check Zones or Layers. Farm and quest pins need visible coordinates."} end
  elseif v.tab==2 then
    local zones={}
    for _,p in ipairs(list) do
      local z=zones[p.map] or {name=p.zone,n=0}
      z.n=z.n+1; zones[p.map]=z
    end
    for id,z in pairs(zones) do
      rows[#rows+1]={z.name,z.n.." points",function() area=id; v.select(1) end}
    end
    table.sort(rows,function(a,b) return a[1]<b[1] end)
    table.insert(rows,1,{"Follow my zone","Return to the current map.",function() area=nil; v.select(1) end})
    foot="Select a zone, then choose Show map. The list follows enabled layers."
  elseif v.tab==4 then
    local current=here()
    local watched=watchedPoints(list,current)
    v.points=watched
    local nearby=0
    for _,p in ipairs(watched) do
      if p.map==current then nearby=nearby+1 end
      rows[#rows+1]=locationRow(p,watched)
    end
    top=("%d mapped watched quests    •    %d on this map"):format(#rows,nearby)
    if #rows==0 then
      local note=db.off[2] and "Enable Quest under Layers to show quest pins."
        or "Watch quests in Quest Desk. Visible map coordinates are required."
      rows[1]={"No watched quest pins",note}
    end
  else
    for k,n in ipairs(kinds) do
      rows[k]={glyph[k].."    •    "..n.."    •    "..(db.off[k] and "Hidden" or "Shown"),
        ({"Saved single-source loot cells","Quest log destinations","Recorded visits and matching Hunter ammo sellers","Transport stops and estimated departures"})[k],
        function() db.off[k]=not db.off[k] or nil end}
    end
    rows[5]={"Record merchant visits    •    "..(db.record and "On" or "Off"),"Save up to 80 merchant names and your position when the shop opens.",function() db.record=not db.record end}
    foot="Saved per character. Reopen Show map after changing layers. Right-click any pin to clear."
  end
  return rows,top,foot
end
function M.worldOpen(tab)
  if not view then
    view=M.sheet("World","MRF   /   World atlas",{"Locations","Zones","Layers","Watched quests"},build)
    view.map=M.btn(view.frame,278,489,150,"Show map",function() display(view.points,view.tab==4 and here() or area or here()) end)
    if M.active.travel and M.itineraryOpen then
      M.btn(view.frame,435,489,157,"Itinerary",function() view.frame:Hide(); M.itineraryOpen() end)
    else M.btn(view.frame,440,489,152,"Refresh",view.refresh) end
  end
  area=nil; view.open(tab or 1)
end
