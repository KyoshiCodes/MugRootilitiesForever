local _,M=...
local R=M.read
M.file("trade",function()
  local db=MRFCharacter.tradeDesk or {}
  MRFCharacter.tradeDesk=db
  db.ledger=db.ledger or {}
  db.sellQueue=db.sellQueue or {}
  local view,inventory,hooked,rules
  local saved=db.ledger
  local order={Keep=1,Auction=2,Review=3,Vendor=4}
  local colors={Keep="ffa9d48a",Auction="ff6ec6e6",Review="ffe6a23c",Vendor="ffead1a3"}
  if db.tipMode==nil and db.hover then db.tipMode="compare" end
  db.hover=nil
  local modeLabels={off="Off",fallback="Fallback",compare="Compare"}
  local durations={AUCTION_DURATION_ONE or "Short",AUCTION_DURATION_TWO or "Medium",AUCTION_DURATION_THREE or "Long"}
  local duration=1
  local quoteTab=7
  local quoteSources={"MRF market estimate","TSM minimum buyout","TSM market value"}
  local function mode() return modeLabels[db.tipMode] and db.tipMode or "off" end
  local function rivalAdvice()
    if not M.loaded("Mastercraft") then return false,"Unloaded" end
    local settings=MastercraftDB and MastercraftDB.settings
    if settings and settings.lootTooltip==false then return false,"Off" end
    if settings and settings.lootTooltip==true then return true,"On" end
    return true,"Unknown"
  end
  function M.tradeTipStatus()
    local current=mode()
    if current=="off" then return false end
    if current=="fallback" and rivalAdvice() then return "Waiting for Mastercraft" end
    return true
  end
  local function coin(copper)
    return M.coinText(copper) or "Unknown"
  end
  local queue=db.sellQueue
  local function toggleQueue(entry)
    local id=entry.id
    if queue[id] then queue[id]=nil;return end
    local count=0
    for _ in pairs(queue) do count=count+1 end
    if count>=150 then M.say("Remove an item from the sell queue before adding another.");return end
    queue[id]=entry.name
  end
  local function saleNet(unitPrice,count)
    return math.floor(unitPrice*count*95/100)
  end
  -- Classic yields through ilvl 65 (rares) and 88 (epics). Public brackets:
  -- https://warcraft.wiki.gg/wiki/Disenchanting_tables
  -- Mastercraft's vendor comparison informed the layout. No upstream code is included.
  local materialNames={
    [10940]="Strange Dust",[10938]="Lesser Magic Essence",[10939]="Greater Magic Essence",[10978]="Small Glimmering Shard",
    [10998]="Lesser Astral Essence",[11084]="Large Glimmering Shard",[11083]="Soul Dust",[11082]="Greater Astral Essence",
    [11134]="Lesser Mystic Essence",[11138]="Small Glowing Shard",[11137]="Vision Dust",[11135]="Greater Mystic Essence",
    [11139]="Large Glowing Shard",[11174]="Lesser Nether Essence",[11177]="Small Radiant Shard",[11176]="Dream Dust",
    [11175]="Greater Nether Essence",[11178]="Large Radiant Shard",[16202]="Lesser Eternal Essence",[14343]="Small Brilliant Shard",
    [16204]="Illusion Dust",[16203]="Greater Eternal Essence",[14344]="Large Brilliant Shard",[20725]="Nexus Crystal",
  }
  local function yield(id,prob,lo,hi) return {id=id,prob=prob,min=lo,max=hi or lo} end
  local function pick(list,level)
    for i=1,#list do
      local row=list[i]
      if level>=row[1] and level<=row[2] then
        local yields={}
        for j=3,#row,4 do yields[#yields+1]=yield(row[j],row[j+1],row[j+2],row[j+3]) end
        return yields
      end
    end
  end
  local greenArmor={
    {5,15, 10940,.80,1,2, 10938,.20,1,2},
    {16,20, 10940,.75,2,3, 10939,.20,1,2, 10978,.05,1,1},
    {21,25, 10940,.75,4,6, 10998,.15,1,2, 10978,.10,1,1},
    {26,30, 11083,.75,1,2, 11082,.20,1,2, 11084,.05,1,1},
    {31,35, 11083,.75,2,5, 11134,.20,1,2, 11138,.05,1,1},
    {36,40, 11137,.75,1,2, 11135,.20,1,2, 11139,.05,1,1},
    {41,45, 11137,.75,2,5, 11174,.20,1,2, 11177,.05,1,1},
    {46,50, 11176,.75,1,2, 11175,.20,1,2, 11178,.05,1,1},
    {51,55, 11176,.75,2,5, 16202,.20,1,2, 14343,.05,1,1},
    {56,60, 16204,.75,1,2, 16203,.20,1,2, 14344,.05,1,1},
    {61,65, 16204,.75,2,5, 16203,.20,2,3, 14344,.05,1,1},
  }
  local greenWeapon={
    {6,15, 10940,.20,1,2, 10938,.80,1,2},
    {16,20, 10940,.20,2,3, 10939,.75,1,2, 10978,.05,1,1},
    {21,25, 10940,.15,4,6, 10998,.75,1,2, 10978,.10,1,1},
    {26,30, 11083,.20,1,2, 11082,.75,1,2, 11084,.05,1,1},
    {31,35, 11083,.20,2,5, 11134,.75,1,2, 11138,.05,1,1},
    {36,40, 11137,.20,1,2, 11135,.75,1,2, 11139,.05,1,1},
    {41,45, 11137,.20,2,5, 11174,.75,1,2, 11177,.05,1,1},
    {46,50, 11176,.20,1,2, 11175,.75,1,2, 11178,.05,1,1},
    {51,55, 11176,.22,2,5, 16202,.75,1,2, 14343,.03,1,1},
    {56,60, 16204,.22,1,2, 16203,.75,1,2, 14344,.03,1,1},
    {61,65, 16204,.22,2,5, 16203,.75,2,3, 14344,.03,1,1},
  }
  local blue={
    {1,25, 10978,1,1,1},{26,30, 11084,1,1,1},{31,35, 11138,1,1,1},{36,40, 11139,1,1,1},
    {41,45, 11177,1,1,1},{46,50, 11178,1,1,1},{51,55, 14343,1,1,1},
    {56,65, 14344,.995,1,1, 20725,.005,1,1},
  }
  local purple={
    {40,45, 11177,1,2,4},{46,50, 11178,1,2,4},{51,55, 14343,1,2,4},{56,60, 20725,1,1,1},{61,88, 20725,1,1,2},
  }
  local function materialUnitPrice(id)
    local price,source=R(M.marketQuoteDetails or M.marketPrice,id)
    if type(price)=="number" and price>0 and price<math.huge then return price,source or "MRF market estimate" end
    local tsm=R(TSM_API and TSM_API.GetCustomPriceValue,"DBMarket","i:"..id)
    if type(tsm)=="number" and tsm>0 and tsm<math.huge then return tsm,"TSM market value" end
  end
  local function percent(prob)
    local n=math.floor(prob*1000+.5)/10
    if n==math.floor(n) then return ("%d%%"):format(n) end
    return ("%.1f%%"):format(n)
  end
  local function disenchantProspect(entry,count)
    if type(entry)~="table" or entry.quest then return end
    count=count or entry.n or 0
    if type(count)~="number" or count<=0 then return end
    local quality,classID,equip,level,kind=entry.quality,entry.classID,entry.slot,entry.itemLevel,entry.kind
    if quality~=2 and quality~=3 and quality~=4 then return end
    if level==nil or (classID==nil and kind==nil) then
      local _,_,readQuality,itemLevel,_,className,_,_,equipLoc,_,_,readClass=
        R(C_Item and C_Item.GetItemInfo or GetItemInfo,entry.link or entry.id)
      quality=quality or readQuality
      level=level or itemLevel
      classID=classID or readClass
      equip=equip or equipLoc
      kind=kind or className
    end
    if quality~=2 and quality~=3 and quality~=4 then return end
    if not (classID==2 or classID==4 or kind=="Weapon" or kind=="Armor") then return end
    if level==nil then
      return {uncached=true,summary="Item level is not cached yet",
        detail="Open the item once so its item level can be read. Nothing is disenchanted automatically."}
    end
    local weapon=classID==2 or kind=="Weapon" or equip=="INVTYPE_SHIELD" or equip=="INVTYPE_HOLDABLE" or equip=="INVTYPE_WEAPONOFFHAND"
    local yields
    if quality==2 then yields=pick(weapon and greenWeapon or greenArmor,level)
    elseif quality==3 then yields=pick(blue,level)
    else
      yields=pick(purple,level)
      if yields and weapon and level>=76 and level<=80 then
        yields={yield(20725,33/100,1,1),yield(20725,67/100,2,2)}
      end
    end
    if not yields then return end
    local parts,missing,total,priced,sources={}, {},0,true,{}
    for _,row in ipairs(yields) do
      local name=materialNames[row.id] or ("Item #"..row.id)
      local qty=row.min==row.max and ("×"..row.min) or ("×"..row.min.."-"..row.max)
      parts[#parts+1]=name.." "..percent(row.prob).." "..qty
      local price,source=materialUnitPrice(row.id)
      if price then
        total=total+price*row.prob*(row.min+row.max)/2
        if source then sources[source]=true end
      else
        priced=false
        missing[#missing+1]=name
      end
    end
    local source,seen
    for name in pairs(sources) do
      seen=(seen or 0)+1
      source=name
    end
    if seen and seen>1 then source="MRF and TSM" end
    local summary=table.concat(parts,"  •  ")
    local detail=summary.."\nExpected quantity is an even split of the published range."
    if source then detail=detail.."\nPrices: "..source.."." end
    if #missing>0 then detail=detail.."\nNo price for "..table.concat(missing,", ").."." end
    detail=detail.."\nNothing is disenchanted or posted automatically."
    return {value=priced and math.floor(total*count+.5) or nil,summary=summary,detail=detail,source=source,count=count}
  end
  M.disenchantProspect=disenchantProspect
  local function recommendation(entry,plans)
    local id=entry.id
    if entry.quest then return "Keep","Quest item" end
    if R(GetInventoryItemID,"player",0)==id then return "Keep","Equipped ammunition" end
    local kept=R(M.packKept,id) or (M.active.vendorfull and R(M.vendorfull.IsKept,M.vendorfull,id))
    local quote,source,when=R(M.marketQuoteDetails or M.marketPrice,id)
    local net=quote and entry.unbound>0 and saleNet(quote,entry.unbound) or nil
    local function verdict(category,reason)
      return category,reason,net,source,when
    end
    if kept or plans[id] or R(M.materialProjectPickup,id) then
      return verdict("Keep",kept and "On an MRF keep list" or "Tracked material")
    end
    if not entry.cached or entry.locked or entry.bindingUnknown>0 then return verdict("Review","Item, binding, or lock status needs review") end
    if entry.unbound>0 and entry.unbound<entry.n then return verdict("Review","Mixed bound and tradable stacks") end
    if net and source=="Saved snapshot" then return verdict("Review","Historical price. Check a current quote before deciding.") end
    local premium=math.max(db.minAuctionCopper or 0,math.ceil(entry.value*(db.minAuctionPercent or 0)/100))
    if net and net>entry.value and net-entry.value>=premium then return verdict("Auction","Estimated net meets your minimum gain") end
    if net and entry.value>0 and net<=entry.value then return verdict("Vendor","Vendor value meets or beats the auction estimate") end
    if entry.value>0 and (entry.unbound==0 or net or entry.quality==0) then
      return verdict("Vendor",net and "Auction gain falls below your minimum" or "Bound or poor-quality item")
    end
    return verdict("Review",net and "No verified sale value" or "No usable auction quote")
  end

  local function plans()
    return R(M.packTargets) or {}
  end

  local function itemRows()
    inventory=R(M.scanPack)
    if not inventory then return {{"Bags unavailable","Enable Bag Desk and refresh while your inventory is available."}},0 end
    local items,targets={},plans()
    for _,entry in pairs(inventory.items) do
      local category,reason,auction,source,when=recommendation(entry,targets)
      items[#items+1]={entry=entry,category=category,reason=reason,auction=auction,source=source,when=when}
    end
    table.sort(items,function(a,b)
      if a.category~=b.category then return order[a.category]<order[b.category] end
      return a.entry.name<b.entry.name
    end)
    local rows={}
    for _,item in ipairs(items) do
      local e,kind=item.entry,item.category
      if not view.filter or view.filter==kind or (view.filter=="Queued" and queue[e.id]) then
        local tag="|c"..colors[kind]..kind.."|r"
        local prospect=disenchantProspect(e,e.n)
        local de=prospect and prospect.value and ("   •   Disenchant "..coin(prospect.value)) or ""
        local summary=tag.."   •   Vendor "..coin(e.cached and e.value or nil).."   •   Auction "..coin(item.auction)..de
        rows[#rows+1]={M.icon(e.icon)..e.name.." ×"..e.n..(queue[e.id] and "  •  Queued" or ""),summary,function(mouse)
          if mouse=="RightButton" then M.togglePackKeep(e.id);return end
          if R(IsControlKeyDown) then
            if kind~="Keep" or queue[e.id] then toggleQueue(e)
            else M.say("This item is marked Keep.") end
            return
          end
          if R(IsShiftKeyDown) then view.showQuote(e.id);return end
          if M.active.home then view.frame:Hide();M.itemLocationSearch(tostring(e.id)) end
        end,item.reason.."\n"..summary.."\n"..(item.source or "No auction quote")..
          (item.when and (" • "..item.when) or "")..(prospect and ("\n"..prospect.detail) or "")..
          "\nShift-click for a listing quote. Ctrl-click to change the sell queue. Right-click to toggle Keep.",link=e.link}
      end
    end
    if view.filter=="Queued" then
      local missing={}
      for id,name in pairs(queue) do
        if not inventory.items[id] then missing[#missing+1]={id=id,name=name} end
      end
      table.sort(missing,function(a,b) return a.name<b.name end)
      for _,item in ipairs(missing) do
        local id=item.id
        rows[#rows+1]={item.name.."  •  Queued","No longer carried. Ctrl-click to remove.",function()
          if R(IsControlKeyDown) then queue[id]=nil end
        end}
      end
    end
    if #rows==0 then
      rows[1]=view.filter=="Queued" and {"Sell queue is empty","Ctrl-click an item in the Items list to add it."}
        or {"No matching items","Change the recommendation filter to see other items."}
    end
    return rows,#items
  end

  local function auctionOpen()
    return R(AuctionHouseFrame and AuctionHouseFrame.IsShown,AuctionHouseFrame)
      or R(AuctionFrame and AuctionFrame.IsShown,AuctionFrame)
  end

  local function stackDeposit(id,stack)
    if R(InCombatLockdown) or not auctionOpen() or not C_AuctionHouse then return end
    local loc=R(ItemLocation and ItemLocation.CreateFromBagAndSlot,ItemLocation,stack.bag,stack.slot)
    local states=Enum and Enum.ItemCommodityStatus
    if not loc or not states then return end
    local kind=R(C_AuctionHouse.GetItemCommodityStatus,loc)
    local deposit
    if kind~=nil and kind==states.Commodity then
      deposit=R(C_AuctionHouse.CalculateCommodityDeposit,id,duration,stack.count)
    elseif kind~=nil and kind==states.Item then
      deposit=R(C_AuctionHouse.CalculateItemDeposit,loc,duration,stack.count)
    end
    if type(deposit)=="number" and deposit>=0 then return deposit end
  end

  local function tsmPrice(key,id)
    local price=R(TSM_API and TSM_API.GetCustomPriceValue,key,"i:"..id)
    if type(price)=="number" and price>0 and price<math.huge then return price end
  end

  local function disenchantQuote(entry,count)
    local prospect=disenchantProspect(entry,count)
    if not prospect then return end
    local amount=prospect.value and coin(prospect.value) or (prospect.uncached and "Item level is not cached yet" or "Missing a material price")
    return "Disenchant expected  "..amount.."  •  "..(prospect.summary or ""),
      {"Disenchant estimate",amount.."  •  "..(prospect.summary or ""),nil,prospect.detail}
  end
  local function quoteRows(v)
    local title="Listing quote"
    local footer="Click a price source to model a sale with a 5% cut."
    v.quoteCandidate=nil
    v.queueButton:SetEnabled(false)
    v.queueButton:SetText("Queue item")
    if not v.quoteID then
      return {{"Choose a carried item","Enter an item ID or link here, or Shift-click the item on the Items tab."}},title,footer
    end
    local pack=R(M.scanPack)
    local entry=pack and pack.items[v.quoteID]
    if not entry then return {{"Item is no longer carried","Choose an item from your bags."}},title,footer end
    title=M.icon(entry.icon)..entry.name
    local category,reason=recommendation(entry,plans())
    if category~="Keep" or queue[entry.id] then
      v.quoteCandidate=entry
      v.queueButton:SetEnabled(true)
      v.queueButton:SetText(queue[entry.id] and "Remove" or "Queue item")
    end
    if category=="Keep" then
      local rows,foot,row={{"Keep",reason}},disenchantQuote(entry,entry.n)
      if row then rows[#rows+1]=row end
      return rows,title,foot or footer
    end
    if not entry.cached or entry.unbound==0 then
      local rows,foot,row={{"Stack unavailable","Wait for item data or choose an unlocked, verified tradable item."}},disenchantQuote(entry,entry.n)
      if row then rows[#rows+1]=row end
      return rows,title,foot or footer
    end
    local stacks={}
    for _,location in ipairs(entry.locations or {}) do
      local id,count,link,_,locked,bound,noValue=M.containerSlotInfo(C_Container or {},location.bag,location.slot)
      if id==entry.id and count==location.count and link==location.link and bound==false and locked==false then
        stacks[#stacks+1]={location=location,noValue=noValue}
      end
    end
    if #stacks==0 then
      local rows,foot,row={{"No unlocked stack","Remove the item from the auction sell slot or choose another tradable stack."}},disenchantQuote(entry,entry.n)
      if row then rows[#rows+1]=row end
      return rows,title,foot or footer
    end
    local index=1
    for i,choice in ipairs(stacks) do
      local loc=choice.location
      if loc.bag==v.quoteBag and loc.slot==v.quoteSlot then index=i;break end
    end
    local choice=stacks[index]
    local stack=choice.location
    local id,count=entry.id,stack.count
    local unitVendor=stack.link and select(11,R(C_Item and C_Item.GetItemInfo or GetItemInfo,stack.link)) or entry.price
    local vendor=choice.noValue and 0 or unitVendor and unitVendor*count
    local quote,source,when=R(M.marketQuoteDetails or M.marketPrice,id)
    local prices={quote,tsmPrice("DBMinBuyout",id),tsmPrice("DBMarket",id)}
    local selected=v.quoteSource or 1
    local deposit=stackDeposit(id,stack)
    local unitPrice=prices[selected]
    local net=unitPrice and saleNet(unitPrice,count)
    local minimum=deposit and vendor and math.ceil((vendor+deposit)*100/(95*count))
    local detail=source or "No market estimate"
    if when then detail=detail.." • "..when end
    local nextStack
    if #stacks>1 then
      nextStack=function()
        local loc=stacks[index%#stacks+1].location
        v.quoteBag,v.quoteSlot=loc.bag,loc.slot
      end
    end
    local stackLabel=nextStack and ("  •  Stack "..index.."/"..#stacks) or ""
    local rows={
      {"Bag "..stack.bag.." • slot "..stack.slot.." • ×"..count,"Vendor payout  "..coin(vendor)..stackLabel,
        nextStack,nextStack and "Click to quote the next tradable stack." or nil,link=stack.link or entry.link},
    }
    local details={detail,"TSM cache","TSM market history"}
    for i,label in ipairs(quoteSources) do
      local index=i
      rows[#rows+1]={label..(selected==i and "  •  In use" or ""),coin(prices[i]).." each  •  "..details[i],function()
        if prices[index] then v.quoteSource=index end
      end}
    end
    rows[5]={"Deposit at risk",deposit and coin(deposit) or (auctionOpen() and "Client quote unavailable" or "Open the auction house for a client quote."),nil,
      "The game quotes the deposit for this stack and duration. An expired listing loses its deposit."}
    rows[6]={"Estimated payout",coin(net).." first sale  •  "..coin(net and deposit and net-deposit).." after one expiry"}
    rows[7]={"Break even with a vendor sale",coin(minimum).." each after one expired listing"}
    local foot,row=disenchantQuote(entry,count)
    if row then rows[#rows+1]=row end
    return rows,title,foot or footer
  end

  local function ledgerRows()
    local rows,total={},0
    for i,row in ipairs(saved) do
      total=total+(row.kind=="Sale" and row.amount or -row.amount)
      rows[#rows+1]={row.kind.."  •  "..row.note,coin(row.amount).."   •   "..row.when,function(mouse)
        if mouse=="RightButton" and R(IsShiftKeyDown) then table.remove(saved,i) end
      end,"Shift-right-click to remove this manual entry."}
    end
    if #rows==0 then rows[1]={"No transactions logged","Enter a note and the total copper for a sale, purchase, or fee."} end
    return rows,total
  end

  local function build(v)
    local recommend,ledger=v.tab==1,v.tab==3
    v.filterButton:SetShown(recommend)
    v.scanButton:SetShown(recommend)
    v.tipButton:SetShown(recommend)
    for _,control in ipairs(v.ledgerControls) do control:SetShown(ledger) end
    for _,control in ipairs(v.auctionControls) do control:SetShown(v.tab==4) end
    for _,control in ipairs(v.quoteControls) do control:SetShown(v.tab==quoteTab) end
    if v.tab==quoteTab then return quoteRows(v) end
    if recommend then
      local rows,count=itemRows()
      return rows,count.." carried items reviewed","Shift-click for a quote. Ctrl-click to queue. Click to locate."
    end
    if ledger then
      local rows,total=ledgerRows()
      return rows,"Logged net   "..coin(total).."   •   "..#saved.." entries","Personal entries in copper. Sales add. Buys and fees subtract."
    end
    local function open(fn,...)
      local args={...}
      return function()
        if type(fn)=="function" then v.frame:Hide();fn(unpack(args)) else M.say("Enable the required MRF module.") end
      end
    end
    if v.tab==4 then
      return {
        {"Exact item search","Enter an item ID, link, or exact name, then click Search AH."},
        {"Listing quote","Compare one carried stack against the vendor and AH providers.",function() v.select(quoteTab) end},
        {"Sell queue","Review the items you marked for a later sale.",function()
          v.filter="Queued";v.filterButton:SetText("Queued");v.select(1)
        end},
        {"Shopping and shortages","Use the active itinerary to review outstanding purchases.",open(M.tripShoppingOpen)},
        {"Price Desk","Save fallback estimates for use away from the auction house.",open(M.priceDeskOpen)},
        {"Provider overlap","Review duplicate price and merchant settings before changing owners.",open(M.overlapOpen)},
      },"Auction and shopping","Exact search uses Auctionator with the auction house open."
    end
    if v.tab==5 then
      return {
        {"Quest Desk","Track objectives, rewards and routes.",open(M.action,"quests")},
        {"Transit Board","Check boats, zeppelins and active travel stops.",open(M.action,"transit")},
        {"Dungeon Preparation","Review lockouts, targets and available loot.",open(M.fieldGuide,3)},
        {"Class Planner","Plan talents, equipment and training.",open(M.action,"plan")},
        {"Fieldbook","Track carried supplies, recipes and quest goals.",open(M.action,"goals")},
        {"Feature Overlap","Compare competing tooltip, merchant and tracker features.",open(M.overlapOpen)},
      },"Forever utilities","Each shortcut opens the associated MRF module."
    end
    if v.tab==6 then
      local rows={}
      for _,provider in ipairs({
        {"TradeSkillMaster","TSM","Groups, operations, posting and automatic accounting"},
        {"OneForAll","ONEFORALL","Remaining collections, map tools and Forever utilities"},
        {"Mastercraft","MASTERCRAFT","Profession leveling and crafter search"},
      }) do
        local name,key,details=unpack(provider)
        local available=type(SlashCmdList[key])=="function"
        local click=available and function()
          if M.slash(key,"",name) then v.frame:Hide() end
        end or nil
        rows[#rows+1]={name,(available and "" or "Unavailable   •   ")..details,click}
      end
      return rows,"Standalone tools","The comparison panel tracks individual overlapping features."
    end
    if v.showDisenchant then
      local pack=R(M.scanPack)
      local rows={}
      rows[1]={"Back to Craft & Trade","Return to the crafting menu.",function() v.showDisenchant=nil; v.page=1 end}
      if not pack then
        rows[2]={"Bags unavailable","Enable Bag Desk and refresh while your inventory is available."}
      else
        local found={}
        for _,entry in pairs(pack.items) do
          local prospect=disenchantProspect(entry,entry.n)
          if prospect then found[#found+1]={entry=entry,prospect=prospect} end
        end
        table.sort(found,function(a,b)
          local av,bv=a.prospect.value or -1,b.prospect.value or -1
          if av~=bv then return av>bv end
          return a.entry.name<b.entry.name
        end)
        for _,item in ipairs(found) do
          local e,p=item.entry,item.prospect
          local amount=p.value and coin(p.value) or (p.uncached and "Item level is not cached yet" or "Missing a material price")
          rows[#rows+1]={M.icon(e.icon)..e.name.." ×"..e.n,
            "Expected "..amount.."  •  Vendor "..coin(e.cached and e.value or nil).."  •  "..(p.summary or ""),
            function() v.showQuote(e.id) end,p.detail}
        end
        if #rows==1 then rows[2]={"No disenchantable equipment","Uncommon, rare and epic armor and weapons in your bags appear here."} end
      end
      return rows,"Disenchant estimates","Public classic brackets. MRF prices are used first. TSM market value fills a gap when it is loaded. Nothing is disenchanted or posted automatically."
    end
    return {
      {"Disenchant estimates","Expected dust, essence and shard value for carried armor and weapons.",function() v.showDisenchant=true; v.page=1 end},
      {"Workshop","Compare buy-all and craft-chain costs. Scan or review known recipes.",open(M.workshopOpen)},
      {"Recipe Planner","Search recipes and add ingredients to your material goals.",open(M.action,"recipes")},
      {"Material Projects","Plan a material list and find where supplies are held.",open(M.materialProjectOpen)},
      {"Price Desk","Save per-item estimates and check stored market prices.",open(M.priceDeskOpen)},
      {"Profit & Economy","Review farming value, price snapshots and margins.",open(M.economyOpen,5)},
      {"Better Vendor Tools","Manage kept items and restack bags.",open(M.slash,"BetterVendorPrice","keep","Better Vendor Tools")},
    },"Mug Trade Desk","Use the sidebar to switch between recommendations, crafting tools, and the ledger."
  end

  local function enableTooltip()
    local item=Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item
    if hooked or item==nil or not TooltipDataProcessor
       or type(TooltipDataProcessor.AddTooltipPostCall)~="function" then return end
    TooltipDataProcessor.AddTooltipPostCall(item,function(tooltip,data)
      if M.tradeTipStatus()~=true or tooltip~=GameTooltip or not data or not data.id or R(InCombatLockdown) then return end
      local owner=R(tooltip.GetOwner,tooltip)
      if view and owner and R(owner.GetParent,owner)==view.frame then return end
      inventory=inventory or R(M.scanPack)
      local entry=inventory and inventory.items[data.id]
      if not entry then return end
      local kind,reason,net,source,when=recommendation(entry,plans())
      tooltip:AddLine("|c"..colors[kind].."MRF: "..kind.."|r  •  "..reason,.88,.86,.78,true)
      if R(IsShiftKeyDown) then
        local values="Carried ×"..entry.n.."   •   Vendor "..coin(entry.cached and entry.value or nil).."   •   AH net "..coin(net)
        tooltip:AddLine(values,.8,.83,.86,true)
        if source then tooltip:AddLine(source..(when and (" • "..when) or ""),.6,.72,.78) end
        local prospect=disenchantProspect(entry,entry.n)
        if prospect and prospect.value then
          tooltip:AddLine("Disenchant  •  "..coin(prospect.value).."  •  "..prospect.summary,.8,.83,.86,true)
        end
      end
    end)
    hooked=true
  end

  function M.hideTradeWindows()
    if view then view.frame:Hide() end
    if rules then rules:Hide() end
  end

  function M.tradeRulesOpen()
    if M.hideAppearance then M.hideAppearance() end
    if view then view.frame:Hide() end
    if not rules then
      rules=M.panel("TradeRules","MRF   /   Loot advice rules",283)
      local status=M.label(rules,20,62,570,"")
      local current=M.btn(rules,20,93,178,"",function()
        local nextMode={off="fallback",fallback="compare",compare="off"}
        db.tipMode=nextMode[mode()]
        if mode()~="off" then enableTooltip() end
        rules.refresh()
      end)
      M.label(rules,20,132,242,"Minimum auction gain • copper","GameFontHighlightSmall")
      M.label(rules,285,132,274,"Minimum auction gain • percent","GameFontHighlightSmall")
      local copper=M.entry(rules,20,154,242,9)
      local percent=M.entry(rules,285,154,165,3)
      M.btn(rules,460,154,130,"Save rules",function()
        local a,b=copper:GetText(),percent:GetText()
        local c,p=a:match("^%d+$") and tonumber(a),b:match("^%d+$") and tonumber(b)
        if not c or c>999999999 or not p or p>999 then M.say("Enter whole copper and a percentage from 0 to 999.");return end
        db.minAuctionCopper,db.minAuctionPercent=c,p
        copper:ClearFocus();percent:ClearFocus()
        rules.refresh()
      end)
      M.btn(rules,205,93,178,"Feature overlap",function() rules:Hide(); M.overlapOpen() end)
      M.btn(rules,390,93,200,"Back to Trade Desk",function() rules:Hide(); M.tradeDeskOpen() end)
      M.label(rules,20,197,570,"Fallback shows MRF advice when Mastercraft’s line is off or unloaded. Compare shows MRF alongside it.","GameFontHighlightSmall")
      M.label(rules,20,232,570,"Auction must beat the vendor net by both thresholds. Hold Shift on item hover to see quote details.","GameFontHighlightSmall")
      function rules.refresh()
        local _,rival=rivalAdvice()
        current:SetText("Bag tips: "..modeLabels[mode()])
        status:SetText("Mastercraft loot advice   •   "..rival)
        copper:SetText(tostring(db.minAuctionCopper or 0))
        percent:SetText(tostring(db.minAuctionPercent or 0))
      end
    end
    rules.refresh()
    rules:Show()
  end

  function M.tradeDeskOpen(tab)
    if M.hideAppearance then M.hideAppearance() end
    if rules then rules:Hide() end
    if not view then
      view=M.sheet("TradeDesk","MRF   /   Mug Trade Desk",{"Items","Craft & Trade","Ledger","Auction","Utilities","Providers","Listing quote"},build,true)
      local frame=view.frame
      local filters={All="Keep",Keep="Auction",Auction="Vendor",Vendor="Review",Review="Queued",Queued="All"}
      view.filterButton=M.btn(frame,274,489,99,"All items",function()
        local nextFilter=filters[view.filter or "All"]
        view.filter=nextFilter~="All" and nextFilter or nil
        view.filterButton:SetText(view.filter or "All items")
        view.page=1;view.refresh()
      end)
      view.scanButton=M.btn(frame,380,489,80,"Refresh",function() view.refresh() end)
      view.tipButton=M.btn(frame,467,489,125,"Loot advice rules",function()
        view.frame:Hide()
        M.tradeRulesOpen()
      end)
      local note=M.entry(frame,275,489,99,60)
      local amount=M.entry(frame,379,489,59,9)
      local kind="Sale"
      local cycle={Sale="Buy",Buy="Fee",Fee="Sale"}
      local switch
      switch=M.btn(frame,443,489,58,kind,function() kind=cycle[kind];switch:SetText(kind) end)
      local save=M.btn(frame,506,489,85,"Log",function()
        local text=note:GetText():gsub("[|%c]",""):match("^%s*(.-)%s*$")
        local raw=amount:GetText()
        local value=raw:match("^%d+$") and tonumber(raw)
        if text=="" or not value or value<=0 or value>999999999 then M.say("Enter a note and positive whole copper.");return end
        if #saved>=250 then M.say("The ledger holds 250 entries. Shift-right-click an old entry to remove it.");return end
        table.insert(saved,1,{kind=kind,amount=value,note=text,when=R(date,"%Y-%m-%d %H:%M") or ""})
        note:SetText("");amount:SetText("");view.page=1;view.refresh()
      end)
      view.ledgerControls={note,amount,switch,save}
      local query=M.entry(frame,275,489,199,150)
      local search=M.btn(frame,480,489,111,"Search AH",function()
        if R(InCombatLockdown) then M.say("Search after combat.");return end
        local api=Auctionator and Auctionator.API and Auctionator.API.v1
        if not api or type(api.MultiSearchExact)~="function" then M.say("Exact search needs Auctionator.");return end
        if not auctionOpen() then M.say("Open the auction house before searching.");return end
        local raw=query:GetText():match("^%s*(.-)%s*$")
        local id=M.itemInputID(raw)
        local name=id and R(C_Item and C_Item.GetItemInfo or GetItemInfo,id) or (not id and raw)
        if not name or name=="" or name:find('[|";%^%c]') then M.say("Enter a cached item ID, item link, or exact item name.");return end
        local ok=pcall(api.MultiSearchExact,"MRF",{name})
        if ok then view.frame:Hide() else M.say("The auction search could not open. Check the Auctionator shopping tab.") end
      end)
      view.auctionControls={query,search}
      local item=M.entry(frame,275,489,100,120)
      function view.showQuote(id)
        if view.quoteID~=id then view.quoteSource,view.quoteBag,view.quoteSlot=nil,nil,nil end
        view.quoteID=id
        item:SetText(tostring(id))
        item:ClearFocus()
        view.select(quoteTab)
      end
      local check=M.btn(frame,381,489,53,"Quote",function()
        local id=M.itemInputID(item:GetText())
        if not id then M.say("Enter a carried item ID or link.");return end
        view.showQuote(id)
      end)
      local switchDuration
      switchDuration=M.btn(frame,440,489,73,durations[duration],function()
        duration=duration%#durations+1
        switchDuration:SetText(durations[duration])
        view.refresh()
      end)
      view.queueButton=M.btn(frame,519,489,73,"Queue item",function()
        local candidate=view.quoteCandidate
        if candidate then toggleQueue(candidate);view.refresh() end
      end)
      view.quoteControls={item,check,switchDuration,view.queueButton}
      local selectTab=view.select
      function view.select(tab)
        view.showDisenchant=nil
        selectTab(tab)
      end
    end
    view.open(tab)
  end

  function M.tradeQuoteOpen() M.tradeDeskOpen(quoteTab) end

  local handler=CreateFrame("Frame")
  handler:RegisterEvent("BAG_UPDATE_DELAYED")
  handler:SetScript("OnEvent",function() inventory=nil end)
  M.actions.trade=M.tradeDeskOpen
  if mode()~="off" then enableTooltip() end
end)
