local _,M=...
M.file("style",function()
  local prefs=MRFCharacter.appearance
  local scenes={}
  local folder=[[Interface\AddOns\MugRootilitiesForever\Media\Tavern\]]
  local particles={
    halloween={.64,.46,.90}, winter={.73,.91,1}, spring={.85,.72,.44},
    summer={1,.55,.19}, tavern={.95,.65,.31},
  }
  local accents={
    halloween={.005,.49,.005,.48}, winter={.505,.995,.005,.48},
    spring={.005,.49,.49,.995}, summer={.505,.995,.49,.995},
  }
  local function animate(scene,elapsed)
    scene.elapsed=scene.elapsed+elapsed
    if scene.elapsed<.075 then return end
    scene.time=scene.time+scene.elapsed
    scene.elapsed=0
    local w,h=scene.frame:GetWidth(),scene.frame:GetHeight()
    if not w or not h or h<=scene.top+12 then return end
    local band=h-scene.top-8
    local season=scene.season
    local rgb=particles[season]
    if scene.accent and scene.accent:IsShown() then
      local drift=math.sin(scene.time*1.3)
      scene.accent:ClearAllPoints()
      scene.accent:SetPoint("BOTTOMLEFT",scene.frame,"BOTTOMLEFT",6+drift*3,12+drift*6)
      scene.accent:SetAlpha(.55+drift*.08)
    end
    for i,p in ipairs(scene.dots) do
      local phase=scene.time*(.14+i*.012)+i*.37
      local progress=phase%1
      local down=season=="winter" or season=="spring"
      local side=i%2==0 and w-14 or 14
      local x=side+math.sin(phase*6.283+i)*7
      local y=scene.top+4+band*(down and progress or 1-progress)
      p:ClearAllPoints()
      p:SetPoint("CENTER",scene.frame,"TOPLEFT",x,-y)
      p:SetColorTexture(rgb[1],rgb[2],rgb[3],.48*math.sin(progress*math.pi))
    end
  end
  local function render(scene,season)
    local mode=prefs.sceneMode or "still"
    local height=scene.frame:GetHeight()
    local enabled=mode~="off" and not M.inCombat and (type(height)~="number" or height>scene.top+2)
    if scene.season~=season then
      scene.season=season
      scene.art:SetTexture(folder..season)
    end
    scene.art:SetShown(enabled)
    local running=enabled and mode=="motion" and scene.motion and scene.frame:IsVisible()
    local accent=enabled and scene.motion and (prefs.artLevel or "full")=="full" and accents[season]
    if accent and not scene.accent then
      scene.accent=scene.frame:CreateTexture(nil,"BORDER",nil,3)
      scene.accent:SetTexture(folder.."accents")
      local size=scene.hud and 42 or 72
      scene.accent:SetSize(size,size)
    end
    if scene.accent then
      scene.accent:SetShown(accent and true or false)
      if accent then
        scene.accent:SetTexCoord(unpack(accent))
        scene.accent:ClearAllPoints()
        scene.accent:SetPoint("BOTTOMLEFT",scene.frame,"BOTTOMLEFT",6,12)
        scene.accent:SetAlpha(.52)
      end
    end
    if running and not scene.dots then
      scene.dots={}
      for i=1,6 do
        local p=scene.frame:CreateTexture(nil,"BORDER",nil,4)
        p:SetSize(i%2+2,i%2+2)
        scene.dots[i]=p
      end
    end
    for _,dot in ipairs(scene.dots or {}) do dot:SetShown(running) end
    scene.driver:SetScript("OnUpdate",running and function(_,elapsed) animate(scene,elapsed) end or nil)
  end
  function M.refreshTavernScenes()
    local _,season=M.activeSeason()
    for _,scene in ipairs(scenes) do render(scene,season or "tavern") end
  end
  function M.attachTavernScene(frame,top,hud)
    local art=frame:CreateTexture(nil,"BORDER",nil,2)
    art:SetPoint("TOPLEFT",2,-top)
    art:SetPoint("BOTTOMRIGHT",-2,2)
    art:SetAlpha(hud and .18 or .30)
    local driver=CreateFrame("Frame",nil,frame)
    local scene={frame=frame,art=art,driver=driver,top=top,time=0,elapsed=0,hud=hud,motion=not hud or top>1}
    scenes[#scenes+1]=scene
    driver:SetScript("OnShow",function()
      local _,season=M.activeSeason()
      render(scene,season or "tavern")
    end)
    if hud and top>1 then
      frame:HookScript("OnSizeChanged",function()
        local _,season=M.activeSeason()
        render(scene,season or "tavern")
      end)
    end
    local _,season=M.activeSeason()
    render(scene,season or "tavern")
  end
end)
