-- MRF integration, modified 2026-12-12. See CREDITS.md and module notices.
local _, M = ...
M.file("hunter", function(...)
-- Hunter Forever: timers for things you put in the world (Summon Hawk), drawn above their icon in
-- Blizzard's Cooldown Manager, or in a small bar frame of our own when the icon isn't there.
-- Only your own casts are read: this client gives addons no combat log.
-- Copyright (C) 2026 Memarised. GPL-3.0, see LICENSE.txt.
local _, ns = ...
local L, N = ns.L, ns.N
local U = ns.ui

local HAWK_IDS = { [1293241] = true }
local trackers = {
  { key = "hawk", label = N("Hawk"), icon = "Interface\\Icons\\Ability_Hunter_EagleEye",
    on = function() return ns.db.hawk and not ns.hawkTimerAddon end,
    duration = function() return ns.db.hawkDuration end, max = function() return ns.db.hawkMax end,
    match = function(id, name) return HAWK_IDS[id] or (name:find("summon", 1, true) and name:find("hawk", 1, true)) end },
}
for _, t in ipairs(trackers) do t.list, t.bars, t.rows = {}, {}, {} end

local function barColor(frac)
  if frac > 0.5 then return (1 - frac) * 2, 0.85, 0.15 end
  return 1, 0.85 * math.max(0, frac) * 2, 0.15
end

local function makeBar(parent)
  local b = CreateFrame("StatusBar", nil, parent)
  local bk = b:CreateTexture(nil, "BACKGROUND")
  bk:SetPoint("TOPLEFT", -1, 1); bk:SetPoint("BOTTOMRIGHT", 1, -1); bk:SetColorTexture(0, 0, 0, 0.9)
  b:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
  b:SetMinMaxValues(0, 1); b:SetValue(0)
  b.time = b:CreateFontString(nil, "OVERLAY"); b.time:SetFont(U.FONT, 10, "OUTLINE"); b.time:SetPoint("CENTER")
  return b
end

-- ---------------------------------------------------------------- finding the spell's icon in the Cooldown Manager
local VIEWERS = { "EssentialCooldownViewer", "UtilityCooldownViewer", "BuffIconCooldownViewer" }
local function frameSpellIDs(fr)
  local ids = {}
  for _, m in ipairs({ "GetSpellID", "GetBaseSpellID", "GetOverrideSpellID" }) do
    local fn = fr[m]
    if type(fn) == "function" then
      local ok, v = pcall(fn, fr)
      v = ok and ns.num(v)
      if v then ids[#ids + 1] = v end
    end
  end
  local info
  if type(fr.GetCooldownInfo) == "function" then
    local ok, v = pcall(fr.GetCooldownInfo, fr)
    if ok then info = v end
  end
  info = info or rawget(fr, "cooldownInfo")
  if type(info) == "table" then
    for _, k in ipairs({ "spellID", "overrideSpellID", "overrideTooltipSpellID" }) do
      local v = ns.num(info[k]); if v then ids[#ids + 1] = v end
    end
  end
  return ids
end
-- ID first (works in every language and when the name can't be read), the name only as a fallback
local function isHost(t, fr)
  for _, id in ipairs(frameSpellIDs(fr)) do
    if t.spellID and id == t.spellID then return true end
    if t.key == "hawk" then
      if HAWK_IDS[id] or id == ns.db.hawkSpellID then return true end
      local okN, name = pcall(ns.spellName, id)
      if okN and name and t.match(id, name:lower()) then return true end
    end
  end
  return false
end
local function search(t, fr, depth)
  local okV, vis = pcall(fr.IsVisible, fr)
  if okV and vis and isHost(t, fr) then return fr end
  if depth > 0 and fr.GetChildren then
    for _, c in ipairs({ fr:GetChildren() }) do
      if type(c) == "table" then
        local ok, r = pcall(search, t, c, depth - 1)
        if ok and r then return r end
      end
    end
  end
end
local function findHost(t)
  for _, name in ipairs(VIEWERS) do
    local v = _G[name]
    if v and v.IsVisible and v:IsVisible() then
      local r = search(t, v, 3)
      if r then return r end
    end
  end
end

-- ---------------------------------------------------------------- drawing
local own          -- our own movable frame, for timers with no icon to sit on
local function makeOwn()
  own = CreateFrame("Frame", "HunterForeverTimers", UIParent)
  own:SetSize(150, 20); own:SetMovable(true); own:EnableMouse(true); own:SetClampedToScreen(true)
  own:RegisterForDrag("LeftButton")
  own:SetScript("OnDragStart", function(self) self:StartMoving() end)
  own:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local a, _, b, x, y = self:GetPoint()
    ns.db.timerPoint = { a, b, x, y }
  end)
  local p = ns.db.timerPoint
  own:SetPoint(p[1], UIParent, p[2], p[3], p[4])
  own:Hide()
end

local function layoutOverlay(t)
  local host, ov = t.host, t.ov
  local s = host:GetEffectiveScale() / ov:GetEffectiveScale()
  local w, h = host:GetWidth() * s, host:GetHeight() * s
  local n = math.max(1, t.max())
  local bh, gap = math.max(10, math.floor(h * 0.28 + 0.5)), 2
  for i = 1, math.max(n, #t.bars) do
    local b = t.bars[i]
    if not b then b = makeBar(ov); t.bars[i] = b end
    if i <= n then
      b:ClearAllPoints(); b:SetSize(w - 2, bh)
      b:SetPoint("BOTTOMLEFT", ov, "TOPLEFT", 1, gap + 1 + (n - i) * (bh + gap))
      b.time:SetFont(U.FONT, math.max(8, bh), "OUTLINE")
      b:Show()
    else
      b:Hide()
    end
  end
end

local function attach(t, fr)
  t.host = fr
  if not t.ov then t.ov = CreateFrame("Frame", nil, UIParent); t.ov:Hide() end
  if fr then
    t.ov:ClearAllPoints(); t.ov:SetAllPoints(fr)
    t.ov:SetFrameStrata(fr:GetFrameStrata()); t.ov:SetFrameLevel(fr:GetFrameLevel() + 20)
    layoutOverlay(t)
  else
    t.ov:Hide()
  end
end

local function scan()
  if not ns.db or not ns.db.timers then return end
  for _, t in ipairs(trackers) do
    if t.on() and #t.list > 0 then        -- the Cooldown Manager is only searched while a timer runs
      local keep = t.host and t.host:IsVisible() and isHost(t, t.host)
      if not keep then
        local fr = findHost(t)
        if fr then
          if fr ~= t.host then attach(t, fr) end
        elseif t.host and t.host:IsVisible() and #frameSpellIDs(t.host) == 0 then
          -- in combat the client can hide the icon's spell ID: the icon is still there, so stay on it
        elseif t.host then
          attach(t, nil)
        end
      end
    elseif t.host then
      attach(t, nil)
    end
  end
end

local function setBar(b, left, dur)
  b:SetMinMaxValues(0, dur); b:SetValue(left)
  b:SetStatusBarColor(barColor(left / dur))
  b.time:SetText(tostring(math.ceil(left)))
end

local function draw()
  local now = GetTime()
  local ownRows = 0
  local timersOn = ns.db and ns.db.timers
  for _, t in ipairs(trackers) do
    if not (timersOn and t.on()) then for i = #t.list, 1, -1 do t.list[i] = nil end end   -- switched off: gone now
    for i = #t.list, 1, -1 do if t.list[i].expires <= now then table.remove(t.list, i) end end
    local dur = t.duration()
    if t.host and t.ov then
      if #t.list == 0 then t.ov:Hide() else
        t.ov:Show()
        for i = 1, math.max(1, t.max()) do
          local b, e = t.bars[i], t.list[i]
          if b then if e then setBar(b, e.expires - now, dur) else b:SetValue(0); b.time:SetText("") end end
        end
      end
      for _, r in ipairs(t.rows) do r:Hide() end
    else
      for i = 1, math.max(#t.list, #t.rows) do
        local e, r = t.list[i], t.rows[i]
        if e then
          if not own then makeOwn() end
          if not r then
            r = makeBar(own); r:SetSize(122, 16)
            r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(18, 18); r.icon:SetPoint("RIGHT", r, "LEFT", -4, 0)
            r.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
            r.name = r:CreateFontString(nil, "OVERLAY"); U.setFont(r.name, 10, "OUTLINE"); r.name:SetPoint("LEFT", 4, 0)
            r.time:ClearAllPoints(); r.time:SetPoint("RIGHT", -4, 0); r.time:SetFont(U.FONT, 11, "OUTLINE")
            t.rows[i] = r
          end
          r:ClearAllPoints(); r:SetPoint("TOPLEFT", own, "TOPLEFT", 24, -ownRows * 21)
          r.icon:SetTexture((t.spellID and ns.spellIcon(t.spellID)) or t.icon)
          r.name:SetText(L(t.label))
          setBar(r, e.expires - now, dur)
          r:Show()
          ownRows = ownRows + 1
        elseif r then
          r:Hide()
        end
      end
    end
  end
  if own then if ownRows > 0 then own:SetHeight(ownRows * 21); own:Show() else own:Hide() end end
end

-- redraws 20 times a second while a timer shows; hidden (so not run at all) while none does
local driver = CreateFrame("Frame")
local acc = 0
driver:SetScript("OnUpdate", function(self, el)
  acc = acc + el
  if acc < 0.05 then return end
  acc = 0
  local busy = own and own:IsShown()
  for _, t in ipairs(trackers) do if #t.list > 0 or (t.ov and t.ov:IsShown()) then busy = true end end
  if busy then draw() else self:Hide() end
end)

local function add(t, spellID)
  if spellID then
    t.spellID = spellID
    if t.key == "hawk" then ns.db.hawkSpellID = spellID end
  end
  local dur = t.duration()
  t.list[#t.list + 1] = { expires = GetTime() + dur }
  while #t.list > math.max(1, t.max()) do table.remove(t.list, 1) end   -- the oldest one is replaced
  scan(); draw()
  driver:Show()
end

ns.on("HF_READY", function()
  if not ns.isHunter() then return end
  local loaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
  if loaded then local ok, v = pcall(loaded, "HawkTimer"); ns.hawkTimerAddon = ok and v and true or false end
  if C_Timer and C_Timer.NewTicker then C_Timer.NewTicker(1, function() ns.try("timers", scan) end) end
  ns.on("UNIT_SPELLCAST_SUCCEEDED", function(unit, _, spellID)
    if unit ~= "player" or not ns.db.timers then return end
    if ns.secret(spellID) then
      if not ns.db.warnedSecret then
        ns.db.warnedSecret = true
        ns.say(L("this client hid a spell from addons in combat, so a timer may be missed."))
      end
      return
    end
    spellID = ns.num(spellID)
    local name = spellID and ns.spellName(spellID)
    if not name then return end
    name = name:lower()
    for _, t in ipairs(trackers) do
      if t.on() and t.match(spellID, name) then add(t, spellID) end
    end
  end)
end)

function ns.timerTest(which)
  local any, known = false, false
  for _, t in ipairs(trackers) do
    if which == "" or which == t.key then
      known = true
      if ns.db.timers and t.on() then add(t, nil); any = true end
    end
  end
  if not known then ns.say(L("/hf test hawk | threat | reminders | weave")); return end
  if not any then
    ns.say(ns.hawkTimerAddon and L("the hawk is left to your HawkTimer addon, so there is nothing to test.")
      or L("Summon Hawk timers are off: switch them on in Settings."))
    return
  end
  ns.say(L("test timer started"))
  -- where did it go, and if not on the icon, what the Cooldown Manager showed us
  for _, t in ipairs(trackers) do
    if (which == "" or which == t.key) and t.on() then
      if t.host then ns.say(L("%s: on the Cooldown Manager icon.", L(t.label)))
      else
        ns.say(L("%s: icon NOT found, using the separate bar. Cooldown Manager:", L(t.label)))
        for _, name in ipairs(VIEWERS) do
          local v = _G[name]
          local ids, n = {}, 0
          if v and v.GetChildren then
            for _, c in ipairs({ v:GetChildren() }) do
              n = n + 1
              local okI, list = pcall(frameSpellIDs, c)
              if okI then for _, id in ipairs(list) do if #ids < 14 then ids[#ids + 1] = id end end end
            end
          end
          ns.say("  " .. L("%s: %s, %d icons, ids %s", name, not v and L("missing") or (v:IsVisible() and L("shown") or L("HIDDEN")), n, #ids > 0 and table.concat(ids, " ") or L("none")))
        end
      end
    end
  end
end
function ns.timersRefresh()
  for _, t in ipairs(trackers) do if t.host then layoutOverlay(t) end end
  scan(); draw()
end
end)
