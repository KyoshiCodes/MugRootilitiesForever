local _,M=...
-- Compare live addon presence with actual module state. No enable/disable calls.
local checks={
  {
    {"Altoholic","home","Compare alt levels, bag stock, professions and gold. Keep for mail, banks and guild coverage."},
    {"HunterForever","hunter","Standalone and embedded hunter tools share /hf. Choose one."},
    {"HunterAmmoForever","bar","Compare the field bar. Keep external auto-buy or broker features if needed."},
    {"HunterGod","hunter","Check vendor maps, timers and pet reminders before dropping either overlay."},
    {"SentinelHunterTools","hunter","Group alerts and targeting tools go beyond MRF pet care."},
    {"Fieldbook","goals","Choose one Fieldbook owner to avoid conflicting commands."},
    {"BetterVendorPrice","vendor","Vendor Lens covers price lines. Bag Desk adds slot and vendor review. Keep external restacking and native bag highlighting if used."},
    {"Narcissus_BagFilter","pack","Bag Desk searches carried items. Keep Narcissus for native bag and merchant filters."},
    {"GatheringTracker","meter","MRF measures personal runs. Keep this for shared gathering sessions."},
    {"OneForAll","transit","Compare dock timers. Disable only the duplicated popup if both appear."},
    {"QuestieTrace",nil,"Optional Questie data collection. Keep if contributing traces."},
    {"AuctionDB","meter","MRF snapshots use Auctionator. Keep separate scans, graphs and sale warnings if used."}
  },{
    {"Auctionator","meter","Cached prices for economy, farm rankings and item goals."},
    {"QuestieDB","meter","Possible drop sources and the optional reverse index."},
    {"GearQuestForever","plan","Tracked hunts, gear scoring and source instructions."},
    {"ShortestPathForever","travel","Directions for recorded stops and travel requests."},
    {"OpenXP","travel","Leveling guide content and active step."},
    {"ElvUI","style","Optional palette, fonts and action bar layout integration."},
    {"ElvUI_MerathilisUI","style","Optional panel texture and external interface customization."},
    {"TomTom","journal","Optional waypoint functionality for recorded sightings."},
    {"LFGForever","plan","Dungeon Prep opens the group finder. Group and raid actions stay in LFG Forever."},
    {"ForeverDungeonJournal","plan","Dungeon Prep opens the journal, current tracker and saved dungeon runs."}
  },{
    {"DataStore","home","Keep for Altoholic and dependent modules. MRF snapshots have separate storage."},
    {"Overlord","pvp","Guild and faction war fronts remain external."},
    {"HeadHunter","pvp","Shared bounties remain external. MRF stores personal rivals."},
    {"Capping","pvp","MRF Objectives reads visible client scores and progress. Keep Capping for map-specific objective timers."},
    {"Details","pvp","MRF can review personal damage and healing from visible Details segments. Keep Details for collection, live meters and breakdowns."},
    {"DBM-Core","plan","Check actual encounter coverage before disabling boss modules."},
    {"BigWigs","plan","LittleWigs requires BigWigs. Check duplicate alerts per encounter."},
    {"LittleWigs_Forever","plan","Keep for its Blackrock Spire warmup bar if needed."}
  }
}
M.auditChecks=checks
local view
local function build(v)
  local rows,n={},0
  if v.tab==4 then
    local pairsToCheck={
      {"HunterForever","hunter","Pet care, bestiary, reminders and /hf","Verify each hunter and custom settings. Never run both copies."},
      {"Fieldbook","goals","Shopping, recipes and local loot journal","Check plans and journal migration. Confirm the Recipes and Journal switches."},
      {"HunterAmmoForever","bar","Ammo, bag icon and slots","Keep the standalone addon if using auto-buy or broker display."},
      {"BetterVendorPrice","pack","Vendor review, Keep markers and partial-stack estimates","Keep for native highlighting and automatic restacking."},
      {"Narcissus_BagFilter","pack","Search by name, category and item ID","Keep for native bag and contextual filters."},
      {"GatheringTracker","meter","Solo sessions, exports and historic routes","Keep for shared gathering sessions."},
      {"HeadHunter","pvp","Rivals, observed abilities and personal results","Keep for shared bounties."},
      {"Altoholic","home","Manual alt snapshots and bag counts","Keep bank, guild, mail and calendar views. Keep DataStore while used by other addons."},
      {"Overlord","pvp","Local repeat threats and combat trends","Keep for shared faction and guild war tracking."},
      {"GearQuestForever","plan","Wishlist and bag ranking","Keep as provider of tracked gear sources and dungeon instructions."},
      {"OneForAll","transit","Transport timing, recipe data and talent references","Keep other OneForAll features. Compare individual popups."}
    }
    for i,a in ipairs(pairsToCheck) do
      local id=a[2]
      local m=M.byID[id]
      local state=M.active[id] and "On" or M.blocked[id] or "Off"
      local ext=M.loaded(a[1]) and "Loaded" or "Not loaded"
      rows[i]={a[1].." ("..ext..")    /    "..m.title.." ("..state..")",a[3],nil,a[4].."    •    "..(i<=2 and "Optional desktop parking after verification." or "Manual comparison only.")}
    end
    return rows,"Standalone    /    MRF    •    Hover for differences","Read only. Desktop parking affects every character. Verify all affected characters first."
  end
  for _,a in ipairs(checks[v.tab]) do
    local loaded=M.loaded(a[1])
    if loaded then n=n+1 end
    local id=a[2]
    local status=loaded and "|cff9ad873Loaded|r" or "Not loaded"
    local m=id and M.byID[id]
    local info=m and ("    •    "..m.title.."    "..(M.active[id] and "On" or M.blocked[id] or "Off")) or ""
    rows[#rows+1]={a[1].."    "..status..info,a[3],nil,a[3]..info}
  end
  return rows,n.." loaded among "..#rows.." checks on this tab    •    Read only","Not loaded can mean disabled, missing or waiting for demand. Refresh after loading a tool."
end
function M.auditOpen()
  if not view then
    view=M.sheet("Audit","MRF   /   Addon audit",{"Overlap","Providers","Complementary","Compare"},build)
    M.btn(view.frame,284,489,161,"Update Watch",function() view.frame:Hide(); M.updatesOpen() end)
    M.btn(view.frame,454,489,135,"Refresh",view.refresh)
  end
  view.open(1)
end
