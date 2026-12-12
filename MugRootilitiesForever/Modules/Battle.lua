local _,M=...
M.file("pvp",function()
  local db=MRFCharacter.pvp
  db.observed=db.observed or {}
  local view,rival,selected,zone
  local metrics={{"blows","Final blows"},{"hk","Honorable kills"},{"deaths","Deaths"},{"damage","Damage"},{"healing","Healing"}}
  -- Scout has already excluded duplicate casts, inaccessible units and short base cooldowns.
  function M.observeAbility(a)
    local log=db.observed
    table.insert(log,1,{guid=a.guid,name=a.name,class=a.class,spell=a.spell,id=a.id,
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
  local function build(v)
    local rows,top,foot={},"",""
    local id=rival and rival.guid
    v.clear:SetShown((v.tab<=2 and zone~=nil) or (v.tab>=3 and rival~=nil))
    v.clear:SetText(v.tab<=2 and "All maps" or "Clear rival")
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
  function M.battleOpen(person)
    rival,zone,selected=person,nil,nil
    if not view then
      view=M.sheet("Battle","MRF   /   Battle reports",{"History","Match details","Rival map","Abilities"},build)
      view.clear=M.btn(view.frame,274,489,112,"",function()
        if view.tab<=2 then zone=nil; selected=nil else rival=nil end
        view.select(view.tab)
      end)
      M.btn(view.frame,392,489,100,"Trends",function() view.frame:Hide(); M.trendsOpen() end)
      M.btn(view.frame,497,489,96,"Refresh",view.refresh)
    end
    view.open(person and 3 or 1)
  end
end)
