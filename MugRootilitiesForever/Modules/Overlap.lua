local _,M=...
local R=M.read

local function configured(value,on,off)
  if value==on then return true end
  if value==off then return false end
end

local function elvProfile()
  local engine=type(ElvUI)=="table" and ElvUI[1]
  return engine and engine.db
end

local function elvRepair()
  local db=elvProfile()
  local mode=db and db.general and db.general.autoRepair
  if mode=="NONE" then return false end
  if mode=="PLAYER" or mode=="GUILD" then return true end
end

local function merathilisJunk()
  local engine=type(ElvUI_MerathilisUI)=="table" and ElvUI_MerathilisUI[1]
  local module=engine and R(engine.GetModule,engine,"MER_BagCategories",true)
  if not module then return end
  local active=R(module.IsCategorizedBagsActive,module)
  local enabled=R(module.IsJunkMarkerEnabled,module)
  if active==false or enabled==false then return false end
  local marker=module.db and module.db.junkMarker
  if active==true and enabled==true and marker and type(marker.autoSell)=="boolean" then return marker.autoSell end
end

local function flag(tableName,key,subtable)
  return function()
    local db=_G[tableName]
    if type(db)~="table" then return end
    if subtable then db=db[subtable] end
    if type(db)=="table" and type(db[key])=="boolean" then return db[key] end
  end
end

local function auctionator(key)
  return function()
    local cfg=Auctionator and Auctionator.Config
    return cfg and R(cfg.Get,key)
  end
end

local function ahdb()
  return AuctionDB and AuctionDB.db and AuctionDB.db.tooltip
end

local function mrf(id)
  return {"MRF",function() return M.active[id]==true end,M.byID[id].title}
end

local function mrfPrice()
  if (M.active.vendor or M.active.vendorfull) and MRFCharacter.priceDisplay=="shift" then return "Shift only" end
  return (M.active.vendor or M.active.vendorfull) and MRFCharacter.priceDisplay~="off" or false
end

