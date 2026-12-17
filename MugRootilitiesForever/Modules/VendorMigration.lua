local _,M=...
local R=M.read
local flags={"debug","showFullStack","holdShiftForMore","highlightCheapest","reportFull","autoRestack"}

function M.auctionDBVendorTooltip(id)
  local addon=AuctionDB
  if not (M.loaded("AuctionDB") and addon and addon.db and addon.db.tooltip) then return end
  local value=R(addon.SellablePrice,addon,id)
  return type(value)=="number" and value>0
end

function M.importVendorSettings()
  if not M.loaded("BetterVendorPrice") or type(betterVendorPriceSaved)~="table" then return false end
  local source=betterVendorPriceSaved
  local target={settings={},keep={}}
  for _,key in ipairs(flags) do
    local value=type(source.settings)=="table" and source.settings[key]
    if type(value)=="boolean" and type(source.settings)=="table" then target.settings[key]=value end
  end
  if type(source.keep)=="table" then
    for id,keep in pairs(source.keep) do
      if type(id)=="number" and id>0 and id%1==0 and keep==true then target.keep[id]=true end
    end
  end
  MRFAccount.vendorFull=target
  return true
end

function M.stageVendorMigration()
  if R(InCombatLockdown) or not M.importVendorSettings() then return false end
  MRFCharacter.enabled.vendorfull=true
  M.say("Vendor replacement staged. Disable standalone BetterVendorPrice on this character, then reload to test it.")
  return true
end

M.file("vendorfull",function(_,vendor)
  vendor:Fire("MRF_INIT")
  M.actions.vendorfull=function()
    if vendor.category and Settings and Settings.OpenToCategory then Settings.OpenToCategory(vendor.category:GetID())
    else vendor:Help() end
  end
end)
