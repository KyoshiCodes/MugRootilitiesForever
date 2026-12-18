local _,M=...
M.file("meter",function()
  local R=M.read
  local db=MRFCharacter.meter
  db.quotes=db.quotes or {}
  local view,selected
  function M.receiptCell(s,map,x,y,n,zone)
    s.cells=s.cells or {}
    local key=map.."/"..math.min(19,math.floor(x*20)).."/"..math.min(19,math.floor(y*20))
    local c=s.cells[key]
    if not c then
      if (s.cellCount or 0)>=180 then s.unmapped=(s.unmapped or 0)+n; return end
      c={map=map,x=x,y=y,zone=zone,n=0}
      s.cells[key]=c; s.cellCount=(s.cellCount or 0)+1
    end
    c.n=c.n+n
  end
  function M.hotspots()
    local bins,rows,peak={}, {},0
    for _,s in ipairs(db.saved) do
      for key,c in pairs(s.cells or {}) do
        local r=bins[key]
        if not r then
          r={name=c.zone..("    %.1f, %.1f"):format(c.x*100,c.y*100),x=c.x,y=c.y,map=c.map,zone=c.zone,heat=0,runs=0}
          bins[key]=r; rows[#rows+1]={r=r}
        end
        r.heat=r.heat+c.n; r.runs=r.runs+1
        peak=math.max(peak,r.heat)
      end
    end
    for _,a in ipairs(rows) do a.r.peak=peak end
    table.sort(rows,function(a,b)
      if a.r.heat==b.r.heat then return a.r.name<b.r.name end
      return a.r.heat>b.r.heat
    end)
    return rows
  end
  local function name(id) return R(C_Item and C_Item.GetItemInfo or GetItemInfo,id) or "Item #"..id end
  local function coin(c) return c and (R(GetCoinTextureString,c) or c.." copper") or "No quote" end
  local function priceProvider()
    local api=Auctionator and Auctionator.API and Auctionator.API.v1
    local read=api and api.GetAuctionPriceByItemID
    if type(read)=="function" then return read end
  end
  local function currentPrice(id)
    local n=R(priceProvider(),"MRF",id)
    if type(n)=="number" and n>0 then return n,"Auctionator cache" end
    n=M.manualMarketPrice and M.manualMarketPrice(id)
    if n then return n,"Manual estimate" end
  end
  local function price(id)
    local live,source=currentPrice(id)
    if live or priceProvider() then return live,source end
    for _,snapshot in ipairs(db.quotes) do
      local value=snapshot.values[id]
      if value then return value,"Saved snapshot",snapshot.when end
    end
  end
  M.marketQuoteDetails=price
  function M.marketPrice(id)
    local amount=price(id)
    return amount
  end
  local function needs()
    local list={}
    if M.active.goals then
      for _,g in ipairs(R(M.goals.collect) or {}) do
        if g.id and g.want and g.have and g.want>g.have then list[#list+1]=g end
      end
    end
    return list
  end
  function M.capturePrices()
    if R(InCombatLockdown) then M.say("Capture after combat."); return end
    local ids,seen={},{}
    local function add(id)
      if id and not seen[id] and #ids<200 then ids[#ids+1]=id; seen[id]=true end
    end
    M.addWatchItems(add)
    for _,g in ipairs(needs()) do add(g.id) end
    for _,s in ipairs(db.saved) do for _,item in pairs(s.items) do add(item.id) end end
    local row={when=R(date,"%m/%d %H:%M") or "Snapshot",values={},n=0}
    for _,id in ipairs(ids) do
      local p=currentPrice(id)
      if p then row.values[id]=p; row.n=row.n+1 end
    end
    if row.n==0 then M.say("No prices available for tracked goals or saved loot."); return end
    table.insert(db.quotes,1,row)
    if #db.quotes>20 then table.remove(db.quotes) end
    M.checkWatches(row.values)
    return row
  end
  local basis,cut=1,5
  local labels={"Current estimate","Latest saved","Median"}
  function M.profitRows(which,fee)
    local result,prices={},{}
    local function quote(id)
      if prices[id]==nil then
        local values={}
        if which==1 then values[1]=price(id)
        else
          for _,q in ipairs(db.quotes) do
            if q.values[id] then
              values[#values+1]=q.values[id]
              if which==2 then break end
            end
          end
        end
        table.sort(values)
        local n=#values
        prices[id]=n>0 and (values[math.ceil(n/2)]+values[math.floor(n/2)+1])/2 or false
      end
      return prices[id]
    end
    for _,g in ipairs(M.repeatFarms(2)) do
      local loot,units,missing=0,0,0
      for _,run in ipairs(g.runs) do
        for _,item in pairs(run.s.items) do
          local p=item.id and quote(item.id)
          units=units+item.n
          if p then loot=loot+p*item.n else missing=missing+item.n end
        end
      end
      local rate=loot*(1-fee/100)*3600/(10000*g.seconds)
      local details=("%d runs    •    %.1f active minutes    •    %d / %d units priced    •    %s"):format(#g.runs,g.seconds/60,units-missing,units,g.evidence)
      result[#result+1]={g.title..("    •    %.2fg/h loot estimate"):format(rate),
        ("Net cash %+.2fg/h    •    %d unpriced units    •    %d runs"):format(g.rate,missing,#g.runs),nil,details,rate}
    end
    table.sort(result,function(a,b) return a[5]>b[5] end)
    return result
  end
  local function build(v)
    local rows,top,foot={},"Economy","Estimates use provider, manual or retained prices. Capture saves current provider and manual prices."
    v.capture:SetShown(v.tab<4); v.heat:SetShown(v.tab==4)
    v.basis:SetShown(v.tab==5); v.fee:SetShown(v.tab==5); v.routes:SetShown(v.tab~=5)
    if v.tab==5 then
      v.basis:SetText(labels[basis].."   >"); v.fee:SetText("Fee "..cut.."%   >")
      local ranked=M.profitRows(basis,cut)
      if #ranked==0 then ranked[1]={"No comparable farms","Save a run of at least one minute with a farm tag or one observed enemy zone."} end
      return ranked,"Farm comparison    •    "..labels[basis].." less "..cut.."% assumed sale fee","Loot and cash shown separately. Assumes priced loot sells. Hover for coverage and active time."
    end
    if v.tab==1 then
      rows[1]={"Crafting desk","Review craft margins, buy or make comparisons and price alerts.",function() v.frame:Hide(); M.craftOpen() end}
      local total,unknown=0,0
      for _,g in ipairs(needs()) do
        local n=g.want-g.have
        local p=price(g.id)
        if p then total=total+p*n else unknown=unknown+1 end
        rows[#rows+1]={g.title.."    ×"..n.."    •    "..coin(p and p*n),g.note.."    •    Unit "..coin(p),function() selected=g.id; v.select(2) end}
      end
      top="Missing materials    •    "..coin(total).." priced subtotal    •    "..unknown.." unpriced"
      if #rows==1 then rows[2]={"No known shortages","Enable Fieldbook and add goals or recipes. Unknown bag counts are excluded."} end
    elseif v.tab==2 then
      if selected then
        rows[1]={"< All tracked prices",name(selected).."    •    Current "..coin(price(selected)),function() selected=nil; v.page=1 end}
        for _,q in ipairs(db.quotes) do
          if q.values[selected] then rows[#rows+1]={q.when,coin(q.values[selected]).." per unit"} end
        end
        if #rows==1 then rows[2]={"No saved price yet","Capture a snapshot after refreshing market prices or adding manual estimates."} end
      else
        local seen={}
        for _,q in ipairs(db.quotes) do
          for id,p in pairs(q.values) do
            local a=seen[id]
            if not a then a={last=p,first=p,n=0}; seen[id]=a end
            a.n=a.n+1; a.first=p
          end
        end
        for id,a in pairs(seen) do
          local delta=(a.last/a.first-1)*100
          rows[#rows+1]={name(id).."    •    "..coin(a.last),a.n.." samples    •    "..(a.n>1 and ("%+.1f%% since oldest"):format(delta) or "Capture again later"),function() selected=id; v.page=1 end,nil,math.abs(delta)}
        end
        table.sort(rows,function(a,b) return a[5]>b[5] end)
        if #rows==0 then rows[1]={"No snapshots","Capture Fieldbook shortages and items from saved runs after an auction scan."} end
      end
      top=#db.quotes.." / 20 snapshots    •    Click for unit price history"
    elseif v.tab==3 then
      local ranked={}
      for _,a in ipairs(M.farms(5)) do
        local s=a.run
        local cashRate=s.net*3600/(10000*s.elapsed)
        local rate=a.rate+cashRate
        ranked[#ranked+1]={s.title..("    •    %.2fg/h estimated"):format(rate),
          ("Cash %+.2fg/h    •    Gross loot %.2fg/h    •    "):format(cashRate,a.rate)..a.details[1],nil,
          "Net money plus current auction value of all receipts. Sales during the run can double-count loot. Excludes fees and unpriced items.",rate}
      end
      table.sort(ranked,function(a,b) return a[5]>b[5] end)
      rows=ranked
      if #rows==0 then rows[1]={"No comparable runs","Save an enemy run of at least one minute with priced loot."} end
      top="Estimated return per hour    •    Net cash plus gross loot"
      foot="Selling loot during a run can double-count value. Hover for assumptions."
    else
      for i,s in ipairs(M.hotspots()) do
        local r=s.r
        rows[i]={i..".  "..r.name,r.heat.." units across "..r.runs.." saved runs    •    Click for directions",function() M.navigateStop(r) end}
      end
      if #rows==0 then rows[1]={"No mapped loot yet","Save a new session with mapped single-source receipts to populate the heatmap."} end
      top="Loot density    •    5% map cells    •    New saved runs"
      foot="Redder pins mean more units. Counts reflect farming time too. Up to 40 pins per map."
    end
    return rows,top,foot
  end
  function M.economyOpen(tab)
    if not view then
      view=M.sheet("Economy","MRF   /   Economy",{"Shopping","Prices","Returns","Heatmap","Compare"},build)
      view.capture=M.btn(view.frame,278,489,148,"Capture prices",function()
        if M.capturePrices() then selected=nil; view.select(2) end
      end)
      view.heat=M.btn(view.frame,278,489,148,"World map",function() if M.farmMap(M.hotspots()) then view.frame:Hide() end end)
      view.basis=M.btn(view.frame,278,489,148,"",function() basis=basis%3+1; view.refresh() end)
      view.fee=M.btn(view.frame,433,489,157,"",function() cut=cut==5 and 15 or cut==15 and 0 or 5; view.refresh() end)
      view.routes=M.btn(view.frame,433,489,157,"Farm routes",function() view.frame:Hide(); M.routesOpen() end)
    end
    selected=nil; view.open(tab or 1)
  end
end)
