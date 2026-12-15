local _,M=...
local R=M.read
M.file("home",function()
  local view,refreshPending
  local draft=MRFCharacter.errandDraft or {stops={}}
  MRFCharacter.errandDraft=draft
  local staged=draft.stops
  local questFilters={"All ready","This map","Reward plans","Watched ready"}
  local watchFilter=4

  local function directions(p)
    return (p.zone or ("Map "..p.map))..("    •    %.1f, %.1f"):format(p.x*100,p.y*100)
  end

  local function coin(amount)
    return R(GetCoinTextureString,amount) or (amount.."c")
  end

  local function merchantKey(vendor)
    return ("vendor:%d:%s:%.5f:%.5f"):format(vendor.map,vendor.name,vendor.x,vendor.y)
  end

  local function vendorStop(key,p)
    return {key=key,point={map=p.map,x=p.x,y=p.y,name=p.name,zone=p.zone or ("Map "..p.map),
      kind=3,detail="Errand planner    •    Supply vendor",shopping={},mergeShopping=true},count=0,cost=0}
  end

  local function addSupply(stop,id,quote)
    stop.point.shopping[id]=quote
    stop.count=stop.count+1
    stop.cost=stop.cost+quote.cost
    stop.note=stop.count.." supply "..(stop.count==1 and "goal" or "goals").."    •    "..coin(stop.cost).." estimated"
  end

  local function snapshot()
    local data={quests={},questStops={},supplies={},unknown=0,points={},vendors={},supplyStops={}}
    local current=R(C_Map and C_Map.GetBestMapForUnit,"player")
    if M.active.quests and M.readyQuestTurnIns then
      local plans=M.active.plan and MRFCharacter.rewardPlan
      data.quests=M.readyQuestTurnIns(plans and plans.picks)
      for _,entry in ipairs(data.quests) do
        if entry.stop then
          local stop={key="quest:"..entry.id,point=entry.stop,questID=entry.id,
            note=entry.pick and entry.pick.itemName or "Quest turn-in"}
          data.questStops[entry.id]=stop
          data.points[#data.points+1]=stop
        end
      end
    end

    if not (M.active.pack and M.packShortages and M.supplyPlan) then return data end
    local shortages
    shortages,data.unknown=M.packShortages()
    data.supplies=M.supplyPlan(shortages,{})
    local offersByItem={}
    for _,vendor in ipairs(M.supplyMerchants()) do
      if vendor.map and vendor.name and vendor.x and vendor.y then
        for _,offer in ipairs(vendor.offers) do
          local entries=offersByItem[offer.id] or {}
          offersByItem[offer.id]=entries
          entries[#entries+1]={vendor=vendor,offer=offer,key=merchantKey(vendor)}
        end
      end
    end

    for _,row in ipairs(data.supplies) do
      local best
      for _,entry in ipairs(offersByItem[row.id] or {}) do
        local cost,qty=M.quoteSupplyOffer(entry.offer,row.left)
        if cost then
          local near=entry.vendor.map==current
          local record=staged[entry.key]
          local pinned=not not (record and record.items and record.items[row.id])
          if not best or pinned and not best.pinned or pinned==best.pinned
            and ((near and not best.near) or near==best.near and cost<best.cost) then
            best={vendor=entry.vendor,offer=entry.offer,key=entry.key,cost=cost,qty=qty,near=near,pinned=pinned}
          end
        end
      end
      if best then
        local vendor=best.vendor
        local key=best.key
        local stop=data.vendors[key]
        if not stop then
          stop=vendorStop(key,vendor)
          data.vendors[key]=stop
          data.points[#data.points+1]=stop
        end
        addSupply(stop,row.id,{name=best.offer.name,icon=best.offer.icon,need=row.left,
          qty=best.qty,cost=best.cost,when=vendor.when})
        data.supplyStops[row.id]=stop
        row.errand={stop=stop,offer=best.offer,cost=best.cost,qty=best.qty}
      end
    end
    return data
  end

  local function selected(data)
    local points,ordinary,matched,unavailable={},{},{},{}
    for _,entry in ipairs(data.points) do
      local record=staged[entry.key]
      local ready=record and entry
      if record and record.items then
        ready=vendorStop(entry.key,entry.point)
        for id,quote in pairs(entry.point.shopping) do
          if record.items[id] then addSupply(ready,id,quote) end
        end
        if ready.count==0 then ready=nil end
      end
      if ready then
        ready.priorityCount=M.shoppingPriorityCount(ready.point.shopping)
        local bucket=draft.priorityFirst and ready.priorityCount==0 and ordinary or points
        bucket[#bucket+1]=ready
        matched[entry.key]=true
      end
    end
    for _,entry in ipairs(ordinary) do points[#points+1]=entry end
    for key,record in pairs(staged) do
      if not matched[key] then unavailable[#unavailable+1]={key=key,record=record} end
    end
    table.sort(unavailable,function(a,b)
      if a.record.name==b.record.name then return a.key<b.key end
      return a.record.name<b.record.name
    end)
    return points,unavailable
  end

  local function routePoints(entries)
    local points={}
    for i,entry in ipairs(entries) do points[i]=entry.point end
    return points
  end

  local function queue()
    if not M.itinerarySaveMany then return end
    local entries=selected(snapshot())
    local points=routePoints(entries)
    local plan=M.itineraryPreview(points,draft.destination)
    if not plan then return end
    local added,total,handled,existing,limit=M.itinerarySaveMany(points,draft.destination)
    local pending=0
    for _,entry in ipairs(entries) do
      if handled[entry.point] then
        local record=staged[entry.key]
        if record.items then
          for id in pairs(entry.point.shopping) do record.items[id]=nil end
        end
        if not record.items or not next(record.items) then staged[entry.key]=nil end
      else pending=pending+1 end
    end
    local suffix=pending>0 and (" "..pending.." still staged. Free a stop or choose another trip.") or ""
    M.say(("%s: added %d and matched %d existing stops (%d / %d)."):format(
      plan.name,added,existing,total,limit)..suffix)
    view.refresh()
  end

  local function stage(entry,id)
    local previous=staged[entry.key]
    local record=previous or {name=entry.point.name,questID=entry.questID}
    if entry.point.shopping then
      if previous and not record.items then id=nil end
      record.items=record.items or {}
      if id then record.items[id]=true
      else
        for itemID in pairs(entry.point.shopping) do record.items[itemID]=true end
      end
    end
    staged[entry.key]=record
  end

  local function isStaged(entry,id)
    local record=entry and staged[entry.key]
    return record and (not record.items or record.items[id])
  end

  local function replacements(key,data)
    local moves,labels,seen={},{},{}
    local record=staged[key]
    for id in pairs(record and record.items or {}) do
      local stop=data.supplyStops[id]
      if stop and stop.key~=key then
        moves[id]=stop
        if not seen[stop.key] then
          labels[#labels+1]=stop.point.name
          seen[stop.key]=true
        end
      end
    end
    table.sort(labels)
    return moves,table.concat(labels,", ")
  end

  local function applyReplacements(key)
    local record=staged[key]
    if not (record and record.items) then return end
    local moves=replacements(key,snapshot())
    for id,stop in pairs(moves) do
      stage(stop,id)
      record.items[id]=nil
    end
    if not next(record.items) then staged[key]=nil end
  end

  local function act(entry,mouse)
    if mouse=="RightButton" then M.navigateStop(entry.point)
    elseif staged[entry.key] then staged[entry.key]=nil
    else stage(entry) end
  end

  local function mark(yes)
    return yes and "|cffb5ed78[Staged]|r    " or ""
  end

  local function open(fn,...)
    local args={...}
    return function() view.frame:Hide(); fn(unpack(args)) end
  end

  local function questFilter()
    local filter=MRFCharacter.errandQuestFilter
    if filter==2 or filter==watchFilter or filter==3 and M.active.plan then return filter end
    return 1
  end

  local function visibleQuest(entry,filter)
    return filter==1 or filter==2 and entry.near or filter==3 and entry.pick or filter==watchFilter and entry.watched
  end

  local function supplyClick(row,handler)
    return function(mouse)
      if mouse~="RightButton" and R(IsShiftKeyDown) then M.toggleShoppingPriority(row.id)
      elseif handler then handler(mouse) end
    end
  end

  local function stageCandidates(data,tab,filter)
    local candidates={}
    if tab==2 then
      for _,entry in ipairs(data.quests) do
        local stop=data.questStops[entry.id]
        if stop and not staged[stop.key] and visibleQuest(entry,filter) then candidates[#candidates+1]={stop=stop} end
      end
    elseif tab==3 then
      for _,stop in pairs(data.vendors) do
        for id in pairs(stop.point.shopping) do
          if not isStaged(stop,id) and (not draft.priorityOnly or M.shoppingPriority(id)) then
            candidates[#candidates+1]={stop=stop,id=draft.priorityOnly and id or nil}
            if not draft.priorityOnly then break end
          end
        end
      end
    end
    return candidates
  end

  local function mapStaged()
    local pins={}
    local chosen=selected(snapshot())
    for i,entry in ipairs(chosen) do
      local point=entry.point
      pins[i]={r={map=point.map,x=point.x,y=point.y,zone=point.zone,name=point.name,
        layer=point.shopping and "S" or "Q",detail=entry.note.."    •    "..directions(point)..
          (entry.priorityCount>0 and ("    •    "..entry.priorityCount.." priority") or "")}}
    end
    if #pins>0 and M.drawMap(pins) then view.frame:Hide() end
  end

  local function tripRows(v,chosen)
    if not (M.active.travel and M.itineraryPreviews) then
      return {{"Guide & Travel is disabled","Enable it in Modules to save staged errands."}}
    end
    local points=routePoints(chosen)
    local rows={{"Follow active trip","Use whichever itinerary is active when you add stops."..
      (draft.destination==nil and "    •    Selected" or ""),function() draft.destination=nil; v.select(4) end}}
    for slot,plan in ipairs(M.itineraryPreviews(points)) do
      local label=plan.name..(plan.active and "    •    Active" or "")..(draft.destination==slot and "    •    Selected" or "")
      rows[#rows+1]={M.icon(134269)..label,("%d / %d used    •    %d new    •    %d already saved    •    %d will stay staged"):format(
        plan.used,plan.limit,plan.added,plan.existing,plan.pending),function() draft.destination=slot; v.select(4) end}
    end
    return rows
  end

  local function rowsFor(v)
    local data=snapshot()
    local chosen,unavailable=selected(data)
    local rows,footer={}
    local stagedCount=#chosen+#unavailable
    local top=("%d ready turn-ins    •    %d supply goals    •    %d staged"):format(#data.quests,#data.supplies,stagedCount)
    if #unavailable>0 then top=top.."    •    "..#unavailable.." unavailable" end
    local filter=questFilter()
    local route=v.tab==4
    local travel=M.active.travel and M.itineraryPreview
    v.questFilter:SetText(questFilters[filter])
    v.questFilter:SetShown(v.tab==2 and not not M.active.quests)
    v.supplyFilter:SetShown(v.tab==3)
    v.supplyFilter:SetText(draft.priorityOnly and "Priority only" or "All supplies")
    v.order:SetShown(route)
    v.order:SetText(draft.priorityFirst and "Priority" or "Order")
    v.stage:SetShown(v.tab==2 or v.tab==3)
    v.stage:SetText(v.tab==2 and "Stage filtered" or draft.priorityOnly and "Stage priority" or "Stage vendors")
    v.stage:SetEnabled(#stageCandidates(data,v.tab,filter)>0)
    v.queue:SetShown(route and not not travel)
    v.trip:SetShown(route and not not travel)
    v.map:SetShown(route)
    v.map:SetEnabled(#chosen>0)
    if v.tab==1 then
      rows={
        {M.icon(134939).."Quest turn-ins",M.active.quests and (#data.quests.." ready in the quest log")
          or "Enable Quest Desk to see ready turn-ins.",function() v.select(2) end},
        {M.icon(133633).."Bag Desk supply goals",M.active.pack and (#data.supplies.." short    •    "..data.unknown.." awaiting item counts")
          or "Enable Bag Desk to check supply goals.",function() v.select(3) end},
        {M.icon(134269).."Staged route",stagedCount.." staged stops",function() v.select(4) end}
      }
      if M.active.travel and M.tripTasksOpen then
        rows[#rows+1]={M.icon(134939).."Trip tasks","Review open turn-ins and supplies on the active trip.",open(M.tripTasksOpen)}
      end
      if M.active.travel and M.tripShoppingOpen then
        rows[#rows+1]={M.icon(133784).."Trip shopping","Check prices and bag progress at saved vendor stops.",open(M.tripShoppingOpen)}
      end
      if M.worldOpen then rows[#rows+1]={M.icon(134269).."World atlas","Browse travel, quest and vendor locations.",open(M.worldOpen)} end
      if M.active.meter and M.workshopOpen then
        rows[#rows+1]={M.icon(136241).."Workshop","Review crafting requirements and material costs.",open(M.workshopOpen)}
      end
      footer="Stage the errands you want, then add them to the active itinerary."
    elseif v.tab==2 then
      local mapped=0
      for _,entry in ipairs(data.quests) do
        if visibleQuest(entry,filter) then
          local key="quest:"..entry.id
          local point=data.questStops[entry.id]
          if point then mapped=mapped+1 end
          local note=entry.pick and entry.pick.itemName or "Ready to turn in"
          rows[#rows+1]={mark(staged[key])..M.icon(134939)..entry.title,
            note.."    •    "..(point and directions(entry.stop) or "No visible turn-in pin"),
            point and function(mouse) act(point,mouse) end,
            point and ("Quest #"..entry.id.."    •    Click to stage. Right-click for directions.") or
              "Check the quest log for its turn-in location.",
            link=entry.pick and entry.pick.item and ("item:"..entry.pick.item)}
        end
      end
      if filter==watchFilter and M.active.quests then
        top=("%d watched ready    •    %d mapped    •    %d staged total"):format(#rows,mapped,stagedCount)
      end
      if #rows==0 then
        rows[1]={not M.active.quests and "Quest Desk is disabled" or "No matching turn-ins",
          not M.active.quests and "Enable Quest Desk in Modules." or "Check the current filter or finish a quest."}
      end
      if M.active.plan and M.rewardOpen then
        rows[#rows+1]={"Quest rewards","Review or save reward plans.",open(M.rewardOpen,4)}
      end
      if filter==watchFilter and M.active.quests then
        rows[#rows+1]={"Quest watchlist","Review watched quests and their objectives.",open(M.actions.quests,"Watched")}
      end
      footer="Click a mapped turn-in to stage it. Right-click for directions."
    elseif v.tab==3 then
      for _,row in ipairs(data.supplies) do
        local priority=M.shoppingPriority(row.id)
        if not draft.priorityOnly or priority then
          local rec=row.errand
          local n,link,_,_,_,_,_,_,_,icon=R(C_Item and C_Item.GetItemInfo or GetItemInfo,row.id)
          local offer=rec and rec.offer
          local label=mark(rec and isStaged(rec.stop,row.id))..M.icon(icon or (offer and offer.icon))..
            (priority and "|cffffd477[Priority]|r    " or "")..(n or (offer and offer.name) or ("Item #"..row.id))
          local note,handler,tip
          if rec then
            note=("Need %d after transfers    •    %s    •    %s for %d"):format(row.left,rec.stop.point.name,coin(rec.cost),rec.qty)
            handler=function(mouse)
              if mouse=="RightButton" then M.navigateStop(rec.stop.point)
              elseif draft.priorityOnly then
                if isStaged(rec.stop,row.id) then
                  local record=staged[rec.stop.key]
                  if not record.items then stage(rec.stop) end
                  record.items[row.id]=nil
                  if not next(record.items) then staged[rec.stop.key]=nil end
                else stage(rec.stop,row.id) end
              elseif isStaged(rec.stop,row.id) then act(rec.stop,mouse)
              else stage(rec.stop) end
            end
            tip="Saved vendor estimate. Verify price and availability when you arrive. Click to stage. Right-click for directions."
          elseif row.left==0 then
            note="Covered by recorded bank or alt stock    •    "..row.want.." to move"
          elseif M.active.meter and M.routesOpen then
            note="Need "..row.left.." after transfers    •    "..(row.farm and ("Recorded farm ~"..row.farm.minutes.." min") or "No qualifying saved merchant")
            handler=open(M.routesOpen,{[row.id]=row.left})
          else
            note="Need "..row.left.." after transfers    •    No qualifying saved merchant"
          end
          rows[#rows+1]={label,note,supplyClick(row,handler),(tip or note).."\nShift-click to toggle shopping priority.",link=link}
        end
      end
      if #rows==0 and draft.priorityOnly then
        rows[1]={"No priority shortages","Switch to All supplies and Shift-click an item to prioritize it."}
      end
      if M.active.pack and M.supplyRunOpen then
        rows[#rows+1]={"Supply Run","Record visited merchants and review transfer options.",open(M.supplyRunOpen)}
      end
      footer="Shift-click to prioritize an item. Vendor quotes use saved stock and prices."
    elseif v.tab==5 then
      rows=tripRows(v,chosen)
      footer="Choose where to save staged errands. The active trip stays selected for navigation."
    else
      local cost,vendors,priorityStops=0,0,0
      for _,entry in ipairs(chosen) do
        if entry.cost then cost=cost+entry.cost; vendors=vendors+1 end
        if entry.priorityCount>0 then priorityStops=priorityStops+1 end
      end
      if priorityStops>0 then top=top.."    •    "..priorityStops..(priorityStops==1 and " priority vendor" or " priority vendors") end
      local plan=travel and M.itineraryPreview(routePoints(chosen),draft.destination)
      v.queue:SetEnabled(not not (plan and plan.added+plan.existing>0))
      if plan or #chosen>0 then
        local budget=vendors>0 and ("Staged supply estimate: "..coin(cost))
          or (#chosen>0 and "Quest stops only" or "No ready stops")
        if plan then
          local counts=("%d new    •    %d already saved    •    %d will stay staged"):format(
            plan.added,plan.existing,plan.pending)
          local label=plan.name..(plan.active and "    •    Active" or "")
          rows[1]={("%s    •    %d / %d slots used"):format(label,plan.used,plan.limit),
            counts.."    •    "..budget,function() v.select(5) end,counts.."\n"..budget..
              "\nClick to choose another trip. Supply estimates use saved merchant quotes."}
        else rows[1]={"Staged route",budget} end
      end
      for i,entry in ipairs(chosen) do
        local note=entry.note or "Quest turn-in"
        if entry.priorityCount>0 then note=entry.priorityCount.." priority    •    "..note end
        local missing=0
        for id in pairs(staged[entry.key].items or {}) do
          if not entry.point.shopping[id] then missing=missing+1 end
        end
        if missing>0 then note=note.."    •    "..missing.." unavailable" end
        rows[#rows+1]={M.icon(entry.point.shopping and 133784 or 134939)..i..". "..entry.point.name,note.."    •    "..directions(entry.point),
          function(mouse)
            if mouse~="RightButton" and entry.point.shopping and R(IsShiftKeyDown) and M.tripShoppingOpen then
              view.frame:Hide(); M.tripShoppingOpen(entry.point)
            else act(entry,mouse) end
          end,entry.point.shopping and "Shift-click for the shopping list."}
      end
      for _,entry in ipairs(unavailable) do
        local record=entry.record
        local note=record.questID and "Quest or turn-in pin unavailable" or "Vendor has no current matching quote"
        rows[#rows+1]={M.icon(record.questID and 134939 or 133784)..record.name.."    •    Unavailable",
          note.."    •    Click to remove",function() staged[entry.key]=nil end,
          "This draft stop will become available if it matches a ready errand again."}
      end
      local repairs={}
      for key in pairs(staged) do
        local _,labels=replacements(key,data)
        if labels~="" then repairs[#repairs+1]={key=key,name=staged[key].name,labels=labels} end
      end
      table.sort(repairs,function(a,b) return a.key<b.key end)
      for _,repair in ipairs(repairs) do
        rows[#rows+1]={M.icon(133784).."Replace quotes from "..repair.name,repair.labels,
          function() applyReplacements(repair.key) end,
          "Click to move eligible supply goals to "..repair.labels..". Goals without a replacement stay in the draft."}
      end
      if stagedCount==0 then rows[#rows+1]={"No stops staged","Choose mapped turn-ins or supply vendors to build a trip."} end
      if plan and plan.active and plan.used>0 and M.tripTasksOpen then
        rows[#rows+1]={"Route open tasks","Review and launch the active itinerary's outstanding errands.",open(M.tripTasksOpen,4)}
      end
      footer=M.active.travel and "Click to remove. Shift-click vendor for shopping. Right-click for directions." or "Enable Travel to save staged stops to an itinerary."
    end
    return rows,top,footer
  end

  function M.errandsOpen(tab,priorityOnly,watchedOnly)
    if priorityOnly then draft.priorityOnly=true end
    if watchedOnly then MRFCharacter.errandQuestFilter=watchFilter end
    if not view then
      if not tab and next(staged) then tab=4 end
      view=M.sheet("Errands","Errand planner",{"Overview","Turn-ins","Supplies","Route","Trips"},rowsFor)
      view.questFilter=M.btn(view.frame,276,489,102,questFilters[1],function()
        local nextFilter=(questFilter()%#questFilters)+1
        if nextFilter==3 and not M.active.plan then nextFilter=watchFilter end
        MRFCharacter.errandQuestFilter=nextFilter
        view.page=1
        view.refresh()
      end)
      view.stage=M.btn(view.frame,382,489,100,"Stage filtered",function()
        for _,entry in ipairs(stageCandidates(snapshot(),view.tab,questFilter())) do stage(entry.stop,entry.id) end
        view.refresh()
      end)
      view.queue=M.btn(view.frame,276,489,67,"Add to trip",queue)
      view.trip=M.btn(view.frame,346,489,68,"Choose trip",function() view.select(5) end)
      view.map=M.btn(view.frame,417,489,66,"Map staged",mapStaged)
      view.supplyFilter=M.btn(view.frame,276,489,102,"All supplies",function()
        draft.priorityOnly=not draft.priorityOnly or nil
        view.select(3)
      end)
      view.order=M.btn(view.frame,542,489,48,"Order",function()
        draft.priorityFirst=not draft.priorityFirst or nil
        view.select(4)
      end)
      view.order:SetScript("OnEnter",function(button)
        GameTooltip:SetOwner(button,"ANCHOR_RIGHT")
        GameTooltip:SetText(draft.priorityFirst and "Priority vendors first" or "Default stop order")
        GameTooltip:AddLine("Click to change the order of staged stops before adding them to the itinerary.",1,1,1,true)
        GameTooltip:Show()
      end)
      view.order:SetScript("OnLeave",function() GameTooltip:Hide() end)
      M.btn(view.frame,486,489,53,"Refresh",view.refresh)
    end
    view.open(tab)
  end

  local events=CreateFrame("Frame")
  for _,event in ipairs({"QUEST_LOG_UPDATE","QUEST_TURNED_IN","ZONE_CHANGED_NEW_AREA","BAG_UPDATE_DELAYED"}) do
    events:RegisterEvent(event)
  end
  events:SetScript("OnEvent",function(_,event,id)
    if event=="QUEST_TURNED_IN" and type(id)=="number" and not (issecretvalue and issecretvalue(id)) then staged["quest:"..id]=nil end
    if not view or not view.frame:IsVisible() or refreshPending or event=="QUEST_LOG_UPDATE" and view.tab==3 then return end
    if not (C_Timer and C_Timer.After) then view.refresh(); return end
    refreshPending=true
    C_Timer.After(.2,function()
      refreshPending=false
      if view.frame:IsVisible() then view.refresh() end
    end)
  end)
end)
