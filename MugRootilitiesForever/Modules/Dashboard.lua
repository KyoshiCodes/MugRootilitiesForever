local _,M=...
local R=M.read
M.file("alerts",function()
  local db=MRFCharacter.hudAlerts or {bags=3,repair=25,ammo=200,pressure=1,marked=true,effects=true,quiet=true}
  MRFCharacter.hudAlerts=db
  local strip=M.strip("MRFSupplyWarning",db,350,32,0,194)
  local label=M.flat(strip,9,9,332,"GameFontNormal")
  local snooze,preview=0,0
  function M.supplyWarnings()
    local lines={}
    local free,low=R(M.supplies)
    if db.bags>=0 and C_Container and C_Container.GetContainerNumFreeSlots and free and free<=db.bags then lines[#lines+1]=free.." slots free" end
    if low and low<=db.repair then lines[#lines+1]="Repair "..low.."%" end
    if M.active.hunter and M.hunter.ammo and db.ammo>=0 then
      local id,n,wrong=R(M.hunter.ammo.slot)
      if wrong or (not id and R(M.hunter.ammo.kind)) then lines[#lines+1]="Check ammo"
      elseif n and n<=db.ammo then lines[#lines+1]=n.." ammo" end
    end
    return table.concat(lines,"   •   ")
  end
  local function update()
    local now=GetTime()
    if preview>now then label:SetText(M.icon(M.logo).."Preview    •    Shift-drag to move"); strip:Show(); return end
    if not db.on or snooze>now or (db.quiet and R(InCombatLockdown)) then strip:Hide(); return end
    local line=M.supplyWarnings()
    label:SetText(M.icon(M.logo)..line); strip:SetShown(line~="")
  end
  strip:SetScript("OnMouseUp",function(_,mouse)
    if mouse=="RightButton" then snooze=GetTime()+600; preview=0; update() end
  end)
  local view
  local function build(v)
    local rows={}
    local function toggle(t,k,title,desc)
      rows[#rows+1]={title..(t[k] and "    |cff9ad873On|r" or "    Off"),desc,function()
        t[k]=not t[k]
        if k=="on" then snooze=0; preview=0 end
        if v.tab==2 then M.refreshPvP() else update() end
      end}
    end
    local function cycle(k,title,values,unit)
      local n=db[k]
      rows[#rows+1]={title.."    |cff55daff"..(n<0 and "Off" or n..unit).."|r",
        "Left-click to increase, right-click to decrease. Values wrap.",function(mouse)
        for i,a in ipairs(values) do
          if a==n then db[k]=values[(i-1+(mouse=="RightButton" and -1 or 1))%#values+1]; break end
        end
        if v.tab==2 then M.refreshPvP() else update() end
      end}
    end
    if v.tab==1 then
      toggle(db,"on","Supply strip","Only appears when a threshold is reached. Right-click the strip to snooze for 10 min.")
      cycle("bags","General bag slots at or below",{-1,0,1,2,3,5,10},"")
      cycle("repair","Lowest durability at or below",{-1,0,10,15,25,35,50},"%")
      if M.active.hunter then cycle("ammo","Equipped ammunition at or below",{-1,0,50,100,200,400,800},"") end
      toggle(db,"quiet","Hide supplies in combat","PvP warnings remain independent.")
      rows[#rows+1]={"Preview for 15 seconds","Shift-drag the preview to place it. Closes this panel.",function()
        preview=GetTime()+15; v.frame:Hide(); update()
      end}
      rows[#rows+1]={snooze>GetTime() and "End snooze" or "Reset position",snooze>GetTime() and "Resume normal checks." or "Return the strip to its original position.",function()
        if snooze>GetTime() then snooze=0 else db.x,db.y=nil,nil; M.drag(strip,db,0,194) end
        update()
      end}
    elseif M.active.pvp then
      toggle(MRFCharacter.pvp,"alerts","PvP Watch","Enables targeting samples and the PvP warning strip.")
      cycle("pressure","Visible opponents targeting you",{1,2,3,4,5},"+")
      toggle(db,"marked","Nemesis priority","A marked opponent targeting you can bypass the count threshold.")
      toggle(db,"effects","Harmful effect warning","Show harmful effects during PvP even below the count threshold.")
    else rows[1]={"PvP Watch disabled","Enable PvP Watch in Modules and reload."} end
    return rows,"Character settings    •    "..(v.tab==1 and "Supplies" or "PvP Watch"),"Shift-drag each strip to move it. Use Appearance to change the MRF theme."
  end
  M.actions.alerts=function()
    view=view or M.sheet("Alerts","MRF   /   HUD alerts",{"Supplies","PvP"},build)
    view.open()
  end
  C_Timer.NewTicker(2,function() if db.on or preview>0 or strip:IsShown() then update(); if preview<=GetTime() then preview=0 end end end)
end)

M.file("home",function()
  local pins=MRFCharacter.favorites or {}
  MRFCharacter.favorites=pins
  local view
  local function build(v)
    local rows={}
    local name,id=UnitClass("player")
    local top=M.classBadge(id,name).."    •    Level "..(R(UnitLevel,"player") or "?").."    •    "..(R(GetZoneText) or "")
    local function tool(k,key,title,note,open)
      if not M.active[k] or (v.tab==2 and not pins[key]) then return end
      local m=M.byID[k]
      rows[#rows+1]={M.icon(m.icon)..(pins[key] and "|cffffd166* |r" or "")..(title or m.title),note or m.description,function(mouse)
        if mouse=="RightButton" then pins[key]=not pins[key] or nil; return end
        v.frame:Hide()
        if open then open() else M.action(k) end
      end}
    end
    if v.tab==1 then
      local free,low=R(M.supplies)
      local xp,cap=R(UnitXP,"player"),R(UnitXPMax,"player")
      if xp and cap and cap>0 then top=top..("    •    %.1f%% XP"):format(xp*100/cap) end
      local q=R(M.questFocus)
      tool("quests","quests",q and q.title or "Quest Desk",q and q.next or R(M.questStats))
      tool("plan","plan",nil,(free or "?").." slots free    •    Gear "..(low or "?").."%    •    "..(M.levelPath and M.levelPath.title or "Review talents"))
      if M.active.meter then
        local s=MRFCharacter.meter
        tool("meter","meter",nil,s.pending and (s.pending.title.."    •    "..s.pending.kills.." kills    •    "..s.pending.count.." items") or #s.saved.." saved runs")
        tool("meter","routes","Farm routes","Rank saved runs by missing goals, XP, gold or items.",M.routesOpen)
      end
      if M.active.pvp then
        local p=MRFCharacter.pvp
        local n=0
        for _,r in pairs(p.rivals) do if r.star then n=n+1 end end
        tool("pvp","pvp",nil,n.." marked    •    "..((p.bg.fights or 0)+(p.world.fights or 0)).." encounters    •    Alerts "..(p.alerts and "on" or "off"))
      end
      local line=R(M.supplyWarnings)
      tool("alerts","alerts",nil,(MRFCharacter.hudAlerts and MRFCharacter.hudAlerts.on and "Strip on" or "Strip off").."    •    "..(line and line~="" and line or "No warnings"))
      tool("travel","travel",nil,R(M.guide))
    else
      if M.levelPath then tool("plan","builds","Leveling builds",M.levelPath.title,M.buildOpen) end
      tool("plan","tree","Talent tree","View live ranks and plan targets.",M.showTree)
      tool("plan","gear","Bag upgrades","Compare alternatives against worn gear.",M.gearOpen)
      tool("meter","routes","Farm routes","Review saved farm stops.",M.routesOpen)
      tool("meter","drops","Drop explorer","Inspect drops for your current target.",M.dropOpen)
      tool("pvp","rival","Nemesis profile","Select a hostile player first.",M.rivalOpen)
      for _,m in ipairs(M.list) do if m.id~="home" and m.action then tool(m.id,m.id) end end
    end
    if #rows==0 then rows[1]={"No tools here yet","Click for all active tools. Right-click any tool to pin it.",function() v.select(3) end} end
    return rows,top,"Click to open. Right-click to pin or unpin for this character. Modules controls availability."
  end
  M.actions.home=function()
    if not view then
      view=M.sheet("Home","MRF   /   Dashboard",{"Overview","Favorites","All tools"},build)
      M.btn(view.frame,465,489,125,"Refresh",view.refresh)
      local elapsed=0
      view.frame:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=3 then
          elapsed=0
          if view.tab==1 then view.refresh() end
        end
      end)
      if M.levelPath then M.btn(view.frame,280,489,175,"Leveling builds",function() view.frame:Hide(); M.buildOpen() end) end
    end
    view.open(1)
  end
end)
