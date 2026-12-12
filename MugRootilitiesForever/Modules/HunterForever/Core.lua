-- MRF integration, modified 2026-12-12. See CREDITS.md and module notices.
local _, M = ...
M.file("hunter", function(...)
-- Hunter Forever: core (saved settings, events, helpers, slash command).
-- Copyright (C) 2026 Memarised. GPL-3.0, see LICENSE.txt. Data from ForeverDB.net (https://foreverdb.net).
local ADDON, ns = ...
ns.name = "MRF Hunter"
local meta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
ns.version = (meta and meta(ADDON, "Version")) or "?"

local DEFAULTS = {
  pinsOn = true,             -- world map icons shown
  pins = "level",            -- which beasts: "level" (tameable now and near your level), "tame" (all up to your level), "all"
  pinFam = {},               -- [familyID] = true: families hidden on the map
  pinRare = false,           -- only rare beasts
  pinNew = false,            -- only beasts you have not tamed
  pinsWide = true,           -- also on continent and world maps
  pinSize = 20,
  pinBorder = false,         -- a coloured square behind each map icon
  mapButton = true,          -- the round beast button on the world map
  minimap = true,            -- the button on the minimap
  tameSay = true,            -- chat line about what a fresh pet knew
  minimapAngle = 205,
  tooltip = true,            -- lines on beast tooltips
  questie = true,            -- ask an installed QuestieDB for levels and places our data lacks (/hf questie)
  ammoAlert = true,          -- tell me when better ammo is usable / ammo is low
  ammoLow = 200,
  threat = true,             -- your threat % beside the target portrait
  timers = true,
  hawk = true,
  hawkDuration = 18,
  hawkMax = 2,
  timerPoint = { "CENTER", "CENTER", 0, -160 },
  winPoint = { "CENTER", "CENTER", 0, 0 },
  seen = {},                 -- [npcID] = { [spellID] = true }: abilities your freshly tamed pets knew
  tamed = {},                -- [npcID] = true: beasts you tamed
  found = {},                -- [npcID] = beasts and spots you found yourself that the data lacks (Pets.lua)
  feed = true,               -- pet hunger alert and the Feed button (Care.lua)
  feedContent = true,        -- already when the pet is only content
  feedPoint = { "CENTER", "CENTER", 125, -175 },
  feedSkip = {},             -- [itemID] = true: food you told the button never to feed
  petAlert = true,           -- pet missing or dead
  aspectAlert = true,        -- no aspect on, or Cheetah / Pack in a fight
  trueshotAlert = true,      -- Trueshot Aura learned but its buff not on you
  growlAlert = true,         -- Growl on inside a dungeon group, or off when alone
  ammoLine = true,           -- ammo low or missing, as a reminder line
  alertSound = true,
  alertPoint = { "CENTER", "CENTER", 0, 190 },
  weave = "survival",        -- the weave piece (Weave.lua): "survival" (with Strider Kick), "any", "off"
  weaveWindow = 0.75,        -- seconds after an Auto Shot in which GO IN is offered
  weaveScale = 1,
  weaveFight = true,         -- only in a fight
  weaveIcons = true,
  weaveTrap = true,
  weaveSound = false,
  weaveCd = {},              -- [key] = cooldown learned from your own casts (talents)
  weavePoint = { "CENTER", "CENTER", 0, -110 },
  lang = "auto",             -- the addon's language: "auto" = the game's, or a locale code (Locales\*.lua)
}
ns.defaults = DEFAULTS

-- ---------------------------------------------------------------- languages
-- Every text is written in English in the code and goes through ns.L. Locales\<code>.lua hold the translations:
-- ns.T[code] = { [English] = translation }. A text with no translation stays English.
ns.T = ns.T or {}
-- ns.N("text") marks an English text that a table keeps and ns.L translates where it is shown (for tools/lang.py)
function ns.N(s) return s end
ns.LANGS = {
  { "auto", ns.N("Game language") }, { "enUS", "English" }, { "deDE", "Deutsch" }, { "frFR", "Français" },
  { "esES", "Español (EU)" }, { "esMX", "Español (AL)" }, { "ptBR", "Português" }, { "itIT", "Italiano" },
  { "ruRU", "Русский" }, { "koKR", "한국어" }, { "zhCN", "简体中文" }, { "zhTW", "繁體中文" },
}
function ns.pickLang()
  local l = ns.db and ns.db.lang
  if not l or l == "auto" then l = (GetLocale and GetLocale()) or "enUS" end
  if l == "enGB" then l = "enUS" end
  ns.lang = l
end
ns.pickLang()
-- Lower case for searching: string.lower knows A-Z only, this also does Latin-1 accents (Ä É Ñ ...) and Cyrillic.
local CYR = {}
for b = 0x90, 0x9F do CYR[string.char(0xD0, b)] = string.char(0xD0, b + 0x20) end      -- А..П
for b = 0xA0, 0xAF do CYR[string.char(0xD0, b)] = string.char(0xD1, b - 0x20) end      -- Р..Я
CYR[string.char(0xD0, 0x81)] = string.char(0xD1, 0x91)                                 -- Ё
for b = 0x80, 0x9E do if b ~= 0x97 then CYR[string.char(0xC3, b)] = string.char(0xC3, b + 0x20) end end  -- À..Þ
function ns.lower(s)
  s = s:gsub("[\195\208][\128-\191]", CYR)
  return (s:gsub("[A-Z]", string.lower))      -- not s:lower(): some C libraries also change the UTF-8 bytes
end

-- ns.L("text") or ns.L("text with %s and %d", a, b): the text in the addon's language
function ns.L(s, ...)
  local t = ns.T[ns.lang]
  local v = (t and t[s]) or (ns.lang == "esMX" and ns.T.esES and ns.T.esES[s]) or s
  if select("#", ...) == 0 then return v end
  local ok, r = pcall(string.format, v, ...)
  if ok then return r end
  return s:format(...)              -- a translation with broken placeholders: the English one
end

local L = ns.L

-- An error in our own code goes to the game's error handler (BugSack / BugGrabber show it), once per message per
-- session, and never stops the rest of the addon. It is also kept in the saved settings (the last 20, /hf errors),
-- because most players have no BugSack and the game's own handler forgets it. /hf debug also prints it in chat.
local reported = {}
function ns.report(where, err)
  local msg = tostring(where) .. ": " .. tostring(err)
  if reported[msg] then return end
  reported[msg] = true
  if ns.db then
    ns.db.errors = ns.db.errors or {}
    table.insert(ns.db.errors, { v = ns.version, t = time and time() or 0, e = msg })
    while #ns.db.errors > 20 do table.remove(ns.db.errors, 1) end
  end
  if ns.db and ns.db.debug then print("|cffd9a441MRF Hunter|r error in " .. msg) end
  local handler = geterrorhandler and geterrorhandler()
  if handler then pcall(handler, "Hunter Forever " .. msg) end
end
-- fn(...), with an error reported instead of thrown
function ns.try(where, fn, ...)
  local ok, err = pcall(fn, ...)
  if not ok then ns.report(where, err) end
  return ok
end

ns.PREFIX = "|cffd9a441MRF Hunter|r "
function ns.say(s) print(ns.PREFIX .. tostring(s)) end

-- Midnight-engine clients hide some values from addons in combat ("secret values").
function ns.secret(v) return (issecretvalue and issecretvalue(v)) and true or false end
function ns.num(v) if type(v) == "number" and not ns.secret(v) then return v end end
function ns.str(v) if type(v) == "string" and not ns.secret(v) then return v end end
-- a yes/no answer from the game: true, false, or nil when it is hidden or is no answer at all
function ns.plain(v)
  if ns.secret(v) then return nil end
  if v == true or v == 1 then return true end
  if v == false or v == 0 then return false end
  return nil
end

-- The data's records are flat arrays (small files, quick to load). Their fields by name:
-- a beast, ns.beasts[npcID]
ns.F = { NAME = 1, FAM = 2, LO = 3, HI = 4, SPEED = 5, KIND = 6, SEEN = 7, SPOTS = 8 }
-- a family, ns.families[familyID]
ns.FAM = { NAME = 1, DIET = 2, ABILITIES = 3 }
-- b[F.SPOTS] holds the beast's spots, SPOT values each: mapID, x, y, spawns, approx (1/0),
-- where from (0 Classic data, 1 seen in Forever, 2 QuestieDB)
ns.SPOT = 6
-- kind: 0 normal, 1 elite, 2 rare elite, 4 rare
function ns.isRare(b) return b[6] == 2 or b[6] == 4 end

function ns.isHunter()
  local _, class = UnitClass("player")
  return class == "HUNTER"
end
function ns.level() return ns.num(UnitLevel("player")) or 1 end
function ns.faction()
  local f = UnitFactionGroup("player")
  return f == "Horde" and "H" or f == "Alliance" and "A" or ""
end

function ns.zoneName(m)
  if C_Map and C_Map.GetMapInfo and m then
    local ok, info = pcall(C_Map.GetMapInfo, m)
    if ok and info and info.name then return info.name end
  end
  return "?"
end

-- the continent a zone map belongs to (cached), to prefer spots you can walk to
local continents = {}
function ns.continent(m)
  if not m then return nil end
  if continents[m] ~= nil then return continents[m] or nil end
  local cur, found = m, false
  for _ = 1, 6 do
    local ok, info = pcall(C_Map.GetMapInfo, cur)
    if not (ok and info) then break end
    if info.mapType == 2 then found = cur; break end
    if not info.parentMapID or info.parentMapID == 0 then break end
    cur = info.parentMapID
  end
  continents[m] = found
  return found or nil
end

-- player's map and position in percent of that map, or nil (dungeons hide it)
function ns.playerPos()
  if not (C_Map and C_Map.GetBestMapForUnit) then return nil end
  local ok, m = pcall(C_Map.GetBestMapForUnit, "player")
  m = ok and ns.num(m)
  if not m then return nil end
  local ok2, pos = pcall(C_Map.GetPlayerMapPosition, m, "player")
  if ok2 and pos and pos.GetXY then
    local x, y = pos:GetXY()
    x, y = ns.num(x), ns.num(y)
    if x and y then return m, x * 100, y * 100 end
  end
  return m
end

-- an arrow to a spot: TomTom when installed, else the game's own map pin
function ns.waypoint(m, x, y, title)
  if M.route and M.route(m,x/100,y/100,title) then return end
  if TomTom and TomTom.AddWaypoint then
    local ok = pcall(TomTom.AddWaypoint, TomTom, m, x / 100, y / 100, { title = title, from = ns.name })
    if ok then ns.say(L("TomTom arrow: %s, %s %.1f, %.1f", title, ns.zoneName(m), x, y)); return end
  end
  if C_Map and C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates then
    local ok = pcall(function()
      C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(m, x / 100, y / 100))
      if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then C_SuperTrack.SetSuperTrackedUserWaypoint(true) end
    end)
    if ok then ns.say(L("Map pin: %s, %s %.1f, %.1f", title, ns.zoneName(m), x, y)); return end
  end
  ns.say(("%s: %s %.1f, %.1f"):format(title, ns.zoneName(m), x, y))
end

function ns.spellName(id)
  if not id then return nil end
  if C_Spell and C_Spell.GetSpellName then return ns.str(C_Spell.GetSpellName(id)) end
  if GetSpellInfo then return ns.str((GetSpellInfo(id))) end
end
function ns.spellIcon(id)
  if not id then return nil end
  if C_Spell and C_Spell.GetSpellTexture then return C_Spell.GetSpellTexture(id) end
  if GetSpellTexture then return GetSpellTexture(id) end
end
function ns.npcFromGUID(guid)
  guid = ns.str(guid)
  if not guid then return nil end
  local kind, id = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)")
  if kind == "Creature" or kind == "Pet" or kind == "Vehicle" then return tonumber(id) end
