local _,M=...
M.file("hud",function()
  local db=MRFCharacter.dock or {}
  MRFCharacter.dock=db
  local f=CreateFrame("Frame","MRFFieldDock",UIParent)
  f:SetSize(310,32)
  f:SetClampedToScreen(true)
  f:SetMovable(true)
  f:SetFrameStrata("MEDIUM")
  M.styleFrame(f)
  local function place()
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT",UIParent,"TOPLEFT",db.x or 18,db.y or -68)
  end
  place()
  M.outline(f)
  local bg=M.chrome(f,"frame","BORDER")
  bg:SetPoint("TOPLEFT",1,-1); bg:SetPoint("BOTTOMRIGHT",-1,1)
  if M.attachTavernScene then M.attachTavernScene(f,32,true) end
  local line=f:CreateTexture(nil,"ARTWORK")
  line:SetPoint("TOPLEFT",1,-1); line:SetSize(308,2)
  M.paint(line,.851,.510,.169,.9)
  local progress=f:CreateTexture(nil,"ARTWORK")
  progress:SetPoint("TOPLEFT",0,-30)
  progress:SetColorTexture(0,.77,.97,.88)
  local function label(parent,x,y,w,value,style)
    local t=M.label(parent,x,y,w,value,style or "GameFontHighlight")
    t:SetWordWrap(false)
    if t.SetMaxLines then t:SetMaxLines(1) end
    return t
  end
  local head=CreateFrame("Button",nil,f)
  head:SetPoint("TOPLEFT"); head:SetSize(310,32)
  local launcher=M.control(head)
  launcher:SetPoint("TOPLEFT",3,-3); launcher:SetSize(23,26)
  local mark=launcher:CreateTexture(nil,"ARTWORK")
  mark:SetTexture(M.logo); mark:SetSize(15,21); mark:SetPoint("CENTER")
  if M.attachSeasonArt then M.attachSeasonArt(mark,20,M.logo,15,21) end
  launcher:RegisterForClicks("LeftButtonUp","RightButtonUp")
  launcher:SetScript("OnClick",function(_,button)
    if button=="RightButton" then M.previewFavoriteHudSet(M.read(IsShiftKeyDown))
    else M.launcherOpen(M.read(IsShiftKeyDown)) end
  end)
  launcher:SetScript("OnEnter",function(self)
    GameTooltip:SetOwner(self,"ANCHOR_BOTTOM")
    GameTooltip:SetText("MRF Launcher")
    GameTooltip:AddLine("Click to open tools. Shift-click to edit shortcuts.",1,1,1)
    GameTooltip:AddLine("Right-click to preview the favorite HUD set. Shift-right-click to manage it.",1,1,1,true)
    GameTooltip:Show()
  end)
  launcher:SetScript("OnLeave",function() GameTooltip:Hide() end)
  local fold=label(head,32,9,43,"","GameFontNormal")
  local status=label(head,77,9,226,"")
  if M.hudIdentityAttach then
    M.hudIdentityAttach(head,{surface="dock",slots=3,x=-7,y=-16,right=true,line=line,alpha=.9,
      resize=function(width) status:SetWidth(226-width) end})
  end
  local body=CreateFrame("Frame",nil,f)
  body:SetPoint("TOPLEFT",0,-32); body:SetSize(310,307)
  body:EnableMouse(true)
  local xp=label(body,11,10,289,"")
  local guide=label(body,11,32,289,"","GameFontHighlightSmall")
  local focus=label(body,11,59,191,"","GameFontNormal")
  local count=label(body,205,59,94,"")
  count:SetJustifyH("RIGHT")
  local note=label(body,11,79,289,"","GameFontHighlightSmall")
  local pinned
  local rows,index={},1
  local function key(r) return r.id and "i"..r.id or "q"..tostring(r.quest) end
  local function showGoal()
    local r=rows[index]
    focus:SetText(r and r.title or "Fieldbook")
    count:SetText(r and r.amount or "")
    note:SetText(r and (index.." / "..#rows.."   "..(r.note or "")) or
      (M.active.goals and "Track a recipe, item or quest to pin it here." or "Enable Fieldbook in Modules to pin goals."))
  end
  local function collect()
    rows,index={},1
    if M.active.goals and M.goals.db then
      local ok,list=pcall(M.goals.collect)
      if ok then rows=list end
      for i,r in ipairs(rows) do if key(r)==db.pin then index=i; break end end
    end
    showGoal()
  end
  local hover=CreateFrame("Frame",nil,body)
  hover:SetPoint("TOPLEFT",7,-30); hover:SetSize(296,66)
  hover:EnableMouse(true)
  hover:SetScript("OnEnter",function(self)
    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
    GameTooltip:SetText(M.guide and M.guide() or "Fieldbook")
    local r=rows[index]
    if pinned then
      GameTooltip:AddLine(pinned.title,.6,.95,.4,true)
      GameTooltip:AddLine(pinned.next,1,1,1,true)
    end
    if r then
      GameTooltip:AddLine(r.title,1,1,1,true)
      GameTooltip:AddLine(r.note or "",.65,.91,1,true)
      if r.cost and GetCoinTextureString then GameTooltip:AddLine("Missing items   "..GetCoinTextureString(r.cost)) end
    end
    GameTooltip:AddLine("Use < or > to pin a goal. Auto focus follows the list.",1,1,1,true)
    GameTooltip:Show()
  end)
  hover:SetScript("OnLeave",function() GameTooltip:Hide() end)
  local function cycle(n)
    if #rows==0 then return end
    index=(index-1+n)%#rows+1
    db.pin=key(rows[index])
    showGoal()
  end
  local function color(v,warn,crit)
    local hex=crit and "ffe04f4f" or warn and "ffe6a23c" or "ff6ec6e6"
    local pfx=crit and "[!] " or warn and "/!\\ " or ""
    return "|c"..hex..pfx..v.."|r"
  end
  local function objective(r)
    local text=r.next=="See quest log" and r.title or r.next
    local name,progressText=text:match("^(.-)%s*:?%s*(%d+%s*/%s*%d+)%s*$")
    if name and #text>30 then return color(progressText).."  "..name end
    return text
  end
  local function refresh()
    if db.hidden or not f:IsShown() then return end
    local ok,free,low=pcall(M.supplies)
    if not ok then free,low=nil,nil end
    local now=UnitXP and UnitXP("player") or 0
    local cap=UnitXPMax and UnitXPMax("player") or 0
    local ratio=cap>0 and math.min(1,now/cap) or 0
    progress:SetSize(math.max(1,310*ratio),2)
    progress:SetShown(ratio>0)
    local level=cap>0 and math.floor(100*ratio).."%" or "Lv "..UnitLevel("player")
    status:SetText(color(level).."   Bags "..color(free or "-",free and free<=3,free and free==0).."   Gear "..color(low and low.."%" or "-",low and low<=30,low and low<=15))
    pinned=nil
    if M.active.quests and MRFCharacter.questPin then
      local success,r=pcall(M.questFocus)
      if success and r then
        pinned=r
        if not body:IsShown() then
          if r.ready or r.failed then status:SetText(color(r.next.."  •  ",r.failed)..r.title)
          else status:SetText(objective(r)) end
        end
      end
    end
    if body:IsShown() then
      local rested=GetXPExhaustion and GetXPExhaustion() or 0
      xp:SetText(cap>0 and ("Lv "..UnitLevel("player").."   "..color(cap-now).." XP left    "..color(rested).." rested") or "Level "..UnitLevel("player"))
      guide:SetText(pinned and ("|cff39dcffQuest|r   "..objective(pinned).."   •   "..pinned.title) or M.guide and M.guide() or "Guide & Travel disabled")
      collect()
    end
  end
  function M.updateDock() refresh() end
  local function combat() return InCombatLockdown and InCombatLockdown() end
  local compact,paintCompact=M.compactDock(f,db)
  local function render()
    local open=db.open and not combat()
    M.hudShow(f,not db.hidden)
    local small=db.compact~=false
    body:SetShown(not not open and not small)
    compact:SetShown(not not open and small)
    local compactHeight=open and small and paintCompact()
    f:SetHeight(open and (small and 32+compactHeight or 339) or 32)
    fold:SetText(open and "MRF -" or "MRF +")
    refresh()
  end
  function M.dock(arg)
    if arg=="compact" then db.compact=true; db.open=true; db.hidden=false
    elseif arg=="full" then db.compact=false; db.open=true; db.hidden=false
    elseif arg=="watch" and M.active.quests then
      db.watchQuests=not db.watchQuests or nil
      if db.watchQuests then db.compact,db.open,db.hidden=true,true,false end
    elseif arg=="project" and M.active.home then
      db.showProject=not db.showProject or nil
      if db.showProject then db.compact,db.open,db.hidden=true,true,false end
    elseif arg=="dungeon" and M.active.plan and M.active.home then
      db.dungeonLoot=not db.dungeonLoot or nil
      if db.dungeonLoot then db.compact,db.open,db.hidden=true,true,false end
    elseif (arg=="queue" or arg=="queue preview") and M.active.home then
      if arg=="queue preview" then
        db.queuePreview=not db.queuePreview or nil
        if db.queuePreview then db.showQueue=true end
      else db.showQueue=not db.showQueue or nil end
      if db.showQueue then db.compact,db.open,db.hidden=true,true,false end
    elseif arg=="reset" then db.x,db.y,db.hidden,db.open=nil,nil,nil,false; place()
    elseif arg=="hide" then db.hidden=true
    elseif arg=="show" then db.hidden=false
    elseif not arg then
      if combat() then return end
      db.open=db.hidden or not db.open; db.hidden=false
    else M.say("/mrf hud  •  hud hide  •  hud show  •  hud reset"); return end
    render()
  end
  M.actions.hud=function() M.dock() end
  head:RegisterForDrag("LeftButton")
  head:SetScript("OnDragStart",function()
    if IsShiftKeyDown() and not combat() then f:StartMoving() end
  end)
  head:SetScript("OnDragStop",function()
    f:StopMovingOrSizing()
    local scale=f:GetEffectiveScale()/UIParent:GetEffectiveScale()
    db.x,db.y=f:GetLeft()-UIParent:GetLeft()/scale,f:GetTop()-UIParent:GetTop()/scale
    place()
  end)
  head:RegisterForClicks("LeftButtonUp","RightButtonUp")
  head:SetScript("OnClick",function(_,button)
    if button=="RightButton" and M.active.quests and not combat() then
      if M.read(IsShiftKeyDown) then M.actions.quests("Watched") else M.action("quests") end
    else M.actions.hud() end
  end)
  head:SetScript("OnEnter",function(self)
    GameTooltip:SetOwner(self,"ANCHOR_BOTTOM")
    GameTooltip:SetText("MRF   /   Field Dock")
    local identity=M.hudIdentityCaption and M.hudIdentityCaption()
    if identity and identity~="" then GameTooltip:AddLine(identity,1,1,1) end
    local pack=M.activeSeason and M.activeSeason()
    if pack then GameTooltip:AddLine("Season: "..pack.name,pack.accent[1],pack.accent[2],pack.accent[3]) end
    if pinned then
      GameTooltip:AddLine(pinned.title,.6,.95,.4,true)
      GameTooltip:AddLine(pinned.next,1,1,1,true)
    end
    if M.active.quests then
      GameTooltip:AddLine(M.questStats(),.3,.9,1,true)
      GameTooltip:AddLine("Right-click for Quest Desk. Shift-right-click for watched quests.",1,1,1,true)
    end
    GameTooltip:AddLine("Level progress  •  Free general slots  •  Lowest durability",1,1,1)
    GameTooltip:AddLine("Click to fold or expand. Shift-drag to move.",.7,.9,1)
    GameTooltip:Show()
  end)
  head:SetScript("OnLeave",function() GameTooltip:Hide() end)
  local function shortcut(x,y,w,title,id)
    local b=M.btn(body,x,y,w,title,function()
      if combat() then return end
      if id then M.action(id) else M.toggle() end
    end)
    b:SetEnabled(not id or not not M.active[id])
  end
  M.btn(body,9,100,40,"<",function() cycle(-1) end)
  M.btn(body,52,100,40,">",function() cycle(1) end)
  M.btn(body,95,100,82,"Auto focus",function() db.pin=nil; index=1; showGoal() end)
  M.btn(body,180,100,55,"Refresh",refresh)
  M.btn(body,238,100,63,"Quests",function() M.action("quests") end):SetEnabled(not not M.active.quests)
  local ready=false
  local function start()
    if ready then return end
    ready=true
    for i,item in ipairs({{"Goals","goals"},{"Recipes","recipes"},{"Journal","journal"},
        {"Class","class"},{"Travel","travel"},{"Hunter tools","hunter"},
        {"Layout","bars"},{"Style","style"},{"Modules"}}) do
      shortcut(9+98*((i-1)%3),133+30*math.floor((i-1)/3),96,item[1],item[2])
    end
    label(body,11,227,170,"Toggle other trackers","GameFontNormalSmall")
    M.btn(body,205,217,96,"Compact",function() M.dock("compact") end)
    local function toggle(x,name,available,fn)
      local button=M.btn(body,x,244,96,name,function()
        if combat() then return end
        if not pcall(fn) then M.say(name.." unavailable. Use its own tracker controls.") end
      end)
      button:SetEnabled(not not available)
    end
    toggle(9,"RestedXP",SlashCmdList.ACECONSOLE_RXP,function()
      M.slash("ACECONSOLE_RXP","toggle","RestedXP")
    end)
    toggle(107,"Questie",SlashCmdList.ACECONSOLE_QUESTIE,function()
      M.slash("ACECONSOLE_QUESTIE","tracker","Questie")
    end)
    for i,item in ipairs({{"Planner","plan"},{"Transit","transit"},{"PvP","pvp"},{"Meter","meter"}}) do
      shortcut(9+(i-1)*74,275,71,item[1],item[2])
    end
    local tracker=GearQuest and GearQuest.Tracker
    toggle(205,"GearQuest",tracker and tracker.ToggleCollapsed,function() tracker:ToggleCollapsed() end)
    render()
  end
  local pending=false
  local function schedule()
    if pending or not ready or db.hidden or combat() then return end
    pending=true
    C_Timer.After(.4,function() pending=false; if not combat() then refresh() end end)
  end
  function M.refreshGoals()
    if body:IsShown() or (M.active.quests and MRFCharacter.questPin) then schedule() end
  end
  f:Hide()
  M.widget(f,"dock","Field Dock",db,18,-68,"TOPLEFT",function() M.dock() end)
  for _,event in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED",
      "PLAYER_XP_UPDATE","UPDATE_EXHAUSTION","BAG_UPDATE_DELAYED","UPDATE_INVENTORY_DURABILITY","QUEST_LOG_UPDATE"}) do
    f:RegisterEvent(event)
  end
  f:SetScript("OnEvent",function(_,event)
    if not ready then
      if event=="PLAYER_LOGIN" or event=="PLAYER_ENTERING_WORLD" then start() end
    elseif event=="PLAYER_REGEN_DISABLED" then
      compact:Hide(); body:Hide(); f:SetHeight(32); fold:SetText("MRF +")
    elseif event=="PLAYER_REGEN_ENABLED" or event=="PLAYER_ENTERING_WORLD" then render()
    elseif event=="QUEST_LOG_UPDATE" then M.refreshGoals()
    else schedule() end
  end)
end)
