local _,M=...
M.file("style",function()
  local prefs=MRFCharacter.appearance or {}
  MRFCharacter.appearance=prefs
  prefs.theme=prefs.theme or "signature"
  prefs.size=prefs.size or 100
  local panel,info,box
  local cueOrder={"launcher","goal","urgent"}
  local cueDefs={
    launcher={id=852,alt=862,cd=0.4,label="Menu open"},
    goal={id=878,cd=1.5,label="Goal"},
    urgent={id=8959,cd=5.0,label="Urgent"},
  }
  local lastCueTime={}
  function M.playCue(kind,preview)
    if prefs.soundEnabled~=true then return end
    local def=cueDefs[kind]
    if not def then return end
    local now=GetTime and GetTime() or 0
    local key=preview and kind.."Preview" or kind
    if lastCueTime[key] and now-lastCueTime[key]<def.cd then return end
    local soundID=(kind=="launcher" and prefs.launcherCue==3 and def.alt) or def.id
    lastCueTime[key]=now
    M.read(PlaySound,soundID,"SFX")
  end
  function M.playInterfaceCue()
    M.playCue("launcher")
  end

  M.seasons={
    halloween={name="Halloween",rim={.910,.478,.141,1},accent={.910,.478,.141},secondary={.322,.878,.420},tint={.094,.075,.114,.94}},
    winter={name="Winter Veil",rim={.431,.776,.902,1},accent={.431,.776,.902},secondary={.820,.263,.263},tint={.075,.110,.105,.94}},
    spring={name="Spring",rim={.463,.725,.278,1},accent={.447,.710,.910},secondary={.702,.612,.816},tint={.086,.106,.094,.94}},
    summer={name="Midsummer",rim={.941,.541,.141,1},accent={1,.784,.271},secondary={.941,.541,.141},tint={.110,.082,.094,.94}},
  }
  local seasonOrder={"halloween","winter","spring","summer"}
  local artwork={}
  local artPath=[[Interface\AddOns\MugRootilitiesForever\Media\Seasons\]]
  local defaultDates={
    halloween={{10,18},{11,1}},
    winter={{12,15},{1,2}},
    spring={{4,1},{4,25}},
    summer={{6,21},{7,5}},
  }
  local function dayKey(month,day)
    if type(month)=="number" and type(day)=="number" and month>=1 and month<=12 and day>=1 and day<=31 then
      return month*100+day
    end
  end
  function M.detectSeason()
    local t=M.read(date,"*t")
    local today=type(t)=="table" and dayKey(t.month,t.day)
    if not today then return end
    local overrides=type(prefs.seasonDates)=="table" and prefs.seasonDates or {}
    for _,k in ipairs(seasonOrder) do
      local pair=overrides[k]
      local start=type(pair)=="table" and type(pair[1])=="table" and dayKey(unpack(pair[1]))
      local finish=type(pair)=="table" and type(pair[2])=="table" and dayKey(unpack(pair[2]))
      if not start or not finish then
        start=dayKey(unpack(defaultDates[k][1]))
        finish=dayKey(unpack(defaultDates[k][2]))
      end
      if start<=finish then
        if today>=start and today<=finish then return k end
      elseif today>=start or today<=finish then return k end
    end
  end
  function M.activeSeason()
    local mode=prefs.seasonMode or "auto"
    if mode=="off" then return nil end
    if mode=="manual" then
      local k=M.seasons[prefs.seasonPack] and prefs.seasonPack or "halloween"
      return M.seasons[k],k
    end
    local k=M.detectSeason()
    if k then return M.seasons[k],k end
  end
  function M.refreshFlourishes(set)
    local list=set or M.flourishes or {}
    local pack,id=M.activeSeason()
    local full=(prefs.artLevel or "full")=="full"
    local visible=pack and not M.inCombat
    local show=visible and full
    for tex in pairs(list) do
      if show then
        tex:SetColorTexture(pack.secondary[1],pack.secondary[2],pack.secondary[3],.9)
        tex:Show()
      else
        tex:Hide()
      end
    end
    for texture,options in pairs(artwork) do
      local active=visible and (full or not options.fullOnly)
      local path=active and artPath..id or options.fallback
      texture:SetTexture(path)
      texture:SetSize(active and options.size or options.width,active and options.size or options.height)
      texture:SetShown(path~=nil)
    end
    if M.refreshTavernScenes then M.refreshTavernScenes() end
  end
  function M.attachSeasonArt(texture,size,fallback,width,height)
    artwork[texture]={size=size,width=width or size,height=height or size,fallback=fallback,fullOnly=not fallback}
    M.refreshFlourishes()
  end
  M.inCombat=InCombatLockdown and InCombatLockdown() or false
  local combatWatcher=CreateFrame("Frame")
  combatWatcher:RegisterEvent("PLAYER_REGEN_DISABLED")
  combatWatcher:RegisterEvent("PLAYER_REGEN_ENABLED")
  combatWatcher:SetScript("OnEvent",function(_,ev)
    M.inCombat=(ev=="PLAYER_REGEN_DISABLED")
    M.refreshFlourishes()
  end)

  local function media()
    if prefs.theme~="auto" then return end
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
    local pack=M.activeSeason()
    if pack and prefs.theme~="classic" then return unpack(pack.accent) end
    if prefs.theme=="classic" then return .99,.78,.45 end
    return .851,.510,.169
  end
  local signature={
    frame={.078,.090,.110,.92}, header={.098,.114,.141,.96}, control={.110,.125,.157,.96},
    row={.094,.110,.137,.94}, edge={.612,.455,.267,1}, divider={.180,.208,.259,.85},
  }
  local classic={
    frame={.133,.122,.110,.94}, header={.173,.145,.118,.96}, control={.235,.165,.118,.96},
    row={.157,.133,.114,.94}, edge={.710,.537,.298,1}, divider={.46,.28,.11,.8},
  }
  local shade={frame=0,header=.025,control=.055,row=.020,edge=.18,divider=.14}
  local alpha={frame=.92,header=.96,control=.96,row=.94,edge=1,divider=.85}
  function M.chromeColor(role)
    if role=="hover" then
      if prefs.theme=="signature" or not media() then return .431,.776,.902,.22 end
      local r,g,b=accent()
      return r,g,b,.22
    end
    local pack=M.activeSeason()
    if role=="frame" then
      local m=media()
      local color=prefs.theme=="classic" and classic.frame or (m and m.backdropfadecolor)
        or (pack and pack.tint) or signature.frame
      return color[1],color[2],color[3],(prefs.opacity or 60)/100
    end
    if role=="edge" and pack and prefs.theme~="classic" then
      return unpack(pack.rim)
    end
    if prefs.theme=="classic" then return unpack(classic[role]) end
    local m=media()
    local c=m and m.backdropfadecolor
    if c then
      local offset=shade[role]
      local function channel(v) return math.max(0,math.min(1,v+offset)) end
      return channel(c[1]),channel(c[2]),channel(c[3]),alpha[role]
    end
    return unpack(signature[role])
  end
  function M.tint(t,r,g,b,a)
    local m=media()
    if r>.70 then
      local x,y,z=accent()
      t:SetColorTexture(x,y,z,a)
    elseif prefs.theme=="classic" then
      if r>.11 then t:SetColorTexture(.235,.165,.118,a) else t:SetColorTexture(.133,.122,.110,a) end
    elseif m and m.backdropfadecolor then
      local c=m.backdropfadecolor
      local s=r>.11 and .06 or 0
      t:SetColorTexture(math.min(1,c[1]+s),math.min(1,c[2]+s),math.min(1,c[3]+s),a)
    else t:SetColorTexture(r,g,b,a) end
  end
  function M.font(f,style)
    local m=media()
    if m and m.normFont then
      local size=style:find("Large") and 16 or style:find("Small") and 11 or 12
      f:SetFont(m.normFont,size,"OUTLINE")
    else f:SetFontObject(style) end
    if style:find("Normal") then
      local r,g,b=accent()
      f:SetTextColor(r,g,b)
    end
  end
  local patterns={}
  function M.scale(f)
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

  local seasonBtn,packBtn,artBtn,sceneBtn,soundBtn,cueBtn,opacityBtn
  local previewCueIdx=1
  local function refresh()
    M.restyle()
    local source=prefs.theme=="signature" and "Signature MRF"
      or prefs.theme=="classic" and "Classic"
      or (media() and (M.loaded("ElvUI_MerathilisUI") and "Profile Match (MerathilisUI)" or "Profile Match (ElvUI)") or "Signature MRF (No ElvUI)")
    local pack=M.activeSeason()
    local seasonText=pack and pack.name or "Base Skin"
    info:SetText(source.."  •  "..prefs.size.."%  •  "..seasonText.."  •  "..(prefs.hex and "#"..prefs.hex or "Default Accent"))
    if seasonBtn then
      local m=prefs.seasonMode or "auto"
      seasonBtn:SetText("Season: "..(m=="off" and "Off" or m=="manual" and "Manual" or "Auto"))
      local pk=M.seasons[prefs.seasonPack] and prefs.seasonPack or "halloween"
      packBtn:SetText("Pack: "..M.seasons[pk].name)
      packBtn:SetEnabled(m=="manual")
      artBtn:SetText("Art: "..((prefs.artLevel or "full")=="full" and "Full" or "Subtle"))
      local scene=prefs.sceneMode or "still"
      sceneBtn:SetText("Scene: "..(scene=="motion" and "Motion" or scene=="off" and "Off" or "Still"))
      soundBtn:SetText(prefs.soundEnabled and "Sound: On" or "Sound: Off")
      cueBtn:SetText("Cue: "..cueDefs[cueOrder[previewCueIdx]].label)
      opacityBtn:SetText("Fill: "..(prefs.opacity or 60).."%")
    end
  end
  function M.hideAppearance()
    if panel then panel:Hide() end
  end
  M.actions.style=function()
    if M.hideTradeWindows then M.hideTradeWindows() end
    if not panel then
      panel=M.panel("Style","MRF   /   Appearance",510)
      local previewArt=panel:CreateTexture(nil,"ARTWORK")
      previewArt:SetPoint("TOPLEFT",500,-371)
      M.attachSeasonArt(previewArt,68)
      info=M.label(panel,20,54,565,"")
      M.btn(panel,18,80,104,"Signature",function() prefs.theme="signature"; prefs.hex=nil; box:SetText(""); refresh() end)
      M.btn(panel,126,80,112,"Profile Match",function() prefs.theme="auto"; prefs.hex=nil; box:SetText(""); refresh() end)
      M.btn(panel,242,80,82,"Classic",function() prefs.theme="classic"; prefs.hex=nil; box:SetText(""); refresh() end)
      for i,n in ipairs({85,100,115,130}) do
        M.btn(panel,330+(i-1)*64,80,60,n.."%",function() prefs.size=n; refresh() end)
      end
      M.label(panel,20,122,163,"Accent • hex color")
      box=M.entry(panel,192,115,118,7)
      M.btn(panel,328,115,148,"Set accent",function()
        local h=box:GetText():gsub("^#","")
        if #h~=6 or not h:match("^%x+$") then M.say("Enter six hex digits, for example D9822B."); return end
        prefs.hex=h; box:ClearFocus(); refresh()
      end)
      seasonBtn=M.btn(panel,18,152,132,"",function()
        local nextMode={auto="manual",manual="off",off="auto"}
        prefs.seasonMode=nextMode[prefs.seasonMode or "auto"]
        refresh()
      end)
      packBtn=M.btn(panel,156,152,152,"",function()
        local cur=M.seasons[prefs.seasonPack] and prefs.seasonPack or "halloween"
        for i,k in ipairs(seasonOrder) do
          if k==cur then prefs.seasonPack=seasonOrder[i%#seasonOrder+1]; break end
        end
        refresh()
      end)
      artBtn=M.btn(panel,314,152,124,"",function()
        prefs.artLevel=(prefs.artLevel or "full")=="full" and "subtle" or "full"
        refresh()
      end)
      sceneBtn=M.btn(panel,444,152,146,"",function()
        local nextMode={still="motion",motion="off",off="still"}
        prefs.sceneMode=nextMode[prefs.sceneMode or "still"]
        refresh()
      end)
      M.label(panel,20,190,562,"ElvUI DataText inherits host styling; MRF owns Launcher & seasonal accents. Class & warning colors stay distinct.")
      M.hudIdentityOptions(panel,224)
      soundBtn=M.btn(panel,20,458,132,"",function()
        prefs.soundEnabled=not prefs.soundEnabled or nil
        refresh()
      end)
      cueBtn=M.btn(panel,160,458,164,"",function()
        previewCueIdx=previewCueIdx%#cueOrder+1
        refresh()
      end)
      M.btn(panel,332,458,100,"Preview",function()
        if not prefs.soundEnabled then M.say("Sound is Off. Enable Sound to preview audio cues."); return end
        M.playCue(cueOrder[previewCueIdx],true)
      end)
      opacityBtn=M.btn(panel,440,458,132,"",function()
        local nextOpacity={[45]=60,[60]=75,[75]=45}
        prefs.opacity=nextOpacity[prefs.opacity or 60]
        refresh()
      end)
    end
    box:SetText(prefs.hex or "")
    panel:Show(); refresh()
  end
end)
