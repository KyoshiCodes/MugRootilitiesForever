-- MRF integration, modified 2026-12-12. See CREDITS.md and module notices.
local _, M = ...
M.file("hunter", function(...)
-- Hunter Forever: your threat on the target, as a number beside the target frame's portrait. Our own frame is laid
-- over it; the game's target frame itself is not touched.
-- Copyright (C) 2026 Memarised. GPL-3.0, see LICENSE.txt.
local _, ns = ...
local L = ns.L
local U = ns.ui
local box, testUntil

local function portrait()
  local tf = TargetFrame
  if not tf then return nil end
  local function widget(v) return type(v) == "table" and v.GetObjectType and v or nil end
  local c = rawget(tf, "TargetFrameContainer")
  c = type(c) == "table" and c or nil
  -- the client carries more than one portrait object; take the one that is really on screen
  local list = { widget(TargetFramePortrait), widget(rawget(tf, "portrait")), widget(c and c.Portrait), widget(rawget(tf, "Portrait")) }
  for i = 1, 4 do
    local p = list[i]
    if p then
      local ok, x = pcall(p.GetCenter, p)
      local okw, w = pcall(p.GetWidth, p)
      if ok and ns.num(x) and okw and (ns.num(w) or 0) > 4 and (not p.IsVisible or p:IsVisible()) then return p, i end
    end
  end
  return tf, 0
end

local function make()
  box = CreateFrame("Frame", "HunterForeverThreat", UIParent)
  box:SetSize(60, 24); box:Hide()
  box.text = box:CreateFontString(nil, "OVERLAY")
  box.text:SetFont(U.FONT, 18, "THICKOUTLINE"); box.text:SetPoint("LEFT")
  if box.text.GetFont and not box.text:GetFont() and GameFontNormalLarge then box.text:SetFontObject(GameFontNormalLarge) end
end

-- The target frame is built from several frames stacked on each other; find the top one so the number is not
-- drawn underneath the portrait art.
local STRATA = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6, FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }
local function topOf(fr, depth, best)
  best = best or { s = "MEDIUM", l = 1 }
  local ok, s = pcall(fr.GetFrameStrata, fr)
  local ok2, l = pcall(fr.GetFrameLevel, fr)
  s, l = ok and ns.str(s), ok2 and ns.num(l)
  if s and l and STRATA[s] then
    if STRATA[s] > STRATA[best.s] then best.s, best.l = s, l
    elseif STRATA[s] == STRATA[best.s] and l > best.l then best.l = l end
  end
  if depth > 0 and fr.GetChildren then
    for _, c in ipairs({ fr:GetChildren() }) do
      if type(c) == "table" and c.GetFrameStrata then topOf(c, depth - 1, best) end
    end
  end
  return best
end

-- Right edge of the target frame's visible art (the level badge / skull sits there), in screen pixels.
-- The portrait object the client reports does not match the ring it draws, so anchoring to it put the
-- number on top of the level badge. Buffs, target-of-target and the cast bar are left out.
local SKIP = { "Buff", "Debuff", "ToT", "SpellBar", "Spellbar", "Totem", "Aura" }
local function artEdge()
  local tf = TargetFrame
  if not tf then return nil end
  local okS, ts = pcall(tf.GetEffectiveScale, tf); ts = okS and ns.num(ts) or 1
  local okT, top = pcall(tf.GetTop, tf); local okB, bot = pcall(tf.GetBottom, tf)
  top, bot = okT and ns.num(top), okB and ns.num(bot)
  if not (top and bot) then return nil end
  top, bot = top * ts, bot * ts
  local best
  local function look(r)
    local ok, vis = pcall(r.IsVisible, r)
    if not (ok and vis == true) then return end
    local okA, a = pcall(r.GetAlpha, r)
    if okA and ns.num(a) and a < 0.05 then return end
    local ok1, right = pcall(r.GetRight, r)
    local ok2, w = pcall(r.GetWidth, r)
    local ok3, _, cy = pcall(r.GetCenter, r)
    right, w, cy = ok1 and ns.num(right), ok2 and ns.num(w), ok3 and ns.num(cy)
    if not (right and w and cy) or w < 2 or w > 250 then return end
    local okE, s = pcall(r.GetEffectiveScale, r); s = okE and ns.num(s) or 1
    right, cy = right * s, cy * s
    if cy < bot or cy > top then return end
    if not best or right > best.x then best = { x = right, y = cy } end
  end
  local function skip(fr)
    local ok, name = pcall(fr.GetName, fr); name = ok and ns.str(name)
    if not name then return false end
    for _, k in ipairs(SKIP) do if name:find(k, 1, true) then return true end end
    return false
  end
  local function walk(fr, depth)
    if fr.GetRegions then
      for _, r in ipairs({ fr:GetRegions() }) do if type(r) == "table" then look(r) end end
    end
    if depth > 0 and fr.GetChildren then
      for _, c in ipairs({ fr:GetChildren() }) do
        if type(c) == "table" and not skip(c) then
          local ok, vis = pcall(c.IsVisible, c)
          if ok and vis == true then walk(c, depth - 1) end
        end
      end
    end
  end
  pcall(walk, tf, 5)
  return best
