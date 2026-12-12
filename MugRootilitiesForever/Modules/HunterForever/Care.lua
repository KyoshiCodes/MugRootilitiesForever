-- MRF integration, modified 2026-12-12. See CREDITS.md and module notices.
local _, M = ...
M.file("hunter", function(...)
-- Hunter Forever: reminders. Short lines in the middle of the screen for the things a hunter forgets (pet
-- hungry, missing or dead, Growl set wrong for the place, no aspect or the wrong one for the spec, Cheetah or Pack in a fight, Trueshot Aura
-- learned but not on, ammo low or missing), a Feed button that picks the food, and the "Reminders" page with a switch for each of them.
-- The game hides buffs from addons during a fight, so the aspect and Trueshot Aura are read from your buffs outside
-- a fight and from your own casts inside one.
-- Copyright (C) 2026 Memarised. GPL-3.0, see LICENSE.txt.
local _, ns = ...
local L, N = ns.L, ns.N
local U = ns.ui
local H = ns.hud
local P = ns.pets
local FAM = ns.FAM
local C = {}
ns.care = C

local FEED_PET, FEED_EFFECT = 6991, 1539
local ASPECTS, MOVING = {}, { [5118] = true, [13159] = true }      -- Cheetah and Pack daze you when you are hit
for _, id in ipairs({ 13165, 14318, 14319, 14320, 14321, 14322, 25296, 27044, 13163, 5118, 13159, 13161, 1299445, 1299446,
  1299447, 20043, 20190, 27045, 34074, 415423, 415424, 415718 }) do ASPECTS[id] = true end
-- The two fighting aspects, highest rank first (Forever's spell table: Hawk +120 ranged Attack Power at 60,
-- Beast +110 melee Attack Power; Deadly Aspects gives Hawk a ranged and Beast a melee attack-speed proc).
local HAWK = { 27044, 25296, 14322, 14321, 14320, 14319, 14318, 13165 }
local BEAST = { 1299447, 1299446, 1299445, 13161 }
local KIND = {}
for _, id in ipairs(HAWK) do KIND[id] = "hawk" end
for _, id in ipairs(BEAST) do KIND[id] = "beast" end
local STRIDER_KICK = 1317257
local ICON = {
  pet = "Interface\\Icons\\Ability_Hunter_BeastCall", dead = "Interface\\Icons\\Ability_Hunter_BeastSoothe",
  food = "Interface\\Icons\\Ability_Hunter_BeastTraining", aspect = "Interface\\Icons\\Spell_Nature_RavenForm",
  none = "Interface\\Icons\\INV_Misc_QuestionMark", growl = "Interface\\Icons\\Ability_Physical_Taunt",
  ammo = "Interface\\Icons\\INV_Ammo_Arrow_02",
}
local GROWL = 2649
local RED, YELLOW = { 1, 0.36, 0.3 }, { 1, 0.82, 0.2 }

local function inFight() return UnitAffectingCombat and ns.plain(UnitAffectingCombat("player")) == true end
-- During a fight the game locks buttons that cast for you: they may not be shown, hidden, moved or re-armed.
-- The lock starts right after PLAYER_REGEN_DISABLED, so our own flag is raised in that event already.
local fighting = false
local function locked() return fighting or (InCombatLockdown and InCombatLockdown() and true or false) end
local function petOut() return ns.plain(UnitExists("pet")) == true end
local function petDead() return petOut() and UnitIsDead and ns.plain(UnitIsDead("pet")) == true end

-- ---------------------------------------------------------------- what the game tells us
-- 1 unhappy (75% damage), 2 content (100%), 3 happy (125%); the last answer is kept while the game hides it
function C.happiness()
  local fn = (C_PetInfo and C_PetInfo.GetPetHappiness) or GetPetHappiness
  if fn then
    local ok, h = pcall(fn)
    h = ok and ns.num(h) or nil
    if h then C.lastH = h end
  end
  return C.lastH
end

-- walks a unit's buffs; false when the game hides them (a fight), true when they were all read
local function buffs(unit, fn)
  if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return false end
  for i = 1, 40 do
    local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, "HELPFUL")
    if not ok then return false end
    if type(a) ~= "table" then return true end
    local id, name = ns.num(a.spellId), ns.str(a.name)
    if not id and not name then return false end
    if fn(id, name, a) then return true end
  end
  return true
end

function C.eating()
  local effect = ns.spellName(FEED_EFFECT)
  local yes = false
  buffs("pet", function(id, name)
    if id == FEED_EFFECT or (name and effect and name == effect) then yes = true; return true end
  end)
  return yes
