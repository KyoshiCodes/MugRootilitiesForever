-- MRF integration, modified 2026-12-12. See CREDITS.md and module notices.
local _, M = ...
M.file("hunter", function(...)
-- Hunter Forever: the "My pet" page: what your pet can still learn, and which beasts come with each rank.
-- Copyright (C) 2026 Memarised. GPL-3.0, see LICENSE.txt. Data from ForeverDB.net (https://foreverdb.net).
local _, ns = ...
local L, N = ns.L, ns.N
local U = ns.ui
local P = ns.pets
local diet = P.diet

local mp = { rank = {} }
local function mpRefresh(f)
  local info = P.petInfo()
  if not info or not info.fam then
    f.head:SetText(info and (info.name .. U.col(U.DIM, "  " .. L("(unknown family)"))) or L("No pet out"))
    f.sub:SetText(ns.isHunter() and L("Call your pet and this page shows what it can still learn, and which beasts come with it when tamed.")
      or L("This page is for hunters. The Beasts tab works for everyone."))
    f.icon:SetTexture("Interface\\Icons\\Ability_Hunter_BeastTaming")
    f.abil:SetItems({}, ""); f.teach:SetItems({}, ""); f.tHead:SetText("")
    return
  end
  local fam = ns.families[info.fam]
  f.icon:SetTexture(P.familyIcon(info.fam))
  f.head:SetText(info.name .. U.col(U.DIM, "   " .. L("%s, level %d", P.familyName(info.fam), info.level)))
  local speed
  if UnitAttackSpeed then local ok, s = pcall(UnitAttackSpeed, "pet"); speed = ok and ns.num(s) end
  f.sub:SetText(L("Eats: %s", diet(fam))
    .. (speed and speed > 0 and ("     " .. L("Attack speed: %s", ("%.1f"):format(speed))) or "")
    .. (P.hunterKnows() and "" or U.col(U.DIM, "\n" .. L("Open Beast Training once, so I know which ranks you can already teach."))))
  local spells = P.petSpells()
  local known = P.hunterKnows()
  local items = {}
  -- has / target / show are places in this family's own rank list; the texts say the game's rank numbers
  local no = P.rankNo
  for _, ab in ipairs(P.familyAbilities(info.fam)) do
    local has = 0
    for i, r in ipairs(ab.ranks) do if spells[r[1]] then has = i end end
    local target = P.rankAt(ab, info.level)
    local you = known and known[ab.name] or nil
    local item = { ab = ab, has = has, target = target, you = you }
    if target == 0 then
      item.status, item.color = L("from pet level %d", ab.ranks[1][2]), U.DIM
      item.show = 1
    elseif has >= target then
      item.status, item.color = L("rank %d, up to date", no(ab, has)), U.GREEN
      item.show = math.min(#ab.ranks, target + 1)
    elseif you and you >= no(ab, target) then
      item.status, item.color = L("you know rank %d: teach it in Beast Training", no(ab, target)), U.BLUE
      item.show = target
    else
      item.status, item.color = has > 0 and L("has rank %d, rank %d to learn", no(ab, has), no(ab, target)) or L("rank %d to learn", no(ab, target)), U.GOLD
      item.show = target
    end
    items[#items + 1] = item
  end
  -- another pet, or the same one a level up: the rank you stepped to with < > no longer applies
  local petKey = tostring(info.fam) .. ":" .. tostring(info.level)
  if mp.petKey ~= petKey then mp.petKey = petKey; wipe(mp.rank) end
  if not mp.ability or not P.abilities[mp.ability] or not P.abilities[mp.ability].fams[info.fam] then
    mp.ability = nil
    for _, it in ipairs(items) do if it.color == U.GOLD then mp.ability = it.ab.name; break end end
    mp.ability = mp.ability or (items[1] and items[1].ab.name)
  end
  f.items = items
  f.abil:SetItems(items, "", true)
  local sel
  for _, it in ipairs(items) do if it.ab.name == mp.ability then sel = it end end
  if not sel then f.teach:SetItems({}, ""); f.tHead:SetText(""); return end
  -- the rank shown: the one the pet needs next, unless you stepped to another with < > (kept only then)
  local rank = mp.rank[sel.ab.name] or sel.show
  if rank < 1 then rank = 1 end
  if rank > #sel.ab.ranks then rank = #sel.ab.ranks end
  if mp.rank[sel.ab.name] then mp.rank[sel.ab.name] = rank end      -- stepped past the end: stays at the end
  mp.shown = rank
  f.tHead:SetText(L("%s rank %d", P.abilityName(sel.ab.name), P.rankNo(sel.ab, rank)) .. "  " .. U.col(U.DIM, L("(pet level %d)", sel.ab.ranks[rank][2])))
  f.teach:SetItems(P.teachers(sel.ab, rank), L("No beast known for this rank yet. Tame beasts of the right level and I will remember what they knew."), true)
end

ns.addPage("pet", N("My pet"), function(f)
  f.icon = f:CreateTexture(nil, "ARTWORK"); f.icon:SetSize(44, 44); f.icon:SetPoint("TOPLEFT", 0, 0)
  f.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  f.head = U.text(f, 16, U.GOLD); f.head:SetPoint("TOPLEFT", 58, -4)
  f.sub = U.text(f, 12); f.sub:SetPoint("TOPLEFT", 58, -28); f.sub:SetWidth(f.W - 62); f.sub:SetSpacing(4)

  local lh = U.text(f, 12, U.GOLD); lh:SetPoint("TOPLEFT", 0, -84); lh:SetText(L("Abilities of this family"))
  f.abil = U.list(f, 380, f.H - 104, 46, function(row)
    row.icon = row:CreateTexture(nil, "ARTWORK"); row.icon:SetSize(34, 34); row.icon:SetPoint("LEFT", 6, 0)
    row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    row.name = U.text(row, 13); row.name:SetPoint("TOPLEFT", 50, -7); row.name:SetWidth(315); row.name:SetWordWrap(false)
    row.status = U.text(row, 11); row.status:SetPoint("TOPLEFT", 50, -26); row.status:SetWidth(315); row.status:SetWordWrap(false)
    row:SetScript("OnClick", function(r) mp.ability = r.item.ab.name; mpRefresh(f) end)
    -- the game's own spell tooltip for the rank the pet needs next, then every rank with its pet level
    row.onEnter = function(r)
      local it = r.item
      if not it then return end
      local ranks, has = it.ab.ranks, it.has or 0
      local show = math.min(#ranks, math.max(1, it.target or has))
      GameTooltip:SetOwner(r, "ANCHOR_RIGHT")
      if not (GameTooltip.SetSpellByID and pcall(GameTooltip.SetSpellByID, GameTooltip, ranks[show][1])) then
        GameTooltip:SetText(P.abilityName(it.ab.name) .. " " .. P.rankNo(it.ab, show), 1, 0.82, 0)
      end
      GameTooltip:AddLine(" ")
      GameTooltip:AddLine(L("Ranks (pet level needed)"), U.DIM[1], U.DIM[2], U.DIM[3])
      for i, rk in ipairs(ranks) do
        local c = i <= has and U.GREEN or i == it.target and U.GOLD or { 0.6, 0.6, 0.6 }
        local note = i <= has and L("your pet has it") or i == it.target and L("next to learn") or ""
        GameTooltip:AddDoubleLine(L("Rank %d   level %d", rk[3] or i, rk[2]), note, c[1], c[2], c[3], c[1], c[2], c[3])
      end
      GameTooltip:AddLine(" ")
      GameTooltip:AddLine(L("Click: the beasts that come with a rank."), U.DIM[1], U.DIM[2], U.DIM[3])
      GameTooltip:Show()
    end
  end, function(row, item)
    row.icon:SetTexture(ns.spellIcon(item.ab.ranks[1][1]) or "Interface\\Icons\\INV_Misc_QuestionMark")
    row.name:SetText(P.abilityName(item.ab.name))
    row.status:SetText(item.status); U.fit(row.status, 315); row.status:SetTextColor(item.color[1], item.color[2], item.color[3])
    if item.ab.name == mp.ability then row.sel:Show() else row.sel:Hide() end
  end)
  f.abil:SetPoint("TOPLEFT", 0, -104)

  f.tHead = U.text(f, 12, U.GOLD); f.tHead:SetPoint("TOPLEFT", 396, -84)
  local function step(d)
    if not mp.ability then return end
    mp.rank[mp.ability] = (mp.rank[mp.ability] or mp.shown or 1) + d
    mpRefresh(f)
  end
  local nextB = U.button(f, ">", 26, 22, function() step(1) end); nextB:SetPoint("TOPRIGHT", 0, -78); nextB.tip = L("Next rank")
  local prevB = U.button(f, "<", 26, 22, function() step(-1) end); prevB:SetPoint("RIGHT", nextB, "LEFT", -4, 0); prevB.tip = L("Previous rank")
  f.teach = U.list(f, f.W - 396, f.H - 142, 28, function(row)
    P.makeBeastRow(row)
    row:SetScript("OnClick", function(r, button)
      if button == "RightButton" or IsShiftKeyDown() then P.openBeast(r.item.id) else P.arrowTo(r.item.id) end
    end)
  end, function(row, item) P.fillBeastRow(row, item) end)
  f.teach:SetPoint("TOPLEFT", 396, -104)
  local note = U.text(f, 10, U.DIM); note:SetPoint("TOPLEFT", f.teach, "BOTTOMLEFT", 0, -8); note:SetWidth(f.W - 396); note:SetSpacing(3)
  note:SetText(L("Beasts that come with this rank when tamed.  %s = seen on your own tame, Classic data = only the Classic table says so.  Click: arrow.  Right-click: details.", "|cff59e673+|r")
    .. "  " .. L("Classic data = only the Classic table says it comes with this rank."))
end, mpRefresh)
end)