end

-- ---------------------------------------------------------------- events
local handlers = {}
local ev = CreateFrame("Frame")
function ns.on(event, fn)
  if not handlers[event] then
    handlers[event] = {}
    if event ~= "HF_READY" and event ~= "HF_CONFIG" then pcall(ev.RegisterEvent, ev, event) end
  end
  table.insert(handlers[event], fn)
end
function ns.fire(event, ...)
  local list = handlers[event]
  if not list then return end
  for _, fn in ipairs(list) do ns.try(event, fn, ...) end
end
ev:SetScript("OnEvent", function(_, event, ...) ns.fire(event, ...) end)

ns.on("HF_CONFIG", function(name)
  if name ~= ADDON then return end
  MRFAccount.hunter = MRFAccount.hunter or {}
  ns.db = MRFAccount.hunter
  for k, v in pairs(DEFAULTS) do
    if ns.db[k] == nil then
      if type(v) == "table" then local t = {}; for a, b in pairs(v) do t[a] = b end; ns.db[k] = t else ns.db[k] = v end
    end
  end
  ns.pickLang()
end)

-- What belongs to one character (account-wide saved, keyed by the character's GUID): db.chars[GUID].
function ns.char()
  local db = ns.db
  if not db then return {} end
  local g = ns.str(UnitGUID("player")) or "?"
  db.chars = db.chars or {}
  local c = db.chars[g]
  if not c then c = {}; db.chars[g] = c end
  return c
end
-- Saved settings of older versions, brought up to date once per login.
function ns.migrate()
  if ns.db.pins == "off" then ns.db.pins = "level"; ns.db.pinsOn = false end
  -- up to 1.6.10 "had a pet" and "used an aspect" were kept for the whole account, so a new hunter alt was told
  -- "No pet out" before it could have one. They are per character now; the old answer goes to this character
  -- only when it is old enough to have earned it (pet at 10, first aspect at 4).
  local c = ns.char()
  if ns.db.hadPet ~= nil then
    if ns.db.hadPet and ns.level() >= 10 then c.hadPet = true end
    ns.db.hadPet = nil
  end
  if ns.db.aspectSeen ~= nil then
    if ns.db.aspectSeen and ns.level() >= 4 then c.aspectSeen = true end
    ns.db.aspectSeen = nil
  end
end
ns.on("PLAYER_LOGIN", function()
  -- files new in an update are only loaded by a full game restart, not by /reload: then stay quiet and say so
  if not (ns.pets and ns.pets.rebuild and ns.threatRefresh) then
    ns.say(L("that part is not loaded yet: close the game completely and start it again."))
    return
  end
  ns.migrate()
  ns.fire("HF_READY")
  -- the first login with a new version checks itself: every page is built in the closed window, the result is saved
  if ns.db.checkedVersion ~= ns.version and ns.selfTest and C_Timer and C_Timer.After then
    C_Timer.After(5, function()
      local n0 = #(ns.db.errors or {})
      local built, of = ns.selfTest()
      local errs = #(ns.db.errors or {}) - n0
      ns.db.selfTest = { v = ns.version, t = time and time() or 0, pages = built, of = of, errors = errs }
      ns.db.checkedVersion = ns.version
      if errs > 0 or built < of then ns.say(L("self-check after the update found %d problem(s): %s shows them.", errs + of - built, "/hf errors")) end
    end)
  end
  if not ns.db.welcomed then
    ns.db.welcomed = true
    ns.say(L("loaded. Type |cffffffff/hf|r to open it."))
    ns.db.news15 = true
  elseif not ns.db.news15 and ns.isHunter() and ns.care then     -- ns.care: the new files are loaded (needs a full game restart)
    ns.db.news15 = true
    ns.say(L("new in 1.5: reminders (pet hungry with a Feed button, pet missing, Growl, aspect, ammo). |cffffffff/hf hud|r switches each one off or moves it."))
  end
end)

-- ---------------------------------------------------------------- slash
SLASH_HUNTERFOREVER1 = "/hf"
SLASH_HUNTERFOREVER2 = "/hunterforever"
SlashCmdList.HUNTERFOREVER = function(msg)
  local cmd, arg = (msg or ""):lower():match("^(%S*)%s*(.-)$")
  local restart = L("that part is not loaded yet: close the game completely and start it again.")
  if cmd == "" then ns.toggleWindow()
  elseif cmd == "bar" then
    if ns.fieldBar then ns.fieldBar(arg) else ns.say("Enable Hunter Field Bar in /mrf.") end
  elseif cmd == "pet" or cmd == "pets" or cmd == "beasts" or cmd == "ammo" or cmd == "settings" then
    ns.showWindow(cmd == "pets" and "beasts" or cmd)
  elseif cmd == "hud" or cmd == "reminders" then if ns.care then ns.showWindow("hud") else ns.say(restart) end
  elseif cmd == "weave" then
    if not (ns.weave and ns.weave.needs) then ns.say(restart)
    elseif arg == "check" then ns.weave.diag()
    elseif arg == "any" or arg == "survival" or arg == "off" then
      ns.db.weave = arg; ns.weave.wake(); ns.say(L("weave cue: %s  (/hf weave survival | any | off | check)", arg)); ns.refreshWindow()
    else ns.showWindow("weave") end
  elseif cmd == "move" then if ns.hud then ns.hud.unlock(not ns.hud.unlocked) else ns.say(restart) end
  elseif cmd == "feed" then if ns.care then ns.care.diag() else ns.say(restart) end
  elseif cmd == "test" and arg == "weave" then if ns.weave then ns.weave.preview() else ns.say(restart) end
  elseif cmd == "test" and (arg == "reminders" or arg == "hud" or arg == "feed") then
    if ns.hud then ns.hud.preview() else ns.say(restart) end
  elseif cmd == "pins" then
    if arg == "off" then ns.db.pinsOn = false
    elseif arg == "level" or arg == "tame" or arg == "all" then ns.db.pins = arg; ns.db.pinsOn = true
    elseif arg == "filter" then
      if not (ns.pinFilter and ns.pinFilter()) then ns.say(L("open the world map first, then right-click the beast button on it.")) end
      return
    elseif arg == "" then ns.db.pinsOn = not ns.db.pinsOn end
    ns.say(L("map icons: %s  (/hf pins | off | level | tame | all | filter)", ns.db.pinsOn and ns.db.pins or "off"))
    if ns.pinSwitchLabel then ns.pinSwitchLabel() end
    if ns.drawPins then ns.drawPins() end
  elseif cmd == "map" then if ns.mapDebug then ns.mapDebug(arg) end
  elseif cmd == "minimap" then
    ns.db.minimap = not ns.db.minimap; ns.minimapButton()
    ns.say(ns.db.minimap and L("minimap button shown") or L("minimap button hidden"))
  elseif cmd == "threat" then if ns.threatDiag then ns.threatDiag() else ns.say(L("the threat part is not loaded yet: close the game completely and start it again.")) end
  elseif cmd == "test" and arg == "threat" then if ns.threatTest then ns.threatTest() else ns.say(restart) end
  elseif cmd == "test" then if ns.timerTest then ns.timerTest(arg) else ns.say(restart) end
  elseif cmd == "errors" then
    local list = ns.db.errors or {}
    if arg == "clear" then ns.db.errors = nil; ns.say(L("saved errors cleared.")); return end
    if #list == 0 then ns.say(L("no errors saved.")) end
    for _, e in ipairs(list) do ns.say(("%s  v%s  %s"):format(date and date("%Y-%m-%d %H:%M", e.t) or "", tostring(e.v), e.e)) end
    local st = ns.db.selfTest
    if st then ns.say(L("self-check of v%s: %d of %d pages built, %d errors.", tostring(st.v), st.pages, st.of, st.errors)) end
  elseif cmd == "debug" then ns.db.debug = not ns.db.debug; ns.say("debug " .. (ns.db.debug and "on" or "off"))
  elseif cmd == "questie" then if ns.pets and ns.pets.questieCmd then ns.pets.questieCmd(arg) end
  else
    ns.say("/hf bar on | ammo | range | off   /hf move  reposition the field bar")
    ns.say(L("/hf  open the window  |  /hf pet  |  /hf beasts  |  /hf ammo  |  /hf weave  |  /hf hud  |  /hf settings"))
    ns.say(L("/hf pins off | level | tame | all | filter   |  /hf map  |  /hf minimap  |  /hf questie  |  /hf test hawk | threat | reminders | weave"))
    ns.say(L("/hf weave survival | any | off  when the weave cue shows  |  /hf threat  |  /hf errors (clear)  |  /hf debug"))
    ns.say(L("/hf move  drag the Feed button, the reminders, the weave cue and the threat number  |  /hf feed  the food it would use"))
  end
end

function HunterForever_OnCompartmentClick() ns.toggleWindow() end
end)