local groups={
  {"Vendor tooltip prices","Keep one unit-price line and use Shift for optional MRF prices.",{
    {"Auctionator",auctionator("vendor_tooltips"),"Tooltip settings → Vendor price"},
    {"AuctionDB",ahdb,"/ahdb tooltip controls both vendor and auction lines"},
    {"TradeSkillMaster",nil,"Settings → Tooltip Settings → Vendor sell price"},
    {"Mastercraft",nil,"Settings → Item tooltips → Loot advice"},
    {"BetterVendorPrice",nil,"/bvp config"}, {"MRF",mrfPrice,"Price display in this panel"},
  }},
  {"Auction tooltip prices","Pick a routine tooltip. Keep search, scans and pricing history where used.",{
    {"Auctionator",auctionator("auction_tooltips"),"Tooltip settings → Auction price"},
    {"AuctionDB",ahdb,"/ahdb tooltip controls both auction and vendor lines"},
    {"TradeSkillMaster",nil,"Settings → Tooltip Settings"},
    {"Mastercraft",flag("MastercraftDB","tipPrice","settings"),"Settings → Item tooltips → Auction house price"},
  }},
  {"Automatic repair","Pick one owner and confirm its personal or guild funding.",{
    {"ElvUI",elvRepair,"General → Auto Repair"},
    {"Leatrix_Plus",function() return configured(LeaPlusDB and LeaPlusDB.AutoRepairGear,"On","Off") end,"Automation → Repair automatically"},
    {"Scrap",flag("Scrap_Sets","repair"),"Scrap → Auto repair"},
    {"OneForAll",flag("OneForAllDB","autoRepair","qol"),"Quality of life → Auto repair"},
    {"Mastercraft",flag("MastercraftDB","autoRepair","settings"),"Settings → General → Auto repair"},
  }},
  {"Automatic junk sales","Compare grey items, custom junk and exceptions before choosing one owner.",{
    {"ElvUI_MerathilisUI",merathilisJunk,"Bags → Junk Marker → Auto Sell"},
    {"Leatrix_Plus",function() return configured(LeaPlusDB and LeaPlusDB.AutoSellJunk,"On","Off") end,"Automation → Sell junk automatically"},
    {"Scrap",flag("Scrap_Sets","sell"),"Scrap → Auto sell"},
    {"OneForAll",flag("OneForAllDB","sellJunk","qol"),"Quality of life → Sell junk"},
    {"Mastercraft",flag("MastercraftDB","autoJunk","settings"),"Settings → General → Sell junk"},
  }},
  {"Route cues","Keep one primary direction. Compare guide, travel and transit destinations.",{
    {"TomTom",nil,"Crazy Arrow"}, {"Journey",nil,"Navigation options"},
    {"OpenXP_Nav",nil,"Guide navigation"}, {"ShortestPathForever",nil,"Route guidance"},
    {"OneForAll",nil,"Transit and destination tools"},
    {"MRF",function()
      local nav=MRFCharacter.localNavigation
      return M.active.travel==true and nav and nav.show==true and nav.target~=nil or false
    end,"Native waypoint HUD"},
  }},
  {"Quest and reward trackers","Keep your main quest tracker and open reward or guide details as needed.",{
    {"Questie",nil,"Tracker and quest icons"}, {"GearQuestForever",nil,"GearQuest Tracker"},
    {"OpenXP",nil,"Guide steps"}, {"Journey",nil,"World quest tracking"},
    {"OneForAll",nil,"Quest tools"}, mrf("quests"),
  }},
  {"Quest item reminders","Choose where quest item reminders appear and cross-check repeated icons.",{
    {"Questie",nil,"Quest item buttons"}, {"ElvUI_MerathilisUI",nil,"Quest item or item bar"},
    {"ElvUI_WindTools",nil,"Quest item or extra item bar"}, {"OneForAll",nil,"Quest item tools"},
  }},
  {"Loot and pickup notices","Compare personal loot, other notifications, and pickup chat.",{
    {"ls_Toasts",nil,"Loot category in toast settings"}, {"OneForAll",nil,"Loot tools"}, mrf("receipt"),
  }},
  {"Combat and PvP results","Compare meter display, targeting, and PvP outcomes separately.",{
    {"Details",nil,"Damage meter and match segments"}, {"Overlord",nil,"PvP tracking and campaigns"},
    {"HeadHunter",nil,"PvP and nemesis reports"}, mrf("pvp"),
  }},
  {"Cooldown and aura alerts","Keep intentional warnings for distinct abilities or mechanics.",{
    {"TellMeWhen",nil,"Active icon and group rules"}, {"ElvUI",nil,"Aura and cooldown indicators"},
    {"ElvUI_WindTools",nil,"Combat reminders"}, mrf("alerts"),
  }},
  {"Encounter alerts","Compare coverage and active warning channels by instance.",{
    {"BigWigs",nil,"Boss and affix warning channels"}, {"LittleWigs",nil,"Dungeon modules"},
    {"DBM-Core",nil,"Boss and dungeon warnings"},
  }},
  {"Rare and map markers","Compare rare spawns, objectives and waypoint pins individually.",{
    {"RareScanner",nil,"Rare alerts and pins"}, {"SilverDragon",nil,"Rare alerts and overlays"},
    {"Questie",nil,"Quest and objective pins"}, {"Journey",nil,"Map layers"}, {"Leatrix_Maps",nil,"Map options"},
  }},
  {"Bag panels and item counts","Keep the inventory panel and compare separate tracking and search features.",{
    {"ElvUI",nil,"Bags"}, {"ElvUI_MerathilisUI",nil,"Categorized Bags"},
    {"Bagnon",nil,"Inventory and cross-character counts"}, {"Mastercraft",nil,"Owned item counts"}, mrf("pack"),
  }},
  {"XP and farming counters","Compare rate window, group statistics and run history.",{
    {"OpenXP",nil,"Level and guide progress"}, {"GatheringTracker",nil,"Gathering and group sessions"},
    {"OneForAll",nil,"XP or farming utilities"}, mrf("meter"),
  }},
  {"Fast loot and auto-loot","Compare the client’s auto-loot switch and addons that shorten the loot window.",{
    {"SpeedyAutoLoot",nil,"Fast loot settings"},
    {"Leatrix_Plus",function() return configured(LeaPlusDB and LeaPlusDB.FasterLooting,"On","Off") end,"Faster looting"},
    {"ElvUI_WindTools",function()
      local db=elvProfile()
      local item=db and db.WT and db.WT.item
      return item and item.fastLoot and item.fastLoot.enable
    end,"Fast loot"}, {"OneForAll",nil,"Auto Loot client setting"},
  }},
  {"Map coordinates","Keep one routine coordinate display and preserve useful map pin tools.",{
    {"TomTom",nil,"Coordinate block"}, {"Leatrix_Maps",nil,"Map coordinates"},
    {"ElvUI",nil,"Minimap location and coordinates"}, mrf("coords"),
  }},
  {"Item stats and upgrade advice","Keep stat conversion or source hints that answer different questions.",{
    {"RatingBuster",nil,"Item stat tooltip"}, {"GearQuestForever",nil,"Item stats and equipment hints"},
    {"Mastercraft",nil,"Item acquisition and crafting advice"}, mrf("plan"),
  }},
  {"Nameplates and threat cues","Compare visible nameplates with threat and targeting indicators.",{
    {"Plater",nil,"Nameplates and target indicators"}, {"ElvUI",nil,"NamePlates"},
    {"Details_TinyThreat",nil,"Threat plugin"}, mrf("pvp"),
  }},
  {"Battleground timers and callouts","Compare map-specific objective notices and active alerts.",{
    {"Capping",nil,"Battleground timers and objective messages"}, {"DBM-Core",nil,"Enabled PvP modules and warnings"},
    {"Overlord",nil,"War and campaign notices"}, mrf("pvp"),
  }},
  {"Auction house side panels","Choose one routine auction window and preserve useful scans and sale history.",{
    {"Auctionator",nil,"Auction house tabs"}, {"TradeSkillMaster",nil,"Auctioning and shopping windows"},
    {"AuctionDB",nil,"Auction scans and history"}, {"Mastercraft",nil,"Market and crafting price tools"},
  }},
  {"Item disposition advice","Compare keep, auction and vendor advice on the same carried items.",{
    {"Mastercraft",flag("MastercraftDB","lootTooltip","settings"),"Settings → Item tooltips → Loot advice"},
    {"MRF",function()
      local db=MRFCharacter.tradeDesk
      return M.active.trade==true and db and db.hover==true or false
    end,"Mug Trade Desk → Items → Bag tips"},
  }},
}

