local addon,M=...
local frame=CreateFrame("Frame")
local function copy(t,seen)
  if type(t)~="table" then return t end
  seen=seen or {}
  if seen[t] then return seen[t] end
  local dest={}
  seen[t]=dest
  for k,v in pairs(t) do dest[k]=copy(v,seen) end
  return dest
end
function M.recording() return MRFCharacter.fieldbook.record==true end
local function command(msg)
  local arg=msg:lower():match("^%s*(.-)%s*$")
  if arg=="" or arg=="modules" then M.toggle(); return end
  if arg=="launcher hold back" then M.launcherUndoTransfer(); return end
  if arg=="launcher hold" then M.launcherHoldOpen(); return end
  local launcherHold=arg:match("^launcher hold ([123])$")
  local launcherSlot=launcherHold or arg:match("^launcher ([123])$")
  local launcherRules=arg=="launcher rules"
  if arg=="launcher" or arg=="launcher edit" or arg=="launcher layouts" or launcherSlot or launcherRules then
    M.launcherOpen(arg=="launcher edit",arg=="launcher layouts",tonumber(launcherSlot),launcherRules,launcherHold~=nil)
    return
  end
  local tools=arg=="tools" and "" or arg:match("^tools%s+(.+)$")
  if tools and M.active.home then M.actions.home(3,tools:sub(1,64)); return end
  if arg=="readiness" and M.active.home then M.readinessOpen(); return end
  if arg=="action queue" and M.active.home then M.readinessOpen(5); return end
  if arg=="action next" and M.active.home then M.nextQueuedAction(); return end
  local projectTabs={project=1,["project sources"]=2,["project transfers"]=4,["project runs"]=5}
  if projectTabs[arg] and M.active.home then M.materialProjectOpen(projectTabs[arg]); return end
  local where=arg=="where" and "" or arg:match("^where%s+(.+)$")
  if where and M.active.home then M.itemLocationSearch(where); return end
  local query=arg:match("^find%s+(.+)$")
  if query and M.active.home then M.hubOpen(2,query:gsub("[|%c]",""):sub(1,60)); return end
  local wish=arg:match("^wish%s+(.+)$")
  if wish and M.active.home and M.active.plan then
    local id=M.itemInputID(wish)
    if id and id>=1 and id<=99999999 then
      if M.addWish(id) then M.hubOpen(5) end
    else M.say("Enter one item ID or paste a WoW item link.") end
    return
  end
  if arg=="hud presets" and M.active.editor then M.editorOpen(5); return end
  local reviewTabs={wealth=1,forecast=2,battlegrounds=3,combat=4,performance=5}
  if reviewTabs[arg] and M.active.home then M.reviewOpen(reviewTabs[arg]); return end
  local centerTabs={center=1,bank=2,loadouts=3,transfers=4,recap=5,heat=6,hunts=7}
  if centerTabs[arg] and M.active.home then M.centerOpen(centerTabs[arg]); return end
  if arg=="priority transfers" and M.active.home then M.centerOpen(4,"priority"); return end
  if arg=="bank pick" and M.active.home then M.bankPriorityPick(); return end
  local bankQuery=arg:match("^bank find%s+(.+)$")
  if bankQuery and M.active.home then
    M.bankLocations(M.itemInputID(bankQuery)); return
  end
  local hubTabs={hub=1,alts=1,inventory=2,trades=3,timeline=4,wishlist=5,harvest=6,yields=7}
  if hubTabs[arg] and M.active.home then M.hubOpen(hubTabs[arg]); return end
  local deskTabs={today=1,upgrades=2,war=3,circuit=4,stock=5,market=6}
  if deskTabs[arg] and M.active.home then M.deskOpen(deskTabs[arg]); return end
  if arg=="character" and M.active.home then M.characterOpen(); return end
  if arg=="trade desk" then
    if M.active.trade then M.tradeDeskOpen() else M.say("Enable Mug Trade Desk in Modules and reload.") end
    return
  end
  if arg=="trade rules" and M.active.trade then M.tradeRulesOpen(); return end
  if arg=="trade quote" and M.active.trade then M.tradeQuoteOpen(); return end
  if arg=="recruit" and not M.active.recruit then M.say("Enable Guild Recruiting in Modules and reload."); return end
  if arg=="turnins" and M.active.plan then M.rewardOpen(4); return end
  if arg=="rewards" and M.active.plan then M.rewardOpen(); return end
  if arg=="matchcompare" and M.active.pvp then M.matchCompareOpen(); return end
  if arg=="lastmatch" and M.active.pvp then M.lastMatchOpen(); return end
  if arg=="kd" and M.active.pvp then M.kdOpen(); return end
  if arg=="objectives" and M.active.pvp then M.pvpProvidersOpen(1); return end
  if arg=="details recap" and M.active.pvp then M.pvpProvidersOpen(2); return end
  if arg=="receipt settings" and M.active.receipt then M.receiptOpen(3); return end
  if arg=="trip route" and M.active.travel then M.tripTasksOpen(4); return end
  if arg=="trip tasks" and M.active.travel then M.tripTasksOpen(); return end
  if arg=="trip priority" and M.active.travel then M.tripTasksOpen(5); return end
  if arg=="trip shopping hud" and M.active.home then M.tripShoppingOpen(nil,3); return end
  if arg=="trip shopping quotes" and M.active.home then M.tripShoppingOpen(nil,4); return end
  if arg=="trip shopping budget" and M.active.home then M.tripShoppingOpen(nil,5); return end
  if arg=="trip shopping" and M.active.home then M.tripShoppingOpen(); return end
  if arg=="errands watched" and M.active.home and M.active.quests then M.errandsOpen(2,nil,true); return end
  if (arg=="errands" or arg=="errands turnins" or arg=="errands route") and M.active.home then
    M.errandsOpen(arg=="errands turnins" and 2 or arg=="errands route" and 4 or nil); return
  end
  if arg=="itinerary hud" and M.active.travel then M.itineraryOpen(5); return end
  if arg=="itinerary progress" and M.active.travel then M.itineraryOpen(4); return end
  if arg=="itinerary" and M.active.travel then M.itineraryOpen(); return end
  if arg=="world" then M.worldOpen(); return end
  if arg=="workshop" and M.active.meter then M.workshopOpen(); return end
  if arg=="dock" and M.active.hud then M.dockSettings(); return end
  if arg=="battle" and M.active.pvp then M.battleOpen(); return end
  if arg=="shop" and M.active.meter then M.craftOpen(4); return end
  if arg=="craft" and M.active.meter then M.craftOpen(); return end
  if arg=="trends" and M.active.pvp then M.trendsOpen(); return end
  if arg=="roadmap" and M.active.plan then M.roadmapOpen(); return end
  local bagQuery=arg:match("^bag locations (.+)$")
  if M.active.pack and (arg=="bag locations" or bagQuery) then M.packOpen(6,bagQuery); return end
  local packQuery=msg:match("^%s*[Pp][Aa][Cc][Kk]%s+(.-)%s*$")
  if M.active.pack and (arg=="pack" or packQuery) then M.packOpen(1,packQuery); return end
  local supplyItem=arg:match("^supply item%s+(.+)$")
  if supplyItem and M.active.pack then
    local id=M.itemInputID(supplyItem)
    if id and id>=1 and id<=99999999 then M.supplyRunOpen(2,id)
    else M.say("Enter one item ID or paste a WoW item link.") end
    return
  end
  if M.active.pack and arg=="supplyrun" then M.supplyRunOpen(); return end
  if M.active.pack and arg=="merchant" then M.supplyRunOpen(3); return end
  if M.active.pack and arg=="supplies" then M.packOpen(4); return end
  if M.active.pack and arg=="bag priorities" then M.packOpen(7); return end
  if arg=="provider review" then M.updatesOpen(7); return end
  if arg=="updates" then M.updatesOpen(); return end
  if arg=="consolidate" or arg=="consolidate cutover" then M.consolidationOpen(arg=="consolidate cutover" and 4 or nil); return end
  if arg=="consolidate overlap" then M.overlapOpen();return end
  if arg=="vendor stage" then
    if not M.stageVendorMigration() then M.say("Load BetterVendorPrice outside combat to import and stage the replacement.") end
    return
  end
  if arg=="navigation" and M.active.travel then M.nativeNavigationOpen(); return end
  if arg=="navigation bookmarks" and M.active.travel then M.nativeNavigationOpen(2); return end
  if arg=="price desk" and M.active.meter then M.priceDeskOpen(); return end
  if (arg=="radar" or arg=="radar recent") and M.active.pvp then
    M.radarOpen(arg=="radar recent" and 3 or 1); return
  end
  if arg=="coach" and M.active.plan then M.coachOpen(); return end
  if arg=="profit" and M.active.meter then M.economyOpen(5); return end
  if arg=="discord" then
    if not M.active.guild then M.say("Enable Guild Discord in /mrf and reload first."); return end
    arg="guild"
  end
  if arg=="feats" then M.intelOpen(5); return end
  if (arg=="intel" or arg=="revenge") and M.active.pvp then M.intelOpen(arg=="revenge" and 2 or 1); return end
  if arg=="run compare live" and M.active.meter then M.runCompareOpen("live"); return end
  if arg=="run compare" and M.active.meter then M.runCompareOpen(); return end
  if arg=="run journal" and M.active.meter then M.runsOpen(5); return end
  if arg=="runs" and M.active.meter then M.runsOpen(); return end
  if arg=="hud overlap" then M.auditOpen(5); return end
  if arg=="hud hidden" then M.auditOpen(6); return end
  if arg=="hud sets" then M.auditOpen(7); return end
  local hudPreview=arg:match("^hud preview ([123])$")
  if hudPreview then M.previewSavedHudSet(tonumber(hudPreview)); return end
  if arg=="hud favorite" or arg=="hud favorite edit" then
    M.previewFavoriteHudSet(arg=="hud favorite edit"); return
  end
  if arg=="audit" then M.auditOpen(); return end
  if arg=="pvp review" and M.active.pvp then M.pvpReviewOpen(); return end
  if (arg=="stats" or arg=="lastkill") and M.active.pvp then M.statsOpen(arg=="lastkill" and 2 or 1); return end
  if arg=="command" and M.active.pvp then M.commandOpen(); return end
  if arg=="economy" and M.active.meter then M.economyOpen(); return end
  if M.active.plan and (arg=="dungeon loot" or arg:match("^dungeon loot%s+")) then
    local item=msg:match("^%s*%S+%s+%S+%s+(.-)%s*$")
    M.dungeonLootOpen(item); return
  end
  if arg=="transit pinned" and M.active.transit then M.actions.transit(4); return end
  if arg=="dungeon sources" and M.active.plan then M.dungeonTargetsOpen(6); return end
  if M.active.plan and (arg=="dungeon pickups" or arg:match("^dungeon pickups%s+")) then
    local query=arg:match("^dungeon pickups%s+(.+)$")
    local id=query and M.itemInputID(query)
    if not query or (id and id>=1 and id<=99999999) then M.dungeonTargetsOpen(4,id)
    else M.say("Enter one item ID or paste a WoW item link.") end
    return
  end
  if arg=="dungeon targets" and M.active.plan then M.dungeonTargetsOpen(); return end
  if arg=="dungeon priority" and M.active.plan then M.dungeonTargetsOpen(7); return end
  if arg=="dungeon prep" and M.active.plan then M.fieldGuide(3); return end
  if arg=="class kit" and M.active.plan then M.fieldGuide(6); return end
  if arg=="class restock" and M.active.plan then M.fieldGuide(7); return end
  if arg=="class bank" and M.active.plan and M.active.home then M.classKitBank(); return end
  if arg=="guide" and M.active.plan then M.fieldGuide(); return end
  if arg=="dashboard" then arg="home" end
  if arg=="training" and M.active.plan then M.buildOpen(4); return end
  if arg=="scout" and M.active.pvp then M.scoutOpen(); return end
  if arg=="builds" and M.active.plan then M.buildOpen(); return end
  if M.active.meter and arg:match("^pace %d+$") then M.farmPaceOpen(tonumber(arg:match("%d+$"))); return end
  if arg=="rep goal" and M.active.meter then M.farmPaceOpen(nil,nil,4); return end
  if arg=="pace" and M.active.meter then M.farmPaceOpen(); return end
  if M.active.meter and arg:match("^farm zones %d+$") then M.farmZonesOpen(tonumber(arg:match("%d+$"))); return end
  if arg=="hud watch" and M.active.hud and M.active.quests then M.dock("watch"); return end
  if arg=="quest map" and M.active.quests then M.worldOpen(4); return end
  if arg=="quest watch" and M.active.quests then M.actions.quests("Watched"); return end
  if arg=="farm reputation" and M.active.meter then M.farmZonesOpen(nil,5); return end
  if arg=="farm zones" and M.active.meter then M.farmZonesOpen(); return end
  if arg=="routes" and M.active.meter then M.routesOpen(); return end
  if arg=="rival" and M.active.pvp then M.rivalOpen(); return end
  if arg=="tree" and M.active.plan then M.showTree(); return end
  if arg=="gear" and M.active.plan then M.gearOpen(); return end
  if M.active.meter and (arg=="drop sources" or arg:match("^drop sources%s+")) then
    local item=msg:match("^%s*%S+%s+%S+%s+(.-)%s*$")
    M.itemDropOpen(item)
    return
  end
  if arg=="drops" and M.active.meter then M.dropOpen(); return end
  if arg=="talents" and M.active.plan then M.planOpen(2); return end
  if arg=="talentcheck" and M.active.plan then M.talentCheck(); return end
  if arg=="check" then M.check(); return end
  if arg:match("^hud ") and M.active.hud then M.dock(arg:sub(5)); return end
  if arg=="credits" then
    M.say("Hunter Forever 1.8.15 by Memarised. Data from ForeverDB.net (https://foreverdb.net)")
    M.say("Recipes and docks from OneForAll by Smoergi. Timing data from Azeroth Tripview by Cloverdev. See CREDITS.md for sources and licenses.")
  elseif arg=="status" then
    for _,row in ipairs(M.list) do
      M.say(row.title.." • "..(M.active[row.id] and "On" or M.blocked[row.id] or "Off"))
    end
  elseif M.byID[arg] and M.active[arg] and M.byID[arg].action then M.action(arg)
  else M.say("/mrf • launcher • tools • readiness • action queue • action next • project • project transfers • project runs • matchcompare • lastmatch • kd • rewards • turnins • objectives • details recap • receipt • errands • errands watched • trip shopping • trip tasks • trip route • itinerary • pack • bag locations • supplies • supplyrun • supply item • merchant • wealth • forecast • battlegrounds • combat • performance • center • bank • where • loadouts • transfers • recap • heat • hunts • hub • alts • inventory • trades • timeline • wishlist • harvest • yields • home • today • upgrades • war • circuit • stock • market • character • world • workshop • editor • audit • updates • radar • trends • battle • dock • shop • coach • roadmap • profit • craft • discord • command • stats • pvp review • intel • revenge • feats • music • runs • run journal • run compare • economy • guide • class kit • class restock • class bank • dungeon prep • dungeon loot • dungeon targets • dungeon sources • dungeon priority • dungeon pickups • builds • training • scout • rival • routes • farm zones • farm reputation • pace • rep goal • alerts • status • check • hud • hud watch • tree • gear • drops • drop sources • talents • talentcheck • plan • transit • transit pinned • pvp • meter • quests • quest watch • quest map • bars • class • travel • style • guild • hunter • goals • recipes • journal • credits") end
