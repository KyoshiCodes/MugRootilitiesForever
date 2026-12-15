local _,M=...
M.file("pvp",function()
  local R=M.read
  local db=MRFCharacter.pvp or {rivals={},world={},bg={}}
  MRFCharacter.pvp=db
  db.history=db.history or {}
  db.matches=db.matches or {}
  local view,fight,baseline
  local function push(list,row)
    table.insert(list,1,row)
    if #list>30 then table.remove(list) end
  end
  local function stamp() return R(date,"%m/%d %H:%M") or "Recent" end
  local function log(text)
    if fight and #fight.lines<60 then
      fight.lines[#fight.lines+1]=("+%ds    %s"):format(GetTime()-fight.start,text)
    end
  end
  local warning=M.strip("MRFPvPWarning",db,354,50,0,136)
  local who=M.flat(warning,9,8,336,"GameFontNormal")
  local effect=M.flat(warning,9,28,336,"GameFontHighlightSmall")
  local casting=M.flat(warning,9,28,336,"GameFontHighlightSmall")
  local attackRows={}
  for i=1,3 do
    attackRows[i]={name=M.flat(warning,9,25+(i-1)*19,180),
      detail=M.flat(warning,194,26+(i-1)*19,151,"GameFontHighlightSmall")}
  end

  local function levelBadge(level)
    if level==-1 then return M.icon("Interface\\TargetingFrame\\UI-RaidTargetingIcon_8",13).."Lv ??" end
    return "Lv "..(type(level)=="number" and level>0 and level or "?")
  end

  local function threatDetails(a,age)
    local text=levelBadge(a.level).."    •    "..(a.className or a.class or "Unknown class")
    if age and a.since then text=text..("    •    %ds"):format(math.max(0,math.floor(GetTime()-a.since))) end
    return text
  end

  local function readCast(unit,now)
    local name,_,icon,_,ends=R(UnitCastingInfo,unit)
    local kind="Casting"
    if not name then name,_,icon,_,ends=R(UnitChannelInfo,unit); kind="Channeling" end
    if type(name)=="string" and name~="" and type(ends)=="number" and ends>now*1000 then
      return {name=name,icon=icon,kind=kind,ends=ends/1000}
    end
  end

  local function castText(a)
    local cast=a.cast
    if cast and cast.ends>GetTime() then
      return M.icon(cast.icon,14)..cast.kind.." "..cast.name..("    %.1fs"):format(cast.ends-GetTime())
    end
  end
  local function area()
    local _,kind=R(IsInInstance)
    return kind=="pvp" or kind=="arena"
  end
  local function add(t,k,n) t[k]=(t[k] or 0)+(n or 1) end
  local function hostile(u)
    return R(UnitIsPlayer,u) and R(UnitCanAttack,"player",u)
  end
  local function rival(u)
    if not hostile(u) then return end
    local guid=R(UnitGUID,u)
    if not guid then return end
    local name,realm=R(UnitFullName,u)
    local _,class=R(UnitClass,u)
    local race,raceToken=R(UnitRace,u)
    return guid,{race=race,raceToken=raceToken,level=R(UnitLevel,u),guild=R(GetGuildInfo,u),faction=R(UnitFactionGroup,u),name=(name or R(UnitName,u) or "Unknown")..(realm and realm~="" and "-"..realm or ""),class=class}
  end
  local function save(guid,entry)
    if not db.rivals[guid] then
      local n,old=0,nil
      for k,r in pairs(db.rivals) do
        n=n+1
        if not r.star and (not old or r.time<db.rivals[old].time) then old=k end
      end
      if n>=100 then if old then db.rivals[old]=nil else return end end
      db.rivals[guid]=entry
    end
    local r=db.rivals[guid]
    r.guid=guid
    for k,v in pairs(entry) do if v~="Unknown" then r[k]=v end end
    r.last=stamp()
    r.time=R(GetServerTime) or GetTime()
    r.zone=R(GetZoneText) or "Unknown area"
    return r
  end
  M.saveOpponent=save
  M.opponentUnit=rival
  local function notice(unit,guid)
    if not fight or guid and fight.seen[guid] then return end
    local guid,r=rival(unit)
    if not guid or fight.seen[guid] then return end
    fight.seen[guid]=true
    log("Sighted "..r.name)
    if not fight.active then fight.active=true; add(fight.stats,"fights") end
    local record=save(guid,r)
    if record then add(record,"seen"); if M.rivalReminder then M.rivalReminder(record) end end
  end
  local dossier,person
  local function profile(v)
    local p=person
    local rows={}
    if v.tab==5 then
      v.note:Hide()
      return M.patternRows(p,v)
    elseif v.tab==4 then
      local tally=p.duel or {}
      rows[1]={(p.race or p.raceToken or "Unknown race").."    •    "..(p.class or "Unknown class").."    •    Level "..(p.level or "?"),p.guild or "Guild unknown"}
      rows[2]={("%d kills    •    %d deaths to this opponent"):format(tally.k or 0,tally.d or 0),"Verified personal results since 0.11.0    •    Sightings excluded"}
      rows[3]={"Revenge    •    "..(tally.revenge or 0).." returns",(tally.pending or 0)>0 and "Unanswered deaths    •    "..tally.pending.."    •    "..tally.where or "No unanswered deaths since 0.12.0."}
      for _,e in ipairs(tally.recent or {}) do rows[#rows+1]={e.title,e.info} end
    elseif v.tab==1 then
      rows[1]={p.star and "|cffffd166Marked nemesis|r" or "Unmarked opponent","Click to toggle priority. Marked entries are protected from automatic eviction.",function() p.star=not p.star end}
      rows[2]={("%d combat sightings    •    %d of your final blows"):format(p.seen or 0,p.blows or 0),
        "Last seen in "..p.zone.."    •    "..(p.last or "Earlier session")}
      rows[3]={"Observed targeting you in "..(p.focus or 0).." fights","Visible targets sampled with PvP alerts enabled. One count per encounter."}
      rows[4]={"Local note    •    Press Enter below to save",p.note or "No note. Clear the field and press Enter to remove a saved note."}
    else
      local zones={}
      for _,e in ipairs(p.recent or {}) do
        if v.tab==2 then
          rows[#rows+1]={e.when.."    •    "..e.area.."    •    "..e.kind,
            e.duration.."s    •    "..e.ending..(e.focus and "    •    Targeted you" or "").."    •    Your final blows against them  "..e.blows,nil,
            e.summary and (e.summary.n.." observed casts. First observed at +"..e.summary.at.."s.\n"..table.concat(e.summary.names," → ")) or "No per-opponent cast sample."}
        else add(zones,e.area) end
      end
      for zone,n in pairs(zones) do rows[#rows+1]={zone,n.." encounters in recent history",nil,nil,n} end
      if v.tab==3 then table.sort(rows,function(a,b) return a[5]>b[5] end) end
      if #rows==0 then rows[1]={"No recent encounters","Individual history begins with new fights in 0.7.0."} end
    end
    v.note:SetShown(v.tab==1)
    return rows,M.classBadge(p.class,p.name),v.tab==4 and "Last 12 confirmed results. Deaths require a player killing blow in the recap." or "Last 12 encounters per opponent. An encounter ending alone cannot identify a killer."
  end
  function M.rivalOpen(record)
    if not record then
      local guid,r=rival("target")
      record=guid and save(guid,r)
    end
    if not record then M.say("Target a hostile player or right-click a saved nemesis. Unmark an entry if all 100 are marked."); return end
    if view then view.frame:Hide() end
    if not record.guid then for guid,p in pairs(db.rivals) do if p==record then p.guid=guid; break end end end
    person=record
    if not dossier then
      dossier=M.sheet("Rival","MRF   /   Nemesis profile",{"Profile","Encounters","Zones","Head to head","Patterns"},profile)
      dossier.note=M.entry(dossier.frame,30,360,545,90)
      dossier.note:SetScript("OnEnterPressed",function(self)
        local text=self:GetText():gsub("[|%c]",""):match("^%s*(.-)%s*$")
        person.note=text~="" and text or nil
        self:SetText(text); self:ClearFocus(); dossier.refresh()
      end)
      M.btn(dossier.frame,275,489,153,"Map / spells",function() dossier.frame:Hide(); M.battleOpen(person) end)
      M.btn(dossier.frame,435,489,155,"All nemeses",function() dossier.frame:Hide(); M.action("pvp"); view.select(2) end)
    end
    dossier.note:SetText(person.note or ""); dossier.open(1)
  end
  function M.rivalCast(a)
    if not fight or not fight.active or not fight.seen[a.guid] then return end
    local guid=a.guid
    fight.byRival=fight.byRival or {}
    local item=fight.byRival[guid] or {n=0,at=math.floor(GetTime()-fight.start),names={}}
    item.n=item.n+1
    if #item.names<8 then
      item.names[#item.names+1]=a.spell
      item.times=item.times or {}
      item.times[#item.names]=math.max(0,math.floor(GetTime()-fight.start))
    end
    fight.byRival[guid]=item
  end
  function M.currentReport()
    if fight and fight.active then return fight.report end
  end
  local function record(k,line)
    local r=M.currentReport()
    if not r then return end
    log(line)
    r.sampled=true
    r[k]=r[k]+1
    if #r.events<60 then r.events[#r.events+1]=("+%ds    %s"):format(GetTime()-fight.start,line) end
  end
  function M.recordCast(k,key,line)
    if not fight or not fight.active or not db.alerts then return end
    local now=GetTime()
    if now-(fight.recent[key] or -10)<.4 then return end
    for id,t in pairs(fight.recent) do if now-t>2 then fight.recent[id]=nil end end
    fight.recent[key]=now
    record(k,line)
  end
  function M.sampleControls()
    local report=M.currentReport()
    if not report or not db.alerts or not M.controls then return end
    local current={}
    local controls,count=M.controls()
    if count~=nil then report.sampled=true end
    for _,a in ipairs(controls) do
      if not fight.controls[a.key] and not current[a.key] then record("cc","Control    •    "..a.name) end
      current[a.key]=true
    end
    fight.controls=current
  end
  local function remaining(t)
    if not t or t==0 then return "" end
    return "   "..math.ceil(math.max(0,t-GetTime())).."s"
  end
  local function advice(kind)
    local _,class=UnitClass("player")
    local spells={
      DRUID={Curse="Remove Curse",Poison="Cure Poison"},
      MAGE={Curse="Remove Lesser Curse"},
      PRIEST={Magic="Dispel Magic",Disease="Cure Disease"},
      PALADIN={Magic="Cleanse",Disease="Purify",Poison="Purify"},
      SHAMAN={Disease="Cure Disease",Poison="Cure Poison"}}
    local skill=spells[class] and spells[class][kind]
    if skill then return "Check "..skill.." if learned and ready." end
    if kind then return "Check for a friendly "..kind:lower().." dispel." end
    return "Check the effect tooltip before using a defensive."
  end
  local function auras(filter,rows)
    for i=1,40 do
      local a=R(C_UnitAuras and C_UnitAuras.GetAuraDataByIndex,"player",i,filter)
      if not a then break end
      local function field(k) return R(function() return a[k] end) end
      local name=field("name")
      if name then
        local kind=field("dispelName")
        local label=M.icon(field("icon"))..name..remaining(field("expirationTime"))
        if kind then label=label.."   •   "..kind end
        if not rows then return label end
        local stacks=field("applications") or 0
        rows[#rows+1]={label,(stacks>1 and stacks.." stacks    •    " or "")..(filter=="HARMFUL" and advice(kind) or "Active buff")}
      end
    end
  end
  local radar,visible,previous=nil,{},{}
  local recent={}
  local recentLimit,recentSeconds=12,90
  local watched={{"target","targettarget"},{"focus","focustarget"}}
  local watchTargets={target="targettarget",focus="focustarget"}
  for i=1,40 do
    local unit="nameplate"..i
    watched[#watched+1]={unit,unit.."target"}
    watchTargets[unit]=unit.."target"
  end
  db.threatLog=db.threatLog or {}
  local function sighting(a)
    return {id=a.id,name=a.name,star=a.star,focus=a.focus,unit=a.unit,
      class=a.class,className=a.className,level=a.level,when=a.when,zone=a.zone}
  end

  local function targetingEnd(current)
    if not current then return "Lost contact" end
    return current.otherTarget and "Target switched" or "Target unconfirmed"
  end

  local targetingLimit=24
  local function closeFightTargeting(reason)
    if not fight then return end
    for id,row in pairs(fight.targetingOpen) do
      row.ending=reason
      fight.targetingOpen[id]=nil
    end
  end

  local function sampleFightTargeting(nextSeen,now)
    if not fight then return end
    fight.targetingSampled=true
    local elapsed=math.max(0,now-fight.start)
    local open=fight.targetingOpen
    for id,row in pairs(open) do
      local current=nextSeen[id]
      if elapsed-row.last>3 then
        row.ending="Sampling gap"
      elseif not (current and current.focus) then
        row.ending=targetingEnd(current)
      end
      if row.ending then open[id]=nil end
    end

    for _,a in ipairs(visible) do
      if a.focus then
        local row=open[a.id]
        if row then
          row.last=elapsed
        elseif #fight.targeting<targetingLimit then
          row={name=a.name,class=a.class,first=elapsed,last=elapsed}
          fight.targeting[#fight.targeting+1]=row
          open[a.id]=row
        else
          fight.targetingCapped=true
        end
      end
    end
  end

  local function finishTargeting(nextSeen,now)
    for i=#recent,1,-1 do
      local a=recent[i]
      if now-a.ended>=recentSeconds or (nextSeen[a.id] and nextSeen[a.id].focus) then
        table.remove(recent,i)
      end
    end
    for id,old in pairs(previous) do
      local current=nextSeen[id]
      if old.focus and not (current and current.focus) then
        local row=sighting(old)
        row.ended=now
        row.duration=math.max(0,math.floor(old.sampled-old.since))
        row.status=targetingEnd(current)
        recent[#recent+1]=row
      end
    end
    table.sort(recent,function(a,b)
      if a.ended~=b.ended then return a.ended>b.ended end
      return a.id<b.id
    end)
    for i=#recent,recentLimit+1,-1 do recent[i]=nil end
  end

  local function observationSource(unit)
    return unit=="target" and "Your target" or unit=="focus" and "Your focus" or "Enemy nameplate"
  end

  local function radarRows(v)
    local rows={}
    local recentTab=v.tab==3
    local list=v.tab==1 and visible or recentTab and recent or db.threatLog
    for _,a in ipairs(list) do
      local p=db.rivals[a.id]
      local status=a.status or (a.focus and "Targeting you" or "Observed")
      local info=castText(a) or a.zone
      if recentTab then
        info=("Seen %ds    •    %ds ago"):format(a.duration,math.max(0,math.floor(GetTime()-a.ended)))
      end
      rows[#rows+1]={(a.star and "|cffffc577* |r" or "")..M.classBadge(a.class,a.name).."    •    "..status,
        threatDetails(a,true).."    •    "..info,function()
          local record=p or save(a.id,{name=a.name,class=a.class,level=a.level})
          if record and not p then record.zone=a.zone; record.last=a.when end
          if record then v.frame:Hide(); M.rivalOpen(record) end
        end,a.when.."    •    "..a.zone.."    •    "..observationSource(a.unit)..
          (a.cast and "\nCast observed while this player was targeting you." or "")}
    end
    if #rows==0 then
      if recentTab and db.alerts then rows[1]={"No recent targeting changes","Recent holds the last 90 seconds of ended observations."}
      else rows[1]={db.alerts and "No observations" or "Sampling off","Enable PvP alerts to sample visible hostile target, focus and nameplate units."} end
    end
    v.toggle:SetText(db.alerts and "Alerts on" or "Alerts off")
    v.marked:SetText(db.warnSight and "Sight alert on" or "Sight alert off")
    if recentTab then
      return rows,#recent.." recent targeting changes","Lost contact means the opponent left the visible sample. Click for the rival profile."
    end
    return rows,#visible.." visible    •    "..#db.threatLog.." / 30 threat observations","History records new targeting or marked sightings. Click a row for the rival profile."
  end
  local function updateThreat(a,u)
    if not a.name then
      local name,realm=R(UnitFullName,u)
      name=name or R(UnitName,u)
      if name then a.name=name..(realm and realm~="" and "-"..realm or "") end
    end
    if not a.class then a.className,a.class=R(UnitClass,u) end
    if not a.level then
      local level=R(UnitLevel,u)
      if type(level)=="number" and level~=0 then a.level=level end
    end
  end

  local function textIfChanged(label,value)
    if label:GetText()~=value then label:SetText(value) end
  end

  local function showWarning(pressure,n,star,sighted,debuff,prefs)
    local shown=pressure or debuff or sighted
    if not shown then M.hudShow(warning,false); return end
    local details=prefs.attackerRows or 2
    local count=pressure and math.min(n,details) or (sighted and details>0 and 1 or 0)
    local title
    if pressure then
      title=M.icon(132349)..(star and "Nemesis targeting you" or "Targeting you").."    •    "..n.." visible"
      if count>0 and n>count then title=title.."    •    +"..(n-count).." more" end
    elseif sighted then title=M.icon(132349).."Marked rival visible"..(count==0 and ("    •    "..sighted.name) or "")
    else title=M.icon(136016).."Harmful effect" end
    textIfChanged(who,title)
    for i,row in ipairs(attackRows) do
      local a=i<=count and (pressure and visible[i] or sighted)
      row.name:SetShown(not not a)
      row.detail:SetShown(not not a)
      if a then
        local marker=prefs.marked~=false and a.star and "|cffffc577* |r" or ""
        textIfChanged(row.name,marker..(a.class and M.classBadge(a.class,a.name) or M.icon(134400,18)..a.name))
        textIfChanged(row.detail,threatDetails(a,prefs.attackerAge~=false))
      end
    end
    local spell
    if pressure and count>0 and prefs.attackerCasts~=false then
      for i=1,count do
        local a=visible[i]
        local text=castText(a)
        if text then spell=text.."    •    "..a.name; break end
      end
    end
    local y=26+19*count
    casting:SetShown(not not spell)
    if spell then
      casting:SetPoint("TOPLEFT",warning,"TOPLEFT",9,-y)
      textIfChanged(casting,spell)
      y=y+19
    end
    effect:SetShown(not not debuff)
    if debuff then
      effect:SetPoint("TOPLEFT",warning,"TOPLEFT",9,-y)
      textIfChanged(effect,debuff)
    end
    local height=math.max(27,24+19*count+(spell and 19 or 0)+(debuff and 21 or 0))
    if warning:GetHeight()~=height then warning:SetHeight(height) end
    M.hudShow(warning,true)
  end

  local function check()
    if not db.alerts then
      closeFightTargeting("Sampling paused")
      visible,previous,recent={},{},{}
      M.hudShow(warning,false)
      if M.pvpSound then M.pvpSound() end
      return
    end
    local prefs=M.active.alerts and MRFCharacter.hudAlerts or {}
    local useMarked=prefs.marked~=false
    local nextSeen={}
    local now=GetTime()
    local playerGUID
    visible={}
    for _,tokens in ipairs(watched) do
      local u=tokens[1]
      local guid=R(UnitGUID,u)
      local a=guid and nextSeen[guid]
      if a or guid and hostile(u) then
        if not a then
          local p=db.rivals[guid]
          a={id=guid,star=p and p.star,unit=u}
          visible[#visible+1]=a
          nextSeen[guid]=a
        end
        updateThreat(a,u)
        if not a.focus and R(UnitIsUnit,tokens[2],"player") then
          a.focus=true; a.unit=u
        elseif not a.focus and previous[guid] and previous[guid].focus then
          playerGUID=playerGUID or R(UnitGUID,"player")
          local targetGUID=R(UnitGUID,tokens[2])
          if targetGUID and playerGUID then
            if targetGUID==playerGUID then a.focus=true; a.unit=u
            else a.otherTarget=true end
          end
        end
      end
    end

    local n,star,sighted=0,nil,nil
    if #visible>0 then
      local when,zone=stamp(),R(GetZoneText) or "?"
      for _,a in ipairs(visible) do
        a.name=a.name or "Unknown"
        a.when,a.zone=when,zone
        if a.focus then
          local old=previous[a.id]
          a.since=old and old.since and now-old.sampled<=3 and old.since or now
          a.sampled=now
          a.cast=readCast(a.unit,now)
        end
      end
      table.sort(visible,function(a,b)
        if a.focus~=b.focus then return not not a.focus end
        if a.focus and prefs.attackerCasts~=false then
          if (a.cast~=nil)~=(b.cast~=nil) then return a.cast~=nil end
          if a.cast and a.cast.ends~=b.cast.ends then return a.cast.ends<b.cast.ends end
        end
        if useMarked and (not a.star)~=(not b.star) then return not not a.star end
        if a.name~=b.name then return a.name<b.name end
        return a.id<b.id
      end)
    end
    for _,a in ipairs(visible) do
      local old=previous[a.id]
      if (a.focus and not (old and old.focus)) or (a.star and not (old and old.star)) then
        push(db.threatLog,sighting(a))
      end
      if useMarked and a.star then
        if a.focus and not star then star=a.name end
        if db.warnSight and not sighted then sighted=a end
      end
      if a.focus then
        n=n+1
        notice(a.unit,a.id)
        if fight and not fight.focus[a.id] then
          fight.focus[a.id]=true
          if db.rivals[a.id] then add(db.rivals[a.id],"focus") end
        end
      end
    end
    finishTargeting(nextSeen,now)
    sampleFightTargeting(nextSeen,now)
    previous=nextSeen
    M.sampleControls()
    if fight and n>fight.peak then
      fight.peak=n
      log(n.." visible targeting you")
    end
    local debuff=(area() or n>0 or (fight and fight.active)) and auras("HARMFUL")
    if fight and debuff then
      local label=debuff:gsub("   %d+s","")
      if not fight.effects[label] then log(label); fight.effects[label]=true end
    end
    if prefs.effects==false then debuff=nil end
    local pressure=n>=(prefs.pressure or 1) or star~=nil
    showWarning(pressure,n,star,sighted,debuff,prefs)
    if M.pvpSound then M.pvpSound(pressure,star,debuff) end
  end
  M.refreshPvP=check
  warning:SetScript("OnMouseUp",function(_,button)
    if button=="LeftButton" and not R(IsShiftKeyDown) then M.radarOpen() end
  end)
  function M.radarOpen(tab)
    if not radar then
      radar=M.sheet("Radar","MRF   /   Threat radar",{"Visible","Threat history","Recent"},radarRows)
      radar.toggle=M.btn(radar.frame,274,489,130,"",function() db.alerts=not db.alerts; check(); radar.refresh() end)
      radar.marked=M.btn(radar.frame,410,489,180,"",function() db.warnSight=not db.warnSight; check(); radar.refresh() end)
    end
    check(); radar.open(tab or 1)
  end
  local function readiness(rows)
    local seen={}
    for i=1,120 do
      local kind,id=R(GetActionInfo,i)
      if kind=="spell" and id and not seen[id] then
        seen[id]=true
        local start,duration=R(GetActionCooldown,i)
        local label=R(C_Spell and C_Spell.GetSpellName or GetSpellInfo,id)
        if label and start and duration and duration>1.6 and start+duration>GetTime() then
          rows[#rows+1]={M.icon(R(GetActionTexture,i))..label..remaining(start+duration),"Action slot "..i.."   •   on cooldown"}
        end
      end
    end
    if #rows==0 then rows[1]={"No visible long cooldowns","Checks direct spell buttons in slots 1–120. Macros and hidden data are omitted."} end
  end
  local function score()
    if not area() then return end
    local guid=R(UnitGUID,"player")
    local info=guid and R(C_PvP and C_PvP.GetScoreInfoByPlayerGuid,guid)
    if type(info)=="table" then
      local function stat(key) return R(function() return info[key] end) end
      if stat("killingBlows")~=nil then
        return {blows=stat("killingBlows"),deaths=stat("deaths"),hk=stat("honorableKills"),
          damage=stat("damageDone"),healing=stat("healingDone"),side=stat("faction")}
      end
    end
    local player,realm=R(UnitFullName,"player")
    player=player or R(UnitName,"player")
    if not player then return end
    if not realm or realm=="" then realm=R(GetNormalizedRealmName) end
    local full=realm and realm~="" and player.."-"..realm
    local candidate,matches
    for i=1,R(GetNumBattlefieldScores) or 0 do
      local name,k,h,d,_,team,_,_,_,_,damage,healing=R(GetBattlefieldScore,i)
      if type(name)=="string" then
        local row={blows=k,hk=h,deaths=d,damage=damage,healing=healing,side=team}
        if full and name==full and k~=nil then return row end
        if name==player or name:match("^([^-]+)%-")==player then
          matches=(matches or 0)+1
          if name==player and k~=nil then candidate=row end
        end
      end
    end
    if matches==1 then return candidate end
  end
  M.currentMatchScore=score
  local function scoreText(s)
    return ("%s final   •   %s HK   •   %s deaths   •   %s damage   •   %s healing"):format(
      s.blows or "?",s.hk or "?",s.deaths or "?",s.damage or "?",s.healing or "?")
  end
  local captured
  local function captureMatch()
    if not area() then return end
    local winner=R(GetBattlefieldWinner)
    if winner~=0 and winner~=1 then return end
    local s=score()
    if not s or (s.side~=0 and s.side~=1) then return end
    s.won=s.side==winner
    s.area=R(GetRealZoneText) or R(GetZoneText) or "Instance"
    s.when=stamp()
    local now=R(GetServerTime)
    if not now then return end
    local elapsed=R(GetBattlefieldInstanceRunTime)
    s.duration=elapsed and elapsed>0 and elapsed/1000 or nil
    s.start=elapsed and now-elapsed/1000 or now
    local last=db.matches[1]
    if last and last.area==s.area and (captured==last or last.duration and s.duration and math.abs(last.start-s.start)<5) then db.matches[1]=s
    else push(db.matches,s) end
    captured=s
    if M.noteKDMatch then M.noteKDMatch(s) end
  end
  local function build(v)
    local rows={}
    local top="PvP Watch   •   "..(area() and "Battleground / arena" or "World")
    local foot="Local observations only. No chat broadcasts, bounty sharing or inferred killers."
    v.alert:SetText(db.alerts and "Alerts on" or "Alerts off")
    if v.tab==1 then
      local guid,r=rival("target")
      if guid then
        local saved=db.rivals[guid]
        rows[#rows+1]={r.class and M.classBadge(r.class,r.name) or r.name,saved and saved.star and "Click to unmark rival" or "Click to mark this rival",function()
          local item=save(guid,r); if item then item.star=not item.star end
        end}
      end
      rows[#rows+1]={"Threat radar","Inspect visible opponents and targeting history.",function() v.frame:Hide(); M.radarOpen() end}
      for _,k in ipairs({"world","bg"}) do
        local s=db[k]
        rows[#rows+1]={(k=="world" and "World" or "Battlegrounds and arenas").."    •    "..(s.fights or 0).." encounters    •    "..math.floor(s.seconds or 0).."s",
          ("%d HK    •    %d confirmed final blows    •    %d deaths during encounters"):format(s.hk or 0,s.blows or 0,s.deaths or 0)}
      end
      local _,cls=UnitClass("player")
      local tips={HUNTER="Check pet control, ammo and your active aspect.",PRIEST="Check dispel access and defensive cooldowns.",
        ROGUE="Check poisons and escape cooldowns.",MAGE="Check armor, barriers and interrupt readiness.",
        SHAMAN="Review shield, imbues and grounding options.",WARLOCK="Check demon, healthstone and control options.",
        DRUID="Review form bindings and escape cooldowns.",PALADIN="Check blessing, aura and cleanse access.",
        WARRIOR="Check stance bindings and mobility cooldowns."}
      rows[#rows+1]={M.classBadge(cls,"Before engaging"),tips[cls] or "Review your defensive cooldowns."}
      local session=R(GetPVPSessionStats)
      rows[#rows+1]={"Client session    •    "..(session or "?").." HK","Lifetime honorable kills    "..(R(GetPVPLifetimeStats) or "?")}
      if M.active.plan then rows[#rows+1]={"Equipment review","Review PvP bag comparisons and stamina before queuing.",function() v.frame:Hide(); M.gearOpen(2) end} end
      rows[#rows+1]={"How encounters count","Combat with a visible hostile player as your target or seen targeting you. Hover for scope.",nil,
        "A visible opponent is evidence of proximity, not proof of damage. Deaths and time belong to combat windows. Confirmed final blows require both player GUIDs."}
    elseif v.tab==2 then
      local sorted={}
      for _,r in pairs(db.rivals) do sorted[#sorted+1]=r end
      table.sort(sorted,function(a,b) if (not not a.star)~=(not not b.star) then return a.star end return a.time>b.time end)
      for _,r in ipairs(sorted) do
        rows[#rows+1]={(r.star and "|cffffd166* |r" or "")..(r.class and M.classBadge(r.class,r.name) or r.name),
          ("%d sightings in combat    •    %d final blows against    •    %s"):format(r.seen or 0,r.blows or 0,r.zone),function(mouse) if mouse=="RightButton" then M.rivalOpen(r) else r.star=not r.star end end}
      end
      foot="Click to mark or unmark. Right-click for profile, notes, encounters and zones."
    elseif v.tab==6 then
      top="Recent encounters    •    "..#db.history.." retained"
      foot="Click for review. Hover for timeline. Detailed samples require PvP alerts."
      for _,record in ipairs(db.history) do
        rows[#rows+1]={record.when.."    •    "..record.area.."    •    "..record.duration.."s",
          record.ending.."    •    "..record.blows.." final blows    •    "..(record.peak or "—").." peak targeting",
          function() v.frame:Hide(); M.commandOpen(record) end,table.concat(record.lines,"\n")}
      end
    elseif v.tab==7 then
      local wins=0
      local live=score()
      if live then rows[1]={"Current scoreboard",scoreText(live)} end
      for _,m in ipairs(db.matches) do
        if m.won then wins=wins+1 end
        rows[#rows+1]={(m.won and "|cff90df7eWin|r" or "|cffff9468Loss|r").."    "..m.area.."    "..m.when,scoreText(m)}
      end
      top=("Last %d scored matches    •    %d wins    •    %d losses"):format(#db.matches,wins,#db.matches-wins)
      foot="Stay through the final scoreboard. Missing fields show ?. Only verified team results are saved."
    elseif v.tab==3 then readiness(rows)
    else auras(v.tab==4 and "HARMFUL" or "HELPFUL",rows) end
    if #rows==0 then rows[1]={"No visible entries","Only data exposed by the client appears here."} end
    return rows,top,foot
  end
  M.actions.pvp=function()
    if not view then
      view=M.sheet("PvP","MRF   /   PvP Watch",{"Overview","Nemeses","Cooldowns","Debuffs","Buffs","Fights","Matches"},build)
      M.btn(view.frame,272,489,96,"Statistics",function() view.frame:Hide(); M.statsOpen() end)
      view.alert=M.btn(view.frame,373,489,104,"Alerts off",function() db.alerts=not db.alerts; check(); view.refresh() end)
      M.btn(view.frame,482,489,108,"Analysis",function() view.frame:Hide(); M.scoutOpen() end)
    end
    view.open()
  end
  local function hk()
    local n=R(GetPVPLifetimeStats or GetPVPSessionStats)
    if not n then return end
    if baseline and n>baseline then add(area() and db.bg or db.world,"hk",n-baseline) end
    baseline=n
  end
  local function finish(reason)
    if fight and fight.active then
      closeFightTargeting(reason or "Combat ended")
      local elapsed=math.max(0,GetTime()-fight.start)
      db.reportID=(db.reportID or 0)+1
      add(fight.stats,"seconds",elapsed)
      for guid in pairs(fight.seen) do
        local p=db.rivals[guid]
        if p then
          p.recent=p.recent or {}
          table.insert(p.recent,1,{when=stamp(),area=fight.area,kind=fight.stats==db.bg and "BG / arena" or "World",
            duration=math.floor(elapsed),ending=reason or "Combat ended",focus=fight.focus[guid],blows=fight.final[guid] or 0,
            reportID=db.reportID,summary=fight.byRival and fight.byRival[guid]})
          if #p.recent>12 then table.remove(p.recent) end
        end
      end
      push(db.history,{reportID=db.reportID,when=stamp(),duration=math.floor(elapsed),area=fight.area,ending=reason or "Combat ended",
        combined=true,report=fight.report,blows=fight.blows,peak=db.alerts and fight.peak or nil,lines=fight.lines,
        targeting=fight.targeting,targetingSampled=fight.targetingSampled,targetingCapped=fight.targetingCapped})
    end
    fight=nil
  end
  local f=CreateFrame("Frame")
  for _,ev in ipairs({"PLAYER_LOGIN","PLAYER_PVP_KILLS_CHANGED","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_DEAD","PARTY_KILL","PLAYER_TARGET_CHANGED","PLAYER_ENTERING_WORLD","UPDATE_BATTLEFIELD_SCORE","PVP_MATCH_COMPLETE"}) do pcall(f.RegisterEvent,f,ev) end
  f:SetScript("OnEvent",function(_,ev,a,b)
    if ev=="PLAYER_LOGIN" or ev=="PLAYER_PVP_KILLS_CHANGED" then hk()
    elseif ev=="UPDATE_BATTLEFIELD_SCORE" or ev=="PVP_MATCH_COMPLETE" then
      captureMatch()
      if M.updateKD then M.updateKD(true) end
    elseif ev=="PLAYER_ENTERING_WORLD" then
      visible,previous,recent={},{},{}
      captured=nil
      finish("Zone changed")
      if db.alerts then check() end
      if M.kdWorld then M.kdWorld() end
    elseif ev=="PLAYER_REGEN_DISABLED" then
      fight={targeting={},targetingOpen={},controls={},recent={},report={events={},cc=0,used=0,casts=0,area=R(GetZoneText) or "Unknown"},focus={},final={},seen={},lines={},effects={},blows=0,peak=0,area=R(GetZoneText) or "Unknown",stats=area() and db.bg or db.world,start=GetTime()}
      notice("target")
      M.sampleControls()
    elseif ev=="PLAYER_TARGET_CHANGED" then notice("target")
    elseif ev=="PLAYER_DEAD" then
      if M.statsDeath then M.statsDeath(fight) end
      if fight and fight.active then add(fight.stats,"deaths") end
      finish("Died")
    elseif ev=="PARTY_KILL" then
      if issecretvalue and (issecretvalue(a) or issecretvalue(b)) then return end
      if a and a==R(UnitGUID,"player") and type(b)=="string" and b:match("^Player%-") then
        if M.statsKill and not M.statsKill(b,fight) then return end
        add(area() and db.bg or db.world,"blows")
        local r=db.rivals[b]; if r then add(r,"blows") end
        if fight then
          if not fight.active then fight.active=true; add(fight.stats,"fights") end
          add(fight.final,b); add(fight,"blows"); log("Final blow   •   "..(r and r.name or "Opponent"))
        end
      end
    else finish() end
  end)
  local observationEvents=CreateFrame("Frame")
  for _,ev in ipairs({"UNIT_TARGET","UNIT_SPELLCAST_START","UNIT_SPELLCAST_STOP","UNIT_SPELLCAST_INTERRUPTED",
    "UNIT_SPELLCAST_FAILED","UNIT_SPELLCAST_CHANNEL_START","UNIT_SPELLCAST_CHANNEL_STOP"}) do
    pcall(observationEvents.RegisterEvent,observationEvents,ev)
  end
  observationEvents:SetScript("OnEvent",function(_,_,unit)
    if not db.alerts or issecretvalue and issecretvalue(unit) then return end
    local target=watchTargets[unit]
    if not target then return end
    local guid=R(UnitGUID,unit)
    local old=guid and previous[guid]
    if old and old.focus or R(UnitIsUnit,target,"player") and hostile(unit) then
      check()
      if radar and radar.frame:IsShown() then radar.refresh() end
    end
  end)
  C_Timer.NewTicker(1,function()
    if db.alerts then check() end
    if radar and radar.frame:IsShown() then radar.refresh() end
    if view and view.frame:IsShown() then view.refresh() end
  end)
end)
