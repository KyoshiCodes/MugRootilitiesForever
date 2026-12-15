local _,M=...
M.file("pvp",function()
  local R=M.read
  local db=MRFCharacter.pvp
  local view,selected
  local defensives={}
  for _,name in ipairs({"Deterrence","Feign Death","Disengage","Frost Trap","Freezing Trap","Ice Block","Ice Barrier",
    "Blink","Frost Nova","Cold Snap","Evasion","Sprint","Vanish","Preparation","Blind","Shield Wall","Last Stand",
    "Shield Block","Retaliation","Barkskin","Frenzied Regeneration","Nature's Swiftness","Divine Shield","Divine Protection",
    "Blessing of Protection","Lay on Hands","Power Word: Shield","Psychic Scream","Fade","Desperate Prayer","Sacrifice",
    "Death Coil","Fear","Howl of Terror","Stoneclaw Totem","Grounding Totem","Tremor Totem","Earthbind Totem"}) do defensives[name]=true end
  local function spell(id)
    return R(C_Spell and C_Spell.GetSpellName or GetSpellInfo,id)
  end
  local function get(t,k) return R(function() return t[k] end) end
  function M.controls()
    local api=C_LossOfControl or {}
    local rows={}
    local count=R(api.GetActiveLossOfControlDataCount or api.GetNumEvents)
    for i=1,count or 0 do
      local a=R(api.GetActiveLossOfControlData or api.GetEventInfo,i)
      if type(a)=="table" then
        local kind=get(a,"displayText") or get(a,"locType")
        local id=get(a,"spellID")
        if kind then
          local left=get(a,"timeRemaining")
          rows[#rows+1]={kind=kind,name=id and spell(id) or kind,icon=get(a,"iconTexture"),left=left,
            key=kind.."/"..(id or "?").."/"..(get(a,"startTime") or "")}
        end
      end
    end
    return rows,count
  end
  local function defense(rows)
    local seen={}
    for i=1,120 do
      local kind,id=R(GetActionInfo,i)
      local name=kind=="spell" and id and spell(id)
      if defensives[name] and not seen[name] then
        seen[name]=true
        local start,duration,enabled=R(GetActionCooldown,i)
        local state="Unknown cooldown"
        if start and duration and enabled~=0 and enabled~=false then
          local left=start+duration-GetTime()
          state=left>0 and ("~"..math.ceil(left).."s left") or "|cff9ad873Off cooldown|r"
        end
        rows[#rows+1]={M.icon(R(GetActionTexture,i))..name,state.."    •    Direct spell slot "..i}
      end
    end
    if #rows==0 then rows[1]={"No matching defensive buttons","Checks English spell names in action slots 1–120. Macros are excluded."} end
  end
  M.defenseRows=defense
  local function build(v)
    local rows={}
    if v.tab==1 then
      rows[1]={"Matchup trends","Compare results and review defensive timing.",function() v.frame:Hide(); M.trendsOpen() end}
      local cc,count=M.controls()
      for _,a in ipairs(cc) do
        rows[#rows+1]={M.icon(a.icon)..a.kind.."    •    "..a.name,a.left and ("%.1fs remaining"):format(a.left) or "Duration unavailable"}
      end
      if #rows==0 then rows[1]={count and "No visible loss of control" or "Control data unavailable","Only effects exposed by the client appear here."} end
      local r=M.currentReport()
      rows[#rows+1]={db.alerts and "PvP sampling on" or "PvP sampling off","Click for observation and sound settings.",function() v.frame:Hide(); M.scoutOpen(2) end}
      if r then
        rows[#rows+1]={"Current fight    •    "..r.area,r.casts.." hostile casts    •    "..r.cc.." control effects    •    "..r.used.." defensives used"}
        for i=#r.events,math.max(1,#r.events-3),-1 do rows[#rows+1]={r.events[i],"Latest observed event"} end
      end
    elseif v.tab==2 then
      defense(rows)
    elseif v.tab==3 then
      for _,record in ipairs(db.history) do
        local r=record.report
        rows[#rows+1]={record.when.."    •    "..record.area.."    •    "..record.ending,
          r and (r.casts.." enemy casts    •    "..r.cc.." control effects    •    "..r.used.." defensives") or "Earlier fight    •    Timeline only",
          function() selected=record; v.select(4) end}
      end
      if #rows==0 then rows[1]={"No recorded fights","Enable PvP Watch in Analysis to collect details during new encounters."} end
    elseif v.tab==5 then
      local record=selected or db.history[1]
      if not record then
        rows[1]={"Choose a fight","Complete an encounter or select one from Encounters."}
      elseif not record.targeting then
        rows[1]={"Earlier fight","Targeting intervals are available for encounters recorded in 0.76.0 or later."}
      elseif #record.targeting==0 then
        rows[1]={record.targetingSampled and "No confirmed targeting" or "Targeting samples unavailable",
          record.targetingSampled and "No visible hostile player was confirmed targeting you during sampling." or "Enable PvP Watch alerts to collect targeting intervals."}
      else
        rows[1]={record.when.."    •    "..record.area.."    •    "..record.duration.."s",
          #record.targeting.." targeting intervals"..(record.targetingCapped and "    •    First 24 retained" or "")}
        for _,entry in ipairs(record.targeting) do
          local name=entry.class and M.classBadge(entry.class,entry.name) or entry.name
          rows[#rows+1]={name.."    •    "..entry.ending,
            ("+%.1fs to +%.1fs    •    %.1fs sampled"):format(entry.first,entry.last,entry.last-entry.first)}
        end
      end
    else
      local record=selected or db.history[1]
      if record then
        local r=record.report
        rows[1]={record.when.."    •    "..record.area.."    •    "..record.duration.."s",record.ending.."    •    "..record.blows.." final blows    •    Peak targeting "..(record.peak or "?")}
        if r then
          rows[2]={r.casts.." visible hostile casts    •    "..r.cc.." control effects    •    "..r.used.." defensives",r.sampled and "Review timing below. Observation may cover only part of the fight." or "Detailed sampling was off or unavailable."}
          if r.cc>0 and r.used==0 then rows[#rows+1]={"Review defensive timing","No recognized defensive cast recorded. Check cooldowns and whether control prevented use."} end
        end
        if record.targeting and #record.targeting>0 then
          rows[#rows+1]={"Review targeting",#record.targeting.." saved intervals with opponent names and timing.",function() v.select(5) end}
        end
        local lines=record.combined and record.lines or r and #r.events>0 and r.events or record.lines
        for _,line in ipairs(lines) do
          local seconds=tonumber(line:match("^%+(%d+)s")) or 0
          local label=seconds<5 and "Opening" or seconds>=record.duration-5 and "Closing" or "Midfight"
          rows[#rows+1]={line,label.."    •    "..seconds.."s of "..record.duration.."s"}
        end
        if #lines>=60 then rows[#rows+1]={"Timeline limit","Only the first 60 observations are retained."} end
      else rows[1]={"Choose a fight","Complete an encounter first."} end
    end
    return rows,"PvP Command Center    •    "..(db.alerts and "Watch on" or "Watch off"),v.tab==2 and "Cooldown state alone cannot confirm usability. English direct spell buttons only." or v.tab==5 and
      "Times are relative to combat start. Only visible players with a confirmed target are sampled." or
      "Visible casts can target anyone. The last 30 fights retain up to 60 detailed events each."
  end
  function M.commandOpen(record)
    selected=record
    if not view then
      view=M.sheet("Command","MRF   /   PvP Command Center",{"Live","Defensives","Encounters","Review","Targeting"},build)
      M.btn(view.frame,273,489,104,"Statistics",function() view.frame:Hide(); M.statsOpen() end)
      M.btn(view.frame,382,489,99,"Analysis",function() view.frame:Hide(); M.scoutOpen() end)
      M.btn(view.frame,486,489,106,"PvP Watch",function() view.frame:Hide(); M.action("pvp") end)
      local elapsed=0
      view.frame:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=.5 then elapsed=0; if view.tab<=2 then view.refresh() end end
      end)
    end
    view.open(record and 4 or 1)
  end
  local events=CreateFrame("Frame")
  for _,e in ipairs({"LOSS_OF_CONTROL_ADDED","LOSS_OF_CONTROL_UPDATE","UNIT_SPELLCAST_SUCCEEDED"}) do pcall(events.RegisterEvent,events,e) end
  events:SetScript("OnEvent",function(_,event,unit,cast,id)
    if not db.alerts or not M.currentReport() then return end
    if event~="UNIT_SPELLCAST_SUCCEEDED" then M.sampleControls(); return end
    if issecretvalue and (issecretvalue(unit) or issecretvalue(cast) or issecretvalue(id)) then return end
    if type(unit)~="string" or type(id)~="number" then return end
    local name=spell(id) or "#"..id
    if unit=="player" then
      if defensives[name] then M.recordCast("used",cast or name,"You    •    "..name) end
    elseif R(UnitIsPlayer,unit) and R(UnitCanAttack,"player",unit) then
      local guid=R(UnitGUID,unit)
      if guid then M.recordCast("casts",cast or guid..id,(R(UnitName,unit) or "Opponent").."    •    "..name) end
    end
  end)
end)