end
function MugRootilitiesForever_Open() if MRFCharacter then M.toggle() end end
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent",function(self,event,name)
  if name~=addon then return end
  self:UnregisterEvent(event)
  MRFCharacter=MRFCharacter or {}
  MRFAccount=MRFAccount or {}
  local db=MRFCharacter
  db.enabled=db.enabled or {}
  for _,row in ipairs(M.list) do
    if db.enabled[row.id]==nil then db.enabled[row.id]=row.default end
  end
  -- OptionalDeps ensures an enabled standalone addon has its own settings first.
  if not MRFAccount.hunter and M.loaded("HunterForever") and type(HunterForeverDB)=="table" then
    MRFAccount.hunter=copy(HunterForeverDB)
    M.say("Copied Hunter Forever settings. Disable the standalone addon and reload to use the MRF version.")
  end
  if not db.fieldbook and M.loaded("Fieldbook") and type(FieldbookDB)=="table" then
    db.fieldbook=copy(FieldbookDB)
    db.fieldbook.record=false
    M.say("Copied Fieldbook settings. Disable the standalone addon and reload to use the MRF version.")
  end
  db.fieldbook=db.fieldbook or {}
  if not MRFAccount.vendorFull then M.importVendorSettings() end
  SLASH_MUGROOTILITIESFOREVER1="/mrf"
  SlashCmdList.MUGROOTILITIESFOREVER=command
  M.run()
  M.initLauncher()
  M.initFeats()
  if M.loaded("HunterForever") and db.enabled.hunter then
    M.say("Standalone HunterForever is active. Disable that copy to use MRF Hunter and its icons.")
  end
  if not db.welcomed then
    M.say("Type |cffffdc88/mrf|r to choose your modules.")
    db.welcomed=true
  end
end)
