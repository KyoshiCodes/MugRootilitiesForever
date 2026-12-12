local _,M=...
M.file("meter",function()
  local labels={"Goal units","XP","Net gold","Items","Auction"}
  local view,selected,shopping
  function M.farms(sort,requested)
    local need,results,prices={},{},{}
    local api=Auctionator and Auctionator.API and Auctionator.API.v1
    if sort==1 and requested then
      for id,n in pairs(requested) do if n>0 then need[id]=n end end
    elseif sort==1 and M.active.goals then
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
      local pricesFound,market,details,quotes=0,0,{},{}
      for id,n in pairs(totals) do
        local title=M.read(C_Item and C_Item.GetItemInfo or GetItemInfo,id) or "#"..id
        details[#details+1]=("%s    •    %d needed    •    ~%.1f min"):format(title,need[id],need[id]*s.elapsed/(60*n))
      end
      if sort==5 and api then
        for _,item in pairs(s.items) do
          local id=item.id
          if prices[id]==nil then prices[id]=M.read(api.GetAuctionPriceByItemID,"MRF",id) or 0 end
          if prices[id]>0 then
            quotes[id]=(quotes[id] or 0)+item.n
            market=market+item.n*prices[id]; pricesFound=pricesFound+item.n
          end
        end
        for id,n in pairs(quotes) do
          local title=M.read(C_Item and C_Item.GetItemInfo or GetItemInfo,id) or "#"..id
          quotes[id]=("%.2fg    %s ×%d"):format(n*prices[id]/10000,title,n)
        end
        details[1]=("%.2f gold estimated    •    %d/%d units priced"):format(market/10000,pricesFound,s.count)
      end
      table.sort(details)
      local value=({units,s.xp,s.net/10000,s.count,market/10000})[sort]
      if #stops>0 and s.elapsed>=60 and (sort==3 or value>0) then
        table.sort(stops,function(a,b)
          local x,y=a.r.at or math.huge,b.r.at or math.huge
          if x==y then return a.r.zone..a.r.id<b.r.zone..b.r.id end
          return x<y
        end)
        results[#results+1]={run=s,stops=stops,rate=value*3600/s.elapsed,index=i,value=value,details=details,quotes=quotes}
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
    v.economy:SetShown(not selected and v.tab==5); v.map:SetShown(selected~=nil); v.order:SetShown(selected~=nil)
    v.rank:SetShown(not selected)
    if v.stop then v.stop:SetShown(not selected and v.tab~=5) end
    if selected then
      v.order:SetText(selected.sorted and "Recorded order" or "Nearest first")
      local run=selected.run
      rows[1]={"< Back to rankings",run.title.."    •    Click a coordinate to request directions. Right-click for drops.",function() selected=nil; v.page=1 end}
      local values={}
      for _,text in pairs(selected.quotes) do values[#values+1]=text end
      table.sort(values)
      if #values>12 then values[13]="More items included in total" end
      local breakdown=#values>0 and table.concat(values,"\n",1,math.min(#values,13)) or nil
      for _,line in ipairs(selected.details) do
        rows[#rows+1]={line,v.tab==1 and "Based on uncapped receipts per active minute. Estimates vary with luck." or "Hover for Auctionator prices. Excludes unknown prices and fees.",nil,breakdown}
      end
      for i,stop in ipairs(selected.stops) do
        local r=stop.r
        local pos=r.map and ("%.1f, %.1f"):format(r.x*100,r.y*100) or "Zone only"
        rows[#rows+1]={M.icon(132155)..i..".  "..r.name.."    •    "..r.zone.."    •    "..pos,
          stop.detail~="" and stop.detail or r.n.." kills recorded    •    Right-click for drop history",function(mouse)
          if mouse=="RightButton" then v.frame:Hide(); M.dropOpen(r.id,r.name)
          else M.navigateStop(r) end
        end}
      end
      return rows,run.title,selected.sorted and "Approximate nearest stops on each map. Terrain and obstacles are excluded." or "First mapped receipts in time order. Map shows up to 40 stops per zone."
    end
    for i,a in ipairs(M.farms(v.tab,shopping)) do
      local s=a.run
      local line=("%.2f %s/h    •    %.1f min    •    %d stops    •    %s"):format(a.rate,labels[v.tab],s.elapsed/60,#a.stops,a.stops[1].r.zone)
      rows[i]={"|cff55daff#"..i.."|r    "..s.title..(s.elapsed<300 and "    |cffffbd67Short sample|r" or ""),line,
        function() selected=a; selected.tab=v.tab; v.page=1 end}
    end
    if #rows==0 then
      rows[1]={"Record a farm in Session Meter","Save a run of at least a minute with enemies. Click to open the meter.",function() v.frame:Hide(); M.action("meter") end}
      if v.tab==5 then rows[2]={"No priced loot","Requires Auctionator with cached prices for your recorded items."} end
      if v.tab==1 then rows[2]={"No confirmed matches","Track missing items in Fieldbook and record their single-source drops."} end
    end
    if v.tab==5 then return rows,"Estimated auction gold per active hour","Current Auctionator prices. Unpriced items and fees excluded. Open a run to check coverage." end
    if shopping and v.tab==1 then return rows,"Shopping list    •    Matching drops per active hour","Needs are fixed when opened. Reopen from Shopping after bag changes." end
    return rows,"Saved runs ranked by "..labels[v.tab].." per active hour",v.tab==1 and "Confirmed drops capped at current need per goal. Click a run for matching enemies." or "Whole-run rates include all activities. Net gold includes spending. Click to review stops."
  end
  function M.routesOpen(requested)
    if not view then
      view=M.sheet("Routes","MRF   /   Farm routes",{"Fieldbook","XP","Net gold","Items","Auction"},build)
      view.economy=M.btn(view.frame,280,489,170,"Economy",function() view.frame:Hide(); M.economyOpen() end)
      view.order=M.btn(view.frame,279,489,154,"Nearest first",function()
        if selected.sorted then
          selected.stops=selected.original; selected.sorted=nil
        else
          local map=M.read(C_Map and C_Map.GetBestMapForUnit,"player")
          local p=map and M.read(C_Map.GetPlayerMapPosition,map,"player")
          local x,y=M.read(function() return p:GetXY() end)
          selected.original=selected.stops
          selected.stops=M.nearestStops(selected.stops,map,x,y); selected.sorted=true
        end
        view.page=1; view.refresh()
      end)
      view.map=M.btn(view.frame,440,489,150,"World map",function()
        if M.farmMap(selected.stops) then view.frame:Hide() end
      end)
      view.rank=M.btn(view.frame,465,489,125,"Rank again",function() selected=nil; view.select(view.tab) end)
      if M.active.travel then view.stop=M.btn(view.frame,285,489,170,"Stop MRF route",M.cancelRoute) end
    end
    shopping=type(requested)=="table" and requested or nil
    selected=nil
    view.open((shopping or M.active.goals) and 1 or 2)
  end
end)
