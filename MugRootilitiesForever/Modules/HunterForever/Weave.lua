-- MRF integration, modified 2026-12-12. See CREDITS.md and module notices.
local _, M = ...
M.file("hunter", function(...)
-- Hunter Forever: melee weaving. A cue on your screen (shoot, go in, hit, go out), a strip that says where you stand
-- (melee, dead zone, weave spot, range), and the abilities that fit that place with their cooldowns.
-- No swing bars: the game has its own (Options, Combat).
-- What the game still tells addons in a fight: whether Auto Shot / Wing Clip / an item would reach your target, your
-- own casts, and one event per auto attack of yours (PLAYER_SWING). Distance, buffs and cooldowns are hidden, so
-- cooldowns are counted from your own casts.
-- Copyright (C) 2026 Memarised. GPL-3.0, see LICENSE.txt.
local _, ns = ...
local L, N = ns.L, ns.N
local U = ns.ui
local H = ns.hud
local W = {}
ns.weave = W

local AUTO_SHOT = 75
W.STRIDER, W.EXPOSE, W.LONE_WOLF, W.WING_CLIP = 1317257, 1310532, 415370, 2974
-- range checks by item: the item need not be in your bags, only known to the client
local ITEM_7, ITEM_10, ITEM_20 = 8149, 9606, 10645
local SWING_MAIN, SWING_RANGED = 0, 2          -- Enum.PlayerSwingType
local RESET_GRACE = 0.1        -- a ranged swing event this soon after a melee hit is a reset, not a shot
local WINDUP = 0.5             -- Auto Shot: you must stand still this long before it fires
local SETTLE = 0.08            -- a new zone must read the same this long
local STAY = 0.5               -- worth waiting this long in melee for the next swing
local OUT_DEFAULT, IN_DEFAULT = 0.95, 1.0

-- the abilities the weave uses. at: where they work; cd: the game's own cooldown (talents: learned from your casts)
W.SPELLS = {
  { key = "raptor", id = 2973, cd = 6, at = "melee" },
  { key = "bite", id = 1495, cd = 5, at = "melee" },
  { key = "trap", id = 13795, cd = 30, at = "melee", also = { 13813, 1499, 13809 } },
  { key = "kick", id = W.STRIDER, cd = 8, at = "melee", share = 2 },
  { key = "sting", id = 1978, cd = 15, at = "range" },
  { key = "arcane", id = 3044, cd = 6, at = "range" },
  { key = "multi", id = 2643, cd = 6, at = "range", also = { 19434 }, share = 2 },  -- Aimed Shot shares its cooldown
}
-- share: the game's cooldown category. Since the 4 Dec 2026 hotfix Strider Kick is in category 2 with Multi-Shot and
-- Aimed Shot: a kick locks them for 8 s, a Multi-Shot or Aimed Shot locks the kick for 6 s.
local byKey = {}
for _, s in ipairs(W.SPELLS) do byKey[s.key] = s end

-- everything the cue is decided from
local st = { resets = true }
W.st = st

-- ---------------------------------------------------------------- what you know
local function knows(id)
  if not id then return false end
  for _, fn in ipairs({ IsPlayerSpell or false, IsSpellKnown or false }) do
    if fn then
      local ok, yes = pcall(fn, id)
      if ok and ns.plain(yes) == true then return true end
    end
  end
  -- a higher rank may have replaced rank 1: by name the game only answers for spells in your book
  local name = ns.spellName(id)
  if name and C_Spell and C_Spell.GetSpellInfo then
    local ok, info = pcall(C_Spell.GetSpellInfo, name)
    if ok and type(info) == "table" and ns.num(info.spellID) then return true end
  end
  return false
end
W.knows = knows
local known = {}
function W.known(key)
  if known[key] == nil then known[key] = knows(byKey[key].id) end
  return known[key]
end
function W.forget() for k in pairs(known) do known[k] = nil end; W.kickKnown = nil end

-- on for this character? "survival": with Strider Kick; "any": every hunter who has Raptor Strike
function W.active()
  if not ns.db or not ns.isHunter() then return false end
  local mode = ns.db.weave
  if mode == "any" then return true end
  if mode ~= "survival" then return false end
  return W.known("kick")
end

-- ---------------------------------------------------------------- where you stand
local function spellIn(id, byName)
  if not (C_Spell and C_Spell.IsSpellInRange) then return nil end
  local v
  local name = byName and ns.spellName(id)
  if name then local ok, r = pcall(C_Spell.IsSpellInRange, name, "target"); if ok then v = ns.plain(r) end end
  if v == nil then local ok, r = pcall(C_Spell.IsSpellInRange, id, "target"); if ok then v = ns.plain(r) end end
  return v
end
local function itemIn(id)
  if not (C_Item and C_Item.IsItemInRange) then return nil end
  local ok, r = pcall(C_Item.IsItemInRange, id, "target")
  if ok then return ns.plain(r) end
end

-- Only a living enemy may be asked about: in a fight the game blocks item range checks on anything else.
function W.liveTarget()
  if ns.plain(UnitExists("target")) ~= true then return false end
  if UnitIsDeadOrGhost and ns.plain(UnitIsDeadOrGhost("target")) ~= false then return false end
  return UnitCanAttack ~= nil and ns.plain(UnitCanAttack("player", "target")) == true
end

-- "melee", "dead", "spot" (shooting range, within about 10 yards: the place to weave from), "range", "far", or nil.
-- r: the readings (true / false / nil = not told). prev: the zone before; swung: a melee swing of yours just landed.
function W.zone(r, prev, swung)
  if r.shoot == nil and r.clip == nil and r.i7 == nil then return nil end
  if r.shoot then
    if r.i10 == false then return "range" end
    return "spot"
  end
  local melee = r.clip
  if melee == nil then melee = r.i7 end
  if melee == nil and swung then melee = true end
  if melee then return "melee" end
  if r.i20 == true or r.i10 == true then return "dead" end
  if r.i20 == false or r.i10 == false then return "far" end
  -- no item answers (not loaded yet): the zone before says which side of the shooting range this is
  if prev == "melee" or prev == "spot" or prev == "dead" then return "dead" end
  return "far"
end

local clipLies = false         -- Wing Clip called a target in range that Auto Shot also reaches: never ask it again
local reading = {}
function W.read()
  local r = reading
  r.shoot = spellIn(AUTO_SHOT)
  r.clip = nil
  if not clipLies then r.clip = spellIn(W.WING_CLIP, true) end
  if r.clip and r.shoot then clipLies = true; r.clip = nil end
  r.i7, r.i10, r.i20 = itemIn(ITEM_7), itemIn(ITEM_10), itemIn(ITEM_20)
  return r
end
function W.clipBroken() return clipLies end

-- ---------------------------------------------------------------- the cue
-- seconds until an ability is ready (0 = ready), or nil when you do not know it
function W.readyIn(key, now)
  if not W.known(key) then return nil end
  return math.max(0, (st[key .. "At"] or 0) - now)
end

local function shotDue(now)
  if not st.shotAt then return nil end
  local due = st.shotAt + st.shotDur
  -- a melee hit restarts Auto Shot's timer (a Forever bug since the beta; measured below, see W.swing)
  if st.resets and st.hitAt and st.hitAt > st.shotAt then due = math.max(due, st.hitAt + st.shotDur) end
  return due - now
end
W.shotDue = shotDue

-- Is there anything to hit with, on arriving in melee `arrive` seconds from now?
local function worthIt(now, arrive)
  local swing = st.swingAt and math.max(0, st.swingAt + st.swingDur - now) or 0
  local raptor, kick, bite = W.readyIn("raptor", now), W.readyIn("kick", now), W.readyIn("bite", now)
  if raptor and raptor <= arrive + 0.1 and swing <= arrive + 0.1 then return true end
  if kick and kick <= arrive + 0.1 then return true end
  if bite and st.biteLit and bite <= arrive + 0.1 then return true end
  return false
end
W.worthIt = worthIt

-- how long after an Auto Shot going in still pays. A hit restarts the shot, so a late start throws that time away;
-- without the restart there is time until the next shot is 1.5 s away.
function W.window()
  local w = (ns.db and ns.db.weaveWindow) or 0.75
  if not st.resets and st.shotDur then w = math.max(w, st.shotDur - 1.5) end
  return w
end

-- What to do in melee: list = keys of the abilities to press now; nil when there is nothing left to wait for.
function W.hits(now)
  local list = {}
  local swing = st.swingAt and (st.swingAt + st.swingDur - now) or 0
  local raptor, bite, kick, trap = W.readyIn("raptor", now), W.readyIn("bite", now), W.readyIn("kick", now), W.readyIn("trap", now)
  if raptor and raptor <= 0.2 and swing <= STAY then list[#list + 1] = "raptor" end
  if bite and st.biteLit and bite <= 0.2 then list[#list + 1] = "bite" end
  if trap and trap <= 0 and #list > 0 and ns.db.weaveTrap then list[#list + 1] = "trap" end
  if kick and kick <= 0.2 then list[#list + 1] = "kick" end
  if #list == 0 and swing > 0 and swing <= STAY then list[1] = "swing" end
  return #list > 0 and list or nil
end

-- cue, seconds (a countdown or nil), full (the length that countdown started from), hits
--   "shoot"  stay and shoot            "in"    go in now          "still" stand still, the shot is winding up
--   "run"    in the dead zone, going in "hit"   in melee, press    "out"   leave
--   "back"   in the dead zone, going out       "dead" standing in the dead zone   "far" "closer"
function W.cue(now, zone)
  if not zone then return nil end
  if zone == "far" then return "far" end
  local due = shotDue(now)
  if zone == "melee" then
    local hits = W.hits(now)
    -- the shot is nearly due again: leave even with something left, when you already hit this trip
    local leaveIn = due and (due - WINDUP - (st.out or OUT_DEFAULT))
    if hits and not (st.tripHit and leaveIn and leaveIn <= 0) then return "hit", nil, nil, hits end
    return "out", leaveIn and leaveIn > 0 and leaveIn or nil, st.shotDur
  end
  if zone == "dead" then
    if not st.moving and st.zoneAt and now - st.zoneAt > 0.6 then return "dead" end
    if st.from == "melee" then
      local left = due and (due - WINDUP)
      return "back", left and left > 0 and left or nil, st.shotDur
    end
    return "run"
  end
  -- able to shoot
  if not due then return "shoot" end
  if due <= WINDUP + 0.1 then
    if st.moving then return "still", due > 0 and due or nil, WINDUP end
    return "shoot", due > 0 and due or nil, WINDUP
  end
  local since, w = now - st.shotAt, W.window()
  if st.hitAt and st.hitAt > st.shotAt then return "shoot" end          -- no shot since the last hit yet
  if since <= w and worthIt(now, st.into or IN_DEFAULT) then
    if zone == "spot" then return "in", w - since, w end
    return "closer"
  end
  return "shoot"
end

-- ---------------------------------------------------------------- what happens
local function smooth(old, new) return old and old * 0.6 + new * 0.4 or new end

-- one auto attack of yours
function W.swing(dur, kind)
  local now = GetTime()
  dur, kind = ns.num(dur), ns.num(kind)
  if not dur or dur <= 0 then return end
  local f = st.fight
  if kind == SWING_MAIN then
    st.swingAt, st.swingDur, st.hitAt = now, dur, now
    if st.zone == "melee" or st.zone == "dead" then st.tripHit = true end
    if f then f.hits = f.hits + 1 end
  elseif kind == SWING_RANGED then
    if st.hitAt and now - st.hitAt <= RESET_GRACE then
      st.resets, st.resetSeen = true, "yes"         -- the game restarted the shot on a melee hit
      st.shotDur = dur
      return
    end
    -- a shot long before a restarted timer could have fired: hits do not restart it
    if st.shotAt and st.hitAt and st.hitAt > st.shotAt and now < st.hitAt + math.min(dur, st.shotDur) * 0.8 then
      st.resets, st.resetSeen = false, "no"
    end
    if f then
      f.shots = f.shots + 1
      local due = shotDue(now)
      if due and due < -0.1 and due > -4 then f.late = f.late - due; f.lateN = f.lateN + 1 end
    end
    st.shotAt, st.shotDur = now, dur
  end
end

-- one spell of yours went off
function W.cast(id)
  id = ns.num(id)
  if not id then return end
  local name = ns.spellName(id)
  local now = GetTime()
  for _, s in ipairs(W.SPELLS) do
    local mine = id == s.id or (name and name == ns.spellName(s.id))
    if not mine and s.also then for _, o in ipairs(s.also) do if id == o or (name and name == ns.spellName(o)) then mine = true end end end
    if mine then
      known[s.key] = known[s.key] or (id == s.id) or nil
      local cd = ns.db.weaveCd[s.key] or s.cd
      st[s.key .. "At"] = now + cd
      -- the others in its cooldown category are locked as long as this one
      if s.share then
        for _, o in ipairs(W.SPELLS) do
          if o ~= s and o.share == s.share then st[o.key .. "At"] = math.max(st[o.key .. "At"] or 0, now + cd) end
        end
      end
      if s.key == "bite" then st.biteLit = false end
      if st.fight then st.fight[s.key] = (st.fight[s.key] or 0) + 1 end
      -- learn the real length (talents, or a Forever value unlike the table's) where the game tells it;
      -- above twice the table's value it is something else (a shared lockout), not this ability's cooldown
      if s.key ~= "sting" and C_Spell and C_Spell.GetSpellCooldown and C_Timer and C_Timer.After then
        C_Timer.After(0.2, function()
          local ok, info = pcall(C_Spell.GetSpellCooldown, id)
          local d = ok and type(info) == "table" and ns.num(info.duration) or nil
          local start = d and ns.num(info.startTime)
          if d and start and d > 1.6 and d <= s.cd * 2 + 0.5 then
            ns.db.weaveCd[s.key] = d
            st[s.key .. "At"] = start + d
          end
          -- and where the game tells it, the real lockout on the others in the category
          if s.share then
            for _, o in ipairs(W.SPELLS) do
              if o ~= s and o.share == s.share and W.known(o.key) then
                local ok2, oi = pcall(C_Spell.GetSpellCooldown, ns.spellName(o.id) or o.id)
                local od = ok2 and type(oi) == "table" and ns.num(oi.duration) or nil
                local os = od and ns.num(oi.startTime)
                if od and os and od > 1.6 and od <= 20 then st[o.key .. "At"] = os + od end
              end
            end
          end
        end)
      end
    end
  end
end

-- Mongoose Bite: lit after a dodge or an Expose Prey proc
function W.readBite()
  if not W.known("bite") then st.biteLit = false; return end
  local v
  if C_Spell and C_Spell.IsSpellUsable then
    local ok, r = pcall(C_Spell.IsSpellUsable, ns.spellName(byKey.bite.id) or byKey.bite.id)
    if ok then v = ns.plain(r) end
  end
  if v ~= nil then st.biteLit = v end
end

local TRIP_IN, TRIP_OUT = { spot = true, range = true }, { melee = true }
-- you crossed into another zone
function W.enter(zone, now)
  local old = st.zone
  if zone == old then return end
  local f = st.fight
  if old == "dead" and f and st.zoneAt then f.dead = f.dead + (now - st.zoneAt) end
  if zone == "dead" then
    if TRIP_IN[old] or TRIP_OUT[old] then st.from = old; st.crossAt = now end
  elseif old == "dead" and st.crossAt then
    -- a whole crossing: remember how long yours takes
    local took = now - st.crossAt
    if took >= 0.3 and took <= 2.5 then
      if zone == "melee" and TRIP_IN[st.from or ""] then st.into = smooth(st.into, took)
      elseif TRIP_IN[zone] and st.from == "melee" then st.out = smooth(st.out, took) end
    end
    st.crossAt = nil
  end
  if zone == "melee" and not st.trip then
    st.trip, st.tripHit = true, st.hitAt and now - st.hitAt < 0.5 or false
    if f then f.trips = f.trips + 1 end
  elseif TRIP_IN[zone] and st.trip then
    st.trip = nil
    if f and st.tripHit then f.good = f.good + 1 end
    st.tripHit = nil
  end
  st.zone, st.zoneAt = zone, now
end

function W.newTarget()
  st.zone, st.zoneAt, st.from, st.crossAt, st.trip, st.tripHit, st.cand = nil, nil, nil, nil, nil, nil, nil
  st.stingAt = nil               -- whether this target has your sting is not known
end

-- ---------------------------------------------------------------- the last fight, in numbers
function W.startFight()
  st.fight = { at = GetTime(), shots = 0, hits = 0, trips = 0, good = 0, late = 0, lateN = 0, dead = 0 }
end
function W.endFight()
  local f = st.fight
  st.fight = nil
  if not f then return end
  f.time = GetTime() - f.at
  f.at = nil
  if f.trips >= 2 and f.time >= 10 then ns.char().weaveLast = f end
  local c = ns.char()
  c.weaveInto, c.weaveOut = st.into, st.out
end

-- ---------------------------------------------------------------- the piece on your screen
-- Drawn with the game's own parts, so it sits beside the swing bars and the Cooldown Manager as one of them.
local ZONES = { { "melee", N("Melee"), { 0.85, 0.5, 0.15 } }, { "dead", N("Dead zone"), { 0.75, 0.12, 0.1 } },
  { "spot", N("Weave spot"), { 0.2, 0.65, 0.22 } }, { "range", N("Range"), { 0.2, 0.45, 0.8 } } }
local WIDTH, CUE_H, STRIP_H, ICON, STEP = 280, 26, 20, 32, 37
local STRIP_Y, ICON_Y = -(CUE_H + 3), -(CUE_H + STRIP_H + 11)
local HEIGHT = CUE_H + STRIP_H + 11 + ICON
-- the game's text colours; the third value = which of the game's swing bars the countdown belongs to
local WHITE, GOLD, GREEN, ORANGE, RED, GREY = { 1, 1, 1 }, { 1, 0.82, 0 }, { 0.1, 1, 0.1 }, { 1, 0.5, 0.25 }, { 1, 0.13, 0.13 }, { 0.5, 0.5, 0.5 }
local CUES = {
  shoot = { N("Shoot"), WHITE, "ranged" }, ["in"] = { N("Go in"), GREEN, "mainhand" }, still = { N("Stand still"), GOLD, "ranged" },
  run = { N("Run in"), GREEN, "mainhand" }, hit = { N("Hit"), GOLD, "mainhand" }, out = { N("Go out"), ORANGE, "ranged" },
  back = { N("Keep going out"), ORANGE, "ranged" }, dead = { N("Dead zone: move"), RED, "ranged" }, far = { N("Too far"), GREY, "ranged" },
  closer = { N("Step to 10 yards"), WHITE, "mainhand" }, idle = { N("No target"), GREY, "ranged" },
}
-- when the piece shows: "fight" only in a fight, "target" whenever a living enemy is targeted,
-- "always" also with no target (the ability icons and their cooldowns stay up). Older settings: weaveFight.
function W.when()
  local w = ns.db.weaveWhen
  if w == "fight" or w == "target" or w == "always" then return w end
  return ns.db.weaveFight == false and "target" or "fight"
end
W.CUES = CUES
local FLAT = { ranged = { 0.3, 0.55, 0.5 }, mainhand = { 0.65, 0.55, 0.42 } }    -- where the client lacks the bar art
local hud

function W.place()
  if not hud then return end
  hud:ClearAllPoints(); hud:SetPoint(H.point("weavePoint"))
  if hud.SetScale then hud:SetScale(ns.db.weaveScale or 1) end
end

local function makeHud()
  hud = CreateFrame("Frame", "HunterForeverWeave", UIParent)
  hud:SetSize(WIDTH, HEIGHT); hud:SetFrameStrata("MEDIUM")

  -- what to do, and its countdown: the game's swing bar
  local bar = U.barFrame(hud, WIDTH, CUE_H); bar:SetPoint("TOPLEFT", 0, 0)
  hud.fill = {}
  for kind, c in pairs(FLAT) do
    local t = bar.inner:CreateTexture(nil, "ARTWORK"); t:SetPoint("TOPLEFT"); t:SetPoint("BOTTOMLEFT"); t:SetWidth(1)
    -- dimmed: the words lie on it
    if U.art(t, "ui-swingtimerbar-filling-" .. kind) then t:SetVertexColor(0.5, 0.5, 0.5) else U.fill(t, c, { c[1] * 0.6, c[2] * 0.6, c[3] * 0.6 }) end
    t:Hide(); hud.fill[kind] = t
  end
  hud.full = bar.inner.W
  hud.pip = bar.inner:CreateTexture(nil, "OVERLAY"); hud.pip:SetSize(5, CUE_H); hud.pip:Hide()
  hud.pipOk = U.art(hud.pip, "ui-swingtimerbar-pip")
  hud.cue = U.text(bar.inner, 15, WHITE); hud.cue:SetPoint("CENTER", 0, 0); hud.cue:SetJustifyH("CENTER"); hud.cue:SetJustifyV("MIDDLE")
  hud.left = U.text(bar.inner, 12, WHITE); hud.left:SetPoint("RIGHT", -8, 0); hud.left:SetJustifyH("RIGHT"); hud.left:SetJustifyV("MIDDLE")

  -- where you stand, near to far: four parts inside one bar of the same kind
  local strip = U.barFrame(hud, WIDTH, STRIP_H); strip:SetPoint("TOPLEFT", 0, STRIP_Y)
  hud.seg = {}
  local w = strip.inner.W / #ZONES
  for n, z in ipairs(ZONES) do
    local s = { key = z[1] }
    s.tex = strip.inner:CreateTexture(nil, "ARTWORK"); s.tex:SetSize(w - 1, strip.inner.H); s.tex:SetPoint("TOPLEFT", (n - 1) * w + 0.5, 0)
    if U.art(s.tex, "UI-HUD-CoolDownManager-Bar") then s.tex:SetVertexColor(z[3][1], z[3][2], z[3][3])
    else U.fill(s.tex, z[3], { z[3][1] * 0.6, z[3][2] * 0.6, z[3][3] * 0.6 }) end
    s.tex:Hide()
    s.text = U.text(strip.inner, 10, WHITE); s.text:SetPoint("CENTER", strip.inner, "LEFT", (n - 0.5) * w, 0); s.text:SetJustifyV("MIDDLE")
    s.text:SetText(L(z[2])); U.fit(s.text, w - 8)
    if n > 1 then
      local d = strip.inner:CreateTexture(nil, "BORDER"); d:SetSize(1, strip.inner.H - 2); d:SetPoint("LEFT", (n - 1) * w, 0)
      d:SetColorTexture(0.45, 0.34, 0.17, 0.8)
    end
    hud.seg[n] = s
  end

  hud.icons = {}
  for n = 1, #W.SPELLS do hud.icons[n] = U.cooldownIcon(hud, ICON); hud.icons[n]:Hide() end
  hud:Hide()
  W.hud = hud
  W.place()
end

local SOUND = { ["in"] = "READY_CHECK", out = "MAP_PING" }
local lastCue
local function sound(cue)
  if cue == lastCue then return end
  lastCue = cue
  local kit = ns.db.weaveSound and SOUND[cue] and SOUNDKIT and SOUNDKIT[SOUND[cue]]
  if kit and PlaySound then pcall(PlaySound, kit, "Master") end
end

local function drawBar(cue, left, full, hits)
  local c = CUES[cue]
  local words = L(c[1])
  if cue == "hit" and hits and hits[1] ~= "swing" then
    words = ns.spellName(byKey[hits[1]].id) or words
  end
  if words ~= hud.words then hud.words = words; hud.cue:SetText(words); U.fit(hud.cue, hud.full - 80) end
  hud.cue:SetTextColor(c[2][1], c[2][2], c[2][3])
  hud.left:SetText(left and ("%.1f"):format(left) or "")
  -- fills up towards the moment, as the game's swing bars do
  local part = left and full and full > 0 and 1 - math.max(0, math.min(1, left / full)) or 0
  for kind, t in pairs(hud.fill) do
    local on = part > 0 and kind == c[3]
    if on then t:SetWidth(math.max(1, hud.full * part)) end
    t:SetShown(on)
    if on then hud.pip:ClearAllPoints(); hud.pip:SetPoint("CENTER", t, "RIGHT", 0, 0) end
  end
  hud.pip:SetShown(part > 0 and hud.pipOk)
end

-- the abilities: lit where they work, dark elsewhere, the game's glow on the ones to press
local function drawIcons(now, zone, cue, hits)
  local want = {}
  for _, k in ipairs(hits or {}) do want[k] = true end
  local here = zone == "melee" and "melee" or ((zone == "spot" or zone == "range") and "range" or "")
  local at, x, last = {}, 0, nil
  for n, s in ipairs(W.SPELLS) do
    if ns.db.weaveIcons and (W.known(s.key) or H.demo() or W.demo) then
      if last and last ~= s.at then x = x + 9 end
      at[n] = x; x = x + STEP; last = s.at
    end
  end
  local start = math.floor((WIDTH - (x - (STEP - ICON))) / 2 + 0.5)
  for n, s in ipairs(W.SPELLS) do
    local b = hud.icons[n]
    if at[n] then
      if b.at ~= start + at[n] then
        b.at = start + at[n]
        b:ClearAllPoints(); b:SetPoint("TOPLEFT", b.at, ICON_Y)
      end
      b:SetIcon(ns.spellIcon(s.id) or "Interface\\Icons\\INV_Misc_QuestionMark")
      local r = W.readyIn(s.key, now) or 0
      local usable = r <= 0 and (s.key ~= "bite" or st.biteLit == true)
      b:SetTint(s.at == here and (usable or r > 0) and 1 or 0.4)
      local ready = st[s.key .. "At"]
      if r > 0 and ready then
        local cd = ns.db.weaveCd[s.key] or s.cd
        b:SetCooldown(ready - cd, cd)
      else b:SetCooldown(nil, nil) end
      b:SetGlow(want[s.key] or (here == "range" and s.at == "range" and usable and (cue == "shoot" or (cue == "in" and s.key ~= "multi"))))
      b.time:SetText(r > 0.05 and (r < 3 and ("%.1f"):format(r) or tostring(math.ceil(r))) or "")
      b:Show()
    else
      b:SetGlow(false); b:Hide()
    end
  end
end

local function draw(now, zone, cue, left, full, hits)
  if not hud then makeHud() end
  drawBar(cue, left, full, hits)
  for _, s in ipairs(hud.seg) do
    local on = s.key == zone
    s.tex:SetShown(on)
    if on then s.text:SetTextColor(1, 1, 1) else s.text:SetTextColor(0.5, 0.5, 0.5) end
  end
  drawIcons(now, zone, cue, hits)
  hud:Show()
end

-- preview: one whole weave, one step a second
local DEMO = { { "spot", "shoot", 0.4, 0.5 }, { "spot", "in", 0.6, 0.75 }, { "dead", "run" }, { "melee", "hit", nil, nil, { "raptor" } },
  { "melee", "hit", nil, nil, { "kick" } }, { "melee", "out", 1.2, 2.5 }, { "dead", "back", 0.8, 2.5 }, { "spot", "still", 0.3, 0.5 } }
function W.preview(seconds)
  W.demo = GetTime()
  W.demoUntil = W.demo + (seconds or #DEMO)
  W.wake()
end

local function hide()
  lastCue = nil
  if hud and hud:IsShown() then hud:Hide() end
end

-- one look; true while there is something to look at
function W.update()
  local now = GetTime()
  if W.demo and now >= W.demoUntil then W.demo = nil end
  if W.demo or (H.demo() and ns.db.weave ~= "off") then
    local d = DEMO[math.floor((now - (W.demo or 0))) % #DEMO + 1]
    draw(now, d[1], d[2], d[3], d[4], d[5])
    return true
  end
  if not W.active() or (UnitIsDeadOrGhost and ns.plain(UnitIsDeadOrGhost("player")) == true)
    or (IsMounted and ns.plain(IsMounted()) == true) then
    hide()
    return false
  end
  local when = W.when()
  if not W.liveTarget() then
    if when ~= "always" then hide(); return false end
    st.zone = nil
    draw(now, nil, "idle")
    return true
  end
  local swung = st.swingAt and now - st.swingAt < st.swingDur + 0.5
  local z = W.zone(W.read(), st.zone, swung)
  -- a new zone counts once it has read the same for a moment
  if z and st.zone and z ~= st.zone then
    if st.cand ~= z then st.cand, st.candAt = z, now end
    if now - st.candAt < SETTLE then z = st.zone end
  else st.cand = nil end
  if z then W.enter(z, now) else st.zone = nil end
  W.readBite()
  local cue, left, full, hits = W.cue(now, st.zone)
  local fight = UnitAffectingCombat and ns.plain(UnitAffectingCombat("player")) == true
  if not cue or (when == "fight" and not fight) then hide(); return true end
  sound(cue)
  draw(now, st.zone, cue, left, full, hits)
  return true
end

-- The look runs 20 times a second, and only while you have a living enemy targeted. It starts from OnUpdate, never
-- inside PLAYER_TARGET_CHANGED: a range question asked there counts as part of your click, and the game blocks it.
local driver = CreateFrame("Frame")
local acc = 0
driver:Hide()
driver:SetScript("OnUpdate", function(self, el)
  acc = acc + el
  if acc < 0.05 then return end
  acc = 0
  local more = false
  ns.try("weave", function() more = W.update() end)
  if not more then self:Hide() end
end)
function W.wake() driver:Show() end

H.add({ key = "weavePoint", label = N("Weave"), w = WIDTH, h = HEIGHT, place = W.place, refresh = W.wake })

ns.on("HF_READY", function()
  if not ns.isHunter() then return end
  local c = ns.char()
  st.into, st.out = ns.num(c.weaveInto), ns.num(c.weaveOut)
  -- range checks by item answer only once the client knows the item
  if C_Item and C_Item.RequestLoadItemDataByID then
    for _, id in ipairs({ ITEM_7, ITEM_10, ITEM_20 }) do pcall(C_Item.RequestLoadItemDataByID, id) end
  end
  ns.on("PLAYER_SWING", W.swing)
  ns.on("UNIT_SPELLCAST_SUCCEEDED", function(unit, _, id) if unit == "player" then W.cast(id) end end)
  ns.on("PLAYER_TARGET_CHANGED", function() W.newTarget(); W.wake() end)
  ns.on("PLAYER_STARTED_MOVING", function() st.moving = true end)
  ns.on("PLAYER_STOPPED_MOVING", function() st.moving = false end)
  ns.on("PLAYER_REGEN_DISABLED", function() W.startFight(); W.wake() end)
  ns.on("PLAYER_REGEN_ENABLED", function()
    W.endFight()
    st.shotAt, st.hitAt, st.swingAt = nil, nil, nil
    W.wake()
  end)
  ns.on("PLAYER_MOUNT_DISPLAY_CHANGED", function() W.wake() end)
  ns.on("PLAYER_ALIVE", function() W.wake() end)
  local function talents() W.forget(); W.wake() end
  ns.on("CHARACTER_POINTS_CHANGED", talents)
  ns.on("PLAYER_TALENT_UPDATE", talents)
  ns.on("SPELLS_CHANGED", talents)
  W.wake()                       -- "always": up from the start, with no target yet
end)

-- /hf weave check: what the game answers about your target, for when the strip is wrong
function W.diag()
  local function yn(v) if v == nil then return "?" end return v and L("yes") or L("no") end
  ns.say(L("weave: %s, Strider Kick %s, melee hits restart Auto Shot: %s", W.active() and L("on") or L("OFF"), yn(W.known("kick")),
    st.resetSeen == "yes" and L("yes") or st.resetSeen == "no" and L("no") or L("not measured yet (counted as yes)")))
  if not W.liveTarget() then ns.say(L("target a living enemy, then type it again.")); return end
  local r = W.read()
  ns.say(L("Auto Shot reaches: %s, Wing Clip reaches: %s, within 7 yd: %s, 10 yd: %s, 20 yd: %s -> %s", yn(r.shoot), clipLies and L("unreliable") or yn(r.clip),
    yn(r.i7), yn(r.i10), yn(r.i20), tostring(W.zone(r, st.zone, false))))
  ns.say(L("your run in takes %.2f s, out %.2f s", st.into or IN_DEFAULT, st.out or OUT_DEFAULT))
end
end)
