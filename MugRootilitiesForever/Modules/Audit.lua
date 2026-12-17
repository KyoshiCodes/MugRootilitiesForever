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
local view,comparison,comparisonPage,hudFeature,hudPage
local updateWatch,restoreAudit,openEditor,previewPage,hiddenSearch,refreshButton
local previewedPage,previewTab,previewPicks=nil,nil,{}
local setIndex,setNameBox,saveSetName
local previewLimit=7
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

local function compareRows(v)
  local db=MRFCharacter
  db.auditDecisions=db.auditDecisions or {}
  local decisions=db.auditDecisions
  if comparison then
    local a=comparison
    local id=a[2]
    local m=M.byID[id]
    local running=M.loaded(a[1]) and "Loaded" or "Not loaded"
    local active=M.active[id] and "On" or M.blocked[id] or "Off"
    local rows={{"Back to comparisons","Return to the addon list.",function()
      comparison=nil
      v.page=comparisonPage
    end},{
      a[3],a[4],nil,a[4].."    •    "..a[1]..": "..running.."    •    "..m.title..": "..active
    }}
    local function decision(label,value)
      local selected=decisions[a[1]]==value
      rows[#rows+1]={(selected and "|cff9ad873✓|r  " or "")..label,
        "Record this choice in your character checklist.",function() decisions[a[1]]=value end}
    end
    decision("Keep standalone","keep")
    decision("Use MRF for this feature","mrf")
    decision("Retest in-game","retest")
    decision("Clear decision",nil)
    if M.active[id] then
      rows[#rows+1]={"Open "..m.title,"Review the feature before deciding.",function()
        v.frame:Hide()
        M.action(id)
      end}
    end
    return rows,a[1].."    •    "..running.."    /    "..m.title.." "..active,
      "Hover for feature limits. This checklist records your decision for this character."
  end
  local rows={}
  local labels={keep="Keep standalone",mrf="Use MRF",retest="Retest"}
  for i,a in ipairs(pairsToCheck) do
    local id=a[2]
    local m=M.byID[id]
    local state=M.active[id] and "On" or M.blocked[id] or "Off"
    local ext=M.loaded(a[1]) and "Loaded" or "Not loaded"
    local label=labels[decisions[a[1]]] or "Unreviewed"
    rows[i]={a[1].." ("..ext..")    /    "..m.title.." ("..state..")",label.."    •    "..a[3],function()
      comparison,comparisonPage=a,v.page
      v.page=1
    end,a[4].."    •    "..(i<=2 and "Optional desktop parking after verification." or "Manual comparison only.")}
  end
  return rows,"Standalone    /    MRF    •    Character decisions","Click an addon to inspect the feature and record a decision."
end

