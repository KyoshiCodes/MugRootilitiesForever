-- MRF integration, modified 2026-12-12. See CREDITS.md and module notices.
local _, M = ...
M.file("hunter", function(...)
-- Hunter Forever: beast pins on the world map. Our own frames on the map canvas; no Blizzard frame is changed.
-- Copyright (C) 2026 Memarised. GPL-3.0, see LICENSE.txt. Data from ForeverDB.net (https://foreverdb.net).
local _, ns = ...
local L, N = ns.L, ns.N
local P = ns.pets
local F, SPOT = ns.F, ns.SPOT

local U = ns.ui
local pool, used = {}, 0
-- [mapID] = { {id, m, x, y, px, py, n, approx}, ... }; rebuilt when ns.rev says the beasts changed.
-- m, x, y = the zone and the spot in it; px, py = where the icon goes on the map being looked at.
local byMap, byMapRev
local wide = {}        -- [bigger mapID] = the pins of every zone inside it, placed on that map (continent, world)

local function index()
  byMap, byMapRev, wide = {}, ns.rev, {}
  local function add(m, pin)
    byMap[m] = byMap[m] or {}
    table.insert(byMap[m], pin)
  end
  for id, b in pairs(ns.beasts) do
    -- every area the beast spawns in (biggest first), then the data's spots for zones without areas
    local covered = {}
    local sp = ns.spawns and ns.spawns[id]
    if sp then
      for _, z in ipairs(sp) do
        local m = z[1]
        covered[m] = true
        local areas = math.floor((#z - 1) / 3)
        for i = 2, #z, 3 do
          add(m, { id = id, m = m, x = z[i], y = z[i + 1], px = z[i], py = z[i + 1], n = z[i + 2], area = true, first = i == 2, areas = areas })
        end
      end
    end
    local w = b[F.SPOTS]
    for i = 1, #w, SPOT do
      local m = w[i]
      if not covered[m] then
        add(m, { id = id, m = m, x = w[i + 1], y = w[i + 2], px = w[i + 1], py = w[i + 2], n = w[i + 3], approx = w[i + 4] == 1, first = true })
      end
    end
  end
end

-- ---------------------------------------------------------------- zones on a bigger map (continent, world)
-- maprects begin (tools/maprects.py, Forever client UiMap + UiMapAssignment build UiMapAssignment-1.60.1.71037.csv)
-- [map] = { [bigger map] = { left, right, top, bottom } as parts of the bigger map }
local RECTS = {
[1411]={[947]={0.23812,0.35594,0.43509,0.55292},[1414]={0.51710,0.66078,0.44803,0.59171}},
[1412]={[947]={0.13915,0.27628,0.48662,0.62374},[1414]={0.39640,0.56363,0.51087,0.67807}},
[1413]={[947]={0.13595,0.36174,0.44164,0.66748},[1414]={0.39249,0.66786,0.45601,0.73140}},
[1414]={[947]={-0.18589,0.63409,0.06768,0.88774}},
[1415]={[947]={0.37148,1.15916,0.08150,0.86910}},
[1416]={[947]={0.71199,0.77464,0.28176,0.34441},[1415]={0.43229,0.51184,0.25426,0.33380}},
[1417]={[947]={0.74891,0.82947,0.33657,0.41712},[1415]={0.47917,0.58144,0.32386,0.42613}},
[1418]={[947]={0.77604,0.83171,0.52977,0.58543},[1415]={0.51361,0.58428,0.56916,0.63982}},
[1419]={[947]={0.75730,0.83227,0.68674,0.76170},[1415]={0.48982,0.58499,0.76847,0.86364}},
[1420]={[947]={0.66164,0.76276,0.20330,0.30441},[1415]={0.36837,0.49675,0.15465,0.28302}},
[1421]={[947]={0.65232,0.74630,0.27616,0.37014},[1415]={0.35654,0.47585,0.24716,0.36648}},
[1422]={[947]={0.72019,0.81641,0.21911,0.31532},[1415]={0.44271,0.56487,0.17471,0.29687}},
[1423]={[947]={0.78001,0.87627,0.20820,0.30441},[1415]={0.51864,0.64086,0.16086,0.28302}},
[1424]={[947]={0.70565,0.77725,0.31867,0.39027},[1415]={0.42424,0.51515,0.30113,0.39204}},
[1425]={[947]={0.76476,0.85091,0.28287,0.36902},[1415]={0.49929,0.60867,0.25568,0.36506}},
[1426]={[947]={0.68919,0.79940,0.46222,0.57242},[1415]={0.40335,0.54327,0.48340,0.62331}},
[1427]={[947]={0.73674,0.78667,0.53683,0.58676},[1415]={0.46372,0.52711,0.57812,0.64151}},
[1428]={[947]={0.73548,0.80103,0.56809,0.63360},[1415]={0.46212,0.54534,0.61781,0.70099}},
[1429]={[947]={0.69516,0.77283,0.59857,0.67626},[1415]={0.41093,0.50953,0.65652,0.75515}},
[1430]={[947]={0.74816,0.80411,0.66325,0.71919},[1415]={0.47822,0.54924,0.73864,0.80966}},
[1431]={[947]={0.71087,0.77129,0.65822,0.71863},[1415]={0.43087,0.50758,0.73224,0.80895}},
[1432]={[947]={0.77413,0.83585,0.48271,0.54445},[1415]={0.51119,0.58955,0.50941,0.58780}},
[1433]={[947]={0.76714,0.81572,0.61990,0.66849},[1415]={0.50231,0.56398,0.68359,0.74529}},
[1434]={[947]={0.67982,0.82261,0.70695,0.84973},[1415]={0.39145,0.57274,0.79412,0.97541}},
[1435]={[947]={0.77926,0.83059,0.65500,0.70632},[1415]={0.51770,0.58286,0.72816,0.79332}},
[1436]={[947]={0.66201,0.74033,0.64759,0.72590},[1415]={0.36885,0.46828,0.71875,0.81818}},
[1437]={[947]={0.73823,0.83077,0.40419,0.49670},[1415]={0.46561,0.58310,0.40971,0.52716}},
[1438]={[947]={0.10939,0.22285,0.10006,0.21350},[1414]={0.36011,0.49847,0.03948,0.17782}},
[1439]={[947]={0.12884,0.27479,0.21698,0.36294},[1414]={0.38383,0.56182,0.18206,0.36005}},
[1440]={[947]={0.15651,0.28500,0.33934,0.46782},[1414]={0.41757,0.57428,0.33126,0.48794}},
[1441]={[947]={0.20405,0.30209,0.62813,0.72618},[1414]={0.47554,0.59511,0.68342,0.80299}},
[1442]={[947]={0.12207,0.23088,0.39804,0.50689},[1414]={0.37557,0.50827,0.40285,0.53558}},
[1443]={[947]={0.10006,0.20024,0.48043,0.58064},[1414]={0.34873,0.47090,0.50331,0.62551}},
[1444]={[947]={0.07314,0.22800,0.57465,0.72952},[1414]={0.31590,0.50476,0.61821,0.80707}},
[1445]={[947]={0.21612,0.33310,0.56350,0.68050},[1414]={0.49026,0.63293,0.60462,0.74728}},
[1446]={[947]={0.19926,0.35301,0.69192,0.84568},[1414]={0.46971,0.65721,0.76121,0.94871}},
[1447]={[947]={0.26741,0.38040,0.31698,0.43001},[1414]={0.55282,0.69062,0.30401,0.44183}},
[1448]={[947]={0.15781,0.28593,0.25709,0.38523},[1414]={0.41916,0.57541,0.23098,0.38723}},
[1449]={[947]={0.18251,0.26495,0.69498,0.77744},[1414]={0.44928,0.54982,0.76495,0.86549}},
[1450]={[947]={0.22517,0.27660,0.21169,0.26315},[1414]={0.50130,0.56403,0.17561,0.23836}},
[1451]={[947]={0.13785,0.21547,0.69470,0.77235},[1414]={0.39481,0.48947,0.76461,0.85929}},
[1452]={[947]={0.20145,0.35965,0.21029,0.36851},[1414]={0.47237,0.66531,0.17391,0.36685}},
[1453]={[947]={0.69096,0.72984,0.60046,0.63934},[1415]={0.40560,0.45496,0.65891,0.70827}},
[1454]={[947]={0.27640,0.30766,0.41953,0.45080},[1414]={0.56379,0.60190,0.42905,0.46718}},
[1455]={[947]={0.74548,0.76318,0.48545,0.50316},[1415]={0.47482,0.49728,0.51289,0.53538}},
[1456]={[947]={0.18288,0.20613,0.52395,0.54721},[1414]={0.44973,0.47809,0.55638,0.58475}},
[1457]={[947]={0.12892,0.15250,0.15330,0.17689},[1414]={0.38392,0.41268,0.10441,0.13318}},
[1458]={[947]={0.70998,0.73145,0.26907,0.29055},[1415]={0.42974,0.45700,0.23815,0.26543}},
[1463]={[947]={0.50760,0.99536,0.13687,0.86843},[1415]={0.17281,0.79205,0.07030,0.99915}},
[1464]={[947]={-0.05005,0.49230,0.07870,0.89231},[1414]={0.16567,0.82709,0.01345,1.00557}},
[2482]={[947]={0.21495,0.29234,0.28481,0.36218},[1414]={0.48885,0.58322,0.26477,0.35912}},
[2548]={[947]={0.77185,0.88038,0.54914,0.65766},[1415]={0.50829,0.64607,0.59375,0.73153}},
[2652]={[947]={0.14927,0.19495,0.55905,0.60473},[1414]={0.40874,0.46445,0.59918,0.65489}},
}
-- [map] = parent map, and map type (1 world, 2 continent, 3 zone, 4 dungeon, ...)
local PARENT = {[1411]=1414,[1412]=1414,[1413]=1414,[1414]=947,[1415]=947,[1416]=1415,[1417]=1415,[1418]=1415,[1419]=1415,[1420]=1415,[1421]=1415,[1422]=1415,[1423]=1415,[1424]=1415,[1425]=1415,[1426]=1415,[1427]=1415,[1428]=1415,[1429]=1415,[1430]=1415,[1431]=1415,[1432]=1415,[1433]=1415,[1434]=1415,[1435]=1415,[1436]=1415,[1437]=1415,[1438]=1414,[1439]=1414,[1440]=1414,[1441]=1414,[1442]=1414,[1443]=1414,[1444]=1414,[1445]=1414,[1446]=1414,[1447]=1414,[1448]=1414,[1449]=1414,[1450]=1414,[1451]=1414,[1452]=1414,[1453]=1415,[1454]=1414,[1455]=1415,[1456]=1414,[1457]=1414,[1458]=1415,[1459]=1424,[1460]=1413,[1461]=1417,[2482]=1414,[2521]=947,[2524]=1414,[2548]=1415,[2652]=1414}
local KIND = {[947]=1,[1411]=3,[1412]=3,[1413]=3,[1414]=2,[1415]=2,[1416]=3,[1417]=3,[1418]=3,[1419]=3,[1420]=3,[1421]=3,[1422]=3,[1423]=3,[1424]=3,[1425]=3,[1426]=3,[1427]=3,[1428]=3,[1429]=3,[1430]=3,[1431]=3,[1432]=3,[1433]=3,[1434]=3,[1435]=3,[1436]=3,[1437]=3,[1438]=3,[1439]=3,[1440]=3,[1441]=3,[1442]=3,[1443]=3,[1444]=3,[1445]=3,[1446]=3,[1447]=3,[1448]=3,[1449]=3,[1450]=3,[1451]=3,[1452]=3,[1453]=3,[1454]=3,[1455]=3,[1456]=3,[1457]=3,[1458]=3,[1459]=6,[1460]=6,[1461]=6,[1463]=2,[1464]=2,[2482]=3,[2521]=3,[2524]=6,[2548]=3,[2652]=3,[2665]=3}
-- maprects end
local parentOf = {}
ns.mapRects = RECTS        -- for the tests
local function parent(m)
  if PARENT[m] then return PARENT[m] end            -- the client's own table, baked: no need to ask the game
  local p = parentOf[m]
  if p == nil then
    p = false
    pcall(function()
      local i = C_Map.GetMapInfo(m)
      local v = i and ns.num(i.parentMapID)
      if v and v > 0 and v ~= m then p = v end
    end)
    parentOf[m] = p
  end
  return p or nil
end
local function inside(z, top)
  local p = parent(z)
  for _ = 1, 6 do
    if not p then return false end
    if p == top then return true end
    p = parent(p)
  end
  return false
end
-- Where map z lies on the bigger map top: left, right, top, bottom as parts of that map (0..1), or nothing
-- when the game cannot say.
local function rect(z, top)
  local r = RECTS[z] and RECTS[z][top]
  if r then return r[1], r[2], r[3], r[4] end
  local a, b, c, d
  pcall(function() a, b, c, d = C_Map.GetMapRectOnMap(z, top) end)
  a, b, c, d = ns.num(a), ns.num(b), ns.num(c), ns.num(d)
  if not (a and b and c and d and b > a and d > c) then
    a = nil
    -- the same answer by way of world positions, for a client without the call above
    pcall(function()
      local cont, tl = C_Map.GetWorldPosFromMapPos(z, CreateVector2D(0, 0))
      local _, br = C_Map.GetWorldPosFromMapPos(z, CreateVector2D(1, 1))
      local _, p1 = C_Map.GetMapPosFromWorldPos(cont, tl, top)
      local _, p2 = C_Map.GetMapPosFromWorldPos(cont, br, top)
      local x1, y1 = p1:GetXY()
      local x2, y2 = p2:GetXY()
      a, b, c, d = ns.num(x1), ns.num(x2), ns.num(y1), ns.num(y2)
    end)
  end
  if a and b and c and d and b > a and d > c and a > -0.5 and b < 1.5 and c > -0.5 and d < 1.5 then return a, b, c, d end
end
local function place(z, top, depth)
  local a, b, c, d = rect(z, top)
  if a then return a, b, c, d end
  -- not answered in one step: go by way of the map in between (zone -> continent -> world)
  depth = depth or 0
  local p = parent(z)
  if not p or p == top or depth > 4 then return end
  local a1, b1, c1, d1 = rect(z, p)
  if not a1 then return end
  local a2, b2, c2, d2 = place(p, top, depth + 1)
  if not a2 then return end
  local w, h = b2 - a2, d2 - c2
  return a2 + a1 * w, a2 + b1 * w, c2 + c1 * h, c2 + d1 * h
end
-- The continent a map belongs to (or the map itself when it is one).
local contOf = {}
local function continent(m)
  local v = contOf[m]
  if v == nil then
    v = false
    local cur = m
    for _ = 1, 8 do
      local t = KIND[cur]
      if not t then pcall(function() local i = C_Map.GetMapInfo(cur); t = i and ns.num(i.mapType) end) end
      if t == 2 then v = cur; break end
      cur = parent(cur)
      if not cur then break end
    end
    contOf[m] = v
  end
  return v or nil
end
-- Where zone z lies on map m when m is not its parent (a city map that also shows the zones around it,
-- like Forever's Orgrimmar map): the game's own answer, any size, as long as it is a real rectangle.
-- The game only answers "zone on a map it lies inside" (zone -> continent), not "zone on the zone next door", so
-- both are placed on their continent and z is read off m's rectangle there. Forever's zone maps show the zones
-- around them (Hillsbrad shows the Hinterlands and Arathi), and their beasts belong on that picture too.
local function overlap(z, m, mc)
  local a, b, c, d
  pcall(function() a, b, c, d = C_Map.GetMapRectOnMap(z, m) end)
  a, b, c, d = ns.num(a), ns.num(b), ns.num(c), ns.num(d)
  if not (a and b and c and d and b > a and d > c) and mc then
    a = nil
    local za, zb, zc, zd = place(z, mc[5])
    if za then
      local w, h = mc[2] - mc[1], mc[4] - mc[3]
      a, b, c, d = (za - mc[1]) / w, (zb - mc[1]) / w, (zc - mc[3]) / h, (zd - mc[3]) / h
    end
  end
  if a and b and c and d and b > a and d > c and b > 0 and a < 1 and d > 0 and c < 1 then return a, b, c, d end
end
local function widePins(m)
  local list = wide[m]
  if list then return list end
  list = { zones = 0 }
  local cm = continent(m)
  -- where the map being looked at lies on its continent, for the zones next door
  local mc
  if cm and cm ~= m then
    local a, b, c, d = place(m, cm)
    if a then mc = { a, b, c, d, cm } end
  end
  for z, pins in pairs(byMap) do
    if z ~= m then
      local a, b, c, d
      if inside(z, m) then a, b, c, d = place(z, m)
      elseif cm and continent(z) == cm then a, b, c, d = overlap(z, m, mc) end
      if a then
        local n0 = #list
        for _, pin in ipairs(pins) do
          local px, py = (a + pin.x / 100 * (b - a)) * 100, (c + pin.y / 100 * (d - c)) * 100
          if px >= 0 and px <= 100 and py >= 0 and py <= 100 then       -- only what is on the picture
            list[#list + 1] = { id = pin.id, m = z, x = pin.x, y = pin.y, n = pin.n, approx = pin.approx, far = true,
              first = pin.first, area = pin.area, areas = pin.areas, px = px, py = py }
          end
        end
        if #list > n0 then list.zones = list.zones + 1 end
      end
    end
  end
  -- kept only once the game answered: right after login it may not know the maps yet
  if list.zones > 0 or mc then wide[m] = list end
  return list
end

local function canvas()
  local sc = WorldMapFrame and WorldMapFrame.ScrollContainer
  return sc and sc.Child, sc
end

local function makePin(onto)
  local p = CreateFrame("Button", nil, onto)
  p.ring = p:CreateTexture(nil, "BACKGROUND"); p.ring:SetAllPoints()
  p.icon = p:CreateTexture(nil, "ARTWORK")
  p.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  -- a round cut-out, so a bare icon has no square frame of its own
  pcall(function()
    local mask = p:CreateMaskTexture()
    mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    -- only when the client really has that picture: a mask that failed to load would hide the whole icon
    if mask:GetTexture() then
      mask:SetAllPoints(p.icon)
      p.icon:AddMaskTexture(mask)
    end
  end)
  p.mark =p:CreateFontString(nil, "OVERLAY"); p.mark:SetFont(ns.ui.FONT, 11, "OUTLINE"); p.mark:SetPoint("TOPRIGHT", 3, 4)
  p:SetScript("OnEnter", function(self)
    P.beastTooltip(self, self.pin.id)
    if self.pin.far then GameTooltip:AddLine(ns.zoneName(self.pin.m), 1, 0.82, 0) end
    local focus = ns.pinFocus == self.pin.id
    if self.pin.n > 1 then GameTooltip:AddLine(L("%d spawns around here", self.pin.n), 0.8, 0.8, 0.8)
    elseif self.pin.area then GameTooltip:AddLine(L("One spawn here"), 0.8, 0.8, 0.8) end
    local more = (self.pin.areas or 1) > 1
    if not focus and more then
      GameTooltip:AddLine(self.pin.far and L("Lives in %d places in that zone", self.pin.areas)
        or L("Lives in %d places in this zone", self.pin.areas), 0.4, 1, 0.4)
    end
    if focus then GameTooltip:AddLine(L("Click: arrow here.  Right-click: details."), 0.6, 0.6, 0.6)
    else GameTooltip:AddLine(L("Click: show every place it lives.  Right-click: details."), 0.6, 0.6, 0.6) end
    GameTooltip:Show()
  end)
  p:SetScript("OnLeave", function() GameTooltip:Hide() end)
  p:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  p:SetScript("OnClick", function(self, button)
    if button == "RightButton" then P.openBeast(self.pin.id)
    elseif ns.pinFocus ~= self.pin.id then
      -- first click: only this beast, every place it lives; the next click on one of them sets the arrow
      ns.pinFocus = self.pin.id
      if ns.pinSwitchLabel then ns.pinSwitchLabel() end
      ns.drawPins()
      if self:IsShown() and self:GetScript("OnEnter") then self:GetScript("OnEnter")(self) end
    else ns.waypoint(self.pin.m, self.pin.x, self.pin.y, ns.beasts[self.pin.id][1]) end
  end)
  return p
end

function ns.mapZoom(c, sc)
  local zoom
  local a, b = ns.num(c:GetEffectiveScale()), ns.num(sc:GetEffectiveScale())
  if a and b and a > 0 and b > 0 then zoom = a / b end
  if not zoom and sc.GetCanvasScale then
    local ok, v = pcall(sc.GetCanvasScale, sc)
    if ok and ns.num(v) and v > 0 then zoom = v end
  end
  return zoom or 1
end

-- Which beasts get an icon: the level choice, then the filters of the panel on the map button.
local function wanted(pin, my)
  if ns.pinFocus then return pin.id == ns.pinFocus end
  -- everything at once would bury the map: one icon per beast and zone (its biggest group); a click shows the rest
  if not pin.first then return false end
  local db = ns.db
  if not db.pinsOn then return false end
  local b = ns.beasts[pin.id]
  -- a beast with no known level (0) is never hidden by level: nothing says it is out of your range
  if b[F.LO] > 0 then
    if db.pins == "tame" then if b[F.LO] > my then return false end
    elseif db.pins ~= "all" then if not (b[F.LO] <= my and b[F.HI] >= my - 5) then return false end end
  end
  if db.pinFam and db.pinFam[b[F.FAM]] then return false end
  if db.pinRare and not (ns.isRare(b)) then return false end
  if db.pinNew and db.tamed[pin.id] then return false end
  return true
end

local filter           -- the filter panel, made on first use

-- The bar at the top of the map while one beast is shown: says which, and a click brings the others back.
local back
local function focusBar()
  local sc = WorldMapFrame.ScrollContainer or WorldMapFrame
  if not back then
    back = CreateFrame("Button", nil, sc)
    back:SetSize(320, 24)
    back:SetPoint("TOP", sc, "TOP", 0, -6)
    back.bg = back:CreateTexture(nil, "BACKGROUND"); back.bg:SetAllPoints(); back.bg:SetColorTexture(0, 0, 0, 0.75)
    back.edge = back:CreateTexture(nil, "BORDER"); back.edge:SetPoint("BOTTOMLEFT"); back.edge:SetPoint("BOTTOMRIGHT")
    back.edge:SetHeight(2); back.edge:SetColorTexture(0.85, 0.65, 0.2, 1)
    back.text = back:CreateFontString(nil, "OVERLAY"); ns.ui.setFont(back.text, 12, ""); back.text:SetPoint("CENTER")
    back:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    back:SetScript("OnClick", function()
      ns.pinFocus = nil
      if ns.pinSwitchLabel then ns.pinSwitchLabel() end
      ns.drawPins()
    end)
  end
  back:SetFrameLevel((sc:GetFrameLevel() or 1) + 2600)
  local b = ns.pinFocus and ns.beasts[ns.pinFocus]
  if b then
    back.text:SetText(L("%s: every place it lives.", "|cffffd100" .. b[F.NAME] .. "|r") .. "  |cffaaaaaa" .. L("Click here for all beasts") .. "|r")
    back:SetWidth(math.max(260, (back.text:GetStringWidth() or 300) + 30))
    back:Show()
  else back:Hide() end
end
local info = {}        -- what the last drawing and placement found, for /hf map

function ns.drawPins()
  if not ns.db then return end
  for i = 1, used do pool[i]:Hide() end
  used = 0
  info.far, info.zones = 0, 0
  if not (WorldMapFrame and WorldMapFrame.IsShown and WorldMapFrame:IsShown()) then return end
  pcall(focusBar)
  local c, sc = canvas()
  local m = WorldMapFrame.GetMapID and WorldMapFrame:GetMapID()
  if not (c and m) then return end
  if not byMap or byMapRev ~= ns.rev then index() end
  local cw, ch = c:GetWidth(), c:GetHeight()
  if not cw or cw == 0 then return end
  -- How much the map picture is magnified right now. Measured from the frames themselves, so it is right whatever
  -- zooms the map (the game, or an addon such as OpenMap that resizes it its own way).
  local scale = ns.mapZoom(c, sc)
  ns.pinsDrawnAt, ns.pinsDrawnMap = scale, m
  local size = (ns.db.pinSize or 20) / scale
  local my = ns.level()
  -- the zone's own beasts, then (on a continent or the world map) the beasts of every zone inside it, a bit smaller
  local lists = { byMap[m] or {} }
  if ns.db.pinsWide ~= false then
    lists[2] = widePins(m)
    info.zones = lists[2].zones
  end
  for li, list in ipairs(lists) do
   local listSize = li == 2 and size * 0.75 or size
   for _, pin in ipairs(list) do
    if wanted(pin, my) then
      used = used + 1
      if li == 2 then info.far = info.far + 1 end
      local p = pool[used]
      if not p then p = makePin(c); pool[used] = p end
      local b = ns.beasts[pin.id]
      p.pin = pin
      p:SetParent(c)
      p:SetFrameLevel(c:GetFrameLevel() + 2100)
      local s = (pin.area and not pin.first and pin.n <= 2) and listSize * 0.75 or listSize      -- a lone spawn: smaller
      p:SetSize(s, s)
      p:ClearAllPoints()
      p:SetPoint("CENTER", c, "TOPLEFT", pin.px / 100 * cw, -pin.py / 100 * ch)
      p.icon:SetTexture(P.familyIcon(b[F.FAM]))
      p.mark:SetFont(ns.ui.FONT, math.max(6, 11 / scale), "OUTLINE")
      local inset = ns.db.pinBorder and 2 or 0
      p.icon:ClearAllPoints()
      p.icon:SetPoint("TOPLEFT", inset, -inset); p.icon:SetPoint("BOTTOMRIGHT", -inset, inset)
      p.ring:SetShown(ns.db.pinBorder and true or false)
      if ns.pinFocus == pin.id then p.ring:SetColorTexture(1, 1, 1, 1)
      elseif ns.isRare(b) then p.ring:SetColorTexture(0.35, 0.65, 1, 1)
      elseif b[F.LO] > my then p.ring:SetColorTexture(0.8, 0.25, 0.2, 1)
      else p.ring:SetColorTexture(0.85, 0.65, 0.2, 1) end
      -- without a border, a beast too high to tame is shown grey instead of red-edged
      p.icon:SetDesaturated(b[F.LO] > my)
      p.icon:SetAlpha(b[F.LO] > my and 0.75 or 1)
      p.mark:SetText(ns.db.tamed[pin.id] and "|cff59e673+|r" or "")
      p:Show()
    end
   end
  end
  if filter and filter:IsShown() then
    filter.body.count:SetText(info.zones > 0 and L("%d icons on this map, from %d zones", used, info.zones)
      or L("%d icons on this map", used))
  end
end

local function filtered()
  local db = ns.db
  if db.pinRare or db.pinNew then return true end
  return next(db.pinFam or {}) ~= nil
end

-- The switch on the map itself: click shows or hides the icons, right-click picks which beasts.
-- It is a round icon button that joins the column of round buttons on the map's left edge.
local switch
local function switchLabel()
  -- every change of the icons comes through here (map button, /hf pins, Settings, "Show on map"):
  -- an open filter panel follows it too
  if filter and filter:IsShown() and filter.sync then filter.sync() end
  if not switch then return end
  switch:SetShown(ns.db.mapButton ~= false)
  local on = ns.db.pinsOn
  switch.tipClick = ns.pinFocus and L("Click: back to all the beast icons.") or L("Click: show or hide the beast icons.")
  if ns.pinFocus then switch.label:SetText(L("Beasts: one shown"))
  elseif not on then switch.label:SetText(L("Beasts: hidden"))
  else
    local s = ns.db.pins == "all" and L("Beasts: all") or ns.db.pins == "tame" and L("Beasts: up to my level") or L("Beasts: my level")
    switch.label:SetText(filtered() and L("%s, filtered", s) or s)
  end
  local lit = (on or ns.pinFocus ~= nil) and true or false
  switch.icon:SetDesaturated(not lit)
  switch.icon:SetAlpha(lit and 1 or 0.55)
end
ns.pinSwitchLabel = switchLabel

local function placeSwitch()
  if not switch then return end
  local sc = WorldMapFrame.ScrollContainer or WorldMapFrame
  -- the column of round buttons down the map's left edge: find it, and go under its last button
  local x, y, size = 22, -8, 32
  info.found, info.column = 0, 0
  pcall(function()
    local left, top, es = ns.num(sc:GetLeft()), ns.num(sc:GetTop()), ns.num(sc:GetEffectiveScale())
    if not (left and top and es and es > 0) then return end
    local seen, found = {}, {}
    local child = sc.Child
    local function look(f, depth)
      if type(f) ~= "table" or seen[f] or f == switch or f == child or not f.GetLeft or not f.IsShown then return end
      seen[f] = true
      if not f:IsShown() then return end
      local s = (ns.num(f:GetEffectiveScale()) or es) / es
      local l, r, t, b = ns.num(f:GetLeft()), ns.num(f:GetRight()), ns.num(f:GetTop()), ns.num(f:GetBottom())
      -- only real buttons count: other addons' map icons (herbs, quests) must not pass for the button column
      local isButton = f.GetObjectType and f:GetObjectType() == "Button"
      if isButton and l and r and t and b then
        l, r, t, b = l * s, r * s, t * s, b * s
        local w, h = r - l, t - b
        if w >= 18 and w <= 60 and h >= 18 and h <= 60 and math.abs(w - h) < 8
          and l - left > -4 and l - left < 60 and top - t > -4 and top - t < 420 then
          found[#found + 1] = { cx = (l + r) / 2, t = t, b = b, w = w }
        end
      end
      if depth > 0 and f.GetChildren then
        for _, c in ipairs({ f:GetChildren() }) do look(c, depth - 1) end
      end
    end
    for _, f in ipairs(WorldMapFrame.overlayFrames or {}) do look(f, 1) end
    for _, f in ipairs({ WorldMapFrame:GetChildren() }) do look(f, 2) end
    info.found = #found
    -- the column = the biggest group of buttons that share one vertical line (at least two)
    local best, bestN = nil, 1
    for _, c in ipairs(found) do
      local n = 0
      for _, d in ipairs(found) do if math.abs(d.cx - c.cx) < 6 then n = n + 1 end end
      if n > bestN then best, bestN = c, n end
    end
    if best then
      local col = {}
      for _, d in ipairs(found) do if math.abs(d.cx - best.cx) < 6 then col[#col + 1] = d end end
      table.sort(col, function(a, b) return a.t > b.t end)
      local first, last = col[1], col[1]
      for i = 2, #col do if last.b - col[i].t < 30 then last = col[i] else break end end
      size = math.max(24, math.min(40, first.w))
      x, y = first.cx - left, (last.b - top) - 2
      info.column = #col
    end
  end)
  local manual = ns.db.mapBtn
  if manual then x, y = manual[1], manual[2] end
  -- never outside the map, wherever the spot came from: a button out there is cut off and invisible
  pcall(function()
    local w, h = ns.num(sc:GetWidth()), ns.num(sc:GetHeight())
    if w and h and w > 80 and h > 80 then
      if not manual and y - size < -h + 4 then x, y = x + size + 2, -8 end
      x = math.max(size / 2 + 2, math.min(w - size / 2 - 2, x))
      y = math.max(-(h - size - 2), math.min(-2, y))
    end
  end)
  info.x, info.y, info.size, info.manual = x, y, size, manual and true or false
  -- placed again and again while the map is open (see the watcher), so only touch the frame when the spot changed
  if switch.atX == x and switch.atY == y and switch.atSize == size then return end
  switch.atX, switch.atY, switch.atSize = x, y, size
  switch:SetSize(size, size)
  switch.icon:SetSize(size * 0.6, size * 0.6)
  switch.bgTex:SetSize(size * 0.68, size * 0.68)
  switch.border:SetSize(size * 1.69, size * 1.69)
  switch:ClearAllPoints()
  switch:SetPoint("TOP", sc, "TOPLEFT", x, y)
end

-- ---------------------------------------------------------------- the filter panel (right-click on the map button)
local LEVELS = {
  { "level", N("My level"), N("Beasts you can tame now, at most 5 levels under you.") },
  { "tame", N("Up to mine"), N("Every beast you can tame now, however low.") },
  { "all", N("All"), N("Every beast, also the ones still too high for you.") },
}
local function changed()
  if filter then filter.sync() end
  switchLabel(); ns.drawPins()
end
local function makeFilter()
  if filter or not WorldMapFrame then return end
  local anchor = WorldMapFrame.ScrollContainer or WorldMapFrame
  local db = ns.db
  db.pinFam = db.pinFam or {}
  filter = CreateFrame("Frame", "HunterForeverMapFilter", anchor)
  filter:SetSize(238, 292)
  filter:SetFrameLevel((anchor:GetFrameLevel() or 1) + 2700)
  filter:EnableMouse(true)       -- a click on the panel does not fall through to the map
  U.skin(filter, 0.96)
  local f = CreateFrame("Frame", nil, filter)
  f:SetPoint("TOPLEFT", 10, -10); f:SetPoint("BOTTOMRIGHT", -10, 10)
  f.W, f.checks = 218, {}
  filter.body = f
  local title = U.text(f, 13, U.GOLD); title:SetPoint("TOPLEFT", 0, 0); title:SetText(L("Beast icons on the map")); U.fit(title, 218 - 24)
  local x = U.button(f, "x", 18, 18, function() filter:Hide() end); x:SetPoint("TOPRIGHT", 0, 2)
  local y = -24
  f.levels = {}
  for i, v in ipairs(LEVELS) do
    local b = U.button(f, L(v[2]), 70, 22, function() db.pins = v[1]; db.pinsOn = true; changed() end)
    b:SetPoint("TOPLEFT", (i - 1) * 74, y)
    b.value, b.tip = v[1], L(v[3])
    f.levels[i] = b
  end
  y = y - 32
  U.check(f, y, L("Only rare beasts"), nil, function() return db.pinRare end, function(v) db.pinRare = v; changed() end); y = y - 24
  U.check(f, y, L("Only beasts I have not tamed"), nil, function() return db.pinNew end, function(v) db.pinNew = v; changed() end); y = y - 24
  U.check(f, y, L("Also beasts of other zones (continent, world and neighbour zones)"), nil, function() return db.pinsWide ~= false end,
    function(v) db.pinsWide = v; changed() end); y = y - 30
  local fh = U.text(f, 12, U.GOLD); fh:SetPoint("TOPLEFT", 0, y - 3); fh:SetText(L("Families"))
  local none = U.button(f, L("None"), 48, 20, function() for fid in pairs(ns.families) do db.pinFam[fid] = true end; changed() end)
  none:SetPoint("TOPRIGHT", 0, y)
  local every = U.button(f, L("All"), 48, 20, function() wipe(db.pinFam); changed() end)
  every:SetPoint("TOPRIGHT", -52, y)
  f.none, f.every = none, every
  y = y - 26
  f.fams = {}
  for i, fid in ipairs(P.famOrder) do
    local b = CreateFrame("Button", nil, f)
    b:SetSize(28, 28); b:SetPoint("TOPLEFT", ((i - 1) % 7) * 31, y - math.floor((i - 1) / 7) * 31)
    b.icon = b:CreateTexture(nil, "ARTWORK"); b.icon:SetAllPoints()
    b.icon:SetTexture(P.familyIcon(fid)); b.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.fid = fid
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetScript("OnClick", function(_, button)
      if button == "RightButton" then
        -- only this family; a right-click on a family that is already the only one brings them all back
        local alone = not db.pinFam[fid]
        for other in pairs(ns.families) do if other ~= fid and not db.pinFam[other] then alone = false end end
        wipe(db.pinFam)
        if not alone then for other in pairs(ns.families) do if other ~= fid then db.pinFam[other] = true end end end
      elseif db.pinFam[fid] then db.pinFam[fid] = nil
      else db.pinFam[fid] = true end
      changed()
    end)
    b:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:SetText(P.familyName(fid), 1, 0.82, 0)
      GameTooltip:AddLine(L("Click: show or hide.  Right-click: only this family."), 0.7, 0.7, 0.7)
      GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    f.fams[i] = b
  end
  y = y - math.ceil(#P.famOrder / 7) * 31 - 4
  f.count = U.text(f, 11, U.DIM); f.count:SetPoint("TOPLEFT", 0, y); f.count:SetWidth(f.W)
  filter:SetHeight(-y + 36)
  filter.sync = function()
    for _, c in ipairs(f.checks) do c.sync() end
    for _, b in ipairs(f.levels) do b:SetOn((db.pinsOn and db.pins == b.value) and true or false) end
    for _, b in ipairs(f.fams) do
      local off = db.pinFam[b.fid] and true or false
      b.icon:SetDesaturated(off); b.icon:SetAlpha(off and 0.3 or 1)
    end
  end
  filter:Hide()
end
-- Opens the panel beside the map button (or closes it), kept inside the map.
function ns.pinFilter()
  if not (WorldMapFrame and WorldMapFrame.IsShown and WorldMapFrame:IsShown()) then return false end
  makeFilter()
  if not filter then return false end
  if filter:IsShown() then filter:Hide(); return true end
  local sc = WorldMapFrame.ScrollContainer or WorldMapFrame
  local bx, by, bs = info.x or 22, info.y or -8, info.size or 32
  local x, y = bx + bs / 2 + 6, by
  local w, h = ns.num(sc:GetWidth()), ns.num(sc:GetHeight())
  local fw, fh = filter:GetWidth(), filter:GetHeight()
  if w and h and w > fw + 8 and h > fh + 8 then
    if x + fw > w - 4 then x = bx - bs / 2 - 6 - fw end
    x = math.max(4, x)
    y = math.max(-(h - fh - 4), math.min(-4, y))
  end
  filter:ClearAllPoints()
  filter:SetPoint("TOPLEFT", sc, "TOPLEFT", x, y)
  filter.sync(); filter:Show()
  ns.drawPins()
  return true
end

local function makeSwitch()
  if switch or not WorldMapFrame then return end
  local anchor = WorldMapFrame.ScrollContainer or WorldMapFrame
  -- a child of the map's own scroll area, so it is drawn with the map in every map size (no strata of its own)
  switch = CreateFrame("Button", "HunterForeverMapButton", anchor)
  switch:SetSize(32, 32)
  switch:SetFrameLevel((anchor:GetFrameLevel() or 1) + 2600)
  switch:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  local bg = switch:CreateTexture(nil, "BACKGROUND")
  switch.bgTex = bg
  bg:SetSize(22, 22); bg:SetPoint("CENTER"); bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
  switch.icon = switch:CreateTexture(nil, "ARTWORK")
  switch.icon:SetSize(20, 20); switch.icon:SetPoint("CENTER")
  switch.icon:SetTexture("Interface\\Icons\\Ability_Hunter_BeastCall"); switch.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  pcall(function()
    local mask = switch:CreateMaskTexture()
    mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    if mask:GetTexture() then
      mask:SetAllPoints(switch.icon)
      switch.icon:AddMaskTexture(mask)
    end
  end)
  local border = switch:CreateTexture(nil, "OVERLAY")
  switch.border = border
  border:SetSize(54, 54); border:SetPoint("TOPLEFT"); border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
  switch:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
  switch.label = switch:CreateFontString(nil, "OVERLAY"); ns.ui.setFont(switch.label, 10, ""); switch.label:Hide()
  switch.tip = L("Click: show or hide the beast icons.\nRight-click: filter them.")
  switch:SetScript("OnClick", function(_, button)
    if button == "RightButton" then ns.pinFilter()
    elseif ns.pinFocus then ns.pinFocus = nil
    else ns.db.pinsOn = not ns.db.pinsOn end
    if filter then filter.sync() end
    switchLabel(); ns.drawPins()
    if switch:GetScript("OnEnter") and GameTooltip:IsShown() then switch:GetScript("OnEnter")(switch) end
  end)
  switch:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(ns.name, 1, 0.82, 0)
    GameTooltip:AddLine(self.label:GetText() or "", 1, 1, 1)
    GameTooltip:AddLine(self.tipClick or L("Click: show or hide the beast icons."), 0.7, 0.7, 0.7)
    GameTooltip:AddLine(L("Right-click: filter by level, family, rare."), 0.7, 0.7, 0.7)
    GameTooltip:AddLine(L("Shift+drag: move this button."), 0.7, 0.7, 0.7)
    GameTooltip:Show()
  end)
  switch:SetScript("OnLeave", function() GameTooltip:Hide() end)
  -- Shift+drag puts it anywhere on the map; the spot is kept
  switch:RegisterForDrag("LeftButton")
  switch:SetScript("OnDragStart", function(self)
    if not IsShiftKeyDown() then return end
    self:SetScript("OnUpdate", function()
      local left, top, es = ns.num(anchor:GetLeft()), ns.num(anchor:GetTop()), ns.num(anchor:GetEffectiveScale())
      local cx, cy = GetCursorPosition()
      if not (left and top and es and es > 0 and cx) then return end
      ns.db.mapBtn = { cx / es - left, cy / es - top + (self:GetHeight() or 32) / 2 }
      placeSwitch()
    end)
  end)
  switch:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
end

-- /hf map: say what the map part is doing, for when something can't be seen
function ns.mapDebug(arg)
  if arg == "reset" then ns.db.mapBtn = nil end
  if arg == "on" then ns.db.pinsOn = true end
  local shown = WorldMapFrame and WorldMapFrame:IsShown()
  if shown then makeSwitch(); switchLabel(); placeSwitch(); ns.drawPins() end
  if not byMap or byMapRev ~= ns.rev then index() end
  local m = WorldMapFrame and WorldMapFrame.GetMapID and WorldMapFrame:GetMapID()
  ns.say(L("beast icons: %s, showing %s%s", ns.db.pinsOn and L("ON") or L("OFF (click the map button, or %s)", "/hf pins"),
    ns.db.pins == "all" and L("all beasts") or ns.db.pins == "tame" and L("beasts up to my level") or L("beasts of my level"),
    filtered() and L(", filtered (right-click the map button)") or ""))
  if not shown then ns.say(L("open the world map and type %s again for the rest.", "/hf map")); return end
  ns.say(L("map %s (%s): %d beasts known here, %d icons drawn, %d of them from %d zones inside this map", tostring(m), ns.zoneName(m),
    m and byMap[m] and #byMap[m] or 0, used, info.far or 0, info.zones or 0))
  ns.say(L("map button: %s, at %.0f, %.0f from the map's top-left, size %.0f; %d round buttons seen, %d in the column%s",
    switch and switch:IsShown() and L("shown") or L("NOT shown"), info.x or 0, info.y or 0, info.size or 0, info.found or 0, info.column or 0,
    info.manual and L("; placed by you (%s undoes it)", "/hf map reset") or ""))
end

ns.on("HF_READY", function()
  if not (WorldMapFrame and WorldMapFrame.HookScript) then return end
  WorldMapFrame:HookScript("OnShow", function()
    makeSwitch()
    switchLabel()
    placeSwitch()
    -- other addons put their buttons in place when the map opens: look again once they have
    if C_Timer and C_Timer.After then C_Timer.After(0.2, function() ns.try("map button", placeSwitch) end) end
    ns.drawPins()
  end)

  WorldMapFrame:HookScript("OnHide", function() ns.pinFocus = nil; if filter then filter:Hide() end end)
  if WorldMapFrame.OnMapChanged and hooksecurefunc then
    pcall(hooksecurefunc, WorldMapFrame, "OnMapChanged", function() ns.try("map icons", ns.drawPins) end)
  end
  local sc = WorldMapFrame.ScrollContainer
  -- the map made bigger or smaller: its button column moves
  if sc and sc.HookScript then sc:HookScript("OnSizeChanged", function() ns.try("map button", placeSwitch) end) end
  if sc and sc.OnCanvasScaleChanged and hooksecurefunc then
    pcall(hooksecurefunc, sc, "OnCanvasScaleChanged", function() ns.try("map icons", ns.drawPins) end)
  end
  -- Not every zoom tells us (other map addons zoom their own way), so while the map is open we look ourselves,
  -- five times a second, and redraw when the zoom or the map shown has changed. It only runs while the map is up.
  local watch = CreateFrame("Frame", nil, WorldMapFrame)
  local acc, slow = 0, 0
  watch:SetScript("OnUpdate", function(_, el)
    acc = acc + (el or 0)
    if acc < 0.2 then return end
    slow = slow + acc
    acc = 0
    -- the map button: other addons may lay out the button column late, or hide our button; once a second
    if slow >= 1 then
      slow = 0
      makeSwitch(); ns.try("map button", placeSwitch)
      if switch and ns.db.mapButton ~= false and not switch:IsShown() then switch:Show() end
    end
    local c = sc and sc.Child
    if not c then return end
    local zoom = ns.mapZoom(c, sc)
    local m = WorldMapFrame.GetMapID and WorldMapFrame:GetMapID()
    local was = ns.pinsDrawnAt
    if m ~= ns.pinsDrawnMap or not was or math.abs(zoom - was) > was * 0.01 then
      ns.pinsDrawnAt, ns.pinsDrawnMap = zoom, m
      ns.try("map icons", ns.drawPins)
    end
  end)
end)
ns.on("PLAYER_LEVEL_UP", function() if C_Timer then C_Timer.After(1, function() ns.try("map icons", ns.drawPins) end) end end)
end)
