local _,M=...
local R=M.read
M.file("recruit",function()
  local db=MRFCharacter.recruit or {}
  MRFCharacter.recruit=db
  local panel,status,pager,pin,invite
  local buttons,page,selected={},1
  local invited={}
  local perPage=6

  -- Forever's UnitName uses "First, Surname". /targetexact and guild invite need a space.
  local function normalize(value)
    if type(value)~="string" then return end
    local text=value:gsub("%c"," "):gsub(",%s*"," "):gsub("%s+"," ")
    text=text:match("^%s*(.-)%s*$")
    if not text or text=="" or text:find("[%c|/%[%];\"'\\]") then return end
    return text
  end
  local function identity(unit)
    local name,realm
    if type(UnitFullName)=="function" then name,realm=R(UnitFullName,unit) end
    if type(name)~="string" or name=="" then name,realm=R(UnitName,unit) end
    local base=normalize(name)
    if not base then return end
    local server=normalize(realm)
    local targetName=server and (base.." "..server) or base
    local inviteName=server and (base.."-"..server) or base
    if not normalize(targetName) or not normalize(inviteName) then return end
    return targetName,inviteName
  end
  local function targetMacro(targetName)
    if not targetName or #targetName>200 then return end
    return "/targetexact "..targetName
  end
  local function inviteMacro(inviteName)
    if not inviteName or #inviteName>200 then return end
    if inviteName:find("%s") then return '/ginvite "'..inviteName..'"' end
    return "/ginvite "..inviteName
  end

  local function candidate(unit)
    if not R(InCombatLockdown) and type(GetGuildInfo)=="function"
       and R(UnitIsPlayer,unit) and not R(UnitIsUnit,unit,"player")
       and R(UnitCanCooperate,"player",unit) and R(CheckInteractDistance,unit,4) then
      local guid=R(UnitGUID,unit)
      local ok,guild=pcall(GetGuildInfo,unit)
      local targetName,inviteName=identity(unit)
      if guid and ok and not guild and targetName then
        local _,class=R(UnitClass,unit)
        local color=class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
        return {unit=unit,guid=guid,name=inviteName,targetName=targetName,inviteName=inviteName,color=color,level=R(UnitLevel,unit)}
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
  local function live()
    if not selected then return end
    for _,row in ipairs(scan()) do
      if row.guid==selected.guid and row.inviteName==selected.inviteName then return row end
    end
  end

  local function inviteAPI()
    if C_GuildInfo and type(C_GuildInfo.Invite)=="function" then return C_GuildInfo.Invite end
    if type(GuildInvite)=="function" then return GuildInvite end
  end
  local function permission()
    return R(IsInGuild) and R(CanGuildInvite)
  end
  local function applyMacro(button,macro)
    if R(InCombatLockdown) then return end
    button:SetAttribute("type",macro and "macro" or nil)
    button:SetAttribute("macrotext",macro)
  end
  local function rowText(row)
    local text=row.name..(row.level and row.level>0 and ("   •   Level "..row.level) or "")
    local color=row.color
    if color then text=("|cff%02x%02x%02x%s|r"):format(color.r*255,color.g*255,color.b*255,text) end
    if selected and selected.guid==row.guid then text="|cff6EC6E6▶|r  "..text end
    return text
  end
  local function remember(row)
    selected={guid=row.guid,name=row.name,targetName=row.targetName,inviteName=row.inviteName}
  end

  local function labels(rows)
    local current
    for _,row in ipairs(rows) do
      if selected and row.guid==selected.guid and row.inviteName==selected.inviteName then current=row end
    end
    if selected and current then
      status:SetText(#rows.." nearby  •  Selected: "..selected.name)
    elseif selected then
      status:SetText(#rows.." nearby  •  Selected: "..selected.name.."  •  Not nearby")
    else
      status:SetText(#rows.." nearby  •  Select a nearby guildless player")
    end
    invite:SetEnabled(current~=nil and not not permission())
    invite:SetText(current and ("Invite "..current.name) or "Invite")
    for _,button in ipairs(buttons) do
      if button.row and button:IsShown() then button:SetText(rowText(button.row)) end
    end
  end

  local function refresh()
    if not panel or not panel:IsShown() or R(InCombatLockdown) then return end
    local rows=scan()
    local pages=math.max(1,math.ceil(#rows/perPage))
    page=math.min(pages,math.max(1,page))
    pager:SetText(page.." / "..pages)
    pin:SetText(db.pinned and "Pinned" or "Pin on screen")
    for i,button in ipairs(buttons) do
      local row=rows[(page-1)*perPage+i]
      button.row=row
      button:SetShown(row~=nil)
      button:SetAttribute("unit",row and row.unit or nil)
      applyMacro(button,row and targetMacro(row.targetName))
    end
    labels(rows)
  end

  local function prepareInvite(self)
    self.mrfInvite=nil
    self.mrfBlocked=nil
    if R(InCombatLockdown) then return end
    applyMacro(self,nil)
    local current=live()
    if not current or not permission() then self.mrfBlocked="ready"; return end
    local now=R(GetTime) or 0
    for guid,when in pairs(invited) do if now-when>=30 then invited[guid]=nil end end
    if invited[current.guid] then self.mrfBlocked,self.mrfBlockedName="repeat",current.name; return end
    local macro=inviteMacro(current.inviteName)
    if not macro then self.mrfBlocked="name"; return end
    local api=inviteAPI()
    if api then
      self.mrfInvite={guid=current.guid,name=current.name,inviteName=current.inviteName,api=api,now=now}
    else
      applyMacro(self,macro)
      self.mrfInvite={guid=current.guid,name=current.name,now=now,macro=true}
    end
  end
  local function finishInvite(self)
    local pending,blocked,blockedName=self.mrfInvite,self.mrfBlocked,self.mrfBlockedName
    self.mrfInvite,self.mrfBlocked,self.mrfBlockedName=nil,nil,nil
    if type(pending)~="table" then
      if blocked=="repeat" then M.say("An invite was just requested for "..(blockedName or "that player")..".")
      elseif blocked=="name" then M.say("That player name cannot be used for an invite.")
      else M.say("Select a nearby guildless player and check your guild invite permissions.") end
      return
    end
    if pending.macro then
      invited[pending.guid]=pending.now
      M.say("Invite requested for "..pending.name..". Watch the guild response in chat.")
      return
    end
    local ok,result=pcall(pending.api,pending.inviteName)
    if ok and result~=false then
      invited[pending.guid]=pending.now
      M.say("Invite requested for "..pending.name..". Watch the guild response in chat.")
    else
      local typed=inviteMacro(pending.inviteName)
      M.say(typed and ("The client could not request that guild invitation. Type "..typed.." if you still want to invite them.")
        or "The client could not request that guild invitation.")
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
      M.label(panel,18,91,566,"Click a name to select and target that player. Invite sends the guild invite.","GameFontHighlightSmall")
      for i=1,perPage do
        local b=M.control(actions,"row","SecureActionButtonTemplate")
        b:SetPoint("TOPLEFT",18,-(110+(i-1)*31)); b:SetSize(574,28)
        b:RegisterForClicks("LeftButtonUp")
        b:SetAttribute("useOnKeyDown",false)
        b:SetScript("PreClick",function(self)
          if R(InCombatLockdown) then return end
          local row=self.row
          local current=row and candidate(row.unit)
          local valid=current and current.guid==row.guid and current.inviteName==row.inviteName
          if valid then remember(current) end
          local macro=valid and not R(SpellIsTargeting) and not R(CursorHasItem) and targetMacro(current.targetName)
          applyMacro(self,macro)
          labels(scan())
        end)
        buttons[i]=b
      end
      M.btn(actions,18,309,50,"<",function() page=page-1;refresh() end)
      pager=M.label(actions,77,315,68,"","GameFontHighlightSmall")
      M.btn(actions,146,309,50,">",function() page=page+1;refresh() end)
      pin=M.btn(actions,205,309,139,"",function() db.pinned=not db.pinned or nil;refresh() end)
      invite=M.control(actions,"row","SecureActionButtonTemplate")
      invite:SetSize(195,26); invite:SetPoint("TOPLEFT",397,-309); invite:SetText("Invite")
      invite:RegisterForClicks("LeftButtonUp")
      invite:SetAttribute("useOnKeyDown",false)
      invite:SetScript("PreClick",prepareInvite)
      invite:SetScript("PostClick",finishInvite)
      M.label(panel,18,350,574,"Uses visible friendly nameplates plus target, focus and mouseover. A row click never invites.","GameFontHighlightSmall")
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
