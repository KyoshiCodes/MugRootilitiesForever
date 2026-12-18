-- Mug Rootilities Forever. GPL-3.0-only.
local addon, M = ...
M.logo=[[Interface\AddOns\MugRootilitiesForever\Media\MRF]]
M.list, M.byID, M.active, M.blocked = {}, {}, {}, {}
M.hunter = {}
M.vendorfull = {}
M.goals = {recipes={},history=function() return {} end}
local _,class = UnitClass("player")
local function module(id,title,origin,description,icon,default,parent,external,action)
  local row = {id=id,title=title,origin=origin,description=description,icon="Interface\\Icons\\"..icon,
    default=default,parent=parent,external=external,action=action,files={}}
  M.list[#M.list+1]=row
  M.byID[id]=row
end
module("hunter","MRF Hunter","Based on Hunter Forever by Memarised","Pet care, bestiary, timers, threat and weaving.  /hf",
  "Ability_Hunter_BeastCall",class=="HUNTER",nil,"HunterForever","Open")
module("bar","Hunter Field Bar","MRF","Equipped ammo, quiver space and range.  /hf bar on",
  "INV_Misc_Quiver_01",true,"hunter",nil,"Preview")
module("goals","Fieldbook","MRF","Inventory goals, gear hunts and watched quests.",
  "INV_Misc_Book_09",true,nil,"Fieldbook","Open")
module("recipes","Recipe Planner","OneForAll data","2,191 recipes and ingredient totals.  /fieldbook find",
  "INV_Scroll_03",true,"goals",nil,"Browse")
module("journal","Loot Journal","MRF","Local sightings and TomTom pins. Recording starts off.",
  "INV_Misc_Map_01",true,"goals",nil,"Open")
module("vendorfull","Better Vendor Tools","BetterVendorPrice by MooreaTV","Vendor tooltip prices, keep list, bag warnings and restacking. /bvp",
  "INV_Misc_Coin_01",false,nil,"BetterVendorPrice","Open")
module("vendor","Vendor Lens","MRF","Vendor prices per item and full stack in item tooltips.",
  "INV_Misc_Coin_01",false,nil,"BetterVendorPrice")
module("coords","Trail Coordinates","MRF","Movable zone and position. Shift-drag to move.",
  "INV_Misc_Spyglass_03",false,nil,nil,"Center")
module("class","Class Companion","MRF","Class and activity checklists, readiness and tools.",
  "INV_Misc_Book_11",true,nil,nil,"Open")
module("travel","Guide & Travel","MRF","OpenXP progress, saved itineraries and Shortest Path routes.",
  "INV_Misc_Map_01",true,nil,nil,"Open")
module("style","Appearance","MRF","ElvUI palette, custom accent and window scale.",
  "INV_Misc_Brush_01",true,nil,nil,"Style")
module("guild","Guild Discord","MRF","Offline snapshot, Discord links and event notes.",
  "INV_Letter_15",false,nil,nil,"Open")

module("hud","Field Dock","MRF","XP, bags, gear and pinned goals. Shift-drag to move.",
  "INV_Misc_PocketWatch_01",true,nil,nil,"Toggle")
module("bars","ElvUI Layout","MRF","Preview and restore a compact utility and pet row.",
  "INV_Misc_Gear_01",true,nil,nil,"Preview")

module("quests","Quest Desk","MRF","Zone filters, objective pins, routes and session XP.",
  "INV_Misc_Note_01",true,nil,nil,"Open")

module("plan","Class Planner","MRF","Talent targets, gear review, pet care and leveling.",
  "INV_Misc_Book_11",true,"class",nil,"Open")
module("transit","Transit Board","OneForAll / Tripview","Live departures and an optional nearby dock strip.",
  "INV_Misc_PocketWatch_01",true,nil,nil,"Open")
module("pvp","PvP Watch","MRF","Local encounters, threats and personal rivals.",
  "Ability_DualWield",true,nil,nil,"Open")
module("meter","Session Meter","MRF","Start a run, track receipts, compare saved sessions.",
  "INV_Misc_Coin_01",true,nil,nil,"Open")

module("home","Dashboard","MRF","Character overview, favorite tools and shortcuts. /mrf home",
  "INV_Misc_Book_11",true,nil,nil,"Open")
module("alerts","HUD Alerts","MRF","Personal thresholds and a movable warning strip. /mrf alerts",
  "INV_Misc_PocketWatch_01",true,nil,nil,"Open")

module("editor","HUD Editor","MRF","Move, resize and filter MRF widgets. /mrf editor",
  "INV_Misc_Gear_01",true,nil,nil,"Open")

module("pack","Bag Desk","MRF","Search carried items, review vendor value and stack space, and track supply targets.",
  "INV_Misc_Bag_10",true,nil,nil,"Open")

module("receipt","Loot Receipt","MRF","Recent pickups and Bag Desk goal progress. Optional collapsible HUD. /mrf receipt",
  "INV_Misc_Bag_10",true,nil,nil,"Open")

module("music","Music library","MRF","YouTube bookmarks and links for the external player. /mrf music",
  "INV_Misc_Book_09",true,nil,nil,"Open")
module("recruit","Guild Recruiting","MRF","Target nearby guildless players and invite them individually. /mrf recruit",
  "INV_Misc_GroupLooking",false,nil,nil,"Open")
module("trade","Mug Trade Desk","MRF","Item sale advice, disenchant estimates, crafting shortcuts, and trade ledger. /mrf trade desk",
  "INV_Misc_Coin_01",true,nil,nil,"Open")

function M.file(id,fn)
  local files=M.byID[id].files
  files[#files+1]=fn
end
function M.say(message)
  print("|cffffc577MRF|r  "..message)
end
function M.loaded(name)
  local check = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
  return check and check(name)
end
function M.reason(row)
  if row.external and M.loaded(row.external) then return row.external.." is already loaded" end
  if (row.id=="bar" or row.id=="hunter") and class~="HUNTER" then return "Hunters only" end
end
function M.run()
  M.loadTimes={}
  for _,row in ipairs(M.list) do
    local id = row.id
    local reason = M.reason(row)
    if id=="vendor" and M.active.vendorfull then reason="Better Vendor Tools supplies these tooltips" end
    if row.parent and not M.active[row.parent] then reason="Needs "..M.byID[row.parent].title end
    M.blocked[id]=reason
    if MRFCharacter.enabled[id] and not reason then
      local ns = M[row.parent or id] or M
      local started=M.read(debugprofilestop)
      local ok,err=pcall(function()
        for _,fn in ipairs(row.files) do fn(addon,ns) end
      end)
      if started then M.loadTimes[id]=(M.read(debugprofilestop) or started)-started end
      if ok then M.active[id]=true else
        M.blocked[id]="Load error"
        M.say(row.title.." • "..tostring(err))
      end
    end
    row.files=nil -- release unused module factories, including disabled catalogs
  end
  local F = M.goals
  F.hasRecipes, F.hasJournal = M.active.recipes, M.active.journal
  if M.active.hunter then M.hunter.fire("HF_CONFIG",addon) end
  if M.active.goals then F.start() end
end
function M.action(id)
  if not M.active[id] then return end
  if id=="hunter" then M.hunter.toggleWindow()
  elseif id=="bar" then M.hunter.hud.preview()
  elseif id=="goals" then M.goals.open()
  elseif id=="recipes" then M.goals.query=""; M.goals.open("Recipes")
  elseif id=="journal" then M.goals.open("Sightings")
  elseif id=="coords" then M.centerCoords()
  elseif M.actions[id] then M.actions[id]() end
end
