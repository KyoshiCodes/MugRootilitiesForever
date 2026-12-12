-- MRF integration, modified 2026-12-12. See CREDITS.md and module notices.
local _, M = ...
M.file("hunter", function(...)
-- Hunter Forever: pet knowledge. Families and abilities, what a beast comes with when tamed, where it lives,
-- your pet, the ranks you can teach, what your fresh tames knew, beasts you found, and the beast tooltip and row
-- the pages share. The pages are PagePet.lua and PageBeasts.lua; QuestieDB is Questie.lua.
-- Copyright (C) 2026 Memarised. GPL-3.0, see LICENSE.txt. Data from ForeverDB.net (https://foreverdb.net).
local _, ns = ...
local L, N = ns.L, ns.N
local U = ns.ui
local P = {}
local F, FAM, SPOT = ns.F, ns.FAM, ns.SPOT
ns.pets = P

local KIND = { [0] = "", [1] = N("Elite"), [2] = N("Rare elite"), [4] = N("Rare") }
-- the food words of the data (ns.families[fid][2]), shown through L: listed here so tools/lang.py finds them
P.DIETS = { N("Meat"), N("Fish"), N("Raw Fish"), N("Bread"), N("Cheese"), N("Fruit"), N("Fungus") }
-- what a family eats, in the addon's language
function P.diet(f)
  local t = {}
  for i, w in ipairs(f[FAM.DIET]) do t[i] = L(w) end
  return table.concat(t, ", ")
end
local diet = P.diet
P.KIND = KIND
local ICONS = {
  [1] = "Ability_Hunter_Pet_Wolf", [2] = "Ability_Hunter_Pet_Cat", [3] = "Ability_Hunter_Pet_Spider",
  [4] = "Ability_Hunter_Pet_Bear", [5] = "Ability_Hunter_Pet_Boar", [6] = "Ability_Hunter_Pet_Crocolisk",
  [7] = "Ability_Hunter_Pet_Vulture", [8] = "Ability_Hunter_Pet_Crab", [9] = "Ability_Hunter_Pet_Gorilla",
  [11] = "Ability_Hunter_Pet_Raptor", [12] = "Ability_Hunter_Pet_TallStrider", [20] = "Ability_Hunter_Pet_Scorpid",
  [21] = "Ability_Hunter_Pet_Turtle", [24] = "Ability_Hunter_Pet_Bat", [25] = "Ability_Hunter_Pet_Hyena",
  [26] = "Ability_Hunter_Pet_Owl", [27] = "Ability_Hunter_Pet_WindSerpent",
}

-- ---------------------------------------------------------------- lookups built from the data
P.abilities = {}      -- [name] = { name, ranks = { {spellID, petLevel}, ... }, fams = { [familyID] = true } }
P.bySpell = {}        -- [spellID] = { ability name, rank number }
P.famByName = {}      -- [lower family name] = familyID
P.famOrder = {}

for fid, f in pairs(ns.families) do
  P.famByName[f[FAM.NAME]:lower()] = fid
  P.famOrder[#P.famOrder + 1] = fid
  for _, a in ipairs(f[FAM.ABILITIES]) do
    local ab = P.abilities[a[1]]
    if not ab then
      ab = { name = a[1], ranks = {}, fams = {} }
      P.abilities[a[1]] = ab
    end
    ab.fams[fid] = true
    local flat = a[2]
    for i = 1, #flat, 2 do
      local known
      for _, r in ipairs(ab.ranks) do if r[1] == flat[i] then known = true end end
      if not known then ab.ranks[#ab.ranks + 1] = { flat[i], flat[i + 1] } end
    end
  end
end
for _, ab in pairs(P.abilities) do
  table.sort(ab.ranks, function(a, b) if a[2] ~= b[2] then return a[2] < b[2] end return a[1] < b[1] end)
  for i, r in ipairs(ab.ranks) do P.bySpell[r[1]] = { ab.name, i } end
end
table.sort(P.famOrder, function(a, b) return ns.families[a][FAM.NAME] < ns.families[b][FAM.NAME] end)

-- ---------------------------------------------------------------- other client languages
-- UnitCreatureFamily speaks the client's language, the data speaks English. Family names of the other Classic
-- clients, in the order of FAMILY_IDS, then other names the same family has had. The client is the final word:
-- a name missing here is learned from your pet or from the first beast of the data you point at (P.learnFamily).
local FAMILY_IDS = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 11, 12, 20, 21, 24, 25, 26, 27, 312, 319 }
local FAMILY_NAMES = {
  deDE = { "Wolf", "Katze", "Spinne", "Bär", "Eber", "Krokilisk", "Aasvogel", "Krebs", "Gorilla", "Raptor", "Weitschreiter", "Skorpid", "Schildkröte", "Fledermaus", "Hyäne", "Eule", "Windnatter", "Kernhund", "Fuchs", { [26] = "Raubvogel" } },
  frFR = { "Loup", "Félin", "Araignée", "Ours", "Sanglier", "Crocilisque", "Charognard", "Crabe", "Gorille", "Raptor", "Haut-trotteur", "Scorpide", "Tortue", "Chauve-souris", "Hyène", "Chouette", "Serpent des vents", "Chien du Magma", "Renard", { [26] = "Oiseau de proie" } },
  esES = { "Lobo", "Felino", "Araña", "Oso", "Jabalí", "Crocolisco", "Carroñero", "Cangrejo", "Gorila", "Raptor", "Zancaalta", "Escórpido", "Tortuga", "Murciélago", "Hiena", "Búho", "Serpiente alada", "Can del Núcleo", "Zorro", { [26] = "Ave rapaz" } },
  ruRU = { "Волк", "Кошка", "Паук", "Медведь", "Вепрь", "Кроколиск", "Падальщик", "Краб", "Горилла", "Ящер", "Долгоног", "Скорпид", "Черепаха", "Летучая мышь", "Гиена", "Сова", "Крылатый змей", "Гончая Недр", "Лиса", { [26] = "Хищная птица" } },
  ptBR = { "Lobo", "Felino", "Aranha", "Urso", "Javali", "Crocilisco", "Ave Carniceira", "Caranguejo", "Gorila", "Raptor", "Moa", "Escorpídeo", "Tartaruga", "Morcego", "Hiena", "Coruja", "Serpente Alada", "Cão-Núcleo", "Raposa", { [26] = "Ave de Rapina" } },
  itIT = { "Lupo", "Felino", "Ragno", "Orso", "Cinghiale", "Crocolisco", "Mangiacarogne", "Granchio", "Gorilla", "Raptor", "Zampalunga", "Scorpione", "Tartaruga", "Pipistrello", "Iena", "Gufo", "Serpente Volante", "Segugio del Nucleo", "Volpe", { [26] = "Rapace" } },
  koKR = { "늑대", "살쾡이", "거미", "곰", "멧돼지", "악어", "독수리", "게", "고릴라", "랩터", "타조", "전갈", "거북", "박쥐", "하이에나", "올빼미", "천둥매", "심장부 사냥개", "여우", { [26] = "맹금" } },
  zhCN = { "狼", "豹", "蜘蛛", "熊", "野猪", "鳄鱼", "食腐鸟", "螃蟹", "猩猩", "迅猛龙", "陆行鸟", "蝎子", "海龟", "蝙蝠", "土狼", "猫头鹰", "风蛇", "熔岩犬", "狐狸", { [26] = "猛禽" } },
  zhTW = { "狼", "豹", "蜘蛛", "熊", "野豬", "鱷魚", "食腐鳥", "螃蟹", "猩猩", "迅猛龍", "陸行鳥", "蠍子", "海龜", "蝙蝠", "土狼", "貓頭鷹", "風蛇", "熔岩犬", "狐狸", { [26] = "猛禽" } },
  enUS = { "Wolf", "Cat", "Spider", "Bear", "Boar", "Crocolisk", "Carrion Bird", "Crab", "Gorilla", "Raptor", "Tallstrider",
    "Scorpid", "Turtle", "Bat", "Hyena", "Bird of Prey", "Wind Serpent", "Core Hound", "Fox", { [26] = "Owl" } },
}
FAMILY_NAMES.esMX = FAMILY_NAMES.esES
P.famLocal = {}        -- [language] = { [familyID] = name }
for lang, names in pairs(FAMILY_NAMES) do
  local t = {}
  P.famLocal[lang] = t
  for i, fid in ipairs(FAMILY_IDS) do
    if ns.families[fid] then t[fid] = names[i]; P.famByName[names[i]:lower()] = P.famByName[names[i]:lower()] or fid end
  end
  for fid, n in pairs(names[#FAMILY_IDS + 1] or {}) do P.famByName[n:lower()] = P.famByName[n:lower()] or fid end
end
-- a family's name in the addon's language (ns.lang)
function P.familyName(fid)
  local f = ns.families[fid]
  if not f then return "?" end
  local t = P.famLocal[ns.lang]
  return (ns.lang ~= "enUS" and t and t[fid]) or f[FAM.NAME]
end
-- an ability's name in the addon's language: the client's own spell name when the client speaks that language
function P.abilityName(name)
  if ns.lang == "enUS" or not (GetLocale and GetLocale() == ns.lang) then return name end
  local ab = P.abilities[name]
  local id = ab and ab.ranks[1] and ab.ranks[1][1]
  if not id then for sid, s in pairs(ns.tameSpells or {}) do if s[1] == name then id = sid; break end end end
  return (id and ns.spellName(id)) or name
end

-- a family name the client showed for a beast whose family is known
function P.learnFamily(name, fid)
  name = ns.str(name)
  if not (name and fid and ns.families[fid]) then return end
  local key = name:lower()
  if P.famByName[key] then return end
  P.famByName[key] = fid
  local lang = GetLocale and GetLocale()
  if lang and lang ~= "enUS" and lang ~= "enGB" and P.famLocal[lang] and not P.famLocal[lang][fid] then P.famLocal[lang][fid] = name end
  if ns.db then ns.db.famNames = ns.db.famNames or {}; ns.db.famNames[key] = fid end
end
ns.on("HF_READY", function()
  for key, fid in pairs(ns.db.famNames or {}) do
    if ns.families[fid] and not P.famByName[key] then P.famByName[key] = fid end
  end
end)

-- The Beast Training window lists abilities in the client's language: [its name] = the data's (English) name,
-- read from the spells themselves.
local function abilityNames()
  local out = {}
  for en, ab in pairs(P.abilities) do
    out[en] = en
    for _, r in ipairs(ab.ranks) do
      local n = ns.spellName(r[1])
      if n and not out[n] then out[n] = en end
    end
  end
  for id, s in pairs(ns.tameSpells or {}) do
    out[s[1]] = s[1]
    local n = ns.spellName(id)
    if n and not out[n] then out[n] = s[1] end
  end
  return out
end

function P.familyIcon(fid)
  if ICONS[fid] then return "Interface\\Icons\\" .. ICONS[fid] end
  local f = ns.families[fid]
  local last = f and f[FAM.ABILITIES][#f[FAM.ABILITIES]]
  return (last and ns.spellIcon(last[2][1])) or "Interface\\Icons\\Ability_Hunter_BeastTaming"     -- an ability is { name, { spellID, petLevel, ... } }
end

-- the highest rank of an ability a pet of this level can use (0 = none yet)
function P.rankAt(ab, level)
  local best = 0
  for i, r in ipairs(ab.ranks) do if r[2] <= level then best = i end end
  return best
end
-- the family's abilities, in the data's order, each with only the ranks THIS family can have:
-- { name, ranks = { {spellID, petLevel, rank number}, ... }, fams }. A Bat has Dive 2 and 3 (Dive 1 is the
-- Carrion Bird's): the rank number is the game's, the list index is not.
local famAbCache = {}
function P.familyAbilities(fid)
  if famAbCache[fid] then return famAbCache[fid] end
  local out = {}
  local f = ns.families[fid]
  if f then
    for _, a in ipairs(f[FAM.ABILITIES]) do
      local all = P.abilities[a[1]]
      local ab = { name = a[1], ranks = {}, fams = all.fams }
      local flat = a[2]
      for i = 1, #flat, 2 do
        local no = P.bySpell[flat[i]] and P.bySpell[flat[i]][2] or (#ab.ranks + 1)
        ab.ranks[#ab.ranks + 1] = { flat[i], flat[i + 1], no }
      end
      table.sort(ab.ranks, function(x, y) return x[3] < y[3] end)
      out[#out + 1] = ab
    end
  end
  famAbCache[fid] = out
  return out
end
-- the game's rank number of a list index of ab.ranks
function P.rankNo(ab, i) local r = ab.ranks[i]; return r and (r[3] or i) or i end
-- name and rank of a spell a tamed beast can have
local function spellRank(spellID)
  local s = P.bySpell[spellID]
  if s then return s[1], s[2] end
  s = ns.tameSpells and ns.tameSpells[spellID]
  if s then return s[1], s[2] end
end
-- What a wild beast comes with when you tame it. Forever facts first, the Classic table only where Forever has none.
-- Returns a list of { name, rank, spell, classic } and where the answer comes from:
--   "seen" = one of your own tames, "forever" = a tame in Forever shipped with the data (the full list),
--   "data" = abilities players reported from Forever tames, plus the Classic list for the rest (x.classic = true),
--   "classic" = only the Classic list (checked 26 Nov 2026: it matched 15 of 17 Forever tames),
--   "unknown" = in no source (the list is empty then).
function P.comesWith(id)
  local out = {}
  if not ns.beasts[id] then return out, "unknown" end
  local function add(spell, classic)
    local name, rank = spellRank(spell)
    if not name then return end
    for _, x in ipairs(out) do if x.name == name then return end end
    out[#out + 1] = { name = name, rank = rank, spell = spell, classic = classic }
  end
  local seen = ns.db and ns.db.seen[id]
  local from
  if seen and next(seen) then
    from = "seen"
    for spell in pairs(seen) do add(spell) end
  elseif ns.tameForever and ns.tameForever[id] then
    from = "forever"
    for _, spell in ipairs(ns.tameForever[id]) do add(spell) end
  else
    local rep, cl = ns.foreverTame and ns.foreverTame[id], ns.tame and ns.tame[id]
    if not rep and not cl then return out, "unknown" end
    from = rep and "data" or "classic"
    for _, spell in ipairs(rep or {}) do add(spell) end
    for _, spell in ipairs(cl or {}) do add(spell, true) end
  end
  table.sort(out, function(x, y)
    if (x.classic or false) ~= (y.classic or false) then return not x.classic end
    return x.name < y.name
  end)
  return out, from
end
-- one line per ability, for tooltips: { text, r, g, b, text without the "Comes with:" in front }
function P.comesWithLines(id)
  local list, from = P.comesWith(id)
  local lines = {}
  local body, r, g, b
  if from == "unknown" then
    body, r, g, b = L("not reported in Forever yet"), 0.6, 0.6, 0.6
  elseif #list == 0 then
    body, r, g, b = from == "classic" and L("no abilities (Classic data)") or L("no abilities"), 0.8, 0.8, 0.8
  else
    local f, c = {}, {}
    for _, x in ipairs(list) do
      local t = x.classic and c or f
      t[#t + 1] = P.abilityName(x.name) .. " " .. x.rank
    end
    f, c = table.concat(f, ", "), table.concat(c, ", ")
    if from == "seen" then body, r, g, b = L("%s (seen by you)", f), 0.35, 0.9, 0.45
    elseif from == "classic" then body, r, g, b = L("%s (Classic data)", c), 0.75, 0.72, 0.6
    elseif c ~= "" then body, r, g, b = L("%s, plus %s from Classic data", f, c), 0.9, 0.8, 0.5
    else body, r, g, b = f, 0.9, 0.8, 0.5 end
  end
  lines[1] = { L("Comes with: %s", body), r, g, b, body }
  return lines
end
-- What a pet of this family can learn with Beast Training (each rank from a beast that comes with it):
-- one entry per family ability, { name, first, last, level }: first/last = rank numbers, level = pet level of the first
function P.canLearn(fid)
  local out = {}
  local fam = ns.families[fid]
  if not fam then return out end
  for _, a in ipairs(fam[FAM.ABILITIES]) do
    local flat, first, last, lv = a[2], nil, nil, nil
    for i = 1, #flat, 2 do
      local r = P.bySpell[flat[i]] and P.bySpell[flat[i]][2]
      if r then
        if not first or r < first then first, lv = r, flat[i + 1] end
        if not last or r > last then last = r end
      end
    end
    if first then out[#out + 1] = { name = a[1], first = first, last = last, level = lv } end
  end
  return out
end
-- one ability as text: "Web 1-5", with "(from pet level 12)" when the beast is below its first rank
function P.canLearnText(x, beastLevel)
  local t = P.abilityName(x.name) .. " " .. (x.first == x.last and tostring(x.first) or (x.first .. "-" .. x.last))
  if beastLevel and beastLevel > 0 and beastLevel < x.level then t = t .. " (" .. L("from pet level %d", x.level) .. ")" end
  return t
end
-- every family's pet trainer abilities (the game's names when it has them)
function P.trainerText()
  local n = {}
  for i, s in ipairs({ { 2649, "Growl" }, { 4187, "Great Stamina" }, { 24545, "Natural Armor" } }) do
    n[i] = (ns.spellName and ns.spellName(s[1])) or s[2]
  end
  return L("From the pet trainer: %s and resistances.", table.concat(n, ", "))
end
-- one line for tooltips: "Can learn: Bite 1-8, Dash 1-3, Web 1-5"
function P.canLearnLine(fid)
  local t = {}
  for _, x in ipairs(P.canLearn(fid)) do t[#t + 1] = P.canLearnText(x) end
  if #t == 0 then return end
  return L("Can learn: %s", table.concat(t, ", "))
end
-- beasts you can tame to get this rank: only the ones that COME WITH it when tamed (your own tames, Forever tames and
-- players' reports, the Classic table labeled). Never a guess by family and level: a beast that could learn a rank
-- is not one you can take it from.
function P.teachers(ab, rank)
  local out = {}
  if not ab.ranks[rank] then return out end
  local spell = ab.ranks[rank][1]
  local my = ns.level()
  for id, b in pairs(ns.beasts) do
    -- a beast you can find: a spot, a spawn area or a dungeon
    if ab.fams[b[F.FAM]] and (#b[F.SPOTS] > 0 or (ns.spawns and ns.spawns[id]) or (ns.beastInstances and ns.beastInstances[id])) then
      local list, from = P.comesWith(id)
      local has, classic
      for _, x in ipairs(list) do if x.spell == spell then has, classic = true, x.classic or false end end
      if has then
        -- classic: only the Classic table says it comes with THIS rank (the beast's other facts may be Forever's)
        out[#out + 1] = { id = id, confirmed = from == "seen", classic = classic }
      end
    end
  end
  local zone = ns.playerPos()
  local cont = ns.continent(zone)
  for _, t in ipairs(out) do
    t.near = 2
    for _, m in ipairs(P.zoneList(t.id)) do
      if m == zone then t.near = 0 elseif t.near == 2 and cont and ns.continent(m) == cont then t.near = 1 end
    end
  end
  table.sort(out, function(x, y)
    if x.confirmed ~= y.confirmed then return x.confirmed end
    if (x.classic or false) ~= (y.classic or false) then return not x.classic end
    local a, b = ns.beasts[x.id], ns.beasts[y.id]
    local ta, tb = a[F.LO] <= my, b[F.LO] <= my
    if ta ~= tb then return ta end
    if x.near ~= y.near then return x.near < y.near end
    if (a[F.KIND] == 0) ~= (b[F.KIND] == 0) then return a[F.KIND] == 0 end
    if a[F.SEEN] ~= b[F.SEEN] then return a[F.SEEN] > b[F.SEEN] end
    if a[F.LO] ~= b[F.LO] then return a[F.LO] < b[F.LO] end
    return a[F.NAME] < b[F.NAME]
  end)
  return out
end

-- every zone map a beast lives in: its spawn areas, then the data's spots (no zone twice)
function P.zoneList(id)
  local out, seen = {}, {}
  local sp = ns.spawns and ns.spawns[id]
  if sp then for _, z in ipairs(sp) do if not seen[z[1]] then seen[z[1]] = true; out[#out + 1] = z[1] end end end
  local b = ns.beasts[id]
  local w = b and b[F.SPOTS] or {}
  for i = 1, #w, SPOT do if not seen[w[i]] then seen[w[i]] = true; out[#out + 1] = w[i] end end
  return out
end

function P.levelText(b)
  if b[F.LO] == 0 and b[F.HI] == 0 then return "?" end
  return b[F.LO] == b[F.HI] and tostring(b[F.LO]) or (b[F.LO] .. "-" .. b[F.HI])
end
-- Where a beast stands. ns.spawns[id] = { { mapID, x, y, spawns, x, y, spawns, ... }, ... }: its real spawn points
-- grouped into areas, one list per zone (baked from classic-db, or read from QuestieDB this session).
-- Each area is { m, x, y, n } with x/y a real spawn point.
function P.areas(id)
  local out, sp = {}, ns.spawns and ns.spawns[id]
  if not sp then return out end
  for _, z in ipairs(sp) do
    for i = 2, #z, 3 do out[#out + 1] = { m = z[1], x = z[i], y = z[i + 1], n = z[i + 2], questie = sp.questie } end
  end
  return out
end
-- One spot per zone: the zone's biggest area (n = all spawns in that zone), then the data's spots for zones the
-- areas do not cover (places seen in Forever, new Forever zones).
function P.spots(id)
  local b, out, covered = ns.beasts[id], {}, {}
  local sp = ns.spawns and ns.spawns[id]
  if sp then
    for _, z in ipairs(sp) do
      local total, areas = 0, 0
      for i = 4, #z, 3 do total = total + z[i]; areas = areas + 1 end
      out[#out + 1] = { m = z[1], x = z[2], y = z[3], n = total, areas = areas, questie = sp.questie }
      covered[z[1]] = true
    end
  end
  local w = b and b[F.SPOTS] or {}
  for i = 1, #w, SPOT do
    if not covered[w[i]] then
      out[#out + 1] = { m = w[i], x = w[i + 1], y = w[i + 2], n = w[i + 3], approx = w[i + 4] == 1, seen = w[i + 5] == 1, questie = w[i + 5] == 2 }
    end
  end
  return out
end
-- the closest place to you: the nearest area in your zone, else the beast's biggest place
function P.nearestSpot(id)
  local m, x, y = ns.playerPos()
  local best, bestD
  for _, s in ipairs(P.areas(id)) do
    if m == s.m and x then
      local d = (s.x - x) ^ 2 + (s.y - y) ^ 2
      if not bestD or d < bestD then best, bestD = s, d end
    end
  end
  if best then return best end
  for _, s in ipairs(P.spots(id)) do
    local d = 1e9
    if m == s.m and x then d = (s.x - x) ^ 2 + (s.y - y) ^ 2 end
    if not best or d < bestD then best, bestD = s, d end
  end
  return best
end
function P.arrowTo(id, spot)
  local b = ns.beasts[id]
  spot = spot or P.nearestSpot(id)
  if b and spot then ns.waypoint(spot.m, spot.x, spot.y, b[F.NAME]) else ns.say(L("No known spot for that beast.")) end
end

-- Beast names in your game's language: the data's names come from the players who recorded them (a few are German).
-- The client can name a creature by ID; we ask for a few each tick and keep what comes back.
local function clientName(id)
  local name
  pcall(function()
    local data = C_TooltipInfo.GetHyperlink(("unit:Creature-0-0-0-0-%d-0000000000"):format(id))
    local line = data and data.lines and data.lines[1]
    name = line and ns.str(line.leftText)
  end)
  if name and name ~= "" and not name:find("^%s*$") then return name end
end
ns.on("HF_READY", function()
  if not (C_TooltipInfo and C_TooltipInfo.GetHyperlink and C_Timer and C_Timer.NewTicker) then return end
  local ids, pos, pass = {}, 0, 1
  for id in pairs(ns.beasts) do ids[#ids + 1] = id end
  table.sort(ids)
  local ticker
  ticker = C_Timer.NewTicker(0.2, function()
    local renamed = false
    for _ = 1, 15 do
      pos = pos + 1
      local id = ids[pos]
      if not id then
        pos = 0; pass = pass + 1
        if pass > 2 and ticker and ticker.Cancel then ticker:Cancel() end
        break
      end
      local b = ns.beasts[id]
      if b and not b.named then
        local n = clientName(id)
        if n then
          P.names[id] = n; b.named = true
          if n ~= b[F.NAME] then b[F.NAME] = n; renamed = true end
        end
      end
    end
    -- the lookups by name (tooltips where the game hides the unit's id) are built from these names
    if renamed then P.changed() end
  end)
end)

-- ---------------------------------------------------------------- your pet
local function petSpells()
  local set, n = {}, 0
  local function add(id)
    id = ns.num(id)
    if id then
      if bit and bit.band then id = bit.band(id, 0xFFFFFF) end
      if P.bySpell[id] and not set[id] then set[id] = true; n = n + 1 end
    end
  end
  pcall(function()
    if C_SpellBook and C_SpellBook.HasPetSpells and Enum and Enum.SpellBookSpellBank then
      local count = ns.num(C_SpellBook.HasPetSpells()) or 0
      for i = 1, count do
        local info = C_SpellBook.GetSpellBookItemInfo(i, Enum.SpellBookSpellBank.Pet)
        if info then add(info.spellID); add(info.actionID) end
      end
    end
  end)
  pcall(function()
    if n == 0 and HasPetSpells and GetSpellBookItemInfo then
      local count = ns.num(HasPetSpells()) or 0
      for i = 1, count do local _, id = GetSpellBookItemInfo(i, "pet"); add(id) end
    end
  end)
  pcall(function()
    if GetPetActionInfo then
      for i = 1, 10 do add((select(7, GetPetActionInfo(i)))) end
    end
  end)
  return set, n
end
P.petSpells = petSpells

function P.petInfo()
  if not (UnitExists and UnitExists("pet")) then return nil end
  local famName = ns.str(UnitCreatureFamily("pet"))
  local fid = famName and P.famByName[famName:lower()]
  local npc = ns.npcFromGUID(UnitGUID("pet"))
  if not fid and npc and ns.beasts[npc] then
    fid = ns.beasts[npc][2]
    P.learnFamily(famName, fid)
  end
  return { name = ns.str(UnitName("pet")) or L("Pet"), level = ns.num(UnitLevel("pet")) or 1, fam = fid, famName = famName, npc = npc }
end

-- The ranks you (the hunter) can teach: read when the Beast Training window is open.
local extraNames          -- abilities a tamed beast can have that belong to no family (Cower)
local function scanTraining()
  if not (GetNumCrafts and GetCraftInfo) then return end
  local ok, n = pcall(GetNumCrafts)
  n = ok and ns.num(n) or 0
  if n == 0 then return end
  local known, found = {}, 0
  local english = abilityNames()
  for i = 1, n do
    local ok2, name, sub = pcall(GetCraftInfo, i)
    name = ok2 and ns.str(name)
    name = name and english[name] or name
    local ab = name and P.abilities[name]
    if not extraNames then
      extraNames = {}
      for _, s in pairs(ns.tameSpells or {}) do extraNames[s[1]] = true end
    end
    if ab or (name and extraNames[name]) then
      local rank = tonumber((ns.str(sub) or ""):match("%d+")) or 1
      if not known[name] or rank > known[name] then known[name] = rank end
      if ab then found = found + 1 end      -- only a family ability proves this is the Beast Training window
    end
  end
  if found > 0 then
    ns.db.known = ns.db.known or {}
    ns.db.known[UnitGUID("player") or "?"] = known
    ns.refreshWindow()
  end
end
ns.on("CRAFT_SHOW", scanTraining)
ns.on("CRAFT_UPDATE", scanTraining)
function P.hunterKnows()
  local k = ns.db.known and ns.db.known[UnitGUID("player") or "?"]
  return k
end

-- Remember what a freshly tamed beast knew: that is the one fact nobody can argue with.
local TAME_ID = 1515
local tameAt, tameNpc = 0, nil
local function isTame(spellID)
  spellID = ns.num(spellID)
  if not spellID then return false end
  if spellID == TAME_ID then return true end
  local n = ns.spellName(spellID)
  return n == "Tame Beast"
end
local function onTameStart(unit, _, spellID)
  if unit == "player" and isTame(spellID) then tameNpc = ns.npcFromGUID(UnitGUID("target")) end
end
ns.on("UNIT_SPELLCAST_START", onTameStart)
ns.on("UNIT_SPELLCAST_CHANNEL_START", onTameStart)
ns.on("UNIT_SPELLCAST_SUCCEEDED", function(unit, _, spellID)
  if unit == "player" and isTame(spellID) then tameAt = GetTime() end
end)
-- a tame that did not finish: the next pet you call is your old one, not a fresh tame
local function onTameBroken(unit, _, spellID)
  if unit == "player" and isTame(spellID) then tameAt = 0 end
end
ns.on("UNIT_SPELLCAST_INTERRUPTED", onTameBroken)
-- a second press while the tame is still channeling also "fails": that one breaks nothing
ns.on("UNIT_SPELLCAST_FAILED", function(unit, ...)
  if UnitChannelInfo and ns.str((UnitChannelInfo("player"))) then return end
  onTameBroken(unit, ...)
end)
ns.on("UNIT_PET", function(unit)
  if unit ~= "player" then return end
  ns.refreshWindow()
  if GetTime() - tameAt > 30 then
    -- a pet you call (from the stable too) is one you tamed, even when the tame itself was missed: "You tamed this one"
    C_Timer.After(1.5, function()
      local info = P.petInfo()
      if info and info.npc and ns.beasts[info.npc] and not ns.db.tamed[info.npc] then ns.db.tamed[info.npc] = true; ns.refreshWindow() end
    end)
    return
  end
  tameAt = 0
  local target = tameNpc
  tameNpc = nil
  C_Timer.After(1.5, function()
    local info = P.petInfo()
    if not info then return end
    -- only the beast you were taming: an old pet called back carries its own trained ranks, not what it came with
    if info.npc and target and info.npc ~= target then return end
    local npc = info.npc or target
    if not (npc and ns.beasts[npc]) then return end
    local spells, n = petSpells()
    ns.db.tamed[npc] = true
    local names = {}
    if n > 0 then
      ns.db.seen[npc] = ns.db.seen[npc] or {}
      for id in pairs(spells) do
        ns.db.seen[npc][id] = true
        names[#names + 1] = P.abilityName(P.bySpell[id][1]) .. " " .. P.bySpell[id][2]
      end
      table.sort(names)
    end
    if ns.db.tameSay ~= false then ns.toast(L("Tamed: %s", ns.beasts[npc][1]), n > 0 and L("It knows %s. Saved to your bestiary.", table.concat(names, ", ")) or L("Saved to your bestiary.")) end
    if ns.db.tameSay ~= false then ns.toastIcon(P.familyIcon(ns.beasts[npc][2])) end
    ns.refreshWindow()
    if ns.drawPins then ns.drawPins() end
  end)
end)
ns.on("PET_BAR_UPDATE", function() ns.refreshWindow() end)

-- ---------------------------------------------------------------- shared: a beast row + its tooltip
local function beastColor(b)
  if ns.isRare(b) then return U.BLUE end
  if b[F.LO] > ns.level() then return U.RED end
  return U.TEXT
end
function P.beastTooltip(owner, id, anchor)
  local b = ns.beasts[id]
  if not b then return end
  local f = ns.families[b[F.FAM]]
  local tip = GameTooltip
  local D, T = U.DIM, U.TEXT
  tip:SetOwner(owner, anchor or "ANCHOR_RIGHT")
  -- title: family icon + name; under it the family (and elite / rare) in small grey
  local icon = P.familyIcon(b[F.FAM])
  tip:SetText((icon and ("|T" .. tostring(icon) .. ":20:20:0:0:64:64:5:59:5:59|t ") or "") .. b[F.NAME], 1, 0.82, 0)
  local kind = KIND[b[F.KIND]] or ""
  tip:AddLine(P.familyName(b[F.FAM]) .. (kind ~= "" and ("   |cffff9f40" .. L(kind) .. "|r") or ""), D[1], D[2], D[3])
  tip:AddLine(" ")
  -- the facts as two columns: name on the left, value on the right
  local high = b[F.LO] > ns.level()
  local lc = high and U.RED or { 1, 1, 1 }
  tip:AddDoubleLine(L("Level"), P.levelText(b) .. (high and ("  " .. L("(too high for you)")) or ""), D[1], D[2], D[3], lc[1], lc[2], lc[3])
  tip:AddDoubleLine(L("Eats"), diet(f), D[1], D[2], D[3], T[1], T[2], T[3])
  if b[F.SPEED] > 0 then tip:AddDoubleLine(L("Attack speed"), ("%.1f  |cff9e9787%s|r"):format(b[F.SPEED], P.speedSource(id)), D[1], D[2], D[3], T[1], T[2], T[3]) end
  local zone = P.zoneText(id)
  if zone then tip:AddDoubleLine(L("Lives in"), zone, D[1], D[2], D[3], T[1], T[2], T[3]) end
  local how = P.howText(id)
  if how then tip:AddLine(how, U.GOLD[1], U.GOLD[2], U.GOLD[3], true) end
  for _, l in ipairs(P.comesWithLines(id)) do
    tip:AddLine(" ")
    tip:AddLine(L("Comes with when tamed"), D[1], D[2], D[3])
    tip:AddLine(l[5], l[2], l[3], l[4], true)
  end
  local learn = P.canLearn(b[F.FAM])
  if #learn > 0 then
    local t = {}
    for i, x in ipairs(learn) do t[i] = P.canLearnText(x) end
    tip:AddLine(" ")
    tip:AddLine(L("Can learn"), D[1], D[2], D[3])
    tip:AddLine(table.concat(t, ", "), T[1], T[2], T[3], true)
  end
  tip:AddLine(" ")
  if ns.db.tamed[id] then tip:AddLine(L("You tamed this one"), U.GREEN[1], U.GREEN[2], U.GREEN[3]) end
  if b.found then tip:AddLine(L("Found by you: not in the data yet"), 0.6, 0.6, 0.6)
  elseif b[F.SEEN] == 1 then tip:AddLine(L("Tameable in Forever (checked with the game)"), 0.5, 0.75, 0.5)
  else tip:AddLine(L("Classic data: may differ in Forever"), 0.6, 0.6, 0.6) end
  tip:Show()          -- sizes the tooltip's background to all the lines
end

-- where a beast lives, in a few words: its first zone, else its dungeon, else nil
function P.zoneText(id)
  local m = P.zoneList(id)[1]
  if m then return ns.zoneName(m) end
  local d = P.dungeons(id)[1]
  return d and L("%s (dungeon)", d) or nil
end

function P.makeBeastRow(row)
  row.icon = row:CreateTexture(nil, "ARTWORK"); row.icon:SetSize(22, 22); row.icon:SetPoint("LEFT", 6, 0)
  row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  row.name = U.text(row, 12); row.name:SetPoint("LEFT", 36, 0); row.name:SetWidth(200); row.name:SetWordWrap(false)
  row.lv = U.text(row, 12, U.DIM); row.lv:SetPoint("LEFT", 244, 0); row.lv:SetWidth(54); row.lv:SetWordWrap(false)
  row.spd = U.text(row, 12, U.DIM); row.spd:SetPoint("LEFT", 302, 0); row.spd:SetWidth(42); row.spd:SetWordWrap(false)
  row.zone = U.text(row, 11, U.DIM); row.zone:SetPoint("LEFT", 350, 0); row.zone:SetPoint("RIGHT", -10, 0); row.zone:SetWordWrap(false)
  row.onEnter = function(r) if r.item then P.beastTooltip(r, r.item.id) end end
end
function P.fillBeastRow(row, item, selected)
  local b = ns.beasts[item.id]
  local c = beastColor(b)
  row.icon:SetTexture(P.familyIcon(b[F.FAM]))
  row.name:SetText((item.confirmed and "|cff59e673+|r " or "") .. b[F.NAME]
    .. (item.ab and ("  |cffffd100" .. item.ab .. "|r") or "")
    .. (item.classic and ("  |cff9e9787" .. L("Classic data") .. "|r") or "")); row.name:SetTextColor(c[1], c[2], c[3])
  row.lv:SetText(P.levelText(b))
  row.spd:SetText(b[F.SPEED] > 0 and ("%.1f"):format(b[F.SPEED]) or "")
  row.zone:SetText(P.zoneText(item.id) or L("no spot known"))
  if selected then row.sel:Show() else row.sel:Hide() end
end


-- dungeons a beast lives in (names), and the instance you stand in now (map ID) or nil
function P.dungeons(id)
  local out = {}
  for _, m in ipairs((ns.beastInstances or {})[id] or {}) do out[#out + 1] = (ns.instanceNames or {})[m] or L("instance %d", m) end
  return out
end
-- where a beast's attack speed comes from: Forever (players' tames, the game) or the Classic data
function P.speedSource(id)
  return (ns.speedForever or {})[id] and L("(Forever)") or L("(Classic data)")
end
-- how to get a beast that is not simply out in the world (called up with an item, an event, ...), or nil
function P.howText(id)
  local k = (ns.beastHow or {})[id]
  return k and L(k) or nil
end
function P.currentInstance()
  if not GetInstanceInfo then return nil end
  local ok, _, kind, _, _, _, _, _, instID = pcall(GetInstanceInfo)
  if not ok or ns.str(kind) == nil or kind == "none" then return nil end
  return ns.num(instID)
end

-- ---------------------------------------------------------------- beasts and spots you find yourself
-- The data cannot know every beast (Forever adds new ones) or every place. So a wild beast you point at is checked:
-- one the data lacks is added to your own bestiary, and a beast with no spot in this zone gets the place you stood.
-- Saved as db.found[npcID] = { n = name, f = familyID, lo = , hi = , k = kind, w = { mapID, x, y, ... } };
-- an entry with only w belongs to a beast the data has, and just adds spots.
local KIND_OF = { elite = 1, rareelite = 2, rare = 4, worldboss = 1 }
function P.hasSpot(b, m) for i = 1, #b[F.SPOTS], SPOT do if b[F.SPOTS][i] == m then return true end end return false end
local function addSpot(b, m, x, y) for _, v in ipairs({ m, x, y, 1, 1, 1 }) do b[F.SPOTS][#b[F.SPOTS] + 1] = v end end
-- the map pins and the name lookup are built once from ns.beasts: tell them it changed
function P.changed() ns.rev = (ns.rev or 0) + 1 end
local hasSpot, changed = P.hasSpot, P.changed

function P.mergeFound()
  for id, f in pairs(ns.db.found) do
    local b = ns.beasts[id]
    if not b and type(f.n) == "string" and ns.families[f.f] and not (ns.noTame and ns.noTame[id]) then
      b = { f.n, f.f, f.lo or 0, f.hi or 0, 0, f.k or 0, 1, {} }
      b.found, b.named = true, true
      ns.beasts[id] = b
    end
    -- a beast the data has no level for: the levels you saw
    if b and not b.found and b[F.LO] == 0 and b[F.HI] == 0 and (f.lo or 0) > 0 then b[F.LO], b[F.HI] = f.lo, f.hi or f.lo end
    local w = b and f.w or {}
    for i = 1, #w, 3 do if not hasSpot(b, w[i]) then addSpot(b, w[i], w[i + 1], w[i + 2]) end end
  end
end

-- ---------------------------------------------------------------- the data, and what was learned since
-- Data/Pets.lua stays as shipped (P.base, P.baseSpawns). ns.beasts and ns.spawns are built from it by P.rebuild(),
-- with what was learned laid on top in this order: names from your client (P.names), beasts and places you found
-- (db.found, saved), QuestieDB (this session only, Questie.lua). Switching a source off is a rebuild, not a /reload.
-- Code that learns something writes it to its source AND to the live ns.beasts, so it needs no rebuild.
P.base, P.baseSpawns = ns.beasts, ns.spawns or {}
P.names = {}
local function copy(b)
  local c = { b[1], b[2], b[3], b[4], b[5], b[6], b[7], {} }
  local w, cw = b[F.SPOTS], c[F.SPOTS]
  for i = 1, #w do cw[i] = w[i] end
  return c
end
function P.rebuild()
  local beasts, spawns = {}, {}
  for id, b in pairs(P.base) do
    local c = copy(b)
    if P.names[id] then c[F.NAME], c.named = P.names[id], true end
    beasts[id] = c
  end
  for id, sp in pairs(P.baseSpawns) do spawns[id] = sp end
  ns.beasts, ns.spawns = beasts, spawns
  if ns.db then P.mergeFound() end
  if P.applyQuestie then P.applyQuestie() end
  changed()
  if ns.drawPins then ns.try("map icons", ns.drawPins) end
end
P.rebuild()
ns.on("HF_READY", P.rebuild)

local function wild(unit)
  local ok, g = pcall(UnitGUID, unit)
  g = ok and ns.str(g)
  if not g or not g:find("^Creature") then return false end
  if UnitPlayerControlled then
    local ok2, mine = pcall(UnitPlayerControlled, unit)
    if ok2 and mine then return false end
  end
  return true
end
-- A unit you point at, whose NPC id could be read. Returns its beast entry, or nil when it is no beast of a pet family.
function P.note(id, unit)
  local b = ns.beasts[id]
  if not (ns.db and id and unit and wild(unit)) then return b end
  local f = ns.db.found[id]
  if b and not b.found then
    local ok, fam = pcall(UnitCreatureFamily, unit)
    if ok then P.learnFamily(fam, b[F.FAM]) end
  end
  if not b then
    local ok, fam = pcall(UnitCreatureFamily, unit)
    fam = ok and ns.str(fam)
    local fid = fam and P.famByName[fam:lower()]
    local ok2, name = pcall(UnitName, unit)
    name = ok2 and ns.str(name)
    if not (fid and name) then return nil end
    local kind = 0
    if UnitClassification then
      local ok3, c = pcall(UnitClassification, unit)
      kind = ok3 and ns.str(c) and KIND_OF[c] or 0
    end
    b = { name, fid, 0, 0, 0, kind, 1, {} }
    b.found, b.named = true, true
    ns.beasts[id] = b
    f = { n = name, f = fid, lo = 0, hi = 0, k = kind, w = {} }
    ns.db.found[id] = f
    changed()
    if ns.db.debug then ns.say("new beast for your bestiary: " .. name .. " (" .. id .. ")") end
  end
  if b.found or (f and f.lo) or (b[F.LO] == 0 and b[F.HI] == 0) then
    -- a beast with no level in the data: its level range grows with every one you see
    local ok, lv = pcall(UnitLevel, unit)
    lv = ok and ns.num(lv)
    if lv and lv > 0 then
      f = f or {}
      ns.db.found[id] = f
      if b[F.LO] == 0 or lv < b[F.LO] then b[F.LO] = lv; f.lo = lv end
      if lv > b[F.HI] then b[F.HI] = lv; f.hi = lv end
      f.lo, f.hi = f.lo or b[F.LO], f.hi or b[F.HI]
    end
  end
  if not P.currentInstance() then
    local m, x, y = ns.playerPos()
    if m and x and y and not hasSpot(b, m) then
      x, y = math.floor(x * 10 + 0.5) / 10, math.floor(y * 10 + 0.5) / 10
      addSpot(b, m, x, y)
      f = f or {}
      ns.db.found[id] = f
      f.w = f.w or {}
      f.w[#f.w + 1] = m; f.w[#f.w + 1] = x; f.w[#f.w + 1] = y
      changed()
      if ns.db.debug then ns.say(("new spot for %s: %s %.1f, %.1f"):format(b[F.NAME], ns.zoneName(m), x, y)) end
      if ns.drawPins then ns.try("map icons", ns.drawPins) end
    end
  end
  return b
end
end)