end

-- Lone Wolf (Forever's Marksmanship talent: more damage while no pet is out): no pet is the plan, not a mistake.
-- Ids from the Forever client's own spell table: 415370 the talent, 1310684 the buff you wear while no pet is out.
-- All checks are by id or icon, so they work in every client language.
local LONE_WOLF, LONE_WOLF_BUFF, LONE_WOLF_ICON = 415370, 1310684, 132266
local loneWolf, trueshot          -- cached talent answers (nil = ask again)
local function knows(id)
  for _, fn in ipairs({ IsPlayerSpell or false, IsSpellKnown or false }) do
    if fn then
      local ok, yes = pcall(fn, id)
      if ok and ns.plain(yes) == true then return true end
    end
  end
  return false
end
-- The buff is the surest sign, but the game hides buffs in a fight and the talent checks can miss, so a buff seen
-- once is remembered per character until the talents change, or until the buffs say otherwise (no pet, no buff).
function C.loneWolf()
  local c, buff = ns.char(), false
  local read = buffs("player", function(id) if id == LONE_WOLF_BUFF or id == LONE_WOLF then buff = true; return true end end)
  if buff then c.loneWolf = true; return true end
  if read and not inFight() and not petOut() then c.loneWolf = nil
  elseif c.loneWolf then return true end
  if loneWolf ~= nil then return loneWolf end
  local found, seen = knows(LONE_WOLF), false
  if not found and GetNumTalentTabs and GetNumTalents and GetTalentInfo then
    for tab = 1, ns.num(GetNumTalentTabs()) or 0 do
      for i = 1, ns.num(GetNumTalents(tab)) or 0 do
        local name, icon, _, _, rank = GetTalentInfo(tab, i)
        if name then seen = true end
        if (ns.num(icon) == LONE_WOLF_ICON or name == "Lone Wolf") and (ns.num(rank) or 0) > 0 then found = true end
      end
    end
  end
  if found or seen then loneWolf = found end          -- talents not loaded yet right after login: ask again later
  return found
end
-- spells change on every pet call, talents only on a respec: only a respec forgets the buff seen
function C.talentsChanged(respec)
  loneWolf, trueshot, C.best = nil, nil, nil
  if respec then ns.char().loneWolf = nil end
end

-- Trueshot Aura (Marksmanship talent): a 30-minute party buff you cast. Ids from the Forever client's own spell table:
-- ranks 1 and 2 are new in Forever (1299346 +20, 1299348 +35 ranged attack power), ranks 3-5 the Classic ones
-- (19506, 20905, 20906). Another hunter's Trueshot Aura counts too: they do not stack.
local TRUESHOT = { 1299346, 1299348, 19506, 20905, 20906 }
local IS_TRUESHOT, TRUESHOT_ICON, TRUESHOT_TIME = {}, 132329, 1800
for _, id in ipairs(TRUESHOT) do IS_TRUESHOT[id] = true end
C.TRUESHOT_ICON = TRUESHOT_ICON
-- the rank you know (its spell id), or false; asked again after every spell or talent change
function C.trueshotKnown()
  if trueshot ~= nil then return trueshot end
  local found, seen = false, false
  for i = #TRUESHOT, 1, -1 do
    if knows(TRUESHOT[i]) then found = TRUESHOT[i]; break end
  end
  if not found and GetNumTalentTabs and GetNumTalents and GetTalentInfo then
    local name = ns.spellName(19506) or "Trueshot Aura"
    for tab = 1, ns.num(GetNumTalentTabs()) or 0 do
      for i = 1, ns.num(GetNumTalents(tab)) or 0 do
        local tname, icon, _, _, rank = GetTalentInfo(tab, i)
        if tname then seen = true end
        if (ns.num(icon) == TRUESHOT_ICON or tname == name) and (ns.num(rank) or 0) > 0 then found = TRUESHOT[1] end
      end
    end
  end
  if found or seen then trueshot = found end          -- talents not loaded yet right after login: ask again later
  return found
end
function C.trueshotName() return ns.spellName(C.trueshotKnown() or 19506) or "Trueshot Aura" end
-- outside a fight the buffs are the truth (with the time it ends); inside one, your last cast is
function C.scanTrueshot()
  if inFight() then return end
  local name, found = ns.spellName(19506), nil
  local read = buffs("player", function(id, n, aura)
    if (id and IS_TRUESHOT[id]) or (n and name and n == name) then
      local ends = aura and ns.num(aura.expirationTime)
      found = (ends and ends > 0) and ends or math.huge   -- end not told: on until the buffs say otherwise
      return true
    end
  end)
  if found then C.trueshotUntil = found
  elseif read then C.trueshotUntil = nil end
end
function C.trueshotOn() return C.trueshotUntil ~= nil and GetTime() < C.trueshotUntil end

local function aspectOf(id, name)
  if not ((id and ASPECTS[id]) or (name and name:find("^Aspect of"))) then return nil end
  name = name or ns.spellName(id) or L("Aspect")
  local kind = id and KIND[id]
  if not kind then
    for _, list in ipairs({ HAWK, BEAST }) do
      if name == ns.spellName(list[#list]) then kind = KIND[list[1]] end
    end
  end
  return { id = id, name = name, kind = kind, moving =(id and MOVING[id]) or name:find("Cheetah", 1, true) ~= nil or name:find("Pack", 1, true) ~= nil }
end

-- The icon of an aspect: the game's own for that spell; by name from your spell book when only the name is known;
-- the classic icons when the game gives none.
local KIND_ICON = { hawk = "Interface\\Icons\\Spell_Nature_RavenForm", beast = "Interface\\Icons\\Ability_Mount_PinkTiger" }
function C.aspectIcon(id, kind, name)
  local icon = id and ns.spellIcon(id)
  if not icon and name and C_Spell and C_Spell.GetSpellTexture then
    local ok, t = pcall(C_Spell.GetSpellTexture, name)
    if ok then icon = t end
  end
  if icon and not ns.secret(icon) then return icon end
  return (kind and KIND_ICON[kind]) or ICON.aspect
end

-- The fighting aspect that fits your spec: Aspect of the Beast for melee Survival (Strider Kick learned, no Lone
-- Wolf), Aspect of the Hawk for everyone else (Marksmanship, Beast Mastery, Survival that weaves with Lone Wolf).
-- nil when you do not know that aspect yet. Kept until the next spell or talent change.
function C.bestAspect()
  if C.best ~= nil then return C.best or nil end
  local function highest(list) for _, id in ipairs(list) do if knows(id) then return id end end end
  local melee = knows(STRIDER_KICK) and not C.loneWolf()
  local id = melee and highest(BEAST) or highest(HAWK)
  C.best = id and { id = id, kind = KIND[id], name = ns.spellName(id) or L("Aspect") } or false
  return C.best or nil
end
-- outside a fight the buffs are the truth; inside one, the last aspect you cast is.
-- Pack and Wild are party auras: one cast by another hunter is not yours to fix, so it does not count.
function C.scanAspect()
  if inFight() then return end
  local found
  local read = buffs("player", function(id, name, aura)
    local from = aura and ns.str(aura.sourceUnit)
    if from and from ~= "player" then return end
    local a = aspectOf(id, name)
    if a then found = a; return true end
  end)
  if found then C.aspect = found; ns.char().aspectSeen = true
  elseif read then C.aspect = nil end
end

-- Growl on the pet bar: does the pet cast it by itself? true, false, or nil (no Growl yet, or not told)
function C.growlAuto()
  if not GetPetActionInfo then return nil end
  local growl = ns.spellName(GROWL) or "Growl"
  for i = 1, 10 do
    local ok, name, _, _, _, _, auto, id = pcall(GetPetActionInfo, i)
    if ok then
      name, id = ns.str(name), ns.num(id)
      if name == growl or (id and ns.spellName(id) == growl) then return ns.plain(auto) end
    end
  end
  return nil
end
-- "dungeon": in a group inside a dungeon or raid; "solo": alone out in the world; nil: anything else
function C.where()
  local inside, kind = false, nil
  if IsInInstance then
    local ok, a, b = pcall(IsInInstance)
    if ok then inside, kind = ns.plain(a) == true, ns.str(b) end
  end
  local grouped = IsInGroup and ns.plain(IsInGroup()) == true
  if inside and grouped and (kind == "party" or kind == "raid") then return "dungeon" end
  if not inside and not grouped then return "solo" end
  return nil
end

-- ---------------------------------------------------------------- food
local function canEat(id)
  local fn = C_PetInfo and C_PetInfo.CanPetEatItem
  if not fn then return nil end
  local ok, v = pcall(fn, id)
  if ok then return ns.plain(v) end
  return nil
end
function C.canTell() return (C_PetInfo and C_PetInfo.CanPetEatItem) and true or false end

-- A food keeps the pet fully happy when its item level is within 5 of the pet's level (the Classic rule).
local function fills(petLevel, foodLevel) return petLevel - foodLevel <= 5 end

-- Every food in your bags that the pet eats, the one to use first. Among foods that fill fully the lowest is
-- used (the better food is kept); when none does, the highest. Smaller piles go first.
function C.foods()
  local out, seen = {}, {}
  local B = C_Container
  if not (B and B.GetContainerNumSlots) then return out end
  local petLevel = ns.num(UnitLevel("pet")) or 1
  local info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
  local instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  for bag = 0, 4 do
    local ok, slots = pcall(B.GetContainerNumSlots, bag)
    for slot = 1, (ok and ns.num(slots)) or 0 do
      local ok2, id = pcall(B.GetContainerItemID, bag, slot)
      id = ok2 and ns.num(id) or nil
      if id and not ns.db.feedSkip[id] then
        local e = seen[id]
        if e == nil then
          e = false
          if canEat(id) == true then
            local okI, name, _, _, level = pcall(info, id)
            local okT, _, _, _, _, icon = pcall(instant, id)
            e = { id = id, name = okI and ns.str(name) or L("food"), level = okI and ns.num(level) or 0, icon = okT and icon or nil, count = 0, pile = 1e9 }
            e.full = fills(petLevel, e.level)
            out[#out + 1] = e
          end
          seen[id] = e
        end
        if e then
          local okC, item = pcall(B.GetContainerItemInfo, bag, slot)
          local n = okC and type(item) == "table" and ns.num(item.stackCount) or 1
          e.count = e.count + n
          if n < e.pile then e.pile, e.bag, e.slot = n, bag, slot end     -- feed from the smallest pile
        end
      end
    end
  end
  table.sort(out, function(a, b)
    if a.full ~= b.full then return a.full end
    if a.level ~= b.level then if a.full then return a.level < b.level end return a.level > b.level end
    if a.count ~= b.count then return a.count < b.count end
    return a.id < b.id
  end)
  return out
end

-- the same list, read again only when the bags changed
function C.foodNow()
  if not C.foodList or C.foodsAt ~= C.bagRev then C.foodList, C.foodsAt = C.foods(), C.bagRev end
  return C.foodList
end

local function diet()
  local pet = P and P.petInfo and P.petInfo()
  local fam = pet and pet.fam and ns.families[pet.fam]
  if not fam then return nil end
  local words = {}
  for i, w in ipairs(fam[FAM.DIET]) do words[i] = L(w) end
  return table.concat(words, ", ")
end

-- ---------------------------------------------------------------- the Feed button
local feed
function C.placeFeed()
  if not feed or locked() then return end
  feed:ClearAllPoints(); feed:SetPoint(H.point("feedPoint"))
end

local function feedTip(self)
  GameTooltip:SetOwner(self, "ANCHOR_TOP")
  local food = C.food
  if food then
    GameTooltip:SetText(L("Feed pet: %s", food.name), 1, 0.82, 0)
    GameTooltip:AddLine(L("Click: feed it. You have %d.", food.count), 1, 1, 1)
    if not food.full then GameTooltip:AddLine(L("Low food for this pet's level: it fills slowly."), 1, 0.5, 0.3, true) end
    GameTooltip:AddLine(L("Right-click: never feed this food."), 0.7, 0.7, 0.7)
  else
    GameTooltip:SetText(L("No food for your pet"), 1, 0.4, 0.35)
    local d = diet()
    if not C.canTell() then GameTooltip:AddLine(L("This game version does not tell addons what a pet eats."), 0.8, 0.8, 0.8, true)
    elseif d then GameTooltip:AddLine(L("It eats: %s. Nothing like that is in your bags.", d), 0.8, 0.8, 0.8, true) end
    local skipped = 0
    for _ in pairs(ns.db.feedSkip) do skipped = skipped + 1 end
    if skipped > 0 then GameTooltip:AddLine(L("%d food(s) are on your never-feed list: %s brings them back.", skipped, "/hf hud"), 0.7, 0.7, 0.7, true) end
  end
  GameTooltip:Show()
end

local function makeFeed()
  feed = CreateFrame("Button", "HunterForeverFeed", UIParent, "SecureActionButtonTemplate")
  feed:SetSize(40, 40); feed:SetFrameStrata("MEDIUM")
  feed:RegisterForClicks("AnyUp", "AnyDown")
  U.skin(feed, 0.9, U.GOLD)
  U.shadow(feed, 3)
  feed.icon = feed:CreateTexture(nil, "ARTWORK")
  feed.icon:SetPoint("TOPLEFT", 2, -2); feed.icon:SetPoint("BOTTOMRIGHT", -2, 2); feed.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  feed.count = feed:CreateFontString(nil, "OVERLAY"); U.setFont(feed.count, 11, "OUTLINE"); feed.count:SetPoint("BOTTOMRIGHT", -3, 3)
  feed.cap = feed:CreateFontString(nil, "OVERLAY"); U.setFont(feed.cap, 10, "OUTLINE"); feed.cap:SetPoint("BOTTOM", feed, "TOP", 0, 3)
  feed.cap:SetText(L("Feed pet")); feed.cap:SetTextColor(1, 0.82, 0)
  feed:SetScript("OnEnter", feedTip)
  feed:SetScript("OnLeave", function() GameTooltip:Hide() end)
  feed:SetScript("PostClick", function(_, button, down)
    if button == "RightButton" and not down then C.skip() end
  end)
  feed:Hide()
  C.placeFeed()
end

local function wantFeed()
  if H.demo() then return true, true end
  local db = ns.db
  if not db.feed or not petOut() or petDead() then return false end
  local h = C.happiness()
  if not h or h >= 3 then return false end
  if h == 2 and not db.feedContent then return false end
  if C.eating() then return false end
  return true
end

-- Shows, hides and arms the button. Only outside a fight: the game locks buttons that cast for you during one.
function C.refreshFeed()
  if locked() then return end
  local show, demo = wantFeed()
  if not show then
    if feed and feed:IsShown() then feed:Hide() end
    return
  end
  if not feed then makeFeed() end
  local food = C.foodNow()[1]
  C.food = food
  feed:SetAttribute("*type1", "spell")
  feed:SetAttribute("*spell1", ns.spellName(FEED_PET) or "Feed Pet")
  feed:SetAttribute("*target-bag1", food and food.bag or nil)
  feed:SetAttribute("*target-slot1", food and food.slot or nil)
  feed.icon:SetTexture(food and food.icon or (demo and ICON.food) or ICON.none)
  feed.count:SetText(food and tostring(food.count) or "")
  U.edgeColor(feed, food and U.GOLD or RED)
  if not feed:IsShown() then feed:Show() end
end

function C.skip()
  local food = C.food
  if not food or locked() then return end
  ns.db.feedSkip[food.id] = true
  C.foodList = nil
  ns.say(L("will never feed %s. %s brings skipped food back.", food.name, "/hf hud"))
  C.refreshFeed()
end

-- ---------------------------------------------------------------- alerts
-- no nagging while you are dead, on a flight or riding
local function quiet()
  if UnitIsDeadOrGhost and ns.plain(UnitIsDeadOrGhost("player")) == true then return true end
  if UnitOnTaxi and ns.plain(UnitOnTaxi("player")) == true then return true end
  if IsMounted and ns.plain(IsMounted()) == true then return true end
  return false
end

-- the lines to show now: { key, text, colour, icon, loud }
function C.alerts()
  local out, db = {}, ns.db
  if quiet() then return out end
  local fight = inFight()
  local resting = IsResting and ns.plain(IsResting()) == true
  local function add(key, text, colour, icon, loud) out[#out + 1] = { key = key, text = text, colour = colour, icon = icon, loud = loud } end
  local out_, dead = petOut(), petDead()
  if db.petAlert and ns.char().hadPet and not C.loneWolf() then
    if dead then add("petdead", L("Your pet is dead"), RED, ICON.dead, true)
    elseif not out_ and (fight or not resting) and not (C.graceUntil and GetTime() < C.graceUntil) then
      add("nopet", L("No pet out"), RED, ICON.pet, true)
    end
  end
  if db.feed and out_ and not dead then
    local h = C.happiness()
    if h == 1 and not C.eating() then add("unhappy", L("Pet is unhappy: feed it (75% damage)"), RED, ICON.food, true)
    elseif h == 2 and db.feedContent and not fight and not C.eating() then add("content", L("Pet is content: feed it for 125% damage"), YELLOW, ICON.food) end
  end
  if db.growlAlert and out_ and not dead then
    local auto, where = C.growlAuto(), C.where()
    if where == "dungeon" and auto == true then add("growlon", L("Growl is on: your pet pulls the mob off the tank"), fight and RED or YELLOW, ICON.growl, fight)
    elseif where == "solo" and auto == false then add("growloff", L("Growl is off: your pet will not hold the mob"), YELLOW, ICON.growl) end
  end
  if db.aspectAlert and ns.char().aspectSeen then
    local a, best = C.aspect, C.bestAspect()
    -- each line shows the icon of the aspect it names: the one to cast, or the one that is wrong
    local bestIcon = best and C.aspectIcon(best.id, best.kind)
    if not a and (fight or not resting) then
      add("noaspect", best and L("No aspect on: %s", best.name) or L("No aspect on"), fight and RED or YELLOW, bestIcon or ICON.aspect, fight)
    elseif a and a.moving and fight then add("daze", L("%s in a fight: a hit will daze you", a.name), RED, C.aspectIcon(a.id, a.kind, a.name), true)
    elseif a and best and a.kind and a.kind ~= best.kind and (fight or not resting) then
      -- only Hawk against Beast: Monkey, Wild, Viper and the travel aspects are your own choice
      add("aspectspec", L("%s fits your spec better than %s", best.name, a.name), YELLOW, bestIcon)
    end
  end
  if db.trueshotAlert and C.trueshotKnown() and not C.trueshotOn() and (fight or not resting) then
    add("trueshot", L("%s is not on", C.trueshotName()), fight and RED or YELLOW, TRUESHOT_ICON, fight)
  end
  -- ammo: red when almost out, anywhere; in town already below your low-ammo number, so you buy before you leave
  if db.ammoLine and ns.ammo and ns.ammo.kind() then
    local id, n, wrong = ns.ammo.slot()
    if not id then add("noammo", L("No ammo equipped"), RED, ICON.ammo, true)
    elseif wrong then add("noammo", ns.ammo.wrongText(ns.ammo.kind()), RED, ICON.ammo, true)
    else
      local low = db.ammoLow or 200
      if n < low / 4 then add("ammo", L("Ammo: only %d left", n), RED, ICON.ammo)
      elseif n < low and resting then add("ammo", L("Low ammo: %d left. Buy some before you leave", n), YELLOW, ICON.ammo) end
    end
  end
  -- the serious ones first
  local function weight(a) return (a.colour == RED and 0 or 1) end
  local sorted = {}
  for w = 0, 1 do for _, a in ipairs(out) do if weight(a) == w then sorted[#sorted + 1] = a end end end
  return sorted
end

local stack
local ROWS = 5
function C.placeStack()
  if not stack then return end
  stack:ClearAllPoints(); stack:SetPoint(H.point("alertPoint"))
end
local function makeStack()
  stack = CreateFrame("Frame", "HunterForeverAlerts", UIParent)
  stack:SetSize(380, 24); stack:SetFrameStrata("HIGH")
  stack.rows = {}
  for i = 1, ROWS do
    local t = stack:CreateFontString(nil, "OVERLAY")
    U.setFont(t, 15, "OUTLINE"); t:SetPoint("TOP", stack, "TOP", 0, -(i - 1) * 22); t:SetJustifyH("CENTER")
    stack.rows[i] = t
  end
  stack:Hide()
  C.placeStack()
end

local shown, lastLoud = {}, {}
local function drawAlerts(list)
  if #list == 0 then
    if stack and stack:IsShown() then stack:Hide() end
    for k in pairs(shown) do shown[k] = nil end
    return
  end
  if not stack then makeStack() end
  local now, here = GetTime(), {}
  for i = 1, ROWS do
    local a, row = list[i], stack.rows[i]
    if a then
      row:SetText(("|T%s:16:16:0:0:64:64:5:59:5:59|t %s"):format(tostring(a.icon), a.text))
      row:SetTextColor(a.colour[1], a.colour[2], a.colour[3])
      row:Show()
      here[a.key] = a.loud and "loud" or "quiet"
      -- one sound when a serious line appears or a yellow one turns red (a fight starts), not again for a minute
      if a.loud and shown[a.key] ~= "loud" and ns.db.alertSound and not H.demo() and now - (lastLoud[a.key] or -100) > 60 then
        lastLoud[a.key] = now
        local kit = SOUNDKIT and (SOUNDKIT.ALARM_CLOCK_WARNING_3 or SOUNDKIT.RAID_WARNING)
        if kit and PlaySound then pcall(PlaySound, kit, "Master") end
        C.lastSound = a.key
      end
    else
      row:Hide()
    end
  end
  for k in pairs(shown) do if not here[k] then shown[k] = nil end end
  for k, v in pairs(here) do shown[k] = v end
  if not stack:IsShown() then stack:Show() end
end

function C.update()
  if not ns.db then return end
  local list
  if H.demo() then
    list = { { key = "demo1", text = L("Pet is unhappy: feed it (75% damage)"), colour = RED, icon = ICON.food },
             { key = "demo2", text = L("No aspect on"), colour = YELLOW, icon = ICON.aspect } }
  elseif ns.isHunter() then
    if petOut() then ns.char().hadPet = true end
    C.scanAspect()
    C.scanTrueshot()
    list = C.alerts()
  else
    list = {}
  end
  drawAlerts(list)
  C.refreshFeed()
end
local function safe() ns.try("reminders", C.update) end

H.add({ key = "feedPoint", label = N("Feed button"), w = 40, h = 40, place = C.placeFeed, refresh = safe })
H.add({ key = "alertPoint", label = N("Reminders"), w = 380, h = 24, place = C.placeStack, refresh = safe })

ns.on("HF_READY", function()
  if not ns.isHunter() then return end
  C.bagRev = 0
  local function bags() C.bagRev = C.bagRev + 1; safe() end
  ns.on("BAG_UPDATE_DELAYED", bags)
  ns.on("GET_ITEM_INFO_RECEIVED", function() C.bagRev = C.bagRev + 1 end)
  ns.on("UNIT_PET", function(unit) if unit == "player" then C.lastH = nil; bags() end end)
  ns.on("UNIT_HAPPINESS", safe)
  ns.on("PET_UI_UPDATE", safe)
  ns.on("PLAYER_UPDATE_RESTING", safe)
  ns.on("PET_BAR_UPDATE", safe)
  ns.on("GROUP_ROSTER_UPDATE", safe)
  ns.on("PLAYER_EQUIPMENT_CHANGED", safe)
  ns.on("PLAYER_DEAD", function() C.aspect, C.trueshotUntil = nil, nil; safe() end)
  local function respec() C.talentsChanged(true); safe() end
  ns.on("CHARACTER_POINTS_CHANGED", respec)
  ns.on("PLAYER_TALENT_UPDATE", respec)
  ns.on("SPELLS_CHANGED", function() C.talentsChanged(false); safe() end)
  -- buffs and the ammo count can change many times a second in a fight: look once, a moment later
  local pending
  local function soon()
    if pending then return end
    if C_Timer and C_Timer.After then pending = true; C_Timer.After(0.2, function() pending = nil; safe() end) else safe() end
  end
  ns.on("UNIT_AURA", function(unit) if unit == "player" or unit == "pet" then soon() end end)
  ns.on("UNIT_INVENTORY_CHANGED", function(unit) if unit == "player" then soon() end end)
  -- the quiet times (dead, flying, mounted) and the place (dungeon group or alone) come with their own events
  for _, e in ipairs({ "PLAYER_ALIVE", "PLAYER_UNGHOST", "PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED",
    "PLAYER_MOUNT_DISPLAY_CHANGED", "ZONE_CHANGED_NEW_AREA" }) do ns.on(e, safe) end
  -- after a loading screen the pet comes back a moment after you: no "No pet out" before it had the chance
  ns.on("PLAYER_ENTERING_WORLD", function()
    C.graceUntil = GetTime() + 5
    if C_Timer and C_Timer.After then C_Timer.After(5.1, safe) end
    safe()
  end)
  -- an aspect cast is the only news of it the game gives during a fight
  ns.on("UNIT_SPELLCAST_SUCCEEDED", function(unit, _, spellID)
    if unit ~= "player" then return end
    local id = ns.num(spellID)
    local a = aspectOf(id, id and ns.spellName(id))
    if a then C.aspect = a; ns.char().aspectSeen = true; safe() end
    if id and IS_TRUESHOT[id] then C.trueshotUntil = GetTime() + TRUESHOT_TIME; safe() end
  end)
  -- a fight starts: put the button away while the game still lets us (you cannot feed in a fight anyway)
  ns.on("PLAYER_REGEN_DISABLED", function()
    fighting = true
    if feed and feed:IsShown() then feed:Hide() end
    safe()
  end)
  ns.on("PLAYER_REGEN_ENABLED", function() fighting = false; C.bagRev = C.bagRev + 1; C.placeFeed(); safe() end)
  -- everything above comes by event; this slow look only catches what the client does not announce
  if C_Timer and C_Timer.NewTicker then C_Timer.NewTicker(2, safe) end
  if C_Timer and C_Timer.After then C_Timer.After(3, safe) end
end)

-- /hf feed: what the button would use, and why
function C.diag()
  if not petOut() then ns.say(L("no pet out.")); return end
  local h = C.happiness()
  local mood = L(({ N("unhappy"), N("content"), N("happy") })[h or 0] or N("not told by the game"))
  if C.eating() then ns.say(L("pet mood: %s, eating now. It eats: %s.", mood, diet() or "?"))
  else ns.say(L("pet mood: %s. It eats: %s.", mood, diet() or "?")) end
  if not C.canTell() then ns.say(L("this game version does not tell addons what a pet eats, so no food is picked.")); return end
  local list = C.foods()
  if #list == 0 then ns.say(L("no food your pet eats is in your bags.")); return end
  for i = 1, math.min(#list, 5) do
    local f = list[i]
    ns.say(L("%d. %s x%d, item level %d%s%s", i, f.name, f.count, f.level, f.full and "" or " " .. L("(low for this pet: fills slowly)"),
      i == 1 and "  " .. L("<- used first") or ""))
  end
end

-- ---------------------------------------------------------------- page: Reminders
ns.addPage("hud", N("Reminders"), function(f)
  f.checks = {}
  local db = ns.db
  local check = U.check
  local y = 0
  U.heading(f, L("Reminders: switch each one on or off"), 0, y, 520); y = y - 26
  check(f, y, L("Pet hungry, with a Feed button"),
    L("When your pet is not happy a button appears: click it and the pet gets the best fitting food from your bags. Right-click: never feed that food."),
    function() return db.feed end, function(v) db.feed = v; safe() end)
  local pv = U.button(f, L("Preview"), 100, 22, function() H.preview() end); pv:SetPoint("TOPLEFT", 470, y); y = y - 44
  check(f, y, L("Already when the pet is only content"), L("A happy pet deals 125% damage, a content one 100%, an unhappy one 75%."),
    function() return db.feedContent end, function(v) db.feedContent = v; safe() end); y = y - 44
  check(f, y, L("Pet missing or dead"), nil, function() return db.petAlert end, function(v) db.petAlert = v; safe() end); y = y - 28
  check(f, y, L("Growl set wrong for the place"),
    L("On while you are in a dungeon or raid group (your pet pulls the mob off the tank), or off while you are alone out in the world."),
    function() return db.growlAlert end, function(v) db.growlAlert = v; safe() end); y = y - 44
  check(f, y, L("Aspect"), L("No aspect on, the wrong one for your spec (Beast for melee Survival, Hawk for the rest), or Cheetah / Pack still on in a fight."),
    function() return db.aspectAlert end, function(v) db.aspectAlert = v; safe() end); y = y - 44
  check(f, y, C.trueshotName(), L("Your Marksmanship talent is learned but its buff is not on you. Another hunter's Trueshot Aura counts too."),
    function() return db.trueshotAlert end, function(v) db.trueshotAlert = v; safe() end); y = y - 44
  check(f, y, L("Ammo low or missing"),
    L("Red when almost out. In town it already shows below your low-ammo number (Settings), so you buy before you leave."),
    function() return db.ammoLine end, function(v) db.ammoLine = v; safe() end); y = y - 44
  check(f, y, L("Sound with a red reminder"), nil, function() return db.alertSound end, function(v) db.alertSound = v end); y = y - 40

  U.heading(f, L("Place and check"), 0, y, 520); y = y - 28
  f.move = U.button(f, "", 170, 24, function(self) H.unlock(not H.unlocked); self.sync() end)
  f.move:SetPoint("TOPLEFT", 0, y)
  f.move.sync = function() f.move:SetLabel(H.unlocked and L("Lock the pieces") or L("Move the pieces")); f.move:SetOn(H.unlocked) end
  f.move.tip = L("Yellow boxes appear on the Feed button and the reminders: drag them where you want. Same as %s.", "/hf move")
  f.checks[#f.checks + 1] = f.move
  local reset = U.button(f, L("Reset places"), 120, 24, function() H.reset() end); reset:SetPoint("LEFT", f.move, "RIGHT", 10, 0)
  f.skips = U.button(f, "", 210, 24, function(self)
    for k in pairs(db.feedSkip) do db.feedSkip[k] = nil end
    C.foodList = nil; self.sync(); safe()
  end)
  f.skips:SetPoint("LEFT", reset, "RIGHT", 10, 0)
  f.skips.sync = function()
    local n = 0
    for _ in pairs(db.feedSkip) do n = n + 1 end
    f.skips:SetLabel(L("Feed every food again (%d skipped)", n))
  end
  f.checks[#f.checks + 1] = f.skips
  local food = U.button(f, L("Which food would it use?"), 190, 24, function() C.diag() end)
  food:SetPoint("LEFT", f.skips, "RIGHT", 10, 0)

  local note = U.text(f, 11, U.DIM); note:SetPoint("BOTTOMLEFT", 0, 0); note:SetWidth(f.W); note:SetSpacing(2)
  note:SetText(L("Reminders stay quiet while you are dead, on a flight or riding. This game hides buffs from addons during a fight, so in a fight your aspect and Trueshot Aura are the last ones you cast."))
end, function(f) for _, b in ipairs(f.checks) do b.sync() end end)
end)
