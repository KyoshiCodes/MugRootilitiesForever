local _,M=...
local R=M.read
function M.compactDock(parent,db)
  local panel=CreateFrame("Frame",nil,parent)
  panel:SetPoint("TOPLEFT",0,-32); panel:SetSize(310,154); panel:EnableMouse(true)
  local _,class=UnitClass("player")
  local summary=M.flat(panel,10,8,290,"GameFontHighlightSmall")
  local profiles={"Journey","Battle","Farming"}
  local defaults={{1,2,3,4,5,6},{7,8,9,10,11,12},{13,14,15,16,17,18}}
  local tools={
    {"Quests","quests"},{"Roadmap","plan","roadmapOpen"},{"Goals","goals"},
    {"Travel","travel"},{"Coach","plan","coachOpen"},{"Transit","transit"},
    {"Radar","pvp","radarOpen"},{"Trends","pvp","trendsOpen"},{"Reports","pvp","battleOpen"},
    {"Last kill","pvp","statsOpen",2},{"Rivals","pvp","intelOpen",2},{"Command","pvp","commandOpen"},
    {"Meter","meter"},{"Shopping","meter","craftOpen",4},{"Routes","meter","routesOpen"},
    {"Craft","meter","craftOpen"},{"Prices","meter","economyOpen",2},{"Runs","meter","runsOpen"},
    {"Discord","guild"},{"Music","music"},{"Hunter","hunter"},{"Home","home"},{"Editor","editor"},
    {"Gear","plan","gearOpen"},{"Talents","plan","showTree"},{"Recipes","recipes"},{"World","home","worldOpen"},{"Character","home","characterOpen"},{"Workshop","meter","workshopOpen"},
    {"Today","home","deskOpen",1},{"War Room","home","deskOpen",3},{"Circuit","home","deskOpen",4},{"Stock","home","deskOpen",5},
    {"Hub","home","hubOpen",1},{"Timeline","home","hubOpen",4},{"Wishlist","home","hubOpen",5},{"Harvest","home","hubOpen",6},
    {"Center","home","centerOpen",1},{"Recap","home","centerOpen",5},{"Heatmap","home","centerOpen",6},
    {"Bag Desk","pack","packOpen"},{"Supplies","pack","packOpen",4},{"Supply Run","pack","supplyRunOpen"},
    {"Itinerary","travel","itineraryOpen"},{"Trip progress","travel","itineraryOpen",4},{"PvP HUD","pvp","kdOpen"},{"Last match","pvp","lastMatchOpen"},{"Loot","receipt","receiptOpen"},{"Rewards","plan","rewardOpen"},{"Turn-ins","plan","rewardOpen",4},
    {"Objectives","pvp","pvpProvidersOpen",1},{"Details recap","pvp","pvpProvidersOpen",2},
    {"Errands","home","errandsOpen"},{"Trip shop","home","tripShoppingOpen"},{"Trip tasks","travel","tripTasksOpen"},{"Task route","travel","tripTasksOpen",4},{"Farm zones","meter","farmZonesOpen"},{"Zone pace","meter","farmPaceOpen"},{"Run journal","meter","runsOpen",5},{"Run compare","meter","runCompareOpen"},{"Dungeon prep","plan","fieldGuide",3},{"Bag locations","pack","packOpen",6},{"Dungeon loot","plan","dungeonLootOpen"},{"Dungeon targets","plan","dungeonTargetsOpen"},
    {"Readiness","home","readinessOpen"},{"My queue","home","readinessOpen",5},{"Find tool","home","toolFinder"}
  }
  db.slots=db.slots or {{},{},{}}
  local buttons,tabs,view={},{}
  local function context()
    if db.page then return db.page end
    local _,kind=R(IsInInstance)
    if M.active.pvp and (kind=="pvp" or kind=="arena") then return 2 end
    if M.active.meter and M.dockRun() then return 3 end
    return 1
  end
  local function tool(p,i) return tools[db.slots[p][i] or defaults[p][i]] end
  local auto,watchHeader,queueButton,dungeonHeader,projectButton
  local watchRows,queueRows,dungeonRows={},{},{}
  local function drawWatch()
    local height=154
    local watched=db.watchQuests and M.active.quests and M.questWatchSnapshot()
    watchHeader:SetShown(not not watched)
    if watched then
      height=height+26
      watchHeader:SetText(("Watched quests    •    %d"):format(#watched))
    end
    for i,row in ipairs(watchRows) do
      local quest=watched and watched[i]
      row.quest=quest
      row.button:SetShown(quest~=nil)
      if quest then
        local label=quest.ready and "|cff90d470Turn in|r" or quest.failed and "Failed"
          or (quest.objectiveCount>0 and ("%d/%d"):format(quest.objectivesDone,quest.objectiveCount) or "Open")
        local color=MRFCharacter.questPin==quest.id and "|cff39dcff"
        row.title:SetText((color or "")..quest.title..(color and "|r" or ""))
        row.status:SetText(label)
        height=height+24
      end
    end
    local showQueue=db.showQueue and M.active.home
    queueButton:SetShown(not not showQueue)
    if showQueue then
      queueButton:ClearAllPoints()
      queueButton:SetPoint("TOPLEFT",8,-(height-4))
      queueButton:SetText(("My queue    •    %d actions"):format(M.readinessQueueCount()))
      height=height+28
    end
    local upcoming=showQueue and db.queuePreview and M.readinessQueuePreview(2) or {}
    for i,button in ipairs(queueRows) do
      local action=upcoming[i]
      button.action=action
      button:SetShown(action~=nil)
      if action then
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT",8,-(height-4))
        button:SetText(M.icon(action.icon,14)..action.title)
        height=height+24
      end
    end
    local dungeon,total={},0
    if db.dungeonLoot and M.active.plan and M.active.home then dungeon,total=M.dungeonPriorityPreview(2) end
    dungeonHeader:SetShown(total>0)
    if total>0 then
      dungeonHeader:ClearAllPoints()
      dungeonHeader:SetPoint("TOPLEFT",8,-(height-4))
      dungeonHeader:SetText(("Priority loot here    •    %d"):format(total))
      height=height+28
    end
    for i,button in ipairs(dungeonRows) do
      local target=dungeon[i]
      button.target=target
      button:SetShown(target~=nil)
      if target then
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT",8,-(height-4))
        button:SetText(M.icon(target.icon,14)..target.name)
        height=height+24
      end
    end
    local name,ready,materials
    if db.showProject and M.active.home then name,ready,materials=M.materialProjectProgress() end
    projectButton:SetShown(materials~=nil and materials>0)
    if materials and materials>0 then
      projectButton:ClearAllPoints()
      projectButton:SetPoint("TOPLEFT",8,-(height-4))
      projectButton:SetText(M.icon(134708,14)..("%s    •    %d / %d ready"):format(name,ready,materials))
      height=height+28
    end
    panel:SetHeight(height)
    if panel:IsVisible() then parent:SetHeight(32+height) end
    return height
  end

  local function draw()
    auto:SetText(db.page and "Auto" or "|cffb5ed78Auto|r")
    local p=context()
    local title=R(GetZoneText) or "Journey"
    if p==2 and M.active.pvp then
      local stats=MRFCharacter.pvp.stats
      title=("%d kills    •    %d deaths    •    %d streak"):format(stats.all.k or 0,stats.all.d or 0,stats.streak)
    elseif p==3 and M.active.meter then title=M.dockRun() or "Start a session in Meter"
    else title="Lv "..UnitLevel("player").."    •    "..title end
    summary:SetText(M.classBadge(class,title))
    for j,b in ipairs(tabs) do
      b:SetText(j==p and "|cffb5ed78"..profiles[j].."|r" or profiles[j])
    end
    for i,b in ipairs(buttons) do
      local t=tool(p,i)
      b.choice=t
      b:SetText(M.icon(M.byID[t[2]].icon,13)..t[1])
      b:SetEnabled(not not M.active[t[2]])
    end
    return drawWatch()
  end
  for i,title in ipairs(profiles) do
    tabs[i]=M.btn(panel,8+(i-1)*99,30,96,title,function() db.page=i; draw() end)
  end
  for i=1,6 do
    buttons[i]=M.btn(panel,8+((i-1)%3)*99,60+math.floor((i-1)/3)*29,96,"",function(self)
      if R(InCombatLockdown) then return end
      local t=self.choice
      if not M.active[t[2]] then return end
      if db.collapse then M.dock() end
      if t[3] then M[t[3]](t[4]) else M.action(t[2]) end
    end)
  end
  auto=M.btn(panel,8,119,96,"Auto",function() db.page=nil; draw() end)
  M.btn(panel,107,119,96,"Full dock",function() M.dock("full") end)
  M.btn(panel,206,119,96,"Configure",function() M.dockSettings() end)
  watchHeader=M.btn(panel,8,150,294,"Watched quests",function()
    if not R(InCombatLockdown) then M.actions.quests("Watched") end
  end)
  watchHeader:Hide()
  queueButton=M.btn(panel,8,150,294,"My queue",function()
    if not R(InCombatLockdown) and M.active.home then
      if db.collapse then M.dock() end
      M.readinessOpen(5)
    end
  end)
  queueButton:Hide()
  for i=1,2 do
    local button=M.btn(panel,8,150,294,"",function(self)
      if R(InCombatLockdown) or not self.action then return end
      local id=self.action.id
      if R(IsShiftKeyDown) then
        M.toggleQueuedCompletion(id)
        drawWatch()
      elseif M.openQueuedAction(id) and db.collapse then M.dock() end
    end)
    button:SetHeight(22)
    button:Hide()
    button:SetScript("OnEnter",function(self)
      if not self.action then return end
      GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
      GameTooltip:SetText(self.action.title)
      GameTooltip:AddLine("Click to open. Shift-click to mark done.",1,1,1,true)
      GameTooltip:Show()
    end)
    button:SetScript("OnLeave",function() GameTooltip:Hide() end)
    queueRows[i]=button
  end
  for i=1,3 do
    local button=M.control(panel)
    button:SetPoint("TOPLEFT",8,-(176+(i-1)*24))
    button:SetSize(294,22)
    button:RegisterForClicks("LeftButtonUp","RightButtonUp")
    local row={button=button,title=M.flat(button,7,5,222,"GameFontHighlightSmall"),
      status=M.flat(button,234,5,54,"GameFontHighlightSmall")}
    row.status:SetJustifyH("RIGHT")
    watchRows[i]=row
    button:Hide()
    button:SetScript("OnClick",function(_,mouse)
      if R(InCombatLockdown) or not row.quest then return end
      if mouse=="RightButton" then M.actions.quests("Watched")
      else M.pinWatchedQuest(row.quest.id); drawWatch() end
    end)
    button:SetScript("OnEnter",function()
      if not row.quest then return end
      GameTooltip:SetOwner(button,"ANCHOR_RIGHT")
      GameTooltip:SetText(row.quest.title)
      GameTooltip:AddLine(row.quest.next,1,1,1,true)
      GameTooltip:AddLine("Click to toggle the dock pin. Right-click for the watchlist.",.7,.9,1,true)
      GameTooltip:Show()
    end)
    button:SetScript("OnLeave",function() GameTooltip:Hide() end)
  end
  dungeonHeader=M.btn(panel,8,150,294,"Priority loot here",function()
    if not R(InCombatLockdown) and M.active.plan and M.active.home then
      if db.collapse then M.dock() end
      M.dungeonTargetsOpen(7)
    end
  end)
  dungeonHeader:Hide()
  for i=1,2 do
    local button=M.btn(panel,8,150,294,"",function(self)
      local target=self.target
      if not target or R(InCombatLockdown) or not M.active.plan then return end
      if db.collapse then M.dock() end
      M.dungeonLootOpen(target.id)
    end)
    button:SetHeight(22)
    button:Hide()
    button:SetScript("OnEnter",function(self)
      local target=self.target
      if not target then return end
      GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
      if target.link then GameTooltip:SetHyperlink(target.link) else GameTooltip:SetText(target.name) end
      GameTooltip:AddLine(target.wish.detail or "Journal source",1,.85,.4,true)
      GameTooltip:AddLine(target.state.."    •    Click for Loot Review.",1,1,1,true)
      GameTooltip:Show()
    end)
    button:SetScript("OnLeave",function() GameTooltip:Hide() end)
    dungeonRows[i]=button
  end
  projectButton=M.btn(panel,8,150,294,"Material project",function()
    if not R(InCombatLockdown) and M.active.home then
      if db.collapse then M.dock() end
      M.materialProjectOpen(2)
    end
  end)
  projectButton:Hide()
  local elapsed=0
  panel:SetScript("OnUpdate",function(_,dt)
    elapsed=elapsed+dt
    if elapsed>=2 then elapsed=0; draw() end
  end)
  function M.setDockWatchedQuests(show)
    if R(InCombatLockdown) then return end
    db.watchQuests=show or nil
    draw()
  end
  local function build(v)
    local p=v.tab
    local rows={}
    for i=1,6 do
      local t=tool(p,i)
      rows[i]={M.icon(M.byID[t[2]].icon)..i.."    •    "..t[1],M.byID[t[2]].title.."    •    "..(M.active[t[2]] and "Enabled" or "Module off"),function(mouse)
        local n=db.slots[p][i] or defaults[p][i]
        db.slots[p][i]=(n-1+(mouse=="RightButton" and -1 or 1))%#tools+1
        draw()
      end}
    end
    if M.active.quests then
      rows[8]={db.watchQuests and "Watched quests on dock    •    On" or "Watched quests on dock    •    Off",
        "Show up to three watched quests below the compact shortcuts.",function()
          M.setDockWatchedQuests(not db.watchQuests)
        end}
    end
    rows[7]={db.collapse and "Fold after launching a tool" or "Keep dock open after launching","Click to change this for all three pages.",function() db.collapse=not db.collapse end}
    if M.active.home then
      rows[#rows+1]={db.showQueue and "Action queue on dock    •    On" or "Action queue on dock    •    Off",
        "Show a compact queue shortcut under the other dock controls.",function()
          db.showQueue=not db.showQueue or nil
          draw()
        end}
      rows[#rows+1]={db.queuePreview and "Next actions on dock    •    On" or "Next actions on dock    •    Off",
        "Preview up to two unfinished actions from enabled tools.",function()
          db.queuePreview=not db.queuePreview or nil
          if db.queuePreview then db.showQueue=true end
          draw()
        end}
    end
    if M.active.plan and M.active.home then
      rows[#rows+1]={db.dungeonLoot and "Dungeon priority preview    •    On" or "Dungeon priority preview    •    Off",
        "Show up to two priority loot targets in the current instance.",function()
          db.dungeonLoot=not db.dungeonLoot or nil
          draw()
        end}
    end
    if M.active.home then
      rows[#rows+1]={db.showProject and "Material project shortcut    •    On" or "Material project shortcut    •    Off",
        "Show readiness for the active material project.",function()
          db.showProject=not db.showProject or nil
          draw()
        end}
    end
    return rows,"Compact dock    •    "..profiles[p].."    •    Six shortcuts","Click to cycle forward, right-click to go back. Auto follows battlegrounds, then active farms."
  end
  function M.dockSettings()
    if not view then
      view=M.sheet("QuickDock","MRF   /   Field Dock",profiles,build)
      M.btn(view.frame,275,489,118,"Reset page",function() db.slots[view.tab]={}; draw(); view.refresh() end)
      M.btn(view.frame,399,489,94,"Compact",function() view.frame:Hide(); M.dock("compact") end)
      M.btn(view.frame,499,489,94,"Full dock",function() view.frame:Hide(); M.dock("full") end)
    end
    view.open(context())
  end
  return panel,draw
end
