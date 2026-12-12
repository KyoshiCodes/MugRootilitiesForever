local _,M=...
local R=M.read
local view,chosen,mode=nil,nil,1
local modes={"All","World","BG / arena"}
local keys={"all","world","bg"}
local function pvp() return M.active.pvp and MRFCharacter.pvp or nil end

-- Record first observation, including milestones already reached on upgrade.
local feats={
  {"level","Getting started",10,132333},{"level","Halfway to sixty",30,132333},{"level","Veteran",60,132333},
  {"items","100 items in a saved run",100,133633},{"kills","50 group kills in a saved run",50,132155},
  {"gold","10 net gold in a saved run",10,133784},{"xp","10,000 XP in a saved run",10000,134939},
  {"blows","First personal PvP final blow",1,132090},{"blows","25 personal PvP final blows",25,132090},
  {"best","Five kills without a death",5,132347},{"revenge","First revenge",1,132336},
}
local function values(level)
  local v={level=level or R(UnitLevel,"player") or 0}
  if M.active.meter then
    for _,s in ipairs(MRFCharacter.meter.saved) do
      for _,key in ipairs({"count","xp","net","kills"}) do v[key]=math.max(v[key] or 0,s[key] or 0) end
    end
    v.items=v.count or 0; v.gold=math.floor((v.net or 0)/10000)
    v.kills=v.kills or 0; v.xp=v.xp or 0
  end
  local stats=pvp() and pvp().stats
  if stats then v.blows=stats.all.k or 0; v.best=stats.best; v.revenge=stats.revenge or 0 end
  return v
end
function M.checkFeats(level,silent)
  local saved=MRFCharacter.milestones
  if not saved then return end
  local v=values(level)
  for _,f in ipairs(feats) do
    local id=f[1]..f[3]
    if not saved[id] and (v[f[1]] or 0)>=f[3] then
      saved[id]=R(date,"%Y-%m-%d") or "Recorded"
      if not silent and MRFCharacter.featAlerts~=false then M.say(M.icon(f[4]).."Milestone earned    •    "..f[2]) end
    end
  end
  if view and view.frame:IsShown() then view.refresh() end
end
function M.initFeats()
  MRFCharacter.milestones=MRFCharacter.milestones or {}
  M.checkFeats(nil,true)
  local f=CreateFrame("Frame")
  f:RegisterEvent("PLAYER_LEVEL_UP"); f:RegisterEvent("PLAYER_LOGIN")
  f:SetScript("OnEvent",function(_,ev,level) M.checkFeats(ev=="PLAYER_LEVEL_UP" and level or nil) end)
end