local hudChecks={
  {"Ammo and quiver space","bar",{"HunterForever","HunterAmmoForever","SentinelHunterTools"},
    "Compare your ammo displays. Keep auto-buy or broker display if you use it.",nil,"ammo"},
  {"Hunter pet reminders","hunter",{"HunterGod","SentinelHunterTools"},
    "Compare missing-pet and readiness warnings on your Hunter before muting a duplicate."},
  {"Watched quest objectives","hud",{"Questie","RXPGuides"},
    "Use Field Dock Settings to choose which watch rows MRF shows. Guide steps and full quest tracking can still serve different jobs.",function() M.dockSettings() end},
  {"Transit popups","transit",{"OneForAll","HawkTimer"},
    "Watch a departure at the pier or zeppelin tower and keep the popup you prefer.",nil,"MRFTransitStrip"},
  {"Vendor price tooltips","vendor",{"BetterVendorPrice"},
    "Compare the vendor lines on the same stack. Vendor Lens has a separate module toggle."},
  {"Threat and targeting warnings","pvp",{"Overlord","SentinelHunterTools"},
    "Compare alerts in a real encounter. Shared PvP reports and group alerts have separate uses.",function() M.radarOpen() end,"MRFPvPWarning"},
  {"Session and gathering summaries","meter",{"GatheringTracker","OpenXP"},
    "Hide a repeated on-screen total while preserving any group sessions or leveling guides you use.",nil,"MRFRunMeter"},
}
local function providersFor(check)
  local peers={}
  for _,addon in ipairs(check[3]) do if M.loaded(addon) then peers[#peers+1]=addon end end
  return peers
end

local function openFeature(check)
  local id,open=check[2],check[5]
  if not M.active[id] or M.read(InCombatLockdown) then return end
  view.frame:Hide()
  if open then open() else M.action(id) end
end

local function hudDetail(v)
  local check=hudFeature
  local title,id,note,widget=check[1],check[2],check[4],check[6]
  local peers=providersFor(check)
  local module=M.byID[id]
  local mode,visible,previous=M.widgetVisibility(widget)
  local rows={
    {"Back to HUD overlaps","Return to the feature list.",function() hudFeature=nil; v.page=hudPage end},
    {"MRF   •   "..module.title,M.active[id] and "Module enabled" or M.blocked[id] or "Module disabled",nil,note},
    {"Loaded providers",#peers>0 and table.concat(peers,", ") or "No listed provider loaded",nil,note},
  }
  if mode then
    rows[#rows+1]={"Display   •   "..mode,visible and "Visible now" or "Off screen now"}
    if mode=="Hidden" then
      rows[#rows+1]={previous and "Restore previous visibility" or "Use normal visibility",
        previous and ("Return to "..previous.." visibility.") or "Follow the module's usual display rules.",
        function() M.setAuditWidgetHidden(widget,false) end}
    else
      rows[#rows+1]={"Hide this MRF display","Keep the module and its tracking active.",function() M.setAuditWidgetHidden(widget,true) end}
    end
  elseif id=="hud" and M.active.hud and M.active.quests then
    local watched=MRFCharacter.dock.watchQuests
    rows[#rows+1]={watched and "Hide watched quest rows" or "Allow watched quest rows",
      "Change just the watched quest rows in the compact Field Dock.",function() M.setDockWatchedQuests(not watched) end}
  end
  if M.active[id] then
    rows[#rows+1]={"Open "..module.title,"Review the module controls.",function() openFeature(check) end}
  end
  return rows,title,"Provider load status is a cue to compare the displays in-game."
end

local function hudRows(v)
  if hudFeature then return hudDetail(v) end
  local rows,n={},0
  for _,check in ipairs(hudChecks) do
    local title,id,note,widget=check[1],check[2],check[4],check[6]
    local peers=providersFor(check)
    local enabled=M.active[id]
    local mode=M.widgetVisibility(widget)
    local watchOff=id=="hud" and (not enabled or not M.active.quests or not MRFCharacter.dock.watchQuests)
    local overlap=enabled and #peers>0 and mode~="Hidden" and not watchOff
    if overlap then n=n+1 end
    local state=not enabled and "MRF module off" or mode=="Hidden" and "MRF display hidden"
      or watchOff and "MRF watch rows off" or "MRF module on"
    local detail=state.."   •   "..(#peers>0 and table.concat(peers,", ") or "No listed provider loaded")
    rows[#rows+1]={title,detail,function(mouse)
      if mouse=="RightButton" then openFeature(check)
      else hudFeature,hudPage=check,v.page; v.page=1 end
    end,note,overlap and 1 or 0}
  end
  table.sort(rows,function(a,b) return a[5]>b[5] or (a[5]==b[5] and a[1]<b[1]) end)
  return rows,n.." possible overlaps   •   Loaded addons and enabled modules",
    "Click for display controls. Right-click to open the MRF module."
end

local function clearPreview()
  previewedPage,previewTab=nil,nil
  M.stopHudPreview()
end

local function hiddenList()
  local widgets,matching,picked,validPicks=M.hiddenWidgets(),{},{},{}
  local query=(hiddenSearch:GetText() or ""):lower():match("^%s*(.-)%s*$")
  local restorable=0
  for i,w in ipairs(widgets) do
    w.number=i
    if w.previous then restorable=restorable+1 end
    if w.title:lower():find(query,1,true) then matching[#matching+1]=w end
    if previewPicks[w.key] then
      picked[#picked+1]=w
      validPicks[w.key]=true
    end
  end
  previewPicks=validPicks
  return widgets,matching,picked,restorable
end

local function hiddenRows(v)
  local widgets,matching,picked,restorable=hiddenList()
  local rows={}
  for _,w in ipairs(matching) do
    local selected=previewPicks[w.key]
    local title=w.number..". "..w.title..(selected and "  •  Selected" or "")
    rows[#rows+1]={title,w.previous and ("Click to restore "..w.previous.." visibility.") or "Click to use normal visibility.",
      function(mouse)
        if M.read(InCombatLockdown) then return end
        if mouse=="RightButton" and M.read(IsShiftKeyDown) then
          if not selected and #picked>=previewLimit then M.say("Select up to seven HUD widgets."); return end
          clearPreview()
          previewPicks[w.key]=not selected or nil
        elseif mouse=="RightButton" then
          previewedPage,previewTab=v.page,v.tab
          M.previewHiddenWidget(w.key)
        else
          clearPreview()
          M.setAuditWidgetHidden(w.key,false)
        end
      end,"Right-click for one outline. Shift-right-click to select for comparison."}
  end
  local editing=not M.read(InCombatLockdown)
  restoreAudit:SetEnabled(restorable>0 and editing)
  previewPage:SetEnabled((#matching>0 or #picked>0) and editing)
  previewPage:SetText(#picked>0 and "Preview selected" or "Preview page")
  refreshButton:SetText(#picked>0 and "Clear picks" or "Refresh")
  local total=#widgets
  if total==0 then
    rows[1]={"No hidden HUD widgets",M.active.editor and "Hidden widgets from the HUD Editor and overlap review appear here."
      or "Enable HUD Editor in Modules to manage individual widgets."}
  elseif #matching==0 then
    rows[1]={"No matching HUD widgets","Clear the search to see all hidden widgets."}
  end
  local summary=("%d hidden %s   •   %d hidden from the review"):format(total,total==1 and "widget" or "widgets",restorable)
  if #picked>0 or #matching~=total then
    summary=("%d of %d hidden   •   %d selected"):format(#matching,total,#picked)
  end
  return rows,summary,"Right-click for one outline. Shift-right-click rows to select a comparison."
end

local function comparisonSets()
  return MRFCharacter.hudComparisonSets or {}
end

local function comparisonName(index,set)
  return set and set.name or "Comparison "..index
end

local function comparisonWidgets(set)
  local widgets=M.hiddenWidgets()
  local entries,selected={},{}
  for _,member in ipairs(set and set.members or {}) do selected[member.key]=true end
  for i,w in ipairs(widgets) do
    if selected[w.key] then entries[#entries+1]={key=w.key,number=i,title=w.title} end
  end
  return entries
end

local function previewComparison(v,set)
  if M.read(InCombatLockdown) then return end
  local entries=comparisonWidgets(set)
  if #entries==0 then M.say("None of this set's widgets are hidden right now."); return end
  previewedPage,previewTab=v.page,v.tab
  M.previewHiddenPage(entries)
end

local function newMembers(set,picked)
  local seen,additions={},{}
  for _,member in ipairs(set and set.members or {}) do seen[member.key]=true end
  for _,w in ipairs(picked) do
    if not seen[w.key] then additions[#additions+1]={key=w.key,title=w.title} end
  end
  return additions
end

local function saveComparison(index,picked,merge)
  if M.read(InCombatLockdown) or #picked==0 then return end
  local sets=comparisonSets()
  local set=sets[index] or {}
  local members={}
  for _,w in ipairs(merge and set.members or {}) do members[#members+1]=w end
  local additions=newMembers(merge and set,picked)
  if #members+#additions>previewLimit then
    M.say("A comparison set can hold up to seven widgets.")
    return
  end
  for _,w in ipairs(additions) do members[#members+1]=w end
  set.members=members
  sets[index]=set
  MRFCharacter.hudComparisonSets=sets
end

local function savedRows(v)
  local sets=comparisonSets()
  local _,_,picked=hiddenList()
  if not setIndex then
    local rows={}
    for i=1,3 do
      local set=sets[i]
      local total=set and set.members and #set.members or 0
      local count=#comparisonWidgets(set)
      local detail=total>0 and ("%d of %d widgets hidden"):format(count,total) or "Empty set"
      local name=comparisonName(i,set)..(MRFCharacter.hudFavoriteComparison==i and "  •  Favorite" or "")
      rows[i]={name,detail,function(mouse)
        if mouse=="RightButton" then previewComparison(v,set); return end
        clearPreview()
        setIndex=i
        v.page=1
        setNameBox:SetText(set and set.name or "")
      end,"Click to manage this set. Right-click to preview the currently hidden members."}
    end
    return rows,("%d selected in Hidden HUD   •   3 saved set slots"):format(#picked),
      "Pick widgets on Hidden HUD, then choose a set to save or preview them."
  end

  local index=setIndex
  local set=sets[index]
  local total=set and set.members and #set.members or 0
  local entries=comparisonWidgets(set)
  local rows={{"Back to comparison sets","Return to the three saved sets.",function()
    clearPreview()
    setIndex=nil
    v.page=1
  end}}
  if total>0 then
    rows[#rows+1]={"Recall hidden widgets",("%d of %d members are currently hidden."):format(#entries,total),function()
      if #entries==0 then M.say("None of this set's widgets are hidden right now."); return end
      previewPicks={}
      for _,w in ipairs(entries) do previewPicks[w.key]=true end
      hiddenSearch:SetText("")
      v.select(6)
    end}
    rows[#rows+1]={"Preview this set","Outline just its currently hidden widgets.",function() previewComparison(v,set) end}
  end
  rows[#rows+1]={total>0 and "Replace set with current picks" or "Save current picks",
    #picked>0 and ("%d selected widgets from Hidden HUD."):format(#picked) or "Select widgets on Hidden HUD first.",
    #picked>0 and function() clearPreview(); saveComparison(index,picked) end or nil}
  if total>0 then
    local additions=#newMembers(set,picked)
    local free=previewLimit-total
    if additions>0 then
      rows[#rows+1]={"Add current picks to set",additions<=free and ("Add "..additions.." while keeping saved members.")
        or ("Free slots: "..free..". Select fewer new widgets."),
        additions<=free and function() clearPreview(); saveComparison(index,picked,true) end or nil}
    end
    local favorite=MRFCharacter.hudFavoriteComparison==index
    rows[#rows+1]={favorite and "Remove favorite" or "Make favorite",
      "Open the favorite set with /mrf hud favorite or the launcher shortcut.",function()
        if not M.read(InCombatLockdown) then
          MRFCharacter.hudFavoriteComparison=not favorite and index or nil
        end
      end}
    local hidden,names={},{}
    for _,w in ipairs(entries) do hidden[w.key]=true end
    for _,w in ipairs(set.members) do names[#names+1]=w.title..(hidden[w.key] and "  •  Hidden" or "  •  Off list") end
    rows[#rows+1]={"Saved widgets",("%d of %d currently hidden. Hover for member names."):format(#entries,total),nil,table.concat(names,"\n")}
  end
  return rows,comparisonName(index,set),"Sets store widget choices. The preview uses their current placement."
end

local function build(v)
  local rows,n={},0
  local hidden,saved=v.tab==6,v.tab==7
  local naming=saved and setIndex~=nil
  setNameBox:SetShown(naming)
  saveSetName:SetShown(naming)
  refreshButton:SetShown(not naming)
  updateWatch:SetShown(not (hidden or saved))
  if previewedPage and (previewedPage~=v.page or previewTab~=v.tab) then clearPreview() end
  restoreAudit:SetShown(hidden)
  openEditor:SetShown(hidden and not not M.active.editor)
  previewPage:SetShown(hidden)
  hiddenSearch:SetShown(hidden)
  if saved then
    hudFeature=nil
    refreshButton:SetText("Refresh")
    return savedRows(v)
  end
  setIndex=nil
  if hidden then hudFeature=nil; return hiddenRows(v) end
  refreshButton:SetText("Refresh")
  clearPreview()
  if v.tab==5 then return hudRows(v) end
  hudFeature=nil
  if v.tab==4 then return compareRows(v) end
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
function M.auditOpen(tab,focusSet,startPreview)
  if not view then
    view=M.sheet("Audit","MRF   /   Addon audit",{"Overlap","Providers","Complementary","Compare","HUD overlap","Hidden HUD","HUD sets"},build)
    view.frame:SetScript("OnHide",function()
      previewPicks={}
      setIndex=nil
      clearPreview()
    end)
    setNameBox=M.entry(view.frame,278,489,150,24)
    local function renameSet()
      if not setIndex or M.read(InCombatLockdown) then return end
      local sets=comparisonSets()
      local set=sets[setIndex] or {}
      local name=(setNameBox:GetText() or ""):gsub("[|%c]",""):match("^%s*(.-)%s*$")
      set.name=name~="" and name or nil
      sets[setIndex]=set
      MRFCharacter.hudComparisonSets=sets
      setNameBox:SetText(name)
      setNameBox:ClearFocus()
      view.refresh()
    end
    setNameBox:SetScript("OnEnterPressed",renameSet)
    saveSetName=M.btn(view.frame,440,489,149,"Save set name",renameSet)
    hiddenSearch=M.entry(view.frame,321,83,137,40)
    local hint=M.flat(hiddenSearch,8,6,120,"GameFontDisableSmall")
    hint:SetText("Find hidden widgets")
    local function showHint(input)
      hint:SetShown((input:GetText() or "")=="" and not input:HasFocus())
    end
    hiddenSearch:SetScript("OnEditFocusGained",showHint)
    hiddenSearch:SetScript("OnEditFocusLost",showHint)
    hiddenSearch:SetScript("OnTextChanged",function(input)
      showHint(input)
      if view.tab==6 then clearPreview(); view.page=1; view.refresh() end
    end)
    previewPage=M.btn(view.frame,468,83,122,"Preview page",function(_,mouse)
      if M.read(InCombatLockdown) then return end
      if mouse=="RightButton" then clearPreview(); return end
      local _,matching,picked=hiddenList()
      local entries=picked
      if #entries==0 then
        local first=previewLimit*(view.page-1)+1
        for i=first,math.min(first+previewLimit-1,#matching) do entries[#entries+1]=matching[i] end
      end
      previewedPage,previewTab=view.page,view.tab
      M.previewHiddenPage(entries)
    end)
    previewPage:RegisterForClicks("LeftButtonUp","RightButtonUp")
    previewPage:SetScript("OnEnter",function(self)
      GameTooltip:SetOwner(self,"ANCHOR_BOTTOM")
      GameTooltip:SetText("Preview numbered outlines for eight seconds")
      GameTooltip:AddLine("Right-click to clear the outlines.",1,1,1)
      GameTooltip:Show()
    end)
    previewPage:SetScript("OnLeave",function() GameTooltip:Hide() end)
    updateWatch=M.btn(view.frame,284,489,161,"Update Watch",function() view.frame:Hide(); M.updatesOpen() end)
    refreshButton=M.btn(view.frame,500,489,89,"Refresh",function()
      if view.tab==6 and next(previewPicks) then previewPicks={}; clearPreview() end
      view.refresh()
    end)
    restoreAudit=M.btn(view.frame,278,489,125,"Restore audit hides",function()
      if M.read(InCombatLockdown) then return end
      clearPreview()
      for _,w in ipairs(M.hiddenWidgets()) do if w.previous then M.setAuditWidgetHidden(w.key,false) end end
      view.refresh()
    end)
    openEditor=M.btn(view.frame,410,489,84,"HUD Editor",function() view.frame:Hide(); M.editorOpen(3) end)
  end
  comparison,hudFeature,setIndex,previewPicks=nil,nil,focusSet,{}
  clearPreview()
  hiddenSearch:SetText("")
  local set=focusSet and comparisonSets()[focusSet]
  if set then setNameBox:SetText(set.name or "") end
  view.open(tab or 1)
  if set and startPreview then previewComparison(view,set) end
end

function M.previewSavedHudSet(index)
  if M.read(InCombatLockdown) then return end
  local set=comparisonSets()[index]
  if set and set.members and #set.members>0 then M.auditOpen(7,index,true)
  else
    M.auditOpen(7)
    M.say("Save widgets to comparison "..index.." to preview it.")
  end
end

function M.previewFavoriteHudSet(manage)
  if M.read(InCombatLockdown) then return end
  local index=MRFCharacter.hudFavoriteComparison
  local set=index and comparisonSets()[index]
  if set and set.members and #set.members>0 then
    M.auditOpen(7,index,not manage)
  else
    M.auditOpen(7)
    M.say("Open a saved comparison set and choose Make favorite.")
  end
end