end

-- Moved with /hf move: then it stays where it was put. Not moved: it follows the game's target frame, and when
-- that frame is hidden (another unit frame addon) it sits under your character, where you can find and move it.
local FREE = { "CENTER", "CENTER", 0, -140 }
local function frameShown()
  local tf = TargetFrame
  if not tf then return false end
  local ok, vis = pcall(tf.IsVisible, tf)
  return ok and vis == true
end
local function free(where)
  box:ClearAllPoints(); box:SetPoint(where[1], UIParent, where[2], where[3], where[4])
  box.anchored, box.edge, box.free = nil, nil, true
  box:SetFrameStrata("HIGH")
  return true
end
local function place()
  if ns.db and ns.db.threatPoint then return free(ns.db.threatPoint) end
  if not frameShown() then return free(FREE) end
  if box.free then box.free = nil; box.anchored, box.layered = nil, nil end
  local p = portrait()
  if not p then return false end
  local now = GetTime()
  if not box.anchored or now - box.anchored > 1 then
    box.anchored = now
    local e = artEdge()
    local us = ns.num(UIParent:GetEffectiveScale()) or 1
    box:ClearAllPoints()
    if e then
      box.edge = e
      box:SetPoint("LEFT", UIParent, "BOTTOMLEFT", e.x / us + 6, e.y / us)   -- just right of the level badge
    else
      box.edge = nil
      box:SetPoint("LEFT", p, "RIGHT", 14, 0)
    end
  end
  if not box.layered or now - box.layered > 2 then
    box.layered = now
    pcall(function()
      local top = topOf(TargetFrame, 5)
      box.top = top
      box:SetFrameStrata(top.s); box:SetFrameLevel(math.min(top.l + 5, 9000))
    end)
  end
  return true
end

-- green while safe, yellow and orange as you close in, red when the mob is on you
local function colour(pct, tanking)
  if tanking then return 1, 0.2, 0.15 end
  if pct >= 90 then return 1, 0.5, 0.1 end
  if pct >= 60 then return 1, 0.85, 0.15 end
  return 0.4, 0.95, 0.4
end

local function threatOf(unit)
  if not UnitDetailedThreatSituation then return nil end
  local ok, tanking, _, pct = pcall(UnitDetailedThreatSituation, unit, "target")
  if not ok then return nil end
  return tanking, pct
end

local function update()
  if not box then make() end
  local now = GetTime()
  if (testUntil and now < testUntil) or (ns.hud and ns.hud.demo() and ns.db and ns.db.threat) then
    if place() then
      box.text:SetText("75%"); box.text:SetTextColor(colour(75, false))
      box:Show()
    end
    return
  end
  testUntil = nil
  if not (ns.db and ns.db.threat) or not UnitExists("target") or (UnitIsDead and UnitIsDead("target")) or not place() then
    box:Hide(); return
  end
  local tanking, pct = threatOf("player")
  if ns.secret(pct) then
    -- the client hides the number from addons in combat, but its own widgets may still print it
    local ok = pcall(box.text.SetFormattedText, box.text, "%d%%", pct)
    if not ok then box:Hide(); return end
    box.text:SetTextColor(1, 0.82, 0)
    box:Show(); return
  end
  pct = ns.num(pct)
  if not pct then box:Hide(); return end
  local mine = (not ns.secret(tanking)) and tanking and true or false
  box.text:SetFormattedText("%d%%", pct)
  box.text:SetTextColor(colour(pct, mine))
  box:Show()
