local _,M=...
M.file("class",function()
  -- Optional reminders for spells and roles the character has unlocked.
  local profiles={
    HUNTER={"Hunter","Keep pet food and compatible ammunition stocked.","Use tracking to find the creature type your quest needs.","Check your pet stance, active aspect and tracking before queuing.","Check Growl with your tank and dismiss the pet before tricky skips.","Confirm your assigned pulls and carry spare pet food and ammunition.","Match your pet and ranged weapon to the build you are testing."},
    DRUID={"Druid","Check your next form quest and keep a separate healing set.","Plan travel form and flight stops between quest hubs.","Put mobility, stealth and healing controls on their form bars.","Confirm tank, healing or damage duty and check the matching gear.","Confirm combat resurrection assignments and pack the required reagent.","Compare resource costs in the form you use most."},
    MAGE={"Mage","Restock water before a long circuit and check spell ranks.","Bind your return point near a useful trainer or travel hub.","Check your mobility and control keybinds before joining.","Confirm crowd control marks and prepare drinks for your healer.","Check group buff assignments and portal reagents.","Compare single-target efficiency against group control."},
    PALADIN={"Paladin","Review your active aura, seal and current weapon.","Check class quest rewards before replacing a weapon.","Put support blessings and your escape tools within reach.","Agree on auras and blessings with other paladins.","Check greater blessing assignments and reagent stock.","Compare your chosen role against your gear and mana pool."},
    PRIEST={"Priest","Keep a wand available and compare mana costs between ranks.","Carry water and check for class-specific trainer quests.","Review dispel and defensive bindings before queuing.","Confirm the tank, your healing ranks and drinking breaks.","Check group buffs, dispel duty and candle stock.","Compare mana recovery for solo play and group healing."},
    ROGUE={"Rogue","Check both weapons and refresh available poisons.","Look for lockboxes and class quest objectives near your route.","Check control bindings, poisons and escape supplies.","Agree on Sap and interrupt targets before the first pull.","Confirm interrupt order and carry spare poisons.","Check whether your preferred abilities require a particular weapon."},
    SHAMAN={"Shaman","Check your weapon imbue and upcoming totem quests.","Bring your totems and leave space for quest drops.","Check utility totems and interrupt bindings.","Review totem placement before moving to the next group.","Coordinate group totems and check resurrection supplies.","Compare weapon, spell and healing priorities for your role."},
    WARLOCK={"Warlock","Check demon training, healthstones and soul shard space.","Review demon quests and keep room for useful drops.","Pick a demon for the utility your group needs.","Confirm pet stance, curse and crowd control assignments.","Confirm summons, curse duty and the soulstone target.","Compare demon support with damage and resource management."},
    WARRIOR={"Warrior","Review weapon skill when changing weapon type.","Check the next stance or weapon quest before leaving a hub.","Check stance keybinds and weapon swaps.","Confirm tank duty, shield availability and target marks.","Agree on shouts and armor debuffs with the other warriors.","Compare weapon requirements, rage generation and stance access."},
  }
  local order={"DRUID","HUNTER","MAGE","PALADIN","PRIEST","ROGUE","SHAMAN","WARLOCK","WARRIOR"}
  local activities={"Leveling","Quests","PvP","Dungeons","Raids","Talents"}
  local _,actual=UnitClass("player")
  local db=MRFCharacter
  db.companion=db.companion or {selected="AUTO",activity=1,done={}}
  local c=db.companion
  local f,heading,tip,gear,tracker,done,guide,shop,tools,keys,go
  local ammo,trackingHover,trackingDetail
  local function singleLine(t)
    t:SetWordWrap(false)
    if t.SetMaxLines then t:SetMaxLines(1) end
    t:SetHeight(19)
  end
  local function selected() return profiles[c.selected] and c.selected or actual end
  local function readTracking()
    if not (C_Minimap and C_Minimap.GetNumTrackingTypes and C_Minimap.GetTrackingInfo) then return "Tracking unavailable" end
    local names,primary={}
    for i=1,C_Minimap.GetNumTrackingTypes() do
      local v=C_Minimap.GetTrackingInfo(i)
      if v and v.active and v.name then
        names[#names+1]=v.name
        if v.type=="spell" and (not primary or v.subType==1) then primary=v.name end
      end
    end
    if #names==0 then return "No tracking selected" end
    local summary="Tracking: "..(primary or names[1])
    if #names>1 then summary=summary.."  (+"..(#names-1)..")" end
    return summary,table.concat(names,", ")
  end
  local function readiness()
    local free,low=M.supplies()
    return ("Level %d    •    General bag slots free %d    •    Lowest durability %s"):format(
      UnitLevel("player"),free,low and low.."%" or "n/a")
  end
  local function refresh()
    local id=selected()
    local p=profiles[id] or {"Class"}
    heading:SetText(M.classBadge(id,p[1]).."   /   "..activities[c.activity]..(id~=actual and "   •   Preview" or ""))
    tip:SetText(p[c.activity+1] or "Select a class to preview its reminders.")
    local ok,stats=pcall(readiness)
    gear:SetText(ok and stats or "Character stats unavailable.")
    local isHunter=id=="HUNTER" and actual=="HUNTER" and M.active.hunter
    shop:SetShown(not not isHunter)
    tools:SetShown(not not isHunter)
    ammo:SetShown(not not isHunter)
    tracker:SetWidth(isHunter and 397 or 564)
    trackingDetail=nil
    if isHunter then
      local success,text,detail=pcall(readTracking)
      local _,n,wrong=M.hunter.ammo.slot()
      tracker:SetText(success and text or "Tracking unavailable")
      trackingDetail=detail
      ammo:SetText(wrong and "Wrong ammo" or ("Ammo: "..(n or 0)))
    else tracker:SetText(id~=actual and "Gear, inventory and shortcuts always use your logged-in character." or
      "Review unlocked abilities and your assigned role before grouping.") end
    guide:SetText(M.guide and M.guide() or "Enable Guide & Travel for OpenXP progress.")
    trackingHover:SetShown(trackingDetail~=nil)
    done:SetChecked(c.done[id..c.activity] or false)
    for k,b in pairs(keys) do b:SetEnabled(k~=c.selected) end
    for i,b in ipairs(go) do b:SetEnabled(i~=c.activity) end
  end
  local function vendor()
    local H=M.hunter
    local id,_,wrong=H.ammo.slot()
    if not id or wrong then M.say("Equip compatible ammunition or open /hf ammo."); return end
    local v=H.ammo.vendors(id)[1]
    if not v then M.say("No matching seller in the hunter catalog. Try /hf ammo."); return end
    M.say(("%s • %s %.1f, %.1f"):format(v.name,H.zoneName(v.m),v.x,v.y))
    H.waypoint(v.m,v.x,v.y,v.name)
  end
  local function tab(key)
    if OneForAll_API and OneForAll_API.OpenTab and OneForAll_API.OpenTab(key) then f:Hide(); return end
    M.say("Enable OneForAll for the "..key.." planner.")
  end
  M.actions.class=function()
    if not f then
      f=M.panel("Companion","MRF   /   Class Companion",504)
      keys,go={},{}
      local function pick(k) c.selected=k; refresh() end
      keys.AUTO=M.btn(f,18,54,110,"My class",function() pick("AUTO") end)
      for i,k in ipairs(order) do
        keys[k]=M.btn(f,18+(i%5)*115,54+math.floor(i/5)*30,110,profiles[k][1],function() pick(k) end)
        local color=RAID_CLASS_COLORS and RAID_CLASS_COLORS[k]
        local stripe=keys[k]:CreateTexture(nil,"ARTWORK")
        stripe:SetPoint("BOTTOMLEFT",2,1); stripe:SetPoint("BOTTOMRIGHT",-2,1); stripe:SetHeight(2)
        if color then stripe:SetColorTexture(color.r,color.g,color.b,1) end
      end
      for i,a in ipairs(activities) do
        go[i]=M.btn(f,18+(i-1)*96,130,93,a,function() c.activity=i; refresh() end)
      end
      heading=M.label(f,22,177,560,"","GameFontNormalLarge")
      tip=M.label(f,22,206,560,"")
      if M.active.plan then
        M.btn(f,332,240,124,"Class Planner",function() f:Hide(); M.action("plan") end)
      end
      done=CreateFrame("CheckButton",nil,f,"UICheckButtonTemplate")
      done:SetSize(26,26); done:SetPoint("TOPLEFT",16,-243)
      done:SetScript("OnClick",function(self) c.done[selected()..c.activity]=not not self:GetChecked() end)
      M.label(f,47,250,285,"Preparation checked")
      M.btn(f,462,240,126,"Refresh",refresh)
      gear=M.label(f,22,286,564,"","GameFontNormal")
      tracker=M.label(f,22,311,564,"")
      ammo=M.label(f,425,311,161,"","GameFontNormal")
      ammo:SetJustifyH("RIGHT")
      guide=M.label(f,22,338,564,"")
      singleLine(gear); singleLine(tracker); singleLine(ammo); singleLine(guide)
      trackingHover=CreateFrame("Frame",nil,f)
      trackingHover:SetPoint("TOPLEFT",22,-311)
      trackingHover:SetSize(397,20)
      trackingHover:EnableMouse(true)
      trackingHover:SetScript("OnEnter",function(self)
        if not trackingDetail then return end
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:SetText("Active minimap tracking")
        GameTooltip:AddLine(trackingDetail,1,1,1,true)
        GameTooltip:Show()
      end)
      trackingHover:SetScript("OnLeave",function() GameTooltip:Hide() end)
      M.btn(f,18,379,111,"Goals",function() if M.active.goals then f:Hide(); M.action("goals") else M.say("Enable Fieldbook.") end end)
      M.btn(f,133,379,110,"Guides",function() M.slash("OPENXP","guides","OpenXP") end)
      M.btn(f,248,379,110,"Gear",function() M.slash("GEARQUEST","","GearQuestForever") end)
      M.btn(f,363,379,110,"Talents",function() if M.active.plan then f:Hide(); M.planOpen(2) else tab("talents") end end)
      M.btn(f,478,379,110,"Instances",function() tab("dungeons") end)
      M.btn(f,18,414,111,"Find group",function() M.slash("LFGFOREVER","","LFGForever") end)
      shop=M.btn(f,133,414,160,"Ammo vendor",vendor)
      tools=M.btn(f,298,414,150,"Hunter tools",function() f:Hide(); M.action("hunter") end)
      if M.active.quests then
        M.btn(f,453,414,136,"Quest Desk",function() f:Hide(); M.action("quests") end)
      end
      M.label(f,22,466,560,"My class follows your character. Other classes preview their preparation lists.","GameFontHighlightSmall")
    end
    f:Show(); refresh()
  end
end)
