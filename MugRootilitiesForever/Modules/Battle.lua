local _,M=...
M.file("pvp",function()
  local db=MRFCharacter.pvp
  db.observed=db.observed or {}
  local view,rival,selected,zone
  local metrics={{"blows","Final blows"},{"hk","Honorable kills"},{"deaths","Deaths"},{"damage","Damage"},{"healing","Healing"}}
  db.compare=db.compare or {window=5,rates=false,allMaps=false}
  local compare=db.compare
  -- Scout has already excluded duplicate casts, inaccessible units and short base cooldowns.
  local mutedUntil={}
  function M.patternRows(p,v)
    local rows,groups={},{}
    local fights,casts,focused=0,0,0
    for _,f in ipairs(p.recent or {}) do
      if f.summary then fights=fights+1; casts=casts+f.summary.n end
      if f.focus then focused=focused+1 end
    end
    rows[1]={#(p.recent or {}).." retained encounters    •    "..focused.." targeting you",
      fights.." fights with cast observations    •    "..casts.." casts    •    Hover Encounters for sequences."}
    p.watched=p.watched or {}
    rows[2]={"Spell alerts    •    "..(p.alertMode or "Off"),"Click to cycle Off, Selected or All for this rival. Enable PvP alerts for sampling.",function()
      p.alertMode=p.alertMode=="Selected" and "All" or p.alertMode=="All" and "Off" or "Selected"
    end}
    rows[3]={"Minimum alert gap    •    "..(p.alertGap or 10).."s","Click to cycle 5, 10 and 30 seconds. Alerts appear in local chat.",function()
      local gap=p.alertGap or 10
      p.alertGap=gap==5 and 10 or gap==10 and 30 or 5
    end}
    for _,a in ipairs(db.observed) do
      if a.guid==p.guid then
        local g=groups[a.id] or {last=a,n=0,gaps={}}
        g.n=g.n+1
        if a.at and g.newer and g.newer>a.at and g.newer-a.at<=180 then g.gaps[#g.gaps+1]=g.newer-a.at end
        g.newer=a.at; groups[a.id]=g
      end
    end
    local sorted={}
    for id,g in pairs(groups) do sorted[#sorted+1]=g end
    table.sort(sorted,function(a,b) if a.n==b.n then return a.last.id<b.last.id end return a.n>b.n end)
    for _,g in ipairs(sorted) do
      local a=g.last
      local count=#g.gaps
      table.sort(g.gaps)
      local detail=count>0 and ("Median observed gap %.1fs (%d)"):format((g.gaps[math.ceil(count/2)]+g.gaps[math.floor(count/2)+1])/2,count) or "No repeat within 180s"
      rows[#rows+1]={(p.watched[a.id] and "|cffb5ed78Watching|r    " or "")..a.spell.." ×"..g.n,
        detail.."    •    "..a.when,function() p.watched[a.id]=not p.watched[a.id] or nil end}
    end
    return rows,M.classBadge(p.class,p.name).."    •    Last 120 casts across opponents","Click a spell to select it. Observed intervals can miss casts and do not predict readiness."
  end
  function M.observeAbility(a)
    M.rivalCast(a)
    local p=db.rivals[a.guid]
    if db.alerts and p and (p.alertMode=="All" or p.alertMode=="Selected" and p.watched and p.watched[a.id]) then
      local now=GetTime()
      for guid,t in pairs(mutedUntil) do if t<=now then mutedUntil[guid]=nil end end
      if not mutedUntil[a.guid] then
        mutedUntil[a.guid]=now+(p.alertGap or 10)
        M.say(M.classBadge(p.class,p.name).."    •    Observed "..a.spell)
      end
    end
    local log=db.observed
    table.insert(log,1,{at=M.read(GetServerTime),guid=a.guid,name=a.name,class=a.class,spell=a.spell,id=a.id,
      when=M.read(date,"%m/%d %H:%M") or "Recent",area=M.read(GetZoneText) or "?",base=a.duration})
    if #log>120 then table.remove(log) end
  end
  function M.rivalCells(guid)
    local matches={}
    for _,e in ipairs(db.stats.recent) do
      local p=db.rivals[e.guid]
      if (guid and guid==e.guid) or (not guid and p and p.star) then matches[#matches+1]=e end
    end
    return M.pvpCells(matches,"all")
  end
  local function olderMatches(history,match,limit,allMaps)
    local list,found={},false
    for _,row in ipairs(history) do
      if row==match then found=true
      elseif found and (allMaps or row.area==match.area) then
        list[#list+1]=row
        if #list>=limit then break end
      end
    end
    return list
  end

  function M.compareMatch(match,window,rates,allMaps)
    local list=olderMatches(db.matches,match,window,allMaps)
    local compared={n=#list,wins=0,values={}}
    for _,row in ipairs(list) do if row.won then compared.wins=compared.wins+1 end end
    for _,metric in ipairs(metrics) do
      local name=metric[1]
      local value=match[name]
      if rates then value=value and match.duration and match.duration>0 and value*600/match.duration or nil end
      local sum,seconds,n=0,0,0
      for _,row in ipairs(list) do
        local x=row[name]
        local timed=row.duration and row.duration>0
        if type(x)=="number" and (not rates or timed) then
          n=n+1
          sum=sum+x
          if rates then seconds=seconds+row.duration end
        end
      end
      local prior=n>0 and (rates and sum*600/seconds or sum/n) or nil
      compared.values[name]={actual=value,prior=prior,count=n,
        delta=value and prior and value-prior or nil}
    end
    return compared
  end

  local function number(n)
    if n==nil then return "—" end
    if math.abs(n)>=100000 then return ("%.1fk"):format(n/1000) end
    return ("%.1f"):format(n)
  end

  local function latest()
    for _,record in ipairs(db.matches) do
      if not zone or record.area==zone then return record end
    end
  end

  local function comparison(v)
    local match=selected or latest()
    local rows={{"Baseline    •    Last "..compare.window.." "..(compare.allMaps and "games" or "on this map"),
      "Click for 3, 5 or 10 games. Right-click to switch between this map and all maps.",function(mouse)
        if mouse=="RightButton" then compare.allMaps=not compare.allMaps
        else compare.window=compare.window==3 and 5 or compare.window==5 and 10 or 3 end
      end},
      {"View    •    "..(compare.rates and "Per 10 minutes" or "Scoreboard totals"),
        "Click to switch. Timed rates use total observed match minutes.",function() compare.rates=not compare.rates end}}
    if not match then
      rows[3]={"No completed match to compare","Open the native scoreboard after a finished game."}
      return rows,"Match comparison"
    end
    local ref=M.compareMatch(match,compare.window,compare.rates,compare.allMaps)
    for _,metric in ipairs(metrics) do
      local result=ref.values[metric[1]]
      local delta=result.delta and ((result.delta>=0 and "+" or "")..number(result.delta)) or "—"
      rows[#rows+1]={metric[2].."    •    "..number(result.actual),
        "Earlier "..number(result.prior).."    •    Change "..delta.."    •    "..result.count.." games",
        nil,"Selected result, earlier average and difference. Missing data is excluded from the average."}
    end
    local zoneName=match.area or "Unknown map"
    local subtitle=ref.n>0 and (ref.wins.."/"..ref.n.." prior wins") or "No earlier sample"
    return rows,zoneName.."    •    "..(match.won and "Win" or "Loss").."    •    "..subtitle,
      "Earlier games only. Open History to switch matches. Rates depend on available duration."
  end

  local function build(v)
    local rows,top,foot={},"",""
    local id=rival and rival.guid
    v.clear:SetShown((v.tab<=2 and zone~=nil) or ((v.tab==3 or v.tab==4) and rival~=nil))
    v.clear:SetText(v.tab<=2 and "All maps" or "Clear rival")
    if v.tab==5 then return comparison(v) end
    if v.tab==1 then
      local s=M.matchStats(db.matches,zone)
      top=(zone or "All maps").."    •    "..s.wins.." wins / "..(s.games-s.wins).." losses"
      foot="Click to compare with the same map. Right-click to filter by map. Up to 30 verified results."
      for _,m in ipairs(db.matches) do
        if not zone or m.area==zone then
          rows[#rows+1]={(m.won and "|cffafee7fWin|r" or "|cffff9365Loss|r").."    •    "..m.area.."    •    "..m.when,
            (m.blows or "?").." final    •    "..(m.deaths or "?").." deaths    •    "..(m.damage or "?").." damage    •    "..(m.healing or "?").." healing",
            function(mouse)
              if mouse=="RightButton" then zone=m.area; selected=m; v.page=1 else selected=m; v.select(2) end
            end}
        end
      end
      if #rows==0 then rows[1]={"No verified team results","Finish a battleground and open the scoreboard before leaving."} end
    elseif v.tab==2 then
      local m=selected
      if not m then
        for _,a in ipairs(db.matches) do if not zone or a.area==zone then m=a; break end end
      end
      top=m and m.area.."    •    "..m.when.."    •    "..(m.won and "Win" or "Loss") or "Match details"
      foot="Prior averages exclude this match, later games and unavailable numbers. Rates use full match time."
      if m then
        local prior,found={},false
        for _,a in ipairs(db.matches) do
          if found and a.area==m.area then prior[#prior+1]=a end
          if a==m then found=true end
        end
        local previous=M.matchStats(prior)
        for _,entry in ipairs(metrics) do
          local k,title=entry[1],entry[2]
          local value,ref=m[k],previous[k]
          local rate=m.duration and value and ("    •    %.1f/min"):format(60*value/m.duration) or ""
          rows[#rows+1]={title.."    •    "..(value or "?")..rate,
            ref and ("Prior average %.1f    •    %d games"):format(ref.sum/ref.n,ref.n) or "No earlier sample for this map"}
        end
        rows[6]={"Match length",m.duration and ("%d:%02d"):format(math.floor(m.duration/60),math.floor(m.duration%60)) or "Unavailable"}
        rows[7]={"Compare recent games","Open the selected match against earlier reports.",function() selected=m; v.select(5) end}
      else rows[1]={"Choose a match","Open History first."} end
    elseif v.tab==3 then
      local cells,missing=M.rivalCells(id)
      top=(rival and rival.name or "Marked rivals").."    •    "..#cells.." cells    •    "..missing.." unmapped"
      foot="Last 60 personal results. Click for details. Right-click to map your positions in that zone."
      for _,c in ipairs(cells) do
        rows[#rows+1]={c.name,c.detail,function(mouse)
          if mouse=="RightButton" then
            M.rivalMap(cells,c,v.frame)
          else v.frame:Hide(); M.openCell(c) end
        end}
      end
      if #rows==0 then rows[1]={"No mapped results","Open a rival profile or mark a rival and record a kill or attributed death."} end
    else
      local groups={}
      for i,a in ipairs(db.observed) do
        if not id or a.guid==id then
          local key=a.guid.."/"..a.id
          groups[key]=groups[key] or {last=a,n=0,index=i}
          groups[key].n=groups[key].n+1
        end
      end
      for _,g in pairs(groups) do
        local a=g.last
        rows[#rows+1]={M.classBadge(a.class,a.name).."    •    "..a.spell.." ×"..g.n,
          a.when.."    •    "..a.area.."    •    Base cooldown "..a.base.."s",function()
            local p=db.rivals[a.guid]
            if p then v.frame:Hide(); M.rivalOpen(p) else M.say("No retained profile for this opponent.") end
          end,nil,g.n,g.index}
      end
      table.sort(rows,function(a,b) if a[5]==b[5] then return a[6]<b[6] end return a[5]>b[5] end)
      top=(rival and rival.name or "All opponents").."    •    "..#db.observed.." / 120 casts retained"
      foot="PvP alerts required. Visible successful casts with base cooldown ≥5s. Targets and readiness unknown."
      if #rows==0 then rows[1]={"No observed abilities","Enable PvP alerts and watch visible opponents."} end
    end
    return rows,top,foot
  end
  function M.battleOpen(person,match,tab)
    rival,zone,selected=person,nil,match
    if not view then
      view=M.sheet("Battle","MRF   /   Battle reports",{"History","Match details","Rival map","Abilities","Compare"},build)
      view.clear=M.btn(view.frame,274,489,112,"",function()
        if view.tab<=2 then zone=nil; selected=nil else rival=nil end
        view.select(view.tab)
      end)
      M.btn(view.frame,390,489,66,"Trends",function() view.frame:Hide(); M.trendsOpen() end)
      M.btn(view.frame,460,489,77,"Objectives",function() view.frame:Hide(); M.pvpProvidersOpen(1) end)
      M.btn(view.frame,541,489,53,"Refresh",view.refresh)

    end
    view.open(tab or (match and 2 or person and 3 or 1))
  end
  function M.matchCompareOpen() M.battleOpen(nil,db.matches[1],5) end
  function M.lastMatchOpen()
    local match=db.matches[1]
    if match then M.battleOpen(nil,match)
    else M.battleOpen() end
  end
end)
