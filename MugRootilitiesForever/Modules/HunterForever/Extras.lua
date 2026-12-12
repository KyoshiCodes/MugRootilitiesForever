-- MRF integration, modified 2026-12-12. See CREDITS.md and module notices.
local _, M = ...
M.file("hunter", function(...)
-- Hunter Forever: lines on beast tooltips, and the Settings page.
-- Copyright (C) 2026 Memarised. GPL-3.0, see LICENSE.txt. Data from ForeverDB.net (https://foreverdb.net).
local _, ns = ...
local L, N = ns.L, ns.N
local U = ns.ui
local P = ns.pets
local F, FAM = ns.F, ns.FAM

-- ---------------------------------------------------------------- tooltips on beasts in the world
-- beast name -> npc ID (lowest level wins), for when the client hides the unit's GUID (instances, combat)
local byName, byNameRev
local function idByName(name)
  if not byName or byNameRev ~= ns.rev then
    byName, byNameRev = {}, ns.rev
    for id, b in pairs(ns.beasts) do
      local n = b[F.NAME]:lower()
      if not byName[n] or b[F.LO] < ns.beasts[byName[n]][F.LO] then byName[n] = id end
    end
  end
  return byName[name:lower()]
end

local function why(s) if ns.db.debug then ns.say("tooltip: " .. s) end end
local function unitLines(tt, data)
  if not (ns.db and ns.db.tooltip) or not tt or tt ~= GameTooltip then return end
  -- which unit: the tooltip's own unit token first (nameplates, frames), else mouseover
  local unit = "mouseover"
  if tt.GetUnit then
    local ok, _, u = pcall(tt.GetUnit, tt)
    if ok and ns.str(u) then unit = u end
  end
  local id = ns.npcFromGUID(type(data) == "table" and data.guid or nil)
  if not id then local ok, g = pcall(UnitGUID, unit); id = ok and ns.npcFromGUID(g) end
  local how = "guid"
  local byNameOnly
  if not id then
    local ok, n = pcall(UnitName, unit); n = ok and ns.str(n)
    if not n and tt.GetUnit then local ok2, n2 = pcall(tt.GetUnit, tt); n = ok2 and ns.str(n2) end
    if not n and _G.GameTooltipTextLeft1 then local ok3, n3 = pcall(GameTooltipTextLeft1.GetText, GameTooltipTextLeft1); n = ok3 and ns.str(n3) end
    id = n and idByName(n)
    how = "name " .. tostring(n)
    if not id then why("no npc id (guid hidden, " .. how .. ")"); return end
    byNameOnly = n
  end
  local b = ns.beasts[id]
  -- a beast the game itself marks as not tameable: say so, rather than show nothing
  if not b and ns.noTame and ns.noTame[id] then
    why("npc " .. id .. " cannot be tamed (the game's own flag)")
    tt:AddLine(" ")
    tt:AddLine(L("Hunter Forever: cannot be tamed"), 0.9, 0.45, 0.4)
    local ok, n = pcall(UnitName, unit); n = ok and ns.str(n)
    local twin = n and idByName(n)
    if twin then
      tt:AddLine(L("A different %s can be: %s.", n, P.familyName(ns.beasts[twin][F.FAM])), 0.8, 0.8, 0.8, true)
    end
    if tt.Show then tt:Show() end
    return
  end
  -- a beast the data lacks is added on the spot, and a beast with no spot in this zone gets one (Pets.lua)
  if how == "guid" then
    local ok, noted = pcall(P.note, id, unit)
    if ok then b = noted else ns.report("bestiary note", noted) end
  end
  if not b then why("npc " .. id .. " is not a beast of a pet family"); return end
  why(b[F.NAME] .. " (" .. id .. ") found by " .. how)
  local fam = ns.families[b[F.FAM]]
  local famName = P.familyName(b[F.FAM])
  local diet = {}
  for i, w in ipairs(fam[FAM.DIET]) do diet[i] = L(w) end
  tt:AddLine(" ")
  if b[F.SPEED] > 0 then
    tt:AddLine(L("Hunter Forever: %s, attack speed %.1f", famName, b[F.SPEED]) .. " |cff9e9787" .. P.speedSource(id) .. "|r", 0.85, 0.64, 0.25)
  else tt:AddLine(L("Hunter Forever: %s", famName), 0.85, 0.64, 0.25) end
  tt:AddLine(L("Eats: %s", table.concat(diet, ", ")), 0.8, 0.8, 0.8)
  if b.found then
    tt:AddLine(L("Not in the data yet (may not be tameable). Saved to your bestiary."), 0.6, 0.6, 0.6, true)
  else
    for _, l in ipairs(P.comesWithLines(id)) do tt:AddLine(l[1], l[2], l[3], l[4], true) end
  end
  local learn = P.canLearnLine(b[F.FAM])
  if learn then tt:AddLine(learn, 0.8, 0.8, 0.8, true) end
  if ns.db.tamed[id] then tt:AddLine(L("You tamed this one."), 0.35, 0.9, 0.45) end
  -- found by its name only, and the name is shared with a beast that cannot be tamed
  if byNameOnly and ns.noTameTwins and ns.noTameTwins[byNameOnly:lower()] then
    tt:AddLine(L("Careful: another %s cannot be tamed.", byNameOnly), 0.9, 0.45, 0.4, true)
  end
  if tt.Show then tt:Show() end
end
ns.on("HF_READY", function()
  if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Unit then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, function(tt, data)
      ns.try("tooltip", unitLines, tt, data)
    end)
  elseif GameTooltip and GameTooltip.HookScript then
    pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipSetUnit", function(tt) ns.try("tooltip", unitLines, tt) end)
  end
end)

-- ---------------------------------------------------------------- the minimap button
local mini
local function placeMini()
  local a = math.rad(ns.db.minimapAngle or 205)
  local r = (Minimap:GetWidth() or 140) / 2 + 6
  mini:ClearAllPoints()
  mini:SetPoint("CENTER", Minimap, "CENTER", math.cos(a) * r, math.sin(a) * r)
end
function ns.minimapButton()
  if not Minimap then return end
  if not mini then
    mini = CreateFrame("Button", "HunterForeverMinimapButton", Minimap)
    mini:SetSize(31, 31); mini:SetFrameStrata("MEDIUM"); mini:SetFrameLevel(8)
    mini:RegisterForClicks("LeftButtonUp", "RightButtonUp"); mini:RegisterForDrag("LeftButton")
    local bg = mini:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(20, 20); bg:SetPoint("TOPLEFT", 7, -5); bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    local icon = mini:CreateTexture(nil, "ARTWORK")
    icon:SetSize(18, 18); icon:SetPoint("TOPLEFT", 7, -6)
    icon:SetTexture("Interface\\Icons\\Ability_Hunter_BeastCall"); icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    local border = mini:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53); border:SetPoint("TOPLEFT"); border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    mini:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    mini:SetScript("OnClick", function(_, button)
      if button == "RightButton" then ns.showWindow("settings") else ns.toggleWindow() end
    end)
    mini:SetScript("OnEnter", function(self)
      GameTooltip:SetOwner(self, "ANCHOR_LEFT")
      GameTooltip:SetText(ns.name, 1, 0.82, 0)
      GameTooltip:AddLine(L("Click: open or close"), 1, 1, 1)
      GameTooltip:AddLine(L("Right-click: settings"), 1, 1, 1)
      GameTooltip:AddLine(L("Drag: move around the minimap"), 0.7, 0.7, 0.7)
      GameTooltip:Show()
    end)
    mini:SetScript("OnLeave", function() GameTooltip:Hide() end)
    mini:SetScript("OnDragStart", function(self)
      self:SetScript("OnUpdate", function()
        local mx, my = Minimap:GetCenter()
        local cx, cy = GetCursorPosition()
        local s = Minimap:GetEffectiveScale()
        if not (mx and cx and s and s > 0) then return end
        ns.db.minimapAngle = math.deg(math.atan2(cy / s - my, cx / s - mx)) % 360
        placeMini()
      end)
    end)
    mini:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  end
  if ns.db.minimap then placeMini(); mini:Show() else mini:Hide() end