-- A 5% cell is specific to both the map and the game mode.
function M.pvpCells(events,scope)
  local cells,index,unknown,peak={},{},0,1
  for _,e in ipairs(events) do
    if scope=="all" or e.mode==scope then
      if e.map and e.x and e.y then
        local x,y=math.min(19,math.floor(e.x*20)),math.min(19,math.floor(e.y*20))
        local id=table.concat({e.mode,e.map,x,y},"/")
        local c=index[id]
        if not c then
          c={id=id,map=e.map,x=(x+.5)/20,y=(y+.5)/20,zone=e.zone,pvp=true,k=0,d=0,events={}}
          index[id]=c; cells[#cells+1]=c
        end
        c[e.kind]=c[e.kind]+1
        c.events[#c.events+1]=e
        peak=math.max(peak,c.d)
      else unknown=unknown+1 end
    end
  end
  table.sort(cells,function(a,b)
    if a.d~=b.d then return a.d>b.d end
    if a.k~=b.k then return a.k>b.k end
    return a.id<b.id
  end)
  for _,c in ipairs(cells) do
    c.heat,c.peak=c.d,peak
    c.name=("%s    %.1f, %.1f"):format(c.zone,c.x*100,c.y*100)
    c.detail=("%d kills    •    %d deaths    •    %s"):format(c.k,c.d,c.events[1].mode=="bg" and "BG / arena" or "World")
  end
  return cells,unknown
end
local function inspect(cell)
  chosen=cell
  view.open(4)
end
function M.rivalMap(cells,selected,owner)
  local stops={}
  for _,c in ipairs(cells) do
    if c.map==selected.map and c.events[1].mode==selected.events[1].mode then
      c.open=function()
        if R(InCombatLockdown) then return end
        if HideUIPanel then HideUIPanel(WorldMapFrame) end
        M.openCell(c)
      end
      if c==selected then table.insert(stops,1,{r=c}) else stops[#stops+1]={r=c} end
    end
  end
  if M.drawMap(stops) then owner:Hide() end
end
function M.openCell(cell)
  if not view then M.intelOpen() end
  inspect(cell)
end
local function build(v)
  local rows,top,foot={},"",""
  local db=pvp()
  local tab=db and v.tab or 5
  v.scope:SetShown(tab==1 or tab==3)
  v.scope:SetText(modes[mode].."   >")
  v.stats:SetShown(not not db and tab~=5)
  v.notify:SetShown(tab==5)
  v.notify:SetText(MRFCharacter.featAlerts==false and "Unlock alerts off" or "Unlock alerts on")
  if tab==1 then
    local cells,unknown=M.pvpCells(db.stats.recent,keys[mode])
    top=modes[mode].."    •    "..#cells.." cells    •    "..unknown.." without coordinates    •    Last 60 results"
    foot="Click for results. Right-click for map pins. Redder cells have more recorded deaths."
    for _,c in ipairs(cells) do
      rows[#rows+1]={(c.d>0 and "|cffff916e" or "|cff9ad873")..c.name.."|r",c.detail,function(mouse)
        if mouse=="RightButton" then M.rivalMap(cells,c,v.frame) else inspect(c) end
      end}
    end
    if #rows==0 then rows[1]={"No mapped results","New kills and attributed deaths need visible map coordinates. Earlier records stay in Statistics."} end
  elseif tab==2 then
    top="Revenge    •    "..(db.stats.revenge or 0).." returns across all modes"
    foot="The first personal kill after one or more deaths to the same rival closes that streak."
    for _,p in pairs(db.rivals) do
      local d=p.duel
      if d and (d.pending or d.revenge) then
        local n=d.pending or 0
        rows[#rows+1]={M.classBadge(p.class,p.name).."    •    "..(n>0 and n.." unanswered" or "Settled"),
          (d.revenge or 0).." returns    •    "..(d.k or 0).." kills / "..(d.d or 0).." deaths    •    "..(d.where or "?"),
          function() v.frame:Hide(); M.rivalOpen(p) end,nil,n}
      end
    end
    table.sort(rows,function(a,b) return a[5]>b[5] end)
    if #rows==0 then rows[1]={"No revenge records","Tracking begins with a confirmed player death in 0.12.0."} end
  elseif tab==3 then
    top=modes[mode].."    •    Opposing classes by deaths minus kills"
    foot="Kill share uses personal final blows and attributed deaths. Group encounters are included."
    for name,t in pairs(db.stats[keys[mode]].class or {}) do
      local k,d=t.k or 0,t.d or 0
      rows[#rows+1]={name=="Unknown" and name or M.classBadge(name,name),
        ("%d kills / %d deaths    •    %.0f%% kill share    •    %s"):format(k,d,100*k/(k+d),k+d<5 and "Small sample" or "All observed results"),nil,nil,d-k}
    end
    table.sort(rows,function(a,b) return a[5]>b[5] end)
    if #rows==0 then rows[1]={"No matchups","Record a personal kill or an attributed death first."} end
  elseif tab==4 then
    top=chosen and chosen.name or "Select a hotspot"
    foot="Your position at the time of each result. Click for the full record."
    if chosen then
      for _,e in ipairs(chosen.events) do
        rows[#rows+1]={(e.kind=="k" and "Kill" or "Death").."    •    "..M.classBadge(e.class,e.name),e.when.."    •    "..e.pos,
          function() v.frame:Hide(); M.statsOpen(2,e) end}
      end
    else rows[1]={"No cell selected","Choose a row on Hotspots."} end
  else
    local current,earned=values(),0
    for _,f in ipairs(feats) do
      local stamp=MRFCharacter.milestones[f[1]..f[3]]
      local n=current[f[1]]
      if stamp then earned=earned+1 end
      local bars=math.min(10,math.floor(10*(n or 0)/f[3]))
      local progress="|cff9ad873"..string.rep("I",bars).."|r|cff666666"..string.rep("I",10-bars).."|r   "
      rows[#rows+1]={M.icon(f[4])..f[2],stamp and "|cff9ad873Earned|r    •    First observed "..stamp or n and progress..n.." / "..f[3] or "Tracking module disabled"}
    end
    top=earned.." / "..#feats.." personal milestones"
    foot="Local MRF records. Saved run bests count. Earned milestones persist after a run is removed."
  end
  return rows,top,foot
end
function M.intelOpen(tab)
  if not view then
    view=M.sheet("Intel","MRF   /   "..(pvp() and "Battlefield intelligence" or "Personal milestones"),
      pvp() and {"Hotspots","Revenge","Matchups","Cell results","Milestones"} or {"Milestones"},build)
    view.notify=M.btn(view.frame,324,489,168,"",function() MRFCharacter.featAlerts=MRFCharacter.featAlerts==false; view.refresh() end)
    view.scope=M.btn(view.frame,274,489,119,"All",function() mode=mode%3+1; chosen=nil; view.select(view.tab) end)
    view.stats=M.btn(view.frame,403,489,96,"Statistics",function() view.frame:Hide(); M.statsOpen() end)
    M.btn(view.frame,505,489,88,"Refresh",function() M.checkFeats() end)
  end
  chosen=nil; mode=1
  view.open(pvp() and (tab or 1) or 1)
end
