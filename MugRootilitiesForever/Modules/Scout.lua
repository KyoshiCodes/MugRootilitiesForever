local _,M=...
M.file("pvp",function()
  local R=M.read
  local db=MRFCharacter.pvp
  db.sound=db.sound or {tone=1,delay=10}
  local s=db.sound
  local tones={{"Ready check",8960},{"Bag",862},{"Click",852}}
  local active,history,view,last={}, {},nil,-math.huge
  function M.pvpSound(pressure,star,debuff,cast)
    local key=star and s.star and "star" or pressure and s.pressure and "pressure" or debuff and s.effect and "effect"
    local trigger=cast and s.cast or not cast and key and not active[key]
    if not cast then active={}; if key then active[key]=true end end
    if trigger and db.alerts and GetTime()-last>=s.delay then
      R(PlaySound,tones[s.tone][2],"SFX"); last=GetTime()
    end
  end
  local frame=CreateFrame("Frame")
  pcall(frame.RegisterEvent,frame,"UNIT_SPELLCAST_SUCCEEDED")
  frame:RegisterEvent("PLAYER_ENTERING_WORLD")
  frame:SetScript("OnEvent",function(_,event,unit,cast,id)
    if event=="PLAYER_ENTERING_WORLD" then history={}; active={}; return end
    if not db.alerts or (issecretvalue and (issecretvalue(unit) or issecretvalue(id) or issecretvalue(cast))) then return end
    if type(unit)~="string" or type(id)~="number" or not R(UnitIsPlayer,unit) or not R(UnitCanAttack,"player",unit) then return end
    local guid=R(UnitGUID,unit)
    local ms=R(GetSpellBaseCooldown,id)
    if not guid or type(ms)~="number" or ms<5000 then return end
    local now=GetTime()
    for i,a in ipairs(history) do
      if a.guid==guid and a.id==id then
        if (cast and a.cast==cast) or now-a.at<.3 then return end
        table.remove(history,i); break
      end
    end
    local _,class=R(UnitClass,unit)
    table.insert(history,1,{guid=guid,id=id,cast=cast,at=now,duration=ms/1000,
      name=R(UnitName,unit) or "Opponent",class=class,spell=R(C_Spell and C_Spell.GetSpellName or GetSpellInfo,id) or "#"..id})
    M.observeAbility(history[1])
    if #history>40 then table.remove(history) end
    if ms>=60000 then M.pvpSound(nil,nil,nil,true) end
  end)
  function M.matchStats(matches,zone,limit)
    local a={games=0,wins=0}
    for _,m in ipairs(matches) do
      if not zone or m.area==zone then
        a.games=a.games+1
        if m.won then a.wins=a.wins+1 end
        for _,k in ipairs({"damage","healing","deaths","hk","blows"}) do
          if m[k] then
            a[k]=a[k] or {sum=0,n=0}
            a[k].sum=a[k].sum+m[k]; a[k].n=a[k].n+1
          end
        end
        if limit and a.games>=limit then break end
      end
    end
    return a
  end
  local function result(a)
    return a.games>0 and ("%d W / %d L    •    %.0f%% wins"):format(a.wins,a.games-a.wins,100*a.wins/a.games) or "No verified team results"
  end
  local zone
  local function build(v)
    local rows={}
    if v.tab==1 then
      for _,a in ipairs(history) do
        local age=GetTime()-a.at
        if age<a.duration+30 then
          rows[#rows+1]={M.classBadge(a.class,a.name).."    •    "..M.icon(R(C_Spell and C_Spell.GetSpellTexture or GetSpellTexture,a.id))..a.spell,
            ("Seen %ds ago    •    Base %.1fs    •    %s"):format(age,a.duration,age<a.duration and ("~"..math.ceil(a.duration-age).."s left") or "Base interval elapsed")}
        end
      end
      if #rows==0 then rows[1]={"No recent casts","Enable PvP alerts. Requires visible hostile player casts and a readable base cooldown of 5s+."} end
      return rows,db.alerts and "Observed casts    •    Estimates only" or "Observation paused    •    Turn on PvP Watch in Audio","Modifiers and resets can change timing. An elapsed interval does not confirm readiness."
    elseif v.tab==2 then
      local function toggle(t,k,title,note)
        rows[#rows+1]={title..(t[k] and "    |cff9ad873On|r" or "    Off"),note,function() t[k]=not t[k]; M.refreshPvP() end}
      end
      toggle(db,"alerts","PvP Watch","Shared switch for HUD warnings, targeting samples, cast observations and audio.")
      toggle(s,"pressure","Targeting pressure","Use the visible opponent threshold in HUD Alerts.")
      toggle(s,"star","Marked nemesis","A marked opponent targets you with priority enabled.")
      toggle(s,"effect","Harmful effect","A PvP harmful effect appears while its warning is enabled.")
      toggle(s,"cast","Long cooldown","A visible opponent casts an ability with at least 60s base cooldown.")
      rows[6]={"Sound    •    "..tones[s.tone][1],"Click to cycle and preview. Right-click to preview this sound.",function(mouse)
        if mouse~="RightButton" then s.tone=s.tone%#tones+1 end
        R(PlaySound,tones[s.tone][2],"SFX")
      end}
      rows[7]={"Minimum gap    •    "..s.delay.."s","Cycle 5, 10, 20 or 30 seconds between warnings.",function() s.delay=({[5]=10,[10]=20,[20]=30,[30]=5})[s.delay] end}
      return rows,"Audio    •    Uses your game sound effects volume","Each sound trigger starts off. Warnings share one minimum gap."
    elseif v.tab==4 then
      local seen={}
      for _,m in ipairs(db.matches) do
        if not seen[m.area] then
          seen[m.area]=true
          rows[#rows+1]={m.area,result(M.matchStats(db.matches,m.area)),function() zone=m.area; v.select(3) end}
        end
      end
      if #rows==0 then rows[1]={"No saved results","Stay through the final scoreboard to record a verified team result."} end
      return rows,"Performance by battlefield","Click a battlefield for per-match averages."
    else
      local stats=M.matchStats(db.matches,zone)
      rows[1]={zone or "All battlefields",result(stats).."    •    Click to clear filter",function() zone=nil end}
      rows[2]={"Latest five",result(M.matchStats(db.matches,zone,5))}
      for _,pair in ipairs({{"damage","Damage"},{"healing","Healing"},{"deaths","Deaths"},{"blows","Final blows"},{"hk","Honorable kills"}}) do
        local x=stats[pair[1]]
        rows[#rows+1]={pair[2],x and ("%.1f per match    •    %d total across %d recorded scores"):format(x.sum/x.n,x.sum,x.n) or "No recorded values"}
      end
      return rows,"Personal match averages    •    "..(zone or "All battlefields"),"Missing values are excluded separately for each statistic. Up to 30 saved matches."
    end
  end
  function M.scoutOpen(tab)
    if not view then
      view=M.sheet("Scout","MRF   /   PvP analysis",{"Enemy casts","Audio","Performance","Battlefields"},build)
      M.btn(view.frame,275,489,150,"Command",function() view.frame:Hide(); M.commandOpen() end)
      M.btn(view.frame,430,489,155,"PvP Watch",function() view.frame:Hide(); M.action("pvp") end)
      local elapsed=0
      view.frame:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=1 then elapsed=0; if view.tab==1 then view.refresh() end end
      end)
    end
    zone=nil; view.open(tab or 1)
  end
end)