end
ns.on("HF_READY", function() ns.try("minimap button", ns.minimapButton) end)

-- ---------------------------------------------------------------- page: Settings
local check, cycle = U.check, U.cycle

ns.addPage("settings", N("Settings"), function(f)
  f.checks = {}
  local db = ns.db
  local y = 0
  -- every part of the addon has its own switch here
  U.heading(f, L("Modules (reminders and the Feed button: Reminders page)"), 0, y, 520); y = y - 26
  check(f, y, L("Beast icons on the world map"), nil, function() return db.pinsOn end,
    function(v) db.pinsOn = v; ns.pinSwitchLabel(); ns.drawPins() end); y = y - 28
  check(f, y, L("Beast button on the world map"), nil, function() return db.mapButton end,
    function(v) db.mapButton = v; ns.pinSwitchLabel() end); y = y - 28
  check(f, y, L("Minimap button"), nil, function() return db.minimap end, function(v) db.minimap = v; ns.minimapButton() end); y = y - 28
  check(f, y, L("Beast facts on tooltips"), L("Family, attack speed, food, what a beast comes with when tamed and what it can learn, when you point at it."),
    function() return db.tooltip end, function(v) db.tooltip = v end); y = y - 40
  check(f, y, L("Ammo messages"), L("A short message when better arrows or bullets are usable. Low or missing ammo is a line on the Reminders page; with that line off, it comes here."),
    function() return db.ammoAlert end, function(v) db.ammoAlert = v end); y = y - 40
  check(f, y, L("Threat % beside the target portrait"), nil, function() return db.threat end,
    function(v) db.threat = v; ns.threatRefresh() end)
  local tt = U.button(f, L("Preview"), 100, 22, function() ns.threatTest() end); tt:SetPoint("TOPLEFT", 470, y); y = y - 28
  check(f, y, L("Taming messages"), L("Tells you what a freshly tamed pet knew. It is saved to your bestiary either way."),
    function() return db.tameSay end, function(v) db.tameSay = v end); y = y - 40
  check(f, y, L("Summon Hawk timers"), L("One line per hawk above its icon in the Cooldown Manager."),
    function() return db.hawk end, function(v) db.hawk = v; ns.timersRefresh() end)
  local test = U.button(f, L("Test timers"), 100, 22, function() ns.timerTest("") end)
  test:SetPoint("TOPLEFT", 470, y); y = y - 40

  U.heading(f, L("Options"), 0, y, 520); y = y - 26
  cycle(f, y, ns.L("Language"), (function()
      local o = {}
      for _, l in ipairs(ns.LANGS) do o[#o + 1] = { l[1], l[1] == "auto" and ns.L(l[2]) or l[2] } end
      return o
    end)(),
    function() return db.lang or "auto" end, function(v)
      db.lang = v; ns.pickLang()
      ns.say(ns.L("Language saved. Press Reload (or type /reload) to switch every text."))
    end)
  local rl = U.button(f, ns.L("Reload"), 100, 22, function() if ReloadUI then ReloadUI() end end)
  rl:SetPoint("TOPLEFT", 470, y); y = y - 28
  cycle(f, y, L("Which beasts get a map icon"), { { "level", L("My level") }, { "tame", L("Up to my level") }, { "all", L("All beasts") } },
    function() return db.pins end, function(v) db.pins = v; ns.pinSwitchLabel(); ns.drawPins() end); y = y - 28
  cycle(f, y, L("Map icon size"), { { 16, L("Small") }, { 20, L("Normal") }, { 26, L("Large") } },
    function() return db.pinSize end, function(v) db.pinSize = v; ns.drawPins() end); y = y - 28
  check(f, y, L("Coloured border on map icons"), nil, function() return db.pinBorder end,
    function(v) db.pinBorder = v; ns.drawPins() end); y = y - 28
  f.lastRow = cycle(f, y, L("Low ammo means fewer than"), { { 100, "100" }, { 200, "200" }, { 400, "400" }, { 600, "600" } },
    function() return db.ammoLow end, function(v) db.ammoLow = v end)

  local credit = U.text(f, 11, U.DIM); credit:SetPoint("BOTTOMLEFT", 0, 0); credit:SetWidth(f.W); credit:SetSpacing(1); f.credit = credit
  credit:SetText(L("Hunter Forever by Memarised. Free software under the GNU GPL v3 (LICENSE.txt).") .. "\n"
    .. L("Data from ForeverDB.net (https://foreverdb.net): beasts, families, spots, ammo vendors. Classic entries come from CMaNGOS classic-db (GPL-3.0).") .. "\n"
    .. L("World of Warcraft is a trademark of Blizzard Entertainment. This addon is not affiliated with or endorsed by Blizzard."))
end, function(f)
  for _, b in ipairs(f.checks) do b.sync() end
  -- long translations can push the credit lines up into the last row: shrink them until they fit
  local c, last = f.credit, f.lastRow
  if c and last and c.GetTop and last.GetBottom then
    local font, _, flags = c:GetFont()
    for size = 11, 8, -1 do
      if font then c:SetFont(font, size, flags) end
      local top, bottom = c:GetTop(), last:GetBottom()
      if not (top and bottom) or top < bottom - 4 then break end
    end
  end
end)
end)
