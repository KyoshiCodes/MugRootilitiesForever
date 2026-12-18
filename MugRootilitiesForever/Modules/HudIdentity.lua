local _,M=...
M.file("style",function()
  local R=M.read
  local prefs=MRFCharacter.appearance or {theme="auto",size=100}
  MRFCharacter.appearance=prefs
  local art={
    DRUID={"Spell_Nature_HealingTouch","Ability_Druid_CatForm"},
    HUNTER={"INV_Weapon_Bow_07","INV_Ammo_Arrow_02","Ability_Hunter_BeastCall"},
    MAGE={"Spell_Frost_FrostBolt02","Spell_Fire_FireBall02"},
    PALADIN={"Spell_Holy_HolyBolt","Spell_Holy_SealOfProtection"},
    PRIEST={"Spell_Holy_PowerWordShield","Spell_Holy_Renew"},
    ROGUE={"INV_Weapon_ShortBlade_05","Ability_Stealth"},
    SHAMAN={"Spell_Nature_Lightning","Spell_Nature_StoneClawTotem"},
    WARLOCK={"Spell_Shadow_ShadowBolt","Spell_Shadow_SummonImp"},
    WARRIOR={"INV_Sword_04","Ability_Warrior_BattleShout"},
  }
  local factions={
    Alliance={item=18606,icon="Achievement_PVP_A_01",color={.35,.66,1}},
    Horde={item=18607,icon="Achievement_PVP_H_01",color={1,.35,.32}},
  }
  local modes={off="Off",class="Class motifs",character="Race & faction"}
  local sources={profile="Profile",class="Class",faction="Faction"}
  local attached={}
  local target="both"
  local overrides={dock="hudDockArt",launcher="hudLauncherArt"}
  local accentOverrides={dock="hudDockAccent",launcher="hudLauncherAccent"}
  local function accentFor(surface)
    return prefs[accentOverrides[surface]] or prefs.hudAccent or "profile"
  end
  local function modeFor(surface)
    return prefs[overrides[surface]] or prefs.hudArt or "off"
  end
  local events={"PLAYER_ENTERING_WORLD","PLAYER_EQUIPMENT_CHANGED","UNIT_INVENTORY_CHANGED",
    "UNIT_PET","UNIT_PORTRAIT_UPDATE","UNIT_FACTION"}
  local watcher=CreateFrame("Frame")
  local watching
  local function icon(name)
    return "Interface\\Icons\\"..name
  end
  local function inventory(slot,fallback)
    local texture=R(GetInventoryItemTexture,"player",slot)
    if (type(texture)=="number" and texture>0) or (type(texture)=="string" and texture~="") then return texture end
    return icon(fallback)
  end
  local function identity(mode,class,faction)
    local motifs=art[class]
    local badge=class and icon("ClassIcon_"..class) or M.logo
    local entries={}
    if mode=="class" then
      if class=="HUNTER" then
        entries={{texture=inventory(18,motifs[1])},{texture=inventory(0,motifs[2])},
          {texture=icon(motifs[3]),portrait=R(UnitExists,"pet") and "pet" or nil}}
      elseif motifs then
        for _,name in ipairs(motifs) do entries[#entries+1]={texture=icon(name)} end
      else entries[1]={texture=badge} end
    elseif mode=="character" then
      entries={{texture=badge,portrait="player"},{texture=badge}}
      if faction then
        local texture=R(C_Item and C_Item.GetItemIconByID,faction.item)
        entries[3]={texture=type(texture)=="number" and texture>0 and texture or icon(faction.icon)}
      end
    end
    return entries
  end

  function M.refreshHudIdentity()
    local _,class=R(UnitClass,"player")
    local faction=factions[R(UnitFactionGroup,"player")]
    local colors={class=RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]}
    if faction then
      local r,g,b=unpack(faction.color)
      colors.faction={r=r,g=g,b=b}
    end
    local cache={}
    local active=false
    for _,surface in ipairs(attached) do
      local options=surface.options
      local surfaceID=options.surface=="preview" and target or options.surface
      local mode,accent=modeFor(surfaceID),accentFor(surfaceID)
      local color=colors[accent]
      local entries=cache[mode]
      if not entries then entries=identity(mode,class,faction); cache[mode]=entries end
      local count=math.min(options.slots,#entries)
      active=active or count>0 or accent=="faction"
      for i=1,options.slots do
        local pair=surface.marks[i]
        if i<=count then
          if not pair then
            local edge=M.chrome(surface.parent,"edge","ARTWORK")
            edge:SetSize(18,18)
            local texture=surface.parent:CreateTexture(nil,"OVERLAY")
            texture:SetPoint("CENTER",edge); texture:SetSize(16,16)
            pair={edge=edge,texture=texture}
            surface.marks[i]=pair
          end
          pair.edge:ClearAllPoints()
          local x=options.x+19*(options.right and i-count or i-1)
          pair.edge:SetPoint(options.right and "RIGHT" or "CENTER",surface.parent,
            options.right and "TOPRIGHT" or "TOPLEFT",x,options.y)
          local art=entries[i]
          local rendered=art.portrait and type(SetPortraitTexture)=="function" and pcall(SetPortraitTexture,pair.texture,art.portrait)
          if rendered then pair.texture:SetTexCoord(0,1,0,1)
          else
            pair.texture:SetTexture(art.texture)
            pair.texture:SetTexCoord(.08,.92,.08,.92)
          end
          pair.edge:Show(); pair.texture:Show()
        elseif pair then
          pair.edge:Hide(); pair.texture:Hide()
        end
      end
      if options.resize then options.resize(19*count) end
      if options.line then
        if color then options.line:SetColorTexture(color.r,color.g,color.b,options.alpha or 1)
        else M.paint(options.line,.86,.57,.27,options.alpha or 1) end
      end
    end
    if active~=watching then
      watching=active
      for _,event in ipairs(events) do
        if active then watcher:RegisterEvent(event) else watcher:UnregisterEvent(event) end
      end
    end
  end

  watcher:SetScript("OnEvent",function(_,event,unit)
    if event:sub(1,5)=="UNIT_" and unit~="player" and unit~="pet" then return end
    M.refreshHudIdentity()
  end)

  function M.hudIdentityAttach(parent,options)
    attached[#attached+1]={parent=parent,options=options,marks={}}
    M.refreshHudIdentity()
  end

  function M.hudIdentityCaption()
    if modeFor("dock")=="off" then return end
    local class=R(UnitClass,"player")
    local race=R(UnitRace,"player")
    local faction,localized=R(UnitFactionGroup,"player")
    local parts={}
    if race then parts[#parts+1]=race end
    if class then parts[#parts+1]=class end
    if localized or faction then parts[#parts+1]=localized or faction end
    return table.concat(parts,"   •   ")
  end

  function M.hudIdentityOptions(panel,baseY)
    local dy=(baseY or 244)-244
    M.flat(panel,20,244+dy,564,"GameFontNormal"):SetText("HUD identity   •   Field Dock and Launcher")
    local picks={}
    local sourceButton,targetButton
    local names={both="Both surfaces",dock="Field Dock",launcher="Launcher"}
    local nextTarget={both="dock",dock="launcher",launcher="both"}
    local function repaint()
      local mixedArt=target=="both" and (prefs.hudDockArt or prefs.hudLauncherArt)
      local mixedAccent=target=="both" and (prefs.hudDockAccent or prefs.hudLauncherAccent)
      targetButton:SetText((mixedArt or mixedAccent) and "Both (mixed)" or names[target])
      for mode,mark in pairs(picks) do mark:SetShown(not mixedArt and modeFor(target)==mode) end
      sourceButton:SetText("Accent: "..(mixedAccent and "Mixed" or sources[accentFor(target)] or "Profile"))
      M.refreshHudIdentity()
    end
    for i,mode in ipairs({"off","class","character"}) do
      local button=M.btn(panel,20+(i-1)*126,271+dy,119,modes[mode],function()
        if target=="both" then
          prefs.hudArt=mode~="off" and mode or nil
          prefs.hudDockArt,prefs.hudLauncherArt=nil,nil
        else prefs[overrides[target]]=mode end
        repaint()
      end)
      picks[mode]=M.selection(button)
    end
    local order={profile="class",class="faction",faction="profile"}
    sourceButton=M.btn(panel,405,271+dy,183,"",function()
      local source=order[accentFor(target)] or "profile"
      if target=="both" then
        prefs.hudAccent=source~="profile" and source or nil
        prefs.hudDockAccent,prefs.hudLauncherAccent=nil,nil
      else prefs[accentOverrides[target]]=source end
      repaint()
    end)
    targetButton=M.btn(panel,20,313+dy,149,"",function()
      target=nextTarget[target]
      repaint()
    end)
    M.flat(panel,179,320+dy,280,"GameFontHighlightSmall"):SetText("Choose a surface, then set artwork or accent.")
    local line=panel:CreateTexture(nil,"ARTWORK")
    line:SetPoint("TOPRIGHT",-20,-(344+dy)); line:SetSize(112,2)
    M.hudIdentityAttach(panel,{surface="preview",slots=3,x=-29,y=-(329+dy),right=true,line=line})
    repaint()
  end
end)
