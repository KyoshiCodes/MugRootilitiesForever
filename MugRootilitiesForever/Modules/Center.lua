local _,M=...
local R=M.read
M.file("home",function()
  local roster=MRFAccount.roster
  local c=MRFCharacter
  local db=c.hub
  db.cards=db.cards or {}
  local view,bankOpen,who,compare
  local transferMode,transferSource,transferReturn
  local bankItem,bankPick,bankReturn,bankMarker
  local function go(fn,...)
    local args={...}
    return function() view.frame:Hide(); fn(unpack(args)) end
  end
  local function item(id)
    return R(C_Item and C_Item.GetItemInfo or GetItemInfo,id) or "Item #"..id
  end
  local function keys(field)
    local list={}
    for k,s in pairs(roster) do if s[field] then list[#list+1]=k end end
    table.sort(list)
    return list
  end
  local function cycle(list,current)
    for i,k in ipairs(list) do if current==k then return list[i%#list+1] end end
    return list[1]
  end
  local events=CreateFrame("Frame")
  events:RegisterEvent("BANKFRAME_OPENED")
  events:RegisterEvent("BANKFRAME_CLOSED")
  events:RegisterEvent("BAG_UPDATE_DELAYED")
  events:RegisterEvent("PLAYERBANKSLOTS_CHANGED")
  events:RegisterEvent("PLAYERBANKBAGSLOTS_CHANGED")
  events:RegisterEvent("PLAYER_REGEN_DISABLED")
  events:RegisterEvent("PLAYER_REGEN_ENABLED")
  events:SetScript("OnEvent",function(_,event)
    if event=="BANKFRAME_OPENED" or event=="BANKFRAME_CLOSED" then bankOpen=event=="BANKFRAME_OPENED" end
    if bankMarker then bankMarker:Hide() end
    if M.refreshItemLocations then M.refreshItemLocations() end
    if M.refreshSupplySources then M.refreshSupplySources() end
    if event~="BAG_UPDATE_DELAYED" and M.refreshKitRestock then M.refreshKitRestock() end
    if view and view.frame:IsVisible() and (view.tab==4 and transferMode=="priority" or view.tab==2 and (bankItem or bankPick)) then
      view.refresh()
    end
  end)

  local function bankContainers()
    local main=BANK_CONTAINER or -1
    local containers={main}
    local index=Enum and Enum.BagIndex
    local first=index and index.CharacterBankTab_1
    if not first then first=(NUM_BAG_SLOTS or 4)+1 end
    local count=R(GetNumBankSlots) or NUM_BANKBAGSLOTS or 0
    local last=index and (index.CharacterBankTab_9 or index.CharacterBankTab_6)
    if last and count==0 then count=last-first+1 end
    for i=first,first+math.min(count,12)-1 do
      if i~=main then containers[#containers+1]=i end
    end
    return containers,first
  end

  function M.liveBankItems()
    if not bankOpen or R(InCombatLockdown) then return end
    local containers=bankContainers()
    return R(M.scanContainers,containers)
  end

  function M.liveBankPickStock(selection)
    if not bankOpen or R(InCombatLockdown) then return end
    local containers=bankContainers()
    local _,locations=R(M.scanContainers,containers,selection)
    if not locations then return end
    local stock={}
    for _,loc in ipairs(locations) do
      if not loc.locked then stock[loc.id]=(stock[loc.id] or 0)+loc.count end
    end
    return stock
  end

  function M.captureBank()
    if not bankOpen or R(InCombatLockdown) then return end
    local containers=bankContainers()
    local items=R(M.scanContainers,containers)
    if not items or not M.captureAlt() then return end
    local k=M.altKey()
    local s=roster[k]
    s.bank=items; s.bankTime=s.when
    return k
  end
  local slots={"Head","Neck","Shoulders","Shirt","Chest","Waist","Legs","Feet","Wrists","Hands","Ring 1","Ring 2","Trinket 1","Trinket 2","Back","Main hand","Off hand","Ranged","Tabard"}
  function M.equipmentSnapshot()
    local result={}
    for i=1,#slots do
      local link=R(GetInventoryItemLink,"player",i)
      local id=R(GetInventoryItemID,"player",i) or (link and tonumber(link:match("item:(%d+)")))
      if id then
        local _,_,_,level=R(C_Item and C_Item.GetItemInfo or GetItemInfo,link or id)
        result[i]={id=id,level=level}
      end
    end
    if next(result) then return result end
  end
  local function slotLabel(loc,containers,first)
    return (loc.bag==containers[1] and "Main bank" or ("Bank bag "..(loc.bag-first+1))).."    •    Slot "..loc.slot
  end

  local function bankButton(loc,main)
    local elv=ElvUI_BankContainerFrame
    local bag=elv and elv.Bags and elv.Bags[loc.bag]
    local button=bag and bag[loc.slot]
    if M.containerButtonMatches(button,loc) then return button end

    local panel=BankPanel or BankFrame and BankFrame.BankPanel
    if type(panel)=="table" or type(panel)=="userdata" then
      button=R(M.nativeContainerSlot,panel,loc) or R(M.nativeContainerSlot,panel.ItemContainer,loc)
      if button then return button end
    end
    if loc.bag==main then
      local native=_G["BankFrameItem"..loc.slot]
      if native and BankFrame and R(BankFrame.IsVisible,BankFrame) and R(native.IsVisible,native)
        and R(native.GetID,native)==loc.slot then return native end
    end
    local bags=ContainerFrameContainer and ContainerFrameContainer.ContainerFrames or {}
    for _,frame in ipairs(bags) do
      button=R(M.nativeContainerSlot,frame,loc)
      if button then return button end
    end
  end

  local function markBankSlot(id,loc,label,main,keepOpen)
    if not bankOpen or R(InCombatLockdown) then M.say("Open your bank outside combat to locate the item."); return end
    if bankMarker then bankMarker:Hide() end
    local found,_,link=R(M.containerSlotInfo,C_Container or {},loc.bag,loc.slot)
    if found~=id or loc.link and link~=loc.link then
      M.say("That slot changed. Check the refreshed bank locations.")
      return
    end
    local button=bankButton(loc,main)
    if not button then M.say(label..". Open that bank bag or tab to highlight the slot."); return end
    bankMarker=bankMarker or M.itemOutline("MRFBankItemMarker")
    local expires,elapsed=GetTime()+8,0
    bankMarker:ClearAllPoints()
    bankMarker:SetAllPoints(button)
    bankMarker:SetScript("OnUpdate",function(_,dt)
      elapsed=elapsed+dt
      if elapsed<.2 then return end
      elapsed=0
      local current,_,currentLink=R(M.containerSlotInfo,C_Container or {},loc.bag,loc.slot)
      if GetTime()>=expires or bankButton(loc,main)~=button or current~=id or loc.link and currentLink~=loc.link then
        bankMarker:Hide()
      end
    end)
    bankMarker:Show()
    if not keepOpen then view.frame:Hide() end
    M.say(label..".")
  end

  local function openBankItem(id,from)
    bankItem,bankPick,bankReturn=id,nil,from
    view.select(2)
  end

  local function openBankPick(from,kind)
    bankItem,bankPick,bankReturn=nil,kind or "priority",from
    view.select(2)
  end

  local function bankBack(v,label)
    local kit,project=bankPick=="kit",bankPick=="project"
    return {project and "Back to project sources" or kit and "Back to kit restock" or bankReturn==4 and "Back to priority transfers" or "Back to bank snapshot",label,function()
      local tab=bankReturn or 2
      bankItem,bankPick,bankReturn=nil,nil,nil
      if kit then v.frame:Hide(); M.fieldGuide(7)
      elseif project then v.frame:Hide(); M.materialProjectOpen(2)
      else v.select(tab) end
    end}
  end

  local function bankLocations(v)
    local id=bankItem
    local rows={bankBack(v,item(id))}
    local title="Live bank locations    •    "..item(id)
    if not bankOpen or R(InCombatLockdown) then
      rows[2]={"Open your bank outside combat","Live slots are available only while your bank is open."}
      return rows,title
    end
    local containers,first=bankContainers()
    local totals,locations=R(M.scanContainers,containers,id)
    if not totals or not locations then
      rows[2]={"Bank data unavailable","Wait for the bank to finish loading, then refresh."}
      return rows,title
    end
    for _,loc in ipairs(locations) do
      local label=slotLabel(loc,containers,first)
      rows[#rows+1]={M.icon(loc.icon)..item(id).." ×"..loc.count,label..(loc.locked and "    •    Locked" or ""),
        function() markBankSlot(id,loc,label,containers[1]) end,"Click to highlight a visible bank slot.",link=loc.link}
    end
    if #locations==0 then rows[2]={"Item absent from the scanned bank","Refresh the saved bank snapshot to update its transfer estimate."} end
    return rows,title.."    •    "..(totals[id] or 0).." found","Click a stack to highlight its bank slot."
  end

  local function priorityShortages()
    local short,unknown={},0
    if M.active.pack then
      local targets=M.packTargets()
      for id in pairs(M.shoppingPriorities()) do
        local target=targets[id]
        if target then
          local need=M.packGoalRemaining(id,target)
          if need==nil then unknown=unknown+1
          elseif need>0 then short[id]=need end
        end
      end
    end
    return short,unknown
  end

  local function bankPickRows(v)
    local kit,project=bankPick=="kit",bankPick=="project"
    local title=project and "Project bank pick list" or kit and "Class kit bank pick list" or "Live bank pick list"
    local rows={bankBack(v,project and "Pick up materials for the active project."
      or kit and "Pick up supplies for your Class Supply Kit." or "Pick up priority supplies from this character's bank.")}
    if not project and not M.active.pack then
      rows[2]={"Enable Bag Desk","Bag Desk provides carried counts and supply targets."}
      return rows,title
    end
    if not bankOpen or R(InCombatLockdown) then
      rows[2]={"Open your bank outside combat","The pick list uses current bank slots."}
      return rows,title
    end
    local needed,unknown
    if project then needed,unknown=M.materialProjectShortages()
    elseif kit then needed,unknown=M.classKitShortages()
    else needed,unknown=priorityShortages() end
    local counts=unknown>0 and ("    •    "..unknown.." bag counts to check") or ""
    if not next(needed) then
      rows[2]=project and {"No confirmed project shortages","Review targets and carried counts in the active project."}
        or kit and {"No confirmed kit shortages","Choose kit items and set carried targets in Bag Desk."}
        or {"No confirmed priority shortages","Set supply goals and mark priority items in Bag Desk."}
      return rows,title..counts
    end
    local containers,first=bankContainers()
    local totals,locations=R(M.scanContainers,containers,needed)
    if not totals or not locations then
      rows[2]={"Bank data unavailable","Wait for the bank to finish loading, then refresh."}
      return rows,title..counts
    end

    local locked={}
    for _,loc in ipairs(locations) do
      if loc.locked then locked[#locked+1]=loc
      else
        local take=math.min(needed[loc.id],loc.count)
        if take>0 then
          needed[loc.id]=needed[loc.id]-take
          local label=slotLabel(loc,containers,first)
          rows[#rows+1]={M.icon(loc.icon)..item(loc.id).."    •    Take "..take,label.."    •    Stack of "..loc.count,
            function() markBankSlot(loc.id,loc,label,containers[1],R(IsShiftKeyDown)) end,
            "Click to highlight the slot. Shift-click keeps this list open.",link=loc.link}
        end
      end
    end
    for _,loc in ipairs(locked) do
      if needed[loc.id]>0 then
        rows[#rows+1]={M.icon(loc.icon)..item(loc.id).."    •    Locked",
          slotLabel(loc,containers,first).."    •    Stack of "..loc.count,link=loc.link}
      end
    end
    local stillShort=0
    for _,left in pairs(needed) do if left>0 then stillShort=stillShort+1 end end
    if #rows==1 then rows[2]={"No matching bank stacks","Check the saved transfer list for other sources."} end
    return rows,title.."    •    "..stillShort.." still short after bank"..counts,
      "Pick quantities are capped at the shortage. Shift-click to outline with the list open."
  end

  local function bank(v)
    if bankPick then return bankPickRows(v) end
    if bankItem then return bankLocations(v) end
    local list=keys("bank")
    if not who or not roster[who] or not roster[who].bank then who=list[1] end
    local s=roster[who]
    local rows={{"Save main bank and character","Open your bank first. Includes bank bags when slot IDs are available. Mail and guild storage excluded.",function()
      local k=M.captureBank()
      if not k then M.say("Open the bank out of combat and wait for items to load. No bank scan saved."); return end
      who=k; v.page=1
    end}}
    if s then
      rows[2]={who,"Click to change character    •    "..s.bankTime,function() who=cycle(list,who); v.page=1 end}
      local ids={}
      for id in pairs(s.bank) do ids[#ids+1]=id end
      table.sort(ids)
      for _,id in ipairs(ids) do
        local action=who==M.altKey() and function() openBankItem(id) end or nil
        rows[#rows+1]={item(id).."    ×"..s.bank[id],"#"..id.."    •    Carried at last bag scan "..(s.items and (s.items[id] or 0) or "?"),
          action,action and "Click to see current bank locations."}
      end
      if #ids==0 then rows[3]={"No items recorded","Check the bank pane and scan again if necessary."} end
    end
    if bankOpen and M.active.pack then
      table.insert(rows,2,{"Live bank pick list","See bank slots for all priority shortages.",function() openBankPick() end})
    end
    return rows,"Character bank    •    "..#list.." saved","Manual snapshot only. Forget the character under Alts to clear its stored data."
  end
  local function gear(v)
    local list=keys("worn")
    if #list==0 then return {{"Save an equipped character","Click to open Alts.",go(M.hubOpen,1)}},"Loadouts" end
    if not roster[who] or not roster[who].worn then who=list[1] end
    if not roster[compare] or not roster[compare].worn or compare==who then compare=cycle(list,who) end
    local a,b=roster[who],roster[compare]
    local rows={{"A    "..M.classBadge(a.class,who),"Click to change    •    "..a.wornTime,function() who=cycle(list,who); v.page=1 end}}
    if #list>1 then
      rows[2]={"B    "..M.classBadge(b.class,compare),"Click to change    •    "..b.wornTime,function()
        repeat compare=cycle(list,compare) until compare~=who
        v.page=1
      end}
    else b=nil end
    local function describe(entry)
      return entry and item(entry.id).."   ["..(entry.level or "?").."]" or "No reading"
    end
    for i,slot in ipairs(slots) do
      local x,y=a.worn[i],b and b.worn[i]
      if x or y then
        local delta=x and y and x.level and y.level and ("    •    A − B  %+.0f"):format(x.level-y.level) or ""
        rows[#rows+1]={slot..delta,"A   "..describe(x)..(b and "    /    B   "..describe(y) or ""),
          x and M.active.plan and function() M.addWish(x.id,slot.." on "..who); go(M.hubOpen,5)() end}
      end
    end
    return rows,"Equipped item levels    •    "..#list.." saved characters","Click to wishlist A's item. Item level alone does not predict a stat upgrade."
  end
  function M.transferPlan(short,liveBank)
    local result={}
    local me=M.altKey()
    if not me then return result end
    local realm=me:match("^[^-]+%-(.+)$")
    local owners=keys("when")
    for id,want in pairs(short) do
      local left=want
      local lines,sources={},{}
      local function allocate(k,counts,stamp,kind)
        local n=math.min(left,counts and counts[id] or 0)
        if n>0 then
          lines[#lines+1]=k.."   "..kind.." ×"..n.."   "..(stamp or "?")
          sources[#sources+1]={owner=k,kind=kind,qty=n,stamp=stamp or "Unknown date"}
          left=left-n
        end
      end
      if liveBank then allocate(me,liveBank,"Live count","Bank")
      elseif roster[me] then allocate(me,roster[me].bank,roster[me].bankTime,"Bank") end
      for _,k in ipairs(owners) do
        if k~=me and k:match("^[^-]+%-(.+)$")==realm then
          local s=roster[k]
          allocate(k,s.items,s.bagTime,"Bags")
          allocate(k,s.bank,s.bankTime,"Bank")
        end
      end
      result[#result+1]={id=id,want=want,left=left,lines=lines,sources=sources}
    end
    table.sort(result,function(a,b) return a.id<b.id end)
    return result
  end
  local function transferSwitch(v)
    local mode=transferMode=="priority" and "Priority supplies" or "Crafting supplies"
    return {"Transfer plan    •    "..mode,"Click to switch between crafting and priority supply shortages.",function()
      transferMode=transferMode~="priority" and "priority" or nil
      transferSource=nil
      v.page=1
    end}
  end

  local function priorityTransfers(v)
    local rows={transferSwitch(v)}
    local title="Priority transfers"
    if not M.active.pack then
      rows[2]={"Enable Bag Desk","Read carried counts and supply goals to build a pick list."}
      return rows,title
    end
    local short,unknown=priorityShortages()
    local groups,uncovered={},{}
    for _,plan in ipairs(M.transferPlan(short)) do
      for _,source in ipairs(plan.sources or {}) do
        local key=source.owner.."|"..source.kind
        local group=groups[key]
        if not group then
          group={name=source.owner,kind=source.kind,stamp=source.stamp,lines={},total=0}
          groups[key]=group
        end
        group.lines[#group.lines+1]={id=plan.id,qty=source.qty}
        group.total=group.total+source.qty
      end
      short[plan.id]=plan.left
    end
    for id,qty in pairs(short) do
      if qty>0 then uncovered[#uncovered+1]={id=id,qty=qty} end
    end
    table.sort(uncovered,function(a,b) return a.id<b.id end)

    if transferSource then
      local group=groups[transferSource]
      local isUncovered=transferSource=="uncovered"
      local lines=isUncovered and uncovered or group and group.lines
      local label=group and (group.name.."    •    "..group.kind)
        or isUncovered and "Uncovered priority supplies" or "Saved source no longer needed"
      rows[1]={"Back to transfer sources",label,function() transferSource=nil; v.page=1 end}
      local live=group and group.kind=="Bank" and group.name==M.altKey()
      if live and bankOpen then
        rows[#rows+1]={"Live bank pick list","Find all priority shortages in the open bank.",function() openBankPick(4) end}
      end
      local firstItem=#rows+1
      for _,line in ipairs(lines or {}) do
        local note=group and ("Pick up "..line.qty.."    •    Saved "..group.stamp) or ("Still need "..line.qty)
        local action=isUncovered and M.active.meter and M.routesOpen and go(M.routesOpen,{[line.id]=line.qty}) or nil
        if live then
          action=function() openBankItem(line.id,4) end
          note=note.."    •    Click for bank slots"
        end
        rows[#rows+1]={item(line.id),note,action,nil,link="item:"..line.id}
      end
      if #rows<firstItem then
        rows[#rows+1]={"No remaining items here","Return to the sources to review updated quantities."}
      end
      return rows,title,isUncovered and "Click an uncovered item for saved farm options when Session Meter is enabled."
        or "Verify the saved stock on that character before moving items."
    end

    local current=M.altKey()
    local keys={}
    for key in pairs(groups) do keys[#keys+1]=key end
    table.sort(keys,function(a,b)
      local x,y=groups[a],groups[b]
      if (x.name==current)~=(y.name==current) then return x.name==current end
      if x.name~=y.name then return x.name<y.name end
      return x.kind<y.kind
    end)
    for _,key in ipairs(keys) do
      local group=groups[key]
      rows[#rows+1]={group.name.."    •    "..group.kind,
        ("%d item types    •    %d units    •    Saved %s"):format(#group.lines,group.total,group.stamp),
        function() transferSource=key; v.page=1 end}
    end
    if #uncovered>0 then
      rows[#rows+1]={"Uncovered priority supplies",#uncovered.." item types with units left to source.",
        function() transferSource="uncovered"; v.page=1 end}
    end
    if #keys==0 and #uncovered==0 then rows[#rows+1]={"No confirmed priority shortages","Use Bag Desk to review your priority goals."} end
    if bankOpen then
      rows[#rows+1]={"Refresh bank snapshot","Read this character's open bank and bags.",function()
        if not M.captureBank() then M.say("Open the bank outside combat and wait for items to load.") end
      end}
    end
    if transferReturn then rows[#rows+1]={"Back to Bag Desk","Review all priority goals.",go(transferReturn)} end
    return rows,title.."    •    "..unknown.." bag counts to check","Saved stock is a snapshot. Check the source before moving items."
  end

  local function transfers(v)
    local _,short,_,_,unknown,skipped=M.deskStock(db.base)
    local rows={transferSwitch(v),{db.base and "Base ingredients" or "Direct ingredients","Click to switch. Right-click for shopping targets.",function(mouse)
      if mouse=="RightButton" then go(M.craftOpen,4)() else db.base=not db.base; v.page=1 end
    end}}
    for _,r in ipairs(M.transferPlan(short)) do
      rows[#rows+1]={item(r.id).."   •   Need "..r.want.."   •   Uncovered "..r.left,
        r.lines[1] or "No saved stock. Click to look for farms.",function()
          if r.left>0 then go(M.routesOpen,{[r.id]=r.left})() else go(M.hubOpen,2)() end
        end,table.concat(r.lines,"\n").."\nCheck stock dates, faction and binding before moving items.",progress=1-r.left/r.want}
    end
    if #rows==2 then rows[3]={"No confirmed shortages","Check /mrf stock for missing data and quantities."} end
    return rows,"Same realm    •    "..unknown.." unknown counts or prices    •    "..skipped.." skipped plans",
      "Hover for the pick list. Saved stock can be stale. Nothing moves automatically."
  end
  local titles={"Overview","Bank","Loadouts","Transfers","PvP recap","Heatmap","Hunts"}
  local notes={"","Scan the main bank and compare carried stock.","Compare two saved outfits by slot.","Find crafting supplies on this realm.","Review rival spells and matchup history.","Map gathering clusters and estimate material time.","Group gear targets and prioritize unenchanted slots."}
  local function build(v)
    local t=v.tab
    v.layout:SetShown(t==1)
    v.layout:SetText(t==1 and v.edit and "Done" or "Edit cards")
    if t==1 then
      local rows={}
      for i=2,#titles do
        if v.edit or not db.cards[i] then
          rows[#rows+1]={M.icon(({134400,133784,132624,133633,132336,134269,134939})[i])..titles[i]..(v.edit and (db.cards[i] and "   •   Hidden" or "   •   Visible") or ""),
            notes[i],function() if v.edit then db.cards[i]=not db.cards[i] or nil else v.select(i) end end}
        end
      end
      if #rows==0 then rows[1]={"No cards selected","Choose Edit cards to restore them."} end
      return rows,v.edit and "Click a card to change visibility" or "Character shortcuts","The sidebar always shows every section. Card settings are per character."
    end
    v.edit=false
    if t==2 then return bank(v) end
    if t==3 then return gear(v) end
    if t==4 and transferMode=="priority" then return priorityTransfers(v) end
    if t==4 and not M.active.meter then
      return {transferSwitch(v),{"Enable Session Meter","Open Modules to enable crafting transfers.",go(M.toggle)}},"Transfers"
    end
    local dep=({[5]="pvp",[7]="plan"})[t]
    if dep and not M.active[dep] then return {{"Enable "..M.byID[dep].title,"Open Modules.",go(M.toggle)}},"Optional module" end
    if t==4 then return transfers(v) end
    return M.reportRows(v,go)
  end
  function M.centerOpen(i,mode,onReturn)
    transferMode,transferSource,transferReturn=mode,nil,onReturn
    bankItem,bankPick,bankReturn=nil,nil,nil
    if not view then
      view=M.sheet("Center","MRF   /   Operations center",titles,build)
      view.layout=M.btn(view.frame,16,52,112,"Edit cards",function()
        view.edit=not view.edit; view.layout:SetText(view.edit and "Done" or "Edit cards"); view.refresh()
      end)
      M.btn(view.frame,137,52,108,"Alts",go(M.hubOpen,1))
      M.btn(view.frame,252,52,108,"Field desk",go(M.deskOpen,1))
      M.btn(view.frame,367,52,108,"World atlas",go(M.worldOpen))
      M.btn(view.frame,482,52,111,"Reports",go(M.reviewOpen))
      M.btn(view.frame,276,489,101,"Hub",go(M.hubOpen))
      M.btn(view.frame,383,489,101,"Audit",go(M.auditOpen))
      M.btn(view.frame,490,489,101,"Refresh",view.refresh)
    end
    view.open(i or 1)
  end

  function M.bankPriorityPick()
    M.centerOpen(2)
    openBankPick()
  end

  function M.materialProjectBank()
    M.centerOpen(2)
    openBankPick(nil,"project")
  end

  function M.classKitBank()
    if not M.classKitShortages then return end
    M.centerOpen(2)
    openBankPick(nil,"kit")
  end

  function M.bankLocations(id)
    if not id or id<1 or id>99999999 then M.say("Enter a valid item ID."); return end
    M.centerOpen(2)
    openBankItem(id)
  end
end)
