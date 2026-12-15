local _,M=...
M.file("plan",function()
  local read=M.read
  local name,id=UnitClass("player")
  local badge=M.classBadge(id,name or id or "Class")
  local db=MRFCharacter
  db.plans=db.plans or {Solo={},Group={},PvP={}}
  db.plans.Guide=db.plans.Guide or {}
  local mode,tree,view=1,1
  local modes={"Solo","Group","PvP","Guide"}
  local function add(list,icon,title,note,click)
    list[#list+1]={M.icon(icon)..title,note,click}
  end
  local foodReserveGoals={0,5,10,20}
  function M.hunterFoodReserve()
    local target=foodReserveGoals[db.petFoodReserve or 1] or 0
    local title="Pet food reserve    •    "..(target>0 and target or "No minimum")
    local care=M.active.hunter and M.hunter.care
    if not care then return title,"Enable MRF Hunter for compatibility checks." end
    if not read(UnitExists,"pet") then return title,"Call your pet to check compatible food." end
    if read(InCombatLockdown) then return title,"Check compatible food outside combat." end
    if not read(care.canTell) then return title,"Pet food compatibility is unavailable." end
    local key=C_Container and C_Container.GetContainerNumSlots
    if (read(key,0) or 0)<1 then return title,"Bag counts are unavailable." end

    local foods=read(care.foods)
    if not foods then return title,"Compatible food counts are unavailable." end
    local total,full=0,0
    for _,food in ipairs(foods) do
      total=total+food.count
      if food.full then full=full+food.count end
    end
    local note=("%d confirmed    •    %d full benefit"):format(total,full)
    if target>0 then note=note.."    •    "..(total>=target and "Ready" or ("Short "..(target-total))) end
    return title,note,foods
  end

  local function pet(list)
    if id~="HUNTER" then
      add(list,132161,"Hunter companion","Switch to a hunter to review food and Growl."); return
    end
    local care=M.active.hunter and M.hunter.care
    local reserve,note,foods=M.hunterFoodReserve()
    add(list,132162,reserve,note,function()
      db.petFoodReserve=((db.petFoodReserve or 1)%#foodReserveGoals)+1
    end)
    if not read(UnitExists,"pet") then
      add(list,132161,"No active pet","Call a pet to check its status and food.")
    else
      local hp,max=read(UnitHealth,"pet"),read(UnitHealthMax,"pet")
      local lv=read(UnitLevel,"pet") or 0
      local state=read(UnitIsDead,"pet") and "Revive your pet" or
        hp and max and max>0 and ("Health "..math.floor(hp*100/max).."%") or "Health unknown"
      add(list,132161,(read(UnitName,"pet") or "Pet").."   •   "..(read(UnitCreatureFamily,"pet") or "Companion").."   •   Lv "..lv,
        state..(lv<UnitLevel("player") and "   •   Below your level. Bring it along for XP." or ""))
      if care then
        local h=read(care.happiness)
        local g=read(care.growlAuto)
        add(list,132270,"Growl   •   "..(g==nil and "Unknown" or g and "Auto" or "Manual"),
          g and read(IsInGroup) and "Check with the tank before leaving Growl on." or "Check your pet action bar before changing roles.")
        add(list,132162,"Last happiness   •   "..(({"Unhappy","Content","Happy"})[h] or "Unknown"),
          foods and #foods>0 and "Compatible food in bags, best fit first." or "Check diet and food level.")
        for _,food in ipairs(foods or {}) do
          local click
          if M.active.home and M.itemLocationSearch then
            click=function() view.frame:Hide(); M.itemLocationSearch(tostring(food.id)) end
          end
          add(list,food.icon,food.name.."   ×"..food.count,food.full and "Full feeding benefit" or "Lower feeding benefit",click)
        end
      end
    end
    if M.active.hunter then
      add(list,132161,"Open MRF Hunter","Pet training, beast locations and care tools",function() view.frame:Hide(); M.action("hunter") end)
    end
  end
  local slots={"Head","Neck","Shoulders","Shirt","Chest","Waist","Legs","Feet","Wrists","Hands","Ring","Ring","Trinket","Trinket","Back","Main hand","Off hand","Ranged"}
  local function comparison(entry,link)
    local g=GearQuest
    if not (g and g.Compare and g.Data and link and entry.slot) or read(InCombatLockdown) then return "" end
    local slot=read(g.Data.NormalizeSlotName,g.Data,entry.slot) or entry.slot
    local score=g.Compare.ScoreItemLinkStats
    local candidate=read(score,g.Compare,link,slot)
    if not candidate or candidate<=0 then return "" end
    local low
    for _,i in ipairs(read(g.Data.GetInventorySlots,g.Data,slot) or {}) do
      local worn=read(GetInventoryItemLink,"player",i)
      local value=worn and read(score,g.Compare,worn,slot)
      if value and value>0 then low=math.min(low or value,value) end
    end
    if not low then return "" end
    return ("    •    %+.1f GearQuest score vs equipped"):format(candidate-low)
  end
  local function equipment(list)
    local ranked={}
    for i,slot in ipairs(slots) do
      if i~=4 then
        local item=read(GetInventoryItemID,"player",i)
        local link=read(GetInventoryItemLink,"player",i)
        local label,_,_,ilvl=read(C_Item and C_Item.GetItemInfo or GetItemInfo,link or item)
        local a,b=read(GetInventoryItemDurability,i)
        local pct=a and b and b>0 and math.floor(a*100/b)
        local repair=pct and pct<=30
        local note=repair and "Repair first" or not item and (i>=17 and "Optional slot depending on loadout" or "Check slot availability") or
          ilvl and "Compare stats before replacing" or "Item data loading"
        ranked[#ranked+1]={rank=repair and -2 or not item and -1 or ilvl or 999,
          title=slot.."   •   "..(label or (item and "#"..item or "Empty")),icon=read(GetInventoryItemTexture,"player",i),
          note=(ilvl and "iLvl "..ilvl.."    " or "")..(pct and pct.."%    " or "")..note}
      end
    end
    table.sort(ranked,function(a,b) return a.rank<b.rank end)
    local tracker=GearQuest and GearQuest.Tracker
    for _,entry in ipairs(read(tracker and tracker.GetTrackedEntries,tracker) or {}) do
      local label,link,_,_,_,_,_,_,_,icon=read(C_Item and C_Item.GetItemInfo or GetItemInfo,entry.itemId)
      if entry.itemId then add(list,icon,label or "Item #"..entry.itemId,"GearQuest target   •   "..tostring(entry.sourceType or "gear")..comparison(entry,link),function() M.slash("GEARQUEST","","GearQuest") end) end
    end
    for _,r in ipairs(ranked) do add(list,r.icon,r.title,r.note) end
  end
  M.equipmentRows=equipment
  local cached
  local function talents(list,v)
    local plan=db.plans[modes[mode]]
    cached=cached or M.scanTalents()
    local d=cached
    local targets,extra,total,unknown=M.targetRanks(d,plan)
    for _,t in ipairs(d.rows) do
      if tree==t.tab or (tree==4 and targets[t.reference or t.name]>(t.rank or 0)) then
        local goal=targets[t.reference or t.name]
        local note=d.trees[t.tab] or "Tree "..t.tab
        local hint=M.requirements(d,targets,t)
        if hint then note=note.."   •   "..hint end
        if not t.rank then note=note.."   •   Rank unknown" end
        local label=t.name.."   "..(t.rank or "?").." / "..t.max.."     |cff48dfffTarget "..goal.."|r"
        add(list,t.icon or 134939,label,note,function(mouse)
          local nextGoal=math.min(t.max,math.max(t.rank or 0,goal+(mouse=="RightButton" and -1 or 1)))
          if nextGoal>goal and total>=51 then M.say("The plan already uses 51 points."); return end
          plan[t.key]=nextGoal
        end)
      end
    end
    if #list==0 then add(list,134939,"No additional ranks planned","Click a talent in any tree to add a target.") end
    v.tree:SetText(tree==4 and "Planned" or d.trees[tree])
    local modeText=d.live==0 and "|cffffbd67Catalog only|r" or d.live<#d.rows and ("Partial • "..d.live.." ranks") or "Live"
    local summary=badge.."   "..modeText
    if d.live>0 then summary=summary.."   "..table.concat(d.spent,"/").."    +"..extra.." planned" end
    if unknown>0 then summary=summary.."   "..unknown.." unverified" end
    if d.free then summary=summary.."   "..(d.estimate and "~" or "")..d.free.." free" end
    return summary
  end
  local function nextRank(data)
    local plan=db.plans[modes[mode]]
    if modes[mode]=="Guide" and M.levelPath then
      local ranks=M.targetRanks(data,{})
      for _,s in ipairs(M.levelSteps(data,M.paths[db.guideIndex or 1]) or {}) do
        local t=s.talent
        if (plan[t.key] or 0)>=s.rank and t.rank and s.rank==t.rank+1 and not M.requirements(data,ranks,t) then return t end
      end
      return
    end
    for _,t in ipairs(data.rows) do
      local wanted=plan[t.key] or plan[t.previous]
      if wanted and t.rank and wanted>t.rank then
        return t
      end
    end
  end
  local function build(v)
    local list={}
    local title=badge.."    •    Level "..UnitLevel("player")
    local help="Live character only. Click a row to open the corresponding tool."
    v.graph:SetShown(v.tab==2 or v.tab==3)
    v.graph:SetText(v.tab==3 and "Bag upgrades" or "View tree")
    v.mode:SetShown(v.tab==2); v.tree:SetShown(v.tab==2)
    v.mode:SetText(modes[mode]); v.tree:SetText("Tree "..tree)
    if v.tab==2 then
      title=talents(list,v)
      help="Left/right click +1 / −1. Cycle trees for Planned. ? = unknown. No points spent."
    elseif v.tab==3 then
      equipment(list); help="Low durability and empty slots first, then lower item levels. Check class and set bonuses."
    elseif v.tab==4 then
      pet(list)
      if id=="HUNTER" then help="Click the reserve to change the minimum. Click a food for item locations." end
    else
      local free,low=M.supplies()
      local xp,max=read(UnitXP,"player"),read(UnitXPMax,"player")
      local r=read(M.questFocus)
      local function open(k) return function() if M.active[k] then v.frame:Hide(); M.action(k) end end end
      add(list,134269,r and r.title or "Choose your next quest",r and r.next or "Pin a quest in Quest Desk for objective guidance.",open("quests"))
      add(list,133469,free.." general slots free    •    Lowest gear "..(low and low.."%" or "unknown"),
        free<4 and "Make bag space before the next pull." or low and low<31 and "Repair at your next stop." or "Open equipment review.",function() v.select(3) end)
      cached=cached or M.scanTalents()
      local points=cached.free
      local nextT=nextRank(cached)
      local pointLabel=points and (cached.estimate and "~" or "")..points.." unspent talent points" or "Plan talents"
      local hint=nextT and (modes[mode].." target   •   "..nextT.name.." rank "..(nextT.rank+1).."   •   Review requirements") or
        "Review Solo, Group, PvP and Guide targets"
      add(list,nextT and nextT.icon or 134939,pointLabel,hint,function()
        if nextT then tree=nextT.tab end
        v.select(2)
        if nextT then
          local pos=0
          for _,row in ipairs(cached.rows) do
            if row.tab==tree then pos=pos+1 end
            if row==nextT then break end
          end
          v.page=math.floor((pos-1)/7)+1; v.refresh()
        end
      end)
      if M.levelPath then add(list,134939,M.levelPath.title,"Review level milestones and compare ranks.",function() v.frame:Hide(); M.buildOpen() end) end
      if id=="HUNTER" then
        local _,n,wrong=read(M.hunter.ammo and M.hunter.ammo.slot)
        add(list,132161,wrong and "Check ammunition" or "Ammunition   •   "..(n or "?"),
          not read(UnitExists,"pet") and "Check pet availability." or n and n<200 and "Restock before leaving town." or "Review food, health and Growl.",function() v.select(4) end)
      end
      if M.active.travel then add(list,134269,M.guide(),"Guide and route tools",open("travel")) end
      if M.active.pvp then add(list,132349,"PvP Watch","Review opponents and prepare for a queue.",open("pvp")) end
      if M.active.meter then add(list,133784,"Session Meter","Measure this leveling route.",open("meter")) end
      if max and max>0 and xp then title=title.."    •    "..(max-xp).." XP to level" end
    end
    return list,title,help
  end
  function M.planOpen(tab)
    if not view then
      view=M.sheet("Planner","MRF   /   Class Planner",{"Leveling","Talents","Equipment","Pet care"},build)
      view.graph=M.btn(view.frame,456,82,136,"View tree",function()
        view.frame:Hide()
        if view.tab==3 then M.gearOpen() else M.showTree(tree,mode) end
      end)
      view.mode=M.btn(view.frame,271,489,77,"Solo",function() mode=mode%#modes+1; view.refresh() end)
      view.tree=M.btn(view.frame,352,489,143,"Tree",function() tree=tree%4+1; view.select(2) end)
      M.btn(view.frame,499,489,92,"Refresh",function() cached=nil; view.refresh() end)
      local pending=false
      for _,event in ipairs({"PLAYER_TALENT_UPDATE","TRAIT_CONFIG_UPDATED","ACTIVE_TALENT_GROUP_CHANGED","PLAYER_LEVEL_UP","PLAYER_REGEN_ENABLED","SPELLS_CHANGED"}) do
        pcall(view.frame.RegisterEvent,view.frame,event)
      end
      view.frame:SetScript("OnEvent",function()
        cached=nil
        if pending or not view.frame:IsShown() or (view.tab~=2 and view.tab~=1) then return end
        pending=true
        C_Timer.After(.3,function()
          pending=false
          if view.frame:IsShown() and (view.tab==2 or view.tab==1) then cached=nil; view.refresh() end
        end)
      end)
      if id=="HUNTER" then
        local events=CreateFrame("Frame")
        local petPending
        for _,event in ipairs({"BAG_UPDATE_DELAYED","UNIT_PET","UNIT_HAPPINESS","PET_UI_UPDATE","PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED"}) do
          pcall(events.RegisterEvent,events,event)
        end
        events:SetScript("OnEvent",function(_,event,unit)
          if event=="UNIT_PET" and unit~="player" or event=="UNIT_HAPPINESS" and unit and unit~="pet" then return end
          if petPending or view.tab~=4 or not view.frame:IsVisible() then return end
          petPending=true
          C_Timer.After(.15,function()
            petPending=false
            if view.tab==4 and view.frame:IsVisible() then view.refresh() end
          end)
        end)
      end
    end
    cached=nil
    view.open(tab or 1)
  end
  M.showTree=function(tab,preset)
    if view then view.frame:Hide() end
    M.treeOpen(tab or tree,preset or mode,function(t,m,back)
      tree,mode,cached=t,m,nil
      if back then M.planOpen(2) end
    end)
  end
  M.actions.plan=M.planOpen
end)
