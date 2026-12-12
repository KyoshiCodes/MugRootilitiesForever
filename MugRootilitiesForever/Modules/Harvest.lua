local _,M=...
local R=M.read
M.file("home",function()
  local c=MRFCharacter
  local db,desk=c.hub,c.desk
  local function position()
    local map=R(C_Map and C_Map.GetBestMapForUnit,"player")
    local pos=map and R(C_Map.GetPlayerMapPosition,map,"player")
    if not pos then return end
    local x,y=R(function() return pos:GetXY() end)
    if not x or not y or x<0 or y<0 or x>1 or y>1 or x+y==0 then return end
    return map,x,y
  end
  function M.markNode(name)
    local map,x,y=position()
    if not map then return end
    local info=R(C_Map.GetMapInfo,map)
    local visits=1
    for i,p in ipairs(db.nodes) do
      if p.map==map and p.name==name and (p.x-x)^2+(p.y-y)^2<.003^2 then
        visits=p.visits+1; table.remove(db.nodes,i); break
      end
    end
    table.insert(db.nodes,1,{name=name,map=map,x=x,y=y,zone=info and info.name or "Map "..map,
      visits=visits,when=R(date,"%m/%d %H:%M") or "Recent"})
    if #db.nodes>100 then table.remove(db.nodes) end
    return true
  end
  local function crossed(p)
    local m,x,y=position()
    return m==p.map and (p.x-x)^2+(p.y-y)^2<.006^2
  end
  local previous
  function M.stepCircuit()
    local slot=desk.slot
    local list=desk.circuits[slot]
    local index=desk.progress[slot] or 1
    if not db.advance or #list<2 or not list[index] then return end
    if previous and crossed(previous) then return end
    previous=nil
    if not crossed(list[index]) then return end
    previous=list[index]
    local nextIndex=index%#list+1
    desk.progress[slot]=nextIndex
    M.say("Circuit "..slot.."    •    Next "..nextIndex.." / "..#list.."    •    "..list[nextIndex].name)
    if M.refreshCircuit then M.refreshCircuit() end
  end
  local watch=CreateFrame("Frame")
  local elapsed=0
  local function tick(_,dt)
    elapsed=elapsed+dt
    if elapsed>=1 then elapsed=0; M.stepCircuit() end
  end
  local function configure()
    previous=nil
    watch:SetScript("OnUpdate",db.advance and tick or nil)
    if db.record then pcall(watch.RegisterEvent,watch,"UNIT_SPELLCAST_SUCCEEDED")
    else watch:UnregisterEvent("UNIT_SPELLCAST_SUCCEEDED") end
  end
  local spells={[2575]="Mining",[2576]="Mining",[3564]="Mining",[10248]="Mining",
    [2366]="Herbalism",[2368]="Herbalism",[3570]="Herbalism",[11993]="Herbalism"}
  watch:SetScript("OnEvent",function(_,_,unit,_,spell)
    if not db.record or unit~="player" then return end
    local id=R(function() return spell end)
    if id and spells[id] then M.markNode(spells[id]) end
  end)
  if db.record or db.advance then configure() end

  function M.circuitTag()
    local slot=desk.slot
    local list=desk.circuits[slot]
    if not db.tag or #list==0 then return end
    local parts={slot,list[1].map}
    for _,p in ipairs(list) do parts[#parts+1]=("%.4f,%.4f"):format(p.x,p.y) end
    return {key=table.concat(parts,"/"),name="Circuit "..slot.."    •    "..list[1].zone.."    •    "..#list.." stops"}
  end
  function M.routeReturns()
    local groups={}
    local prices={}
    for _,s in ipairs(c.meter.saved) do
      local t=s.circuit
      if t and s.elapsed>0 then
        local g=groups[t.key] or {name=t.name,seconds=0,net=0,loot=0,missing=0,n=0,latest=s}
        groups[t.key]=g
        g.n=g.n+1; g.seconds=g.seconds+s.elapsed; g.net=g.net+s.net
        for _,item in pairs(s.items or {}) do
          if item.id and prices[item.id]==nil then prices[item.id]=M.marketPrice(item.id) or false end
          local p=prices[item.id]
          if p then g.loot=g.loot+item.n*p else g.missing=g.missing+item.n end
        end
      end
    end
    return groups
  end
  local function state(v) return v and "On" or "Off" end
  function M.harvestRows(v,go)
    local rows={}
    if v.tab==7 then
      for _,g in pairs(M.routeReturns()) do
        local factor=3600/g.seconds/10000
        rows[#rows+1]={g.name.."    •    "..g.n.." runs",
          ("Net %+.2fg/h    •    Loot estimate %.2fg/h    •    %d unpriced"):format(g.net*factor,g.loot*factor,g.missing),
          go(M.inspectRun,g.latest),("Latest run   %s\n%.1f active minutes across tagged sessions. Loot uses current Auctionator quotes."):format(g.latest.title,g.seconds/60),g.net*factor}
      end
      table.sort(rows,function(a,b) return a[5]>b[5] end)
      table.insert(rows,1,{"Tag new Meter runs    •    "..state(db.tag).."    •    Circuit "..desk.slot,
        "Click to toggle. Start a fresh run on a saved circuit. Right-click for Meter.",function(mouse)
          if mouse=="RightButton" then go(M.action,"meter")() else db.tag=not db.tag end
        end})
      return rows,"Circuit returns    •    Sorted by actual net gold per active hour","Click to inspect latest run. Loot estimates may overlap net proceeds. Tags do not verify the path."
    end
    rows[1]={"Save gathering spot","Record your current position. Right-click to open the active circuit.",function(mouse)
      if mouse=="RightButton" then go(M.deskOpen,4)()
      elseif not M.markNode("Manual spot") then M.say("Position unavailable.") end
    end}
    rows[2]={"Gathering cast history    •    "..state(db.record),"Click to record recognized mining and herb casts. Player positions only. No loot guarantee.",function()
      db.record=not db.record; configure()
    end}
    rows[3]={"Automatic advancement    •    "..state(db.advance).."    •    Circuit "..desk.slot,
      "Advance near a stop on the same map. Requires two stops. Does not move your character.",function()
        db.advance=not db.advance; configure()
      end}
    for i,p in ipairs(db.nodes) do
      rows[#rows+1]={p.name.."    •    "..p.zone..("   %.1f, %.1f"):format(p.x*100,p.y*100),
        p.when.."    •    "..p.visits.." observations    •    Click to save to circuit "..desk.slot,function(mouse)
          if mouse=="RightButton" then
            for j,node in ipairs(db.nodes) do if node==p then table.remove(db.nodes,j); break end end
          else M.saveStop(p) end
        end}
    end
    return rows,"Gathering history    •    "..#db.nodes.." / 100 locations","Right-click a spot to remove. Refresh after gathering. Proximity uses map scale and ignores terrain."
  end
end)
