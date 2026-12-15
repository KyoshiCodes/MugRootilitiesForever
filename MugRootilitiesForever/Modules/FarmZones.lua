local _,M=...
local R=M.read
M.file("meter",function()
  local view,zoneName,material,returnTab,mapped,faction,repZone
  local evidenceFields={"mobs","items"}

  local function itemLabel(id)
    local name,_,_,_,_,_,_,_,_,icon=R(C_Item and C_Item.GetItemInfo or GetItemInfo,id)
    return M.icon(icon)..(name or ("Item #"..id))
  end

  local function observedZone(run)
    if run.mixedZones then return end
    local zone=run.recordedZone
    if zone=="" or zone=="Unknown area" then zone=nil end
    for _,field in ipairs(evidenceFields) do
      for _,entry in pairs(run[field] or {}) do
        local area=entry.zone
        if type(area)=="string" and area~="" and area~="Unknown area" then
          if zone and zone~=area then return end
          zone=area
        end
      end
    end
    return zone
  end

  function M.savedRunZones(run)
    if run.zoneBreakdown then return run.zoneBreakdown.areas end
    local zone=observedZone(run)
    return zone and {[zone]=run} or {}
  end

  function M.farmZoneStats(itemID)
    local groups,list,excluded={},{},0
    local function add(run,zone,bucket,split)
      if not zone or type(bucket.elapsed)~="number" or bucket.elapsed<60
        or type(bucket.xp)~="number" or type(bucket.net)~="number" then return false end
      local group=groups[zone]
      if not group then
        group={name=zone,runs={},segments={},seconds=0,xp=0,net=0,quantity=0,legacy=0}
        groups[zone]=group
        list[#list+1]=group
      end
      group.seconds=group.seconds+bucket.elapsed
      group.xp=group.xp+bucket.xp
      group.net=group.net+bucket.net
      group.runs[#group.runs+1]=run
      group.segments[run]=bucket
      if not split and not run.recordedZone then group.legacy=group.legacy+1 end
      if itemID then
        local previous=split and split.previous and split.previous.items
        for key,item in pairs(run.items or {}) do
          if item.id==itemID and (not split or item.zone==zone) then
            group.quantity=group.quantity+math.max(0,item.n-(previous and previous[key] or 0))
          end
        end
      end
      return true
    end

    for _,run in ipairs(MRFCharacter.meter.saved) do
      local split=run.zoneBreakdown
      local included=false
      for zone,bucket in pairs(M.savedRunZones(run)) do
        if add(run,zone,bucket,split) then included=true end
      end
      if not included then excluded=excluded+1 end
    end
    for _,group in ipairs(list) do
      local hours=group.seconds/3600
      group.xpRate=group.xp/hours
      group.goldRate=group.net/10000/hours
      group.itemRate=group.quantity/hours
    end
    return list,groups,excluded
  end

  local function bagNeeds()
    if M.active.pack then return M.packShortages() end
    local needs={}
    if M.active.goals then
      for _,goal in ipairs(R(M.goals.collect) or {}) do
        if not goal.quest and goal.id and goal.want and goal.have and goal.want>goal.have then
          needs[goal.id]=goal.want-goal.have
        end
      end
    end
    return needs
  end

  local function mappedStops(group,itemID)
    local stops,seen={},{}
    for _,run in ipairs(group.runs) do
      for _,mob in pairs(run.mobs or {}) do
        if mob.zone==group.name and mob.map and mob.x and mob.y and (not itemID or (mob.drops or {})[itemID]) then
          local key=mob.map.."/"..mob.id
          if not seen[key] then
            seen[key]=true
            stops[#stops+1]={r={map=mob.map,x=mob.x,y=mob.y,name=mob.name or ("NPC #"..mob.id),zone=group.name,
              layer="F",detail=itemID and "Recorded source of this material" or "Recorded farm enemy"}}
          end
        end
      end
    end
    return stops
  end

  local function sample(group)
    return ("%d %s    •    %.1f min"):format(#group.runs,#group.runs==1 and "run" or "runs",group.seconds/60)
  end

  local function detail(group,itemID)
    if not group then return {{"Choose a zone","Open Leveling, Gold or Materials to compare your saved runs."}},"Zone detail" end
    mapped=mappedStops(group,itemID)
    local rows={{"Rankings","Return to the previous comparison.",function() view.select(returnTab or 1) end}}
    if itemID then
      rows[#rows+1]={itemLabel(itemID),("%.1f/h    •    %d items recorded"):format(group.itemRate,group.quantity)}
    end
    rows[#rows+1]={("%.0f XP/h    •    %.2fg net/h"):format(group.xpRate,group.goldRate),
      sample(group)..("    •    %d older runs with inferred zones"):format(group.legacy)}
    if #mapped>0 then
      rows[#rows+1]={#mapped.." mapped enemy locations","Use Map stops to review observed locations or click to open the map.",
        function() if M.drawMap(mapped) then view.frame:Hide() end end}
    end
    for _,run in ipairs(group.runs) do
      local piece=group.segments[run]
      rows[#rows+1]={run.title,("%.1f min here    •    %d XP    •    %.2fg net"):format(piece.elapsed/60,piece.xp,piece.net/10000),
        function() view.frame:Hide(); M.inspectRun(run) end}
    end
    return rows,group.name,"Open a session to see its individual receipts, enemies and totals."
  end

  function M.farmReputationStats(selectedFaction)
    local groups,names={},{}
    for _,run in ipairs(MRFCharacter.meter.saved) do
      local split=run.zoneBreakdown
      for zone,bucket in pairs(split and split.areas or {}) do
        if (bucket.repElapsed or 0)>=60 then
          for name in pairs(bucket.factions or {}) do names[name]=true end
          if selectedFaction then
            local group=groups[zone]
            if not group then
              group={zone=zone,seconds=0,net=0,runs={}}
              groups[zone]=group
            end
            local change=bucket.factions and bucket.factions[selectedFaction]
            group.observed=group.observed or change~=nil
            group.seconds=group.seconds+bucket.repElapsed
            group.net=group.net+(change or 0)
            group.runs[#group.runs+1]={run=run,elapsed=bucket.repElapsed,net=change or 0}
          end
        end
      end
    end
    return groups,names
  end

  local function reputationRows(v)
    local groups,names=M.farmReputationStats(faction)
    local footer="Rates use at least one minute of measured time per run and zone."
    local rows={}
    if not faction then
      for name in pairs(names) do
        rows[#rows+1]={M.icon(134328)..name,"Click for saved zones. Right-click to pin live pace.",function(mouse)
          if mouse=="RightButton" then view.frame:Hide(); M.farmPaceOpen(nil,name)
          else faction,repZone=name,nil; v.select(5) end
        end}
      end
      table.sort(rows,function(a,b) return a[1]<b[1] end)
      if #rows==0 then
        rows[1]={"No zone reputation samples","Record and save a run with a faction gain or loss in a measured zone."}
      end
      return rows,"Reputation by faction",footer
    end

    local selected=repZone and groups[repZone]
    if selected and selected.observed then
      rows[1]={"Back to zone rankings",faction,function() repZone=nil; v.select(5) end}
      for _,entry in ipairs(selected.runs) do
        rows[#rows+1]={entry.run.title,("%+d reputation    •    %.1f min measured"):format(entry.net,entry.elapsed/60),
          function() view.frame:Hide(); M.inspectRun(entry.run) end}
      end
      return rows,selected.zone.."    •    "..faction,"Click a run to review its full session."
    end
    repZone=nil
    rows[1]={M.icon(134328)..faction,"Click to choose another faction.",function() faction=nil; v.select(5) end}
    local ranking={}
    for _,group in pairs(groups) do
      if group.observed then
        group.rate=group.net*3600/group.seconds
        ranking[#ranking+1]=group
      end
    end
    table.sort(ranking,function(a,b)
      if a.rate==b.rate then return a.zone<b.zone end
      return a.rate>b.rate
    end)
    for _,group in ipairs(ranking) do
      rows[#rows+1]={group.zone,("%+.0f rep/h    •    %+d net    •    %s"):format(group.rate,group.net,
        sample(group)),function() repZone=group.zone; v.select(5) end}
    end
    if #ranking==0 then rows[2]={"No eligible zones","Save another measured run for this faction."} end
    return rows,"Saved reputation by zone","Ranked zones include measured runs with no change for this faction."
  end

  local function build(v)
    if v.tab==5 then
      v.map:Hide()
      v.bags:Hide()
      return reputationRows(v)
    end
    mapped={}
    local usesMaterial=v.tab==3 or v.tab==4 and returnTab==3
    local selectedItem=usesMaterial and material or nil
    local rows={}
    if v.tab==3 and not material then
      for id,need in pairs(bagNeeds()) do
        rows[#rows+1]={itemLabel(id),"Need "..need.." in bags",function() material=id; v.select(3) end,nil,id}
      end
      table.sort(rows,function(a,b) if a[1]==b[1] then return a[5]<b[5] end return a[1]<b[1] end)
      if #rows==0 then rows[1]={"No confirmed material shortages","Set a Bag Desk goal or open a material from Supply Run."} end
      v.map:SetShown(false)
      v.bags:SetShown(not not M.active.pack)
      return rows,"Choose a material","Ranks use personal loot receipts from saved runs, including runs with no receipts for this item."
    end

    local list,groups,excluded=M.farmZoneStats(selectedItem)
    v.map:SetShown(v.tab==4)
    v.bags:SetShown(v.tab==3 and not not M.active.pack)
    if v.tab==4 then
      local detailRows,top,footer=detail(zoneName and groups[zoneName],selectedItem)
      v.map:SetEnabled(#mapped>0)
      return detailRows,top,footer
    end

    local metric=({"xpRate","goldRate","itemRate"})[v.tab]
    table.sort(list,function(a,b)
      if a[metric]==b[metric] then return a.name<b.name end
      return a[metric]>b[metric]
    end)
    local need
    if material and v.tab==3 then
      rows[1]={itemLabel(material),"Click to choose a different material.",function() material=nil; v.select(3) end}
      need=bagNeeds()[material]
    end
    for _,g in ipairs(list) do
      if not selectedItem or g.quantity>0 then
        local rate=({"%.0f XP/h","%.2fg net/h","%.1f items/h"})[v.tab]:format(g[metric])
        if need and g.itemRate>0 then rate=rate..("    •    ~%d min for %d"):format(math.ceil(60*need/g.itemRate),need) end
        rows[#rows+1]={g.name,rate.."    •    "..sample(g),function()
          zoneName,returnTab=g.name,v.tab
          v.select(4)
        end,g.legacy>0 and (g.legacy.." older runs use recorded loot and enemy locations to infer the zone.")}
      end
    end
    if #rows==(selectedItem and 1 or 0) then
      rows[#rows+1]={"No qualifying runs","Record at least one minute of active time in a zone.",function()
        view.frame:Hide(); M.action("meter")
      end}
    end
    local top=selectedItem and "Material yields by zone" or v.tab==1 and "Leveling by zone" or "Net gold by zone"
    return rows,top.."    •    "..excluded.." runs excluded","Each zone needs at least a minute per run. Unassigned time and older mixed-zone runs stay out."
  end

  function M.farmZonesOpen(itemID,tab,pinnedFaction)
    material=type(itemID)=="number" and itemID>0 and itemID or nil
    zoneName,returnTab,faction,repZone=nil,nil,pinnedFaction,nil
    if not view then
      view=M.sheet("FarmZones","Farm zones",{"Leveling","Gold","Materials","Zone detail","Reputation"},build)
      M.btn(view.frame,276,489,102,"Session Meter",function() view.frame:Hide(); M.action("meter") end)
      view.map=M.btn(view.frame,382,489,102,"Map stops",function() if M.drawMap(mapped) then view.frame:Hide() end end)
      view.bags=M.btn(view.frame,488,489,102,"Bag Desk",function() view.frame:Hide(); M.packOpen(4) end)
    end
    view.open(tab or (material and 3 or 1))
  end
end)
