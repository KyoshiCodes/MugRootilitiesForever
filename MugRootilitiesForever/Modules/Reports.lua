local _,M=...
local R=M.read
M.file("home",function()
  local c=MRFCharacter
  local db=c.hub
  local selected,mode,group
  local function name(id) return R(C_Item and C_Item.GetItemInfo or GetItemInfo,id) or "Item #"..id end
  local function recap(v,go)
    local rows={}
    local rivals=c.pvp.rivals
    local p=rivals[selected]
    if not p then
      for guid,r in pairs(rivals) do
        if r.recent and #r.recent>0 then
          local d=r.duel or {}
          rows[#rows+1]={M.classBadge(r.class,r.name or "?").."    •    "..#r.recent.." fights",
            (d.k or 0).." kills / "..(d.d or 0).." deaths   •   "..(r.zone or "?"),function(mouse)
              if mouse=="RightButton" then go(M.rivalOpen,r)() else selected=guid; v.page=1 end
            end,nil,r.time or 0}
        end
      end
      table.sort(rows,function(a,b) return a[5]>b[5] end)
      if #rows==0 then rows[1]={"No fights yet","Enable PvP alerts for visible enemy ability sampling."} end
      return rows,"Rival reports    •    Most recently seen first","Click for spell timelines and matchup patterns. Right-click for the full rival profile."
    end
    local openers,focus,seconds,observed={},0,0,0
    for _,f in ipairs(p.recent) do
      if f.focus then focus=focus+1 end
      seconds=seconds+f.duration
      local s=f.summary
      if s and s.names and s.names[1] then
        observed=observed+1
        openers[s.names[1]]=(openers[s.names[1]] or 0)+1
      end
    end
    local best,n=nil,0
    for spell,count in pairs(openers) do if count>n then best,n=spell,count end end
    rows[1]={"All rivals    •    "..#p.recent.." fights   •   "..seconds.."s in combat",
      focus.." fights targeting you. Right-click for spell alert settings.",function(mouse)
        if mouse=="RightButton" then go(M.rivalOpen,p)() else selected=nil; v.page=1 end
      end}
    local results=p.duel or {}
    rows[2]={"Personal results", (results.k or 0).." kills   •   "..(results.d or 0).." deaths   •   "..(results.pending or 0).." unanswered",go(M.rivalOpen,p)}
    rows[3]={best and ("First observed    •    "..best.."    "..n.." / "..observed) or "No observed spells",
      n>=2 and "Repeated first observation. Review this spell under Patterns." or "Too few repeats to identify a pattern.",
      go(M.rivalOpen,p)}
    for _,f in ipairs(p.recent) do
      local lines={}
      local s=f.summary
      for i,spell in ipairs(s and s.names or {}) do
        local t=s.times and s.times[i] or (i==1 and s.at)
        lines[i]=(t and "+"..t.."s   " or "")..spell
      end
      local label=f.when.."    •    "..f.area.."    •    "..f.duration.."s"
      local note=f.ending.."    •    "..(s and s.n or 0).." observations    •    "..(f.blows or 0).." final blows"
      local record
      if f.reportID then
        for _,r in ipairs(c.pvp.history) do if r.reportID==f.reportID then record=r; break end end
      end
      local report=record and record.report
      local extra=report and report.sampled and ("\nWhole fight    •    "..report.cc.." control effects    •    "..report.used.." defensive casts") or ""
      rows[#rows+1]={label,note,record and go(M.commandOpen,record),note..extra.."\n"..(#lines>0 and table.concat(lines,"\n") or "No spell sample")}
    end
    return rows,M.classBadge(p.class,p.name).."    •    Retained encounters","Hover for observed casts. Click for full combat review while the report is retained."
  end

  function M.gatherCells()
    local groups,list={},{}
    for _,p in ipairs(db.nodes) do
      local k=table.concat({p.map,math.floor(p.x*50),math.floor(p.y*50),p.name},"/")
      local r=groups[k]
      if not r then
        r={map=p.map,x=p.x,y=p.y,name=p.name,zone=p.zone,heat=0}
        groups[k]=r; list[#list+1]=r
      end
      r.heat=r.heat+p.visits
      r.detail=r.zone.."    •    "..r.heat.." observations"
    end
    table.sort(list,function(a,b) return a.heat>b.heat end)
    local peak=list[1] and list[1].heat
    for _,r in ipairs(list) do
      r.peak=peak; r.layer="G"; r.tint={.15+.7*r.heat/peak,.51-.32*r.heat/peak,.23,.95}
    end
    return list
  end
  function M.materialRates(need)
    local sets,best={},{}
    for _,s in ipairs(c.meter.saved) do
      local t=s.circuit
      if t and s.elapsed>0 then
        local r=sets[t.key] or {name=t.name,seconds=0,runs=0,items={},latest=s}
        sets[t.key]=r
        r.seconds=r.seconds+s.elapsed; r.runs=r.runs+1
        for _,entry in pairs(s.items or {}) do
          if entry.id and need[entry.id] then r.items[entry.id]=(r.items[entry.id] or 0)+entry.n end
        end
      end
    end
    for _,g in pairs(sets) do
      for id,n in pairs(g.items) do
        local rate=n*3600/g.seconds
        if rate>0 and (not best[id] or rate>best[id].rate or rate==best[id].rate and g.runs>best[id].group.runs) then
          best[id]={rate=rate,minutes=math.ceil(60*need[id]/rate),group=g}
        end
      end
    end
    return best
  end
  local function heat(v,go)
    local rows={{db.eta and "Material estimates" or "Gathering clusters","Click to switch. Right-click for recording settings.",function(mouse)
      if mouse=="RightButton" then go(M.hubOpen,6)() else db.eta=not db.eta; v.page=1 end
    end}}
    if db.eta then
      if M.active.meter then
        local _,need=M.deskStock(false)
        local best=M.materialRates(need)
        for id,n in pairs(need) do
          local b=best[id]
          local detail=b and b.group.name..("    •    %.1f/h"):format(b.rate) or "No tagged receipts. Click for farm suggestions."
          rows[#rows+1]={name(id).." ×"..n.."    •    "..(b and "~"..b.minutes.." min" or "No estimate"),detail,
            b and go(M.inspectRun,b.group.latest) or go(M.routesOpen,{[id]=n}),
            b and detail.."\n"..b.group.runs.." runs including zero drops. Click to inspect latest."}
        end
      end
      if #rows==1 then rows[2]={"No confirmed shortages","Enable Meter and set shopping targets."} end
      return rows,"Fastest observed circuit for each direct shortage","Whole-session rates include zero drops. Estimates can overlap and are not guaranteed."
    end
    local cells=M.gatherCells()
    for _,r in ipairs(cells) do
      rows[#rows+1]={r.name.."    •    "..r.heat.." observations",r.zone..("   %.1f, %.1f"):format(r.x*100,r.y*100),function(mouse)
        if mouse=="RightButton" then M.saveStop(r); return end
        local stops={{r=r}}
        for _,other in ipairs(cells) do if other~=r and other.map==r.map then stops[#stops+1]={r=other} end end
        if M.drawMap(stops) then v.frame:Hide() end
      end,progress=r.heat/r.peak}
    end
    if #rows==1 then rows[2]={"Record gathering spots first","Click for Harvest.",go(M.hubOpen,6)} end
    return rows,"Gathering observations    •    "..#cells.." cells by activity","Click to map this zone. Right-click to save a stop. Color reflects visits, not yield."
  end
  local function hunts(v,go)
    local rows={{mode and "Enchant priorities" or "Gear targets by source","Click to switch. Right-click for Wishlist.",function(mouse)
      if mouse=="RightButton" then go(M.hubOpen,5)() else mode=not mode; group=nil; v.page=1 end
    end}}
    if mode then
      local _,_,enchants=M.gearAdvice(4)
      for _,missing in ipairs({true,false}) do
        for _,e in ipairs(enchants) do
          if (not not e.missing)==missing then
            rows[#rows+1]={e[1],e[2],e[3] and function() v.frame:Hide(); e[3]() end}
          end
        end
      end
      return rows,"Enchant priorities    •    Confirmed empty slots first","Click a suggestion for materials. Check the existing enchant before replacing it."
    end
    local zones={}
    for id,w in pairs(db.wishes) do
      local z=w.zone and w.zone~="" and w.zone or "Other sources"
      zones[z]=zones[z] or {}
      table.insert(zones[z],{id=id,w=w})
    end
    if not zones[group] then group=nil end
    if group then
      rows[2]={"All sources",group,function() group=nil; v.page=1 end}
      for _,entry in ipairs(zones[group]) do
        local w=entry.w
        local have=R(C_Item and C_Item.GetItemCount or GetItemCount,entry.id,false)
        rows[#rows+1]={(w.done and "|cff98d97bDone|r   " or "")..name(entry.id).."    •    Owned "..(have or "?"),
          w.detail,function() w.done=not w.done or nil end}
      end
    else
      local names={}
      for z in pairs(zones) do names[#names+1]=z end
      table.sort(names)
      for _,z in ipairs(names) do
        local done=0
        for _,e in ipairs(zones[z]) do if e.w.done then done=done+1 end end
        rows[#rows+1]={z,done.." / "..#zones[z].." checked",function() group=z; v.page=1 end,progress=done/#zones[z]}
      end
      if #rows==1 then rows[2]={"No saved targets","Save tracked hunts in Wishlist to group them by zone.",go(M.hubOpen,5)} end
    end
    return rows,"Wishlist    •    Dungeon and zone checklist","Click a zone then click a target to mark it done. Hover for recorded source instructions."
  end
  function M.reportRows(v,go)
    if v.tab==5 then return recap(v,go) end
    if v.tab==6 then return heat(v,go) end
    return hunts(v,go)
  end
end)
