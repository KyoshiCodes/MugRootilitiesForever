local _,M=...
local R=M.read
M.file("pvp",function()
  local view,selection,queued
  local function field(t,key)
    if type(t)=="table" then return R(function() return t[key] end) end
  end
  local function text(t,key)
    local v=field(t,key)
    if type(v)=="string" and v~="" then return v end
  end
  local function number(t,key)
    local v=field(t,key)
    if type(v)=="number" and v==v then return v end
  end
  local function amount(value)
    if not value then return "?" end
    if value>=1000000 then return ("%.2fM"):format(value/1000000) end
    if value>=1000 then return ("%.1fk"):format(value/1000) end
    return ("%.0f"):format(value)
  end
  local function bar(t,valueKey,maxKey)
    local value,cap=number(t,valueKey),number(t,maxKey)
    if not value or not cap or cap<=0 then return end
    return amount(value).." / "..amount(cap),math.max(0,math.min(1,value/cap))
  end

  local viz={
    [0]="GetIconAndTextWidgetVisualizationInfo",
    [1]="GetCaptureBarWidgetVisualizationInfo",
    [2]="GetStatusBarWidgetVisualizationInfo",
    [3]="GetDoubleStatusBarWidgetVisualizationInfo",
    [8]="GetTextWithStateWidgetVisualizationInfo",
    [17]="GetCaptureZoneVisualizationInfo",
    [20]="GetScenarioHeaderTimerWidgetVisualizationInfo",
  }
  function M.visibleObjectives()
    local zones={}
    local inside,kind=R(IsInInstance)
    if not inside or (kind~="pvp" and kind~="arena") then return zones,false end
    local ui=C_UIWidgetManager or {}
    local set=R(ui.GetTopCenterWidgetSetID)
    local widgets=set and R(ui.GetAllWidgetsBySetID,set)
    for _,widget in ipairs(type(widgets)=="table" and widgets or {}) do
      local kind,id=number(widget,"widgetType"),number(widget,"widgetID")
      local method=viz[kind]
      local data=method and id and R(ui[method],id)
      local shown=number(data,"shownState")
      if shown==nil and kind==0 then shown=number(data,"state") end
      if data and (shown==nil or shown~=0) then
        local title=text(data,"text") or text(data,"label") or text(data,"objectiveName")
        local description=text(data,"tooltip") or text(data,"tooltipText")
        local icon=number(data,"iconFileID")
        local detail,fraction
        if kind==3 then
          local left=bar(data,"leftBarValue","leftBarMax")
          local right=bar(data,"rightBarValue","rightBarMax") or bar(data,"rightBarValue","leftBarMax")
          if left or right then
            title=title or "Objective score"
            detail=(text(data,"leftBarText") or "Left").."   "..(left or "?").."    •    "..(text(data,"rightBarText") or "Right").."   "..(right or "?")
          end
        elseif kind==1 or kind==2 or kind==17 then
          detail,fraction=bar(data,"barValue","barMax")
          if detail then title=title or (kind==2 and "Objective progress" or "Capture progress") end
        end
        if title or detail then
          zones[#zones+1]={(icon and M.icon(icon) or "")..(title or "Objective"),detail or description or "",nil,description,
            number(widget,"orderIndex") or id,progress=fraction}
        end
      end
    end
    table.sort(zones,function(a,b) if a[5]==b[5] then return a[1]<b[1] end return a[5]<b[5] end)
    return zones,true
  end

  local function detailsSegments()
    local d=Details
    if type(d)~="table" or not M.loaded("Details") then return {} end
    local result,seen={},{}
    local function add(segment,kind)
      if type(segment)~="table" or seen[segment] then return end
      seen[segment]=true
      local n=R(segment.GetCombatName,segment)
      local duration=R(segment.GetCombatTime,segment)
      if type(duration)~="number" or duration<=0 then return end
      result[#result+1]={segment=segment,name=type(n)=="string" and n or "Combat segment",duration=duration,kind=kind}
    end
    add(R(d.GetCurrentCombat,d),"Current")
    local history=R(d.GetCombatSegments,d)
    if type(history)=="table" then
      for i=1,math.min(#history,12) do add(history[i],"Recent") end
    end
    return result
  end

  function M.detailsPlayerTotals(segment)
    local name,realm=R(UnitFullName,"player")
    name=name or R(UnitName,"player")
    local guid=R(UnitGUID,"player")
    if not name or type(segment)~="table" then return end
    local function playerTotal(container)
      for _,key in ipairs({realm and realm~="" and (name.."-"..realm) or name,name}) do
        local actor=R(segment.GetActor,segment,container,key)
        local serial=field(actor,"serial")
        if actor and (not serial or serial==guid) then
          local total=number(actor,"total")
          if total and total>=0 then return total end
        end
      end
    end
    return playerTotal(1),playerTotal(2)
  end

  local function detailsRows(v)
    local segments=detailsSegments()
    if selection then
      local present
      for _,row in ipairs(segments) do if row.segment==selection then present=row; break end end
      if not present then selection=nil
      else
        local damage,healing=M.detailsPlayerTotals(present.segment)
        local rows={
          {"Back to Details segments",present.name,function() selection=nil; v.page=1 end},
          {"Personal damage    •    "..amount(damage),damage and amount(damage/present.duration).." per second of segment time" or "Player data unavailable"},
          {"Personal healing    •    "..amount(healing),healing and amount(healing/present.duration).." per second of segment time" or "Player data unavailable"},
        }
        return rows,present.kind.." Details segment    •    "..math.floor(present.duration).."s"
      end
    end
    local rows={}
    for _,entry in ipairs(segments) do
      rows[#rows+1]={entry.name.."    •    "..entry.kind,math.floor(entry.duration).."s    •    Click for personal totals",function()
        selection=entry.segment; v.page=1
      end}
    end
    if #rows==0 then rows[1]={"No readable Details segments","Enable Details and finish a fight, then refresh."} end
    return rows,"Details recap    •    "..#segments.." visible segments"
  end

  local function build(v)
    if v.tab==2 then
      local rows,title=detailsRows(v)
      return rows,title,"Measures the selected Details segment. MRF encounter records keep their own boundaries."
    end
    local rows,inPvP=M.visibleObjectives()
    if #rows==0 then
      rows[1]={inPvP and "No supported objectives visible" or "Outside an instanced PvP match",
        "Shows supported top-center widgets when available. Use Capping for map-specific timers."}
    end
    return rows,"PvP objectives    •    "..(R(GetRealZoneText) or R(GetZoneText) or "Current match"),
      "Read-only client objectives. Values and text depend on the battleground."
  end

  function M.pvpProvidersOpen(tab)
    if not view then
      view=M.sheet("PvPProviders","MRF   /   PvP Objectives and Recap",{"Objectives","Details recap"},build)
      M.btn(view.frame,277,489,146,"MRF battle reports",function() view.frame:Hide(); M.battleOpen() end)
      M.btn(view.frame,431,489,162,"Refresh",view.refresh)
      local watch=CreateFrame("Frame")
      for _,event in ipairs({"UPDATE_UI_WIDGET","UPDATE_ALL_UI_WIDGETS","PLAYER_ENTERING_WORLD"}) do
        pcall(watch.RegisterEvent,watch,event)
      end
      watch:SetScript("OnEvent",function()
        if queued or not view.frame:IsVisible() or view.tab~=1 then return end
        if not (C_Timer and C_Timer.After) then view.refresh(); return end
        queued=true
        C_Timer.After(.2,function()
          queued=false
          if view.frame:IsVisible() and view.tab==1 then view.refresh() end
        end)
      end)
    end
    selection=nil
    view.open(tab or 1)
  end
end)
