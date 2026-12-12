-- MRF integration, modified 2026-12-12. See CREDITS.md and module notices.
local _, M = ...
M.file("hunter", function(...)
-- Hunter Forever: the "Beasts" page: every tameable beast, filters, sorting, and the beast's details.
-- Copyright (C) 2026 Memarised. GPL-3.0, see LICENSE.txt. Data from ForeverDB.net (https://foreverdb.net).
local _, ns = ...
local L, N = ns.L, ns.N
local U = ns.ui
local P = ns.pets
local F, FAM = ns.F, ns.FAM
local KIND, diet = P.KIND, P.diet

-- The filters: text, families (a set; empty = all), level ("all" | "tame" | "near"), and four switches.
-- The list is sorted by one column (bs.sort), turned round with bs.desc.
local NEAR = 5                 -- "My level": tameable now and at most this many levels under you
local TOGGLES = { "zone", "rare", "new", "skill" }
local bs = { query = "", fams = {}, level = "all", zone = false, rare = false, new = false, skill = false,
  ab = nil, abRank = 0, sort = "level", desc = false, selected = nil }
local bsRefresh
local skillCache = {}          -- [npcID] = comes with a rank you cannot teach yet; emptied each time the page is shown

local function bsReset()
  bs.query, bs.level, bs.zone, bs.rare, bs.new, bs.skill = "", "all", false, false, false, false
  bs.ab, bs.abRank = nil, 0
  wipe(bs.fams)
end
local function bsFiltered()
  return bs.query ~= "" or bs.level ~= "all" or bs.zone or bs.rare or bs.new or bs.skill or next(bs.fams) ~= nil or bs.ab ~= nil
end

-- The ability filter: only the beasts that COME WITH the ability when tamed (your own tames, Forever tames and reports,
-- the Classic table labeled), at one rank or the best rank each has. No guesses by family and level.
-- [npcID] = { rank, confirmed, classic } from P.teachers (the same list the My pet page shows for a rank).
local function abilityTeachers()
  local ab = bs.ab and P.abilities[bs.ab]
  if not ab then return nil end
  local out = {}
  local first = bs.abRank > 0 and bs.abRank or 1
  local last = bs.abRank > 0 and bs.abRank or #ab.ranks
  for r = first, last do
    for _, t in ipairs(P.teachers(ab, r)) do
      local o = out[t.id]
      if not o or r > o.rank then out[t.id] = { rank = r, confirmed = t.confirmed, classic = t.classic } end
    end
  end
  return out
end

function P.openBeast(id)
  bsReset()
  bs.selected, bs.jump = id, id
  ns.showWindow("beasts")
end


-- the text box: name, family, zone, dungeon or an ability the beast comes with (English or the addon's language)
local function matchesQuery(id, b, q)
  local low = ns.lower
  if low(b[F.NAME]):find(q, 1, true) or low(ns.families[b[F.FAM]][FAM.NAME]):find(q, 1, true) then return true end
  if low(P.familyName(b[F.FAM])):find(q, 1, true) then return true end
  for _, m in ipairs(P.zoneList(id)) do if low(ns.zoneName(m)):find(q, 1, true) then return true end end
  for _, d in ipairs(P.dungeons(id)) do if low(d):find(q, 1, true) then return true end end
  for _, x in ipairs((P.comesWith(id))) do
    if low(x.name):find(q, 1, true) then return true end
    local ln = P.abilityName(x.name)
    if ln ~= x.name and low(ln):find(q, 1, true) then return true end
  end
  return false
end
-- does this beast come with a rank of something you (the hunter) cannot teach yet?
local function teachesNew(id)
  local v = skillCache[id]
  if v ~= nil then return v end
  local known = P.hunterKnows() or {}
  v = false
  for _, x in ipairs((P.comesWith(id))) do
    if (known[x.name] or 0) < (tonumber(x.rank) or 1) then v = true; break end
  end
  skillCache[id] = v
  return v
end

-- One walk over all beasts. Gives the list to show, and for every filter how many beasts it would leave
-- with the other filters as they are: that number is written on the filter's button.
local function scan()
  local st = { list = {}, total = 0, zone = 0, rare = 0, new = 0, skill = 0, level = { all = 0, tame = 0, near = 0 }, fam = {} }
  local q = ns.lower(bs.query)
  local my = ns.level()
  local inst = P.currentInstance()
  local zone = (not inst) and ns.playerPos() or nil
  local anyFam = next(bs.fams) == nil
  local tamed = ns.db.tamed
  local list = st.list
  local teach = abilityTeachers()
  for id, b in pairs(ns.beasts) do
    st.total = st.total + 1
    if q == "" or matchesQuery(id, b, q) then
      local pz = false
      if inst then
        for _, m in ipairs((ns.beastInstances or {})[id] or {}) do if m == inst then pz = true end end
      elseif zone then
        for _, m in ipairs(P.zoneList(id)) do if m == zone then pz = true; break end end
      end
      local pr = ns.isRare(b)
      local pn = not tamed[id]
      local ps = teachesNew(id)
      local lt = b[F.LO] > 0 and b[F.LO] <= my          -- a beast with no known level is not "can tame"
      local ln = lt and b[F.HI] >= my - NEAR
      local pl = bs.level == "all" or (bs.level == "tame" and lt) or (bs.level == "near" and ln)
      local pf = anyFam or bs.fams[b[F.FAM]]
      local pa = not teach or teach[id] ~= nil
      local tog = (pz or not bs.zone) and (pr or not bs.rare) and (pn or not bs.new) and (ps or not bs.skill) and pa
      if tog and pl then st.fam[b[F.FAM]] = (st.fam[b[F.FAM]] or 0) + 1 end
      if tog and pf then
        st.level.all = st.level.all + 1
        if lt then st.level.tame = st.level.tame + 1 end
        if ln then st.level.near = st.level.near + 1 end
      end
      if tog and pf and pl then
        if pz then st.zone = st.zone + 1 end
        if pr then st.rare = st.rare + 1 end
        if pn then st.new = st.new + 1 end
        if ps then st.skill = st.skill + 1 end
        local t = teach and teach[id]
        list[#list + 1] = t and { id = id, ab = P.abilityName(bs.ab) .. " " .. t.rank, abRank = t.rank,
          confirmed = t.confirmed, classic = t.classic } or { id = id }
      end
    end
  end
  -- sort by the chosen column; a value that is not known goes to the end either way
  local key = bs.sort
  for _, it in ipairs(list) do
    local b = ns.beasts[it.id]
    it.lv = b[F.LO] > 0 and b[F.LO] or nil
    if key == "name" then it.k = b[F.NAME]:lower()
    elseif key == "speed" then it.k = b[F.SPEED] > 0 and b[F.SPEED] or nil
    elseif key == "zone" then local z = P.zoneText(it.id); it.k = z and z:lower() or nil
    else it.k = it.lv end
  end
  local desc = bs.desc
  table.sort(list, function(x, y)
    if x.k ~= y.k then
      if x.k == nil then return false end
      if y.k == nil then return true end
      if desc then return x.k > y.k end
      return x.k < y.k
    end
    local la, lb = x.lv or 999, y.lv or 999
    if la ~= lb then return la < lb end
    local a, b = ns.beasts[x.id][F.NAME], ns.beasts[y.id][F.NAME]
    if a ~= b then return a < b end
    return x.id < y.id
  end)
  return st
end

local function detail(f)
  local id = bs.selected
  local b = id and ns.beasts[id]
  for _, btn in ipairs(f.spotBtns) do btn:Hide() end
  if not b then
    f.dIcon:Hide(); f.dName:SetText(""); f.arrow:Hide(); f.mapB:Hide()
    f.dModel:Hide(); f.dModel.id = nil; f.dBody:SetText("")
    f.dText:SetWidth(f.dPane.W - 28)
    f.dText:SetText(U.col(U.GOLD, L("Pick a beast on the left.")) .. U.col(U.DIM, "\n\n" .. L("Search by name, family, zone or ability, for example \"cat\", \"barrens\" or \"prowl\".")
      .. "\n\n" .. L("The number on a filter is how many beasts it leaves.")
      .. "\n\n" .. L("Family icons: click for only that family, right-click to add or remove one more.")
      .. "\n\n" .. L("Click a column title to sort by it, click again to turn it round.")))
    return
  end
  local fam = ns.families[b[F.FAM]]
  f.dIcon:SetTexture(P.familyIcon(b[F.FAM])); f.dIcon:Show()
  f.dName:SetText(b[F.NAME])
  -- the beast itself, in 3D, top right; the first lines of text sit beside it
  local model = false
  if f.dModel.id ~= id then
    f.dModel.id, f.dModel.face = id, 0.6
    pcall(function() f.dModel:ClearModel(); f.dModel:SetCreature(id); f.dModel:SetFacing(0.6) end)
  end
  if f.dModel.SetCreature then model = true; f.dModel:Show() else f.dModel:Hide() end
  f.dText:SetWidth(f.dPane.W - 28 - (model and 134 or 0))
  local t = {}
  t[#t + 1] = U.col(U.TEXT, L("%s, level %s", P.familyName(b[F.FAM]), P.levelText(b))) .. (KIND[b[F.KIND]] ~= "" and U.col(U.BLUE, "  " .. L(KIND[b[F.KIND]])) or "")
  if b[F.LO] > ns.level() then t[#t + 1] = U.col(U.RED, L("Too high to tame at your level.")) end
  if ns.db.tamed[id] then t[#t + 1] = U.col(U.GREEN, L("You tamed this one.")) end
  t[#t + 1] = L("Eats: %s", diet(fam))
  t[#t + 1] = L("Attack speed: %s", b[F.SPEED] > 0 and ("%.1f %s"):format(b[F.SPEED], U.col(U.DIM, P.speedSource(id))) or U.col(U.DIM, L("not known")))
  local how = P.howText(id)
  if how then t[#t + 1] = U.col(U.GOLD, how) end
  t[#t + 1] = U.col(U.DIM, b.found and L("Found by you: not in the data yet, so it may not be tameable.")
    or b[F.SEEN] == 1 and L("Tameable in Forever (checked with the game).") or L("Classic data: may differ in Forever."))
  f.dText:SetText(table.concat(t, "\n"))
  t = {}
  t[#t + 1] = U.col(U.GOLD, L("Comes with when tamed"))
  local list, from = P.comesWith(id)
  if from == "unknown" then t[#t + 1] = U.col(U.DIM, L("Not reported in Forever yet. Tame one and I will remember it."))
  elseif #list == 0 then t[#t + 1] = L("No abilities.") .. (from == "classic" and U.col(U.DIM, "  " .. L("Classic data")) or "") end
  for _, x in ipairs(list) do
    local text = P.abilityName(x.name) .. " " .. x.rank
    if from == "seen" then t[#t + 1] = U.col(U.GREEN, text) .. U.col(U.DIM, "  " .. L("seen by you"))
    elseif x.classic then t[#t + 1] = text .. U.col(U.DIM, "  " .. L("Classic data"))
    else t[#t + 1] = text .. U.col(U.DIM, "  " .. L("tamed in Forever")) end
  end
  if from == "classic" or from == "data" then
    t[#t + 1] = U.col(U.DIM, L("Classic data matched 15 of 17 tames checked in Forever. Forever can add one of its new abilities."))
  end
  -- what a pet of its family can learn later with Beast Training, and the pet trainer's part
  local learn = P.canLearn(b[F.FAM])
  if #learn > 0 then
    t[#t + 1] = ""
    t[#t + 1] = U.col(U.GOLD, L("Can learn"))
    for _, x in ipairs(learn) do t[#t + 1] = P.canLearnText(x, b[F.HI]) end
    t[#t + 1] = U.col(U.DIM, P.trainerText())
  end
  t[#t + 1] = ""
  t[#t + 1] = U.col(U.GOLD, L("Where"))
  for _, d in ipairs(P.dungeons(id)) do t[#t + 1] = L("Inside %s", d) end
  f.dBody:SetText(table.concat(t, "\n"))
  -- the second block starts under the first lines, and under the 3D model when there is one
  local top = -60 - math.max(f.dText:GetStringHeight() or 90, model and 84 or 0) - 12
  f.dBody:ClearAllPoints(); f.dBody:SetPoint("TOPLEFT", 14, top)
  local spots = P.spots(id)
  local y = top - (f.dBody:GetStringHeight() or 110) - 10
  for i, s in ipairs(spots) do
    if i * 28 - y > f.dPane.H - 50 then break end
    local btn = f.spotBtns[i]
    if not btn then
      btn = U.button(f.dPane, "", f.dPane.W - 28, 24)
      btn.label:ClearAllPoints(); btn.label:SetPoint("LEFT", 10, 0); btn.label:SetWidth(f.dPane.W - 48)
      f.spotBtns[i] = btn
    end
    btn:ClearAllPoints(); btn:SetPoint("TOPLEFT", 14, y - (i - 1) * 28)
    btn:SetLabel(("%s  %.1f, %.1f%s"):format(ns.zoneName(s.m), s.x, s.y,
      (s.areas and s.areas > 1) and ("   " .. L("%d spawns in %d areas", s.n, s.areas)) or s.n > 1 and ("   " .. L("%d spawns", s.n)) or ""))
    btn.tip = (s.areas and (L("Its biggest group here. The map shows every area it spawns in.") .. " ") or "")
      .. (s.approx and (L("The middle of where it spawns: look around this spot.") .. " ") or "")
      .. (s.questie and L("From your QuestieDB addon.") or s.seen and L("Seen in Forever.") or L("Classic data.")) .. " " .. L("Click for an arrow.")
    btn:SetScript("OnClick", function() P.arrowTo(id, s) end)
    btn:Show()
  end
  if #spots == 0 and #P.dungeons(id) == 0 then f.dBody:SetText(table.concat(t, "\n") .. "\n" .. U.col(U.DIM, L("No spot known yet."))) end
  if #spots > 0 then f.arrow:Show(); f.mapB:Show() else f.arrow:Hide(); f.mapB:Hide() end
end

-- a family icon in the game's action-slot frame: lit gold when chosen, faded when others are chosen,
-- grey when the filters leave it no beast
local function famPaint(b)
  local any = next(bs.fams) ~= nil
  local on = (b.fid == 0 and not any) or (bs.fams[b.fid] and true or false)
  local n = b.fid == 0 and 1 or (b.n or 0)
  b.chk:SetShown(on)
  local empty = n == 0 and not on
  b.tex:SetDesaturated(empty)
  b.tex:SetAlpha(empty and 0.3 or (any and not on and not b.over) and 0.55 or 1)
  b.num:SetText((b.fid ~= 0 and n > 0) and tostring(n) or "")
end
local function famTip(b)
  GameTooltip:SetOwner(b, "ANCHOR_TOP")
  if b.fid == 0 then
    GameTooltip:SetText(L("All families"), 1, 0.82, 0)
  else
    local fam = ns.families[b.fid]
    GameTooltip:SetText(P.familyName(b.fid), 1, 0.82, 0)
    GameTooltip:AddLine((b.n or 0) == 1 and L("1 beast with the filters you set") or L("%d beasts with the filters you set", b.n or 0), 1, 1, 1)
    GameTooltip:AddLine(L("Eats: %s", diet(fam)), 0.8, 0.8, 0.8)
    GameTooltip:AddLine(L("Click: only this family.  Right-click: add or remove it."), 0.62, 0.59, 0.53)
  end
  GameTooltip:Show()
end
-- column titles: the one the list is sorted by is gold and carries a small arrow
local function headPaint(f)
  for _, h in ipairs(f.heads) do
    local on = bs.sort == h.key
    local c = (on or h.over) and U.GOLD or U.DIM
    h.label:SetTextColor(c[1], c[2], c[3])
    if on then
      for i, t in ipairs(f.sortArrow) do
        local w = bs.desc and (9 - 2 * i) or (2 * i - 1)        -- up: lowest first; down: highest first
        t:SetSize(w, 1); t:ClearAllPoints()
        t:SetPoint("TOPLEFT", h.label, "RIGHT", 5 + (7 - w) / 2, 3 - i)
      end
    end
  end
end

bsRefresh = function(f)
  if ns.db and not bs.sortRead then
    bs.sortRead = true
    if ns.db.beastSort then bs.sort, bs.desc = ns.db.beastSort, ns.db.beastDesc and true or false end
  end
  local st = scan()
  local items = st.list
  if bs.jump then
    f.list:SetItems(items, "")
    for i, it in ipairs(items) do if it.id == bs.jump then f.list.offset = math.max(0, i - 4) end end
    bs.jump = nil
    f.list:Refresh()
    f.search:SetText("")
  else
    f.list:SetItems(items, L("No beast matches. Switch a filter off, or press Reset filters."), bs.keep)
  end
  bs.keep = nil
  local filtered = bsFiltered() and true or false
  f.count:SetText(filtered and L("%s of %d beasts", U.col(U.GOLD, #items), st.total) or L("%d beasts", st.total))
  f.reset:SetShown(filtered)
  f.level:SetValue(bs.level); f.level:SetCounts(st.level)
  f.abBtn.label:SetText(bs.ab and L("Ability: %s", P.abilityName(bs.ab) .. (bs.abRank > 0 and (" " .. bs.abRank) or ""))
    or L("Ability: any")); U.fit(f.abBtn.label, f.abBtn.fitW)
  f.abBtn:SetOn(bs.ab ~= nil)
  if f.abPanel and f.abPanel:IsShown() then f.abPanel.sync() end
  for _, k in ipairs(TOGGLES) do f.chips[k]:SetOn(bs[k]); f.chips[k]:SetCount(st[k]) end
  f.chips.skill.tip = L("Only beasts that come with an ability rank you cannot teach yet.")
    .. (P.hunterKnows() and "" or ("\n\n" .. L("Open Beast Training once, so I know the ranks you already have. Until then every rank counts as new.")))
  for fid, b in pairs(f.famBtns) do b.n = st.fam[fid] or 0; famPaint(b) end
  headPaint(f)
  detail(f)
end

ns.addPage("beasts", N("Beasts"), function(f)
  -- row 1: the text box, how many beasts are listed, and a way back to all of them
  f.search = U.editbox(f, 300, L("Name, family, zone or ability"), function(s)
    if s ~= bs.query then bs.query = s; bsRefresh(f) end
  end)
  f.search:SetPoint("TOPLEFT", 0, 0)
  f.count = U.text(f, 12, U.DIM); f.count:SetPoint("LEFT", f.search, "RIGHT", 14, 0)
  f.reset = U.button(f, L("Reset filters"), 116, 26, function()
    bsReset()
    f.search:SetText("")
    bsRefresh(f)
  end)
  f.reset:SetPoint("TOPRIGHT", 0, 0); f.reset.tip = L("Show every beast again.")

  -- the ability filter: a button that opens a small panel of every pet ability, then its ranks
  local function abPanel()
    local p = CreateFrame("Frame", nil, f)
    p:SetFrameLevel(f:GetFrameLevel() + 40)
    p:EnableMouse(true)
    U.skin(p, 0.97)
    p:SetPoint("TOPRIGHT", f.abBtn, "BOTTOMRIGHT", 0, -4)
    local title = U.text(p, 13, U.GOLD); title:SetPoint("TOPLEFT", 12, -10); title:SetText(L("Who teaches an ability"))
    local x = U.button(p, "x", 18, 18, function() p:Hide() end); x:SetPoint("TOPRIGHT", -8, -8)
    local names = {}
    for name in pairs(P.abilities) do names[#names + 1] = name end
    table.sort(names, function(a, b) return P.abilityName(a) < P.abilityName(b) end)
    local COLS, W, H = 4, 112, 22
    local inner = COLS * (W + 4) - 4
    p.abs = {}
    local function place(b, i) b:SetPoint("TOPLEFT", 12 + (i % COLS) * (W + 4), -34 - math.floor(i / COLS) * (H + 4)) end
    local any = U.button(p, L("Any"), W, H, function() bs.ab, bs.abRank = nil, 0; bsRefresh(f) end)
    place(any, 0); any.tip = L("Every beast, whatever it comes with.")
    p.abs[1] = any
    for i, name in ipairs(names) do
      local b = U.button(p, P.abilityName(name), W, H, function() bs.ab, bs.abRank = name, 0; bsRefresh(f) end)
      place(b, i)
      b.value = name
      local fams = {}
      for fid in pairs(P.abilities[name].fams) do fams[#fams + 1] = P.familyName(fid) end
      table.sort(fams)
      b.tip = L("%d ranks. Families: %s", #P.abilities[name].ranks, table.concat(fams, ", "))
      p.abs[#p.abs + 1] = b
    end
    local y = -34 - math.ceil((#names + 1) / COLS) * (H + 4) - 6
    p.rankHead = U.text(p, 12, U.GOLD); p.rankHead:SetPoint("TOPLEFT", 12, y); p.rankHead:SetText(L("Rank"))
    y = y - 20
    p.ranks = {}
    local rx, ry = 0, y
    for r = 0, 14 do
      local w = r == 0 and 90 or 34
      if rx + w > inner then rx, ry = 0, ry - (H + 4) end
      local b = U.button(p, r == 0 and L("Best each") or tostring(r), w, H, function() bs.abRank = r; bsRefresh(f) end)
      b:SetPoint("TOPLEFT", 12 + rx, ry)
      rx = rx + w + 4
      p.ranks[r] = b
    end
    p.note = U.text(p, 11, U.DIM); p.note:SetWidth(inner); p.note:SetJustifyH("LEFT")
    p.note:SetPoint("TOPLEFT", 12, ry - H - 8)
    p.note:SetText(L("Only beasts that come with it when tamed; the rank shows after the name. + = seen on your own tame, Classic data = only the Classic table says so. Right-click a beast: arrow."))
    p:SetSize(inner + 24, -(ry - H - 8) + (p.note:GetStringHeight() or 30) + 14)
    p.sync = function()
      for _, b in ipairs(p.abs) do b:SetOn(b.value == bs.ab) end
      local ab = bs.ab and P.abilities[bs.ab]
      p.rankHead:SetShown(ab ~= nil)
      for r, b in pairs(p.ranks) do
        local show = ab ~= nil and (r == 0 or r <= #ab.ranks)
        b:SetShown(show)
        if show then
          b:SetOn(bs.abRank == r)
          b.tip = r == 0 and L("The best rank each beast comes with.") or L("Rank %d: pet level %d", r, ab.ranks[r][2])
        end
      end
    end
    p:Hide()          -- a new frame starts shown: the button below opens it
    return p
  end
  f.abBtn = U.button(f, L("Ability: any"), 190, 26, function()
    f.abPanel = f.abPanel or abPanel()
    f.abPanel:SetShown(not f.abPanel:IsShown())
    if f.abPanel:IsShown() then f.abPanel.sync() end
  end)
  f.abBtn:SetPoint("TOPRIGHT", -124, 0)
  f.abBtn.tip = L("Pick an ability and a rank: the list shows the beasts that come with it when tamed, their level and where they live.")

  -- row 2: level, then the switches. Each carries the number of beasts it leaves.
  f.level = U.segments(f, {
    { "all", L("Any level"), 108, L("Every beast, also the ones still too high for you.") },
    { "tame", L("Can tame"), 106, L("Every beast you can tame at your level, however low.") },
    { "near", L("My level"), 102, L("Beasts you can tame now that are at most %d levels under you: little levelling needed.", NEAR) },
  }, function(v) bs.level = v; bsRefresh(f) end)
  f.level:SetPoint("TOPLEFT", 0, -34)
  f.chips = {}
  local x = 326
  for _, c in ipairs({
    { "zone", L("This zone"), 126, L("Only beasts of the zone, or the dungeon, you are in.") },
    { "rare", L("Rares"), 102, L("Only rare beasts.") },
    { "new", L("Not tamed"), 126, L("Hide the beasts you have already tamed.") },
    { "skill", L("New ranks"), 128, "" },
  }) do
    local key = c[1]
    local b = U.chip(f, c[2], c[3], function() bs[key] = not bs[key]; bsRefresh(f) end)
    b:SetPoint("TOPLEFT", x, -34); b.tip = c[4]
    x = x + c[3] + 8
    f.chips[key] = b
  end

  -- row 3: the families. Click = only that one (again = all); right-click or Shift-click = add or remove one.
  f.famBtns = {}
  local function famButton(fid, tex, left)
    local b = CreateFrame("Button", nil, f)
    b:SetSize(32, 32); b:SetPoint("TOPLEFT", left + 2, -72)
    b.fid = fid
    b.tex = b:CreateTexture(nil, "BACKGROUND"); b.tex:SetAllPoints(); b.tex:SetTexture(tex); b.tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.slot = b:CreateTexture(nil, "ARTWORK"); b.slot:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    b.slot:SetSize(32 * 66 / 36, 32 * 66 / 36); b.slot:SetPoint("CENTER", 0, -1)
    b.chk = b:CreateTexture(nil, "ARTWORK", nil, 2); b.chk:SetAllPoints()
    b.chk:SetTexture("Interface\\Buttons\\CheckButtonHilight"); b.chk:SetBlendMode("ADD"); b.chk:Hide()
    b.glow = b:CreateTexture(nil, "HIGHLIGHT"); b.glow:SetAllPoints()
    b.glow:SetTexture("Interface\\Buttons\\ButtonHilight-Square"); b.glow:SetBlendMode("ADD")
    b.num = U.text(b, 10, { 1, 1, 1 }, "OUTLINE"); b.num:SetPoint("BOTTOMRIGHT", 0, 1); b.num:SetJustifyH("RIGHT")
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetScript("OnEnter", function(self) self.over = true; famPaint(self); famTip(self) end)
    b:SetScript("OnLeave", function(self) self.over = false; famPaint(self); GameTooltip:Hide() end)
    b:SetScript("OnClick", function(_, button)
      U.clickSound()
      if fid == 0 then
        wipe(bs.fams)
      elseif button == "RightButton" or (IsShiftKeyDown and IsShiftKeyDown()) then
        bs.fams[fid] = (not bs.fams[fid]) or nil
      else
        local alone = bs.fams[fid] and true or false
        for other in pairs(bs.fams) do if other ~= fid then alone = false end end
        wipe(bs.fams)
        if not alone then bs.fams[fid] = true end
      end
      bsRefresh(f)
    end)
    f.famBtns[fid] = b
  end
  famButton(0, "Interface\\Icons\\Ability_Hunter_BeastTaming", 0)
  for i, fid in ipairs(P.famOrder) do famButton(fid, P.familyIcon(fid), i * 43) end

  -- the list, under a bar of column titles you click to sort
  local bar = CreateFrame("Frame", nil, f)
  bar:SetPoint("TOPLEFT", 0, -114); bar:SetSize(500, 22)
  U.skin(bar, 0.9)
  U.fill(bar.bg, { 0.2, 0.15, 0.08 }, { 0.12, 0.09, 0.05 }, 0.95)
  f.heads, f.sortArrow = {}, {}
  for _, c in ipairs({ { "name", L("Name"), 38, 204, L("Sort by name") }, { "level", L("Level"), 246, 56, L("Sort by level") },
    { "speed", L("Speed"), 304, 46, L("Sort by speed") }, { "zone", L("Zone"), 352, 138, L("Sort by zone") } }) do
    local h = CreateFrame("Button", nil, bar)
    h:SetPoint("TOPLEFT", c[3] - 6, 0); h:SetSize(c[4], 22)
    h.key = c[1]
    h.label = U.text(h, 11, U.DIM); h.label:SetPoint("LEFT", 6, 0); h.label:SetText(c[2]); U.fit(h.label, c[4] - 18)
    h.glow = h:CreateTexture(nil, "HIGHLIGHT"); h.glow:SetAllPoints(); h.glow:SetColorTexture(1, 0.82, 0, 0.1)
    h:SetScript("OnEnter", function(self)
      self.over = true; headPaint(f)
      GameTooltip:SetOwner(self, "ANCHOR_TOP")
      GameTooltip:SetText(c[5], 1, 1, 1)
      if c[1] == "speed" then GameTooltip:AddLine(L("Attack speed %s", L("(Classic data)")), 0.62, 0.59, 0.53) end
      GameTooltip:AddLine(L("Click again to turn it round."), 0.62, 0.59, 0.53)
      GameTooltip:Show()
    end)
    h:SetScript("OnLeave", function(self) self.over = false; headPaint(f); GameTooltip:Hide() end)
    h:SetScript("OnClick", function()
      U.clickSound()
      if bs.sort == c[1] then bs.desc = not bs.desc else bs.sort, bs.desc = c[1], false end
      ns.db.beastSort, ns.db.beastDesc = bs.sort, bs.desc        -- kept for the next session
      bsRefresh(f)
    end)
    f.heads[#f.heads + 1] = h
  end
  for i = 1, 4 do
    local t = bar:CreateTexture(nil, "OVERLAY"); t:SetColorTexture(1, 0.82, 0, 1)
    f.sortArrow[i] = t
  end
  f.list = U.list(f, 500, f.H - 135, 28, function(row)
    P.makeBeastRow(row)
    row:SetScript("OnClick", function(r, button)
      bs.selected = r.item.id; bs.keep = true
      if button == "RightButton" then P.arrowTo(r.item.id) end
      bsRefresh(f)
    end)
  end, function(row, item) P.fillBeastRow(row, item, item.id == bs.selected) end)
  f.list:SetPoint("TOPLEFT", 0, -135)

  f.dPane = CreateFrame("Frame", nil, f)
  f.dPane:SetPoint("TOPLEFT", 512, -114); f.dPane:SetSize(f.W - 512, f.H - 114)
  f.dPane.W, f.dPane.H = f.W - 512, f.H - 114
  U.skin(f.dPane, 0.55)
  f.dIcon = f.dPane:CreateTexture(nil, "ARTWORK"); f.dIcon:SetSize(32, 32); f.dIcon:SetPoint("TOPLEFT", 14, -14)
  f.dIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  f.dName = U.text(f.dPane, 15, U.GOLD); f.dName:SetPoint("TOPLEFT", 56, -22); f.dName:SetWidth(f.W - 512 - 70 - 134); f.dName:SetWordWrap(false)
  f.dText = U.text(f.dPane, 12); f.dText:SetPoint("TOPLEFT", 14, -60); f.dText:SetWidth(f.W - 512 - 28); f.dText:SetSpacing(4)
  f.dBody = U.text(f.dPane, 12); f.dBody:SetPoint("TOPLEFT", 14, -160); f.dBody:SetWidth(f.W - 512 - 28); f.dBody:SetSpacing(4)
  -- the beast in 3D; drag across it to turn it
  local okM, mf = pcall(CreateFrame, "PlayerModel", nil, f.dPane)
  f.dModel = (okM and mf) or CreateFrame("Frame", nil, f.dPane)     -- a plain frame has no SetCreature: no model, full-width text
  f.dModel:SetSize(128, 128); f.dModel:SetPoint("TOPRIGHT", -8, -8)
  f.dModel:EnableMouse(true)
  f.dModel:SetScript("OnMouseDown", function(self) self.dragX = GetCursorPosition() end)
  f.dModel:SetScript("OnMouseUp", function(self) self.dragX = nil end)
  f.dModel:SetScript("OnHide", function(self) self.dragX = nil end)
  f.dModel:SetScript("OnUpdate", function(self)
    if not self.dragX then return end
    local cx = GetCursorPosition()
    self.face = (self.face or 0.6) + (cx - self.dragX) * 0.02
    self.dragX = cx
    pcall(self.SetFacing, self, self.face)
  end)
  f.dModel:Hide()
  f.spotBtns = {}
  f.arrow = U.button(f.dPane, L("Arrow to nearest"), 150, 26, function() if bs.selected then P.arrowTo(bs.selected) end end)
  f.arrow:SetPoint("BOTTOMLEFT", 14, 14)
  f.mapB = U.button(f.dPane, L("Show on map"), 130, 26, function()
    local s = bs.selected and P.nearestSpot(bs.selected)
    if not s then return end
    if InCombatLockdown and InCombatLockdown() then ns.say(L("The map can't be opened for you in combat.")); return end
    ns.pinFocus = bs.selected
    pcall(function()
      if OpenWorldMap then OpenWorldMap(s.m)
      else if not WorldMapFrame:IsShown() then ToggleWorldMap() end; WorldMapFrame:SetMapID(s.m) end
    end)
    if ns.drawPins then ns.drawPins() end
    if ns.pinSwitchLabel then ns.pinSwitchLabel() end       -- the map button says "Beasts: one shown"
  end)
  f.mapB:SetPoint("LEFT", f.arrow, "RIGHT", 10, 0)
  -- closed or another tab: the next opening starts at the top; a refresh while open keeps your place
  local function closed() f.open = nil end
  f:HookScript("OnHide", closed)
  local win = f.GetParent and f:GetParent()
  if win and win.HookScript then win:HookScript("OnHide", closed) end
end, function(f)
  wipe(skillCache)
  if f.open then bs.keep = true end
  f.open = true
  bsRefresh(f)
end)
end)
