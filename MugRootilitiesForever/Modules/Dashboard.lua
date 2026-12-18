local _,M=...
local R=M.read
M.file("alerts",function()
  local db=MRFCharacter.hudAlerts or {bags=3,repair=25,ammo=200,pressure=1,marked=true,effects=true,quiet=true}
  MRFCharacter.hudAlerts=db
  db.attackerRows=db.attackerRows or 2
  if db.attackerAge==nil then db.attackerAge=true end
  if db.attackerCasts==nil then db.attackerCasts=true end
  local strip=M.strip("MRFSupplyWarning",db,350,32,0,264)
  local sevBar=strip:CreateTexture(nil,"OVERLAY")
  sevBar:SetPoint("TOPLEFT",1,-1); sevBar:SetPoint("BOTTOMLEFT",1,1); sevBar:SetWidth(2)
  local label=M.flat(strip,9,9,332,"GameFontNormal")
  local snooze,preview,wasCrit=0,0,false
  function M.supplyWarnings()
    local lines={}
    local crit=false
    local free,low=R(M.supplies)
    if db.bags>=0 and C_Container and C_Container.GetContainerNumFreeSlots and free and free<=db.bags then
      lines[#lines+1]=free.." slots free"
      if free==0 then crit=true end
    end
    if low and low<=db.repair then
      lines[#lines+1]="Repair "..low.."%"
      if low<=15 then crit=true end
    end
    if M.active.hunter and M.hunter.ammo and db.ammo>=0 then
      local id,n,wrong=R(M.hunter.ammo.slot)
      if wrong or (not id and R(M.hunter.ammo.kind)) then lines[#lines+1]="Check ammo"; crit=true
      elseif n and n<=db.ammo then
        lines[#lines+1]=n.." ammo"
        if n<=50 then crit=true end
      end
    end
    return table.concat(lines,"   •   "),crit
  end
  local function update()
    local now=GetTime()
    if preview>now then
      sevBar:SetColorTexture(.431,.776,.902,1)
      label:SetText(M.icon(M.logo).."Preview    •    Shift-drag to move"); M.hudShow(strip,true); return
    end
    if not db.on or snooze>now or (db.quiet and R(InCombatLockdown)) then M.hudShow(strip,false); wasCrit=false; return end
    local line,crit=M.supplyWarnings()
    if line~="" then
      if crit then
        sevBar:SetColorTexture(.878,.310,.310,1)
        label:SetText(M.icon(M.logo).."|cffe04f4f[!]|r "..line)
        if not wasCrit and M.playCue then M.playCue("urgent") end
      else
        sevBar:SetColorTexture(.902,.635,.235,1)
        label:SetText(M.icon(M.logo).."|cffe6a23c/!\\|r "..line)
      end
      wasCrit=crit
      M.hudShow(strip,true)
    else
      wasCrit=false
      M.hudShow(strip,false)
    end
  end
  strip:SetScript("OnMouseUp",function(_,mouse)
    if mouse=="RightButton" then snooze=GetTime()+600; preview=0; update() end
  end)
  local view
  local function build(v)
    local rows={}
    local function toggle(t,k,title,desc)
      rows[#rows+1]={title..(t[k] and "    |cff9ad873On|r" or "    Off"),desc,function()
        t[k]=not t[k]
        if k=="on" then snooze=0; preview=0 end
        if v.tab==2 then M.refreshPvP() else update() end
      end}
    end
    local function cycle(k,title,values,unit)
      local n=db[k]
      rows[#rows+1]={title.."    |cff55daff"..(n<0 and "Off" or n..unit).."|r",
        "Left-click to increase, right-click to decrease. Values wrap.",function(mouse)
        for i,a in ipairs(values) do
          if a==n then db[k]=values[(i-1+(mouse=="RightButton" and -1 or 1))%#values+1]; break end
        end
        if v.tab==2 then M.refreshPvP() else update() end
      end}
    end
    if v.tab==1 then
      toggle(db,"on","Supply strip","Only appears when a threshold is reached. Right-click the strip to snooze for 10 min.")
      cycle("bags","General bag slots at or below",{-1,0,1,2,3,5,10},"")
      cycle("repair","Lowest durability at or below",{-1,0,10,15,25,35,50},"%")
      if M.active.hunter then cycle("ammo","Equipped ammunition at or below",{-1,0,50,100,200,400,800},"") end
      toggle(db,"quiet","Hide supplies in combat","PvP warnings remain independent.")
      rows[#rows+1]={"Preview for 15 seconds","Shift-drag the preview to place it. Closes this panel.",function()
        preview=GetTime()+15; v.frame:Hide(); update()
      end}
      rows[#rows+1]={snooze>GetTime() and "End snooze" or "Reset position",snooze>GetTime() and "Resume normal checks." or "Return the strip to its original position.",function()
        if snooze>GetTime() then snooze=0 else db.x,db.y=nil,nil; M.drag(strip,db,0,264) end
        update()
      end}
    elseif M.active.pvp then
      toggle(MRFCharacter.pvp,"alerts","PvP Watch","Enables targeting samples and the PvP warning strip.")
      cycle("pressure","Visible opponents targeting you",{1,2,3,4,5},"+")
      cycle("attackerRows","Attacker detail rows",{0,1,2,3},"")
      toggle(db,"marked","Nemesis priority","A marked opponent targeting you can bypass the count threshold.")
      toggle(db,"effects","Harmful effect warning","Show harmful effects during PvP even below the count threshold.")
      toggle(db,"attackerAge","Observed target time","Show sampled seconds for each visible player targeting you.")
      toggle(db,"attackerCasts","Casting opponents first","Show casts or channels from players targeting you. The spell destination is unknown.")
    else rows[1]={"PvP Watch disabled","Enable PvP Watch in Modules and reload."} end
    return rows,"Character settings    •    "..(v.tab==1 and "Supplies" or "PvP Watch"),"Shift-drag each strip to move it. Use Appearance to change the MRF theme."
  end
  M.actions.alerts=function()
    view=view or M.sheet("Alerts","MRF   /   HUD alerts",{"Supplies","PvP"},build)
    view.open()
  end
  C_Timer.NewTicker(2,function() if db.on or preview>0 or strip:IsShown() then update(); if preview<=GetTime() then preview=0 end end end)
end)

M.file("home",function()
  local pins=MRFCharacter.favorites or {}
  MRFCharacter.favorites=pins
  local db=MRFCharacter
  local names={"Leveling","PvP","Farming"}
  local orders={
    {"quests","plan","meter","routes","pvp","alerts","travel","scout","gear","goals","training","transit"},
    {"scout","pvp","alerts","gear","plan","meter","travel","goals","routes","training","quests","transit"},
    {"routes","meter","goals","travel","alerts","transit","quests","gear","plan","scout","training","pvp"}}
  local extra={routes={"meter","Farm routes"},gear={"plan","Bag upgrades"},scout={"pvp","PvP analysis"},training={"plan","Training"}}
  db.layouts=db.layouts or {}
  db.layout=db.layout or 1
  local function layout()
    local i=db.layout
    if not db.layouts[i] then
      local l={order={},hidden={}}
      for j,key in ipairs(orders[i]) do l.order[j]=key; if j>7 then l.hidden[key]=true end end
      db.layouts[i]=l
    end
    return db.layouts[i]
  end
  local view
  local recent=db.recentTools or {}
  db.recentTools=recent
  local function remember(key)
    for i=#recent,1,-1 do
      if recent[i]==key then table.remove(recent,i) end
    end
    table.insert(recent,1,key)
    if #recent>12 then table.remove(recent) end
  end

  local function searchRank(row,query)
    local title=row.searchTitle:lower()
    if title==query then return 4 end
    if title:find(query,1,true)==1 then return 3 end
    local text=(row[6].." "..title.." "..row[2]):lower()
    local titleMatch=true
    for token in query:gmatch("%S+") do
      if not text:find(token,1,true) then return end
      if not title:find(token,1,true) then titleMatch=false end
    end
    return titleMatch and 2 or 1
  end

  local function build(v)
    local rows={}
    local name,id=UnitClass("player")
    local top=M.classBadge(id,name).."    •    Level "..(R(UnitLevel,"player") or "?").."    •    "..(R(GetZoneText) or "")
    local l=layout()
    v.layout:SetText(names[db.layout].."   >")
    v.character:SetShown(v.tab==1 or v.tab==2 or v.tab==5)
    v.reset:SetShown(v.tab==4)
    v.layout:SetShown(v.tab==1 or v.tab==4)
    v.search:SetShown(v.tab==3)
    v.clear:SetShown(v.tab==3)
    v.firstTool=nil
    if v.tab==4 then
      for i,key in ipairs(l.order) do
        local alt=extra[key]
        local m=M.byID[alt and alt[1] or key]
        rows[i]={M.icon(m.icon)..i..".  "..(alt and alt[2] or m.title).."     "..(l.hidden[key] and "Hidden" or "|cff9ad873Shown|r"),
          M.active[m.id] and "Click to move up. Right-click to show or hide." or "Module disabled. Enable it in Modules to display this widget.",function(mouse)
            if mouse=="RightButton" then l.hidden[key]=not l.hidden[key] or nil; return end
            local pos=i==1 and #l.order or i-1
            table.remove(l.order,i); table.insert(l.order,pos,key); v.page=math.ceil(pos/7)
          end}
      end
      return rows,"Editing "..names[db.layout].."    •    Changes saved automatically","Moving the first widget sends it to the end. Reset affects this layout only."
    end
    local position={}
    for i,key in ipairs(l.order) do position[key]=i end
    local function tool(k,key,title,note,open)
      if v.tab==1 and l.hidden[key] then return end
      if not M.active[k] or (v.tab==2 and not pins[key]) then return end
      local m=M.byID[k]
      rows[#rows+1]={M.icon(m.icon)..(pins[key] and "|cffffd166* |r" or "")..(title or m.title),note or m.description,function(mouse)
        if mouse=="RightButton" then pins[key]=not pins[key] or nil; return end
        v.search:ClearFocus()
        remember(key)
        v.frame:Hide()
        if open then open() else M.action(k) end
      end,nil,position[key],key,searchTitle=title or m.title}
    end
    tool("plan","training","Training","Class priorities and visible trainer offers.",function() M.buildOpen(4) end)
    tool("plan","gear","Bag upgrades","Review stats, enchants and sources.",M.gearOpen)
    if v.tab==1 then
      local free,low=R(M.supplies)
      local xp,cap=R(UnitXP,"player"),R(UnitXPMax,"player")
      if xp and cap and cap>0 then top=top..("    •    %.1f%% XP"):format(xp*100/cap) end
      local q=R(M.questFocus)
      tool("pvp","scout","PvP analysis","Observed cooldowns, audio and match trends.",M.scoutOpen)
      tool("quests","quests",q and q.title or "Quest Desk",q and q.next or R(M.questStats))
      tool("plan","plan",nil,(free or "?").." slots free    •    Gear "..(low or "?").."%    •    "..(M.levelPath and M.levelPath.title or "Review talents"))
      if M.active.meter then
        local s=MRFCharacter.meter
        tool("meter","meter",nil,s.pending and (s.pending.title.."    •    "..s.pending.kills.." kills    •    "..s.pending.count.." items") or #s.saved.." saved runs")
        tool("meter","routes","Farm routes","Rank saved runs by missing goals, XP, gold or items.",M.routesOpen)
      end
      if M.active.pvp then
        local p=MRFCharacter.pvp
        local n=0
        for _,r in pairs(p.rivals) do if r.star then n=n+1 end end
        tool("pvp","pvp",nil,n.." marked    •    "..((p.bg.fights or 0)+(p.world.fights or 0)).." encounters    •    Alerts "..(p.alerts and "on" or "off"))
      end
      local line=R(M.supplyWarnings)
      tool("alerts","alerts",nil,(MRFCharacter.hudAlerts and MRFCharacter.hudAlerts.on and "Strip on" or "Strip off").."    •    "..(line and line~="" and line or "No warnings"))
      tool("travel","travel",nil,R(M.guide))
      tool("goals","goals")
      tool("transit","transit")
      table.sort(rows,function(a,b) return a[5]<b[5] end)
    else
      tool("home","audit","Addon audit","Review loaded addons and overlaps.",M.auditOpen)
      tool("pvp","command","PvP Command Center","Control effects, defensive spells and fight review.",M.commandOpen)
      tool("meter","economy","Economy","Shopping, price history and farming heatmaps.",M.economyOpen)
      tool("plan","guide","Class field guide","Role, preparation, dungeons and pets.",M.fieldGuide)
      if M.levelPath then tool("plan","builds","Leveling builds",M.levelPath.title,M.buildOpen) end
      tool("pvp","scout","PvP analysis","Observed cooldowns, audio and match trends.",M.scoutOpen)
      tool("meter","runs","Run library","Compare repeat farms, protect runs and export data.",M.runsOpen)
      tool("pvp","intel","Battlefield intelligence","Heatmaps, revenge and class matchups.",M.intelOpen)
      tool("home","feats","Personal milestones","Leveling, farming and PvP records.",function() M.intelOpen(5) end)
      tool("home","updates","Update Watch","Review versions, changes and borrowed sources.",M.updatesOpen)
      tool("pvp","radar","Threat radar","Visible players, marked rivals and recent threats.",M.radarOpen)
      tool("plan","coach","Class coach","Review your next talent, training and bag comparisons.",M.coachOpen)
      tool("meter","profit","Farm comparison","Compare locations at current and historical prices.",function() M.economyOpen(5) end)
      tool("pvp","trends","PvP trends","Recent matchups, repeat opponents and defensive review.",M.trendsOpen)
      tool("plan","roadmap","Progression roadmap","Level goals and equipment priorities.",M.roadmapOpen)
      tool("meter","craft","Crafting desk","Compare planned crafts, materials and price watches.",M.craftOpen)
      tool("hud","dockSettings","Field Dock settings","Choose compact shortcuts and context.",M.dockSettings)
      tool("pvp","battle","Battle reports","Match history, rival locations and observed spells.",M.battleOpen)
      tool("meter","shop","Shopping list","Plan purchases and find recorded farms.",function() M.craftOpen(4) end)
      tool("pack","pack","Bag Desk","Search bags, review vendor value and check supply targets.",M.packOpen)
      tool("home","review","Reports","Wealth history, farming forecasts, PvP and startup timings.",M.reviewOpen)
      tool("home","center","Operations center","Bank, transfers, loadouts, battle recaps, heatmaps and hunts.",M.centerOpen)
      tool("home","hub","Adventure hub","Account snapshots, rival timelines, wishlist and gathering.",M.hubOpen)
      tool("home","today","Field desk","Daily priorities, War Room, saved circuits and costs.",M.deskOpen)
      tool("home","character","Character","Gear, talents, professions and progress.",M.characterOpen)
      tool("home","errands","Errand planner","Combine planned turn-ins and supply stops in one trip.",M.errandsOpen)
      tool("travel","triptasks","Trip tasks","Review turn-ins and supply goals independently of visits.",M.tripTasksOpen)
      tool("home","tripshopping","Trip shopping","Check saved vendor lists against current bags and prices.",M.tripShoppingOpen)
      tool("home","world","World atlas","Quest, transport, vendor and farming pins.",M.worldOpen)
      tool("meter","workshop","Workshop","Crafting chains and past margins.",M.workshopOpen)
      tool("pvp","stats","PvP statistics","Final blows, attributed deaths and nemesis records.",M.statsOpen)
      tool("plan","tree","Talent tree","View live ranks and plan targets.",M.showTree)
      tool("meter","routes","Farm routes","Review saved farm stops.",M.routesOpen)
      tool("meter","runcompare","Run comparison","Compare two runs by gains, loot and zone time.",M.runCompareOpen)
      tool("meter","runjournal","Run journal","Find and annotate saved sessions or repeat a tagged farm.",function() M.runsOpen(5) end)
      tool("meter","farmpace","Live zone pace","Compare current leveling and material pace with saved sessions.",M.farmPaceOpen)
      tool("meter","farmzones","Farm zones","Compare saved XP, gold and material yields by zone.",M.farmZonesOpen)
      tool("meter","drops","Drop explorer","Inspect drops for your current target.",M.dropOpen)
      tool("pvp","rival","Nemesis profile","Select a hostile player first.",M.rivalOpen)
      for _,m in ipairs(M.list) do if m.id~="home" and m.action then tool(m.id,m.id) end end
      tool("plan","dungeonprep","Dungeon prep","Open group tools, dungeon loot and encounter reminders.",function() M.fieldGuide(3) end)
      tool("home","readiness","Readiness","Adventure, dungeons, PvP and farming readiness with a saved action queue.",M.readinessOpen)
      tool("home","actionnext","Next queued action","Open the first unfinished action from an enabled tool.",M.nextQueuedAction)
      tool("plan","dungeonreview","Dungeon loot review","Compare gear and inspect current sources for an item.",M.dungeonLootOpen)
      tool("plan","dungeontargets","Dungeon loot targets","Open the Wishlist dungeon and boss views.",M.dungeonTargetsOpen)
      tool("plan","dungeonpriority","Priority dungeon targets","Review marked Wishlist upgrades before a run.",function() M.dungeonTargetsOpen(7) end)
      tool("plan","classkit","Class supply kit","Check carried class supplies and personal restock targets.",function() M.fieldGuide(6) end)
      tool("plan","classrestock","Class kit restock","Review kit shortages, auction estimates and farm suggestions.",function() M.fieldGuide(7) end)
      if M.active.recipes then
        tool("meter","recipecheck","Recipe check","Compare profession materials and plan bag shortages.",function() M.workshopOpen(nil,5) end)
      end
      tool("quests","questwatch","Watched quests","Review quest objectives and ready turn-ins.",function() M.actions.quests("Watched") end)
      tool("pvp","pvpreview","PvP period review","Compare recent and preceding results by rival, class or zone.",M.pvpReviewOpen)
      tool("meter","itemsources","Creature drop sources","Find which creatures may drop an item using local receipts and QuestieDB.",M.itemDropOpen)
      tool("home","materialprojects","Material projects","Plan a batch, check bank stock and find material sources.",M.materialProjectOpen)
      tool("meter","projectruns","Project runs","Review live and saved receipts for the active material project.",function() M.materialProjectOpen(5) end)
    end
    if v.tab==3 then
      local query=(v.search:GetText() or ""):lower():match("^%s*(.-)%s*$"):gsub("%s+"," ")
      if query~="" then
        local ranked={}
        for i,row in ipairs(rows) do
          local score=searchRank(row,query)
          if score then ranked[#ranked+1]={row=row,score=score,index=i} end
        end
        table.sort(ranked,function(a,b)
          if a.score~=b.score then return a.score>b.score end
          return a.index<b.index
        end)
        rows={}
        for i,result in ipairs(ranked) do rows[i]=result.row end
        v.firstTool=rows[1] and rows[1][3]
      end
      if #rows==0 then rows[1]={"No active tools match","Try a shorter search or check which modules are enabled."} end
      return rows,top,"Search names and descriptions. Enter opens the first match. Right-click pins a favorite."
    elseif v.tab==5 then
      local byKey,ordered={},{}
      for _,row in ipairs(rows) do byKey[row[6]]=row end
      for _,key in ipairs(recent) do if byKey[key] then ordered[#ordered+1]=byKey[key] end end
      if #ordered==0 then ordered[1]={"No tools opened from Dashboard yet","Tools you open here appear in this list.",function() v.select(3) end} end
      return ordered,top,"Recent tools are saved for this character. Right-click pins a favorite."
    end
    if #rows==0 then rows[1]={"No tools here yet","Click for all active tools. Right-click any tool to pin it.",function() v.select(3) end} end
    return rows,top,"Click to open. Right-click to pin or unpin for this character. Modules controls availability."
  end
  M.actions.home=function(tab,query)
    if not view then
      view=M.sheet("Home","MRF   /   Dashboard",{"Overview","Favorites","All tools","Layout","Recent"},build)
      view.search=M.entry(view.frame,280,489,221,64)
      view.search:SetText("")
      view.search:SetScript("OnTextChanged",function(_,user)
        if user and view.tab==3 then view.page=1; view.refresh() end
      end)
      view.search:SetScript("OnEnterPressed",function(self)
        self:ClearFocus()
        if view.firstTool then view.firstTool("LeftButton") end
      end)
      view.clear=M.btn(view.frame,512,489,78,"Clear",function()
        view.search:SetText("")
        view.search:SetFocus()
        view.select(3)
      end)
      M.btn(view.frame,332,13,122,"Readiness",function() view.frame:Hide(); M.readinessOpen() end)
      view.character=M.btn(view.frame,457,489,135,"Character",function() view.frame:Hide(); M.characterOpen() end)
      view.layout=M.btn(view.frame,278,489,170,"",function() db.layout=db.layout%3+1; view.select(view.tab) end)
      view.reset=M.btn(view.frame,465,489,125,"Reset layout",function() db.layouts[db.layout]=nil; view.select(4) end)
      local elapsed=0
      view.frame:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=3 then
          elapsed=0
          if view.tab==1 and view.frame:IsVisible() then view.refresh() end
        end
      end)
    end
    if tab==3 then view.search:SetText(query or "") end
    view.open(tab or 1)
    if tab==3 then view.search:SetFocus() end
  end
  function M.toolFinder() M.actions.home(3) end
end)
