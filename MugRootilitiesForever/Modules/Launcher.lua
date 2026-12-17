local _,M=...
local panel,picker,selected,layouts,layoutInput,layoutRows
local editActive=false
local buttons,quickLayouts={},{}
local editButton,density,reset,layoutButton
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

local function prefs()
  local value=store()
  local layout=value.layouts[value.active]
  if type(layout)~="table" then
    layout={}
    value.layouts[value.active]=layout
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
    card.note:SetText(tool and (active and tool.note or reason(tool)) or "")
    card.note:SetShown(not compact)
  end
  panel:SetHeight(59+step*4+37)
  editButton:SetText(editActive and "Done editing" or "Edit shortcuts")
  density:SetText(compact and "Roomier cards" or "Compact cards")
  reset:SetShown(editActive)
  layoutButton:SetText(layoutName(value.active,settings).."  >")
  for i,quick in ipairs(quickLayouts) do
    local active=value.active==i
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
    local active=value.active==i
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

local function openLayouts()
  if combat() then return end
  prefs()
  panel:Hide()
  if not layouts then
    layouts=M.panel("LauncherLayouts","MRF   /   Launcher layouts",315)
    layoutRows={}
    for i=1,3 do
      local y=60+(i-1)*62
      local pick=M.btn(layouts,16,y,205,"",function()
        if combat() then return end
        store().active=i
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
        value.active=i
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
local function switchLayout(index)
  if combat() then return end
  local value=store()
  if not value.layouts[index] then openLayouts(); return end
  value.active=index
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

local function build()
  panel=M.panel("Launcher","MRF   /   Launcher",356)
  for i=1,3 do
    local button=M.btn(panel,346+(i-1)*38,14,34,"",function() switchLayout(i) end)
    local label=M.flat(button,0,6,34,"GameFontHighlightSmall")
    label:SetJustifyH("CENTER")
    label:SetText(tostring(i))
    quickLayouts[i]={label=label,marker=M.selection(button)}
    button:SetScript("OnEnter",function(self)
      local value=store()
      local layout=value.layouts[i]
      GameTooltip:SetOwner(self,"ANCHOR_BOTTOM")
      GameTooltip:SetText(layoutName(i,layout))
      GameTooltip:AddLine(layout and (i==value.active and "Current layout" or "Switch to this layout") or "Open layout setup",1,1,1)
      GameTooltip:Show()
    end)
    button:SetScript("OnLeave",function() GameTooltip:Hide() end)
  end
  for i=1,#defaults do
    local button=M.control(panel,"row")
    button:SetWidth(282)
    local image=button:CreateTexture(nil,"ARTWORK")
    image:SetSize(25,25); image:SetPoint("LEFT",12,0)
    image:SetTexCoord(.07,.93,.07,.93)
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
  editButton=footer(16,136,"Edit shortcuts",function() editActive=not editActive; refresh() end)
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

function M.launcherOpen(edit,chooseLayout,index)
  if combat() then return end
  if picker then picker.frame:Hide() end
  if layouts then layouts:Hide() end
  if panel and panel:IsShown() and not edit and not chooseLayout and not index then panel:Hide(); return end
  editActive=not not edit
  if not panel then build() end
  if index then switchLayout(index)
  elseif chooseLayout then openLayouts() else show() end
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
      M.toggle()
    end
  end
  local function hover(slot)
    data:SetupTooltip(slot)
    data.tooltip:AddLine("MRF Launcher  •  "..layoutName(store().active,prefs()))
    data.tooltip:AddLine("Left-click to open tools. Shift-click to edit.",1,1,1)
    data.tooltip:AddLine("Right-click to manage modules.",1,1,1)
    data.tooltip:Show()
  end
  M.read(data.RegisterDatatext,data,"MRF Launcher","MRF",nil,update,nil,click,
    type(data.SetupTooltip)=="function" and data.tooltip and hover or nil)
end
