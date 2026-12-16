local _,M=...
M.file("meter",function()
  local R=M.read
  local db=MRFCharacter.meter or {saved={}}
  MRFCharacter.meter=db
  local current=db.pending
  local start,last,cap,level,money,view,selected,compare,enemy
  local sampleAt,sampleZone,xpCertain,moneyCertain
  local recent={}
  local recentWindow,checkpointInterval=300,10
  local sources,names,dead={},{},{}
  local function zone()
    local name=R(GetRealZoneText)
    if not name or name=="" then name=R(GetZoneText) end
    return name and name~="" and name or "Unknown area"
  end
  local function add(t,k,n) t[k]=(t[k] or 0)+(n or 1) end
  local function seconds(s)
    return s.elapsed+((s==current and start) and math.max(0,GetTime()-start) or 0)
  end
  function M.meterPendingRun()
    if not current then return end
    return current,current.elapsed+(start and math.max(0,sampleAt-start) or 0),start~=nil
  end

  local function rate(s,n)
    local dt=seconds(s)
    if dt<10 then return "--" end
    return ("%.1f"):format(n*3600/dt)
  end
  local function duration(s)
    local t=seconds(s)
    return ("%02d:%02d:%02d"):format(math.floor(t/3600),math.floor(t/60)%60,math.floor(t)%60)
  end
  function M.dockRun()
    if start and current then return duration(current).."   "..current.count.." items   "..rate(current,current.net/10000).."g/h" end
  end
  local function baseline()
    last,cap,level,money=R(UnitXP,"player"),R(UnitXPMax,"player"),R(UnitLevel,"player"),R(GetMoney)
  end
  local function recordZone(area)
    if area=="Unknown area" then return end
    if current.recordedZone and current.recordedZone~=area then current.mixedZones=true
    else current.recordedZone=area end
  end

  local function zoneBucket()
    return {elapsed=0,xp=0,net=0}
  end

  local function startBreakdown()
    if current.zoneBreakdown then return end
    local split={areas={},unassigned=zoneBucket()}
    if current.elapsed>0 or current.xp~=0 or current.net~=0 or next(current.items) then
      split.previous={elapsed=current.elapsed,xp=current.xp,net=current.net,items={}}
      for key,item in pairs(current.items) do split.previous.items[key]=item.n end
    end
    current.zoneBreakdown=split
  end

  local function checkpoint(reset)
    if reset then recent={} end
    if sampleZone=="Unknown area" then return end
    local lastPoint=recent[#recent]
    if lastPoint and sampleAt-lastPoint.at<checkpointInterval then return end
    local point=M.liveZonePace(db.paceItem,db.paceFaction)
    point.at,point.item,point.faction=sampleAt,db.paceItem,db.paceFaction
    recent[#recent+1]=point
    if #recent>math.ceil(recentWindow/checkpointInterval)+2 then table.remove(recent,1) end
  end

  local function sample(boundary)
    if not start then return end
    local now,area=GetTime(),zone()
    recordZone(area)
    local split=current.zoneBreakdown
    -- Only assign intervals bounded by observations of the same known zone.
    local stable=not boundary and area~="Unknown area" and area==sampleZone
    local bucket=split.unassigned
    if stable then
      split.areas[area]=split.areas[area] or zoneBucket()
      bucket=split.areas[area]
    else
      xpCertain,moneyCertain=false,false
    end
    local elapsed=math.max(0,now-sampleAt)
    bucket.elapsed=bucket.elapsed+elapsed
    if stable then bucket.repElapsed=(bucket.repElapsed or 0)+elapsed end
    sampleAt,sampleZone=now,area
    split.lastZone=area

    local x,m,l,g=R(UnitXP,"player"),R(UnitXPMax,"player"),R(UnitLevel,"player"),R(GetMoney)
    if g and money then
      local gain=g-money
      local wallet=moneyCertain and bucket or split.unassigned
      wallet.net=wallet.net+gain
      current.net=current.net+gain
      current.income=current.income+math.max(0,gain)
    end
    if g then money=g; moneyCertain=true end

    local gain
    if x and last and l and level then
      if l==level+1 and cap then gain=math.max(0,cap-last)+x
      elseif l==level and x>=last then gain=x-last end
    end
    if gain then
      local xp=xpCertain and bucket or split.unassigned
      xp.xp=xp.xp+gain
      current.xp=current.xp+gain
    end
    if x and l and not (last and l==level and x<last) then
      if m or l~=level then cap=m end
      last,level=x,l
      xpCertain=true
    end
    checkpoint(not stable)
  end
  local function pause()
    if start then
      sample()
      current.elapsed=current.elapsed+math.max(0,sampleAt-start)
      start=nil
    end
    sources,names,dead={},{},{}
  end
  local function begin(farm)
    if not current then
      current={title=(farm or zone()).."    "..(R(date,"%m/%d %H:%M") or ""),elapsed=0,xp=0,income=0,net=0,rep=0,
        kills=0,count=0,items={},mobs={},factions={}}
      current.farm=farm
      if not farm and M.circuitTag then current.circuit=M.circuitTag() end
      db.pending=current
    end
    startBreakdown()
    baseline()
    start=GetTime()
    sampleAt,sampleZone=start,zone()
    recordZone(sampleZone)
    current.zoneBreakdown.lastZone=sampleZone
    xpCertain,moneyCertain=true,true
    checkpoint(true)
    selected=nil
  end
  function M.liveFactionChanges() return current and current.factions end

  function M.liveZonePace(itemID,faction)
    if not current then return end
    local split=current.zoneBreakdown
    local area=split and split.lastZone or (not current.mixedZones and current.recordedZone) or "Unknown area"
    local bucket=split and split.areas[area]
    local quantity=0
    if bucket and itemID then
      local key=itemID.."@"..area
      local item=current.items[key]
      local old=split.previous and split.previous.items[key] or 0
      quantity=item and math.max(0,item.n-old) or 0
    end
    return {name=area,active=start~=nil,seconds=bucket and bucket.elapsed or 0,
      xp=bucket and bucket.xp or 0,net=bucket and bucket.net or 0,quantity=quantity,
      repSeconds=bucket and bucket.repElapsed or 0,reputation=bucket and bucket.factions and bucket.factions[faction] or 0}
  end

  function M.liveRecentPace(itemID,faction)
    local whole=M.liveZonePace(itemID,faction)
    if not whole then return end
    local result={name=whole.name,active=whole.active,seconds=0,xp=0,net=0,quantity=0,materialSeconds=0,repSeconds=0,reputation=0}
    local first,materialStart,repStart
    for _,point in ipairs(recent) do
      if point.name==whole.name and point.at>=sampleAt-recentWindow then
        first=first or point
        if point.item==itemID then materialStart=materialStart or point end
        if point.faction==faction then repStart=repStart or point end
      end
    end
    if first then
      result.seconds=whole.seconds-first.seconds
      result.xp=whole.xp-first.xp
      result.net=whole.net-first.net
    end
    if materialStart then
      result.materialSeconds=whole.seconds-materialStart.seconds
      result.quantity=whole.quantity-materialStart.quantity
    end
    if repStart then
      result.repSeconds=whole.repSeconds-repStart.repSeconds
      result.reputation=whole.reputation-repStart.reputation
    end
    return result
  end

  local function npc(guid)
    return type(guid)=="string" and tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
  end
  local function target(unit)
    local g=R(UnitGUID,unit)
    local id=npc(g)
    if id then
      names[id]=R(UnitName,unit) or names[id]
      if current and names[id] then
        local record=current.mobs[id.."@"..zone()]
        if record then record.name=names[id] end
      end
    end
    return id
  end
  local function mob(id)
    local key=id.."@"..zone()
    local row=current.mobs[key] or {id=id,zone=zone(),n=0,drops={}}
    current.mobs[key]=row
    row.name=names[id] or row.name or ("NPC #"..id)
    return row
  end
  -- A loot window establishes provenance only. A personal receipt is required for quantity.
  local function capture()
    sources={}
    target("target")
    for i=1,R(GetNumLootItems) or 0 do
      local link=R(GetLootSlotLink,i)
      local id=link and tonumber(link:match("item:(%d+)"))
      if id then
        local g,qty,extra=R(GetLootSourceInfo,i)
        local n=npc(g)
        if sources[id]~=nil or extra or not n then sources[id]=false
        else sources[id]={id=n,qty=qty,expires=GetTime()+20} end
      end
    end
  end
  local gain=M.chatPattern(FACTION_STANDING_INCREASED or "Reputation with %s increased by %d.")
  local loss=M.chatPattern(FACTION_STANDING_DECREASED or "Reputation with %s decreased by %d.")
  local function receive(msg)
    local id,n=M.personalLoot(msg)
    if not id then return end
    local key=id.."@"..zone()
    local item=current.items[key] or {id=id,n=0,zone=zone()}
    current.items[key]=item
    item.n=item.n+n; current.count=current.count+n
    local src=sources[id]; sources[id]=nil
    if src and src.expires>=GetTime() and (not src.qty or src.qty==n) then
      local r=mob(src.id)
      add(r.drops,id,n)
      -- First available receipt location for each creature and zone.
      if C_Map then
        local map=R(C_Map.GetBestMapForUnit,"player")
        local p=map and R(C_Map.GetPlayerMapPosition,map,"player")
        local x,y=R(function() return p:GetXY() end)
        if map and x and y and x>=0 and y>=0 and x<=1 and y<=1 and x+y>0 then
          if not r.map then r.map,r.x,r.y,r.at=map,x,y,seconds(current) end
          if M.receiptCell then M.receiptCell(current,map,x,y,n,r.zone) end
          if M.recordItemSpot then
            M.recordItemSpot(current,id,map,x,y,n,r.zone)
            M.refreshDropSpots(id)
          end
        end
      end
    end
  end
  local function reputation(msg)
    local faction,n=msg:match(gain)
    local sign=1
    if not faction then faction,n=msg:match(loss); sign=-1 end
    if tonumber(faction) then faction,n=n,faction end
    n=tonumber(n)
    if not faction or not n then return end
    local change=n*sign
    add(current.factions,faction,change)
    current.rep=current.rep+change
    local target=db.repGoals and db.repGoals[faction]
    if target then target.net=(target.net or 0)+change end
    local area=zone()
    if area~="Unknown area" then
      local areas=current.zoneBreakdown.areas
      areas[area]=areas[area] or zoneBucket()
      local bucket=areas[area]
      bucket.factions=bucket.factions or {}
      add(bucket.factions,faction,change)
    end
  end
  local function itemName(id)
    local name,_,_,_,_,_,_,_,_,tex=R(C_Item and C_Item.GetItemInfo or GetItemInfo,id)
    return M.icon(tex)..(name or "Item #"..id)
  end
  local function metrics(s)
    return {{"XP",s.xp,134939},{"Net gold",s.net/10000,133784},{"Incoming gold",s.income/10000,133786},
      {"Items",s.count,133633},{"Group kills",s.kills,132155},{"Reputation",s.rep,134328}}
  end
  local function short(s)
    return duration(s).."   •   "..rate(s,s.xp).." XP/h   •   "..rate(s,s.net/10000).." net g/h"
  end
  local f=M.strip("MRFRunMeter",db,286,141,425,-200)
  local header=M.flat(f,8,8,210,"GameFontNormal")
  local bars={}
  for i=1,5 do
    local y=29+(i-1)*22
    local bar=f:CreateTexture(nil,"BORDER"); bar:SetPoint("TOPLEFT",6,-y)
    local colors={{.25,.6,1},{1,.7,.2},{.3,.8,.5},{.88,.4,.32},{.72,.54,1}}
    local c=colors[i]; bar:SetColorTexture(c[1],c[2],c[3],.33)
    bars[i]={bar,M.flat(f,11,y+3,260,"GameFontHighlightSmall")}
  end
  local function render()
    M.hudShow(f,current and db.show)
    if not current or not db.show then return end
    if db.zonePace and M.zonePaceHUD then
      local title,lines=M.zonePaceHUD(db.fold)
      header:SetText(title)
      f:SetHeight(db.fold and 27 or 29+22*#lines)
      for i,row in ipairs(bars) do
        row[1]:Hide()
        row[2]:SetShown(not not lines[i])
        if lines[i] then row[2]:SetText(lines[i]) end
      end
      return
    end
    f:SetHeight(db.fold and 27 or 141)
    header:SetText((start and "Run    " or "Paused    ")..duration(current))
    local values=metrics(current)
    for i,k in ipairs({1,2,4,5,6}) do
      local row,metric=bars[i],values[k]
      row[1]:SetShown(not db.fold); row[2]:SetShown(not db.fold)
      if not db.fold then
        local ref=compare and metrics(compare)[k][2]
        local ratio=1
        if ref and ref~=0 and seconds(current)>0 then ratio=math.min(1,math.abs(metric[2]*seconds(compare)/(ref*seconds(current)))) end
        row[1]:SetSize(math.max(1,274*ratio),20)
        row[2]:SetText(M.icon(metric[3],14)..metric[1].."    "..metric[2].."    •    "..rate(current,metric[2]).."/h")
      end
    end
  end
  M.renderMeter=render
  M.btn(f,211,1,32,"−",function() db.fold=not db.fold; render() end)
  M.btn(f,245,1,38,"List",function() M.action("meter") end)
  local function build(v)
    local s=selected or current
    local list={}
    local top=s and s.title.."   •   "..duration(s) or "Start a run to record this character. Saved runs remain local."
    local foot="Rates start after 10 seconds. Paused time is excluded. Shift-drag the floating meter."
    v.library:SetShown(v.tab==5); v.explorer:SetShown(v.tab~=5)
    v.run:SetText(start and "Pause" or current and "Resume" or "Start")
    v.save:SetEnabled(current~=nil)
    v.show:SetText(db.show and "Hide" or "Show")
    local rename=v.tab==1 and current and not selected
    v.name:SetShown(not not rename); v.routes:SetShown(v.tab==1); v.rename:SetShown(not not rename)
    if rename then foot="Name your run before saving. Press Enter or click Rename." end
    if v.tab==5 then
      top="Saved runs   •   "..#db.saved.." / "..(db.limit or 20).."    •    Right-click to compare"
      foot="A star protects a run. Open Run library to export or manage saved runs."
      if current then list[1]={"Current run",short(current),function() selected=nil; v.select(1) end} end
      for _,run in ipairs(db.saved) do
        list[#list+1]={(compare==run and "|cff55daffReference|r    " or "")..(run.protected and "|cffffd166* |r" or "")..run.title,short(run),function(button)
          if button=="RightButton" then if compare==run then compare=nil else compare=run end
          else selected=run; enemy=nil; v.select(1) end
        end}
      end
    elseif s and v.tab==7 then
      local split=s.zoneBreakdown
      if split then
        local function line(label,bucket,note)
          if not bucket or (bucket.elapsed==0 and bucket.xp==0 and bucket.net==0) then return end
          list[#list+1]={label,("%.1f min    •    %d XP    •    %.2fg net"):format(
            bucket.elapsed/60,bucket.xp,bucket.net/10000),nil,note,bucket.elapsed}
        end
        for area,bucket in pairs(split.areas) do line(area,bucket) end
        line("Unassigned transitions",split.unassigned,"Zone boundaries and uncertain metric changes stay out of zone rankings.")
        line("Before zone splits",split.previous,"Earlier paused data remains in the overall run totals.")
        foot="Farm Zones uses at least one minute of recorded time in a zone. Paused time is excluded."
      else
        list[1]={"No timed zone breakdown","This run was recorded before zone splits were available."}
      end
    elseif s and v.tab==1 then
      local ref=compare and metrics(compare)
      for i,m in ipairs(metrics(s)) do
        list[#list+1]={M.icon(m[3])..m[1].."    "..m[2].."    |cff45daff"..rate(s,m[2]).."/h|r",
          ref and ("Reference    "..rate(compare,ref[i][2]).."/h    •    "..compare.title) or "Choose a reference by right-clicking a saved run."}
      end
      if M.farmPaceOpen then
        list[#list+1]={"Live zone pace","Open pace. Right-click to compare this session with a saved run.",function(mouse)
          if mouse=="RightButton" then
            if not current then M.say("Start a session in Session Meter first."); return end
            v.frame:Hide(); M.runCompareOpen("live")
          else v.frame:Hide(); M.farmPaceOpen() end
        end}
      end
      if selected then foot="Viewing saved data. Start, Pause and Save always control the live run." end
    elseif s and v.tab==2 then
      for _,item in pairs(s.items) do list[#list+1]={itemName(item.id).."   ×"..item.n,item.zone.."    •    "..rate(s,item.n).."/h",nil,nil,item.n} end
    elseif v.tab==6 then
      local id=target("target")
      if id then
        top=(names[id] or "NPC #"..id).."   •   Local drop history and matching Fieldbook goals"
        local totals={}
        local function scan(run)
          for _,r in pairs(run.mobs) do
            if r.id==id then for item,n in pairs(r.drops) do add(totals,item,n) end end
          end
        end
        if current then scan(current) end
        for _,run in ipairs(db.saved) do scan(run) end
        for item,n in pairs(totals) do list[#list+1]={itemName(item).."   ×"..n,"Observed across current and saved sessions",nil,nil,n} end
        local source=LibQuestieDB and LibQuestieDB.Item and LibQuestieDB.Item.npcDrops
        if source and M.active.goals then
          for _,goal in ipairs(R(M.goals.collect) or {}) do
            if goal.id then
              for _,mobID in ipairs(R(source,goal.id) or {}) do
                if mobID==id then
                  list[#list+1]={itemName(goal.id).."    "..goal.amount,"QuestieDB • tracked goal, possible drop",nil,nil,0}
                  break
                end
              end
            end
          end
        end
        if #list==0 then list[1]={"No matches yet","No observed drops or matching QuestieDB goal found for this creature."} end
      else list[1]={"Target a creature","Select a visible creature to look up its drops."} end
      foot="Local history plus tracked QuestieDB items. This is not a complete drop table."
    elseif s and v.tab==3 then
      if enemy then
        list[1]={"<  Back to enemies",enemy.name.."    •    "..enemy.zone,function() enemy=nil; v.page=1 end,nil,math.huge}
        for id,n in pairs(enemy.drops) do list[#list+1]={itemName(id).."   ×"..n,"Confirmed receipt with a single loot source",nil,nil,n} end
        if #list==1 then list[1][2]="No attributable drops recorded for "..enemy.name end
      else
        for _,r in pairs(s.mobs) do
          list[#list+1]={M.icon(132155)..r.name.."    ×"..r.n,r.zone.."    •    Click for observed drops",function() enemy=r; v.page=1 end,nil,r.n}
        end
      end
      foot="Group kills with visible creature IDs. Unknown and multi-source loot stays in Items."
    elseif s then
      for k,n in pairs(s.factions) do list[#list+1]={M.icon(134328)..k.."   "..n,rate(s,n).."/h",nil,nil,n} end
    end
    if #list==0 then list[1]={"No records yet","Use Start to begin or Saved to review a run."} end
    if list[1][5] then table.sort(list,function(a,b) if a[5]==b[5] then return a[1]<b[1] end return a[5]>b[5] end) end
    return list,top,foot
  end
  local function refresh()
    render()
    if view and view.frame:IsShown() then view.refresh() end
    if M.refreshRunCompare then M.refreshRunCompare() end
  end
  function M.startRepeatFarm(run)
    if current then return false,"Save or resume the current session before starting another." end
    if type(run.farm)~="string" or run.farm=="" then return false,"Add a farm tag before repeating this run." end
    begin(run.farm)
    db.show=true
    refresh()
    return true
  end

  function M.forgetRun(s)
    if selected==s then selected=nil; enemy=nil end
    if compare==s then compare=nil end
    if M.refreshRunCompare then M.refreshRunCompare() end
    if view and view.frame:IsShown() then view.refresh() end
  end
  function M.inspectRun(s)
    selected=s
    M.actions.meter()
  end
  M.actions.meter=function()
    if not view then
      view=M.sheet("Meter","MRF   /   Session Meter",{"Totals","Items","Enemies","Reputation","Saved","Target","Zones"},build)
      view.name=M.entry(view.frame,24,447,315,40)
      local function rename()
        if not current or selected then return end
        local text=view.name:GetText():gsub("[|%c]",""):match("^%s*(.-)%s*$")
        if text=="" then M.say("Enter a session name first."); return end
        current.title=text
        view.name:ClearFocus(); view.name:SetText(""); view.refresh()
      end
      view.name:SetText("")
      view.name:SetScript("OnEnterPressed",rename)
      view.rename=M.btn(view.frame,349,447,115,"Rename",rename)
      view.library=M.btn(view.frame,466,82,125,"Run library",function() view.frame:Hide(); M.runsOpen() end)
      view.explorer=M.btn(view.frame,466,82,125,"Drop explorer",function()
        view.frame:Hide()
        if enemy and view.tab==3 then M.dropOpen(enemy.id,enemy.name) else M.dropOpen() end
      end)
      view.routes=M.btn(view.frame,470,447,118,"Farm routes",function() view.frame:Hide(); M.routesOpen() end)
      view.run=M.btn(view.frame,275,489,98,"Start",function()
        if start then pause() else begin(); db.show=true end
        selected=nil; enemy=nil; view.select(1); refresh()
      end)
      view.save=M.btn(view.frame,379,489,100,"Save run",function()
        if not current then return end
        if not selected and view.tab==1 and view.name:GetText()~="" then rename() end
        view.name:SetText("")
        pause()
        if not M.archiveRun(current) then refresh(); return end
        selected=current; current=nil; db.pending=nil; enemy=nil; view.select(5); refresh()
      end)
      view.show=M.btn(view.frame,484,489,105,"Show",function() db.show=not db.show; refresh() end)
    end
    enemy=nil; view.open(1)
  end
  local events=CreateFrame("Frame")
  for _,ev in ipairs({"PLAYER_LOGOUT","PLAYER_MONEY","PLAYER_XP_UPDATE","ZONE_CHANGED_NEW_AREA","PLAYER_ENTERING_WORLD","PLAYER_TARGET_CHANGED","LOOT_OPENED","CHAT_MSG_LOOT","CHAT_MSG_COMBAT_FACTION_CHANGE","PARTY_KILL"}) do pcall(events.RegisterEvent,events,ev) end
  events:SetScript("OnEvent",function(_,ev,a,b)
    if ev=="PLAYER_TARGET_CHANGED" and view and view.frame:IsShown() and view.tab==6 then view.refresh() end
    if not start then return end
    if ev=="PLAYER_LOGOUT" then pause()
    elseif ev=="ZONE_CHANGED_NEW_AREA" or ev=="PLAYER_ENTERING_WORLD" then
      sample(true)
      sources={}
    elseif ev=="PLAYER_MONEY" or ev=="PLAYER_XP_UPDATE" then sample()
    elseif ev=="PLAYER_TARGET_CHANGED" then target("target")
    elseif ev=="LOOT_OPENED" then capture()
    elseif ev=="PARTY_KILL" then
      if issecretvalue and issecretvalue(b) then return end
      local id=npc(b)
      if id and not dead[b] then
        target("target"); dead[b]=true; add(current,"kills"); add(mob(id),"n")
      end
    elseif type(a)=="string" and not (issecretvalue and issecretvalue(a)) then
      if ev=="CHAT_MSG_LOOT" then receive(a) else reputation(a) end
    end
  end)
  C_Timer.NewTicker(1,function()
    if start then sample(); render()
      if view and view.frame:IsShown() and view.tab~=6 then view.refresh() end
    end
    if M.refreshFarmPace then M.refreshFarmPace() end
    if M.refreshLiveRunCompare then M.refreshLiveRunCompare() end
  end)
  render()
end)
