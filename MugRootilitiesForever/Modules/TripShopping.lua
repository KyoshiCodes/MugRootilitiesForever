local _,M=...
local R=M.read
M.file("home",function()
  local view,selected,reading
  local hud,headline,counter,summary,more,lines,activeStop
  local settings=MRFCharacter.tripShoppingHUD or {}
  MRFCharacter.tripShoppingHUD=settings
  local maxLines=3
  local priorities=settings.priorities or {}
  settings.priorities=priorities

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

  local function distance(stop,merchant)
    if merchant and stop.name==merchant.name and stop.map==merchant.map then
      return math.abs(stop.x-merchant.x)+math.abs(stop.y-merchant.y)
    end
    return math.huge
  end

  local function matchingStop(merchant)
    if not (merchant and M.itineraryCurrent) then return end
    local nearest,stop=.01,nil
    for _,entry in ipairs(M.itineraryCurrent()) do
      local gap=entry.shopping and distance(entry,merchant)
      if gap and gap<nearest then stop,nearest=entry,gap end
    end
    return stop
  end

  local function readMerchant()
    local session={models={}}
    if M.active.pack then session.merchant=M.supplyMerchantLocation() end
    return session
  end

  local function liveQuote(offers,id,need)
    local cost,qty,reason,index
    for _,offer in ipairs(offers[id] or {}) do
      local price,amount=M.quoteSupplyOffer(offer,need)
      if price and (not cost or price<cost or price==cost and amount<qty) then
        cost,qty,index=price,amount,offer.index
      else reason=reason or offer.reason or "Stock cannot cover the goal" end
    end
    return cost,qty,reason or "Item unavailable",index
  end

  local function merchantModel(stop,session)
    if session.models[stop] then return session.models[stop] end
    local matching=distance(stop,session.merchant)<.01
    if M.active.pack and not session.targets then session.targets=M.packTargets() end
    if matching and not session.offers then
      session.offers={}
      for _,offer in ipairs(M.liveSupplyOffers()) do
        local offers=session.offers[offer.id] or {}
        offers[#offers+1]=offer
        session.offers[offer.id]=offers
      end
    end
    local targets=session.targets
    local _,savedCost=totals(stop.shopping)
    local model={rows={},pending={},quotes=0,changed=0,liveTotal=0,missing=0,
      tracked=0,matching=matching,targets=targets,savedCost=savedCost}
    local itemAPI=C_Item and C_Item.GetItemInfo or GetItemInfo
    for id,item in pairs(stop.shopping) do
      local name,link,_,_,_,_,_,_,_,icon=R(itemAPI,id)
      local saved=("Saved plan    •    Need %d    •    %s for %d"):format(item.need,coin(item.cost),item.qty)
      local target=targets and targets[id]
      local need=target and M.packGoalRemaining(id,target)
      local row={id=id,title=M.icon(icon or item.icon)..(name or item.name or ("Item #"..id)),link=link,
        finished=targets and (not target or need==0),note=saved,
        tooltip=item.when and (saved.."    •    "..item.when) or saved}
      if target then model.tracked=model.tracked+1 end
      if targets then
        if not target then row.note="Goal no longer tracked"
        elseif not need then
          row.note="Bag count unavailable    •    "..saved
          row.short="Count unavailable"
          model.missing=model.missing+1
        elseif need==0 then row.note="Goal met in bags"
        elseif matching then
          local cost,qty,reason,index=liveQuote(session.offers,id,need)
          if cost then
            model.liveTotal=model.liveTotal+cost
            model.quotes=model.quotes+1
            row.quote={cost=cost,qty=qty,need=need,changed=item.cost~=cost or item.qty~=qty or item.need~=need}
            if type(item.qty)=="number" and item.qty>0 and type(item.cost)=="number" then
              local equivalent=item.cost*qty/item.qty
              row.savedEquivalent=math.floor(equivalent+.5)
              row.delta=cost-row.savedEquivalent
              row.samePrice=cost*item.qty==item.cost*qty
            end
            if row.quote.changed then model.changed=model.changed+1 end
            row.index=index
            row.short=coin(cost).." / "..qty
            row.note=("Need %d    •    Now %s for %d"):format(need,coin(cost),qty)
          else
            model.missing=model.missing+1
            row.short=reason
            row.note=("Need %d    •    %s"):format(need,reason)
          end
          row.need=need
        else row.note="Still need "..need.." in bags    •    "..coin(item.cost).." saved estimate" end
      end
      model.rows[#model.rows+1]=row
    end
    table.sort(model.rows,function(a,b) if a.title==b.title then return a.id<b.id end return a.title<b.title end)
    for _,row in ipairs(model.rows) do
      if row.short then model.pending[#model.pending+1]=row end
    end
    local cash=matching and R(GetMoney)
    model.cash=type(cash)=="number" and cash or nil
    if model.missing==0 and model.cash and model.liveTotal>model.cash then
      model.shortfall=model.liveTotal-model.cash
    end
    session.models[stop]=model
    return model
  end

  local function locate(stop,id)
    local model=merchantModel(stop,readMerchant())
    for _,row in ipairs(model.pending) do
      if row.id==id and row.index then
        local ok,message=M.locateSupplyOffer(id,row.index)
        if ok then
          if view and view.frame:IsVisible() then view.frame:Hide() end
        else M.say(message) end
        return
      end
    end
    M.say("This item has no matching live quote to locate.")
  end

  function M.shoppingPriority(id) return priorities[id] end

  function M.shoppingPriorityCount(shopping)
    local count=0
    for id in pairs(shopping or {}) do
      if priorities[id] then count=count+1 end
    end
    return count
  end

  function M.toggleShoppingPriority(id)
    priorities[id]=not priorities[id] or nil
    M.refreshTripShopping()
    if M.refreshTripTasks then M.refreshTripTasks() end
  end

  local function shoppingTitle(row,compact)
    local mark=compact and "|cffffd477*|r  " or "|cffffd477[Priority]|r    "
    return (priorities[row.id] and mark or "")..row.title
  end

  local function shoppingClick(stop,row)
    return function(mouse)
      if mouse=="RightButton" then
        M.toggleShoppingPriority(row.id)
      elseif row.index then locate(stop,row.id) end
    end
  end

  local function merchantRows(stop)
    local model=merchantModel(stop,reading or readMerchant())
    local rows={}
    for _,row in ipairs(model.rows) do
      if not settings.remaining or not row.finished then
        local tooltip=row.index and ("Click to locate on merchant page "..M.supplyOfferPage(row.index)..".\n"..row.tooltip) or row.tooltip
        rows[#rows+1]={shoppingTitle(row),row.note,shoppingClick(stop,row),
          tooltip.."\nRight-click to toggle shopping priority.",link=row.link}
      end
    end
    if #rows==0 then rows[1]={"No remaining goals","Use Show all to see the saved checklist."} end
    local status="Saved plan    •    "..coin(model.savedCost)
    if model.matching and model.targets then
      status=(model.missing>0 and "Partial live quote    •    " or "Live total    •    ")..coin(model.liveTotal)
      if model.shortfall then status=status.."    •    Need "..coin(model.shortfall).." more" end
    end
    local footer=model.matching and "Click to locate a quoted item. Right-click to prioritize it."
      or "Open this merchant for prices. Right-click an item to prioritize it."
    if not model.targets then footer="Enable Bag Desk for current goals and merchant quotes." end
    return rows,stop.name.."    •    "..status,footer
  end

  local function inActiveTrip(stop)
    if not (stop and M.itineraryCurrent) then return false end
    for _,entry in ipairs(M.itineraryCurrent()) do
      if entry==stop then return true end
    end
    return false
  end

  local function saveQuotes()
    local session=readMerchant()
    local stop=selected or matchingStop(session.merchant)
    if not inActiveTrip(stop) or not stop.shopping or R(InCombatLockdown) then return end
    local model=merchantModel(stop,session)
    if model.changed==0 then return end
    local stamp=R(date,"%Y-%m-%d %H:%M")
    local updated={}
    for _,row in ipairs(model.rows) do
      local item,quote=stop.shopping[row.id],row.quote
      if quote and quote.changed then
        local copy={}
        for key,value in pairs(item) do copy[key]=value end
        copy.cost,copy.qty,copy.need,copy.when=quote.cost,quote.qty,quote.need,stamp
        item=copy
      end
      updated[row.id]=item
    end
    stop.shopping=updated
    M.say(("Saved %d updated quotes for %s."):format(model.changed,stop.name))
    M.refreshTripShopping()
  end

  local function quoteRows(v)
    local session=reading or readMerchant()
    local stop=selected or matchingStop(session.merchant)
    v.save:SetEnabled(false)
    if not stop then
      return {{"Open a planned merchant","Open a vendor from the active trip or choose one from Trip list."}},
        "Quote review"
    end
    local model=merchantModel(stop,session)
    local canSave=inActiveTrip(stop) and not R(InCombatLockdown) and model.changed>0
    v.save:SetEnabled(canSave)
    local rows={}
    for _,row in ipairs(model.rows) do
      local quote=row.quote
      local note,tooltip=row.note,row.tooltip
      if quote and row.delta~=nil then
        local change=row.samePrice and "Same price" or row.delta==0 and "Within 1c"
          or (row.delta>0 and "+" or "-")..coin(math.abs(row.delta))
        note=("For %d    •    Saved ~%s    •    Now %s    •    %s"):format(
          quote.qty,coin(row.savedEquivalent),coin(quote.cost),change)
        tooltip=note.."\n"..row.tooltip
      end
      rows[#rows+1]={shoppingTitle(row),note,shoppingClick(stop,row),
        tooltip.."\nRight-click to toggle shopping priority.",link=row.link}
    end
    local status=model.matching and ("%d live quotes    •    %d unavailable"):format(model.quotes,model.missing)
      or "Open this merchant for live prices"
    local hint="Saved prices are scaled to the live quantity. Unavailable lines keep their saved estimates."
    if canSave then hint="Save quotes updates the changed, readable lines on the active itinerary."
    elseif model.changed>0 and not inActiveTrip(stop) then hint="Save this merchant to the active itinerary to update its estimates."
    elseif model.changed>0 and R(InCombatLockdown) then hint="Update saved estimates after combat." end
    return rows,stop.name.."    •    "..status,hint
  end

  local function budgetValue(text)
    text=(text or ""):lower():match("^%s*(.-)%s*$")
    if text:match("^%d+$") then return tonumber(text) end
    local weights,seen={g=10000,s=100,c=1},{}
    local amount=0
    local extra,count=text:gsub("(%d+)%s*([gsc])",function(n,unit)
      if seen[unit] then return "?" end
      seen[unit]=true
      amount=amount+tonumber(n)*weights[unit]
      return ""
    end)
    if count>0 and extra:match("^%s*$") then return amount end
  end

  local function setBudget()
    local amount=budgetValue(view.cap:GetText())
    if not amount or amount>2147483647 then
      M.say("Enter a budget in copper or use coin units, for example 2g 50s.")
      return
    end
    settings.budget=amount
    view.cap:SetText(tostring(amount))
    view.cap:ClearFocus()
    view.page=1
    view.refresh()
  end

  local function budgetPlan(model)
    local cap,cash=settings.budget,model.cash
    local limit=cash and math.min(cash,cap or cash) or cap
    local plan={limit=limit,left=limit,fit=0,priority=0,priorityFit=0,lines={}}
    for _,row in ipairs(model.pending) do
      plan.lines[#plan.lines+1]={row=row,priority=not not priorities[row.id]}
    end
    table.sort(plan.lines,function(a,b)
      if a.priority~=b.priority then return a.priority end
      local costA=a.row.quote and a.row.quote.cost or math.huge
      local costB=b.row.quote and b.row.quote.cost or math.huge
      if costA~=costB then return costA<costB end
      return a.row.id<b.row.id
    end)
    for _,entry in ipairs(plan.lines) do
      local quote=entry.row.quote
      if entry.priority then plan.priority=plan.priority+1 end
      if quote then
        if not limit then entry.status="Check coin balance"
        elseif quote.cost<=plan.left then
          plan.left=plan.left-quote.cost
          plan.fit=plan.fit+1
          if entry.priority then plan.priorityFit=plan.priorityFit+1 end
          entry.status=cash and "|cff90d470Fits|r" or "Fits cap"
        else entry.status="|cffffa07aOver budget|r" end
      end
    end
    return plan
  end

  local function budgetRows()
    local session=reading or readMerchant()
    local stop=selected or matchingStop(session.merchant)
    local cap=settings.budget
    local capLabel=cap and ("Spending cap "..coin(cap)) or "No spending cap"
    if not stop then
      return {{"Open a planned merchant",capLabel}},"Shopping budget",
        "Enter copper or 2g 50s. The cap applies to the current checkout."
    end
    local model=merchantModel(stop,session)
    if not model.matching then
      local rows={{"Open "..stop.name.." for current prices",capLabel}}
      for _,row in ipairs(model.rows) do
        rows[#rows+1]={shoppingTitle(row),row.note,shoppingClick(stop,row),
          row.tooltip.."\nRight-click to toggle shopping priority.",link=row.link}
      end
      return rows,"Shopping budget","Set a cap in copper or 2g 50s. Right-click an item to prioritize it."
    end

    local plan=budgetPlan(model)
    local summary={stop.name,capLabel,model.cash and ("Carried "..coin(model.cash)) or "Coin balance unavailable"}
    local rows={{"Budget at "..stop.name,table.concat(summary,"    •    ")}}
    for _,entry in ipairs(plan.lines) do
      local row=entry.row
      local quote=row.quote
      local note=quote and ("%s    •    %s for %d"):format(entry.status,coin(quote.cost),quote.qty) or row.note
      rows[#rows+1]={shoppingTitle(row),note,shoppingClick(stop,row),
        row.tooltip.."\nRight-click to toggle shopping priority.",link=row.link}
    end
    if #plan.lines==0 then rows[#rows+1]={"No remaining goals","Every tracked item at this stop is filled or untracked."} end
    local top=stop.name.."    •    "..model.quotes.." quoted    •    "..model.missing.." unavailable"
    if plan.limit then
      rows[1][1]=("%d of %d quoted goals %s"):format(plan.fit,model.quotes,model.cash and "fit" or "fit the cap")
      if plan.priority>0 then rows[1][1]=rows[1][1]..("    •    %d / %d priority"):format(plan.priorityFit,plan.priority) end
      rows[1][2]=("%s for selected bundles    •    %s left    •    %s"):format(
        coin(plan.limit-plan.left),coin(plan.left),capLabel)
      rows[1][4]=table.concat(summary,"    •    ")
    end
    return rows,top,"Priority items first. Right-click to toggle. Enter copper or 2g 50s to set a cap."
  end

  local function fold()
    settings.fold=not settings.fold or nil
    M.refreshTripShopping()
  end

  local function createHUD()
    hud=M.strip("MRFMerchantHUD",settings,322,48,250,90,fold)
    hud:SetFrameStrata("HIGH")
    headline=M.flat(hud,8,7,223,"GameFontNormal")
    counter=M.flat(hud,235,8,78,"GameFontHighlightSmall")
    counter:SetJustifyH("RIGHT")
    summary=M.flat(hud,8,26,305,"GameFontHighlightSmall")
    more=M.flat(hud,8,104,305,"GameFontHighlightSmall")
    lines={}
    for i=1,maxLines do
      local button=CreateFrame("Button",nil,hud)
      button:SetPoint("TOPLEFT",5,-(44+(i-1)*19))
      button:SetSize(312,19)
      button:RegisterForClicks("LeftButtonUp","RightButtonUp")
      local glow=button:CreateTexture(nil,"HIGHLIGHT")
      glow:SetAllPoints()
      M.paint(glow,.84,.69,.32,.13)
      local line={button=button,title=M.flat(button,3,3,157),price=M.flat(button,165,3,143,"GameFontHighlightSmall")}
      lines[i]=line
      button:SetScript("OnClick",function(_,mouse)
        if mouse=="RightButton" then fold()
        elseif mouse=="LeftButton" and activeStop and line.row and line.row.index and not R(IsShiftKeyDown) then
          locate(activeStop,line.row.id)
        end
      end)
      button:SetScript("OnEnter",function()
        if not line.row or not line.row.index then return end
        GameTooltip:SetOwner(button,"ANCHOR_RIGHT")
        GameTooltip:SetText(line.row.title)
        GameTooltip:AddLine("Click to locate on merchant page "..M.supplyOfferPage(line.row.index)..".",1,1,1,true)
        GameTooltip:Show()
      end)
      button:SetScript("OnLeave",function() GameTooltip:Hide() end)
    end
    hud:SetScript("OnMouseUp",function(_,button)
      if R(IsShiftKeyDown) then return end
      if button=="RightButton" then fold()
      elseif button=="LeftButton" and activeStop then M.tripShoppingOpen(activeStop,settings.budgetHUD and 5 or nil) end
    end)
  end

  local function updateHUD(session)
    activeStop=session and settings.on and matchingStop(session.merchant) or nil
    if not activeStop then
      if hud then M.hudShow(hud,false) end
      return
    end
    if not hud then createHUD() end
    if not hud:IsShown() and not settings.x and not settings.y
      and R(MerchantFrame and MerchantFrame.IsShown,MerchantFrame) then
      hud:ClearAllPoints()
      hud:SetPoint("TOPLEFT",MerchantFrame,"TOPRIGHT",8,-12)
    end
    local model=merchantModel(activeStop,session)
    local plan=settings.budgetHUD and budgetPlan(model)
    local pending=#model.pending
    headline:SetText(M.icon(133784)..activeStop.name)
    counter:SetText(pending.." left")
    if pending==0 then
      summary:SetText(model.tracked>0 and "Tracked goals met in bags" or "No active goals for this vendor")
    elseif model.missing==pending then summary:SetText("No live quotes available")
    elseif plan and plan.limit then
      local label=model.cash and " fit" or " fit cap"
      summary:SetText(plan.fit..label.."    •    "..coin(plan.left).." left")
    else
      local quote=(model.missing>0 and "Partial    •    " or "")..coin(model.liveTotal)
      if model.shortfall then quote=quote.."    •    Need "..coin(model.shortfall).." more" end
      summary:SetText(quote)
    end
    summary:SetShown(not settings.fold)
    for i,line in ipairs(lines) do
      local entry=plan and plan.lines[i]
      local row=not settings.fold and (entry and entry.row or model.pending[i])
      line.row=row
      line.button:SetShown(not not row)
      if row then
        line.title:SetText(plan and shoppingTitle(row,true) or row.title)
        local detail=entry and entry.status and row.quote and (entry.status.."    •    "..coin(row.quote.cost))
        line.price:SetText(detail or (row.need and (row.need.." left    •    "..row.short) or row.short))
      end
    end
    more:SetShown(not settings.fold and pending>maxLines)
    more:SetText(pending>maxLines and ("+"..(pending-maxLines).." more    •    Click for checklist") or "")
    hud:SetHeight(settings.fold and 27 or (46+19*math.min(maxLines,pending)+(pending>maxLines and 18 or 0)))
    M.hudShow(hud,true)
  end

  local function build(v)
    local rows={}
    local stops,name
    if M.itineraryCurrent then stops,name=M.itineraryCurrent() end
    local budget=v.tab==5
    v.trip:SetShown(stops~=nil and not budget)
    v.direction:SetShown(v.tab==2 and selected~=nil)
    v.filter:SetShown(v.tab==2 and selected~=nil)
    v.filter:SetText(settings.remaining and "Show all" or "Hide filled")
    v.refreshButton:SetShown(v.tab~=4 and not budget and (v.tab~=2 or selected==nil))
    v.save:SetShown(v.tab==4)
    v.cap:SetShown(budget)
    v.setCap:SetShown(budget)
    v.clearCap:SetShown(budget)
    v.clearCap:SetEnabled(settings.budget~=nil)
    if budget then return budgetRows() end
    if v.tab==4 then return quoteRows(v) end
    if v.tab==3 then
      return {
        {"Merchant HUD    •    "..(settings.on and "On" or "Off"),
          "Show the shopping list when you open a matching vendor on the active itinerary.",function()
            settings.on=not settings.on or nil; M.refreshTripShopping()
          end},
        {"Folded    •    "..(settings.fold and "Yes" or "No"),"Keep just the vendor and remaining count.",fold},
        {"Budget preview    •    "..(settings.budgetHUD and "On" or "Off"),
          "Show priority and affordability at planned merchants. Click the HUD to open Budget.",function()
            settings.budgetHUD=not settings.budgetHUD or nil
            M.refreshTripShopping()
          end}
      },"Merchant HUD settings","Click the header for the checklist or a quoted item to locate it. Shift-drag the header to place."
    end
    if v.tab==2 then
      if selected then return merchantRows(selected) end
      return {{"Choose a merchant","Open Trip list to see saved vendors.",function() v.select(1) end}},"Trip shopping"
    end
    local total=0
    for _,stop in ipairs(stops or {}) do
      if stop.shopping then
        local count,cost=totals(stop.shopping)
        total=total+cost
        local priority=M.shoppingPriorityCount(stop.shopping)
        local note=("%d %s    •    %s saved    •    %s"):format(count,count==1 and "item" or "items",coin(cost),stop.zone)
        if priority>0 then note=priority.." priority    •    "..note end
        rows[#rows+1]={M.icon(133784)..stop.name,note,
          function() selected=stop; v.select(2) end}
      end
    end
    if #rows==0 then
      rows[1]={"No shopping stops in the active trip","Stage a supply vendor in Errands and add it to your itinerary.",function()
        view.frame:Hide(); M.errandsOpen(3)
      end}
    end
    return rows,(name or "Trip shopping").."    •    "..coin(total).." saved estimate",
      "A saved plan reflects the prices and bundle counts when the stop was added."
  end

  function M.tripShoppingOpen(stop,tab)
    selected=stop
    if not view then
      view=M.sheet("TripShopping","Trip shopping",{"Trip list","Merchant","HUD","Quote review","Budget"},build)
      view.cap=M.entry(view.frame,276,489,102,28)
      view.cap:SetText(settings.budget and tostring(settings.budget) or "")
      view.cap:SetScript("OnEnterPressed",setBudget)
      view.setCap=M.btn(view.frame,382,489,102,"Set cap",setBudget)
      view.clearCap=M.btn(view.frame,488,489,102,"Clear cap",function()
        settings.budget=nil
        view.cap:SetText("")
        view.cap:ClearFocus()
        view.page=1
        view.refresh()
      end)
      view.trip=M.btn(view.frame,276,489,102,"Itinerary",function() view.frame:Hide(); M.itineraryOpen(4) end)
      view.direction=M.btn(view.frame,382,489,102,"Directions",function() M.navigateStop(selected) end)
      view.refreshButton=M.btn(view.frame,488,489,102,"Refresh",view.refresh)
      view.save=M.btn(view.frame,488,489,102,"Save quotes",saveQuotes)
      view.filter=M.btn(view.frame,488,489,102,"Hide filled",function()
        settings.remaining=not settings.remaining or nil
        view.page=1
        view.refresh()
      end)
    end
    view.open(tab or (stop and 2 or 1))
  end

  function M.refreshTripShopping()
    local visible=view and view.frame:IsVisible()
    if not visible and not settings.on then updateHUD(); return end
    reading=readMerchant()
    if visible then view.refresh() end
    updateHUD(reading)
    reading=nil
  end

  local events=CreateFrame("Frame")
  for _,event in ipairs({"BAG_UPDATE_DELAYED","PLAYER_MONEY","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED"}) do events:RegisterEvent(event) end
  events:SetScript("OnEvent",M.refreshTripShopping)
end)
