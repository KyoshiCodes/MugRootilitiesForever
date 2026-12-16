local _,M=...
local R=M.read
M.file("pack",function()
  local char=MRFCharacter
  char.supplyRun=char.supplyRun or {catalog={}}
  local catalog=char.supplyRun.catalog
  local view,selected,merchantOpen,confirmedDelete,returnToItem,returnLabel
  local maxOffers,maxVendors=200,24
  local marker,markedButton,markedPage,markerUntil
  local defaultPageSize=10

  local function money(copper)
    return M.read(GetCoinTextureString,copper) or (copper.."c")
  end

  local function item(id)
    local n,link,_,_,_,_,_,_,_,icon=R(C_Item and C_Item.GetItemInfo or GetItemInfo,id)
    return M.icon(icon)..(n or "Item #"..id),link
  end

  local function location()
    local maps=C_Map or {}
    local map=R(maps.GetBestMapForUnit,"player")
    local point=map and R(maps.GetPlayerMapPosition,map,"player")
    if not point then return end
    local x,y=R(function() return point:GetXY() end)
    if type(x)~="number" or type(y)~="number" or x<0 or x>1 or y<0 or y>1 or x+y==0 then return end
    local info=R(maps.GetMapInfo,map)
    local name=R(UnitName,"npc")
    if not name then return end
    return {name=name,map=map,x=x,y=y,zone=info and info.name or ("Map "..map)}
  end

  local function readOffer(i)
    local api=C_MerchantFrame or {}
    local link=R(GetMerchantItemLink,i)
    local id=R(GetMerchantItemID,i) or (link and tonumber(link:match("item:(%d+)")))
    local data=R(api.GetItemInfo,i)
    local name,icon,price,bundle,left,available,extended
    if type(data)=="table" then
      id=id or R(function() return data.itemID end)
      name,icon,price,bundle,left,available,extended=R(function()
        return data.name,data.texture,data.price,data.stackCount,data.numAvailable,data.isPurchasable,data.hasExtendedCost
      end)
    else
      local usable
      name,icon,price,bundle,left,available,usable,extended=R(GetMerchantItemInfo,i)
    end
    if type(id)~="number" or id<1 then return end
    local costCount=R(GetMerchantItemCostInfo,i)
    local coin=extended~=true and extended~=1 and (costCount==0 or
      (costCount==nil and (extended==false or extended==0)))
    local offer={id=id,index=i,name=name or ("Item #"..id),icon=icon,link=link,price=price,bundle=bundle,left=left}
    if extended==true or extended==1 or (type(costCount)=="number" and costCount>0) then
      offer.reason="Special cost"
    elseif not coin or type(price)~="number" or price<=0 or type(bundle)~="number" or bundle<1 then
      offer.reason="Price unavailable"
    elseif available~=true and available~=1 or left==0 then
      offer.reason="Unavailable"
    elseif type(left)~="number" or left < -1 then
      offer.reason="Stock unknown"
    end
    return offer
  end

  local function currentOffers()
    if not merchantOpen then return {} end
    local api=C_MerchantFrame or {}
    local n=R(api.GetNumItems or GetMerchantNumItems)
    if not n then return {} end
    local rows={}
    for i=1,math.min(n,maxOffers) do
      local offer=readOffer(i)
      if offer then rows[#rows+1]=offer end
    end
    return rows
  end

  local function quote(offer,need)
    if not offer or offer.reason or need<=0 or type(offer.price)~="number" or offer.price<=0
      or type(offer.bundle)~="number" or offer.bundle<1
      or type(offer.left)~="number" or offer.left< -1 then return end
    local packs=math.ceil(need/offer.bundle)
    if offer.left>=0 and packs*offer.bundle>offer.left then return end
    return packs*offer.price,packs*offer.bundle
  end

  M.quoteSupplyOffer=quote

  local function record()
    if not merchantOpen or R(InCombatLockdown) then M.say("Open a merchant outside combat first."); return end
    local vendor=location()
    if not vendor then M.say("Merchant name or position unavailable."); return end
    local offers={}
    for _,entry in ipairs(currentOffers()) do
      if not entry.reason then
        entry.link,entry.index=nil,nil
        offers[#offers+1]=entry
      end
    end
    if #offers==0 then M.say("No usable coin prices in this shop."); return end
    for i,old in ipairs(catalog) do
      if old.map==vendor.map and old.name==vendor.name and math.abs(old.x-vendor.x)+math.abs(old.y-vendor.y)<.01 then
        table.remove(catalog,i); break
      end
    end
    vendor.offers=offers
    vendor.when=R(date,"%m/%d %H:%M") or "Timestamp unavailable"
    table.insert(catalog,1,vendor)
    if #catalog>maxVendors then table.remove(catalog) end
    M.say("Saved "..#offers.." coin prices from "..vendor.name..".")
    view.select(4)
  end

  function M.supplyMerchants() return catalog end

  function M.supplyMerchantLocation()
    if merchantOpen then return location() end
  end
  M.liveSupplyOffers=currentOffers

  local function pageSize()
    local size=R(function() return MERCHANT_ITEMS_PER_PAGE end)
    if type(size)=="number" and size>=1 then return math.floor(size) end
    return defaultPageSize
  end

  function M.supplyOfferPage(index) return math.ceil(index/pageSize()) end

  local function buyTab()
    if not MerchantFrame then return false end
    local tab=R(PanelTemplates_GetSelectedTab,MerchantFrame) or R(function() return MerchantFrame.selectedTab end)
    if tab then return tab==1 end
    return R(MerchantFrameTab2 and MerchantFrameTab2.GetButtonState,MerchantFrameTab2)~="PUSHED"
  end

  local function showMarker(button,page)
    if not marker then
      marker=M.itemOutline("MRFMerchantItemMarker")
      marker:SetScript("OnUpdate",function()
        if GetTime()>=markerUntil or not merchantOpen or not buyTab() or not MerchantFrame
          or (MerchantFrame.page or 1)~=markedPage or not markedButton:IsVisible() then marker:Hide() end
      end)
    end
    markedButton,markedPage,markerUntil=button,page,GetTime()+8
    marker:ClearAllPoints()
    marker:SetAllPoints(button)
    marker:Show()
  end

  function M.locateSupplyOffer(id,index)
    if R(InCombatLockdown) then return false,"Locate the item after combat." end
    if not merchantOpen or not MerchantFrame or not R(MerchantFrame.IsVisible,MerchantFrame) then
      return false,"Open the vendor's merchant window first."
    end
    if not buyTab() then return false,"Switch to the vendor's Buy tab first." end
    local offer=readOffer(index)
    if not offer or offer.id~=id then return false,"The merchant's offer changed. Refresh the checklist." end
    local page=M.supplyOfferPage(index)
    local hint="Find the item on merchant page "..page.."."
    if (MerchantFrame.page or 1)~=page then
      if type(MerchantFrame_UpdateMerchantInfo)~="function" then return false,hint end
      local previous=MerchantFrame.page
      MerchantFrame.page=page
      if not pcall(MerchantFrame_UpdateMerchantInfo) then
        MerchantFrame.page=previous
        return false,hint
      end
    end
    if (MerchantFrame.page or 1)~=page then return false,hint end
    local slot=(index-1)%pageSize()+1
    local button=_G["MerchantItem"..slot.."ItemButton"]
    if not button or not R(button.IsVisible,button) then return false,hint end
    local link=R(function() return button.link end)
    local buttonID=type(link)=="string" and tonumber(link:match("item:(%d+)"))
    local slotIndex=R(button.GetID,button)
    if (buttonID and buttonID~=id) or (not buttonID and slotIndex~=index) then return false,hint end
    showMarker(button,page)
    return true
  end

  function M.supplyPlan(short,offers,liveBank)
    local plan,residual={},{}
    for id,n in pairs(short) do plan[id]={id=id,want=n,left=n,lines={}} end
    if M.active.home and M.transferPlan then
      for _,row in ipairs(M.transferPlan(short,liveBank)) do plan[row.id]=row end
    end
    for id,row in pairs(plan) do if row.left>0 then residual[id]=row.left end end
    local rates=M.active.home and M.active.meter and M.materialRates and M.materialRates(residual) or {}
    local order={}
    for id,row in pairs(plan) do
      row.farm=rates[id]
      if row.left>0 and M.active.meter and M.marketPrice then
        local price=M.marketPrice(id)
        if price then row.auction=price*row.left end
      end
      order[#order+1]=row
    end
    for _,offer in ipairs(offers) do
      local row=plan[offer.id]
      if row then
        local cost,qty=quote(offer,row.left)
        if cost and (not row.vendor or cost<row.vendor.cost or cost==row.vendor.cost and qty<row.vendor.qty) then
          row.vendor={cost=cost,qty=qty}
        end
      end
    end
    table.sort(order,function(a,b)
      if a.left==b.left then return a.id<b.id end
      return a.left>b.left
    end)
    return order,plan
  end

  local function go(fn,...)
    local args={...}
    return function() view.frame:Hide(); fn(unpack(args)) end
  end

  local function catalogOfferRows(rows,id,need)
    for _,vendor in ipairs(catalog) do
      local best,cost,qty
      for _,entry in ipairs(vendor.offers) do
        if entry.id==id then
          local moneyForNeed,amount=quote(entry,need)
          if not best or moneyForNeed and (not cost or moneyForNeed<cost) or
            not moneyForNeed and not cost and entry.price/entry.bundle<best.price/best.bundle then
            best,cost,qty=entry,moneyForNeed,amount
          end
        end
      end
      if best then
        local details=money(best.price).." per "..best.bundle.."    •    "..vendor.when
        if cost then details=money(cost).." for "..qty.."    •    "..details end
        rows[#rows+1]={M.icon(134269)..vendor.name.."    •    "..vendor.zone,details,
          function()
            if M.itinerarySave and R(IsAltKeyDown) then M.itinerarySave(vendor) else M.navigateStop(vendor) end
          end,"Historical price and availability. Click for directions. Alt-click to add to Itinerary."}
      end
    end
  end

  local function build(v)
    local short,unknown=M.packShortages()
    local current=v.tab<=3 and currentOffers() or {}
    local rows={}
    v.back:SetText(v.tab==2 and returnToItem and returnLabel or "Bag Desk")
    if v.tab==1 then
      for _,row in ipairs(M.supplyPlan(short,current)) do
        local title,link=item(row.id)
        local options={}
        if row.vendor then options[#options+1]="Merchant "..money(row.vendor.cost) end
        if row.auction then options[#options+1]="Auction "..money(row.auction) end
        if row.farm then options[#options+1]="Farm ~"..row.farm.minutes.." min" end
        if #options==0 then options[1]=row.left==0 and "Covered by saved stock" or "Click for sources" end
        rows[#rows+1]={title.."    •    Short "..row.want.."    •    After saved stock "..row.left,
          table.concat(options,"    •    "),function() selected=row.id; v.select(2) end,
          nil,link=link,progress=1-row.left/row.want}
      end
      if #rows==0 then rows[1]={"No confirmed shortages","Set a target in Bag Desk or check item availability.",go(M.packOpen,4)} end
      return rows,"Supply Run    •    "..unknown.." targets with unknown counts","Saved stock may be stale. Open a merchant for current coin quotes."
    elseif v.tab==2 then
      if not selected then return {{"Choose a shortage","Open Checklist and click an item.",function() v.select(1) end}},"Item sources" end
      local title,link=item(selected)
      if not short[selected] then
        return {{title,"No confirmed shortage now.",nil,nil,link=link}},"Item sources"
      end
      local liveBank=R(M.liveBankItems)
      local _,plans=M.supplyPlan({[selected]=short[selected]},current,liveBank)
      local row=plans[selected]
      rows[1]={title,"Short "..row.want.."    •    Need "..row.left.." after transfers",nil,nil,link=link}
      if #row.lines>0 then
        rows[#rows+1]={(liveBank and "Transfer options" or "Saved stock").."    •    "..(row.want-row.left).." items",
          row.lines[1],nil,table.concat(row.lines,"\n")}
      end
      if row.vendor then
        rows[#rows+1]={"Current merchant    •    "..money(row.vendor.cost),"Buy "..row.vendor.qty.." items in full bundles.",function() v.select(3) end}
      end
      if row.auction then rows[#rows+1]={"Auction estimate    •    "..money(row.auction),"Cached price for "..row.left.." items."} end
      if row.left>0 and M.active.meter and M.routesOpen then
        rows[#rows+1]={row.farm and ("Farm estimate    •    ~"..row.farm.minutes.." min") or "Check recorded farms",
          row.farm and row.farm.group.name or "Open saved farm suggestions.",go(M.routesOpen,{[selected]=row.left})}
        if M.farmZonesOpen then
          rows[#rows+1]={"Compare zones","Rank this material by your recorded loot and time.",go(M.farmZonesOpen,selected)}
        end
      end
      if M.active.meter and M.itemDropOpen then
        rows[#rows+1]={"Creature drop sources","Check recorded receipts and QuestieDB even without saved farm runs.",
          go(M.itemDropOpen,selected,v.resume)}
      end
      catalogOfferRows(rows,selected,row.left)
      return rows,"Item sources","Hover for sources. Alt stock and saved merchant quotes are snapshots."
    elseif v.tab==3 then
      for _,offer in ipairs(current) do
        local cost,qty=quote(offer,short[offer.id] or 0)
        local detail=offer.reason or money(offer.price).." per "..offer.bundle
        if cost then detail=detail.."    •    "..money(cost).." for "..qty end
        rows[#rows+1]={M.icon(offer.icon)..offer.name,detail,nil,nil,link=offer.link}
      end
      if #rows==0 then rows[1]={"No merchant stock visible","Open a shop, then refresh while it is still open."} end
      return rows,"Current merchant    •    "..#current.." rows","Refresh after stock changes. Save records coin offers and your position."
    else
      for i,vendor in ipairs(catalog) do
        local details={}
        for j=1,math.min(10,#vendor.offers) do details[j]=vendor.offers[j].name end
        rows[#rows+1]={M.icon(134269)..vendor.name.."    •    "..vendor.zone,
          #vendor.offers.." coin offers    •    "..vendor.when,function(mouse)
            if mouse=="RightButton" then
              if confirmedDelete==vendor then table.remove(catalog,i); confirmedDelete=nil
              else confirmedDelete=vendor; M.say("Right-click the same vendor again to forget it.") end
            elseif M.itinerarySave and R(IsAltKeyDown) then M.itinerarySave(vendor)
            else M.navigateStop(vendor) end
          end,table.concat(details,"\n")}
      end
      if #rows==0 then rows[1]={"No saved merchants","Open a merchant and click Save shop to remember coin prices."} end
      return rows,"Saved merchants    •    "..#catalog.." / "..maxVendors,"Click for directions. Alt-click to add to Itinerary. Right-click twice to forget."
    end
  end

  function M.supplyRunOpen(tab,id,onReturn,backLabel)
    if id then selected=id end
    returnToItem,returnLabel=onReturn,backLabel or "Item locations"
    if not view then
      view=M.sheet("SupplyRun","MRF   /   Supply Run",{"Checklist","Item sources","Merchant","Catalog"},build)
      view.back=M.btn(view.frame,277,489,100,"Bag Desk",function()
        view.frame:Hide()
        if view.tab==2 and returnToItem then
          local back=returnToItem
          returnToItem=nil
          back()
        else M.packOpen() end
      end)
      M.btn(view.frame,386,489,100,"Save shop",record)
      M.btn(view.frame,493,489,100,"Refresh",view.refresh)
    end
    confirmedDelete=nil
    view.open(tab or 1)
  end

  function M.refreshSupplySources()
    if view and view.tab==2 and selected and view.frame:IsVisible() then view.refresh() end
  end

  local events=CreateFrame("Frame")
  events:RegisterEvent("MERCHANT_SHOW")
  events:RegisterEvent("MERCHANT_CLOSED")
  events:RegisterEvent("MERCHANT_UPDATE")
  events:RegisterEvent("PLAYER_ENTERING_WORLD")
  events:SetScript("OnEvent",function(_,event)
    if event~="MERCHANT_UPDATE" then merchantOpen=event=="MERCHANT_SHOW" end
    if marker then marker:Hide() end
    if view and view.frame:IsVisible() then view.refresh() end
    if M.refreshTripShopping then M.refreshTripShopping() end
  end)
end)
