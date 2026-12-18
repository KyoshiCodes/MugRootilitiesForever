local _,M=...
local R=M.read
M.file("trade",function()
  local db=MRFCharacter.tradeDesk or {}
  MRFCharacter.tradeDesk=db
  db.ledger=db.ledger or {}
  local view,inventory,hooked
  local saved=db.ledger
  local order={Keep=1,Auction=2,Review=3,Vendor=4}
  local colors={Keep="ffa9d48a",Auction="ff6ec6e6",Review="ffe6a23c",Vendor="ffead1a3"}
  local function coin(copper)
    if copper==nil then return "Unknown" end
    if copper<0 then return "-"..coin(-copper) end
    return R(GetCoinTextureString,copper) or copper.."c"
  end
  local function recommendation(entry,plans)
    local id=entry.id
    local kept=R(M.packKept,id) or (M.active.vendorfull and R(M.vendorfull.IsKept,M.vendorfull,id))
    local quote=R(M.marketPrice,id)
    local net=quote and entry.unbound>0 and math.floor(quote*entry.unbound*.95) or nil
    if entry.quest or kept or plans[id] or R(M.materialProjectPickup,id) then
      return "Keep",entry.quest and "Quest item" or kept and "On an MRF keep list" or "Tracked material",net
    end
    if not entry.cached or entry.locked or entry.bindingUnknown>0 then return "Review","Item, binding, or lock status needs review",net end
    if entry.unbound>0 and entry.unbound<entry.n then return "Review","Mixed bound and tradable stacks",net end
    if net and net>entry.value then return "Auction","Estimated net after 5% fee",net end
    if entry.value>0 and (entry.unbound==0 or net or entry.quality==0) then
      return "Vendor",net and "Vendor value meets or beats the quote" or "Bound or poor-quality item",net
    end
    return "Review",net and "No verified sale value" or "No usable auction quote",net
  end

  local function plans()
    return R(M.packTargets) or {}
  end

  local function itemRows()
    inventory=R(M.scanPack)
    if not inventory then return {{"Bags unavailable","Enable Bag Desk and refresh while your inventory is available."}},0 end
    local items,targets={},plans()
    for _,entry in pairs(inventory.items) do
      local category,reason,auction=recommendation(entry,targets)
      items[#items+1]={entry=entry,category=category,reason=reason,auction=auction}
    end
    table.sort(items,function(a,b)
      if a.category~=b.category then return order[a.category]<order[b.category] end
      return a.entry.name<b.entry.name
    end)
    local rows={}
    for _,item in ipairs(items) do
      local e,kind=item.entry,item.category
      if not view.filter or view.filter==kind then
        local tag="|c"..colors[kind]..kind.."|r"
        local summary=tag.."   •   Vendor "..coin(e.cached and e.value or nil).."   •   Auction "..coin(item.auction)
        rows[#rows+1]={M.icon(e.icon)..e.name.." ×"..e.n,summary,function(mouse)
          if mouse=="RightButton" then M.togglePackKeep(e.id);return end
          if M.active.home then view.frame:Hide();M.itemLocationSearch(tostring(e.id)) end
        end,item.reason.."\n"..summary.."\nRight-click to toggle Bag Desk keep. Auction uses tradable units. Deposits are excluded.",link=e.link}
      end
    end
    if #rows==0 then rows[1]={"No matching items","Change the recommendation filter to see other items."} end
    return rows,#items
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
    if recommend then
      local rows,count=itemRows()
      return rows,count.." carried items reviewed","Hover for the reason and prices. Click to find the item."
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
        {"Mastercraft","MASTERCRAFT","Profession leveling, crafter search and disenchanting"},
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
    return {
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
      if not db.hover or tooltip~=GameTooltip or not data or not data.id or R(InCombatLockdown) then return end
      inventory=inventory or R(M.scanPack)
      local entry=inventory and inventory.items[data.id]
      if not entry then return end
      local kind,reason=recommendation(entry,plans())
      tooltip:AddLine("|c"..colors[kind].."MRF: "..kind.."|r  •  "..reason,.88,.86,.78,true)
    end)
    hooked=true
  end

  function M.tradeDeskOpen()
    if not view then
      view=M.sheet("TradeDesk","MRF   /   Mug Trade Desk",{"Items","Craft & Trade","Ledger","Auction","Utilities","Providers"},build,true)
      local frame=view.frame
      local filters={All="Keep",Keep="Auction",Auction="Vendor",Vendor="Review",Review="All"}
      view.filterButton=M.btn(frame,274,489,99,"All items",function()
        local nextFilter=filters[view.filter or "All"]
        view.filter=nextFilter~="All" and nextFilter or nil
        view.filterButton:SetText(view.filter or "All items")
        view.page=1;view.refresh()
      end)
      view.scanButton=M.btn(frame,380,489,80,"Refresh",function() view.refresh() end)
      view.tipButton=M.btn(frame,467,489,125,db.hover and "Bag tips: On" or "Bag tips: Off",function()
        db.hover=not db.hover or nil
        if db.hover then enableTooltip() end
        view.tipButton:SetText(db.hover and "Bag tips: On" or "Bag tips: Off")
        view.refresh()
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
        local live=AuctionHouseFrame and AuctionHouseFrame:IsShown()
        local classic=AuctionFrame and AuctionFrame:IsShown()
        if not live and not classic then M.say("Open the auction house before searching.");return end
        local raw=query:GetText():match("^%s*(.-)%s*$")
        local id=M.itemInputID(raw)
        local name=id and R(C_Item and C_Item.GetItemInfo or GetItemInfo,id) or (not id and raw)
        if not name or name=="" or name:find('[|";%^%c]') then M.say("Enter a cached item ID, item link, or exact item name.");return end
        local ok=pcall(api.MultiSearchExact,"MRF",{name})
        if ok then view.frame:Hide() else M.say("The auction search could not open. Check the Auctionator shopping tab.") end
      end)
      view.auctionControls={query,search}
    end
    view.open()
  end

  local handler=CreateFrame("Frame")
  handler:RegisterEvent("BAG_UPDATE_DELAYED")
  handler:SetScript("OnEvent",function() inventory=nil end)
  M.actions.trade=M.tradeDeskOpen
  if db.hover then enableTooltip() end
end)