end
local function safe() ns.try("threat", update) end

ns.on("HF_READY", function()
  ns.on("UNIT_THREAT_LIST_UPDATE", safe)
  ns.on("UNIT_THREAT_SITUATION_UPDATE", safe)
  ns.on("PLAYER_TARGET_CHANGED", function() if box then box.anchored = nil end; safe() end)
  ns.on("PLAYER_REGEN_ENABLED", safe)
  ns.on("PLAYER_REGEN_DISABLED", safe)
  -- four looks a second: while the number shows (so it can hide), or in a fight with the module on
  if C_Timer and C_Timer.NewTicker then
    C_Timer.NewTicker(0.25, function()
      if box and box:IsShown() then safe(); return end
      if not (ns.db and ns.db.threat) then return end
      if UnitAffectingCombat and ns.plain(UnitAffectingCombat("player")) == true then safe() end
    end)
  end
  -- one of the pieces /hf move lets you drag; "Reset places" puts it back on the target frame
  if ns.hud then
    ns.hud.add({ key = "threatPoint", label = ns.N("Threat %"), w = 60, h = 24, refresh = safe,
      place = function() if box then box.anchored = nil end; safe() end,
      reset = function() ns.db.threatPoint = nil end,
      point = function()
        if ns.db.threatPoint then return ns.hud.point("threatPoint") end
        if not box then make() end
        place()
        local ok, l, b = pcall(function() return box:GetLeft(), box:GetBottom() end)
        if ok and ns.num(l) and ns.num(b) then return "BOTTOMLEFT", UIParent, "BOTTOMLEFT", l, b end
        return FREE[1], UIParent, FREE[2], FREE[3], FREE[4]
      end })
  end
end)

function ns.threatRefresh() safe() end
-- /hf threat: says what the addon sees, for when the number does not show
function ns.threatDiag()
  local function kind(v) return ns.secret(v) and L("hidden by the client") or tostring(v) end
  ns.say(L("threat module %s, game threat API %s", ns.db.threat and L("on") or L("OFF"), UnitDetailedThreatSituation and L("found") or L("MISSING")))
  local p, which = portrait()
  local px, py = 0, 0; if p then pcall(function() px, py = p:GetCenter() end) end
  local bx, by = 0, 0; if box then pcall(function() bx, by = box:GetCenter() end) end
  ns.say(L("portrait #%s at %d,%d; number at %d,%d; target %s", tostring(which), ns.num(px) or -1, ns.num(py) or -1, ns.num(bx) or -1, ns.num(by) or -1, UnitExists("target") and L("yes") or L("none")))
  if UnitDetailedThreatSituation then
    local ok, tanking, status, pct = pcall(UnitDetailedThreatSituation, "player", "target")
    ns.say(L("you on target: %s", ok and L("tanking %s, status %s, percent %s", kind(tanking), kind(status), kind(pct)) or L("error")))
  end
  ns.say(L("anchor: %s", (box and box.edge) and L("right of the frame art at %d,%d", box.edge.x, box.edge.y) or L("portrait (art edge not found)")))
  ns.say(L("number is %s", (box and box:IsShown()) and L("shown") or L("hidden")) .. (box and box.top and L(", layer %s %s", box.top.s, tostring(box.top.l)) or "")
    .. (box and L(", text \"%s\" width %s", tostring(box.text:GetText()), tostring(ns.num(box.text:GetStringWidth()) or "?")) or ""))
end
function ns.threatTest()
  testUntil = GetTime() + 8
  safe()
  if box and box:IsShown() then ns.say(L("threat preview on the target portrait for 8 seconds."))
  else ns.say(L("target something first: the threat number sits on the target frame's portrait.")) end
  if C_Timer and C_Timer.After then C_Timer.After(8.2, safe) end
end
end)
