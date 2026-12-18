local _,M=...
M.file("style",function()
  local prefs=MRFCharacter.appearance or {theme="auto",size=100}
  MRFCharacter.appearance=prefs
  local panel,info,box
  local tones={"Off","Click","Bag"}
  local toneIDs={[2]=852,[3]=862}
  function M.playInterfaceCue()
    local id=toneIDs[prefs.launcherCue]
    if id then M.read(PlaySound,id,"SFX") end
  end
  local function media()
    if prefs.theme=="classic" then return end
    local e=type(ElvUI)=="table" and ElvUI[1]
    return e and e.media
  end
  local function accent()
    local m=media()
    if prefs.hex then
      local h=prefs.hex
      return tonumber(h:sub(1,2),16)/255,tonumber(h:sub(3,4),16)/255,tonumber(h:sub(5,6),16)/255
    end
    if m and m.rgbvaluecolor then return unpack(m.rgbvaluecolor) end
    if prefs.theme~="classic" then return .44,.80,.83 end
    return .99,.78,.45
  end
  local classic={
    frame={.092,.066,.035,.98}, header={.18,.108,.052,.98}, control={.31,.065,.052,.98},
    row={.16,.095,.055,.95}, edge={.03,.015,.008,1}, divider={.46,.28,.11,.8},
  }
  local shade={frame=0,header=.035,control=.074,row=.025,edge=-.035,divider=.14}
  local alpha={frame=.98,header=.98,control=.98,row=.95,edge=1,divider=.8}
  function M.chromeColor(role)
    if role=="hover" then
      local r,g,b=accent()
      return r,g,b,.22
    end
    if prefs.theme=="classic" then return unpack(classic[role]) end
    local m=media()
    local c=m and m.backdropfadecolor
    if c then
      local offset=shade[role]
      local function channel(v) return math.max(0,math.min(1,v+offset)) end
      return channel(c[1]),channel(c[2]),channel(c[3]),alpha[role]
    end
  end
  function M.tint(t,r,g,b,a)
    local m=media()
    if r>.70 then
      local x,y,z=accent()
      t:SetColorTexture(x,y,z,a)
    elseif prefs.theme=="classic" then
      if r>.11 then t:SetColorTexture(.31,.065,.052,a) else t:SetColorTexture(.092,.066,.035,a) end
    elseif m and m.backdropfadecolor then
      local c=m.backdropfadecolor
      local shade=r>.11 and .06 or 0
      t:SetColorTexture(math.min(1,c[1]+shade),math.min(1,c[2]+shade),math.min(1,c[3]+shade),a)
    else t:SetColorTexture(r,g,b,a) end
  end
  function M.font(f,style)
    local m=media()
    if m and m.normFont then
      local size=style:find("Large") and 16 or style:find("Small") and 11 or 12
      f:SetFont(m.normFont,size,"")
    else f:SetFontObject(style) end
    if style:find("Normal") then
      local r,g,b=accent()
      f:SetTextColor(r,g,b)
    end
  end
  local patterns={}
  function M.scale(f)
    -- Use the installed plugin's texture only while following its theme.
    local pattern=patterns[f]
    if media() and M.loaded("ElvUI_MerathilisUI") then
      if not pattern then
        pattern=f:CreateTexture(nil,"ARTWORK",nil,-7)
        pattern:SetAllPoints()
        pattern:SetTexture([[Interface\AddOns\ElvUI_MerathilisUI\Media\Textures\stripes]],true,true)
        pattern:SetHorizTile(true)
        pattern:SetVertTile(true)
        pattern:SetBlendMode("ADD")
        pattern:SetAlpha(.12)
        patterns[f]=pattern
      end
      pattern:Show()
    elseif pattern then pattern:Hide() end
    local s=prefs.size/100
    if UIParent.GetHeight then
      local h,w=UIParent:GetHeight(),UIParent:GetWidth()
      if h and w and h>0 and w>0 then s=math.min(s,(h-12)/612,(w-12)/680) end
    end
    f:SetScale(s)
  end
  local e=type(ElvUI)=="table" and ElvUI[1]
  if e and type(e.UpdateMedia)=="function" and hooksecurefunc then
    hooksecurefunc(e,"UpdateMedia",function() M.restyle() end)
  end
  local function refresh()
    M.restyle()
    local source=media() and (M.loaded("ElvUI_MerathilisUI") and "ElvUI + MerathilisUI" or "ElvUI") or (prefs.theme=="auto" and "MRF dark" or "MRF classic")
    info:SetText(source.."   •   "..prefs.size.."%   •   "..(prefs.hex and "#"..prefs.hex or "Profile accent"))
  end
  M.actions.style=function()
    if not panel then
      panel=M.panel("Style","MRF   /   Appearance",411)
      info=M.label(panel,20,58,565,"")
      M.btn(panel,18,88,172,"Use ElvUI theme",function() prefs.theme="auto"; prefs.hex=nil; box:SetText(""); refresh() end)
      M.btn(panel,198,88,126,"MRF classic",function() prefs.theme="classic"; prefs.hex=nil; box:SetText(""); refresh() end)
      for i,n in ipairs({85,100,115,130}) do
        M.btn(panel,328+(i-1)*66,88,64,n.."%",function() prefs.size=n; refresh() end)
      end
      M.label(panel,20,145,163,"Accent • hex color")
      box=M.entry(panel,192,138,118,7)
      M.btn(panel,328,138,148,"Set accent",function()
        local h=box:GetText():gsub("^#","")
        if #h~=6 or not h:match("^%x+$") then M.say("Enter six hex digits, for example E4A667."); return end
        prefs.hex=h; box:ClearFocus(); refresh()
      end)
      M.label(panel,20,179,562,"Choose MRF Launcher in ElvUI DataTexts to use your profile's font and panel styling.")
      M.label(panel,20,208,562,"The Field Dock logo also opens the launcher. Class colors and warning colors stay distinct.")
      M.hudIdentityOptions(panel)
      local cue
      cue=M.btn(panel,20,363,182,"Menu sound: "..(tones[prefs.launcherCue] or tones[1]),function()
        if M.read(InCombatLockdown) then return end
        local current=tones[prefs.launcherCue] and prefs.launcherCue or 1
        prefs.launcherCue=current%#tones+1
        cue:SetText("Menu sound: "..tones[prefs.launcherCue])
      end)
      M.btn(panel,210,363,100,"Preview",M.playInterfaceCue)
    end
    box:SetText(prefs.hex or "")
    panel:Show(); refresh()
  end
end)
