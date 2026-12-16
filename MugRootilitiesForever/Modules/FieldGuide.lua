local _,M=...
M.file("plan",function()
  local R=M.read
  local name,id=UnitClass("player")
  local roles={
    HUNTER={"Send the pet first and let it establish threat.","Keep Auto Shot running. Use Arcane Shot between shots and save mana on short pulls.","Keep Multi-Shot away from controlled enemies. Recall the pet before a skip.",Damage="Start at range and use your Marksmanship shot window after the tank establishes threat."},
    WARRIOR={"Charge when the path is safe. Pool rage before the next pull.","Use Overpower when available and prioritize Mortal Strike once learned.","Check stance and shield requirements before agreeing to interrupt.",Tank="Open in Defensive Stance. Spread threat with Sunder Armor and keep Shield Block available."},
    MAGE={"Open at range with Frostbolt. Keep room to kite.","Use Frost Nova for space and avoid breaking nearby Polymorph.","Assign Counterspell and prepare water for the group.",Damage="Use Fireball on sustained targets. Save Fire Blast for movement or a finish."},
    WARLOCK={"Send your demon, then apply Corruption if the target will live long enough.","Refresh persistent damage near expiry. Drain Life when recovering health.","Check shards, summon assignment and pet stance before moving.",Damage="Use Shadow Bolt between effects and watch threat before committing to burst."},
    PALADIN={"Choose a seal and an aura before engaging.","Keep melee uptime. Judge when the effect is useful and leave mana for a heal.","Coordinate blessings and confirm dispel duty.",Tank="Check Righteous Fury and your shield. Use Consecration away from controlled targets.",Healer="Use Flash of Light for steady damage. Reserve Holy Light for larger incoming hits."},
    PRIEST={"Open with Mind Blast when safe, then apply Shadow Word: Pain.","Use Mind Flay for pressure and a wand to conserve mana.","Discuss shields with the tank and confirm dispel assignments.",Healer="Plan a heal before the hit lands. Use Renew for steady pressure and reserve shields for spikes."},
    SHAMAN={"Refresh Lightning Shield and your weapon imbue before pulling.","Use Stormstrike when learned. Keep a shock available for interrupts.","Check totem range and recall risks before moving.",Healer="Use Healing Wave for planned damage and a faster heal for sudden drops. Watch totem range."},
    ROGUE={"Open from stealth when practical and build combo points.","Use Slice and Dice on longer fights and Eviscerate to finish.","Reserve energy for Kick and confirm Sap targets.",PvP="Choose a control opener. Preserve energy for Kick or Kidney Shot and plan a reset."},
    DRUID={"Choose Cat for damage or Bear for tougher pulls.","Build combo points in Cat. Use a finisher before switching targets.","Confirm form, healing backup and resurrection supplies.",Healer="Use Rejuvenation for predictable damage and time Healing Touch for the next heavy hit."}}
  local hp={{1,118},{3,858},{12,929},{21,1710},{35,3928},{45,13446}}
  local mana={{5,2455},{14,3385},{22,3827},{31,6149},{41,13443},{49,13444}}
  local notes={
    {"Maraudon","Princess Theradras","Give melee space to move out during Dust Field. Recall pets if they are taking damage."},
    {"Scarlet Monastery","Herod","Move out of Whirlwind. Avoid pulling extra targets while repositioning."},
    {"Scarlet Monastery","Whitemane","Assign an interrupt for healing and keep a backup ready."},
    {"Razorfen Downs","Ragglesnout","Watch for a heal and assign an interrupt before pulling."},
    {"Gnomeregan","Electrocutioner 6000","Plan interrupts for Chain Bolt and Megavolt."},
    {"Blackrock Spire","Pyroguard Emberseer","Use the activation delay to drink and assign positions. Check the LittleWigs warmup bar."}}
  local journalAliases={
    ["Ragefire Chasm"]="rfc",["The Deadmines"]="deadmines",["Wailing Caverns"]="wc",
    ["Shadowfang Keep"]="sfk",["Blackfathom Deeps"]="bfd",["Gnomeregan"]="gnomer",
    ["Scarlet Monastery: Graveyard"]="smgy",["Scarlet Monastery: Library"]="smlib",
    ["Scarlet Monastery: Armory"]="smarm",["Scarlet Monastery: Cathedral"]="smcath",
    ["Razorfen Kraul"]="rfk",["Razorfen Downs"]="rfd",["Uldaman"]="ulda",["Zul'Farrak"]="zf",
    ["Maraudon"]="mara",["Sunken Temple"]="st",["Blackrock Depths"]="brd",
    ["Lower Blackrock Spire"]="lbrs",["Upper Blackrock Spire"]="ubrs",["Scholomance"]="scholo"
  }
  local view
  local kit=MRFCharacter.classSupplyKit or {}
  MRFCharacter.classSupplyKit=kit
  local kitLimit=12

  local function inspectKit()
    local entries,summary={},{total=#kit,short=0,ready=0,unknown=0,untracked=0}
    local goals=M.active.pack and M.packTargets() or {}
    local countItem=C_Item and C_Item.GetItemCount or GetItemCount
    for index,item in ipairs(kit) do
      local count=R(countItem,item,false)
      if type(count)~="number" then count=nil end
      local target=goals[item]
      local need=count and target and math.max(0,target.want-count)
      local state=not target and "untracked" or count==nil and "unknown" or need>0 and "short" or "ready"
      summary[state]=summary[state]+1
      entries[index]={id=item,count=count,target=target,need=need,state=state,
        priority=M.active.pack and M.shoppingPriority(item)}
    end
    return entries,summary
  end

  function M.classKitReadiness()
    local _,summary=inspectKit()
    return summary
  end

  function M.classKitShortages()
    local entries,summary=inspectKit()
    local needed={}
    for _,entry in ipairs(entries) do
      if entry.state=="short" then needed[entry.id]=entry.need end
    end
    return needed,summary.unknown
  end

  local function kitRows(v)
    local rows={}
    for index,entry in ipairs(inspectKit()) do
      local item,count,target=entry.id,entry.count,entry.target
      local name,link,_,_,_,_,_,_,_,icon=R(C_Item and C_Item.GetItemInfo or GetItemInfo,item)
      local note=count~=nil and (count.." carried") or "Carried count unavailable"
      if target then
        note=note.."    •    Target "..target.want
        if count~=nil then
          note=note.."    •    "..(count<target.want and ("Short "..(target.want-count)) or "Ready")
        end
      end
      rows[#rows+1]={M.icon(icon)..(name or ("Item #"..item))..(entry.priority and "    •    |cffffd477Priority|r" or ""),note,function(mouse)
        if mouse=="RightButton" then table.remove(kit,index)
        elseif M.active.pack and R(IsShiftKeyDown) then M.toggleShoppingPriority(item)
        elseif M.active.home then v.frame:Hide(); M.itemLocationSearch(tostring(item)) end
      end,"Click for Item Locations. Shift-click for priority. Right-click to remove from the kit.",link=link,
        progress=target and count and math.min(1,count/target.want)}
    end
    if #rows==0 then rows[1]={"No supplies in this kit","Paste an item link or enter an item ID to add it."} end
    return rows,M.classBadge(id,name).."    •    Supply kit    •    "..#kit.." / "..kitLimit,
      "Targets come from Bag Desk. Removing a kit item preserves its target and priority."
  end

  local function restockRows(v)
    local entries,summary=inspectKit()
    local rows={{"Supply kit contents","Review carried items or add a new one.",function() v.select(6) end}}
    local top=M.classBadge(id,name).."    •    Kit restock"
    if not M.active.pack then
      rows[2]={"Enable Bag Desk","Kit restock uses its item targets and shopping priority."}
      return rows,top
    end
    local selection={}
    for _,entry in ipairs(entries) do
      if entry.state=="short" then selection[entry.id]=true end
    end
    local bank=next(selection) and R(M.liveBankPickStock,selection)
    local needs,total,quoted,toSource={},0,0,0
    local actionable={}
    local rank={short=1,unknown=2,untracked=3}
    for _,entry in ipairs(entries) do
      if entry.state~="ready" then actionable[#actionable+1]=entry end
      if entry.state=="short" then
        entry.bank=bank and math.min(entry.need,bank[entry.id] or 0)
        entry.left=entry.need-(entry.bank or 0)
        if entry.left>0 then
          needs[entry.id]=entry.left
          toSource=toSource+1
          local price=M.active.meter and R(M.marketPrice,entry.id)
          if price then total,quoted=total+price*entry.left,quoted+1 end
        end
      end
    end
    if toSource>0 then
      local unpriced=toSource-quoted
      local estimate=quoted>0 and ("%.4fg auction subtotal"):format(total/10000) or "No cached auction estimates"
      if quoted>0 and unpriced>0 then estimate=estimate.."    •    "..unpriced.." unpriced" end
      rows[#rows+1]={M.active.meter and "Farm kit shortages" or "Kit shortages",estimate,M.active.meter and function()
        v.frame:Hide()
        M.routesOpen(needs)
      end or nil,bank and "Uses shortages after available bank stock. Prices are cached Auctionator quotes."
        or "Uses confirmed shortages in carried bags. Prices are cached Auctionator quotes."}
    elseif summary.short>0 then
      rows[#rows+1]={"Bank covers kit shortages","Open Bank pick to locate the stacks."}
    elseif #entries>0 and #actionable==0 then
      rows[#rows+1]={"Kit targets met","All kit items have reached their carried targets."}
    elseif #entries==0 then
      rows[#rows+1]={"No supplies in this kit","Add items in the Supply kit tab."}
    end
    table.sort(actionable,function(a,b)
      if a.state~=b.state then return rank[a.state]<rank[b.state] end
      local p,q=not not a.priority,not not b.priority
      if p~=q then return p end
      return a.id<b.id
    end)
    for _,entry in ipairs(actionable) do
      local item=entry.id
      local name,link,_,_,_,_,_,_,_,icon=R(C_Item and C_Item.GetItemInfo or GetItemInfo,item)
      local label=M.icon(icon)..(name or ("Item #"..item))
      if entry.priority then label=label.."    •    |cffffd477Priority|r" end
      local note=entry.state=="short" and ("Short %d    •    %d / %d carried"):format(entry.need,entry.count,entry.target.want)
        or entry.state=="unknown" and ("Carried count unavailable    •    Target "..entry.target.want) or "Set a Bag Desk target"
      if entry.bank and entry.bank>0 then
        note=note..("    •    Bank %d    •    Left %d"):format(entry.bank,entry.left)
      end
      local action
      if entry.state=="short" then
        action=function() v.frame:Hide(); M.supplyRunOpen(2,item,v.resume,"Kit restock") end
      elseif M.active.home then
        action=function() v.frame:Hide(); M.itemLocationSearch(tostring(item)) end
      end
      rows[#rows+1]={label,note,action,note.."\n"..(entry.state=="short" and "Click for Supply Run." or "Open Item Locations to review the target."),link=link}
    end
    top=top..("    •    %d short    •    %d ready    •    %d to check"):format(summary.short,summary.ready,summary.unknown+summary.untracked)
    return rows,top,bank and "Open Bank pick to collect supplies. Farm and auction estimates use the remaining shortages."
      or "Select a shortage for Supply Run. Open your bank to include its live stock."
  end

  local function build(v)
    local kitTab=v.tab==6
    local restock=v.tab==7
    v.kitRestock:SetShown(kitTab)
    v.kitBank:SetShown(not not (restock and M.active.home and M.active.pack))
    v.planner:SetShown(not kitTab and not restock)
    v.refreshButton:SetShown(not kitTab and not restock)
    v.kitInput:SetShown(kitTab)
    v.kitAdd:SetShown(kitTab)
    if kitTab then return kitRows(v) end
    if restock then return restockRows(v) end
    local role=M.levelPath and M.levelPath.role or "Solo"
    local p=roles[id]
    local list={}
    v.planner:SetText(v.tab==3 and "Review loot" or "Planner")
    v.refreshButton:SetText(v.tab==3 and "Loot targets" or "Refresh")
    local top=M.classBadge(id,name).."    •    "..role.."    •    Level "..UnitLevel("player")
    local footer="Suggestions follow the previewed build. Check trained ranks, form and group assignments."
    local function row(title,detail,fn) list[#list+1]={title,detail,fn,detail} end
    local function link(fn) return function() v.frame:Hide(); fn() end end
    if v.tab==1 then
      row("Preparation",p[1])
      row(role.." priorities",p[role] or p[2])
      row("Group play",p[3])
      row("Change role",M.levelPath and M.levelPath.title or "View builds",link(M.buildOpen))
      row("Training","Review class priorities and visible trainer offers.",link(function() M.buildOpen(4) end))
      row("Equipment","Compare gear and enchants for your current talents.",link(M.gearOpen))
    elseif v.tab==2 then
      local function supply(title,levels)
        local item
        for _,choice in ipairs(levels) do if UnitLevel("player")>=choice[1] then item=choice[2] end end
        if not item then return end
        local n=R(C_Item and C_Item.GetItemCount or GetItemCount,item,false)
        local label=R(C_Item and C_Item.GetItemInfo or GetItemInfo,item) or "#"..item
        row(title.."    •    "..label.."    ×"..(n or "?"),"Click to track a minimum of five in Fieldbook. Larger goals stay intact.",function()
          if not M.active.goals then M.say("Enable Fieldbook for supply goals."); return end
          local goals=M.goals.db.goals
          goals[item]=math.max(5,tonumber(goals[item]) or 0); M.goals.refresh()
          M.say("Tracking "..label.."    ×"..goals[item])
        end)
      end
      supply("Healing",hp)
      if id~="WARRIOR" and id~="ROGUE" then supply("Mana",mana) end
      local free,low=R(M.supplies)
      row("Bag space and repairs",(free or "?").." free slots    •    Lowest durability "..(low or "?").."%")
      if id=="HUNTER" then
        local _,n,wrong=R(M.hunter.ammo and M.hunter.ammo.slot)
        row("Ammo    •    "..(n or "?"),wrong and "Check compatibility." or "Bring a reserve and check pet food before leaving town.")
        if M.hunterFoodReserve then
          local title,note=M.hunterFoodReserve()
          row(title,note,link(function() M.planOpen(4) end))
        end
      elseif id=="WARLOCK" and M.warlockSupplies then
        for _,supply in ipairs(M.warlockSupplies()) do
          row(M.icon(supply.icon)..supply.title,supply.note,link(function() M.planOpen(4) end))
        end
      end
      if M.active.meter then row("Shopping list","Compare known shortages with cached Auctionator prices.",link(M.economyOpen)) end
      footer="Counts cover only the suggested potion tier for your level. Check item restrictions."
    elseif v.tab==3 then
      local instance,kind=R(GetInstanceInfo)
      local inside=kind=="party" or kind=="raid"
      local place=inside and instance or nil
      local function external(icon,title,key,addon,args,hint)
        local available=type(SlashCmdList[key])=="function"
        row(M.icon(icon)..title,available and hint or ("Enable "..addon.." to use this shortcut."),function()
          if M.slash(key,args,addon) then v.frame:Hide() end
        end)
      end
      local free,durability=R(M.supplies)
      row(M.icon(134938)..(place or "Dungeon readiness"),("Bag slots %s    •    Durability %s"):format(
        free or "?",durability and (durability.."%") or "?"))
      row("Your assignment    •    "..role,p[3])
      local shortcut=place and journalAliases[place]
      external(134939,"Dungeon journal","FOREVERDUNGEONJOURNAL","ForeverDungeonJournal",shortcut or "",
        shortcut and ("Open "..place.." in the journal.") or "Browse dungeon bosses, loot and quests.")
      external(132161,"Find a group","LFGFOREVER","LFGForever","","Open your group finder.")
      external(134269,"Dungeon tracker","FOREVERDUNGEONJOURNAL","ForeverDungeonJournal","tracker","Show the current dungeon run when recorded.")
      external(133741,"Dungeon run log","FOREVERDUNGEONJOURNAL","ForeverDungeonJournal","log","Open the journal's saved dungeon runs.")
      row("Encounter reminders","Review the notes for your class and current instance.",function() v.select(5) end)
      footer="Dungeon data and group tools open in their respective addons."
    elseif v.tab==5 then
      local zone=R(GetInstanceInfo) or R(GetZoneText)
      row("Your assignment    •    "..role,p[3])
      for pass=1,2 do
        for _,a in ipairs(notes) do
          local here=zone and zone:find(a[1],1,true)
          if (pass==1)==(not not here) then row((here and "|cff9ad873Here|r    " or "")..a[1].."    •    "..a[2],a[3]) end
        end
      end
      footer="Selected encounter reminders from installed boss modules. Mechanics can vary on Forever."
    else
      if id=="HUNTER" or id=="WARLOCK" then
        local exists=R(UnitExists,"pet")
        local health,cap=R(UnitHealth,"pet"),R(UnitHealthMax,"pet")
        row(exists and (R(UnitName,"pet") or "Pet") or "No active pet",R(UnitIsDead,"pet") and "Revive or resummon before pulling." or
          health and cap and cap>0 and ("Health %.0f%%"):format(100*health/cap) or "Check pet availability.")
        if id=="HUNTER" then
          row("Diet and Growl","Review food compatibility, happiness and threat settings.",link(function() M.planOpen(4) end))
          if M.active.hunter then row("Hunter tools","Pet training and beast locations.",link(function() M.action("hunter") end)) end
        else
          row("Demon selection","Check Voidwalker for solo threat or Felhunter for Spell Lock. Coordinate with the group.")
          row("Demon and stone checks","Review your demon, carried supplies and pet actions.",link(function() M.planOpen(4) end))
        end
        for i=1,10 do
          local action,icon,_,active,auto,enabled=R(GetPetActionInfo,i)
          if action and auto then row(M.icon(icon)..action,enabled and "Autocast on" or "Autocast off") end
        end
      else row("No permanent class pet","Use the group checklist for your current role.",function() v.select(3) end) end
    end
    return list,top,footer
  end
  function M.refreshKitRestock()
    if view and view.tab==7 and view.frame:IsVisible() then view.refresh() end
  end

  function M.fieldGuide(tab)
    if not roles[id] then M.say("No field guide for this class."); return end
    if not view then
      view=M.sheet("FieldGuide","MRF   /   Class field guide",{"Rotation","Supplies","Dungeons","Pets","Encounters","Supply kit","Kit restock"},build)
      view.planner=M.btn(view.frame,300,489,140,"Planner",function()
        view.frame:Hide()
        if view.tab==3 then M.dungeonLootOpen() else M.planOpen() end
      end)
      view.kitRestock=M.btn(view.frame,331,13,126,"Restock kit",function() view.select(7) end)
      view.kitBank=M.btn(view.frame,280,489,134,"Bank pick",function()
        view.frame:Hide()
        M.classKitBank()
      end)
      view.kitInput=M.entry(view.frame,280,489,199,512)
      local function addToKit()
        local item=M.itemInputID(view.kitInput:GetText() or "")
        if not item or item<1 or item>99999999 then M.say("Enter an item ID or paste a WoW item link."); return end
        for _,saved in ipairs(kit) do
          if saved==item then M.say("This item is already in your supply kit."); return end
        end
        if #kit>=kitLimit then M.say("Remove a kit item to make space."); return end
        kit[#kit+1]=item
        R(C_Item and C_Item.RequestLoadItemDataByID,item)
        view.kitInput:SetText("")
        view.kitInput:ClearFocus()
        view.page=math.ceil(#kit/7)
        view.refresh()
      end
      view.kitInput:SetScript("OnEnterPressed",addToKit)
      view.kitAdd=M.btn(view.frame,488,489,101,"Add item",addToKit)
      local events=CreateFrame("Frame")
      events:RegisterEvent("BAG_UPDATE_DELAYED")
      events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
      events:SetScript("OnEvent",function(_,event,item)
        if (view.tab~=6 and view.tab~=7) or not view.frame:IsVisible() then return end
        if event=="BAG_UPDATE_DELAYED" then view.refresh(); return end
        for _,saved in ipairs(kit) do
          if saved==item then view.refresh(); return end
        end
      end)
      view.refreshButton=M.btn(view.frame,450,489,140,"Refresh",function()
        if view.tab==3 then view.frame:Hide(); M.dungeonTargetsOpen() else view.refresh() end
      end)
    end
    view.open(tab or 1)
  end
end)
