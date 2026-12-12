local _,M=...
local R=M.read
M.file("pvp",function()
  local db=MRFCharacter.pvp
  local view,scope,size=nil,1,10
  local modes={"all","world","bg"}
  local labels={"All","World","BG / arena"}
  local function share(t)
    local n=t.k+t.d
    return n>0 and ("%.0f%% (%d/%d)"):format(100*t.k/n,t.k,n) or "No sample"
  end
  function M.trendGroups(field,mode,n)
    local groups,used={},0
    for _,e in ipairs(db.stats.recent) do
      if mode=="all" or mode==e.mode then
        if used>=n*2 then break end
        local key=e[field] or "Unknown"
        local group=groups[key] or {key=key,last=e,{k=0,d=0},{k=0,d=0}}
        groups[key]=group
        local t=group[used<n and 1 or 2]
        t[e.kind]=t[e.kind]+1
        used=used+1
      end
    end
    return groups,used
  end
  local _,class=UnitClass("player")
  local reminders={
    HUNTER="Review Disengage and trap placement before opponents close the gap.",
    WARLOCK="Review Fear timing and whether your demon was ready to help.",
    PRIEST="Check Power Word: Shield timing and your escape route before control.",
    MAGE="Review Blink positioning and Ice Block timing against concentrated pressure.",
    ROGUE="Review Vanish and Sprint timing before committing to another exchange.",
    DRUID="Check Barkskin timing and whether you had room to disengage.",
    PALADIN="Review Divine Protection and Divine Shield availability before the next push.",
    SHAMAN="Check Grounding and Tremor Totem placement against incoming control.",
    WARRIOR="Review Shield Wall availability and pressure before committing to a charge."
  }
  local function build(v)
    local rows={}
    v.battle:SetShown(v.tab==4)
    v.mode:SetShown(v.tab<4); v.size:SetShown(v.tab<4)
    v.mode:SetText(labels[scope].."   >"); v.size:SetText(size.." results   >")
    if v.tab==4 then
      local samples,miss,pressure=0,0,0
      local examples={}
      for _,f in ipairs(db.history) do
        local r=f.report
        if r and r.sampled then
          samples=samples+1
          if (f.peak or 0)>=2 then pressure=pressure+1 end
          if r.cc>0 and r.used==0 then
            miss=miss+1
            examples[#examples+1]={f.when.."    •    "..f.area,r.cc.." control effects    •    Click for timeline",function() v.frame:Hide(); M.commandOpen(f) end}
          end
        end
      end
      rows[1]={miss.." sampled fights with control and no recognized defensive cast",
        miss>0 and "Review the opening and check whether a defensive was available before control." or "Enable sampling and review recorded casts after combat."}
      rows[2]={pressure.." sampled fights with multiple visible attackers targeting you",
        pressure>0 and "Review escape routes and positioning before the next engagement." or "No recorded multi-target pressure in this sample."}
      if miss>0 or pressure>0 then
        rows[3]={M.classBadge(class,"Preparation check"),reminders[class] or "Review your defensive bindings."}
      end
      local actions={}
      M.defenseRows(actions)
      for _,row in ipairs(actions) do rows[#rows+1]=row end
      for _,row in ipairs(examples) do rows[#rows+1]=row end
      return rows,samples.." sampled fights    •    All modes    •    Current action slots below","English direct spells only. No cast recorded does not prove an ability was usable."
    end
    local field=({"class","guid","zone"})[v.tab]
    local groups,used=M.trendGroups(field,modes[scope],size)
    for key,g in pairs(groups) do
      local e=g.last
      local label=key
      if field=="class" and e.class then label=M.classBadge(e.class,e.class) end
      if field=="guid" then label=M.classBadge(e.class,e.name).."    •    "..e.zone end
      local a,b=g[1],g[2]
      local delta=""
      if a.k+a.d>=3 and b.k+b.d>=3 then
        delta=("    •    %+.0f points"):format(100*(a.k/(a.k+a.d)-b.k/(b.k+b.d)))
      else delta="    •    Small sample" end
      rows[#rows+1]={label.."    •    "..a.d.." recent deaths",share(a).." now    •    "..share(b).." prior"..delta,
        function()
          v.frame:Hide()
          if field=="guid" and db.rivals[key] then M.rivalOpen(db.rivals[key]) else M.statsOpen(2,e) end
        end,"Most recent matching result    •    "..e.when.."    •    "..e.zone,a.d*100+a.k}
    end
    table.sort(rows,function(a,b) if a[5]==b[5] then return a[1]<b[1] end return a[5]>b[5] end)
    if #rows==0 then rows[1]={"No matching results","Confirmed kills and attributed deaths from PvP statistics appear here."} end
    return rows,labels[scope].."    •    Kill share    •    Last "..math.min(size,used).." vs previous "..math.max(0,used-size),
      "Kills / results. Group encounters count. Click to inspect the latest result or opponent."
  end
  function M.trendsOpen()
    if not view then
      view=M.sheet("Trends","MRF   /   PvP trends",{"Classes","Opponents","Zones","Defensive review"},build)
      view.battle=M.btn(view.frame,285,489,183,"Battle reports",function() view.frame:Hide(); M.battleOpen() end)
      view.mode=M.btn(view.frame,275,489,110,"",function() scope=scope%3+1; view.select(view.tab) end)
      view.size=M.btn(view.frame,390,489,114,"",function() size=size%30+10; view.select(view.tab) end)
      M.btn(view.frame,509,489,84,"Refresh",view.refresh)
    end
    view.open(1)
  end
end)

M.file("plan",function()
  local view,horizon,pvp=nil,5,false
  local _,class=UnitClass("player")
  local function build(v)
    local rows={}
    local level=R(UnitLevel,"player") or 0
    local path=M.levelPath
    local top=M.classBadge(class,path and path.title or "Manual").."    •    Level "..level
    local foot="Suggestions only. Verify prerequisites and available points before spending."
    v.range:SetShown(v.tab==1); v.range:SetText(horizon==60 and "All levels   >" or "Next "..horizon.." levels   >")
    v.weights:SetShown(v.tab==2); v.weights:SetText(pvp and "PvP   >" or "Leveling   >")
    if v.tab==1 then
      local data=M.scanTalents()
      local steps=M.levelSteps(data)
      if steps then
        for i,step in ipairs(steps) do
          local t,at=step.talent,i+9
          if at<=level+horizon and (not t.rank or t.rank<step.rank) then
            local state=not t.rank and "Check live rank" or at<=level and "Review gap" or "Upcoming"
            rows[#rows+1]={M.icon(t.icon).."Level "..at.."    •    "..t.name.." "..step.rank.."/"..t.max,
              state.."    •    "..data.trees[t.tab].."    •    Live "..(t.rank or "?"),function() v.frame:Hide(); M.showTree(t.tab) end}
          end
        end
      end
      if #rows==0 then rows[1]={steps and "No outstanding ranks in this range" or "No compatible path","Review your build or extend the level range."} end
    elseif v.tab==2 then
      local _,summary,list=M.gearAdvice(pvp and 2 or 1)
      top=summary
      for _,r in ipairs(list) do
        rows[#rows+1]={r[1],r[2],function() v.frame:Hide(); M.gearOpen(pvp and 2 or 1) end,r[4]}
      end
      rows[#rows+1]={"Enchant equipped items","Click to check slot recommendations and materials.",function() v.frame:Hide(); M.gearOpen(4) end}
      foot="Ranked bag comparisons. Check set bonuses and equip restrictions. Hover for sources."
    elseif v.tab==3 then
      rows=M.trackedGear()
      foot="Tracked GearQuest hunts. Hover for full source instructions."
    else
      rows,top,foot=M.trainingRows()
    end
    return rows,top,foot
  end
  function M.roadmapOpen()
    if not view then
      view=M.sheet("Roadmap","MRF   /   Progression roadmap",{"Talents","Equipment","Gear hunts","Training"},build)
      view.range=M.btn(view.frame,275,489,136,"",function() horizon=horizon==5 and 10 or horizon==10 and 60 or 5; view.select(1) end)
      view.weights=M.btn(view.frame,275,489,136,"",function() pvp=not pvp; view.select(2) end)
      M.btn(view.frame,416,489,86,"Builds",function() view.frame:Hide(); M.buildOpen() end)
      M.btn(view.frame,507,489,86,"Refresh",view.refresh)
    end
    local _,kind=R(IsInInstance)
    pvp=kind=="pvp" or kind=="arena"
    view.open(1)
  end
end)
