local _,M=...
local panel,picker,selected,layouts,layoutInput,layoutRows,rules,ruleRows,ruleMode,ruleStatus
local editActive=false
local buttons,quickLayouts={},{}
local editButton,density,reset,layoutButton,autoButton,holdLabel,shownIndex
local hold,holdChoice,holdPanel
local holdActions={}
local holdOptions={
  {label="1 min",seconds=60},
  {label="5 min",seconds=300},
  {label="10 min",seconds=600},
  {label="Until resumed"},
}
local function combat()
  return InCombatLockdown and InCombatLockdown()
end

local defaults={"home","quests","plan","pack","projects","meter","pvp","editor"}
local tools={
  home={note="Overview and next actions"},
  quests={note="Tracked objectives and routes"},
  plan={note="Talents, leveling and equipment"},
  pack={note="Supplies and carried items"},
  meter={note="Start a run or review pickups"},
  pvp={note="Threats, encounters and rivals"},
  editor={note="Move, scale and filter HUD widgets"},
  class={note="Readiness for your class"},
  goals={note="Tracked items, recipes and hunts"},
  hunter={note="Ammo, pet care and beast tools"},
  receipt={note="Recent pickups and goal progress"},
  style={note="Theme, accent and panel scale"},
  transit={note="Boat and zeppelin departures"},
  travel={note="Leveling progress and directions"},
  alerts={note="Supplies and PvP warning thresholds"},
  projects={module="home",title="Material Projects",note="Lists and material sources",open=function() M.materialProjectOpen() end},
  projectRuns={module="home",title="Project Runs",note="Loot receipts by project",open=function() M.materialProjectOpen(5) end},
  ready={module="home",title="Readiness",note="Check what to do next",open=function() M.readinessOpen() end},
  inventory={module="home",title="Item Locations",note="Find items across bags and banks",open=function() M.itemLocationSearch("") end},
  dock={module="hud",title="Field Dock Settings",note="Configure dock rows and shortcuts",open=function() M.dockSettings() end},
  overlap={module="editor",title="HUD Overlap Review",note="Find possible duplicate displays",open=function() M.auditOpen(5) end},
  hidden={module="editor",title="Hidden HUD",note="Review and restore hidden displays",open=function() M.auditOpen(6) end},
  hudSets={module="editor",title="HUD Comparison Sets",note="Recall saved groups of hidden displays",open=function() M.auditOpen(7) end},
  consolidate={module="editor",title="Addon Consolidation",note="Review coverage and migration gaps",open=function() M.consolidationOpen() end},
  nativeNav={module="travel",title="MRF Navigation",note="Manage the local waypoint and HUD",open=function() M.nativeNavigationOpen() end},
  priceDesk={module="meter",title="Price Desk",note="Save independent item price estimates",open=function() M.priceDeskOpen() end},
  tradeDesk={module="trade",note="Crafting, prices and a local trade ledger"},
  recruit={note="Nearby guild candidates and manual invitations"},
  favoriteSet={module="editor",title="Favorite HUD Set",note="Preview your favorite saved group",open=function() M.previewFavoriteHudSet() end},
  dungeon={module="plan",title="Dungeon Preparation",note="Group finder, journal and gear targets",open=function() M.fieldGuide(3) end},
  gear={module="plan",title="Equipment Upgrades",note="Compare upgrades and their sources",open=function() M.gearOpen() end},
  workshop={module="meter",title="Workshop",note="Recipe scans and craft plans",open=function() M.workshopOpen() end},
  drops={module="meter",title="Drop Explorer",note="Creature sources and observed loot",open=function() M.dropOpen() end},
  runs={module="meter",title="Run Library",note="Saved runs and comparisons",open=function() M.runsOpen() end},
  economy={module="meter",title="Economy",note="Trade costs and session value",open=function() M.economyOpen() end},
  radar={module="pvp",title="Threat Radar",note="Nearby enemies and recent targeting",open=function() M.radarOpen() end},
  itinerary={module="travel",title="Itineraries",note="Saved routes and travel tasks",open=function() M.itineraryOpen() end},
}
local ordered={}
for key,tool in pairs(tools) do
  local module=M.byID[tool.module or key]
  tool.module=module.id
  tool.title=tool.title or module.title
  tool.icon=module.icon
  ordered[#ordered+1]=key
end
table.sort(ordered,function(a,b) return tools[a].title<tools[b].title end)
local function store()
  local value=MRFCharacter.launcher
  if type(value)~="table" then
    value={}
    MRFCharacter.launcher=value
  end
  if type(value.layouts)~="table" then
    value.layouts={{slots=value.slots,compact=value.compact}}
    value.slots,value.compact=nil,nil
  end
  local active=value.active
  if active~=1 and active~=2 and active~=3 then value.active=1 end
  return value
end

local function heldLayout(value)
  if value.auto and hold and (not hold.ends or GetTime()<hold.ends) then return hold.index end
end

local function holdOption(value)
  return holdOptions[value.holdLength] and value.holdLength or 2
end

local function holdDeadline(value)
  local seconds=holdOptions[holdOption(value)].seconds
  return seconds and GetTime()+seconds or nil
end

local function remainingHold()
  if not hold.ends then return "No timer" end
  local remaining=math.ceil(math.max(0,hold.ends-GetTime()))
  return ("%d:%02d"):format(math.floor(remaining/60),remaining%60)
end

local function paintHold(value)
  local held=heldLayout(value)
  autoButton:SetText(held and "|cffe6a23cAuto: Held|r" or value.auto and "Auto: On" or "Auto: Off")
  holdLabel:SetText(held and remainingHold() or "")
end

local function contextLayout(value)
  if not value.auto then return value.active end
  local held=heldLayout(value)
  if held then return held,"hold",true end
  local _,instance=M.read(IsInInstance)
  local assigned=value.rules or {}
  local key
  if instance=="pvp" or instance=="arena" then
    key="pvp"
  elseif (instance=="party" or instance=="raid") and assigned.dungeon and value.layouts[assigned.dungeon] then
    key="dungeon"
  else
    local _,_,recording=M.read(M.active.meter and M.meterPendingRun)
    key=recording and "farming" or "general"
  end
  local index=assigned[key]
  local matched=index and value.layouts[index]
  return matched and index or value.active,key,not not matched
end

local function selectManual(index)
  local value=store()
  value.active,value.auto,shownIndex=index,nil,index
  hold=nil
end

local function prefs()
  local value=store()
  local index=shownIndex or value.active
  local layout=value.layouts[index]
  if type(layout)~="table" then
    layout={}
    value.layouts[index]=layout
  end
  if type(layout.slots)~="table" then layout.slots={unpack(defaults)} end
  return layout
end

local function layoutName(index,layout)
  return layout and layout.name or "Layout "..index
end
local function accessible(tool)
  return tool and M.active[tool.module]
end
local function reason(tool)
  return "Enable "..M.byID[tool.module].title.." in Modules"
end

local function refresh()
  local settings=prefs()
  local value=store()
  local compact=settings.compact
  local height=compact and 38 or 55
  local step=height+10
  for i,card in ipairs(buttons) do
    local tool=tools[settings.slots[i]]
    local active=accessible(tool)
    local button=card.button
    button:ClearAllPoints()
    button:SetPoint("TOPLEFT",16+296*((i-1)%2),-59-step*math.floor((i-1)/2))
    button:SetHeight(height)
    button:SetEnabled(not not (editActive or active))
    card.icon:SetTexture(tool and tool.icon or 134400)
    card.title:SetText((editActive and i..". " or "")..(tool and tool.title or "Empty slot"))
    card.title:SetTextColor(1,1,1,(active or editActive) and 1 or .55)
    card.title:ClearAllPoints()
    card.title:SetPoint("TOPLEFT",49,compact and -12 or -8)
    card.note:SetText(tool and (active and tool.note or ("[LOCKED] "..reason(tool))) or "")
    card.note:SetShown(not compact)
  end
  panel:SetHeight(59+step*4+37)
  editButton:SetText(editActive and "Done editing" or "Edit shortcuts")
  density:SetText(compact and "Roomier cards" or "Compact cards")
  reset:SetShown(editActive)
  layoutButton:SetText(layoutName(shownIndex or value.active,settings).."  >")
  paintHold(value)
  for i,quick in ipairs(quickLayouts) do
    local active=(shownIndex or value.active)==i
    quick.marker:SetShown(active)
    quick.label:SetTextColor(1,1,1,value.layouts[i] and 1 or .55)
  end
end

local function show()
  refresh()
  panel:Show()
end
local function finishPicker()
  picker.frame:Hide()
  show()
end

local function refreshLayouts()
  local value=store()
  for i,row in ipairs(layoutRows) do
    local layout=value.layouts[i]
    local active=(shownIndex or value.active)==i
    row.pick:SetText(layoutName(i,layout)..(active and "  (active)" or ""))
    row.pick:SetEnabled(not active)
    row.mark:SetShown(active)
    row.copy:SetShown(not layout)
    local total=0
    for j=1,#defaults do
      if layout and layout.slots and tools[layout.slots[j]] then total=total+1 end
    end
    row.note:SetText(layout and (total.." shortcuts   •   "..(layout.compact and "Compact" or "Roomy")) or "Start with defaults or copy your active layout.")
  end
  layoutInput:SetText(prefs().name or "")
end

local contexts={
  {"general","General","Used when a more specific activity does not apply."},
  {"farming","Recording a run","Used during a Session Meter recording when no instance rule takes priority."},
  {"pvp","Battleground or arena","Takes priority over Session Meter recordings."},
  {"dungeon","Dungeon or raid","When assigned, takes priority over an active recording in a group instance."},
}

local function contextStatus(value)
  local index,key,matched=contextLayout(value)
  if key=="hold" then
    return "Temporary hold  •  "..remainingHold().."  →  "..layoutName(index,value.layouts[index])
  end
  local label="Manual"
  for _,context in ipairs(contexts) do if context[1]==key then label=context[2]; break end end
  if key and not matched then label=label.."  •  Manual fallback" end
  return label.."  →  "..layoutName(index,value.layouts[index])
end

local function refreshRules()
  local value=store()
  ruleMode:SetText(value.auto and "Context switching: On" or "Context switching: Off")
  ruleStatus:SetText(contextStatus(value))
  holdChoice:SetText("Hold length: "..holdOptions[holdOption(value)].label)
  for i,context in ipairs(contexts) do
    local index=value.rules and value.rules[context[1]]
    ruleRows[i]:SetText(index and value.layouts[index] and layoutName(index,value.layouts[index]) or "Manual layout")
  end
end

local function openRules()
  if combat() then return end
  panel:Hide()
  if layouts then layouts:Hide() end
  if not rules then
    rules=M.panel("LauncherRules","MRF   /   Auto layout rules",370)
    ruleRows={}
    for i,context in ipairs(contexts) do
      local y=64+(i-1)*58
      M.flat(rules,20,y,300):SetText(context[2])
      M.flat(rules,20,y+22,568,"GameFontHighlightSmall"):SetText(context[3])
      local button=M.btn(rules,399,y-3,195,"",function(_,mouse)
        if combat() then return end
        local value=store()
        value.rules=value.rules or {}
        local key=context[1]
        local index=value.rules[key] or 0
        local step=mouse=="RightButton" and -1 or 1
        repeat index=(index+step)%4 until index==0 or value.layouts[index]
        value.rules[key]=index~=0 and index or nil
        refreshRules()
      end)
      button:RegisterForClicks("LeftButtonUp","RightButtonUp")
      ruleRows[i]=button
    end
    ruleStatus=M.flat(rules,20,281,568,"GameFontNormal")
    ruleMode=M.btn(rules,16,305,198,"",function()
      if combat() then return end
      local value=store()
      value.auto=not value.auto or nil
      hold=nil
      refreshRules()
    end)
    holdChoice=M.btn(rules,225,305,207,"",function(_,mouse)
      if combat() then return end
      local value=store()
      local step=mouse=="RightButton" and -1 or 1
      value.holdLength=(holdOption(value)-1+step)%#holdOptions+1
      refreshRules()
    end)
    holdChoice:RegisterForClicks("LeftButtonUp","RightButtonUp")
    M.btn(rules,448,305,146,"Back to launcher",function()
      if combat() then return end
      rules:Hide()
      editActive=false
      shownIndex=contextLayout(store())
      show()
    end)
    M.flat(rules,20,343,567,"GameFontHighlightSmall"):SetText("Click a rule to cycle saved layouts. Right-click to go back.")
  end
  refreshRules()
  rules:Show()
end

local function openLayouts()
  if combat() then return end
  prefs()
  panel:Hide()
  if not layouts then
    layouts=M.panel("LauncherLayouts","MRF   /   Launcher layouts",315)
    layoutRows={}
    M.btn(layouts,351,14,108,"Auto rules",openRules)
    for i=1,3 do
      local y=60+(i-1)*62
      local pick=M.btn(layouts,16,y,205,"",function()
        if combat() then return end
        selectManual(i)
        editActive=false
        layouts:Hide()
        show()
      end)
      local copy=M.btn(layouts,426,y,168,"Copy active here",function()
        if combat() then return end
        local value=store()
        if value.layouts[i] then return end
        local source,slots=prefs(),{}
        for j=1,#defaults do slots[j]=source.slots[j] or false end
        value.layouts[i]={slots=slots,compact=source.compact}
        selectManual(i)
        editActive=false
        layouts:Hide()
        show()
      end)
      layoutRows[i]={pick=pick,copy=copy,mark=M.selection(pick),
        note=M.flat(layouts,22,y+31,568,"GameFontHighlightSmall")}
    end
    M.flat(layouts,20,260,125):SetText("Active layout name")
    layoutInput=M.entry(layouts,151,253,144,12)
    local function rename()
      if combat() then return end
      local name=layoutInput:GetText():gsub("[|%c]",""):match("^%s*(.-)%s*$")
      prefs().name=name~="" and name or nil
      layoutInput:ClearFocus()
      refreshLayouts()
    end
    layoutInput:SetScript("OnEnterPressed",rename)
    M.btn(layouts,304,253,130,"Save name",rename)
    M.btn(layouts,448,253,146,"Back to launcher",function() layouts:Hide(); show() end)
  end
  refreshLayouts()
  layouts:Show()
end
local function switchLayout(index,temporary)
  if combat() then return end
  local value=store()
  if temporary and not value.auto then
    M.say("Turn on Auto before holding a launcher layout.")
    return
  end
  if not value.layouts[index] then openLayouts(); return end
  if temporary then
    hold={index=index,ends=holdDeadline(value)}
    shownIndex=index
  else selectManual(index) end
  if picker then picker.frame:Hide() end
  if layouts then layouts:Hide() end
  editActive=false
  show()
end

local function choose(key)
  if combat() then return end
  local slots=prefs().slots
  if key then
    for i=1,#defaults do
      if i~=selected and slots[i]==key then slots[i]=slots[selected]; break end
    end
  end
  slots[selected]=key or false
  finishPicker()
end

local function configure(slot)
  if combat() then return end
  if not picker then
    picker=M.sheet("LauncherSetup","MRF   /   Choose shortcut",{"Available","All tools"},function(v)
      local rows={}
      local query=v.input:GetText():lower():match("^%s*(.-)%s*$")
      local slots=prefs().slots
      for _,key in ipairs(ordered) do
        local tool=tools[key]
        local active=accessible(tool)
        if (active or v.tab==2) and (tool.title.." "..tool.note):lower():find(query,1,true) then
          local location
          for i=1,#defaults do if slots[i]==key then location=i; break end end
          local detail=active and tool.note or reason(tool)
          if location then detail=detail.."   •   Slot "..location end
          rows[#rows+1]={M.icon(tool.icon)..tool.title,detail,function() choose(key) end}
        end
      end
      if #rows==0 then rows[1]={"No matching tools","Try a different search or choose All tools."} end
      return rows,"Editing slot "..selected,"Selecting a tool already on the launcher swaps the two slots."
    end)
    picker.input=M.entry(picker.frame,278,489,128,40)
    local hint=M.flat(picker.input,8,6,112,"GameFontDisableSmall")
    hint:SetText("Search tools")
    local function showHint(input)
      hint:SetShown(input:GetText()=="" and not input:HasFocus())
    end
    picker.input:SetScript("OnEditFocusGained",showHint)
    picker.input:SetScript("OnEditFocusLost",showHint)
    picker.input:SetScript("OnTextChanged",function(input)
      showHint(input)
      picker.page=1
      picker.refresh()
    end)
    M.btn(picker.frame,414,489,78,"Clear slot",function() choose() end)
    M.btn(picker.frame,500,489,94,"Cancel",finishPicker)
  end
  selected=slot
  panel:Hide()
  picker.input:SetText("")
  picker.open(1)
end

local function transferHold(index)
  local value=store()
  if combat() or not heldLayout(value) or not value.layouts[index] then return end
  if hold.index~=index then hold.previous,hold.index=hold.index,index end
  return true
end

local function updateHoldPanel()
  local value=store()
  local index=heldLayout(value)
  local enabled=index and not combat()
  holdActions.status:SetText(index and (layoutName(index,value.layouts[index]).."  •  "..remainingHold()) or "No active hold")
  holdActions.rule:SetText("Default hold: "..holdOptions[holdOption(value)].label)
  for i,choice in ipairs(holdActions.layouts) do
    local saved=value.layouts[i]
    choice.button:SetText(layoutName(i,saved))
    choice.button:SetEnabled(not not (enabled and saved and i~=index))
    choice.marker:SetShown(i==index)
  end
  for _,button in ipairs(holdActions.timed) do button:SetEnabled(not not (enabled and hold.ends)) end
  holdActions.reset:SetEnabled(not not enabled)
  holdActions.resume:SetEnabled(not not enabled)
  holdActions.back:SetEnabled(not not (enabled and hold.previous))
end

local function returnFromHold()
  holdPanel:Hide()
  shownIndex=contextLayout(store())
  editActive=false
  show()
end

local function openHoldControls()
  if combat() then return end
  panel:Hide()
  if picker then picker.frame:Hide() end
  if layouts then layouts:Hide() end
  if rules then rules:Hide() end
  if not holdPanel then
    holdPanel=M.panel("LauncherHold","MRF   /   Launcher hold",251)
    holdActions.status=M.flat(holdPanel,20,64,440,"GameFontNormalLarge")
    holdActions.rule=M.flat(holdPanel,20,94,440,"GameFontHighlightSmall")
    holdActions.layouts={}
    for i=1,3 do
      local button=M.btn(holdPanel,16+(i-1)*195,113,188,"",function()
        if transferHold(i) then updateHoldPanel() end
      end)
      holdActions.layouts[i]={button=button,marker=M.selection(button)}
    end
    holdActions.timed={}
    for i,minutes in ipairs({1,5}) do
      holdActions.timed[i]=M.btn(holdPanel,16+(i-1)*104,152,96,"+"..minutes.." min",function()
        if heldLayout(store()) and hold.ends and not combat() then
          hold.ends=hold.ends+60*minutes
          updateHoldPanel()
        end
      end)
    end
    holdActions.timed[3]=M.btn(holdPanel,224,152,139,"Until resumed",function()
      if heldLayout(store()) and hold.ends and not combat() then hold.ends=nil; updateHoldPanel() end
    end)
    holdActions.reset=M.btn(holdPanel,371,152,223,"Restart at default length",function()
      local value=store()
      if heldLayout(value) and not combat() then hold.ends=holdDeadline(value); updateHoldPanel() end
    end)
    holdActions.resume=M.btn(holdPanel,16,198,144,"Resume Auto",function()
      if not combat() then hold=nil; returnFromHold() end
    end)
    M.btn(holdPanel,168,198,141,"Auto rules",function()
      if not combat() then holdPanel:Hide(); openRules() end
    end)
    holdActions.back=M.btn(holdPanel,317,198,113,"Undo transfer",function() M.launcherUndoTransfer() end)
    M.btn(holdPanel,438,198,156,"Back to launcher",function() if not combat() then returnFromHold() end end)
    local elapsed=0
    holdPanel:SetScript("OnUpdate",function(_,dt)
      elapsed=elapsed+dt
      if elapsed>=1 then elapsed=0; updateHoldPanel() end
    end)
  end
  updateHoldPanel()
  holdPanel:Show()
end

local function build()
  local line
  panel,line=M.panel("Launcher","MRF   /   Launcher",356)
  panel:Hide()
  if M.hudIdentityAttach then M.hudIdentityAttach(panel,{surface="launcher",slots=1,x=186,y=-25,line=line}) end
  autoButton=M.btn(panel,265,14,76,"Auto: Off",function(_,mouse)
    if combat() then return end
    local value=store()
    if mouse=="RightButton" then
      if heldLayout(value) then openHoldControls() else openRules() end
      return
    end
    if not value.auto and not (value.rules and next(value.rules)) then openRules(); return end
    if heldLayout(value) then hold=nil
    else value.auto=not value.auto or nil; hold=nil end
    editActive=false
    shownIndex=contextLayout(value)
    refresh()
  end)
  holdLabel=M.flat(panel,204,20,54,"GameFontHighlightSmall")
  holdLabel:SetJustifyH("RIGHT")
  autoButton:RegisterForClicks("LeftButtonUp","RightButtonUp")
  autoButton:SetScript("OnEnter",function(self)
    GameTooltip:SetOwner(self,"ANCHOR_BOTTOM")
    GameTooltip:SetText("Automatic layouts")
    GameTooltip:AddLine(contextStatus(store()),1,1,1,true)
    GameTooltip:AddLine(heldLayout(store()) and "Click to resume Auto now." or "Click to toggle Auto.",1,1,1)
    GameTooltip:AddLine(heldLayout(store()) and "Right-click to adjust the hold." or "Right-click opens rules.",1,1,1)
    GameTooltip:Show()
  end)
  autoButton:SetScript("OnLeave",function() GameTooltip:Hide() end)
  local elapsed=0
  panel:SetScript("OnUpdate",function(_,dt)
    local value=MRFCharacter.launcher
    if editActive or not value or not value.auto then elapsed=0; return end
    elapsed=elapsed+dt
    if elapsed<1 then return end
    elapsed=0
    if combat() then return end
    local index=contextLayout(value)
    local expired=hold and not heldLayout(value)
    if expired then hold=nil end
    if index~=shownIndex or expired then shownIndex=index; refresh()
    elseif hold then paintHold(value) end
  end)
  for i=1,3 do
    local button=M.btn(panel,346+(i-1)*38,14,34,"",function(_,mouse)
      if mouse=="RightButton" then
        if transferHold(i) then shownIndex=i; editActive=false; refresh() end
      else switchLayout(i,M.read(IsShiftKeyDown)) end
    end)
    button:RegisterForClicks("LeftButtonUp","RightButtonUp")
    local label=M.flat(button,0,6,34,"GameFontHighlightSmall")
    label:SetJustifyH("CENTER")
    label:SetText(tostring(i))
    quickLayouts[i]={label=label,marker=M.selection(button)}
    button:SetScript("OnEnter",function(self)
      local value=store()
      local layout=value.layouts[i]
      GameTooltip:SetOwner(self,"ANCHOR_BOTTOM")
      GameTooltip:SetText(layoutName(i,layout))
      GameTooltip:AddLine(layout and (i==(shownIndex or value.active) and "Current layout" or "Switch to this layout") or "Open layout setup",1,1,1)
      if layout and value.auto then GameTooltip:AddLine("Shift-click to hold this layout. Hold length: "..holdOptions[holdOption(value)].label,1,1,1) end
      if layout and heldLayout(value) then GameTooltip:AddLine("Right-click to transfer the active hold.",1,1,1) end
      GameTooltip:Show()
    end)
    button:SetScript("OnLeave",function() GameTooltip:Hide() end)
  end
  for i=1,#defaults do
    local button=M.control(panel,"row")
    button:SetWidth(282)
    local iconBorder=M.chrome(button,"edge","BORDER")
    iconBorder:SetSize(27,27); iconBorder:SetPoint("LEFT",11,0)
    local image=button:CreateTexture(nil,"ARTWORK")
    image:SetSize(25,25); image:SetPoint("CENTER",iconBorder)
    image:SetTexCoord(.08,.92,.08,.92)
    buttons[i]={button=button,icon=image,title=M.flat(button,49,8,222),
      note=M.flat(button,49,29,222,"GameFontHighlightSmall")}
    button:SetScript("OnEnter",function(self)
      local tool=tools[prefs().slots[i]]
      if not tool then return end
      GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
      GameTooltip:SetText(tool.title)
      GameTooltip:AddLine(accessible(tool) and tool.note or reason(tool),1,1,1,true)
      GameTooltip:Show()
    end)
    button:SetScript("OnLeave",function() GameTooltip:Hide() end)
    button:SetScript("OnClick",function()
      if combat() then return end
      if editActive then configure(i); return end
      local tool=tools[prefs().slots[i]]
      if not accessible(tool) then return end
      panel:Hide()
      if tool.open then tool.open() else M.action(tool.module) end
    end)
  end
  local function footer(x,w,title,fn)
    local button=M.btn(panel,0,0,w,title,function() if not combat() then fn() end end)
    button:ClearAllPoints()
    button:SetPoint("BOTTOMLEFT",x,10)
    return button
  end
  editButton=footer(16,136,"Edit shortcuts",function()
    editActive=not editActive
    if not editActive then shownIndex=contextLayout(store()) end
    refresh()
  end)
  density=footer(160,125,"Compact cards",function()
    local settings=prefs()
    settings.compact=not settings.compact or nil
    refresh()
  end)
  layoutButton=footer(293,149,"Layouts",openLayouts)
  reset=footer(450,144,"Restore defaults",function()
    prefs().slots={unpack(defaults)}
    refresh()
  end)
end

function M.launcherOpen(edit,chooseLayout,index,chooseRules,temporary)
  if combat() then return end
  if picker then picker.frame:Hide() end
  if layouts then layouts:Hide() end
  if rules then rules:Hide() end
  if holdPanel then holdPanel:Hide() end
  if panel and panel:IsShown() and not edit and not chooseLayout and not index and not chooseRules then panel:Hide(); return end
  editActive=not not edit
  if not panel then build() end
  shownIndex=contextLayout(store())
  if chooseRules then openRules()
  elseif index then switchLayout(index,temporary)
  elseif chooseLayout then openLayouts()
  else
    show()
    if not edit and M.playInterfaceCue then M.playInterfaceCue() end
  end
end

function M.launcherUndoTransfer()
  if combat() then return end
  local value=store()
  if not heldLayout(value) or not hold.previous then return end
  shownIndex,hold.index,hold.previous=hold.previous,hold.previous,nil
  if panel and panel:IsShown() then editActive=false; refresh() end
  if holdPanel and holdPanel:IsShown() then updateHoldPanel() end
end

function M.launcherHoldOpen()
  if combat() then return end
  if not panel then build() end
  openHoldControls()
end

function M.initLauncher()
  local elv=type(ElvUI)=="table" and ElvUI[1]
  local data=M.read(elv and elv.GetModule,elv,"DataTexts",true)
  if not data or type(data.RegisterDatatext)~="function" then return end
  local function update(slot)
    slot.text:SetText(M.icon(M.logo,14).."MRF")
  end
  local function click(_,button)
    if combat() then return end
    if button=="LeftButton" then M.launcherOpen(IsShiftKeyDown and IsShiftKeyDown())
    elseif button=="RightButton" then
      if panel then panel:Hide() end
      if picker then picker.frame:Hide() end
      if layouts then layouts:Hide() end
      if rules then rules:Hide() end
      if holdPanel then holdPanel:Hide() end
      M.toggle()
    end
  end
  local function hover(slot)
    data:SetupTooltip(slot)
    local value=store()
    local index=contextLayout(value)
    data.tooltip:AddLine("MRF Launcher  •  "..layoutName(index,value.layouts[index]))
    data.tooltip:AddLine("Left-click to open tools. Shift-click to edit.",1,1,1)
    data.tooltip:AddLine("Right-click to manage modules.",1,1,1)
    data.tooltip:Show()
  end
  M.read(data.RegisterDatatext,data,"MRF Launcher","MRF",nil,update,nil,click,
    type(data.SetupTooltip)=="function" and data.tooltip and hover or nil)
end
