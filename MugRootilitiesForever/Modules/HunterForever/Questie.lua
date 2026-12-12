-- MRF integration, modified 2026-12-12. See CREDITS.md and module notices.
local _, M = ...
M.file("hunter", function(...)
-- Hunter Forever: levels and places from an installed QuestieDB addon (never saved, never shipped).
-- Copyright (C) 2026 Memarised. GPL-3.0, see LICENSE.txt. Data from ForeverDB.net (https://foreverdb.net).
local _, ns = ...
local L = ns.L
local P = ns.pets
local F, SPOT = ns.F, ns.SPOT
local hasSpot = P.hasSpot

-- Hunter Forever ships no Questie data. When the player has the QuestieDB addon (it comes with Questie), its public
-- LibQuestieDB interface is asked, for this session only, for what our own data lacks: a level for a beast that has
-- none, and a spot in each zone where QuestieDB knows spawns and we have no spot. Nothing of it is saved.
local QUESTIE_FLAG = 2        -- sixth value of a spot: 0 Classic data, 1 seen in Forever, 2 read from QuestieDB
local qState = { tried = false }
local function qLib()
  local lib = _G.LibQuestieDB
  if type(lib) == "table" and type(lib.Npc) == "table" and type(lib.Npc.Get) == "function" and type(lib.Npc.Exists) == "function" then return lib end
end
-- AreaTable id -> zone map id: QuestieDB's own table when it can be read, else the game's area name matched to a zone
local function qAreaMaps(lib)
  local map = {}
  local ok, zdb = pcall(function() return lib.Support.Get("ZoneDB") end)
  if ok and type(zdb) == "table" and type(zdb.private) == "table" then
    for _, key in ipairs({ "areaIdToUiMapId", "areaIdToUiMapIdOverride" }) do
      local t = zdb.private[key]
      if type(t) == "string" and loadstring then
        local fn = loadstring(t)
        local ok2, r = pcall(fn or error)
        t = ok2 and r or nil
      end
      if type(t) == "table" then
        for a, m in pairs(t) do
          if type(a) == "number" and type(m) == "number" then map[a] = m > 0 and m or nil end
        end
      end
    end
  end
  -- that table is QuestieDB's private inside, not its public interface: say once when it is gone or changed
  if next(map) == nil and not qState.warned then
    qState.warned = true
    ns.say(L("QuestieDB has changed inside: places are matched by zone name instead, a few may be missing."))
  end
  return map
end
local qNames
local function qMapByAreaName(area)
  if not (C_Map and C_Map.GetAreaInfo) then return nil end
  local ok, name = pcall(C_Map.GetAreaInfo, area)
  name = ok and ns.str(name)
  if not name then return nil end
  if not qNames then
    qNames = {}
    local ids = { [2548] = true, [2521] = true }
    for _, b in pairs(ns.beasts) do for i = 1, #b[F.SPOTS], SPOT do ids[b[F.SPOTS][i]] = true end end
    for m in pairs(ids) do
      local n = ns.zoneName(m)
      if n ~= "?" then qNames[n:lower()] = m end
    end
  end
  return qNames[name:lower()]
end
local function qIsZone(m)
  if not (C_Map and C_Map.GetMapInfo) then return true end
  local ok, info = pcall(C_Map.GetMapInfo, m)
  if not ok or type(info) ~= "table" then return false end
  return info.mapType == nil or info.mapType == 3
end

-- Spawn points { {x, y}, ... } of one zone -> { x, y, n, x, y, n, ... }: points within 4 map-percent of an area's
-- middle join it; each area is shown at its real point nearest that middle; biggest area first.
function P.group(pts)
  table.sort(pts, function(a, b) return a[1] < b[1] or (a[1] == b[1] and a[2] < b[2]) end)
  local cl = {}
  for _, p in ipairs(pts) do
    local x, y, home = p[1], p[2]
    for _, c in ipairs(cl) do
      if (c.x - x) ^ 2 + (c.y - y) ^ 2 <= 16 then home = c; break end
    end
    if home then
      home.p[#home.p + 1] = p
      local n = #home.p
      home.x, home.y = home.x + (x - home.x) / n, home.y + (y - home.y) / n
    else
      cl[#cl + 1] = { x = x, y = y, p = { p } }
    end
  end
  table.sort(cl, function(a, b) return #a.p > #b.p end)
  local out = {}
  for _, c in ipairs(cl) do
    local best, bd
    for _, p in ipairs(c.p) do
      local d = (p[1] - c.x) ^ 2 + (p[2] - c.y) ^ 2
      if not bd or d < bd then best, bd = p, d end
    end
    out[#out + 1] = math.floor(best[1] * 10 + 0.5) / 10
    out[#out + 1] = math.floor(best[2] * 10 + 0.5) / 10
    out[#out + 1] = #c.p
  end
  return out
end

-- What QuestieDB said this session, per beast, kept apart from the data: P.applyQuestie() lays it on ns.beasts and
-- ns.spawns at every P.rebuild(), so switching the link off is a rebuild.
--   q.levels[id] = { lo, hi }    q.spawns[id] = its spawn areas    q.spots[id] = { { m, x, y, n }, ... }
local q = { levels = {}, spawns = {}, spots = {}, inQuestie = 0 }

-- Reads QuestieDB (when force, or not read yet) and rebuilds. Returns { beasts, levels, spots, areas, zones } or nil
-- when QuestieDB is not there or the link is switched off.
function P.questie(force)
  if qState.stats and not force then return qState.stats end
  qState.tried = true
  local lib = qLib()
  if not lib or not ns.db or ns.db.questie == false then return nil end
  local amap = qAreaMaps(lib)
  q = { levels = {}, spawns = {}, spots = {}, inQuestie = 0 }
  for id in pairs(ns.beasts) do
    local okE, exists = pcall(lib.Npc.Exists, id)
    if okE and exists then
      q.inQuestie = q.inQuestie + 1
      local ok1, lo = pcall(lib.Npc.Get, id, "minLevel")
      local ok2, hi = pcall(lib.Npc.Get, id, "maxLevel")
      lo = ok1 and tonumber(lo) or 0
      hi = ok2 and tonumber(hi) or 0
      if lo > 0 then q.levels[id] = { lo, math.max(lo, hi) } end
      local ok3, sp = pcall(lib.Npc.Get, id, "spawns")
      if ok3 and type(sp) == "table" then
        local byMap, total = {}, 0
        for area, pts in pairs(sp) do
          local m = type(area) == "number" and (amap[area] or qMapByAreaName(area))
          if m and type(pts) == "table" and qIsZone(m) then
            local t = byMap[m] or {}
            byMap[m] = t
            for _, p in ipairs(pts) do
              local x, y = type(p) == "table" and tonumber(p[1]), type(p) == "table" and tonumber(p[2])
              if x and y and x > 0 and y > 0 and x <= 100 and y <= 100 then t[#t + 1] = p; total = total + 1 end
            end
          end
        end
        -- every zone with a fair share of the spawns, grouped into areas: Forever's own data, so it replaces ours
        local qsp = { questie = true }
        for m, t in pairs(byMap) do
          if #t >= math.max(1, 0.1 * total) then
            local z = P.group(t)
            table.insert(z, 1, m)
            qsp[#qsp + 1] = z
          end
        end
        if #qsp > 0 then
          table.sort(qsp, function(a, c) return (a[4] or 0) > (c[4] or 0) end)
          q.spawns[id] = qsp
        end
        -- one spot per zone that holds a fair share of the spawns: its most central spawn
        local spots = {}
        for m, t in pairs(byMap) do
          if #t >= math.max(1, 0.15 * total) then
            local cx, cy = 0, 0
            for _, p in ipairs(t) do cx, cy = cx + p[1], cy + p[2] end
            cx, cy = cx / #t, cy / #t
            local best, bd
            for _, p in ipairs(t) do
              local d = (p[1] - cx) ^ 2 + (p[2] - cy) ^ 2
              if not bd or d < bd then best, bd = p, d end
            end
            spots[#spots + 1] = { m, math.floor(best[1] * 10 + 0.5) / 10, math.floor(best[2] * 10 + 0.5) / 10, #t }
          end
        end
        if #spots > 0 then q.spots[id] = spots end
      end
    end
  end
  P.rebuild()
  return qState.stats
end

-- Lays what QuestieDB said on the freshly rebuilt ns.beasts: a level only where nothing else gave one, a spot only in
-- a zone where the beast has none. Counts what it added (qState.stats).
function P.applyQuestie()
  qState.stats = nil
  if not ns.db or ns.db.questie == false or not qLib() then return end
  local st = { beasts = q.inQuestie, levels = 0, spots = 0, areas = 0, zones = {} }
  for id, lv in pairs(q.levels) do
    local b = ns.beasts[id]
    if b and b[F.LO] == 0 and b[F.HI] == 0 then b[F.LO], b[F.HI] = lv[1], lv[2]; b.qLevel = true; st.levels = st.levels + 1 end
  end
  for id, sp in pairs(q.spawns) do
    if ns.beasts[id] then ns.spawns[id] = sp; st.areas = st.areas + #sp end
  end
  for id, spots in pairs(q.spots) do
    local b = ns.beasts[id]
    for _, s in ipairs(spots) do
      if b and not hasSpot(b, s[1]) then
        local w = b[F.SPOTS]
        for _, v in ipairs({ s[1], s[2], s[3], s[4], 1, QUESTIE_FLAG }) do w[#w + 1] = v end
        st.spots = st.spots + 1
        st.zones[s[1]] = (st.zones[s[1]] or 0) + 1
      end
    end
  end
  qState.stats = st
end

function P.questieCmd(arg)
  if arg == "off" then
    ns.db.questie = false
    P.rebuild()
    ns.say(L("QuestieDB link is off.") .. " /hf questie on")
    return
  end
  if arg == "on" then
    ns.db.questie = true
    ns.say(L("QuestieDB link on."))
  end
  if ns.db.questie == false then ns.say(L("QuestieDB link is off.") .. " /hf questie on"); return end
  if not qLib() then
    ns.say(L("QuestieDB is not loaded. It comes with the Questie addon: with it, beasts get the levels and places Hunter Forever lacks."))
    return
  end
  local st = P.questie(arg == "on")
  if not st then ns.say(L("QuestieDB could not be read.")); return end
  local n, no = 0, 0
  for id in pairs(ns.beasts) do n = n + 1; if #P.spots(id) == 0 then no = no + 1 end end
  ns.say(L("QuestieDB gave %d levels, %d places and the spawn areas of %d beasts (%d of %d beasts are in it). %d beasts still have no place.", st.levels, st.spots, st.areas, st.beasts, n, no))
  local m = ns.playerPos()
  if m and st.zones[m] then ns.say(L("%d of those places are in %s.", st.zones[m], ns.zoneName(m))) end
end
-- after our own data and the player's finds are in place; a moment after login so it never slows the loading screen
ns.on("HF_READY", function()
  if C_Timer and C_Timer.After then C_Timer.After(2, function() ns.try("QuestieDB", P.questie) end) else ns.try("QuestieDB", P.questie) end
end)
end)
