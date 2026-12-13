local _,M=...
local R=M.read
local updates
local pins={
  {"HunterForever","1.8.15","Hunter tools, pets and ammo"},
  {"OneForAll","6.14.0","Recipes, talent catalog and transport tables"},
}
local function inventory()
  local api=C_AddOns or {}
  local out={}
  for i=1,R(api.GetNumAddOns or GetNumAddOns) or 0 do
    local id=R(api.GetAddOnInfo or GetAddOnInfo,i)
    if type(id)=="string" then
      out[id]=R(api.GetAddOnMetadata or GetAddOnMetadata,id,"Version") or "?"
    end
  end
  return out
end
local providers={
  {"Auctionator","market prices",function() return Auctionator.API.v1.GetAuctionPriceByItemID end,
    "Refresh Auctionator and check /mrf workshop."},
  {"GearQuestForever","tracked hunts",function() return GearQuest.Tracker.GetTrackedEntries end,
    "Track a hunt and check /mrf wishlist."},
  {"QuestieDB","drop sources",function() return LibQuestieDB.Item.npcDrops end,
    "Inspect a known enemy in /mrf drops."},
  {"OpenXP","saved guide progress",function() return type(OpenXPCharDB.guides)=="table" end,
    "Pick a guide and check /mrf travel. Use OpenXP's own arrow for live directions if needed.",true},
  {"ShortestPathForever","route ownership",function()
    local api=ShortestPathForever.API
    return type(api.JourneyState)=="function" and api.Navigate
  end,"Open a saved location in /mrf world and test directions."},
  {"Mastercraft","shared material list",function() return type(MastercraftDB)=="table" end,
    "Add a Mastercraft target and check /mrf goals.",true},
  {"ElvUI_MerathilisUI","optional appearance",nil,"Check both MRF themes and the HUD editor."},
}
local function versions(v)
  local now,old=inventory(),MRFAccount.versionBaseline or {}
  local rows={}
  local foot="Local comparison only. Use Check Updates.cmd for source checks. Hover for details."
  if v.tab==1 then
    for _,p in ipairs(pins) do
      local version=now[p[1]]
      local flag=version and version~=p[2] and "|cffffba69Review|r    •    " or ""
      rows[#rows+1]={flag..p[1].."    •    Embedded "..p[2],p[3].."    •    "..(version and "Installed "..version or "No separate copy detected"),
        nil,"These are the original source versions. Use the desktop comparison before refreshing adapted code."}
    end
    rows[3]={"Azeroth Tripview    •    1.16.3 via OneForAll","Transport intervals. Check upstream notices when refreshing OneForAll."}
    rows[4]={"ForeverDB and talentsforever.com","Review data and licenses manually when refreshing Hunter or OneForAll."}
    rows[5]={"Review addon overlaps","Check which MRF features and external providers are loaded.",function() v.frame:Hide(); M.auditOpen() end}
  elseif v.tab==6 then
    for _,provider in ipairs(providers) do
      local name,feature,probe,tip,isData=unpack(provider)
      local status="Folder not detected"
      if M.loaded(name) then
        local exposed=R(probe)
        status=not probe and "Loaded" or (type(exposed)=="function" or isData and exposed==true) and "Interface visible" or "Interface unavailable"
      elseif now[name] then status="Installed, not loaded" end
      local prior=old[name]
      local delta=prior and now[name] and prior~=now[name] and ("    •    was "..prior) or ""
      rows[#rows+1]={name.."    •    "..status,feature.."    •    "..(now[name] or "?")..delta,nil,tip}
    end
    foot="Interface checks inspect availability. Hover for a gameplay check after updating."
  elseif v.tab==5 then
    local api=C_AddOns or {}
    local fn=api.GetAddOnDependencies or GetAddOnDependencies
    if fn then
      for id in pairs(now) do
        local deps={R(fn,id)}
        for _,dep in ipairs(deps) do
          if type(dep)=="string" and dep~="" and not now[dep] and not M.loaded(dep) then
            local found=R(api.GetAddOnInfo or GetAddOnInfo,dep)
            if not found then rows[#rows+1]={id.."    •    "..dep,dep:lower():match("^blizzard_") and "Client module. Verify on demand." or "Required dependency not detected. Check the AddOns list."} end
          end
        end
      end
    end
    if #rows==0 then rows[1]={fn and next(now) and "No missing requirements detected" or "Dependency information unavailable","Use the desktop report for a complete manifest scan."} end
    foot="Client API checks up to 12 requirements per addon. Optional dependencies excluded."
  elseif v.tab==4 then
    for _,a in ipairs(M.auditChecks[1]) do
      local id=a[2]
      if id and M.loaded(a[1]) and M.active[id] then
        rows[#rows+1]={a[1].."    •    "..M.byID[id].title,a[3]}
      end
    end
    if #rows==0 then rows[1]={"No active overlap in the checklist","Open load-on-demand features and refresh before deciding."} end
    foot="Both tools are running. Check unique features first. No addons are disabled here."
  else
    for id,version in pairs(now) do
      if v.tab==2 or version~=old[id] then
        rows[#rows+1]={id.."    •    "..version,(M.loaded(id) and "Loaded" or "Not loaded").."    •    "..(old[id] and "Baseline "..old[id] or "No baseline")}
      end
    end
    if v.tab==3 then
      for id,version in pairs(old) do if not now[id] then rows[#rows+1]={id,"Not detected    •    Baseline "..version} end end
    end
    table.sort(rows,function(a,b) return a[1]<b[1] end)
    if #rows==0 then rows[1]={next(now) and "No version differences" or "Inventory unavailable","Use the desktop report for changes within the same version."} end
  end
  return rows,"Update Watch    •    Account baseline    "..(MRFAccount.versionDate or "Not set"),foot
end
function M.updatesOpen()
  if not updates then
    updates=M.sheet("Updates","MRF   /   Update Watch",{"Borrowed","Installed","Changes","Overlap","Dependencies","Providers"},versions)
    M.btn(updates.frame,274,489,164,"Save baseline",function()
      local now=inventory()
      if not next(now) then M.say("No versions available."); return end
      MRFAccount.versionBaseline=now
      MRFAccount.versionDate=R(date,"%Y-%m-%d %H:%M") or "Saved"
      updates.refresh()
    end)
    M.btn(updates.frame,448,489,140,"Refresh",updates.refresh)
  end
  updates.open(1)
end

M.file("plan",function()
  local coach
  local skills={
    HUNTER={"Mend Pet","Freezing Trap","Feign Death"},
    WARRIOR={"Battle Shout","Charge","Sunder Armor"},
    MAGE={"Frostbolt","Blink","Counterspell"},
    PALADIN={"Judgement","Flash of Light","Holy Light"},
    PRIEST={"Power Word: Shield","Dispel Magic","Heal"},
    ROGUE={"Sinister Strike","Vanish","Kick"},
    SHAMAN={"Lightning Bolt","Earth Shock","Healing Wave"},
    WARLOCK={"Drain Life","Fear","Corruption"},
    DRUID={"Mark of the Wild","Rejuvenation","Healing Touch"}
  }
  local function build(v)
    local rows={}
    local _,class=UnitClass("player")
    local level=R(UnitLevel,"player") or 0
    local _,instance=R(IsInInstance)
    local tab=(instance=="pvp" or instance=="arena") and 2 or 1
    local path=M.levelPath
    local data=M.scanTalents()
    local steps=M.levelSteps(data)
    local function jump(fn,index) return function() v.frame:Hide(); fn(index) end end
    rows[1]={M.classBadge(class,path and path.title or "Manual talents"),path and path.tip or "Select a build.",jump(M.buildOpen,1)}
    local title,body="Review talent ranks","Open your talent book and refresh for live ranks."
    if steps and #steps>0 then
      title,body="Build complete","Review talent priorities for your current role."
      for i,s in ipairs(steps) do
        local t=s.talent
        if not t.rank or t.rank<s.rank then
          title=M.icon(t.icon)..t.name.."    •    Rank "..s.rank.."    •    Level "..(i+9)
          body=not t.rank and "Rank unavailable. Check live talents." or i+9>level and "Upcoming build goal" or "Review this gap. Check prerequisites and available points."
          break
        end
      end
    end
    rows[2]={title,body,jump(M.buildOpen,3)}
    local offers,summary=M.trainingRows()
    local offer=offers[1]
    rows[3]={offer and offer[1] or "Class trainer",offer and offer[2] or summary,jump(M.buildOpen,4),summary}
    local best,why=M.gearAdvice(tab)
    rows[4]={best[1],best[2],jump(M.gearOpen,tab),best[4] or why}
    rows[5]={"Enchant suggestions",why,jump(M.gearOpen,4)}
    if class=="HUNTER" then rows[6]={"Pet readiness","Review pet health and supplies.",jump(M.planOpen,4)} end
    local group=instance=="party" or instance=="raid"
    local context=tab==2 and 2 or group and 3 or 1
    local spell=skills[class] and skills[class][context]
    if spell then
      local icon=R(C_Spell and C_Spell.GetSpellTexture or GetSpellTexture,spell)
      rows[#rows+1]={M.icon(icon)..spell.."    •    "..({"World","PvP","Dungeon / raid"})[context],
        "Check your rank and keybind for this activity. Availability depends on your level and build.",jump(M.buildOpen,4)}
    end
    return rows,M.classBadge(class,"Level "..level).."    •    "..(tab==2 and "PvP" or "Leveling").." gear weights","Click a recommendation to inspect it. Refresh at your trainer or after a gear change."
  end
  function M.coachOpen()
    if not coach then
      coach=M.sheet("Coach","MRF   /   Class coach",{"Next steps"},build)
      M.btn(coach.frame,280,489,170,"Roadmap",function() coach.frame:Hide(); M.roadmapOpen() end)
      M.btn(coach.frame,460,489,130,"Refresh",coach.refresh)
    end
    coach.open()
  end
end)
