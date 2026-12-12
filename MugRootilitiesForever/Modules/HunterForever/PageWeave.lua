-- MRF integration, modified 2026-12-12. See CREDITS.md and module notices.
local _, M = ...
M.file("hunter", function(...)
-- Hunter Forever: the "Weave" page: what melee weaving needs and whether you have it, how a weave goes, the macros,
-- your last fight in numbers, and the switches of the piece on your screen (Weave.lua).
-- Copyright (C) 2026 Memarised. GPL-3.0, see LICENSE.txt.
local _, ns = ...
local L, N = ns.L, ns.N
local U = ns.ui
local H = ns.hud
local W = ns.weave

local HAWK = 13165
local SWAP_CVAR = "autoRangedCombat"      -- the game's own "swap Auto Attack and Auto Shot by range" option
local MARK = { [true] = "Interface\\RaidFrame\\ReadyCheck-Ready", [false] = "Interface\\RaidFrame\\ReadyCheck-NotReady" }

local function cvar(name)
  local fn = (C_CVar and C_CVar.GetCVar) or GetCVar
  if not fn then return nil end
  local ok, v = pcall(fn, name)
  return ok and ns.str(v) or nil
end
local function locked() return InCombatLockdown and InCombatLockdown() and true or false end

-- an icon: a spell (number), a file (string) or a texture the game gave us ({ texture })
local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"
local function iconOf(v)
  if type(v) == "table" then return v[1] or QUESTION end
  return type(v) == "string" and v or v and ns.spellIcon(v) or QUESTION
end

-- ---------------------------------------------------------------- the checklist
local function instant(id)
  local fn = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  if not (fn and id) then return nil end
  local ok, _, _, _, equip, _, class = pcall(fn, id)
  if ok then return ns.str(equip), ns.num(class) end
end
local function quiver()
  if not (C_Container and C_Container.ContainerIDToInventoryID) then return nil end
  for bag = 1, 4 do
    local ok, slot = pcall(C_Container.ContainerIDToInventoryID, bag)
    slot = ok and ns.num(slot)
    local id = slot and ns.num(GetInventoryItemID("player", slot))
    if id then
      local _, class = instant(id)
      if class == 11 then return true end
    end
  end
  return false
end

-- rows: { state (true, false, nil = cannot tell), what, why, icon, fix (optional: { label, function }) }
function W.needs()
  local out = {}
  local function add(icon, state, what, why, fix) out[#out + 1] = { icon = iconOf(icon), state = state, what = what, why = why, fix = fix } end
  local function worn(slot, else_)
    local ok, t = pcall(GetInventoryItemTexture, "player", slot)
    return { ok and (ns.str(t) or ns.num(t)) or else_ }
  end
  local C = ns.care
  add(W.STRIDER, W.known("kick"), L("Talent: Strider Kick"), L("Survival 21 points, level 30. The kick and 30% speed to get out."))
  add(W.EXPOSE, W.knows(W.EXPOSE), L("Talent: Expose Prey"), L("Opens Mongoose Bite on a target with your Hunter's Mark."))
  local wolf = C and C.loneWolf() or false
  add(W.LONE_WOLF, wolf, L("Talent: Lone Wolf"), L("Marksmanship, +20% damage without a pet."))
  if wolf then add(2641, ns.plain(UnitExists("pet")) ~= true, L("Pet dismissed"), L("Lone Wolf gives nothing while a pet is out.")) end
  local main = ns.num(GetInventoryItemID("player", 16))
  local equip = instant(main)
  local speed
  if UnitAttackSpeed then local ok, s = pcall(UnitAttackSpeed, "player"); speed = ok and ns.num(s) end
  add(worn(16, "Interface\\Icons\\INV_Axe_09"), main ~= nil and equip == "INVTYPE_2HWEAPON" and (not speed or speed >= 3), L("Slow two-hander"),
    speed and main and L("Yours swings every %.1f s. Slow is better: 3.3 to 3.8.", speed) or L("Every melee hit uses its damage. Slow is better: 3.3 to 3.8."))
  add(worn(18, "Interface\\Icons\\INV_Weapon_Bow_07"), ns.num(GetInventoryItemID("player", 18)) ~= nil and ns.num(GetInventoryItemID("player", 0)) ~= nil, L("Ranged weapon and ammo"), L("Auto Shot and shots are over half of the damage."))
  add("Interface\\Icons\\INV_Misc_Quiver_03", quiver(), L("Quiver or ammo pouch"), L("It speeds up Auto Shot, 15% at best."))
  local a = C and C.aspect
  if a then add(HAWK, a.name == ns.spellName(HAWK), L("Aspect of the Hawk"), L("Not Beast: most of the damage is ranged."))
  else add(HAWK, false, L("Aspect of the Hawk"), L("Not Beast: most of the damage is ranged.")) end
  add(W.WING_CLIP, W.knows(W.WING_CLIP), L("Wing Clip trained"), L("The strip needs it to see the edge of melee."))
  local swap = cvar(SWAP_CVAR)
  local ok = nil
  if swap then ok = swap == "0" end
  add(75, ok, L("Auto attack / Auto Shot swap is off"), L("Options, Combat. It delays both swings."),
    ok == false and { L("Turn off"), function()
      if locked() then ns.say(L("not in a fight: try again after it.")); return end
      local fn = (C_CVar and C_CVar.SetCVar) or SetCVar
      if fn then pcall(fn, SWAP_CVAR, "0") end
    end } or nil)
  local stone
  if GetWeaponEnchantInfo then local okE, has = pcall(GetWeaponEnchantInfo); if okE and not ns.secret(has) then stone = has and true or false end end
  add("Interface\\Icons\\INV_Stone_SharpeningStone_05", stone, L("Sharpening stone on the weapon"), L("Dense Sharpening Stone at 60."))
  return out
end

-- ---------------------------------------------------------------- the macros
-- two macros of this character, written with your client's spell names
function W.macros()
  local function nm(id, english) return ns.spellName(id) or english end
  local raptor, bite = nm(2973, "Raptor Strike"), nm(1495, "Mongoose Bite")
  local shot = nm(75, "Auto Shot")
  return {
    { "HF Strike", ("#showtooltip %s\n/stopcasting\n/startattack\n/cast %s\n/cast %s"):format(raptor, raptor, bite) },
    { "HF Shoot", ("#showtooltip %s\n/cast !%s"):format(shot, shot) },
  }
end
function W.makeMacros()
  if locked() then ns.say(L("not in a fight: try again after it.")); return end
  if not (CreateMacro and GetMacroIndexByName) then ns.say(L("this game version does not let addons write macros.")); return end
  for _, m in ipairs(W.macros()) do
    local have = ns.num(GetMacroIndexByName(m[1])) or 0
    if have > 0 then ns.say(L("macro %s is already there, left as it is.", m[1]))
    else
      local ok, made = pcall(CreateMacro, m[1], "INV_Misc_QuestionMark", m[2], true)
      if ok and made then ns.say(L("macro %s made: drag it from the macro window (this character's tab) to a bar.", m[1]))
      else ns.say(L("macro %s could not be made: this character's macro list may be full.", m[1])) end
    end
  end
end

-- ---------------------------------------------------------------- the last fight
-- rows: { label, yours, the simulation's (or "") }, or nil before the first fight with a weave
function W.fightRows()
  local f = ns.char().weaveLast
  if not f then return nil end
  local secs = math.max(f.time, 1)
  local min = secs / 60
  local function per(n) return ("%.1f"):format((n or 0) / min) end
  return {
    { L("Auto Shots per minute"), per(f.shots), "17.4" },
    { L("Raptor Strikes per minute"), per(f.raptor), "7.7" },
    { L("Strider Kicks per minute"), per(f.kick), "" },
    { L("Trips in"), tostring(f.trips), "" },
    { L("Trips with a hit and back out"), tostring(f.good), "" },
    { L("Shots late, all together"), L("%.1f s", f.late), "" },
    { L("Time in the dead zone"), ("%.0f%%"):format(100 * f.dead / secs), "" },
    { L("Length of the fight"), L("%d s", f.time), "" },
  }
end

local STEPS = {
  { 1130, N("Before the pull"), N("Hunter's Mark, then stand on the green part of the strip, about 10 to 12 yards from the middle of the target.") },
  { 1978, N("Shoot"), N("Serpent Sting and Arcane Shot as they come up. Multi-Shot and Aimed Shot share one cooldown with Strider Kick: each locks the others. Instants are fine on the run.") },
  { "Interface\\Icons\\Ability_Rogue_Sprint", N("Go in"), N("Right after an Auto Shot leaves. Start late and you throw that shot's timer away.") },
  { 2973, N("Hit"), N("Raptor Strike, Mongoose Bite if it is lit, trap under the target, Strider Kick last: it locks Multi-Shot and Aimed Shot for 8 sec.") },
  { W.STRIDER, N("Go out"), N("On the kick's speed, across the whole dead zone. Too far costs little, too short costs the shot.") },
  { 75, N("Stand still"), N("Auto Shot needs half a second before it fires. Then again from Shoot.") },
}

-- ---------------------------------------------------------------- page: Weave
local TOP = -38                 -- the panels start under the two tabs
local LEFT, GAP = 432, 14

local function label(f, text, x, y)
  local t = U.text(f, 12, U.GOLD); t:SetPoint("TOPLEFT", x, y); t:SetText(text)
  return t
end
local function rowIcon(row, size, x, y)
  local i = row:CreateTexture(nil, "ARTWORK"); i:SetSize(size, size); i:SetPoint("TOPLEFT", x, y)
  i:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  return i
end

-- what it needs, and how one weave goes
local function buildGuide(f, page)
  label(f, L("What melee weaving needs"), 0, 0)
  f.need = U.list(f, LEFT, f.H - 18, 40, function(row)
    row.icon = rowIcon(row, 30, 6, -5)
    row.name = U.text(row, 13); row.name:SetPoint("TOPLEFT", 46, -6); row.name:SetWordWrap(false)
    row.why = U.text(row, 11, U.DIM); row.why:SetPoint("TOPLEFT", 46, -23); row.why:SetWordWrap(false)
    row.mark = row:CreateTexture(nil, "OVERLAY"); row.mark:SetSize(22, 22); row.mark:SetPoint("RIGHT", -8, 0)
    row.unsure = U.text(row, 16, U.DIM); row.unsure:SetPoint("CENTER", row.mark, "CENTER", 0, 0); row.unsure:SetJustifyV("MIDDLE"); row.unsure:SetText("?")
    row.fix = U.button(row, "", 86, 22, function(self) if self.run then self.run() end; page.redo() end)
    row.fix:SetPoint("RIGHT", row.mark, "LEFT", -8, 0)
    row.onEnter = function(r)
      if not r.item then return end
      GameTooltip:SetOwner(r, "ANCHOR_RIGHT"); GameTooltip:SetText(r.item.what, 1, 0.82, 0)
      GameTooltip:AddLine(r.item.why, 1, 1, 1, true); GameTooltip:Show()
    end
  end, function(row, n)
    local room = LEFT - 28 - 46 - 38 - (n.fix and 94 or 0)
    row.icon:SetTexture(n.icon)
    row.name:SetText(n.what); U.fit(row.name, room)
    row.why:SetText(n.why); row.why:SetWidth(room); U.fit(row.why, room)
    row.mark:SetShown(n.state ~= nil); row.unsure:SetShown(n.state == nil)
    if n.state ~= nil and not U.art(row.mark, n.state and "common-icon-checkmark" or "common-icon-redx") then row.mark:SetTexture(MARK[n.state]) end
    row.fix:SetShown(n.fix and true or false)
    if n.fix then row.fix:SetLabel(n.fix[1]); row.fix.run = n.fix[2] end
  end)
  f.need:SetPoint("TOPLEFT", 0, -18)

  local x, w = LEFT + GAP, f.W - LEFT - GAP
  label(f, L("How one weave goes"), x, 0)
  local p = CreateFrame("Frame", nil, f)
  p:SetPoint("TOPLEFT", x, -18); p:SetSize(w, f.H - 18); U.skin(p, 0.55)
  f.long = {}                    -- wrapped texts and the height they have: other languages run longer
  for n, s in ipairs(STEPS) do
    local y = -10 - (n - 1) * 62
    rowIcon(p, 34, 12, y - 2):SetTexture(iconOf(s[1]))
    local t = U.text(p, 13, U.GOLD); t:SetPoint("TOPLEFT", 58, y); t:SetText(("%d. %s"):format(n, L(s[2])))
    local d = U.text(p, 12); d:SetPoint("TOPLEFT", 58, y - 18); d:SetWidth(w - 72); d:SetSpacing(2); d:SetText(L(s[3]))
    f.long[#f.long + 1] = { d, 42 }
  end
  local line = p:CreateTexture(nil, "ARTWORK"); line:SetSize(w - 24, 2); line:SetPoint("TOPLEFT", 12, -382)
  if U.art(line, "Options_HorizontalDivider") then line:SetVertexColor(1, 0.82, 0) else line:SetColorTexture(0.45, 0.34, 0.17, 0.8) end
  local build = U.text(p, 11, U.DIM); build:SetPoint("TOPLEFT", 12, -392); build:SetWidth(w - 24); build:SetSpacing(2)
  build:SetText(L("Level 60 raid build: 0/20/31, Lone Wolf and Lacerating Strikes. It tops the simulations (24 Nov 2026), but no raid log has tested it yet: raids open on 9 December. Track the target's creature type for Improved Tracking's 5%."))
  f.long[#f.long + 1] = { build, p:GetHeight() - 398 }
end

-- the piece on your screen, the macros, the last fight
local function buildSetup(f, page)
  local db = ns.db
  local l = CreateFrame("Frame", nil, f)
  l:SetPoint("TOPLEFT", 0, 0); l:SetSize(450, f.H); l.W, l.H, l.checks = 450, f.H, page.checks
  local function live() if W.hud then W.place() end; W.wake() end
  local y = -3
  U.heading(l, L("On your screen"), 0, y, l.W); y = y - 32
  U.cycle(l, y, L("Show it"), { { "survival", L("With Strider Kick") }, { "any", L("Any spec") }, { "off", L("Off") } },
    function() return db.weave end, function(v) db.weave = v; live() end); y = y - 30
  U.cycle(l, y, L("Go in at most this long after a shot"), { { 0.5, "0.5 s" }, { 0.75, "0.75 s" }, { 1, "1.0 s" }, { 1.25, "1.25 s" } },
    function() return db.weaveWindow end, function(v) db.weaveWindow = v end); y = y - 30
  U.cycle(l, y, L("Size"), { { 0.8, L("Small") }, { 1, L("Normal") }, { 1.25, L("Large") } },
    function() return db.weaveScale end, function(v) db.weaveScale = v; live() end); y = y - 34
  U.cycle(l, y, L("When"), { { "fight", L("Only in a fight") }, { "target", L("With an enemy targeted") }, { "always", L("Always") } },
    function() return W.when() end, function(v) db.weaveWhen = v; live() end); y = y - 30
  U.check(l, y, L("Icons with cooldowns"), nil, function() return db.weaveIcons end, function(v) db.weaveIcons = v; live() end); y = y - 28
  U.check(l, y, L("Trap among the hits"), nil, function() return db.weaveTrap end, function(v) db.weaveTrap = v end); y = y - 28
  U.check(l, y, L("Sounds for in and out"), nil, function() return db.weaveSound end, function(v) db.weaveSound = v end); y = y - 38
  local pv = U.button(l, L("Preview"), 100, 24, function() W.preview() end); pv:SetPoint("TOPLEFT", 0, y)
  local mv = U.button(l, "", 160, 24, function(self) H.unlock(not H.unlocked); self.sync() end); mv:SetPoint("LEFT", pv, "RIGHT", 10, 0)
  mv.sync = function() mv:SetLabel(H.unlocked and L("Lock the pieces") or L("Move the pieces")); mv:SetOn(H.unlocked) end
  page.checks[#page.checks + 1] = mv
  local ck = U.button(l, L("What does it see?"), 160, 24, function() W.diag() end); ck:SetPoint("LEFT", mv, "RIGHT", 10, 0)
  y = y - 48

  U.heading(l, L("Macros"), 0, y, l.W); y = y - 32
  for _, m in ipairs({ { 2973, "HF Strike", L("Raptor Strike and Mongoose Bite.") }, { 75, "HF Shoot", L("Auto Shot that never switches off.") } }) do
    rowIcon(l, 30, 2, y):SetTexture(iconOf(m[1]))
    local t = U.text(l, 13); t:SetPoint("TOPLEFT", 42, y - 1); t:SetText(m[2])
    local d = U.text(l, 11, U.DIM); d:SetPoint("TOPLEFT", 42, y - 17); d:SetText(m[3]); U.fit(d, l.W - 46)
    y = y - 40
  end
  local mk = U.button(l, L("Make the two macros"), 180, 24, function() W.makeMacros() end); mk:SetPoint("TOPLEFT", 0, y - 2)
  local note = U.text(l, 11, U.DIM); note:SetPoint("LEFT", mk, "RIGHT", 12, 0); note:SetJustifyV("MIDDLE"); note:SetText(L("Keep Strider Kick on its own key.")); U.fit(note, l.W - 196)

  -- right: the last fight, yours beside the simulation's
  local x, w = 474, f.W - 474
  label(f, L("Your last fight"), x, 0)
  local p = CreateFrame("Frame", nil, f)
  p:SetPoint("TOPLEFT", x, -18); p:SetSize(w, 290); U.skin(p, 0.55)
  local function cell(text, size, col, right, cy)
    local t = U.text(p, size, col); t:SetPoint("TOPRIGHT", -right, cy); t:SetJustifyH("RIGHT"); t:SetText(text)
    return t
  end
  p.head = { cell(L("You"), 12, U.GOLD, 90, -12), cell(L("Simulation"), 12, U.GOLD, 14, -12) }
  p.rows = {}
  for n = 1, 8 do
    local cy = -38 - (n - 1) * 30
    local r = { name = U.text(p, 13), you = cell("", 13, { 1, 1, 1 }, 90, cy), sim = cell("", 13, U.DIM, 14, cy) }
    r.name:SetPoint("TOPLEFT", 14, cy)
    p.rows[n] = r
  end
  p.empty = U.text(p, 12, U.DIM); p.empty:SetPoint("TOPLEFT", 14, -12); p.empty:SetWidth(w - 28); p.empty:SetSpacing(3)
  p.empty:SetText(L("No fight with a weave yet. It shows here how many of your trips landed a hit, how late your shots were and how long you stood in the dead zone."))
  f.fight = p
end

local VIEWS = { { "guide", N("Guide"), buildGuide }, { "setup", N("Setup"), buildSetup } }
local view = "guide"

local function refresh(f)
  for _, v in ipairs(VIEWS) do f.views[v[1]]:SetShown(v[1] == view) end
  f.tabs:SetValue(view)
  for _, t in ipairs(f.views.guide.long) do U.fitHeight(t[1], t[2]) end
  f.views.guide.need:SetItems(W.needs(), "", true)
  local p, rows = f.views.setup.fight, W.fightRows()
  p.empty:SetShown(not rows)
  for _, t in ipairs(p.head) do t:SetShown(rows and true or false) end
  for n, r in ipairs(p.rows) do
    local d = rows and rows[n]
    r.name:SetText(d and d[1] or ""); U.fit(r.name, p:GetWidth() - 160)
    r.you:SetText(d and d[2] or ""); r.sim:SetText(d and d[3] or "")
  end
  for _, b in ipairs(f.checks) do b.sync() end
end

ns.addPage("weave", N("Weave"), function(f)
  f.checks, f.views = {}, {}
  local items = {}
  for n, v in ipairs(VIEWS) do items[n] = { v[1], L(v[2]) } end
  f.redo = function() refresh(f) end
  f.tabs = U.topTabs(f, items, function(v) view = v; refresh(f) end)
  f.tabs:SetPoint("TOPLEFT", 0, 4)
  local W0, H0 = f.W or 888, f.H or 516
  for _, v in ipairs(VIEWS) do
    local p = CreateFrame("Frame", nil, f)
    p:SetPoint("TOPLEFT", 0, TOP); p:SetSize(W0, H0 + TOP); p.W, p.H = W0, H0 + TOP
    v[3](p, f)
    f.views[v[1]] = p
  end
end, refresh)
end)
