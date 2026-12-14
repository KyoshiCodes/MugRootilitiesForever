local _,M=...
local R=M.read
M.file("meter",function()
  local view,primary,reference
  local pickSide,returnTab=2,1
  local db=MRFCharacter.meter
  local measures={
    {"XP","xp",1,"%.0f"},
    {"Net gold","net",10000,"%.2fg"},
    {"Personal loot","count",1,"%.1f"},
    {"Group kills","kills",1,"%.1f"},
    {"Reputation","rep",1,"%.1f"}
  }

  local function present(run)
    if not run then return false end
    for _,saved in ipairs(db.saved) do if saved==run then return true end end
    return false
  end

  local function findEarlier(run)
    local older,fallback
    for _,saved in ipairs(db.saved) do
      if older then
        fallback=fallback or saved
        if run.farm and run.farm==saved.farm then return saved end
      elseif saved==run then older=true end
    end
    return fallback
  end

  local function value(raw,run,divisor)
    if type(raw)~="number" then return end
    if not db.compareRate then return raw/divisor end
    if type(run.elapsed)=="number" and run.elapsed>=60 then return raw*3600/run.elapsed/divisor end
  end

  local function formatted(n,pattern)
    return n~=nil and pattern:format(n) or "—"
  end

  local function comparison(a,b,pattern)
    local delta="—"
    if a~=nil and b~=nil then delta=(a>b and "+" or "")..pattern:format(a-b) end
    return "A "..formatted(a,pattern).."    •    B "..formatted(b,pattern).."    •    Change "..delta
  end

  local function choose(tab)
    returnTab,pickSide=tab,primary and 2 or 1
    view.select(4)
  end

  local function pairedRow(tab)
    return {"A    •    "..(primary and primary.title or "Choose run A"),
      "B    •    "..(reference and reference.title or "Choose run B"),function() choose(tab) end,
      "Click to choose two saved sessions. Change is A minus B."}
  end

  local function minutes(run)
    return type(run.elapsed)=="number" and run.elapsed/60 or nil
  end

  local function summary(rows)
    rows[#rows+1]={"Active time",comparison(minutes(primary),minutes(reference),"%.1f min")}
    for _,m in ipairs(measures) do
      local a,b=value(primary[m[2]],primary,m[3]),value(reference[m[2]],reference,m[3])
      rows[#rows+1]={m[1]..(db.compareRate and " per hour" or ""),comparison(a,b,m[4])}
    end
  end

  local function lootCounts(run,ids)
    if type(run.items)~="table" then return end
    local counts={}
    for _,row in pairs(run.items) do
      if type(row.id)=="number" and type(row.n)=="number" then
        counts[row.id]=(counts[row.id] or 0)+row.n
        ids[row.id]=true
      end
    end
    return counts
  end

  local function loot(rows)
    local ids={}
    local ac,bc=lootCounts(primary,ids),lootCounts(reference,ids)
    local deltas={}
    for id in pairs(ids) do
      local a=value(ac and (ac[id] or 0),primary,1)
      local b=value(bc and (bc[id] or 0),reference,1)
      local name,link,_,_,_,_,_,_,_,icon=R(C_Item and C_Item.GetItemInfo or GetItemInfo,id)
      deltas[#deltas+1]={M.icon(icon)..(name or ("Item #"..id)),comparison(a,b,db.compareRate and "%.1f" or "%.0f"),
        nil,nil,a and b and math.abs(a-b) or 0,id,link=link}
    end
    table.sort(deltas,function(a,b) if a[5]==b[5] then return a[6]<b[6] end return a[5]>b[5] end)
    for _,row in ipairs(deltas) do rows[#rows+1]=row end
    if #deltas==0 then rows[#rows+1]={"No recorded items","This tab uses personal loot receipts."} end
  end

  local function zoneLine(side,zone)
    if not zone or type(zone.elapsed)~="number" then return side.." —" end
    local unit=db.compareRate and "/h" or ""
    local xp=formatted(value(zone.xp,zone,1),"%.0f")
    local net=formatted(value(zone.net,zone,10000),"%.2f")
    return ("%s %.1fm    %s XP%s    %sg%s"):format(side,zone.elapsed/60,xp,unit,net,unit)
  end

  local function zones(rows)
    local a,b=M.savedRunZones(primary),M.savedRunZones(reference)
    local seen,names={},{}
    for _,set in ipairs({a,b}) do
      for name in pairs(set) do
        if not seen[name] then seen[name]=true; names[#names+1]=name end
      end
    end
    table.sort(names)
    for _,name in ipairs(names) do
      rows[#rows+1]={name,zoneLine("A",a[name]).."    •    "..zoneLine("B",b[name])}
    end
    if #names==0 then rows[#rows+1]={"No zone timing available","Older mixed-zone sessions have no reliable split."} end
  end

  local function build(v)
    if not present(primary) then primary=nil end
    if not present(reference) then reference=nil end
    v.mode:SetText(db.compareRate and "Per hour" or "Totals")
    v.mode:SetShown(v.tab~=4)
    v.swap:SetText(v.tab==4 and (pickSide==1 and "Picking A" or "Picking B") or "Swap A and B")
    v.swap:SetEnabled(v.tab==4 or (primary~=nil and reference~=nil))
    local rows={pairedRow(v.tab)}
    if v.tab==4 then
      rows[1][3]=nil
      local other=reference
      if pickSide==2 then other=primary end
      for _,run in ipairs(db.saved) do
        local label=(run==primary and "A    •    " or run==reference and "B    •    " or "")..run.title
        rows[#rows+1]={label,formatted(minutes(run),"%.1f min").."    •    "..(run.farm or run.recordedZone or "Untagged"),
          run~=other and function()
            if pickSide==1 then primary=run else reference=run end
            if primary and reference then v.select(returnTab)
            else pickSide=primary and 2 or 1; v.page=1 end
          end}
      end
      if #rows==1 then rows[2]={"No saved runs","Record and save a session in Session Meter."} end
      return rows,pickSide==1 and "Choose run A" or "Choose run B","Click Picking A or Picking B to change which side you are choosing."
    end
    if not (primary and reference) then
      rows[#rows+1]={"Choose two saved runs","Open Select runs to pick both sides.",function() choose(v.tab) end}
      return rows,"Run comparison"
    end
    local foot="Change is A minus B. Hourly values require one minute on each measured side."
    if v.tab==1 then summary(rows)
    elseif v.tab==2 then loot(rows)
    else zones(rows); foot="Only attributable time and gains are shown. Legacy mixed-zone runs can have blank sides." end
    local title=primary.farm and primary.farm==reference.farm and ("Farm tag    •    "..primary.farm) or "Saved run comparison"
    return rows,title,foot
  end

  function M.runCompareOpen(run)
    if present(run) then
      primary,reference=run,findEarlier(run)
    elseif not present(primary) or not present(reference) then
      primary=db.saved[1]
      reference=primary and findEarlier(primary)
    end
    if not view then
      view=M.sheet("RunCompare","Run comparison",{"Summary","Loot","Zones","Select runs"},build)
      view.swap=M.btn(view.frame,276,489,102,"Swap A and B",function()
        if view.tab==4 then pickSide=3-pickSide
        else primary,reference=reference,primary end
        view.page=1
        view.refresh()
      end)
      view.mode=M.btn(view.frame,382,489,102,"Totals",function()
        db.compareRate=not db.compareRate or nil
        view.refresh()
      end)
      M.btn(view.frame,488,489,102,"Run journal",function() view.frame:Hide(); M.runsOpen(5) end)
    end
    returnTab,pickSide=1,primary and 2 or 1
    view.open(primary and reference and 1 or 4)
  end

  function M.refreshRunCompare()
    if view and view.frame:IsVisible() then view.refresh() end
  end
end)
