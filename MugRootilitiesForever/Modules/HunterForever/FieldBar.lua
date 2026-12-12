-- MRF integration, modified 2026-12-12. See CREDITS.md and module notices.
local _, M = ...
M.file("bar", function(...)
-- Local Hunter Forever extension, 2026-12-12. GPL-3.0-only.
-- Reuse the host's event dispatcher, HUD anchors, ammo checks and range model.
local _, ns = ...
local H, W, A = ns.hud, ns.weave, ns.ammo
local key = "fieldBarPoint"
ns.defaults[key] = { "CENTER", "CENTER", 0, -212 }
ns.defaults.fieldBarMode = "on"
local bar, label, stock, zone, timer
local modes = { on = true, off = true, ammo = true, range = true }
local zones = { melee = "Melee", dead = "Dead zone", spot = "Close range",
                range = "In range", far = "Out of range" }

-- Use the actual inventory texture, including unusual ammo and specialty bags.
local function icon(slot, id)
  local texture
  if GetInventoryItemTexture then
    local ok, result = pcall(GetInventoryItemTexture, "player", slot)
    if ok then texture = ns.num(result) or ns.str(result) end
  end
  if not texture and id and C_Item and C_Item.GetItemIconByID then
    local ok, result = pcall(C_Item.GetItemIconByID, id)
    if ok then texture = ns.num(result) or ns.str(result) end
  end
  if not texture or texture == 0 or texture == "" then return "" end
  return "|T"..texture..":18:18:0:0|t "
end

local function freeSlots(kind)
  local bags = C_Container
  if not bags or not bags.GetContainerNumFreeSlots then return end
  local icons, total = "", nil
  local mask = kind == "a" and 1 or 2
  for bag = 1, 4 do
    local ok, slots, family = pcall(bags.GetContainerNumFreeSlots, bag)
    if ok and ns.num(slots) then
      local inv = 19 + bag
      if bags.ContainerIDToInventoryID then
        local found, slot = pcall(bags.ContainerIDToInventoryID,bag)
        if found then inv = ns.num(slot) or inv end
      end
      local bagID = ns.num(GetInventoryItemID("player", inv))
      local flags = ns.num(family) or 0
      local match = math.floor(flags / mask) % 2 == 1
      -- Some clients return zero for a specialty bag. Verify the item class
      -- before interpreting subclass 2/3, which other bags can also use.
      if flags == 0 and bagID and C_Item and C_Item.GetItemInfoInstant then
        local found, _, _, _, _, _, class, sub = pcall(C_Item.GetItemInfoInstant, bagID)
        match = found and ns.num(class) == 11 and ns.num(sub) == mask + 1
      end
      if match then
        total = (total or 0) + slots
        icons = icons .. icon(inv, bagID)
      end
    end
  end
  return total, icons
end

local function inventory()
  local kind = A.kind()
  if not kind then return end
  local id, count, wrong = A.slot()
  local name = kind == "a" and "Arrows" or "Bullets"
  local free, bags = freeSlots(kind)
  local suffix = free and ("   " .. bags .. free .. " free slots") or ""
  if wrong then return icon(0,id) .. "|cffff895bWrong ammo|r" .. suffix end
  if not id then return "|cffff895bNo ammo equipped|r" .. suffix end
  local color = count <= (ns.num(ns.db.ammoLow) or 200) and "|cffff895b" or "|cff9ae4bf"
  return icon(0,id) .. name .. "  " .. color .. count .. "|r" .. suffix
end

local function place()
  bar:ClearAllPoints()
  bar:SetPoint(H.point(key))
end

local function paint()
  local text = stock or ""
  if zone then text = text .. (stock and "   /   " or "") .. zones[zone] end
  if H.demo() then text = "|TInterface\\Icons\\INV_Ammo_Arrow_02:18|t Arrows  420   |TInterface\\Icons\\INV_Misc_Quiver_01:18|t 6 free slots   /   In range" end
  label:SetText(text)
  if label.GetStringWidth then
    local width = ns.num(label:GetStringWidth())
    if width then bar:SetWidth(math.max(316,width+26)) end
  end
  M.hudShow(bar,text ~= "")
end

local function stop()
  if timer then timer:Cancel(); timer = nil end
  zone = nil
end

local function sample()
  if not W.liveTarget() then stop(); paint(); return end
  local r = W.read()
  local nextZone = W.zone(r, zone, false)
  -- Suppress speculative near/far guesses when the client hides range probes.
  if not r.shoot and not r.clip and not r.i7 and r.i10 == nil and r.i20 == nil then
    nextZone = nil
  end
  if nextZone ~= zone then zone = nextZone; paint() end
end

local function target()
  stop()
  paint()
  local mode = ns.db.fieldBarMode
  if (mode == "on" or mode == "range") and W.liveTarget() then
    -- Range queries must run outside the target-change click.
    timer = C_Timer.NewTicker(0.25, function()
      if not ns.try("field bar", sample) then stop(); paint() end
    end)
  end
end

local function updateStock()
  local mode = ns.db.fieldBarMode
  stock = (mode == "on" or mode == "ammo") and inventory() or nil
  paint()
end

ns.on("HF_READY", function()
  if not ns.isHunter() then
    ns.fieldBar = function() ns.say("The field bar is available on hunters only.") end
    return
  end
  if bar then return end
  bar = CreateFrame("Frame", nil, UIParent)
  bar:SetSize(316, 26)
  MRFCharacter.ammoPosition=MRFCharacter.ammoPosition or {}
  local widget=M.widget(bar,"ammo","Hunter field bar",MRFCharacter.ammoPosition,0,-212)
  if widget then
    local original=place
    place=function()
      if widget.saved.x then widget.place() else original() end
    end
    widget.resetPlace=original
  end
  bar:SetClampedToScreen(true)
  local bg = bar:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(0.04, 0.05, 0.07, 0.8)
  label = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  label:SetPoint("CENTER")
  H.add({ key = key, label = "Field bar", w = 316, h = 26, place = place, refresh = paint })
  place()
  ns.fieldBar = function(arg)
    if modes[arg] then
      ns.db.fieldBarMode = arg
      updateStock()
      target()
    end
    ns.say("Field bar: " .. ns.db.fieldBarMode .. "   /hf bar on | ammo | range | off   /hf move")
  end
  ns.on("BAG_UPDATE_DELAYED", updateStock)
  ns.on("PLAYER_EQUIPMENT_CHANGED", updateStock)
  ns.on("ITEM_DATA_LOAD_RESULT", function(id)
    if ns.num(id) and id == ns.num(GetInventoryItemID("player",0)) then updateStock() end
  end)
  ns.on("UNIT_INVENTORY_CHANGED", function(unit) if unit == "player" then updateStock() end end)
  ns.on("PLAYER_TARGET_CHANGED", target)
  ns.on("PLAYER_ENTERING_WORLD", function() updateStock(); target() end)
  ns.on("PLAYER_LEAVING_WORLD", stop)
  updateStock()
  target()
end)
end)
