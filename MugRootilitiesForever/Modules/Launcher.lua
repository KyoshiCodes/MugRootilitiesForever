local _,M=...
local panel
local function combat()
  return InCombatLockdown and InCombatLockdown()
end

local cards={
  {"home",nil,"Overview and next actions"},
  {"quests",nil,"Tracked objectives and routes"},
  {"plan",nil,"Talents, leveling and equipment"},
  {"pack",nil,"Supplies and carried items"},
  {"home","Material Projects","Lists, sources and farming receipts","INV_Misc_Note_01",function() M.materialProjectOpen() end},
  {"meter",nil,"Start a run or review pickups"},
  {"pvp",nil,"Threats, encounters and rivals"},
  {"editor",nil,"Move, scale and filter HUD widgets"},
}

function M.launcherOpen()
  if combat() then return end
  if panel and panel:IsShown() then panel:Hide(); return end
  if not panel then
    panel=M.panel("Launcher","MRF   /   Launcher",330)
    for i,card in ipairs(cards) do
      local id,title,note,icon,open=unpack(card,1,5)
      local module=M.byID[id]
      local button=M.control(panel,"row")
      button:SetSize(282,55)
      button:SetPoint("TOPLEFT",16+296*((i-1)%2),-59-65*math.floor((i-1)/2))
      local image=button:CreateTexture(nil,"ARTWORK")
      image:SetSize(29,29); image:SetPoint("LEFT",10,0)
      image:SetTexture(icon and "Interface\\Icons\\"..icon or module.icon)
      image:SetTexCoord(.07,.93,.07,.93)
      local active=M.active[id]
      M.flat(button,49,8,222,active and "GameFontHighlight" or "GameFontDisableSmall"):SetText(title or module.title)
      M.flat(button,49,29,222,"GameFontHighlightSmall"):SetText(active and note or "Enable "..module.title.." in Modules")
      button:SetEnabled(not not active)
      button:SetScript("OnClick",function()
        if combat() or not M.active[id] then return end
        panel:Hide()
        if open then open() else M.action(id) end
      end)
    end
  end
  panel:Show()
end

function M.initLauncher()
  local elv=type(ElvUI)=="table" and ElvUI[1]
  local data=M.read(elv and elv.GetModule,elv,"DataTexts",true)
  if not data or type(data.RegisterDatatext)~="function" then return end
  local function update(slot)
    slot.text:SetText(M.icon(M.logo,14).."MRF")
  end
  local function click(_,button)
    if combat() then return end
    if button=="LeftButton" then M.launcherOpen()
    elseif button=="RightButton" then
      if panel then panel:Hide() end
      M.toggle()
    end
  end
  local function hover(slot)
    data:SetupTooltip(slot)
    data.tooltip:AddLine("MRF Launcher")
    data.tooltip:AddLine("Left-click to open your tools.",1,1,1)
    data.tooltip:AddLine("Right-click to manage modules.",1,1,1)
    data.tooltip:Show()
  end
  M.read(data.RegisterDatatext,data,"MRF Launcher","MRF",nil,update,nil,click,
    type(data.SetupTooltip)=="function" and data.tooltip and hover or nil)
end
