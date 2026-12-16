local _,M=...
M.file("meter",function()
  local R=M.read

  local function integer(n)
    return type(n)=="number" and n>0 and n%1==0
  end

  local function add(materials,id,count)
    if not integer(id) or not integer(count) then return false end
    materials[id]=(materials[id] or 0)+count
    return true
  end

  local function legacyReagents(index)
    local slots=R(GetTradeSkillNumReagents,index)
    if not integer(slots) then return end
    local materials={}
    for j=1,slots do
      local link=R(GetTradeSkillReagentItemLink,index,j)
      local id=type(link)=="string" and M.itemInputID(link)
      local _,_,qty=R(GetTradeSkillReagentInfo,index,j)
      if not add(materials,id,qty) then return end
    end
    return materials
  end

  local function schematicReagents(api,spell)
    local schematic=R(api.GetRecipeSchematic,spell,false)
    local slots=R(function() return schematic.reagentSlotSchematics end)
    if type(slots)~="table" or #slots==0 then return end
    local basic=Enum and Enum.CraftingReagentType and Enum.CraftingReagentType.Basic or 1
    local materials={}
    for _,slot in ipairs(slots) do
      local kind,qty,reagents=R(function() return slot.reagentType,slot.quantityRequired,slot.reagents end)
      if kind==nil or kind==basic then
        -- A choice of reagents cannot be represented by the fixed catalog.
        if type(reagents)~="table" or #reagents~=1 then return end
        local id=R(function() return reagents[1].itemID end)
        if not add(materials,id,qty) then return end
      end
    end
    if next(materials) then return materials end
  end

  local function differences(recipe,live)
    local pinned={}
    for i=3,#recipe,2 do add(pinned,recipe[i],recipe[i+1]) end
    local ids,lines,materials={},{},{}
    for id in pairs(pinned) do ids[id]=true end
    for id in pairs(live) do ids[id]=true end
    local sorted={}
    for id in pairs(ids) do sorted[#sorted+1]=id end
    table.sort(sorted)
    for _,id in ipairs(sorted) do
      local a,b=pinned[id] or 0,live[id] or 0
      materials[#materials+1]={id=id,pinned=a,live=b}
      if a~=b then
        local name=R(C_Item and C_Item.GetItemInfo or GetItemInfo,id) or ("Item #"..id)
        lines[#lines+1]=("%s  %d → %d"):format(name,a,b)
      end
    end
    return lines,materials
  end

  function M.checkRecipeCatalog()
    if R(InCombatLockdown) then return nil,"Scan your profession after combat." end
    local api=C_TradeSkillUI or {}
    if R(IsTradeSkillLinked) or R(IsTradeSkillGuild) or R(api.IsTradeSkillLinked) or
      R(api.IsTradeSkillGuild) or R(api.IsTradeSkillGuildMember) or R(api.IsNPCCrafting) then
      return nil,"Open your own profession window to scan recipes."
    end
    local catalog=M.active.recipes and M.goals and M.goals.recipes
    if not catalog then return nil,"Enable Fieldbook and Recipe Planner to compare the catalog." end

    local checked,changed,unreadable,seen=0,{},0,{}
    local function check(spell,reader,...)
      local recipe=catalog[spell]
      if not recipe or seen[spell] then return end
      local live=reader(...)
      if not live then
        if seen[spell]==nil then unreadable=unreadable+1; seen[spell]=false end
        return
      end
      if seen[spell]==false then unreadable=unreadable-1 end
      seen[spell]=true
      checked=checked+1
      local delta,materials=differences(recipe,live)
      if #delta>0 then
        changed[#changed+1]={recipe[1],delta[1]..(#delta>1 and ("    •    +%d more"):format(#delta-1) or ""),
          nil,"MRF catalog → Profession window\n"..table.concat(delta,"\n"),spell,materials=materials}
      end
    end

    local count=R(GetNumTradeSkills)
    local profession=R(GetTradeSkillLine)
    if integer(count) and type(profession)=="string" and profession~="" and profession~="UNKNOWN" then
      for index=1,count do
        local link=R(GetTradeSkillRecipeLink,index)
        local spell=type(link)=="string" and tonumber(link:match("enchant:(%d+)") or link:match("spell:(%d+)"))
        if spell then check(spell,legacyReagents,index) end
      end
    end
    if checked==0 and unreadable==0 then
      local base=R(api.GetBaseProfessionInfo)
      profession=R(function() return base.professionName end)
      local ids=type(profession)=="string" and profession~="" and R(api.GetAllRecipeIDs)
      if type(ids)=="table" then
        for _,spell in ipairs(ids) do
          if catalog[spell] then
            local info=R(api.GetRecipeInfo,spell)
            if R(function() return info.learned end)==true then check(spell,schematicReagents,api,spell) end
          end
        end
      end
    end
    if checked==0 and unreadable==0 then
      return nil,"Open your profession, show learned recipes, then scan again."
    end
    table.sort(changed,function(a,b)
      if a[1]~=b[1] then return a[1]<b[1] end
      return a[5]<b[5]
    end)
    return {profession=profession,checked=checked,rows=changed,unreadable=unreadable}
  end
end)
