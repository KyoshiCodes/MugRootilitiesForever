local _,M=...
local R=M.read
M.file("home",function()
  local char=MRFCharacter
  local _,class=UnitClass("player")
  char.desk=char.desk or {circuits={{},{},{}},slot=1,done={},gap=60}
  local db=char.desk
  local view
  local function jump(fn,...)
    local args={...}
    return function() view.frame:Hide(); fn(unpack(args)) end
  end
  local function tab(i) return function() view.select(i) end end
  local function gold(n) return n and ("%.4fg"):format(n/10000) or "Unknown" end
  local function item(id) return R(C_Item and C_Item.GetItemInfo or GetItemInfo,id) or "Item #"..id end
  local function today()
    local day=R(date,"%Y-%m-%d") or "Session"
    if db.day~=day then db.day=day; db.done={}; db.startRanks={} end
    local rows,checked,total={},0,0
    local function task(id,icon,title,note,fn)
      local done=db.done[id]
      total=total+1
      if done then
        checked=checked+1
        if db.fold then return end
      end
      rows[#rows+1]={M.icon(icon)..(done and "|cff98d97bDone|r   " or "")..title,note,function(mouse)
        if mouse=="RightButton" then db.done[id]=not db.done[id] or nil else fn() end
      end}
    end
    local warnings=R(M.supplyWarnings)
    if warnings and warnings~="" then task("restock",134269,"Restock and repair",warnings,M.active.pack and jump(M.packOpen,4) or jump(M.action,"alerts")) end
    if M.active.plan then
      local first,why=M.gearAdvice(db.battle and 2 or 1)
      task("gear",132624,"Review equipment",first[5] and first[1] or first[1].."   •   "..why,tab(2))
      task("plan",136243,"Check leveling milestones",M.levelPath and M.levelPath.title or "Review upcoming training and talents",jump(M.roadmapOpen))
    end
    if M.active.quests then task("quests",134939,"Finish quest objectives",M.questStats(),jump(M.action,"quests")) end
    for _,s in ipairs(M.professionRows()) do
      local key="skill:"..s.skill
      db.startRanks[key]=db.startRanks[key] or s.rank
      local gain=s.rank-db.startRanks[key]
      local nextRank=math.min(s.cap,(math.floor(s.rank/5)+1)*5)
      local tip=s.rank>=s.cap and "Check trainer for next rank" or "Next goal "..nextRank.."    •    "..s[2]
      task(key,134708,s[1]..("    •    Today %+d"):format(gain),tip,jump(M.characterOpen,5))
    end
    if M.active.pvp then
      local pending=0
      for _,p in pairs(char.pvp.rivals) do if p.duel and (p.duel.pending or 0)>0 then pending=pending+1 end end
      task("war",132336,"Review rivals",pending.." opponents with unanswered deaths",tab(3))
    end
    task("route",134414,"Run circuit "..db.slot,#db.circuits[db.slot].." saved stops   •   Shift-click locations in the atlas to save.",tab(4))
    if M.active.meter then task("shop",133784,"Check crafting costs","Compare planned materials against bag stock.",tab(5)) end
    table.insert(rows,1,{(db.fold and "Show completed" or "Hide completed").."    •    "..checked.." / "..total,
      "Profession gains start at the first daily check. Click to change the checklist filter.",function() db.fold=not db.fold end})
    return rows,M.classBadge(class,"Today").."    •    "..day.."    •    "..checked.." / "..total.." checked",
      "Click to inspect. Right-click to check off or restore. Resets on the next local calendar day."
  end

  local function upgrades()
    local _,top,list=M.gearAdvice(db.battle and 2 or 1)
    local rows={{"Scoring    •    "..(db.battle and "PvP" or "Leveling"),"Click to switch stamina weight. Right-click for stat priority and talent settings.",function(mouse)
      if mouse=="RightButton" then jump(M.gearOpen,db.battle and 2 or 1)() else db.battle=not db.battle end
    end}}
    for i,r in ipairs(list) do
      rows[#rows+1]={(r[5] and "#"..i.."    " or "")..r[1],r[2],jump(M.gearOpen,db.battle and 2 or 1),r[4]}
    end
    rows[#rows+1]={"Enchant suggestions","Review recommended slots and materials.",jump(M.gearOpen,4)}
    rows[#rows+1]={"Upgrade sources","Review tracked GearQuest sources.",jump(M.gearOpen,5)}
    return rows,top,"Ranked bag comparisons. Hover for changes and sources. Verify usability and item effects."
  end

  local last={}
  function M.rivalReminder(p)
    if not db.warn or not char.pvp.alerts then return end
    local pending=p.duel and p.duel.pending or 0
    if pending==0 and not (db.includeStars and p.star) then return end
    local now=GetTime()
    for guid,t in pairs(last) do if now-t>=db.gap then last[guid]=nil end end
    if last[p.guid] then return end
    last[p.guid]=now
    M.say(M.classBadge(p.class,p.name).."    •    "..(pending>0 and pending.." unanswered deaths" or "Starred rival"))
  end
  local function war()
    local rows,others={},{}
    local rivals=char.pvp.rivals
    local a,b=rivals[db.a],rivals[db.b]
    local function kd(p)
      local d=p.duel or {}
      return (d.k or 0).." K / "..(d.d or 0).." D    •    "..(d.pending or 0).." pending    •    "..(d.revenge or 0).." returns"
    end
    for _,key in ipairs({"a","b"}) do
      local p=rivals[db[key]]
      rows[#rows+1]={key:upper().."    "..(p and M.classBadge(p.class,p.name) or "Choose a rival below"),p and kd(p) or "Left-click sets A. Right-click sets B.",p and jump(M.rivalOpen,p)}
    end
    if a and b then
      local function net(p) local d=p.duel or {}; return (d.k or 0)-(d.d or 0) end
      rows[#rows+1]={("Kill balance   A %+d   /   B %+d"):format(net(a),net(b)),
        "Combat sightings   "..(a.seen or 0).." / "..(b.seen or 0).."    •    Open class matchups",jump(M.intelOpen,3)}
    end
    rows[#rows+1]={"Rival reminders    •    "..(db.warn and "On" or "Off").."    •    "..db.gap.."s",
      "Click to toggle. Right-click changes gap. Requires PvP alerts "..(char.pvp.alerts and "(on)." or "(off)."),function(mouse)
        if mouse=="RightButton" then db.gap=db.gap==60 and 120 or db.gap==120 and 15 or 60 else db.warn=not db.warn end
      end}
    rows[#rows+1]={"Warn for    •    "..(db.includeStars and "Pending and starred" or "Pending only"),
      "Click to change scope. Local chat only, on first combat sighting per opponent.",function() db.includeStars=not db.includeStars end}
    for guid,p in pairs(rivals) do
      local d=p.duel or {}
      others[#others+1]={M.classBadge(p.class,p.name).."    •    "..(d.where or p.zone or "?"),kd(p),function(mouse)
        local k,other="a","b"
        if mouse=="RightButton" then k,other=other,k end
        if db[other]==guid then db[other]=db[k] end
        db[k]=guid
      end,nil,d.pending or 0,p.time or 0}
    end
    table.sort(others,function(x,y) if x[5]==y[5] then return x[6]>y[6] end return x[5]>y[5] end)
    for _,r in ipairs(others) do rows[#rows+1]=r end
    return rows,"War Room    •    "..#others.." rivals    •    Pending deaths first","Choose A with left-click and B with right-click. Click a comparison slot to inspect the rival."
  end

  db.progress=db.progress or {}
  local function stops() return db.circuits[db.slot] end
  function M.saveStop(p)
    local list=stops()
    for _,s in ipairs(list) do
      if s.map==p.map and s.name==p.name and math.abs(s.x-p.x)+math.abs(s.y-p.y)<.001 then M.say("Already saved."); return end
    end
    if #list>=40 then M.say("Circuit full. Remove a stop in /mrf circuit."); return end
    if list[1] and list[1].map~=p.map then M.say("Choose a different circuit for this zone in /mrf circuit."); return end
    db.progress[db.slot]=nil
    list[#list+1]={name=p.name,map=p.map,x=p.x,y=p.y,zone=p.zone,detail=p.zone.."    •    Saved stop",layer="S"}
    M.say("Saved "..p.name.." to circuit "..db.slot..".")
    return true
  end
  local function circuit()
    local list=stops()
    local rows={}
    local function position()
      local map=R(C_Map and C_Map.GetBestMapForUnit,"player")
      local pos=map and R(C_Map.GetPlayerMapPosition,map,"player")
      if pos then return map,R(function() return pos:GetXY() end) end
    end
    local function wrapped()
      local result={}
      for _,s in ipairs(list) do result[#result+1]={r=s} end
      return result
    end
    rows[1]={"Circuit "..db.slot.."    •    "..(list[1] and list[1].zone or "Empty"),"Click to cycle three circuits. Right-click opens the atlas.",function(mouse)
      if mouse=="RightButton" then jump(M.worldOpen)() else db.slot=db.slot%3+1 end
    end}
    rows[2]={"Save current position","Add a gathering spot or landmark. Shift-click in World atlas for named locations.",function()
      local map,x,y=position()
      if not x or not y or x<0 or y<0 or x>1 or y>1 or x+y==0 then M.say("Position unavailable."); return end
      local info=R(C_Map.GetMapInfo,map)
      M.saveStop({map=map,x=x,y=y,name=("%.1f, %.1f"):format(x*100,y*100),zone=info and info.name or "Map "..map})
    end}
    if #list>0 then
      rows[3]={"Show circuit on map","Right-click to order by nearest stop from here. Requires Meter and the same zone.",function(mouse)
        if mouse=="RightButton" then
          local map,x,y=position()
          if not M.nearestStops or map~=list[1].map or not x or not y or x+y==0 then M.say("Enable Meter and visit this zone first."); return end
          db.progress[db.slot]=nil
          for i,s in ipairs(M.nearestStops(wrapped(),map,x,y)) do list[i]=s.r end
        elseif M.drawMap(wrapped()) then view.frame:Hide() end
      end}
    end
    local current=db.progress[db.slot] or 1
    if #list>0 then
      rows[4]={"Next stop    •    "..current.." / "..#list.."    •    "..list[current].name,
        "Click for directions. Right-click marks visited and advances. Last stop loops to the first.",function(mouse)
          if mouse=="RightButton" then db.progress[db.slot]=current%#list+1
          else M.navigateStop(list[current]) end
        end}
    end
    for i,p in ipairs(list) do
      rows[#rows+1]={(current==i and "|cff98d97b> |r" or "")..i.."    "..p.name,p.zone..("    •    %.1f, %.1f"):format(p.x*100,p.y*100),function(mouse)
        if mouse=="RightButton" then db.progress[db.slot]=nil; table.remove(list,i)
        elseif R(IsShiftKeyDown) then db.progress[db.slot]=nil; table.insert(list,1,table.remove(list,i))
        else M.navigateStop(p) end
      end}
    end
    return rows,"Saved circuits    •    "..#list.." / 40 stops    •    One zone per circuit","Click for directions. Shift-click to move first. Right-click a stop to remove it."
  end

  -- Aggregate all plans before allocating bags so shared ingredients count once.
  function M.deskStock(chain)
    local required,short,items={},{},{}
    local spent,owned,unknown,skipped=0,0,0,0
    local function add(id,n) required[id]=(required[id] or 0)+n end
    for spell,n in pairs(M.workshopPlans()) do
      local r=M.goals.recipes[spell]
      if chain then
        local q=M.chain(spell,n,nil,M.workshopFee())
        if q then for id,total in pairs(q.base) do add(id,total) end else skipped=skipped+1 end
      elseif r then
        for j=3,#r,2 do add(r[j],n*r[j+1]) end
      else skipped=skipped+1 end
    end
    for id,n in pairs(char.meter.shopping or {}) do required[id]=math.max(required[id] or 0,n) end
    if M.active.pack then
      for id,n in pairs(char.pack.targets) do required[id]=math.max(required[id] or 0,n) end
    end
    for id,n in pairs(required) do
      local have=R(C_Item and C_Item.GetItemCount or GetItemCount,id,false)
      local need=have and math.max(0,n-have)
      local p=M.marketPrice(id)
      if need and need>0 then short[id]=need end
      if not need or not p then unknown=unknown+1 end
      local cost=need and p and need*p
      if cost then spent=spent+cost; owned=owned+(n-need)*p end
      items[#items+1]={id=id,qty=n,need=need,have=have,cost=cost}
    end
    table.sort(items,function(a,b)
      if (a.cost or -1)==(b.cost or -1) then return a.id<b.id end
      return (a.cost or -1)>(b.cost or -1)
    end)
    return items,short,spent,owned,unknown,skipped
  end

  local function stock()
    local items,short,spent,owned,unknown,skipped=M.deskStock(db.chain)
    local rows={{"Materials    •    "..(db.chain and "Workshop base inputs" or "Direct inputs"),
      "Click to switch. "..unknown.." unknown prices or counts    •    "..skipped.." skipped plans",function() db.chain=not db.chain end},
      {"Find farms for shortages","Click for matching farms. Right-click for shopping targets.",function(mouse)
        if mouse=="RightButton" then jump(M.craftOpen,4)()
        elseif next(short) then jump(M.routesOpen,short)() else M.say("No confirmed shortages.") end
      end}}
    for _,s in ipairs(items) do
      rows[#rows+1]={item(s.id).."    •    Buy "..(s.need or "?").."    •    "..gold(s.cost),
        "Need "..s.qty.."    •    Bags "..(s.have or "?").."    •    Click to find farms for this item.",function()
          if short[s.id] then jump(M.routesOpen,{[s.id]=s.need})() else M.say("No confirmed shortage.") end
        end}
    end
    return rows,((unknown+skipped>0) and "Partial    •    " or "").."Shopping "..gold(spent).."    •    Owned inputs "..gold(owned),
      "Base mode picks recipes at market prices before counting bags. Manual targets set minimums."
  end

  function M.marginHistory(spell,n)
    local quotes=char.meter.quotes
    local fee=M.workshopFee()
    local past={}
    for i=2,#quotes do
      local q=M.chain(spell,n,quotes[i].values,fee)
      if q and q.margin then past[#past+1]=q.margin end
    end
    local count=#past
    if count<3 then return end
    table.sort(past)
    local latest=M.chain(spell,n,quotes[1].values,fee)
    if not latest or not latest.margin then return end
    local mid=(past[math.ceil(count/2)]+past[math.floor(count/2)+1])/2
    return latest.margin,mid,count
  end
  local function market()
    local rows={}
    local fee=M.workshopFee()
    for spell,n in pairs(M.workshopPlans()) do
      local current,mid,count=M.marginHistory(spell,n)
      if current and (not db.gains or (current>0 and current>mid)) then
        local delta=current-mid
        local r=M.goals.recipes[spell]
        rows[#rows+1]={r[1].." ×"..n.."    •    Margin "..gold(current).."    •    Change "..gold(delta),
          "Prior median "..gold(mid).."    •    "..count.." samples    •    Click for history",jump(M.workshopOpen,spell),nil,delta}
      end
    end
    table.sort(rows,function(a,b) return a[5]>b[5] end)
    if #rows==0 then rows[1]={"No matching history","Plan crafts and capture at least four complete Auctionator samples. Check your filter."} end
    table.insert(rows,1,{"Filter    •    "..(db.gains and "Profitable and above median" or "All priced plans"),
      "Click to switch. Right-click to capture current cached quotes.",function(mouse)
        if mouse=="RightButton" then M.capturePrices() else db.gains=not db.gains end
      end})
    local latest=char.meter.quotes[1]
    return rows,"Last capture    •    "..(latest and latest.when or "None").."    •    "..fee.."% fee",
      "Ranked by margin change at current plan quantities. Cached samples may repeat. Sales are uncertain."
  end

  local pages={today,upgrades,war,circuit,stock,market}
  local needs={[2]="plan",[3]="pvp",[5]="meter",[6]="meter"}
  local function build(v)
    local id=needs[v.tab]
    if id and not M.active[id] then
      return {{"Enable "..M.byID[id].title,"Open Modules to enable this section.",jump(M.toggle)}},"Optional module"
    end
    return pages[v.tab]()
  end
  function M.refreshCircuit()
    if view and view.tab==4 and view.frame:IsShown() then view.refresh() end
  end
  function M.deskOpen(i)
    if not view then
      view=M.sheet("FieldDesk","MRF   /   Field desk",{"Today","Upgrades","War Room","Circuits","Stock","Market"},build)
      M.btn(view.frame,276,489,101,"Character",jump(M.characterOpen))
      M.btn(view.frame,383,489,101,"Hub",jump(M.hubOpen))
      M.btn(view.frame,490,489,101,"Refresh",view.refresh)
    end
    view.open(i or 1)
  end
end)
