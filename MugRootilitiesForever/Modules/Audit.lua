local _,M=...
-- Compare live addon presence with actual module state. No enable/disable calls.
local checks={
  {
    {"HunterForever","hunter","Standalone and embedded hunter tools share /hf. Choose one."},
    {"HunterAmmoForever","bar","Compare the field bar. Keep external auto-buy or broker features if needed."},
    {"HunterGod","hunter","Check vendor maps, timers and pet reminders before dropping either overlay."},
    {"SentinelHunterTools","hunter","Group alerts and targeting tools go beyond MRF pet care."},
    {"Fieldbook","goals","Choose one Fieldbook owner to avoid conflicting commands."},
    {"BetterVendorPrice","vendor","Vendor Lens covers price lines. Keep external restacking and bag advice if used."},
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
    {"TomTom","journal","Optional waypoint functionality for recorded sightings."}
  },{
    {"Overlord","pvp","Guild and faction war fronts remain external."},
    {"HeadHunter","pvp","Shared bounties remain external. MRF stores personal rivals."},
    {"Capping","pvp","Objective and battlefield timers remain external."},
    {"Details","meter","Combat meters serve a different purpose from farming statistics."},
    {"DBM-Core","plan","Check actual encounter coverage before disabling boss modules."},
    {"BigWigs","plan","LittleWigs requires BigWigs. Check duplicate alerts per encounter."},
    {"LittleWigs_Forever","plan","Keep for its Blackrock Spire warmup bar if needed."}
  }
}
M.auditChecks=checks
local view
local function build(v)
  local rows,n={},0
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
    view=M.sheet("Audit","MRF   /   Addon audit",{"Overlap","Providers","Complementary"},build)
    M.btn(view.frame,284,489,161,"Update Watch",function() view.frame:Hide(); M.updatesOpen() end)
    M.btn(view.frame,454,489,135,"Refresh",view.refresh)
  end
  view.open(1)
end
