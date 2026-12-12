local _,M=...
M.file("plan",function()
  local read=M.read
  local name,id=UnitClass("player")
  local badge=M.classBadge(id,name or id or "Class")
  local db=MRFCharacter
  db.plans=db.plans or {Solo={},Group={},PvP={}}
  local mode,tree,view=1,1
  local modes={"Solo","Group","PvP"}
  local function add(list,icon,title,note,click)
    list[#list+1]={M.icon(icon)..title,note,click}
  end
  local function pet(list)
    if id~="HUNTER" then
      add(list,132161,"Hunter companion","Switch to a hunter to review food and Growl."); return
    end
    local care=M.active.hunter and M.hunter.care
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
        local foods=read(care.foodNow) or {}
        add(list,132162,"Last happiness   •   "..(({"Unhappy","Content","Happy"})[h] or "Unknown"),
          #foods==0 and "No confirmed compatible food in bags. Check diet and food level." or "Compatible food in bags, best fit first")
        for _,food in ipairs(foods) do add(list,food.icon,food.name.."   ×"..food.count,food.full and "Full feeding benefit" or "Lower feeding benefit") end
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
  local function talents(list)
    local plan=db.plans[modes[mode]]
    local count=read(GetNumTalentTabs) or 0
    if count==0 then
      add(list,134400,"Talent data unavailable","Unlock talents or open your talent window and refresh."); return 0
    end
    local total=0
    for tab=1,count do
      local title,second=read(GetTalentTabInfo,tab)
      if type(title)~="string" then title=second end
      for i=1,read(GetNumTalents,tab) or 0 do
        local label,icon,_,_,rank,max=read(GetTalentInfo,tab,i)
        if label and type(rank)=="number" and type(max)=="number" then
          local key=tab.."-"..i.."-"..label
          local goal=math.min(max,math.max(rank,plan[key] or rank))
          total=total+goal-rank
          if tab==tree then
            add(list,icon,label.."   "..rank.." / "..max.."     |cff48dfffTarget "..goal.."|r",
              (title or "Tree "..tab).."    •    "..(goal==rank and "Click to plan another rank" or "+"..(goal-rank).." ranks planned"),
              function(mouse) plan[key]=math.min(max,math.max(rank,goal+(mouse=="RightButton" and -1 or 1))) end)
          end
        end
      end
    end
    return total
  end
  local function build(v)
    local list={}
    local title=badge.."    •    Level "..UnitLevel("player")
    local help="Live character only. Click a row to open the corresponding tool."
    v.mode:SetShown(v.tab==2); v.tree:SetShown(v.tab==2)
    v.mode:SetText(modes[mode]); v.tree:SetText("Tree "..tree)
    if v.tab==2 then
      local n=talents(list)
      local free=read(GetUnspentTalentPoints)
      title=badge.."   •   "..modes[mode].."    +"..n.." planned    •    "..(free or "?").." unspent"
      help="Click +1, right-click −1. Targets only. Check prerequisites in the talent book."
    elseif v.tab==3 then
      equipment(list); help="Low durability and empty slots first, then lower item levels. Check class and set bonuses."
    elseif v.tab==4 then pet(list); help="Pet information is read-only. Recheck after changing pet or food."
    else
      local free,low=M.supplies()
      local xp,max=read(UnitXP,"player"),read(UnitXPMax,"player")
      local r=read(M.questFocus)
      local function open(k) return function() if M.active[k] then v.frame:Hide(); M.action(k) end end end
      add(list,134269,r and r.title or "Choose your next quest",r and r.next or "Pin a quest in Quest Desk for objective guidance.",open("quests"))
      add(list,133469,free.." general slots free    •    Lowest gear "..(low and low.."%" or "unknown"),
        free<4 and "Make bag space before the next pull." or low and low<31 and "Repair at your next stop." or "Open equipment review.",function() v.select(3) end)
      local points=read(GetUnspentTalentPoints)
      add(list,134939,points and points.." unspent talent points" or "Plan talents",points and points>0 and "Review your next planned rank." or "Separate Solo, Group and PvP targets",function() v.select(2) end)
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
      view.mode=M.btn(view.frame,275,489,98,"Solo",function() mode=mode%3+1; view.refresh() end)
      view.tree=M.btn(view.frame,377,489,96,"Tree",function() tree=tree%math.max(1,read(GetNumTalentTabs) or 3)+1; view.select(2) end)
      M.btn(view.frame,478,489,113,"Refresh",view.refresh)
    end
    view.open(tab or 1)
  end
  M.actions.plan=M.planOpen
end)
