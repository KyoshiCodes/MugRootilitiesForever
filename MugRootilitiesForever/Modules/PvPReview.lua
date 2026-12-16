local _,M=...
M.file("pvp",function()
  local R=M.read
  local db=MRFCharacter
  local config=db.pvpReview or {}
  db.pvpReview=config
  local spans={{"24 hours",86400},{"7 days",604800},{"30 days",2592000}}
  local modes={{"All PvP"},{"World","world"},{"BG / arena","bg"}}
  config.span=spans[config.span] and config.span or 2
  config.mode=modes[config.mode] and config.mode or 1
  local view,filter
  local period=1

  local function snapshot(now,span,mode)
    local recent,cap=M.pvpResults()
    local result={{k=0,d=0,events={}},{k=0,d=0,events={}},unavailable=0,retained=#recent}
    for _,event in ipairs(recent) do
      local time=event.at
      if type(time)=="number" and time>0 and time<=now then
        result.oldest=math.min(result.oldest or time,time)
        if (not mode or mode==event.mode) and (event.kind=="k" or event.kind=="d") then
          local bucket=time>now-span and result[1] or time>now-2*span and result[2]
          if bucket then
            bucket[event.kind]=bucket[event.kind]+1
            bucket.events[#bucket.events+1]=event
          end
        end
      elseif not mode or mode==event.mode then
        result.unavailable=result.unavailable+1
      end
    end
    if #recent>=cap then
      local oldest=result.oldest or now
      result[1].partial=oldest>now-span
      result[2].partial=oldest>now-2*span
    end
    return result
  end

  local function numbers(bucket)
    return ("%d kills    •    %d deaths"):format(bucket.k,bucket.d)
  end

  local function short(bucket)
    return ("%dK / %dD"):format(bucket.k,bucket.d)
  end

  local function groupKey(event,field)
    return event[field] or "Unknown"
  end

  local function groupName(event,field)
    if field=="guid" then return event.name or "Unknown rival",event.class end
    return groupKey(event,field),field=="class" and event.class or nil
  end

  local function groupRows(v,result,field)
    local groups,ordered={},{}
    for side,bucket in ipairs(result) do
      for _,event in ipairs(bucket.events) do
        local key=groupKey(event,field)
        local row=groups[key]
        if not row then
          local name,class=groupName(event,field)
          row={key=key,name=name,class=class,{k=0,d=0},{k=0,d=0}}
          groups[key]=row
          ordered[#ordered+1]=row
        end
        local count=row[side]
        count[event.kind]=count[event.kind]+1
      end
    end
    table.sort(ordered,function(a,b)
      if a[1].d~=b[1].d then return a[1].d>b[1].d end
      if a[1].k~=b[1].k then return a[1].k>b[1].k end
      if a[2].d~=b[2].d then return a[2].d>b[2].d end
      if a[2].k~=b[2].k then return a[2].k>b[2].k end
      if a.name~=b.name then return a.name<b.name end
      return a.key<b.key
    end)
    local rows={}
    for _,group in ipairs(ordered) do
      local detail=("Current %s    •    Prior %s"):format(short(group[1]),short(group[2]))
      local rival=field=="guid" and db.pvp.rivals[group.key]
      rows[#rows+1]={M.classBadge(group.class,group.name),detail,function(mouse)
        if mouse=="RightButton" then
          if rival then v.frame:Hide(); M.rivalOpen(rival) end
        else
          filter={field=field,key=group.key,name=group.name}
          period=(group[1].k+group[1].d)>0 and 1 or 2
          v.select(5)
        end
      end,detail.."\nClick for results."..(rival and " Right-click for this rival's profile." or "")}
    end
    return rows
  end

  local function openDetails(v,event)
    v.frame:Hide()
    M.statsOpen(2,event,v.resume)
  end

  local function build(v)
    local span,mode=spans[config.span],modes[config.mode]
    v.window:SetText(span[1].."  >")
    v.mode:SetText(mode[1].."  >")
    v.period:SetShown(v.tab==5)
    v.period:SetText(period==1 and "Current  >" or "Prior  >")
    v.clear:SetShown(v.tab==5 and filter~=nil)
    local now=R(GetServerTime)
    if type(now)~="number" or now<=0 then
      return {{"Time unavailable","Refresh after the client reports server time."}},"PvP period review"
    end
    local result=snapshot(now,span[2],mode[2])
    local current,prior=result[1],result[2]
    local clipped=current.partial or prior.partial
    local top=("%s    •    %s    •    %s vs %s"):format(mode[1],span[1],short(current),short(prior))
    local foot=clipped and "The retained history ends within these windows. Counts cover retained results."
      or "Confirmed final blows and attributed deaths. Counts use retained, dated results."
    local rows
    if v.tab==1 then
      local oldest=result.oldest and R(date,"%Y-%m-%d %H:%M",result.oldest) or "Unknown"
      rows={
        {"Current period    •    "..numbers(current),current.partial and "Partial retention    •    Click for results" or "Click for retained results",
          function() period,filter=1,nil; v.select(5) end},
        {"Preceding period    •    "..numbers(prior),prior.partial and "Partial retention    •    Click for results" or "Equal-length period before the current window",
          function() period,filter=2,nil; v.select(5) end},
        {"History coverage    •    "..result.retained.." retained","Oldest dated result "..oldest.."    •    "..result.unavailable.." undated or outside server time"},
        {"Rival breakdown","Compare confirmed results per opponent.",function() v.select(2) end},
        {"Zone breakdown","Review locations where you recorded PvP results.",function() v.select(3) end},
        {"Class breakdown","Review kills and attributed deaths by class.",function() v.select(4) end}
      }
    elseif v.tab==5 then
      rows={}
      local bucket=result[period]
      top=(period==1 and "Current" or "Preceding").."    •    "..span[1].."    •    "..mode[1]..(filter and ("    •    "..filter.name) or "")
      for _,event in ipairs(bucket.events) do
        if not filter or groupKey(event,filter.field)==filter.key then
          local prefix=event.kind=="k" and "|cff9ad873Kill|r" or "|cffff9265Death|r"
          rows[#rows+1]={prefix.."    "..M.classBadge(event.class,event.name or "Unknown"),
            (event.when or "Timestamp unavailable").."    •    "..(event.zone or "Unknown zone"),function() openDetails(v,event) end}
        end
      end
    else
      rows=groupRows(v,result,({"","guid","zone","class"})[v.tab])
    end
    if #rows==0 then rows[1]={"No dated results in this view","Change the time window, mode, or result filter."} end
    return rows,top,foot
  end

  function M.pvpReviewOpen()
    if not view then
      view=M.sheet("PvPReview","MRF   /   PvP period review",{"Overview","Rivals","Zones","Classes","Results"},build)
      view.clear=M.btn(view.frame,331,13,126,"Clear filter",function() filter=nil; view.select(5) end)
      view.window=M.btn(view.frame,276,489,105,"Window",function()
        config.span=config.span%#spans+1; period,filter=1,nil; view.select(view.tab)
      end)
      view.mode=M.btn(view.frame,386,489,98,"Mode",function()
        config.mode=config.mode%#modes+1; period,filter=1,nil; view.select(view.tab)
      end)
      view.period=M.btn(view.frame,490,489,101,"Current",function()
        period=3-period; view.select(5)
      end)
    end
    period,filter=1,nil
    view.open(1)
  end

  function M.refreshPvPReview()
    if view and view.frame:IsVisible() then view.refresh() end
  end
end)
