-- Only the active ElvUI profile, and only after Apply. No binding or slot changes.
local _,M=...
M.file("bars",function()
  MRFAccount.layouts=MRFAccount.layouts or {}
  local backups=MRFAccount.layouts
  local panel,profile,detail,apply,restore,preview,ghost,selected
  local cells={}
  local function get()
    local e=type(ElvUI)=="table" and ElvUI[1]
    local id=e and e.data and e.data.keys and e.data.keys.profile
    local db=e and e.db
    local ab=db and db.actionbar
    if not (id and ab and ab.bar5 and ab.barPet and db.movers and e.GetModule and e.SetMoverPoints
      and e.CreatedMovers and e.CreatedMovers.ElvAB_5 and e.CreatedMovers.PetAB) then return end
    local bars=e:GetModule("ActionBars",true)
    if bars and bars.UpdateButtonSettings and bars.handledBars and bars.handledBars.bar5 then return id,e,bars end
  end
  local function fit(e)
    local bar,pet=e.db.actionbar.bar5,e.db.actionbar.barPet
    local w=UIParent:GetWidth()
    if not w or w<1900 then return "Designed for at least 1900 UI units wide. Use ElvUI movers for this scale." end
    if not bar.enabled or bar.buttons~=12 or bar.buttonsPerRow~=12 or not pet.enabled
        or pet.buttons>10 or pet.buttonsPerRow<pet.buttons or pet.buttonSize>26 then
      return "Requires a 12-wide Bar 5 and one enabled pet row with buttons up to 26."
    end
  end
  local function snapshot(e)
    local db=e.db
    local b=db.actionbar.bar5
    return {utility=db.movers.ElvAB_5,pet=db.movers.PetAB,size=b.buttonSize,height=b.buttonHeight,spacing=b.buttonSpacing}
  end
  local preset={utility="BOTTOM,UIParent,BOTTOM,-335,48",pet="BOTTOM,UIParent,BOTTOM,-335,15",
    size=28,height=28,spacing=3}
  local function write(e,bars,s)
    local b=e.db.actionbar.bar5
    b.buttonSize,b.buttonHeight,b.buttonSpacing=s.size,s.height,s.spacing
    e.db.movers.ElvAB_5,e.db.movers.PetAB=s.utility,s.pet
    bars:UpdateButtonSettings("bar5")
    e:SetMoverPoints("ElvAB_5")
    e:SetMoverPoints("PetAB")
  end
  local function hide()
    if ghost then ghost:Hide() end
    preview:SetText("Preview rows")
  end
  local function refresh(message)
    hide()
    local id,e=get()
    selected=id
    profile:SetText(id and ("ElvUI profile   /   "..id) or "ElvUI action bars unavailable")
    local reason=id and fit(e)
    apply:SetEnabled(id~=nil and not reason and not backups[id])
    restore:SetEnabled(id~=nil and backups[id]~=nil)
    preview:SetEnabled(id~=nil and not reason)
    detail:SetText(message or (id and backups[id] and "Original saved. Restore replaces subsequent edits to these two rows.") or reason or
      (id and "Check the cyan outlines against your chat, cast bar and center stack." or "Enable ElvUI and its action bars to use this layout."))
  end
  local function change(undo)
    if InCombatLockdown and InCombatLockdown() then M.say("Adjust bars after combat."); return end
    local id,e,bars=get()
    if not id or selected~=id then refresh("Profile changed. Review it before continuing."); return end
    local original=backups[id]
    if undo and not original or not undo and (original or fit(e)) then refresh(); return end
    local current=snapshot(e)
    if not undo then backups[id]=current end
    local ok,err=pcall(write,e,bars,undo and original or preset)
    if not ok then
      local reverted=pcall(write,e,bars,current)
      if reverted and not undo then backups[id]=nil end
      M.say(tostring(err))
      refresh(reverted and "ElvUI rejected the change. Previous positions restored." or "Refresh failed. Reload the UI and check Restore.")
      return
    end
    if undo then backups[id]=nil end
    refresh(undo and "Original rows restored." or "Applied. You can restore the original rows here after a reload.")
  end
  local function draw()
    if ghost and ghost:IsShown() then hide(); return end
    local id,e=get()
    if not id or selected~=id or fit(e) then refresh(); return end
    if not ghost then
      ghost=CreateFrame("Frame",nil,UIParent)
      ghost:SetAllPoints(UIParent)
      ghost:SetFrameStrata("DIALOG")
    end
    local pet=e.db.actionbar.barPet
    local function paint()
      for _,cell in ipairs(cells) do cell:Hide(); cell.fill:Hide() end
      local slot=0
      local function row(y,n,size,gap)
        local left=-335-(n*size+(n-1)*gap)/2
        for i=1,n do
          slot=slot+1
          local box=cells[slot]
          if not box then
            box=ghost:CreateTexture(nil,"OVERLAY")
            cells[slot]=box
            box:SetColorTexture(0,.88,1,.92)
            local fill=ghost:CreateTexture(nil,"OVERLAY",nil,1)
            box.fill=fill
            fill:SetPoint("TOPLEFT",box,1,-1)
            fill:SetPoint("BOTTOMRIGHT",box,-1,1)
            fill:SetColorTexture(.02,.08,.1,.86)
          end
          box:Show(); box.fill:Show()
          box:ClearAllPoints()
          box:SetPoint("BOTTOMLEFT",UIParent,"BOTTOM",left+(i-1)*(size+gap),y)
          box:SetSize(size,size)

        end
      end
      row(48,12,28,3)
      row(15,pet.buttons,pet.buttonSize,pet.buttonSpacing)
    end
    paint()
    ghost:Show()
    preview:SetText("Hide preview")
  end
  M.actions.bars=function()
    if not panel then
      panel=M.panel("Bars","MRF   /   ElvUI layout",309)
      profile=M.label(panel,20,56,565,"","GameFontNormalLarge")
      profile:SetWordWrap(false)
      M.label(panel,20,88,565,"Bar 5     |cff39dcff12 × 28|r     Utility row to the left of the main stack")
      M.label(panel,20,111,565,"Pet         |cff39dcffCentered below Bar 5|r     Existing size and bindings")
      M.label(panel,20,145,565,"Keeps the center stack, cast bar and right edge in place. Applying affects everyone sharing this ElvUI profile. Preview shows approximate button positions.")
      detail=M.label(panel,20,196,566,"","GameFontNormal")
      preview=M.btn(panel,18,242,140,"Preview rows",draw)
      apply=M.btn(panel,163,242,138,"Apply layout",function() change(false) end)
      restore=M.btn(panel,306,242,138,"Restore rows",function() change(true) end)
      M.btn(panel,449,242,142,"ElvUI movers",function()
        local e=type(ElvUI)=="table" and ElvUI[1]
        if not (e and e.ToggleMoveMode) or (InCombatLockdown and InCombatLockdown()) then M.say("Open ElvUI outside combat."); return end
        panel:Hide(); e:ToggleMoveMode("ACTIONBARS")
      end)
      M.label(panel,20,279,566,"Bottom anchors     X -335    /    Bar 5 Y 48    /    Pet Y 15","GameFontHighlightSmall")
      panel:SetScript("OnHide",hide)
      panel:RegisterEvent("PLAYER_REGEN_DISABLED")
      panel:SetScript("OnEvent",hide)
    end
    panel:Show(); refresh()
  end
end)
