local _,M=...
local R=M.read
local familyOf={}
for _,group in ipairs(M.consolidationFamilies) do
  for _,id in ipairs(group[1]) do familyOf[id]=group end
end

local function inventory()
  local api=C_AddOns or {}
  local rows={}
  local guid=R(UnitGUID,"player")
  local character=R(UnitName,"player")
  for i=1,R(api.GetNumAddOns or GetNumAddOns) or 0 do
    local id=R(api.GetAddOnInfo or GetAddOnInfo,i)
    if type(id)=="string" and id~="MugRootilitiesForever" and not id:match("^Blizzard_") then
      local state
      if api.GetAddOnEnableState then state=R(api.GetAddOnEnableState,id,guid)
      elseif GetAddOnEnableState and character then state=R(GetAddOnEnableState,character,id) end
      local loaded=M.loaded(id)
      rows[#rows+1]={id=id,version=R(api.GetAddOnMetadata or GetAddOnMetadata,id,"Version") or "?",
        enabled=loaded or state==true or state==2,loaded=loaded,
        known=state~=nil or loaded,group=familyOf[id]}
    end
  end
  return rows
end

local function requiredAddons(id)
  local depends=(C_AddOns and C_AddOns.GetAddOnDependencies) or GetAddOnDependencies
  if not depends then return end
  local result={pcall(depends,id)}
  if not table.remove(result,1) then return end
  local list={}
  for _,name in ipairs(type(result[1])=="table" and result[1] or result) do
    if type(name)=="string" then list[#list+1]=name end
  end
  return list
end

local view,search,detail,returnPage
local candidates={
  {id="BetterVendorPrice",scope="Tooltips, kept items, bag cues and restacking",note="Test a stack tooltip, kept item, cheapest-slot cue and manual restack."},
  {id="QuestieTrace",scope="Optional contribution capture",note="Disable on characters where you neither record nor contribute traces. Retest Questie and its database."},
  {id="TomTom",scope="Native guidance, client map pin and saved waypoint import",note="Check external arrows, world and minimap pins, and cross-zone routing. Click to open MRF Bookmarks."},
}

local function traceCutoverState()
  local api=QuestieTraceAPI and QuestieTraceAPI.v1
  local consent=api and R(api.GetConsentState)
  if consent=="granted" or (api and R(api.IsCaptureRunning)) then
    return "Keep enabled    •    Trace capture consent granted"
  end
  if consent=="declined" or consent=="unset" then
    return "Disable candidate    •    For characters without trace capture"
  end
  return "Confirm trace capture settings"
end

local function cutover(all,q)
  local byID,dependents={},{}
  local depsKnown=true
  for _,item in ipairs(all) do
    byID[item.id]=item
    if item.enabled then
      local deps=requiredAddons(item.id)
      if not deps then depsKnown=false end
      for _,dependency in ipairs(deps or {}) do
        dependents[dependency]=dependents[dependency] or {}
        table.insert(dependents[dependency],item.id)
      end
    elseif not item.known then depsKnown=false end
  end
  local rows={}
  for _,candidate in ipairs(candidates) do
    local id=candidate.id
    local item=byID[id]
    if item and (id.." "..candidate.scope):lower():find(q,1,true) then
      local required=dependents[id]
      local vendor=id=="BetterVendorPrice"
      local state,action
      if required then
        table.sort(required)
        state="Required by "..table.concat(required,", ")
      elseif not depsKnown or not item.known then state="Confirm addon state and dependencies"
      elseif id=="TomTom" then
        state=item.enabled and "Partial replacement    •    Keep for unverified integrations" or "Standalone off    •    Check destination workflows"
        if M.nativeNavigationOpen then action=function() view.frame:Hide();M.nativeNavigationOpen(2) end end
      elseif not item.enabled then
        state=vendor and (M.active.vendorfull and "Standalone off    •    Test MRF replacement" or "Standalone off    •    Enable MRF replacement") or "Standalone off"
      elseif vendor then
        if MRFCharacter.enabled.vendorfull and MRFAccount.vendorFull then state="Staged    •    Ready for a disable trial"
        elseif item.loaded then
          state="Click to import settings and stage MRF"
          action=M.stageVendorMigration
        else state="Load standalone to import settings" end
      else state=traceCutoverState() end
      if vendor and not item.enabled and M.active.vendorfull then
        action=function() if not R(InCombatLockdown) then view.frame:Hide();M.action("vendorfull") end end
      end
      rows[#rows+1]={id.."    •    "..item.version,state,action,candidate.scope.."\n"..candidate.note}
    end
  end
  if #rows==0 then rows[1]={"No matching installed candidates","Clear the search to see available candidates."} end
  return rows,"Replacement trials    •    Current character","Stage, reload and compare the workflow before removing a standalone folder."
end
local function build(v)
  local settings=MRFCharacter
  settings.consolidation=settings.consolidation or {}
  local verified=settings.consolidation
  local all=inventory()
  local rows={}
  local q=(search:GetText() or ""):lower():match("^%s*(.-)%s*$")
  if v.tab==4 then detail=nil;return cutover(all,q) end
  if v.tab==5 then
    return {{"Open Feature overlap","Compare duplicate features, CPU and memory.",function()
      v.frame:Hide();M.overlapOpen()
    end}},"Feature overlap","Review feature switches before retiring an addon."
  end
  if detail then
    local root=type(detail)=="table" and detail or nil
    local name=root and root[1][1] or detail
    rows[1]={"Back to addon families","Return to the inventory.",function() detail=nil;v.page=returnPage end}
    local signature,components={},{}
    for _,item in ipairs(all) do
      if (root and item.group==root or not root and item.id==name) then
        components[#components+1]=item
        signature[#signature+1]=item.id.."="..item.version.."@"..(item.enabled and "on" or item.known and "off" or "?")
      end
    end
    table.sort(signature)
    local key=table.concat(signature,";")
    rows[2]={"MRF coverage",root and root[4] or "Needs a feature inventory.",root and root[3] and M.active[root[3]] and function()
      if R(InCombatLockdown) then return end
      v.frame:Hide()
      if name=="ShortestPathForever" or name=="TomTom" then M.nativeNavigationOpen()
      elseif name=="Auctionator" or name=="AuctionDB" then M.priceDeskOpen()
      else M.action(root[3]) end
    end or nil}
    rows[3]={"Remaining work",root and root[5] or "Identify the functions you use and check for overlap with MRF tools."}
    local passed=key~="" and verified[name]==key
    rows[4]={passed and "Clear client check" or "Record client check",
      "Record your test result for these versions and character activation settings.",function()
        if key~="" then verified[name]=not passed and key or nil end
      end}
    table.sort(components,function(a,b) return a.id<b.id end)
    for _,item in ipairs(components) do
      local deps=requiredAddons(item.id)
      local status=item.loaded and "Loaded" or item.enabled and "Enabled" or item.known and "Disabled" or "Status unavailable"
      rows[#rows+1]={item.id,item.version.."    •    "..status,nil,
        deps and (#deps>0 and ("Required addons: "..table.concat(deps,", ")) or "No required addons reported.") or "Dependency data unavailable."}
    end
    return rows,name.."    •    "..#components.." installed components",
      "A client check records evidence for this setup. Verify the rest of the family before retiring it."
  end
  local grouped={}
  local count,active=0,0
  for _,item in ipairs(all) do
    local id=item.group and item.group[1][1] or item.id
    local family=grouped[id]
    if not family then
      family={id=id,group=item.group,installed=0,enabled=0,loaded=0,ids={},signature={}}
      grouped[id]=family
    end
    family.installed=family.installed+1
    family.enabled=family.enabled+(item.enabled and 1 or 0)
    family.loaded=family.loaded+(item.loaded and 1 or 0)
    family.ids[#family.ids+1]=item.id
    family.signature[#family.signature+1]=item.id.."="..item.version.."@"..(item.enabled and "on" or item.known and "off" or "?")
  end
  for _,family in pairs(grouped) do
    count=count+1
    if family.enabled>0 then active=active+1 end
    local g=family.group
    table.sort(family.signature)
    local checked=verified[family.id]==table.concat(family.signature,";")
    if (v.tab==2 or v.tab==1 and family.enabled>0 or v.tab==3 and checked)
        and (table.concat(family.ids," ").." "..(g and g[2] or "Needs review")):lower():find(q,1,true) then
      rows[#rows+1]={family.id,(g and g[2] or "Needs review").."    •    "..family.enabled.."/"..family.installed
        .." enabled    •    "..family.loaded.." loaded"..(checked and "    •    Checked" or ""),
        function() detail=g or family.id;returnPage=v.page;v.page=1 end,g and g[4] or nil}
    end
  end
  table.sort(rows,function(a,b) return a[1]:lower()<b[1]:lower() end)
  if #rows==0 then rows[1]={"No matching addon families","Try All installed or clear the search."} end
  return rows,("%d enabled families    •    %d installed families    •    %d folders"):format(active,count,#all),
    "Open a family for MRF coverage, remaining work, dependencies and client checks."
end

function M.consolidationOpen(tab)
  if R(InCombatLockdown) then return end
  if not view then
    view=M.sheet("Consolidation","MRF   /   Addon consolidation",{"Enabled","All installed","Checked","Cutover","Overlap"},build)
    M.flat(view.frame,279,498,90,"GameFontHighlightSmall"):SetText("Find family")
    search=M.entry(view.frame,367,489,133,48)
    search:SetText("")
    search:SetScript("OnTextChanged",function()
      detail=nil
      view.page=1
      view.refresh()
    end)
    M.btn(view.frame,509,489,83,"Refresh",view.refresh)
  end
  detail=nil
  view.open(tab or 1)
end
