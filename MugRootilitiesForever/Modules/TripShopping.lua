local _,M=...
local R=M.read
M.file("home",function()
  local view,selected

  local function coin(amount)
    return R(GetCoinTextureString,amount) or (amount.."c")
  end

  local function totals(items)
    local count,cost=0,0
    for _,item in pairs(items) do
      count=count+1
      cost=cost+item.cost
    end
    return count,cost
  end

  local function sameMerchant(stop,merchant)
    return merchant and stop.name==merchant.name and stop.map==merchant.map
      and math.abs(stop.x-merchant.x)+math.abs(stop.y-merchant.y)<.01
  end

  local function liveQuote(offers,id,need)
    local cost,qty,reason
    for _,offer in ipairs(offers) do
      if offer.id==id then
        local price,amount=M.quoteSupplyOffer(offer,need)
        if price and (not cost or price<cost or price==cost and amount<qty) then
          cost,qty=price,amount
        else reason=reason or offer.reason or "Stock cannot cover the goal" end
      end
    end
    return cost,qty,reason or "Item unavailable"
  end

  local function merchantRows(stop)
    local stock,offers
    if M.active.pack and M.liveSupplyMerchant then stock,offers=M.liveSupplyMerchant() end
    local matching=sameMerchant(stop,stock)
    local targets=M.active.pack and M.packTargets and M.packTargets()
    local _,savedCost=totals(stop.shopping)
    local rows,liveTotal,missing={},0,0
    local itemAPI=C_Item and C_Item.GetItemInfo or GetItemInfo
    local countAPI=C_Item and C_Item.GetItemCount or GetItemCount
    for id,item in pairs(stop.shopping) do
      local name,link,_,_,_,_,_,_,_,icon=R(itemAPI,id)
      local saved=("Saved plan    •    Need %d    •    %s for %d"):format(item.need,coin(item.cost),item.qty)
      local target=targets and targets[id]
      local count=target and R(countAPI,id,false)
      local need=type(count)=="number" and math.max(0,target.want-count) or nil
      local status=saved
      if targets then
        if not target then status="Goal no longer tracked"
        elseif not need then
          status="Bag count unavailable    •    "..saved
          missing=missing+1
        elseif need==0 then status="Goal met in bags"
        elseif matching then
          local cost,qty,reason=liveQuote(offers,id,need)
          if cost then
            liveTotal=liveTotal+cost
            status=("Need %d    •    Now %s for %d"):format(need,coin(cost),qty)
          else
            missing=missing+1
            status=("Need %d    •    %s"):format(need,reason)
          end
        else status="Still need "..need.." in bags    •    "..coin(item.cost).." saved estimate" end
      end
      rows[#rows+1]={M.icon(icon or item.icon)..(name or item.name or ("Item #"..id)),status,nil,
        item.when and (saved.."    •    "..item.when) or saved,id,link=link}
    end
    table.sort(rows,function(a,b) if a[1]==b[1] then return a[5]<b[5] end return a[1]<b[1] end)

    local status="Saved plan    •    "..coin(savedCost)
    if matching and targets then
      status=(missing>0 and "Partial live quote    •    " or "Live total    •    ")..coin(liveTotal)
      local cash=R(GetMoney)
      if missing==0 and type(cash)=="number" and liveTotal>cash then
        status=status.."    •    Need "..coin(liveTotal-cash).." more"
      end
    end
    local footer=matching and "Live price and carried stock. Purchase through the merchant."
      or "Open this merchant to compare current prices with the saved plan."
    if not targets then footer="Enable Bag Desk for current goals and merchant quotes." end
    return rows,stop.name.."    •    "..status,footer
  end

  local function build(v)
    local rows={}
    local stops,name
    if M.itineraryCurrent then stops,name=M.itineraryCurrent() end
    v.trip:SetShown(stops~=nil)
    v.direction:SetShown(v.tab==2 and selected~=nil)
    if v.tab==2 and selected then return merchantRows(selected) end
    local total=0
    for _,stop in ipairs(stops or {}) do
      if stop.shopping then
        local count,cost=totals(stop.shopping)
        total=total+cost
        rows[#rows+1]={M.icon(133784)..stop.name,("%d %s    •    %s saved    •    %s"):format(count,count==1 and "item" or "items",coin(cost),stop.zone),
          function() selected=stop; v.select(2) end}
      end
    end
    if #rows==0 then
      rows[1]={"No shopping stops in the active trip","Stage a supply vendor in Errands and add it to your itinerary.",function()
        view.frame:Hide(); M.errandsOpen(3)
      end}
    end
    if v.tab==2 then
      rows={{"Choose a merchant","Open Trip list to see saved vendors.",function() v.select(1) end}}
    end
    return rows,(name or "Trip shopping").."    •    "..coin(total).." saved estimate",
      "A saved plan reflects the prices and bundle counts when the stop was added."
  end

  function M.tripShoppingOpen(stop)
    selected=stop
    if not view then
      view=M.sheet("TripShopping","Trip shopping",{"Trip list","Merchant"},build)
      view.trip=M.btn(view.frame,276,489,102,"Itinerary",function() view.frame:Hide(); M.itineraryOpen(4) end)
      view.direction=M.btn(view.frame,382,489,102,"Directions",function() M.navigateStop(selected) end)
      M.btn(view.frame,488,489,102,"Refresh",view.refresh)
    end
    view.open(stop and 2 or 1)
  end

  function M.refreshTripShopping()
    if view and view.frame:IsVisible() then view.refresh() end
  end

  local events=CreateFrame("Frame")
  for _,event in ipairs({"BAG_UPDATE_DELAYED","PLAYER_MONEY"}) do events:RegisterEvent(event) end
  events:SetScript("OnEvent",M.refreshTripShopping)
end)
