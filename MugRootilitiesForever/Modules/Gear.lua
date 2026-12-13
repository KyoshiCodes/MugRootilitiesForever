local _,M=...
M.file("plan",function()
  local R=M.read
  local _,class=UnitClass("player")
  local defaults={HUNTER="Agility",ROGUE="Agility",WARRIOR="Strength",PALADIN="Strength",
    DRUID="Intellect",MAGE="Intellect",PRIEST="Intellect",SHAMAN="Intellect",WARLOCK="Intellect"}
  local stats={"Agility","Strength","Intellect","Stamina","Spirit"}
  local slots={HEAD={"Head",1},NECK={"Neck",2},SHOULDER={"Shoulder",3},CLOAK={"Back",15},CHEST={"Chest",5},
    ROBE={"Chest",5},WRIST={"Wrist",9},HAND={"Hands",10},WAIST={"Waist",6},LEGS={"Legs",7},
    FEET={"Feet",8},FINGER={"Finger",11,12},TRINKET={"Trinket",13,14},RANGED={"Ranged",18},RANGEDRIGHT={"Ranged",18}}
  local weaponSlots={WEAPON={"Main hand",16},WEAPONMAINHAND={"Main hand",16},
    WEAPONOFFHAND={"Off hand",17},SHIELD={"Off hand",17},HOLDABLE={"Off hand",17},
    ["2HWEAPON"]={"Main hand and off hand",16,17},THROWN={"Ranged",18}}
  local db=MRFCharacter
  db.gearPriority=db.gearPriority or defaults[class] or "Stamina"
  local view
  local function values(link)
    local raw=R(C_Item and C_Item.GetItemStats,link)
    if type(raw)~="table" or not next(raw) then
      local buf={}
      local result=R(GetItemStats,link,buf)
      raw=type(result)=="table" and result or buf
    end
    if not next(raw) then return end
    local out={}
    for _,key in ipairs(stats) do out[key]=raw["ITEM_MOD_"..key:upper().."_SHORT"] or raw[key] or 0 end
    return out
  end
  local function info(link,weapons)
    local name,_,_,ilvl,need,_,_,_,loc,icon=R(C_Item and C_Item.GetItemInfo or GetItemInfo,link)
    if not name or not loc then return end
    local equip=loc:gsub("^INVTYPE_","")
    local slot=slots[equip] or weapons and weaponSlots[equip]
    if not slot then return end
    return {name=name,link=link,ilvl=ilvl or 0,need=need or 0,slot=slot,equip=equip,icon=icon,stats=values(link)}
  end
  local function score(item,kind,priority)
    if kind==3 then
      local g=GearQuest and GearQuest.Compare
      local n=R(g and g.ScoreItemLinkStats,g,item.link,item.slot[1])
      if n and n>0 then return n end
    elseif item.stats then
      return item.stats[priority]+(priority=="Stamina" and 0 or item.stats.Stamina*(kind==2 and 1 or .25))
    end
  end
  local priorities={
    WARRIOR={"Strength","Strength","Stamina"},PALADIN={"Intellect","Stamina","Strength"},
    DRUID={"Intellect","Agility","Intellect"},SHAMAN={"Intellect","Strength","Intellect"}}
  function M.talentPriority(data)
    local best,tied
    for i,n in ipairs(data.spent) do
      if n>0 then
        if not best or n>data.spent[best] then best=i; tied=false
        elseif n==data.spent[best] then tied=true end
      end
    end
    local fallback=defaults[class] or "Stamina"
    if not best or tied then return fallback,"Class default" end
    local prefix=data.live<#data.rows and "Partial ranks   •   " or ""
    return priorities[class] and priorities[class][best] or fallback,prefix..data.trees[best],best
  end
  function M.wishScores(id,priority)
    if R(InCombatLockdown) then return end
    local _,link=R(C_Item and C_Item.GetItemInfo or GetItemInfo,id)
    local target=link and info(link)
    if not target or not target.stats then return end
    local best={}
    for j=2,#target.slot do
      local worn=R(GetInventoryItemLink,"player",target.slot[j])
      local old=worn and info(worn)
      if old and old.stats then
        if old.link==link then return 0,0 end
        for kind=1,2 do
          local delta=score(target,kind,priority)-score(old,kind,priority)
          best[kind]=math.max(best[kind] or -math.huge,delta)
        end
      end
    end
    return best[1],best[2]
  end
  function M.rewardComparison(id,link,priority,kind)
    if R(InCombatLockdown) then return nil,"Compare after combat" end
    if not link then
      local _,cached=R(C_Item and C_Item.GetItemInfo or GetItemInfo,id)
      link=cached
    end
    local item=link and info(link,true)
    if not item or not item.stats then return nil,"No supported, cached comparison" end
    if item.need>(R(UnitLevel,"player") or 0) then return nil,"Requires level "..item.need end

    local wornMain=R(GetInventoryItemLink,"player",16)
    local _,_,_,_,_,_,_,_,mainSlot=R(C_Item and C_Item.GetItemInfo or GetItemInfo,wornMain)
    if item.slot[2]==17 and wornMain and (not mainSlot or mainSlot=="INVTYPE_2HWEAPON") then
      return nil,"Off hand needs a compatible main hand"
    end

    local candidates={}
    if item.equip=="2HWEAPON" then
      candidates[1]={16,17}
    else
      for i=2,#item.slot do candidates[#candidates+1]={item.slot[i]} end
    end
    local chosen
    for _,changed in ipairs(candidates) do
      local baseline={stats={}}
      for _,key in ipairs(stats) do baseline.stats[key]=0 end
      local labels={}
      local comparable=true
      for _,slot in ipairs(changed) do
        local old=R(GetInventoryItemLink,"player",slot)
        if old then
          local equipped=info(old,true)
          if not equipped or not equipped.stats then comparable=false; break end
          if equipped.link==item.link or id and tonumber(old:match("item:(%d+)"))==id then return nil,"Already equipped" end
          labels[#labels+1]=equipped.name
          for _,key in ipairs(stats) do baseline.stats[key]=baseline.stats[key]+equipped.stats[key] end
        else labels[#labels+1]="Empty slot "..slot end
      end
      if comparable then
        local a=score(item,1,priority)-score(baseline,1,priority)
        local b=score(item,2,priority)-score(baseline,2,priority)
        local rank=kind==2 and b or a
        if not chosen or rank>chosen.rank then
          local changes={}
          for _,key in ipairs(stats) do
            local delta=item.stats[key]-baseline.stats[key]
            if delta~=0 then changes[#changes+1]=("%+d %s"):format(delta,key) end
          end
          chosen={a=a,b=b,rank=rank,replaces=table.concat(labels," + "),changes=table.concat(changes,"   "),slot=item.slot[1]}
        end
      end
    end
    if not chosen then return nil,"Equipped comparison data unavailable" end
    return chosen
  end
  local function enchants(priority,tree)
    local selected=({
      Agility={1248599,20025,20012,20023,1219587},Strength={20010,20025,20013,20020,20015},
      Intellect={1248661,20028,false,20024,20014},Spirit={23801,20028,25079,20024,20014},
      Stamina={20011,20026,false,20020,20015}
    })[priority]
    local glove=({MAGE={1213626,25078,25074},PRIEST={25079,25079,25073},DRUID={1248645,false,25079},
      PALADIN={25079,25072},SHAMAN={1248645,false,25079},WARLOCK={25073,false,25078},WARRIOR={false,false,25072}})[class]
    if db.gearAuto and tree and glove and glove[tree] then selected[3]=glove[tree] end
    local list={}
    if not M.active.recipes then return {{"Enable Recipe Planner","Fieldbook and Recipe Planner provide enchant names and material lists."}} end
    for i,slot in ipairs({9,5,10,8,15}) do
      local recipe=M.goals.recipes[selected[i]]
      local link=R(GetInventoryItemLink,"player",slot)
      if recipe and link then
        local enchant=tonumber(link:match("item:%d+:(%d+):"))
        local state=not enchant and "Unknown enchant" or enchant==0 and "No enchant" or "Enchanted #"..enchant
        list[#list+1]={M.icon(R(GetInventoryItemTexture,"player",slot))..recipe[1],state.."    •    "..link,function()
          if view then view.frame:Hide() end; M.goals.query=recipe[1]:lower(); M.goals.open("Recipes")
        end,missing=enchant==0,recipeName=recipe[1]}
      end
    end
    if #list==0 then list[1]={"No matching slots","Equip chest, bracers, gloves, boots or a cloak and refresh."} end
    return list
  end
  local function source(entry)
    local d=GearQuest and GearQuest.Data
    local info=R(d and d.GetEntryInstructions,d,entry) or entry.instructions or entry.npc or "See GearQuest for details."
    return (entry.sourceType or "GearQuest").."    •    "..(entry.zone or "").."    "..info
  end
  local function sources()
    local list={}
    local tracker=GearQuest and GearQuest.Tracker
    for _,e in ipairs(R(tracker and tracker.GetTrackedEntries,tracker) or {}) do
      local title=R(C_Item and C_Item.GetItemInfo or GetItemInfo,e.itemId) or e.name or ("Item #"..tostring(e.itemId))
      local detail=source(e)
      list[#list+1]={title,detail,nil,detail,id=e.itemId,zone=e.zone,source=e.sourceType}
    end
    if #list==0 then list[1]={"No tracked upgrades","Track a gear hunt in GearQuest to see its source and instructions here."} end
    return list
  end
  M.trackedGear=sources
  local function origin(id)
    local d=GearQuest and GearQuest.Data
    local entries=R(d and d.GetEntriesByItemId,d,id) or {}
    if entries[1] then return "\nGearQuest   •   "..source(entries[1]) end
    local item=LibQuestieDB and LibQuestieDB.Item
    local npc=LibQuestieDB and LibQuestieDB.Npc
    local mobs=R(item and item.npcDrops,id) or {}
    if mobs[1] then return "\nPossible QuestieDB source   •   "..(R(npc and npc.name,mobs[1]) or "NPC #"..mobs[1]) end
    return ""
  end
  local function build(v)
    local list,cache,seen={},{},{}
    local kind=v.tab
    local priority=db.gearPriority
    if v.priority then
      v.priority:SetText(priority)
      v.auto:SetText(db.gearAuto and "Auto on" or "Auto off")
      v.auto:SetEnabled(kind~=3 and kind~=5)
      v.priority:SetEnabled(kind~=3 and kind~=5)
    end
    local footer=kind==3 and "Uses GearQuest’s selected spec. Unscored comparisons are omitted." or
      "Priority + "..(kind==2 and "1.0" or "0.25").." × Stamina. Stamina alone if selected. Check effects and set bonuses."
    if R(InCombatLockdown) then return {{"Refresh after combat","Bag comparisons pause during combat."}},"Equipment",footer end
    if kind==5 then return sources(),"Tracked GearQuest upgrades","Hover for source instructions. Check level, class and faction in GearQuest." end
    local why,tree="Manual"
    if db.gearAuto and kind~=3 then priority,why,tree=M.talentPriority(M.scanTalents()) end
    if v.priority and db.gearAuto and kind~=3 then v.priority:SetText(priority); v.priority:SetEnabled(false) end
    if kind==4 then return enchants(priority,tree),priority.."    •    "..why,"Click for materials. Suggestions only. Check skill, level, cost and existing enchant." end
    local B=C_Container or {}
    local g=GearQuest and GearQuest.Equip
    local function compare(item,bag,s)
      local delta,old,slot
      local a=score(item,kind,priority)
      for j=2,#item.slot do
        local i=item.slot[j]
        if cache[i]==nil then
          local link=R(GetInventoryItemLink,"player",i)
          cache[i]=link and info(link) or false
        end
        local worn=cache[i]
        if worn and worn.link==item.link then return end
        local b=worn and score(worn,kind,priority)
        if a and b and (not delta or a-b>delta) then delta,old,slot=a-b,worn,i end
      end
      if not delta or delta<=0 then return end
      local diffs={}
      if item.stats and old.stats then
        for _,key in ipairs(stats) do
          local d=item.stats[key]-old.stats[key]
          if d~=0 then diffs[#diffs+1]=("%+d %s"):format(d,key) end
        end
      end
      local changes=#diffs>0 and table.concat(diffs,"   ") or "See weighted score"
      local title=M.icon(item.icon)..item.name..("    |cff97df71+%.1f|r    •    %s"):format(delta,item.slot[1])
      local details=("Compare with %s (slot %d)\n%s\nItem level %d to %d\nBag %d, slot %d\nCheck usability, unique limits, enchants and set bonuses."):format(old.name,slot,changes,old.ilvl,item.ilvl,bag,s)..origin(item.id)
      list[#list+1]={title,old.name.."    •    "..changes,nil,details,delta,id=item.id,link=item.link}
    end
    for bag=0,4 do
      for s=1,R(B.GetContainerNumSlots or GetContainerNumSlots,bag) or 0 do
        local link=R(B.GetContainerItemLink or GetContainerItemLink,bag,s)
        if link and not seen[link] then
          seen[link]=true
          local id=tonumber(link:match("item:(%d+)"))
          local item=info(link)
          if item and item.need<=UnitLevel("player") and R(g and g.ClassCanWearItem,g,id)~=false and
             R(C_Item and C_Item.IsEquippableItem or IsEquippableItem,link)~=false then item.id=id; compare(item,bag,s) end
        end
      end
    end
    table.sort(list,function(a,b) return a[5]>b[5] end)
    local top=M.classBadge(class,"Bag review").."    •    "..#list.." positive comparisons   •   Hover for details"
    if kind~=3 then top=M.classBadge(class,priority).."   •   "..why.."    •    "..#list.." upgrades    •    Hover for sources" end
    if #list==0 then list[1]={"No scored improvements",kind==3 and "Requires GearQuest and scored item links." or "Check priority and refresh when item data loads. Empty slots are in Equipment."} end
    return list,top,footer
  end
  function M.gearAdvice(tab)
    local rows,top=build({tab=tab})
    return rows[1],top,rows
  end
  function M.gearOpen(tab)
    if not view then
      view=M.sheet("Gear","MRF   /   Bag upgrades",{"Leveling","PvP","GearQuest","Enchants","Sources"},build)
      view.auto=M.btn(view.frame,272,489,77,"",function()
        db.gearAuto=not db.gearAuto; view.select(view.tab)
      end)
      view.priority=M.btn(view.frame,353,489,80,"",function()
        db.gearAuto=false
        for i,s in ipairs(stats) do if s==db.gearPriority then db.gearPriority=stats[i%#stats+1]; break end end
        view.select(view.tab)
      end)
      M.btn(view.frame,437,489,68,"Refresh",view.refresh)
      M.btn(view.frame,509,489,86,"Equipment",function() view.frame:Hide(); M.planOpen(3) end)
    end
    view.open(tab)
  end
end)
