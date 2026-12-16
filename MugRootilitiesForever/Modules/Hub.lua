local _,M=...
local R=M.read
M.file("home",function()
  local c=MRFCharacter
  MRFAccount.roster=MRFAccount.roster or {}
  local roster=MRFAccount.roster
  c.hub=c.hub or {wishes={},nodes={}}
  local db=c.hub
  local view,filter,confirm,enemy,query,locationItem,locationRefresh,locationSearch,targetEdit
  local function go(fn,...)
    local args={...}
    return function() view.frame:Hide(); fn(unpack(args)) end
  end
  local function gold(n) return n and ("%.2fg"):format(n/10000) or "?" end
  local function label(id) return R(C_Item and C_Item.GetItemInfo or GetItemInfo,id) or "Item #"..id end
  local function key()
    local name,realm=R(UnitFullName,"player")
    name=name or R(UnitName,"player")
    if not realm or realm=="" then realm=R(GetRealmName) end
    if name and realm and realm~="" then return name.."-"..realm end
  end
  M.altKey=key
  local function containers(ids,selection)
    local api=C_Container or {}
    if not (api.GetContainerItemInfo or GetContainerItemInfo) then return end
    local wanted=type(selection)=="table" and selection or selection and {[selection]=true}
    local items,locations={},wanted and {} or nil
    for i,bag in ipairs(ids) do
      local slots=R(api.GetContainerNumSlots or GetContainerNumSlots,bag)
      if not slots or (i==1 and slots==0) then return end
      for slot=1,slots do
        local id,n,link,icon,locked=M.containerSlotInfo(api,bag,slot)
        if issecretvalue and (issecretvalue(id) or issecretvalue(n)) then return end
        if not id then id=R(api.GetContainerItemID or GetContainerItemID,bag,slot) end
        if id then
          if type(id)~="number" or type(n)~="number" then return end
          items[id]=(items[id] or 0)+n
          if wanted and wanted[id] then
            locations[#locations+1]={id=id,bag=bag,slot=slot,count=n,link=link,icon=icon,locked=locked}
          end
        end
      end
    end
    return items,locations
  end
  M.scanContainers=containers
  function M.captureAlt()
    local k=key()
    if not k or R(InCombatLockdown) then return end
    local _,class=R(UnitClass,"player")
    local old=roster[k]
    local skills={}
    for _,s in ipairs(M.professionRows()) do skills[s.skill]={rank=s.rank,cap=s.cap} end
    local money=R(GetMoney)
    local level=R(UnitLevel,"player")
    local xp,cap=R(UnitXP,"player"),R(UnitXPMax,"player")
    local items=R(containers,{0,1,2,3,4})
    if not level or level<1 or not money then return end
    local stamp=R(date,"%Y-%m-%d %H:%M") or "Unknown time"
    roster[k]={level=level,class=class,xp=xp,cap=cap,money=money,when=stamp,
      change=old and money-old.money,levels=old and level-old.level,
      items=items or (old and old.items),bagTime=items and stamp or (old and old.bagTime),
      skills=next(skills) and skills or (old and old.skills) or {},
      skillTime=next(skills) and stamp or (old and old.skillTime),
      stale=not items,skillsStale=not next(skills) and old and next(old.skills)~=nil}
    local saved=roster[k]
    saved.bank=old and old.bank
    saved.bankTime=old and old.bankTime
    local worn=R(M.equipmentSnapshot)
    saved.worn=worn or (old and old.worn)
    saved.wornTime=worn and stamp or (old and old.wornTime)
    if M.noteWealth then M.noteWealth(k,money) end
    return true
  end
  local events=CreateFrame("Frame")
  events:RegisterEvent("PLAYER_LOGOUT")
  events:SetScript("OnEvent",function() if db.logout then M.captureAlt() end end)
  local function alts(v)
    local rows,total={},0
    for k,s in pairs(roster) do
      total=total+s.money
      local xp=s.xp and s.cap and s.cap>0 and ("    •    %.0f%% XP"):format(s.xp*100/s.cap) or ""
      local diff=s.change and ("    •    %+.2fg    •    %+d levels"):format(s.change/10000,s.levels) or ""
      local asking=confirm==k
      rows[#rows+1]={M.classBadge(s.class,k).."    •    Lv "..s.level.."    •    "..gold(s.money)..xp,
        asking and "Right-click again to forget this snapshot" or s.when..diff..(s.stale and "    •    Bags stale" or "")..(s.skillsStale and "    •    Skills stale" or ""),
        function(mouse)
          if mouse=="RightButton" then
            if confirm~=k then confirm=k; return end
            roster[k]=nil; confirm=nil
            if filter==k then filter=nil end
            if key()==k then db.logout=false end
          else
            if locationSearch or locationItem then query,locationSearch,locationItem,targetEdit=nil,nil,nil,nil end
            confirm=nil; filter=k; v.select(2)
          end
        end,nil,s.money,progress=s.xp and s.cap and s.cap>0 and s.xp/s.cap}
    end
    table.sort(rows,function(a,b) return a[5]>b[5] end)
    local title=#rows.." characters    •    "..gold(total).." recorded across realms"
    table.insert(rows,1,{"Save this character    •    On logout "..(db.logout and "on" or "off"),
      "Click for a local snapshot. Right-click toggles automatic updates for this character.",function(mouse)
        confirm=nil
        if mouse=="RightButton" then db.logout=not db.logout
        elseif not M.captureAlt() then M.say("Snapshot unavailable. Try again after loading or combat.") end
      end})
    table.insert(rows,2,{db.fold and "Show character cards" or "Hide character cards","Gold totals include all saved characters. The accent bar shows level progress.",function()
      db.fold=not db.fold
    end})
    if db.fold then while #rows>2 do table.remove(rows) end end
    return rows,title,"Click a character for bags. Right-click twice to forget. Changes compare the last two snapshots."
  end
  local function countNote(live,saved,stamp)
    if live~=nil then return live.." live" end
    if saved~=nil then return saved.." recorded    •    "..(stamp or "Date unavailable") end
    return "No readable count or snapshot"
  end

  local function currentStock()
    local player=M.altKey()
    local saved=player and roster[player]
    if R(InCombatLockdown) then return player,saved end
    return player,saved,R(containers,{0,1,2,3,4}),R(M.liveBankItems)
  end

  local function itemLocationInput(text)
    local clean=text:match("^%s*(.-)%s*$")
    local id=M.itemInputID(clean)
    if id and id>=1 and id<=99999999 then return "",id end
    if id or clean:find("|",1,true) then
      M.say("Enter an item name, valid item ID, or WoW item link.")
      return "",nil
    end
    return clean:gsub("[%c]",""):sub(1,60):lower()
  end

  local function supplyTargetRow(v,id,target)
    local manual=M.packManualTarget(id)
    local note=manual and ("Manual target "..manual) or "No manual target"
    if target then
      local remaining=M.packGoalRemaining(id,target)
      note=note.."    •    "..(remaining==nil and "Count unavailable" or remaining==0 and "Ready" or ("Short "..remaining))
    end
    local title="Supply target"..(M.shoppingPriority(id) and "    •    |cffffd477Priority|r" or "")
    local details=target and ("Effective target "..target.want.."    •    "..target.note) or "Set a target to track this item in Bag Desk."
    return {title,note,function(mouse)
      if mouse=="RightButton" then M.toggleShoppingPriority(id)
      else
        targetEdit=true
        v.targetInput:SetText(manual and tostring(manual) or "")
        v.select(2)
      end
    end,details.."\nClick to edit. Right-click to toggle priority."}
  end

  local function itemLocations(v)
    local id=locationItem
    local name,link,_,_,_,_,_,_,_,icon=R(C_Item and C_Item.GetItemInfo or GetItemInfo,id)
    name=name or ("Item #"..id)
    local target=M.active.pack and M.packTargets()[id]
    if targetEdit and M.active.pack then
      return {
        {M.icon(icon)..name,"Back to item locations",function() targetEdit=nil; v.select(2) end,link=link},
        supplyTargetRow(v,id,target),
        {"Manual supply target","Enter a quantity from 0 to 100,000. Use 0 to clear it."}
      },"Edit supply target","Provider targets still contribute to the effective Bag Desk goal."
    end
    local player,saved,bags,bank=currentStock()
    local bagCount=bags and (bags[id] or 0)
    local bankCount=bank and (bank[id] or 0)
    local savedBags=saved and saved.items and (saved.items[id] or 0)
    local savedBank=saved and saved.bank and (saved.bank[id] or 0)
    local rows={
      {M.icon(icon)..name.."    •    #"..id,locationSearch and "Back to item search" or "Back to saved bag search",function() locationItem=nil; v.select(2) end,link=link},
      {"Your carried bags",countNote(bagCount,savedBags,saved and saved.bagTime),
        M.active.pack and go(M.packOpen,6,tostring(id)) or nil,"Click to find stacks in Bag Desk."},
      {"Your bank",countNote(bankCount,savedBank,saved and saved.bankTime),
        M.bankLocations and go(M.bankLocations,id),"Click for live slots while your bank is open."}
    }
    if M.active.pack then rows[#rows+1]=supplyTargetRow(v,id,target) end
    local need=target and M.packGoalRemaining(id,target)
    if need and need>0 then
      rows[#rows+1]={"Plan shortage","Review stock, vendor prices and farm estimates for "..need.." remaining.",
        go(M.supplyRunOpen,2,id,v.resume)}
    end
    if M.active.meter and M.itemDropOpen then
      rows[#rows+1]={"Creature drop sources","Review recorded pickups and possible QuestieDB drops.",
        go(M.itemDropOpen,id,v.resume)}
    end
    local owners={}
    for character,snapshot in pairs(roster) do
      if character~=player then
        local carried=snapshot.items and (snapshot.items[id] or 0)
        local bank=snapshot.bank and (snapshot.bank[id] or 0)
        if (carried or 0)>0 or (bank or 0)>0 then
          local note=("Bags %s    •    Bank %s"):format(carried or "?",bank or "?")
          owners[#owners+1]={character,note,nil,
            "Bags: "..countNote(nil,carried,snapshot.bagTime).."\nBank: "..countNote(nil,bank,snapshot.bankTime)}
        end
      end
    end
    table.sort(owners,function(a,b) return a[1]<b[1] end)
    for _,row in ipairs(owners) do rows[#rows+1]=row end
    if #owners==0 then rows[#rows+1]={"No other saved matches","Capture character and bank snapshots to add sources."} end
    return rows,"Item locations    •    Bags and bank","Refresh to rescan. Hover for snapshot dates. Check binding and realm before transferring."
  end

  local function searchLocations(v)
    if not query or query=="" then
      return {{"Find an item","Enter part of its name, an item ID, or an item link."}},"Search bags and bank"
    end
    local player,saved,bags,bank=currentStock()
    local stock={}
    local function add(items,field)
      for id,n in pairs(items or {}) do
        if type(id)=="number" and type(n)=="number" and n>0 then
          local row=stock[id] or {bags=0,bank=0}
          row[field]=row[field]+n
          stock[id]=row
        end
      end
    end
    add(bags or (saved and saved.items),"bags")
    add(bank or (saved and saved.bank),"bank")
    for character,snapshot in pairs(roster) do
      if character~=player then
        add(snapshot.items,"bags")
        add(snapshot.bank,"bank")
      end
    end
    local rows,uncached={},0
    for id,count in pairs(stock) do
      local name,link,_,_,_,_,_,_,_,icon=R(C_Item and C_Item.GetItemInfo or GetItemInfo,id)
      if not name then uncached=uncached+1
      elseif name:lower():find(query,1,true) then
        rows[#rows+1]={M.icon(icon)..name.."    •    #"..id,
          ("Bags %d    •    Bank %d"):format(count.bags,count.bank),function()
            locationItem=id; v.select(2)
          end,"Totals include recorded sources. Click for live counts and snapshot dates.",link=link,name=name,id=id}
      end
    end
    table.sort(rows,function(a,b) if a.name==b.name then return a.id<b.id end return a.name<b.name end)
    local top=#rows==1 and "1 matching item" or (#rows.." matching items")
    if uncached>0 then top=top.."    •    "..uncached..(uncached==1 and " name unavailable" or " names unavailable") end
    if #rows==0 then rows[1]={"No matching item names","Try a shorter name or enter the exact item ID or link."} end
    return rows,top,"Totals use readable or saved counts. Use Refresh to rescan and load item names."
  end

  local function inventory(v)
    if v.tab==2 and locationItem then return itemLocations(v) end
    if v.tab==2 and locationSearch then return searchLocations(v) end
    local trades=v.tab==3
    local grouped,rows={},{}
    for k,s in pairs(roster) do
      if not filter or filter==k then
        local records=trades and (s.skills or {}) or s.items
        for id,n in pairs(records or {}) do
          local r=grouped[id] or {total=0,owners={},best=0}
          grouped[id]=r
          if trades then
            r.best=math.max(r.best,n.rank)
            r.owners[#r.owners+1]=k.."   "..n.rank.." / "..n.cap.."   "..(s.skillTime or s.when)..(s.skillsStale and " (stale)" or "")
          else
            r.total=r.total+n
            r.owners[#r.owners+1]=k.."   ×"..n.."   "..(s.bagTime or "?")
          end
        end
      end
    end
    for id,r in pairs(grouped) do
      table.sort(r.owners)
      local title=trades and id.."    •    Best "..r.best or label(id).."    •    ×"..r.total.."    •    #"..id
      if trades or not query or tostring(id)==query or label(id):lower():find(query,1,true) then
        rows[#rows+1]={title,r.owners[1]..(#r.owners>1 and "    + "..(#r.owners-1).." more" or ""),
          not trades and function() locationItem=id; v.select(2) end or nil,
          table.concat(r.owners,"\n"),trades and r.best or r.total}
      end
    end
    table.sort(rows,function(a,b) if a[5]==b[5] then return a[1]<b[1] end return a[5]>b[5] end)
    table.insert(rows,1,{(filter or "All saved characters")..(not trades and query and "    •    "..query or ""),"Click to clear. Right-click to pick a character. Search with /mrf find name or ID.",function(mouse)
      if mouse=="RightButton" then v.select(1)
      else
        filter=nil
        if not locationSearch then query=nil end
      end
    end})
    if #rows==1 then rows[2]={"No matching records","Open your bags or skills and save a snapshot on the Alts tab."} end
    return rows,trades and "Profession coverage" or "Saved carried bags",
      trades and "Hover for saved skill ranks and snapshot dates." or "Click an item for bag and bank locations. Hover for saved owners and dates."
  end

  local scopes={"All","World","BG / arena"}
  local scope,limit=1,10
  local function timeline(v)
    local p=c.pvp
    local list,groups={},{}
    local k,d,oldK,oldD=0,0,0,0
    for _,e in ipairs(p.stats.recent) do
      if (not enemy or enemy==e.guid) and (scope==1 or e.mode==(scope==2 and "world" or "bg")) then
        list[#list+1]=e
        if #list<=limit then
          if e.kind=="k" then k=k+1 else d=d+1 end
          if e.guid then
            local g=groups[e.guid] or {name=e.name,class=e.class,k=0,d=0}
            groups[e.guid]=g; g[e.kind]=g[e.kind]+1
          end
        elseif #list<=limit*2 then
          if e.kind=="k" then oldK=oldK+1 else oldD=oldD+1 end
        end
      end
    end
    local other=#list>=limit*2 and ("Previous "..limit.."    •    "..oldK.." K / "..oldD.." D") or "Need "..(limit*2).." results for an equal previous window"
    local rows={{scopes[scope].."    •    Last "..math.min(limit,#list).."    •    "..k.." K / "..d.." D",other,function(mouse)
      if mouse=="RightButton" then limit=limit==10 and 20 or limit==20 and 5 or 10 else scope=scope%3+1 end
    end}}
    if enemy then
      rows[2]={"Clear opponent filter","Return to all rivals.",function() enemy=nil; v.select(4) end}
    else
      local repeats={}
      for guid,g in pairs(groups) do
        if g.d>=2 then
          repeats[#repeats+1]={"Repeat threat    •    "..M.classBadge(g.class,g.name or "?"),g.k.." K / "..g.d.." D    •    Click to isolate this rival.",function() enemy=guid; v.select(4) end,nil,g.d}
        end
      end
      table.sort(repeats,function(a,b) return a[5]>b[5] end)
      for _,r in ipairs(repeats) do rows[#rows+1]=r end
    end
    for i=1,math.min(#list,limit) do
      local e=list[i]
      local rival=p.rivals[e.guid]
      rows[#rows+1]={(e.kind=="k" and "|cff98d97bKill|r" or "|cffff8787Death|r").."    "..M.classBadge(e.class,e.name or "?").."    •    "..(e.when or "?"),
        (e.zone or "?").."    •    "..(e.spell or e.race or "Unknown")..(e.revenge and "    •    Revenge" or ""),function(mouse)
          if mouse=="RightButton" and rival then go(M.rivalOpen,rival)() else enemy=e.guid; v.select(4) end
        end}
    end
    return rows,"Personal results    •    "..#list.." matching    •    Click summary for mode, right-click for size",
      "Click a result to filter. Right-click for retained profiles. Unattributed deaths are excluded."
  end

  local mode,wishFilter=1,1
  local wishFilters={"All targets","To collect","On hand","Completed"}
  local wishStates={"Missing","Count unavailable","On hand","Completed"}
  function M.addWish(id,detail,zone,provider)
    id=tonumber(id)
    if not id or id<=0 or id>99999999 or id%1~=0 then return end
    local count=0
    for _ in pairs(db.wishes) do count=count+1 end
    if count>=40 and not db.wishes[id] then M.say("Wishlist full. Remove an item first."); return end
    local entry=db.wishes[id]
    if not entry then
      db.wishes[id]={detail=detail or "Added by item ID",zone=zone,provider=provider}
      R(C_Item and C_Item.RequestLoadItemDataByID,id)
    elseif detail and (provider=="Dungeon Journal" or entry.detail=="Added by item ID") then
      entry.detail,entry.zone,entry.provider=detail,zone,provider
    end
    mode=1
    return true
  end
  local function wishlist(v)
    local rows={{({"Saved targets","GearQuest hunts","Bag upgrades"})[mode].."    •    Click to cycle",
      "Use /mrf wish with an item ID or link. Click a hunt or bag item to save it.",function() mode=mode%3+1; v.select(5) end}}
    v.wishFilter:SetShown(mode==1)
    v.refreshButton:SetShown(mode~=1)
    v.wishFilter:SetText(wishFilters[wishFilter])
    if mode==1 then
      local targets,counts={},{0,0,0,0}
      for id,w in pairs(db.wishes) do
        local count=R(C_Item and C_Item.GetItemCount or GetItemCount,id,false)
        local state=w.done and 4 or type(count)~="number" and 2 or count>0 and 3 or 1
        counts[state]=counts[state]+1
        if wishFilter==1 or (wishFilter==2 and state<=2) or wishFilter==state then
          local name,link,_,_,_,_,_,_,_,icon=R(C_Item and C_Item.GetItemInfo or GetItemInfo,id)
          targets[#targets+1]={id=id,wish=w,name=name or ("Item #"..id),link=link,icon=icon,state=state,count=count}
        end
      end
      table.sort(targets,function(a,b)
        if a.state~=b.state then return a.state<b.state end
        if a.name~=b.name then return a.name<b.name end
        return a.id<b.id
      end)
      local priority=c.gearAuto and M.talentPriority(M.scanTalents()) or c.gearPriority
      for _,target in ipairs(targets) do
        local id,w=target.id,target.wish
        local a,b=M.wishScores(id,priority)
        local compare=a and ("Leveling %+.1f    •    PvP %+.1f"):format(a,b) or "No cached comparison"
        local status=wishStates[target.state]
        if target.state==3 then status=status.." ×"..target.count end
        rows[#rows+1]={M.icon(target.icon)..target.name.."    •    "..status,
          (w.zone or "Source unspecified").."    •    "..compare,function(mouse)
            if mouse=="RightButton" then db.wishes[id]=nil
            elseif R(IsShiftKeyDown) then w.done=not w.done or nil
            elseif w.provider=="Dungeon Journal" and M.openDungeonItemSource then
              if M.openDungeonItemSource(id) then v.frame:Hide() end
            else go(M.gearOpen,5)() end
          end,(w.detail or "Source unspecified").."\n"..compare.." against equipped gear. Verify restrictions and bonuses.",link=target.link}
      end
      if #targets==0 then rows[2]={"No matching targets","Change the filter or save an item to Wishlist."} end
      local total=counts[1]+counts[2]+counts[3]+counts[4]
      return rows,("Wishlist %d / 40    •    %d missing    •    %d unknown    •    %d on hand    •    %d complete"):format(total,unpack(counts)),
        "Click for source. Shift-click to toggle completion. Right-click to remove."
    else
      local candidates
      if mode==2 then candidates=M.trackedGear()
      else local _,_,list=M.gearAdvice(1); candidates=list end
      for _,r in ipairs(candidates) do
        rows[#rows+1]={r[1],r[2],r.id and function() M.addWish(r.id,r[4],r.zone); v.select(5) end,r[4]}
      end
    end
    return rows,"Wishlist    •    40 slots","Click an item to save it. Hover for source details."
  end
  local pages={alts,inventory,inventory,timeline,wishlist}
  local function build(v)
    local t=v.tab
    v.wishFilter:Hide()
    v.refreshButton:Show()
    local editing=t==2 and locationItem~=nil and targetEdit==true and M.active.pack==true
    local searching=t==2 and locationSearch==true and not editing
    v.fieldDesk:SetShown(not (searching or editing))
    v.center:SetShown(not (searching or editing))
    v.locationInput:SetShown(searching)
    v.locationGo:SetShown(searching)
    v.targetInput:SetShown(not not editing)
    v.targetSave:SetShown(not not editing)
    if t==4 and not M.active.pvp or t==5 and not M.active.plan or t==7 and not M.active.meter then
      return {{"Enable "..(t==4 and "PvP" or t==5 and "Class Planner" or "Meter"),"Open Modules to enable this view.",go(M.toggle)}},"Optional module"
    end
    if t>=6 then return M.harvestRows(v,go) end
    return pages[t](v)
  end
  function M.refreshItemLocations()
    if not view or view.tab~=2 or not view.frame:IsVisible() or not locationItem or locationRefresh then return end
    if not (C_Timer and C_Timer.After) then view.refresh(); return end
    locationRefresh=true
    C_Timer.After(.15,function()
      locationRefresh=false
      if view.tab==2 and locationItem and view.frame:IsVisible() then view.refresh() end
    end)
  end

  function M.hubOpen(i,search,item,searching)
    if not view then
      view=M.sheet("Hub","MRF   /   Adventure hub",{"Alts","Bags","Trades","Timeline","Wishlist","Harvest","Yields"},build)
      view.fieldDesk=M.btn(view.frame,276,489,101,"Field desk",go(M.deskOpen))
      view.center=M.btn(view.frame,383,489,101,"Center",go(M.centerOpen))
      view.locationInput=M.entry(view.frame,280,489,141,512)
      local function find()
        query,locationItem=itemLocationInput(view.locationInput:GetText())
        view.locationInput:SetText(locationItem and tostring(locationItem) or query)
        view.locationInput:ClearFocus()
        view.select(2)
      end
      view.locationInput:SetScript("OnEnterPressed",find)
      view.locationGo=M.btn(view.frame,427,489,57,"Find",find)
      view.targetInput=M.entry(view.frame,280,489,124,6)
      local function saveTarget()
        local amount=tonumber(view.targetInput:GetText():match("^%s*(%d+)%s*$"))
        if not targetEdit or not M.setPackTarget(locationItem,amount) then
          M.say("Enter a whole quantity from 0 to 100,000.")
          return
        end
        targetEdit=nil
        view.targetInput:ClearFocus()
        view.select(2)
      end
      view.targetInput:SetScript("OnEnterPressed",saveTarget)
      view.targetSave=M.btn(view.frame,411,489,73,"Save target",saveTarget)
      view.refreshButton=M.btn(view.frame,490,489,101,"Refresh",view.refresh)
      view.wishFilter=M.btn(view.frame,490,489,101,wishFilters[1],function()
        wishFilter=wishFilter%#wishFilters+1; view.select(5)
      end)
      local refresh=CreateFrame("Frame")
      for _,event in ipairs({"GET_ITEM_INFO_RECEIVED","BAG_UPDATE_DELAYED","PLAYER_EQUIPMENT_CHANGED"}) do refresh:RegisterEvent(event) end
      refresh:SetScript("OnEvent",function(_,event,id)
        if event=="GET_ITEM_INFO_RECEIVED" and id==locationItem then M.refreshItemLocations() end
        if view.frame:IsVisible() and view.tab==5 and mode==1 and (event~="GET_ITEM_INFO_RECEIVED" or db.wishes[id]) then view.refresh() end
      end)
    end
    filter,confirm,enemy,query,locationItem,locationSearch,targetEdit=nil,nil,nil,search,item,searching,nil
    if locationSearch then view.locationInput:SetText(item and tostring(item) or search) end
    mode,wishFilter=1,1
    view.open(i or 1)
  end

  function M.itemLocationSearch(text)
    local search,id=itemLocationInput(text)
    M.hubOpen(2,search,id,true)
  end
end)
