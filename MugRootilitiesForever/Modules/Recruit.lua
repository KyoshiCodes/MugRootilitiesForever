local _,M=...
local R=M.read
M.file("recruit",function()
  local db=MRFCharacter.recruit or {}
  MRFCharacter.recruit=db
  local panel,status,pager,pin,invite,targetCommand
  local buttons,page={},1
  local invited={}
  local perPage=6

  local function candidate(unit)
    if not R(InCombatLockdown) and type(GetGuildInfo)=="function"
       and R(UnitIsPlayer,unit) and not R(UnitIsUnit,unit,"player")
       and R(UnitCanCooperate,"player",unit) and R(CheckInteractDistance,unit,4) then
      local guid=R(UnitGUID,unit)
      local ok,guild=pcall(GetGuildInfo,unit)
      local name,realm=R(UnitFullName or UnitName,unit)
      if guid and ok and not guild and type(name)=="string" and name~="" then
        local _,class=R(UnitClass,unit)
        local color=class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
        local full=realm and realm~="" and name.."-"..realm or name
        local targetName=realm and realm~="" and name.." "..realm or name
        return {unit=unit,guid=guid,name=full,targetName=targetName,color=color,level=R(UnitLevel,unit)}
      end
    end
  end

  local function scan()
    local rows,seen={},{}
    local function add(unit)
      local row=unit and candidate(unit)
      if row and not seen[row.guid] then
        seen[row.guid]=true
        rows[#rows+1]=row
      end
    end
    add("target"); add("mouseover"); add("focus")
    for _,plate in ipairs(R(C_NamePlate and C_NamePlate.GetNamePlates) or {}) do
      add(plate.namePlateUnitToken or plate.unitToken or R(plate.GetUnit,plate))
    end
    table.sort(rows,function(a,b)
      if a.unit=="target" then return true end
      if b.unit=="target" then return false end
      return a.name<b.name
    end)
    return rows
  end

  local function inviteAPI()
    return C_GuildInfo and C_GuildInfo.Invite or GuildInvite
  end
  local function permission()
    return type(inviteAPI())=="function" and R(IsInGuild) and R(CanGuildInvite)
  end

  local function canTargetUnit(row)
    return row and not row.unit:match("^nameplate%d+$")
  end

  local function refresh()
    if not panel or not panel:IsShown() or R(InCombatLockdown) then return end
    local rows=scan()
    local pages=math.max(1,math.ceil(#rows/perPage))
    page=math.min(pages,math.max(1,page))
    local target=candidate("target")
    status:SetText(#rows.." nearby  •  "..(target and ("Selected: "..target.name) or "Select an eligible player"))
    pager:SetText(page.." / "..pages)
    pin:SetText(db.pinned and "Pinned" or "Pin on screen")
    invite:SetEnabled(target~=nil and not not permission())
    for i,button in ipairs(buttons) do
      local row=rows[(page-1)*perPage+i]
      button.row=row
      button:SetAttribute("type",canTargetUnit(row) and "target" or nil)
      button:SetAttribute("unit",row and row.unit)
      button:SetShown(row~=nil)
      if row then
        local color=row.color
        local text=row.name..(row.level and row.level>0 and ("   •   Level "..row.level) or "")
        if color then text=("|cff%02x%02x%02x%s|r"):format(color.r*255,color.g*255,color.b*255,text) end
        button:SetText(text)
      end
    end
  end

  local function sendInvite()
    local target=candidate("target")
    if not target or not permission() then M.say("Select a nearby guildless player and check your guild invite permissions."); return end
    local now=R(GetTime) or 0
    for name,time in pairs(invited) do if now-time>=30 then invited[name]=nil end end
    if invited[target.guid] then M.say("An invite was just requested for "..target.name.."."); return end
    local ok,result=pcall(inviteAPI(),target.name)
    if ok and result~=false then
      invited[target.guid]=now
      M.say("Invite requested for "..target.name..". Watch the guild response in chat.")
    else
      M.say("The client could not request that guild invitation.")
    end
  end

  local function open()
    if R(InCombatLockdown) then M.say("Open Guild Recruiting after combat."); return end
    if not panel then
      panel=M.panel("Recruit","MRF   /   Guild Recruiting",389,true)
      local actions=CreateFrame("Frame",nil,panel,"SecureHandlerStateTemplate")
      actions:SetAllPoints()
      RegisterStateDriver(actions,"visibility","[combat] hide; show")
      status=M.label(panel,18,62,566,"")
      M.label(panel,18,91,566,"Click a name or select the player in the world.","GameFontHighlightSmall")
      targetCommand=M.entry(actions,18,372,574,120)
      targetCommand:Hide()
      local commandHint=M.label(actions,18,407,574,"Copy this command, paste it into WoW chat, and press Enter.","GameFontHighlightSmall")
      commandHint:Hide()
      panel:HookScript("OnHide",function()
        if R(InCombatLockdown) then return end
        targetCommand:ClearFocus()
        targetCommand:Hide()
        commandHint:Hide()
        panel:SetHeight(389)
      end)
      for i=1,perPage do
        local b=M.control(actions,"row","SecureActionButtonTemplate")
        b:SetPoint("TOPLEFT",18,-(110+(i-1)*31)); b:SetSize(574,28)
        b:RegisterForClicks("LeftButtonUp")
        b:SetAttribute("useOnKeyDown",false)
        b:SetScript("PreClick",function(self)
          if R(InCombatLockdown) then return end
          local row=self.row
          local current=row and candidate(row.unit)
          local valid=current and current.guid==row.guid
          local direct=valid and canTargetUnit(current) and not R(SpellIsTargeting) and not R(CursorHasItem)
          self:SetAttribute("type",direct and "target" or nil)
          self:SetAttribute("unit",direct and current.unit or nil)
          if valid and not canTargetUnit(current) then
            if not current.targetName:find("[%c|/%[%];]") then
              panel:SetHeight(449)
              targetCommand:SetText("/targetexact "..current.targetName)
              targetCommand:Show()
              commandHint:Show()
              targetCommand:SetFocus()
              targetCommand:HighlightText()
            else
              M.say("Select "..current.name.." in the world to target them.")
            end
          end
        end)
        buttons[i]=b
      end
      M.btn(actions,18,309,50,"<",function() page=page-1;refresh() end)
      pager=M.label(actions,77,315,68,"","GameFontHighlightSmall")
      M.btn(actions,146,309,50,">",function() page=page+1;refresh() end)
      pin=M.btn(actions,205,309,139,"",function() db.pinned=not db.pinned or nil;refresh() end)
      invite=M.btn(actions,397,309,195,"Invite target",sendInvite)
      M.label(panel,18,350,574,"Uses visible friendly nameplates and your live target. Close to hide.","GameFontHighlightSmall")
      panel:SetScript("OnUpdate",function(self,elapsed)
        self.scanTime=(self.scanTime or 0)+elapsed
        if self.scanTime>=.75 then self.scanTime=0;refresh() end
      end)
    end
    panel:Show()
    refresh()
  end
  M.actions.recruit=function()
    if R(InCombatLockdown) then M.say("Switch Guild Recruiting after combat.");return end
    if panel and panel:IsShown() then panel:Hide() else open() end
  end
  local watcher=CreateFrame("Frame")
  watcher:RegisterEvent("PLAYER_LOGIN")
  watcher:RegisterEvent("PLAYER_TARGET_CHANGED")
  watcher:RegisterEvent("PLAYER_REGEN_ENABLED")
  watcher:SetScript("OnEvent",function(_,event)
    if event=="PLAYER_LOGIN" and db.pinned then open() else refresh() end
  end)
end)
