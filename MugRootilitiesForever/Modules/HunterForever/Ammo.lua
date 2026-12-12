-- MRF integration, modified 2026-12-12. See CREDITS.md and module notices.
local _, M = ...
M.file("hunter", function(...)
-- Hunter Forever: ammunition. Reads each ammo's damage from the game's own tooltip, so the numbers are always Forever's.
-- Copyright (C) 2026 Memarised. GPL-3.0, see LICENSE.txt. Data from ForeverDB.net (https://foreverdb.net).
local _, ns = ...
local L, N = ns.L, ns.N
local U = ns.ui
local A = {}
ns.ammo = A

local SLOT_RANGED, SLOT_AMMO = 18, 0
local dpsCache = {}

local function itemInstant(id)
  local fn = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
  if not fn then return nil end
  local ok, _, _, _, _, icon, classID, subclassID = pcall(fn, id)
  if ok then return ns.num(classID), ns.num(subclassID), icon end
end
local function itemName(id)
  local fn = (C_Item and C_Item.GetItemInfo) or GetItemInfo
  local ok, name, link, _, _, minLevel = pcall(fn, id)
  if ok then return ns.str(name), ns.str(link), ns.num(minLevel) end
end

-- "a" arrows (bow, crossbow), "b" bullets (gun), nil without one
function A.kind()
  local id = ns.num(GetInventoryItemID("player", SLOT_RANGED))
  if not id then return nil end
  local classID, sub = itemInstant(id)
  if classID ~= 2 then return nil end
  if sub == 2 or sub == 18 then return "a" end
  if sub == 3 then return "b" end
end

-- "a" arrow, "b" bullet, nil for anything else
local function ammoKind(id)
  local classID, sub = itemInstant(id)
  if classID ~= 6 then return nil end
  if sub == 2 then return "a" end
  if sub == 3 then return "b" end
end

-- what the ammo slot holds: id, count, and true when it does not fit the weapon (arrows with a gun, bullets with a bow).
-- The slot keeps the last ammo even at x0 and after a weapon swap, so an id alone does not mean you can shoot it.
function A.slot()
  local id = ns.num(GetInventoryItemID("player", SLOT_AMMO))
  if not id then return nil end
  local kind, have = A.kind(), ammoKind(id)
  return id, ns.num(GetInventoryItemCount("player", SLOT_AMMO)) or 0, (kind and have and kind ~= have) or false
end

-- the line said when the slot holds the wrong kind
function A.wrongText(kind)
  return kind == "b" and L("Your gun fires bullets, not arrows") or L("Your bow fires arrows, not bullets")
end

-- the game's own "Adds %g damage per second" line, in the client's language, as a Lua pattern
local dpsPattern
do
  local t = type(AMMO_DAMAGE_TEMPLATE) == "string" and AMMO_DAMAGE_TEMPLATE
  local a, b
  if t then a, b = t:match("^(.-)%%[%d%.]*[sgfd](.*)$") end      -- not "t and t:match()": that keeps only one value
  local function esc(x) return (x:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")) end
  if a and b then dpsPattern = esc(a) .. "([%d]+[%.,]?%d*)" .. esc(b) end
end

-- damage per second an ammo adds, from its tooltip; nil when the game hasn't loaded the item yet
function A.dps(id)
  if dpsCache[id] then return dpsCache[id] end
  local found
  pcall(function()
    if not (C_TooltipInfo and C_TooltipInfo.GetItemByID) then return end
    local data = C_TooltipInfo.GetItemByID(id)
    for _, line in ipairs(data and data.lines or {}) do
      local text = ns.str(line.leftText)
      if text then
        local v = text:match("([%d]+[%.,]?%d*) damage per second") or text:match("^%a+ ([%d]+[%.,]?%d*) ")
        if v and not found and text:lower():find("per second", 1, true) then found = tonumber((v:gsub(",", "."))) end
        local w = not found and dpsPattern and text:match(dpsPattern)
        if w then found = tonumber((w:gsub(",", "."))) end
      end
    end
  end)
  if found then dpsCache[id] = found end
  return found
end

local function bagAmmo(kind)
  local out = {}
  local C = C_Container
  if not (C and C.GetContainerNumSlots) then return out end
  for bag = 0, 4 do
    local ok, slots = pcall(C.GetContainerNumSlots, bag)
    for slot = 1, (ok and ns.num(slots)) or 0 do
      local ok2, id = pcall(C.GetContainerItemID, bag, slot)
      id = ok2 and ns.num(id)
      if id then
        local classID, sub = itemInstant(id)
        if classID == 6 and ((kind == "a" and sub == 2) or (kind == "b" and sub == 3)) then
          local info = C.GetContainerItemInfo(bag, slot)
          out[id] = (out[id] or 0) + ((info and ns.num(info.stackCount)) or 1)
        end
      end
    end
  end
  return out
end

-- vendors selling an item, nearest first (same zone by distance, then your faction's others by zone name)
function A.vendors(itemID)
  local out = {}
  local m, x, y = ns.playerPos()
  local mine = ns.faction()
  local cont = ns.continent(m)
  for id, v in pairs(ns.ammoVendors) do
    if v[5] == "" or v[5] == mine or mine == "" then
      for _, it in ipairs(v[7]) do
        if it == itemID then
          local d = 1e9
          if m == v[2] and x then d = math.sqrt((v[3] - x) ^ 2 + (v[4] - y) ^ 2) end
          out[#out + 1] = { id = id, name = v[1], m = v[2], x = v[3], y = v[4], seen = v[6] == 1, d = d, far = (cont and ns.continent(v[2]) == cont) and 0 or 1 }
        end
      end
    end
  end
  table.sort(out, function(a, b)
    if a.d ~= b.d then return a.d < b.d end
    if a.far ~= b.far then return a.far < b.far end
    local za, zb = ns.zoneName(a.m), ns.zoneName(b.m)
    if za ~= zb then return za < zb end
    return a.name < b.name
  end)
  return out
end

-- Ice Threaded Arrow / Bullet: only the Alterac Valley supply officers sell them, so never the one to buy
local AV_ONLY = { [19316] = true, [19317] = true }

-- ammo no ordinary vendor sells: { "a"/"b", required level, how to get it }. Every arrow and bullet in the Forever
-- client's item table (wago.tools, product wowf), minus test, deprecated and monster items. Sources: warcraft.wiki.gg.
local OTHER = {
  [8067] = { "b", 5, "eng" }, [8068] = { "b", 15, "eng" }, [8069] = { "b", 30, "eng" },
  [10512] = { "b", 37, "eng" }, [10513] = { "b", 44, "eng" }, [15997] = { "b", 52, "eng" }, [274388] = { "b", 60, "eng300" },
  [10579] = { "a", 37, "eng" }, [18042] = { "a", 52, "shells" }, [274387] = { "a", 60, "eng300" },
}
A.other = OTHER

-- how to get an ammo, in words
function A.source(o)
  if o.hard then return L("Alterac Valley only") end
  if o.vendor then return L("vendor") end
  if o.src == "eng" then return L("Engineering or Auction House") end
  if o.src == "eng300" then return L("Engineering 300, new in Forever") end
  if o.src == "shells" then
    local mine = ns.faction()
    if mine == "A" then return L("trade Thorium Shells: Artilleryman Sheldonore, Ironforge") end
    if mine == "H" then return L("trade Thorium Shells: Bounty Hunter Kolark, Orgrimmar") end
    return L("trade Thorium Shells in Orgrimmar or Ironforge")
  end
  return L("crafted, loot or quest")
end

-- the whole picture: { kind, equipped = {id, count, dps}, options = { {id, dps, level, bags, vendor, usable}, ... }, best, next }
function A.state()
  local kind = A.kind()
  if not kind then return nil end
  local my = ns.level()
  local s = { kind = kind, options = {} }
  local eq, n, wrong = A.slot()
  if eq and wrong then
    s.wrong = { id = eq, count = n }; eq = nil      -- arrows left in a gun's slot do not fire: never "equipped", never listed
  elseif eq then
    s.equipped = { id = eq, count = n, dps = A.dps(eq) }
  end
  local bags = bagAmmo(kind)
  local seen = {}
  local function add(id, level, vendor, src)
    if seen[id] then return end
    seen[id] = true
    local _, _, minLevel = itemName(id)
    level = level or minLevel or 1
    s.options[#s.options + 1] = { id = id, level = level, dps = A.dps(id), bags = bags[id] or 0, vendor = vendor, usable = level <= my,
      hard = vendor and AV_ONLY[id] or nil, src = src }
  end
  for id, v in pairs(ns.vendorAmmo) do if v[1] == kind then add(id, v[2], true) end end
  for id, v in pairs(OTHER) do if v[1] == kind then add(id, v[2], false, v[3]) end end
  for id in pairs(bags) do add(id, nil, false) end
  if eq then add(eq, nil, false) end
  table.sort(s.options, function(a, b)
    if (a.dps or 0) ~= (b.dps or 0) then return (a.dps or 0) > (b.dps or 0) end
    return a.level > b.level
  end)
  -- the best you can use now: of what you own or can simply buy
  for _, o in ipairs(s.options) do
    if o.usable and ((o.vendor and not o.hard) or o.bags > 0 or (s.equipped and s.equipped.id == o.id)) then s.best = o; break end
  end
  -- the strongest you can use at all (crafted or traded too), when it beats the best you have or can buy
  for _, o in ipairs(s.options) do
    if o.usable and not o.hard then
      if o ~= s.best and o.dps and (not s.best or (s.best.dps and o.dps > s.best.dps)) then s.top = o end
      break
    end
  end
  -- the next vendor ammo you will unlock
  for _, o in ipairs(s.options) do
    if o.vendor and not o.hard and not o.usable and (not s.next or o.level < s.next.level) then s.next = o end
  end
  return s
end

-- extra damage per shot from switching, using your ranged weapon's speed
local function perShot(dpsGain)
  local speed = UnitRangedDamage and ns.num((UnitRangedDamage("player")))
  if speed and speed > 0 and dpsGain then return dpsGain * speed end
end

-- ---------------------------------------------------------------- reminders
-- low or missing ammo may say it again after 10 minutes; one better ammo is told once a session (and again on
-- a level up), so a hunter who keeps cheaper ammo on purpose is not told every 10 minutes
local lastAlert = {}
local function alert(key, title, line, icon, once)
  if not ns.db.ammoAlert or not ns.isHunter() then return end
  local now = GetTime()
  if lastAlert[key] and (once or now - lastAlert[key] < 600) then return end
  lastAlert[key] = now
  ns.toast(title, line); ns.toastIcon(icon)
end

function A.check(reason)
  local s = A.state()
  if not s then return end
  local eq, best = s.equipped, s.best
  if best and eq and best.id ~= eq.id and best.dps and eq.dps and best.dps > eq.dps then
    local name = itemName(best.id) or L("better ammo")
    local _, _, icon = itemInstant(best.id)
    local where = best.bags > 0 and L("It is in your bags: equip it.") or L("Vendors sell it: %s shows the nearest.", "/hf ammo")
    alert("better" .. best.id, L("Better ammo: %s", name), L("+%.1f damage per second. %s", best.dps - eq.dps, where), icon, true)
  elseif ns.care and ns.db.ammoLine then
    -- low or missing ammo is shown as a reminder line instead (Care.lua)
  elseif best and s.wrong then
    alert("wrong", L("Wrong ammo"), A.wrongText(s.kind) .. ". /hf ammo")
  elseif best and not eq then
    alert("none", L("No ammo equipped"), L("Your shots do less damage without it. %s", "/hf ammo"))
  elseif eq and eq.count < (ns.db.ammoLow or 200) and reason ~= "bag" then
    local _, _, icon = itemInstant(eq.id)
    alert("low", L("Low on ammo"), L("%d left. %s shows the nearest vendor.", eq.count, "/hf ammo"), icon)
  end
end

ns.on("HF_READY", function() if C_Timer then C_Timer.After(8, function() ns.try("ammo", A.check, "login") end) end end)
ns.on("PLAYER_LEVEL_UP", function() if C_Timer then C_Timer.After(2, function() lastAlert = {}; ns.try("ammo", A.check, "level") end) end end)
ns.on("PLAYER_REGEN_ENABLED", function() A.check("combat") end)
ns.on("PLAYER_EQUIPMENT_CHANGED", function() ns.refreshWindow() end)
ns.on("GET_ITEM_INFO_RECEIVED", function() if A.waiting then A.waiting = nil; ns.refreshWindow() end end)

-- ---------------------------------------------------------------- page
local function refresh(f)
  local s = A.state()
  for _, b in ipairs(f.vBtns) do b:Hide() end
  if not s then
    f.head:SetText(L("No bow, crossbow or gun equipped"))
    f.sub:SetText(L("Equip one and this page compares every arrow or bullet you can use."))
    f.list:SetItems({}, ""); f.vHead:SetText("")
    return
  end
  local eq = s.equipped
  local arrows = s.kind == "a"
  if s.wrong then
    f.head:SetText(U.col(U.RED, L("Wrong ammo: %s", itemName(s.wrong.id) or "...")))
  elseif eq then
    local name = itemName(eq.id) or "..."
    f.head:SetText(L("Equipped: %s  %s", name, U.col(eq.count < (ns.db.ammoLow or 200) and U.RED or U.TEXT, "x" .. eq.count)))
  else
    f.head:SetText(U.col(U.RED, arrows and L("No arrows equipped") or L("No bullets equipped")))
  end
  local lines = {}
  if s.wrong then
    lines[#lines + 1] = U.col(U.RED, A.wrongText(s.kind) .. ".")
      .. (s.best and "  " .. L("Buy %s from a vendor on the right.", itemName(s.best.id) or "?") or "")
  end
  if s.best and eq and s.best.id ~= eq.id and s.best.dps and eq.dps and s.best.dps > eq.dps then
    local gain = s.best.dps - eq.dps
    local shot = perShot(gain)
    lines[#lines + 1] = U.col(U.GOLD, L("Upgrade: %s, +%.1f damage per second%s.", itemName(s.best.id) or "?", gain,
      shot and " " .. L("(about +%.1f per shot)", shot) or ""))
      .. (s.best.bags > 0 and U.col(U.GREEN, "  " .. L("You have %d in your bags.", s.best.bags)) or "  " .. L("Buy it from a vendor on the right."))
  elseif s.best and eq and s.best.id == eq.id and eq.count > 0 then
    lines[#lines + 1] = U.col(U.GREEN, arrows and L("You are using the best arrows you can buy or have at level %d.", ns.level())
      or L("You are using the best bullets you can buy or have at level %d.", ns.level()))
  elseif s.best and eq and s.best.id == eq.id then
    lines[#lines + 1] = U.col(U.RED, L("You have none left: buy more from a vendor on the right."))
  end
  if s.top then
    lines[#lines + 1] = U.col(U.GOLD, L("Stronger: %s, %.1f damage per second (%s).", itemName(s.top.id) or "?", s.top.dps, A.source(s.top)))
  end
  if s.next then lines[#lines + 1] = U.col(U.DIM, L("Next: %s at level %d.", itemName(s.next.id) or L("better ammo"), s.next.level)) end
  f.sub:SetText(table.concat(lines, "\n"))
  for _, o in ipairs(s.options) do if not itemName(o.id) or not o.dps then A.waiting = true end end
  f.state = s
  f.list:SetItems(s.options, "", true)
  -- vendors for the best buyable ammo
  -- a pick from another weapon's list (you switched bow and gun) is forgotten
  local picked
  if f.pick then
    for _, o in ipairs(s.options) do if o.id == f.pick then picked = o end end
    if not picked then f.pick = nil end
  end
  -- a picked ammo no vendor sells: say how to get it
  if picked and not picked.vendor then
    local pName = itemName(picked.id)
    f.vHead:SetText(pName and L("How to get %s", pName) or L("How to get it"))
    local b = f.vBtns[1]
    b:SetLabel(A.source(picked)); b.tip = nil; b:SetScript("OnClick", nil); b:Show()
    return
  end
  local target = f.pick
  if not target then
    for _, o in ipairs(s.options) do if o.vendor and o.usable and not o.hard then target = o.id; break end end
  end
  local tName = target and itemName(target)
  f.vHead:SetText(target and (tName and L("Who sells %s", tName) or L("Who sells it")) or "")
  local vendors = target and A.vendors(target) or {}
  for i = 1, math.min(#vendors, f.maxV) do
    local v, b = vendors[i], f.vBtns[i]
    b:SetLabel(("%s  %s%s"):format(v.name, U.col(U.DIM, ns.zoneName(v.m)), v.d < 1e9 and U.col(U.GREEN, "  " .. L("this zone")) or ""))
    b.tip = L("%s, %s %.1f, %.1f. %s Click for an arrow.", v.name, ns.zoneName(v.m), v.x, v.y, v.seen and L("Seen in Forever.") or L("Classic data."))
    b:SetScript("OnClick", function() ns.waypoint(v.m, v.x, v.y, v.name) end)
    b:Show()
  end
  if target and #vendors == 0 then f.vHead:SetText(tName and L("No vendor known for %s", tName) or L("No vendor known for it")) end
end

ns.addPage("ammo", N("Ammo"), function(f)
  f.pick = nil
  f.head = U.text(f, 16, U.GOLD); f.head:SetPoint("TOPLEFT", 0, -4)
  f.sub = U.text(f, 12); f.sub:SetPoint("TOPLEFT", 0, -32); f.sub:SetWidth(f.W); f.sub:SetSpacing(4)
  local lh = U.text(f, 12, U.GOLD); lh:SetPoint("TOPLEFT", 0, -86); lh:SetText(L("Every ammo for your weapon, best first"))
  f.list = U.list(f, 480, f.H - 108, 42, function(row)
    row.icon = row:CreateTexture(nil, "ARTWORK"); row.icon:SetSize(30, 30); row.icon:SetPoint("LEFT", 6, 0)
    row.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    row.name = U.text(row, 13); row.name:SetPoint("TOPLEFT", 48, -6); row.name:SetWidth(300); row.name:SetWordWrap(false)
    row.note = U.text(row, 11, U.DIM); row.note:SetPoint("TOPLEFT", 48, -24); row.note:SetWidth(310); row.note:SetWordWrap(false)
    row.dps = U.text(row, 13, U.GOLD); row.dps:SetPoint("RIGHT", -12, 0); row.dps:SetJustifyH("RIGHT")
    row.onEnter = function(r)
      if not r.item then return end
      GameTooltip:SetOwner(r, "ANCHOR_RIGHT")
      local ok = pcall(GameTooltip.SetItemByID, GameTooltip, r.item.id)
      if ok then GameTooltip:Show() end
    end
    row:SetScript("OnClick", function(r) if r.item then f.pick = r.item.id; refresh(f) end end)
  end, function(row, o)
    local s = f.state
    local name = itemName(o.id) or L("Loading...")
    local _, _, icon = itemInstant(o.id)
    row.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
    local isEq = s.equipped and s.equipped.id == o.id
    row.name:SetText(name)
    local c = (not o.usable) and U.RED or (s.best and s.best.id == o.id) and U.GREEN or U.TEXT
    row.name:SetTextColor(c[1], c[2], c[3])
    local bits = {}
    bits[#bits + 1] = L("level %d", o.level)
    if isEq then bits[#bits + 1] = U.col(U.GREEN, L("equipped")) end
    if o.bags > 0 then bits[#bits + 1] = L("%d in bags", o.bags) end
    bits[#bits + 1] = A.source(o)
    row.note:SetText(table.concat(bits, U.col(U.DIM, "  |  "))); U.fit(row.note, 310)
    local d = o.dps and ("%.1f"):format(o.dps) or "?"
    if o.dps and s.equipped and s.equipped.dps and not isEq then
      local g = o.dps - s.equipped.dps
      d = d .. U.col(g > 0 and U.GREEN or U.RED, ("  %+.1f"):format(g))
    end
    row.dps:SetText(d)
    if f.pick == o.id then row.sel:Show() else row.sel:Hide() end
  end)
  f.list:SetPoint("TOPLEFT", 0, -106)
  local dh = U.text(f, 10, U.DIM); dh:SetPoint("BOTTOMRIGHT", f.list, "TOPRIGHT", -8, 4); dh:SetText(L("damage per second"))

  f.vHead = U.text(f, 12, U.GOLD); f.vHead:SetPoint("TOPLEFT", 496, -86)
  f.vBtns = {}
  f.maxV = math.floor((f.H - 108) / 30)
  for i = 1, f.maxV do
    local b = U.button(f, "", f.W - 496, 26)
    b.label:ClearAllPoints(); b.label:SetPoint("LEFT", 10, 0); b.label:SetWidth(f.W - 518); b.label:SetWordWrap(false)
    b:SetPoint("TOPLEFT", 496, -106 - (i - 1) * 30)
    b:Hide()
    f.vBtns[i] = b
  end
end, refresh)
end)