local function loaded(id)
  return id=="MRF" or M.loaded(id)
end

local function state(provider)
  if not loaded(provider[1]) then return "Unloaded" end
  local enabled=R(provider[2])
  if enabled==true then return "On" end
  if enabled==false then return "Off" end
  if enabled=="Shift only" then return enabled end
  return "Check settings"
end

local view,detail,latest,search
local activities={"Idle","Tooltip","Bags","Merchant","Travel","Combat","Instance"}
local sortMemory=false

local function currentActivity()
  return activities[MRFCharacter.overlapActivity or 1] or activities[1]
end

local function preferred(group)
  local owners=MRFCharacter.overlapOwners
  return owners and owners[group[1]]
end

local function chooseProvider(group,provider,mouse)
  if R(InCombatLockdown) then return end
  local owners=MRFCharacter.overlapOwners or {}
  MRFCharacter.overlapOwners=owners
  if mouse=="RightButton" then
    if owners[group[1]]==provider[1] then owners[group[1]]=nil end
  elseif loaded(provider[1]) then
    owners[group[1]]=provider[1]
  end
end

local function featureRows(query)
  local rows={}
  if detail then
    rows[1]={"All feature groups",detail[2],function() detail=nil;view.page=1 end}
    local group=detail
    for _,provider in ipairs(group[3]) do
      local p=provider
      local owner=preferred(group)==p[1] and "Preferred   •   " or ""
      rows[#rows+1]={p[1],owner..state(p).."   •   "..p[3]:gsub(" → "," / "),
        function(mouse) chooseProvider(group,p,mouse) end,
        "Click a loaded provider to record it as preferred. Right-click to clear the choice."}
    end
    return rows,detail[1],"Click to record a preferred owner. Check settings means manual review."
  end
  for _,group in ipairs(groups) do
    local names,on,count={},0,0
    for _,provider in ipairs(group[3]) do
      local status=state(provider)
      if status=="On" then on=on+1 end
      if status=="On" or status=="Check settings" then count=count+1 end
      names[#names+1]=provider[1]
    end
    if (group[1].." "..table.concat(names," ")):lower():find(query,1,true) then
      local label=on>1 and "Confirmed overlap" or count>1 and "Compare providers" or "Review coverage"
      local owner=preferred(group)
      rows[#rows+1]={group[1],("%s   •   %d on   •   %d to check%s"):format(label,on,count-on,owner and "   •   "..owner or ""),
        function() detail=group;view.page=1 end,group[2]}
    end
  end
  if #rows==0 then rows[1]={"No matching feature groups","Search by feature or addon name."} end
  return rows,#groups.." feature groups   •   Current character","Open a group to see settings to review and choose a single owner."
end

local function decisionRows(query)
  local rows={}
  for _,group in ipairs(groups) do
    local owner=preferred(group)
    if owner and (group[1].." "..owner):lower():find(query,1,true) then
      local choice=group
      rows[#rows+1]={group[1],"Preferred   •   "..owner,function()
        view.tab=1;view.page=1;detail=choice
      end,group[2]}
    end
  end
  if #rows==0 then rows[1]={"No matching decisions","Choose a preferred owner from a feature group."} end
  return rows,"Saved feature decisions","Open a decision to review the providers and their current status."
end

local function sample()
  local profiler=C_AddOnProfiler
  local metric=Enum and Enum.AddOnProfilerMetric and Enum.AddOnProfilerMetric.RecentAverageTime
  local cpuAvailable=profiler and metric and R(profiler.IsEnabled)==true
  local memoryAvailable=type(GetAddOnMemoryUsage)=="function" and type(UpdateAddOnMemoryUsage)=="function"
  if memoryAvailable then memoryAvailable=pcall(UpdateAddOnMemoryUsage) end
  local api=C_AddOns or {}
  local rows={}
  for i=1,R(api.GetNumAddOns or GetNumAddOns) or 0 do
    local id=R(api.GetAddOnInfo or GetAddOnInfo,i)
    if type(id)=="string" and M.loaded(id) then
      local cpu=cpuAvailable and R(profiler.GetAddOnMetric,id,metric)
      local kb=memoryAvailable and R(GetAddOnMemoryUsage,i)
      rows[id]={cpu=type(cpu)=="number" and cpu or nil,kb=type(kb)=="number" and kb or nil}
    end
  end
  local map=R(C_Map and C_Map.GetBestMapForUnit,"player")
  local _,instance=R(GetInstanceInfo)
  latest={rows=rows,label=R(date,"%Y-%m-%d %H:%M:%S") or "Current sample",activity=currentActivity(),map=map,instance=instance}
  MRFCharacter.overlapSample=latest
end

local function displayMetric(value,fmt)
  return type(value)=="number" and fmt:format(value) or "unavailable"
end

local function compareMetric(value,fmt,precision)
  if type(value)=="number" and math.abs(value)<precision then value=0 end
  return displayMetric(value,fmt)
end

local function delta(a,b,key)
  if a and b and type(a[key])=="number" and type(b[key])=="number" then return a[key]-b[key] end
end

local function compareContext(baseline,current)
  if not baseline.activity or not current.activity then return "Older baseline. Capture both samples under the same activity." end
  if baseline.activity~=current.activity or baseline.map~=current.map or baseline.instance~=current.instance then
    return "Activity or location changed. Repeat under matching conditions before judging the delta."
  end
  if not baseline.map then return current.activity.."   •   Map unavailable. Verify the sample location." end
  return current.activity.."   •   Matching activity and location labels"
end

local function usageRows(query,mode)
  local baseline=MRFCharacter.overlapBaseline
  if not latest then return {{"No sample yet","Click Sample to read the client’s loaded addon usage."}},"Addon resource usage","Profiling is read on demand." end
  if mode==4 and not baseline then
    return {{"No saved baseline","Sample under a repeatable activity, then click Save baseline."}},"Before and after","Take a new sample after changing one feature or addon."
  end
  local previous=mode==4 and baseline.rows or {}
  local ids,seen,rows={},{},{}
  for id in pairs(latest.rows) do ids[#ids+1]=id;seen[id]=true end
  for id in pairs(previous) do if not seen[id] then ids[#ids+1]=id end end
  local key=(mode==3 or mode==4 and sortMemory) and "kb" or "cpu"
  local function rank(id)
    if mode==4 then
      local change=delta(latest.rows[id],previous[id],key)
      return change and math.abs(change) or -1
    end
    return latest.rows[id][key] or -1
  end
  table.sort(ids,function(a,b)
    local av,bv=rank(a),rank(b)
    if av==bv then return a:lower()<b:lower() end
    return av>bv
  end)
  for _,id in ipairs(ids) do
    if id:lower():find(query,1,true) then
      local now,old=latest.rows[id],previous[id]
      local label
      if mode==4 and not now then label="Unloaded in current sample"
      elseif mode==4 and not old then label="Newly loaded in current sample"
      elseif mode==4 then label="CPU "..compareMetric(delta(now,old,"cpu"),"%+.3f ms",.0005)
        .."   •   Memory "..compareMetric(delta(now,old,"kb"),"%+.0f KB",.5)
      else label="CPU "..displayMetric(now.cpu,"%.3f ms").."   •   Memory "..displayMetric(now.kb,"%.0f KB") end
      local details
      if mode==4 and now and old then
        details=("Before: %s CPU, %s memory\nAfter: %s CPU, %s memory"):format(
          displayMetric(old.cpu,"%.3f ms"),displayMetric(old.kb,"%.0f KB"),
          displayMetric(now.cpu,"%.3f ms"),displayMetric(now.kb,"%.0f KB"))
      end
      rows[#rows+1]={id,label,nil,details}
    end
  end
  if #rows==0 then rows[1]={"No matching sampled addons","Clear the search or sample again."} end
  if mode==4 then return rows,baseline.label.."  /  "..latest.label,compareContext(baseline,latest) end
  return rows,latest.label,"CPU is the client’s recent average. Sample under a repeatable workload."
end

function M.overlapOpen()
  if R(InCombatLockdown) then return end
  if not view then
    latest=MRFCharacter.overlapSample
    view=M.sheet("FeatureOverlap","MRF   /   Feature overlap",{"Features","CPU","Memory","Compare","Decisions"},function(v)
      local measuring=v.tab>=2 and v.tab<=4
      v.sample:SetShown(measuring);v.save:SetShown(measuring);v.prices:SetShown(v.tab==1)
      v.activity:SetShown(measuring);v.sort:SetShown(v.tab==4)
      v.activity:SetText("Activity: "..currentActivity());v.sort:SetText(sortMemory and "Memory change" or "CPU change")
      local price=MRFCharacter.priceDisplay
      v.prices:SetText("MRF prices: "..(price=="shift" and "Shift" or price=="off" and "Off" or "Hover"))
      local query=(search:GetText() or ""):lower():match("^%s*(.-)%s*$")
      if v.tab==1 then return featureRows(query) end
      if v.tab==5 then return decisionRows(query) end
      return usageRows(query,v.tab)
    end)
    search=M.entry(view.frame,277,489,109,48)
    search:SetText("")
    search:SetScript("OnTextChanged",function() detail=nil;view.page=1;view.refresh() end)
    view.prices=M.btn(view.frame,398,489,194,"MRF prices: Hover",function()
      if R(InCombatLockdown) then return end
      local mode=MRFCharacter.priceDisplay
      MRFCharacter.priceDisplay=mode=="shift" and "off" or mode=="off" and "hover" or "shift"
      view.refresh()
    end)
    view.sample=M.btn(view.frame,399,489,82,"Sample",function()
      if not R(InCombatLockdown) then sample();view.page=1;view.refresh() end
    end)
    view.save=M.btn(view.frame,487,489,105,"Save baseline",function()
      if not R(InCombatLockdown) and latest then MRFCharacter.overlapBaseline=latest;view.select(4) end
    end)
    view.activity=M.btn(view.frame,358,86,139,"Activity: Idle",function()
      if R(InCombatLockdown) then return end
      MRFCharacter.overlapActivity=((MRFCharacter.overlapActivity or 1)%#activities)+1
      view.refresh()
    end)
    view.sort=M.btn(view.frame,505,86,86,"CPU change",function()
      sortMemory=not sortMemory;view.page=1;view.refresh()
    end)
  end
  detail=nil;view.open(1)
end

function M.showTooltipPrices()
  local mode=MRFCharacter and MRFCharacter.priceDisplay
  return mode~="off" and (mode~="shift" or R(IsShiftKeyDown)==true)
end
