local _,M=...
M.file("meter",function()
  local labels={"Goal units","XP","Net gold","Items"}
  local view,selected
  function M.farms(sort)
    local need,results={},{}
    if sort==1 and M.active.goals then
      for _,g in ipairs(M.read(M.goals.collect) or {}) do
        if not g.quest and g.id and g.have and g.want and g.want>g.have then need[g.id]=g.want-g.have end
      end
    end
    for i,s in ipairs(MRFCharacter.meter.saved) do
      local stops,units,totals={},0,{}
      for _,r in pairs(s.mobs) do
        local matches={}
        for id,n in pairs(r.drops) do
          if need[id] then
            totals[id]=(totals[id] or 0)+n
            matches[#matches+1]=(M.read(C_Item and C_Item.GetItemInfo or GetItemInfo,id) or "#"..id).." ×"..n
          end
        end
        if sort~=1 or #matches>0 then stops[#stops+1]={r=r,detail=table.concat(matches,", ")} end
      end
      for id,n in pairs(totals) do units=units+math.min(n,need[id]) end
      local value=({units,s.xp,s.net/10000,s.count})[sort]
      if #stops>0 and s.elapsed>=60 and (sort==3 or value>0) then
        table.sort(stops,function(a,b)
          local x,y=a.r.at or math.huge,b.r.at or math.huge
          if x==y then return a.r.zone..a.r.id<b.r.zone..b.r.id end
          return x<y
        end)
        results[#results+1]={run=s,stops=stops,rate=value*3600/s.elapsed,index=i,value=value}
      end
    end
    table.sort(results,function(a,b)
      if a.rate==b.rate then return a.index<b.index end
      return a.rate>b.rate
    end)
    return results
  end
  local function build(v)
    local rows={}
    if selected and selected.tab~=v.tab then selected=nil end
    if selected then
      local run=selected.run
      rows[1]={"< Back to rankings",run.title.."    •    Click a coordinate to request directions. Right-click for drops.",function() selected=nil; v.page=1 end}
      for i,stop in ipairs(selected.stops) do
        local r=stop.r
        local pos=r.map and ("%.1f, %.1f"):format(r.x*100,r.y*100) or "Zone only"
        rows[#rows+1]={M.icon(132155)..i..".  "..r.name.."    •    "..r.zone.."    •    "..pos,
          stop.detail~="" and stop.detail or r.n.." kills recorded    •    Right-click for drop history",function(mouse)
          if mouse=="RightButton" then v.frame:Hide(); M.dropOpen(r.id,r.name)
          elseif not r.map or not M.active.travel or not M.route(r.map,r.x,r.y,r.name) then
            M.say(r.zone.."    •    "..pos.."    •    Directions need Guide & Travel and Shortest Path.")
          end
        end}
      end
      return rows,run.title,"First receipt per enemy type and zone, in time order. Unmapped enemies appear last."
    end
    for i,a in ipairs(M.farms(v.tab)) do
      local s=a.run
      local line=("%.2f %s/h    •    %.1f min    •    %d stops    •    %s"):format(a.rate,labels[v.tab],s.elapsed/60,#a.stops,a.stops[1].r.zone)
      rows[i]={"|cff55daff#"..i.."|r    "..s.title..(s.elapsed<300 and "    |cffffbd67Short sample|r" or ""),line,
        function() selected=a; selected.tab=v.tab; v.page=1 end}
    end
    if #rows==0 then
      rows[1]={"Record a farm in Session Meter","Save a run of at least a minute with enemies. Click to open the meter.",function() v.frame:Hide(); M.action("meter") end}
      if v.tab==1 then rows[2]={"No confirmed matches","Track missing items in Fieldbook and record their single-source drops."} end
    end
    return rows,"Saved runs ranked by "..labels[v.tab].." per active hour",v.tab==1 and "Confirmed drops capped at current need per goal. Click a run for matching enemies." or "Whole-run rates include all activities. Net gold includes spending. Click to review stops."
  end
  function M.routesOpen()
    if not view then
      view=M.sheet("Routes","MRF   /   Farm routes",{"Fieldbook","XP","Net gold","Items"},build)
      M.btn(view.frame,465,489,125,"Rank again",function() selected=nil; view.select(view.tab) end)
      if M.active.travel then M.btn(view.frame,285,489,170,"Stop MRF route",M.cancelRoute) end
    end
    selected=nil
    view.open(M.active.goals and 1 or 2)
  end
end)
