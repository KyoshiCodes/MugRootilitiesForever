local _,M=...
M.file("pvp",function()
  local R=M.read
  local db=MRFCharacter.pvp
  local stats=db.stats or {all={},world={},bg={},recent={},streak=0,best=0,unresolved=0}
  db.stats=stats
  local view,selected,scope,filter=nil,nil,1,1
  local returnToReview
  local login={}
  local scopes={stats.all,stats.world,stats.bg,login}
  function M.personalPvPStats(scope) return scopes[scope],stats end
  local labels={"All","World","BG / arena","This login"}
  local recentLimit=60
  function M.pvpResults() return stats.recent,recentLimit end
  local recentKills={}
  local function add(t,k) t[k]=(t[k] or 0)+1 end
  local function push(t,e,n)
    table.insert(t,1,e)
    if #t>n then table.remove(t) end
  end
  local function context(fight)
    local _,kind=R(IsInInstance)
    local bg=kind=="pvp" or kind=="arena"
    local map=R(C_Map and C_Map.GetBestMapForUnit,"player")
    local point=map and R(C_Map.GetPlayerMapPosition,map,"player")
    local x,y
    if point then x,y=R(function() return point:GetXY() end) end
    local stamp=R(GetServerTime)
    local mapped=type(map)=="number" and type(x)=="number" and type(y)=="number" and x>=0 and y>=0 and x<=1 and y<=1 and x+y>0
    return {map=mapped and map or nil,x=mapped and x or nil,y=mapped and y or nil,at=stamp,when=R(date,"%Y-%m-%d %H:%M:%S",stamp) or "Recent",
      zone=R(GetRealZoneText) or R(GetZoneText) or "Unknown zone",sub=R(GetSubZoneText),
      pos=mapped and ("%.1f, %.1f"):format(x*100,y*100) or nil,
      mode=bg and "bg" or "world",level=R(UnitLevel,"player"),
      seconds=fight and math.floor(GetTime()-fight.start),peak=fight and db.alerts and fight.peak}
  end
  local function identify(guid,hint)
    local old=db.rivals[guid] or {}
    local _,cls,race,raceToken,_,name,realm=R(GetPlayerInfoByGUID,guid)
    local found={}
    for _,u in ipairs({"target","focus","mouseover","targettarget"}) do
      if R(UnitGUID,u)==guid then
        local _,entry=M.opponentUnit(u)
        if entry then found=entry; break end
      end
    end
    if found.name=="Unknown" then found.name=nil end
    if name and realm and realm~="" and not name:find("-",1,true) then name=name.."-"..realm end
    return {name=found.name or hint or name or old.name or "Unknown",class=found.class or cls or old.class,
      race=found.race or race or old.race,raceToken=found.raceToken or raceToken or old.raceToken,
      level=found.level or old.level,faction=found.faction or old.faction,guild=found.guild or old.guild}
  end
  local function count(bucket,e)
    add(bucket,e.kind)
    if e.kind=="k" then bucket.lastKill=e else bucket.lastDeath=e end
    for _,field in ipairs({"race","class","zone"}) do
      local key=e[field] or "Unknown"
      bucket[field]=bucket[field] or {}
      local entries=bucket[field]
      entries[key]=entries[key] or {}
      add(entries[key],e.kind)
    end
  end
  local function record(kind,guid,e,hint)
    local p=identify(guid,hint)
    local r=M.saveOpponent(guid,p)
    e.guid,e.kind,e.name,e.class=guid,kind,p.name,p.class
    e.race,e.enemyLevel,e.guild,e.faction=p.race or p.raceToken,p.level,p.guild,p.faction
    if e.enemyLevel and e.enemyLevel<1 then e.enemyLevel=nil end
    count(stats.all,e); count(stats[e.mode],e); count(login,e)
    if kind=="k" then
      stats.streak=stats.streak+1; stats.best=math.max(stats.best,stats.streak)
    end
    if r then
      r.duel=r.duel or {recent={}}
      add(r.duel,kind)
      if kind=="d" then
        r.duel.pending=(r.duel.pending or 0)+1
        r.duel.where=e.zone
      elseif (r.duel.pending or 0)>0 then
        r.duel.pending=0
        add(r.duel,"revenge"); add(stats,"revenge")
        e.revenge=true
      end
      e.k,e.d=r.duel.k or 0,r.duel.d or 0
      push(r.duel.recent,{title=(kind=="k" and "Kill" or "Death").."    •    "..e.when,
        info=e.zone.."    •    "..(e.spell or (kind=="k" and "Personal final blow" or "Death recap"))},12)
    end
    push(stats.recent,e,recentLimit)
    if M.refreshPvPReview then M.refreshPvPReview() end
    if M.updateKD then M.updateKD() end
    M.checkFeats()
    if view and view.frame:IsShown() then view.refresh() end
  end
  function M.statsKill(guid,fight)
    if guid==R(UnitGUID,"player") then return false end
    local now=GetTime()
    for id,t in pairs(recentKills) do if now-t>1 then recentKills[id]=nil end end
    if recentKills[guid] then return false end
    recentKills[guid]=now
    record("k",guid,context(fight))
    return true
  end
  local lastDead,serial=-10,0
  local function field(a,k) return R(function() return a[k] end) end
  function M.statsDeath(fight)
    local now=GetTime()
    if now-lastDead<1 then return end
    lastDead=now; serial=serial+1
    local token,e=serial,context(fight)
    stats.streak=0
    if M.updateKD then M.updateKD() end
    local eligible=(fight and fight.active) or e.mode=="bg"
    local function resolve(attempt)
      if token~=serial then return end
      local events=R(C_DeathRecap and C_DeathRecap.GetRecapEvents)
      local fatal
      for _,a in ipairs(type(events)=="table" and events or {}) do
        local over,stamp=field(a,"overkill"),field(a,"timestamp")
        if type(over)=="number" and over>=0 and type(stamp)=="number" and e.at and math.abs(e.at-stamp)<=5 then
          if fatal then fatal=nil; break end
          fatal=a
        end
      end
      local guid=fatal and field(fatal,"sourceGUID")
      local stamp=fatal and field(fatal,"timestamp")
      local flags=fatal and field(fatal,"sourceFlags")
      if fatal and stamp~=stats.recapTime and type(guid)=="string" then
        if not guid:match("^Player%-") or guid==R(UnitGUID,"player") then return end
        if type(flags)=="number" and math.floor(flags/64)%2~=1 then return end
        stats.recapTime=stamp
        e.amount=field(fatal,"amount"); e.overkill=field(fatal,"overkill")
        local id=field(fatal,"spellID") or field(fatal,"spellId")
        e.spell=field(fatal,"spellName") or (id and R(C_Spell and C_Spell.GetSpellName or GetSpellInfo,id)) or field(fatal,"event")
        record("d",guid,e,field(fatal,"sourceName"))
      elseif attempt<3 then
        C_Timer.After(attempt==1 and .65 or 1.15,function() resolve(attempt+1) end)
      elseif eligible then
        add(stats,"unresolved")
        if M.updateKD then M.updateKD() end
        if view and view.frame:IsShown() then view.refresh() end
      end
    end
    C_Timer.After(.25,function() resolve(1) end)
  end
  local function totals(t)
    local k,d=t.k or 0,t.d or 0
    return ("%d kills    •    %d deaths    •    K/D %s"):format(k,d,d>0 and ("%.2f"):format(k/d) or "—")
  end
  local function title(e)
    return M.classBadge(e.class,e.name).."    •    "..(e.race or "?").." "..(e.class or "?").."    •    Lv "..(e.enemyLevel or "?")
  end
  local function build(v)
    local rows={}
    local t=scopes[scope]
    local top=labels[scope].."    •    "..totals(t)
    local foot="Personal final blows and player-attributed recap deaths since 0.11.0. HK and assists excluded."
    v.scope:SetShown(v.tab~=2); v.sort:SetShown(v.tab>=3 and v.tab<=5)
    v.review:SetText(v.tab==2 and returnToReview and "Back to review" or "Period review")
    v.scope:SetText(labels[scope].."   >"); v.sort:SetText(filter==1 and "By kills" or "By deaths")
    local function detail(e) selected=e; v.select(2) end
    if v.tab==1 then
      for _,key in ipairs({"k","d"}) do
        local e=t[key=="k" and "lastKill" or "lastDeath"]
        local label=key=="k" and "Last kill" or "Last attributed death"
        rows[#rows+1]={label.."    •    "..(e and title(e) or "No record"),e and e.when.."    •    "..e.zone or "No confirmed result in this history.",function() if e then detail(e) end end}
      end
      rows[3]={"Streak    •    "..stats.streak.." current    •    "..stats.best.." best","All modes combined. Any player death event resets your streak."}
      rows[4]={"Unresolved deaths    •    "..stats.unresolved,"All modes. No usable final hit during a visible PvP encounter or battleground. Excluded from K/D."}
      rows[6]={"Battlefield intelligence","Heatmaps, revenge, class matchups and personal milestones.",function() v.frame:Hide(); M.intelOpen() end}
      rows[5]={"Nemesis standings","Click for head-to-head results. Mark a rival to protect the profile.",function() v.select(7) end}
    elseif v.tab==2 then
      local e=selected or t.lastKill
      top="Result details    •    "..(e and (e.kind=="k" and "Personal final blow" or "Death recap") or "No record")
      if e then
        rows[1]={title(e),(e.faction or "Faction unknown").."    •    "..(e.guild or "Guild unknown")}
        rows[2]={e.zone.."    •    "..(e.sub or "").."    "..(e.pos or ""),e.when.."    •    "..(e.mode=="bg" and "BG / arena" or "World").."    •    Your level "..(e.level or "?")}
        rows[3]={"Combat elapsed    •    "..(e.seconds and e.seconds.."s" or "?"),"Peak visible opponents targeting you    •    "..(e.peak or "?")}
        rows[4]={e.kind=="k" and "Confirmed by PARTY_KILL" or e.spell or "Recap final hit",e.kind=="k" and "The final blow event does not provide your ability or damage." or "Damage "..(e.amount or "?").."    •    Overkill "..(e.overkill or "?")}
        if e.revenge then rows[6]={"Revenge","First personal final blow against this opponent after a confirmed death to them."} end
        local p=db.rivals[e.guid]
        rows[5]={"Head to head at this result    •    "..(e.k or "?").." kills / "..(e.d or "?").." deaths",p and "Click to open this opponent's profile." or "Profile no longer retained.",function() if p then v.frame:Hide(); M.rivalOpen(p) end end}
      end
    elseif v.tab<=5 then
      local key=({"","","race","class","zone"})[v.tab]
      for name,a in pairs(t[key] or {}) do
        rows[#rows+1]={key=="class" and name~="Unknown" and M.classBadge(name,name) or name,totals(a),nil,nil,(filter==1 and a.k or filter==2 and a.d) or 0}
      end
    elseif v.tab==6 then
      for position,e in ipairs(stats.recent) do
        if scope==1 or stats[e.mode]==t or (t==login and position<=((login.k or 0)+(login.d or 0))) then
          rows[#rows+1]={(e.kind=="k" and "|cff9ad873Kill|r" or "|cffff9265Death|r").."    "..title(e),e.when.."    •    "..e.zone,function() detail(e) end}
        end
      end
      foot="Last 60 results across all modes. Click for details."
    else
      top="Head to head    •    All modes"
      v.scope:Hide()
      for _,p in pairs(db.rivals) do
        if p.duel then
          rows[#rows+1]={(p.star and "|cffffd166* |r" or "")..M.classBadge(p.class,p.name).."    •    "..(p.race or "?"),totals(p.duel).."    •    "..p.zone,
            function() v.frame:Hide(); M.rivalOpen(p) end,nil,(p.duel.d or 0)+(p.star and 100000 or 0)}
        end
      end
      foot="Marked opponents first, then deaths to each player. Click for their notes and results."
    end
    if #rows==0 then rows[1]={"No confirmed results","Fight statistics start with 0.11.0. Older encounters remain in PvP Watch."} end
    if rows[1][5] then table.sort(rows,function(a,b) if a[5]==b[5] then return a[1]<b[1] end return a[5]>b[5] end) end
    return rows,top,foot
  end
  function M.statsOpen(tab,result,onReturn)
    selected=result; scope=1; filter=1
    returnToReview=onReturn
    if not view then
      view=M.sheet("PvPStats","MRF   /   PvP statistics",{"Summary","Details","Races","Classes","Zones","History","Nemeses"},build)
      view.scope=M.btn(view.frame,272,489,92,"All",function() selected=nil; scope=scope%#scopes+1; view.select(view.tab) end)
      view.sort=M.btn(view.frame,369,489,71,"By kills",function() filter=3-filter; view.select(view.tab) end)
      M.btn(view.frame,445,489,78,"Command",function() view.frame:Hide(); M.commandOpen() end)
      M.btn(view.frame,528,489,65,"HUD",function() view.frame:Hide(); M.kdOpen() end)
      view.review=M.btn(view.frame,331,13,126,"Period review",function()
        view.frame:Hide()
        if view.tab==2 and returnToReview then returnToReview() else M.pvpReviewOpen() end
      end)
    end
    view.open(tab or 1)
  end
end)
