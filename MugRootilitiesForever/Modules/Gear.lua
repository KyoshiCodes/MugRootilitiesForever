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
  local function info(link)
    local name,_,_,ilvl,need,_,_,_,loc,icon=R(C_Item and C_Item.GetItemInfo or GetItemInfo,link)
    if not name or not loc then return end
    local slot=slots[loc:gsub("^INVTYPE_","")]
    if not slot then return end
    return {name=name,link=link,ilvl=ilvl or 0,need=need or 0,slot=slot,icon=icon,stats=values(link)}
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
  local function build(v)
    local list,cache,seen={},{},{}
    local kind=v.tab
    local priority=db.gearPriority
    v.priority:SetText(priority)
    v.priority:SetEnabled(kind~=3)
    local footer=kind==3 and "Uses GearQuest’s selected spec. Unscored comparisons are omitted." or
      "Priority + "..(kind==2 and "1.0" or "0.25").." × Stamina. Stamina alone if selected. Check effects and set bonuses."
    if R(InCombatLockdown) then return {{"Refresh after combat","Bag comparisons pause during combat."}},"Equipment",footer end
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
      local details=("Compare with %s (slot %d)\n%s\nItem level %d to %d\nBag %d, slot %d\nCheck usability, unique limits, enchants and set bonuses."):format(old.name,slot,changes,old.ilvl,item.ilvl,bag,s)
      list[#list+1]={title,old.name.."    •    "..changes,nil,details,delta}
    end
    for bag=0,4 do
      for s=1,R(B.GetContainerNumSlots or GetContainerNumSlots,bag) or 0 do
        local link=R(B.GetContainerItemLink or GetContainerItemLink,bag,s)
        if link and not seen[link] then
          seen[link]=true
          local id=tonumber(link:match("item:(%d+)"))
          local item=info(link)
          if item and item.need<=UnitLevel("player") and R(g and g.ClassCanWearItem,g,id)~=false and
             R(C_Item and C_Item.IsEquippableItem or IsEquippableItem,link)~=false then compare(item,bag,s) end
        end
      end
    end
    table.sort(list,function(a,b) return a[5]>b[5] end)
    local top=M.classBadge(class,"Bag review").."    •    "..#list.." positive comparisons   •   Hover for details"
    if #list==0 then list[1]={"No scored improvements",kind==3 and "Requires GearQuest and scored item links." or "Check priority and refresh when item data loads. Empty slots are in Equipment."} end
    return list,top,footer
  end
  function M.gearOpen(tab)
    if not view then
      view=M.sheet("Gear","MRF   /   Bag upgrades",{"Leveling","PvP","GearQuest"},build)
      view.priority=M.btn(view.frame,274,489,116,"",function()
        for i,s in ipairs(stats) do if s==db.gearPriority then db.gearPriority=stats[i%#stats+1]; break end end
        view.select(view.tab)
      end)
      M.btn(view.frame,395,489,94,"Refresh",view.refresh)
      M.btn(view.frame,494,489,99,"Equipment",function() view.frame:Hide(); M.planOpen(3) end)
    end
    view.open(tab)
  end
end)
