-- Shared MRF panels. Only frames explicitly registered here receive styling.
local _,M=...
M.actions={}
function M.slash(key,arg,name)
  local handler=SlashCmdList[key]
  if type(handler)~="function" then M.say("Enable "..name.." for this shortcut."); return end
  if InCombatLockdown and InCombatLockdown() then M.say("Open this after combat."); return end
  local ok,err=pcall(handler,arg)
  if not ok then M.say(name.." could not open: "..tostring(err)) end
  return ok
end
local windows,fonts,fills,surfaces,flourishes={},{},{},{},{}
M.flourishes=flourishes
local defaultChrome={
  frame={.078,.090,.110,.60}, header={.098,.114,.141,.96}, control={.110,.125,.157,.96},
  row={.094,.110,.137,.94}, edge={.612,.455,.267,1}, divider={.180,.208,.259,.85},
  hover={.431,.776,.902,.22},
}
M.semantic={
  danger={r=.878,g=.310,b=.310,hex="ffe04f4f",prefix="[!] "},
  warning={r=.902,g=.635,b=.235,hex="ffe6a23c",prefix="/!\\ "},
  selected={r=.431,g=.776,b=.902,hex="ff6ec6e6",prefix="> "},
  disabled={r=.416,g=.451,b=.510,hex="ff6a7382",prefix="[LOCKED] "},
  success={r=.298,g=.686,b=.478,hex="ff4caf7a",prefix="[OK] "},
}
function M.registerFlourish(tex)
  flourishes[tex]=true
  if M.refreshFlourishes then M.refreshFlourishes() end
  return tex
end
function M.skinNativeIcon(parent,texture,size,layer)
  size=size or 24
  local f=CreateFrame("Frame",nil,parent)
  f:SetSize(size,size)
  local border=M.chrome(f,"edge",layer or "BORDER")
  border:SetAllPoints()
  local icon=f:CreateTexture(nil,"ARTWORK")
  icon:SetPoint("TOPLEFT",1,-1); icon:SetPoint("BOTTOMRIGHT",-1,1)
  icon:SetTexCoord(.08,.92,.08,.92)
  icon:SetTexture(texture or 134400)
  local pip=M.registerFlourish(f:CreateTexture(nil,"OVERLAY"))
  pip:SetSize(5,5); pip:SetPoint("TOPRIGHT",-1,-1)
  return {
    frame=f,border=border,icon=icon,pip=pip,
    setTexture=function(tex) icon:SetTexture(tex or 134400) end,
  }
end
local function paintChrome(t,role)
  local r,g,b,a
  if M.chromeColor then r,g,b,a=M.chromeColor(role) end
  if not r then r,g,b,a=unpack(defaultChrome[role]) end
  t:SetColorTexture(r,g,b,a)
end
function M.chrome(parent,role,layer,sublevel)
  local t=parent:CreateTexture(nil,layer or "BACKGROUND",nil,sublevel or 0)
  surfaces[t]=role
  paintChrome(t,role)
  return t
end
function M.outline(parent)
  for _,points in ipairs({
    {"TOPLEFT","TOPRIGHT",true}, {"BOTTOMLEFT","BOTTOMRIGHT",true},
    {"TOPLEFT","BOTTOMLEFT"}, {"TOPRIGHT","BOTTOMRIGHT"},
  }) do
    local border=M.chrome(parent,"edge","BACKGROUND")
    border:SetPoint(points[1])
    border:SetPoint(points[2])
    if points[3] then border:SetHeight(1) else border:SetWidth(1) end
  end
end
function M.selection(button)
  local mark=button:CreateTexture(nil,"ARTWORK")
  mark:SetPoint("BOTTOMLEFT",1,1); mark:SetPoint("BOTTOMRIGHT",-1,1); mark:SetHeight(2)
  M.paint(mark,.84,.69,.32,1)
  mark:Hide()
  return mark
end
function M.paint(t,r,g,b,a)
  fills[t]={r,g,b,a}
  t:SetColorTexture(r,g,b,a)
  if M.tint then M.tint(t,r,g,b,a) end
end
function M.styleFont(f,style)
  fonts[f]=style
  if M.font then M.font(f,style) end
end
function M.styleFrame(f)
  windows[f]=true
  if M.scale then M.scale(f) end
end
function M.unstyleFrame(f) windows[f]=nil end
function M.restyle()
  for f in pairs(windows) do M.scale(f) end
  if M.scaleWidgets then M.scaleWidgets() end
  for f,style in pairs(fonts) do M.font(f,style) end
  for t,rgba in pairs(fills) do M.tint(t,unpack(rgba)) end
  for t,role in pairs(surfaces) do paintChrome(t,role) end
  if M.refreshFlourishes then M.refreshFlourishes(flourishes) end
  if M.refreshHudIdentity then M.refreshHudIdentity() end
end
function M.label(f,x,y,w,value,style)
  style=style or "GameFontHighlight"
  local t=f:CreateFontString(nil,"OVERLAY",style)
  t:SetWidth(w)
  t:SetJustifyH("LEFT")
  t:SetPoint("TOPLEFT",x,-y)
  t:SetText(value)
  M.styleFont(t,style)
  return t
end
-- Use native button states so keyboard activation and disabled tabs stay legible.
function M.control(parent,role,template)
  local b=CreateFrame("Button",nil,parent,template)
  b:SetNormalFontObject("GameFontHighlightSmall")
  b:SetHighlightFontObject("GameFontNormalSmall")
  b:SetDisabledFontObject("GameFontDisableSmall")
  local edge=M.chrome(b,"edge")
  edge:SetAllPoints()
  local function inset(surface,layer)
    local t=M.chrome(b,surface,layer)
    t:SetPoint("TOPLEFT",1,-1)
    t:SetPoint("BOTTOMRIGHT",-1,1)
    return t
  end
  inset(role or "control","BORDER")
  inset("hover","HIGHLIGHT")
  b:SetPushedTextOffset(0,-1)
  return b
end
function M.btn(f,x,y,w,title,fn)
  local b=M.control(f)
  b:SetSize(w,26)
  b:SetPoint("TOPLEFT",x,-y)
  b:SetText(title)
  b:SetScript("OnClick",fn)
  return b
end
function M.entry(f,x,y,w,n)
  local e=CreateFrame("EditBox",nil,f,"InputBoxTemplate")
  e:SetPoint("TOPLEFT",x,-y)
  e:SetSize(w,26)
  e:SetMaxLetters(n)
  e:SetAutoFocus(false)
  e:SetScript("OnEscapePressed",e.ClearFocus)
  e:SetScript("OnEnterPressed",e.ClearFocus)
  return e
end
function M.panel(id,title,h,protected)
  local name="MRFPanel"..id
  local f=CreateFrame("Frame",name,UIParent)
  f:SetSize(610,h)
  f:SetPoint("CENTER")
  f:SetClampedToScreen(true)
  f:SetFrameStrata("DIALOG")
  f:EnableMouse(true)
  f:SetMovable(true)
  f:RegisterForDrag("LeftButton")
  local function locked() return protected and InCombatLockdown and InCombatLockdown() end
  f:SetScript("OnDragStart",function() if not locked() then f:StartMoving() end end)
  f:SetScript("OnDragStop",function() if not locked() then f:StopMovingOrSizing() end end)
  M.styleFrame(f)
  M.outline(f)
  local bg=M.chrome(f,"frame","BORDER")
  bg:SetPoint("TOPLEFT",1,-1); bg:SetPoint("BOTTOMRIGHT",-1,1)
  if M.attachTavernScene then M.attachTavernScene(f,48,false) end
  local header=M.chrome(f,"header","BORDER",1)
  header:SetPoint("TOPLEFT",1,-1); header:SetPoint("TOPRIGHT",-1,-1); header:SetHeight(47)
  local divider=M.chrome(f,"divider","ARTWORK")
  divider:SetPoint("TOPLEFT",12,-47); divider:SetPoint("TOPRIGHT",-12,-47); divider:SetHeight(1)
  local strip=f:CreateTexture(nil,"ARTWORK")
  strip:SetPoint("TOPLEFT",1,-1)
  strip:SetSize(608,2)
  M.paint(strip,.851,.510,.169,1)
  local flTR=M.registerFlourish(f:CreateTexture(nil,"OVERLAY"))
  flTR:SetSize(12,2); flTR:SetPoint("TOPRIGHT",-34,-3)
  local flBL=M.registerFlourish(f:CreateTexture(nil,"OVERLAY"))
  flBL:SetSize(12,2); flBL:SetPoint("BOTTOMLEFT",4,3)
  local logo=f:CreateTexture(nil,"OVERLAY")
  logo:SetTexture(M.logo); logo:SetPoint("TOPLEFT",13,-7); logo:SetSize(28,38)
  if id=="Launcher" and M.attachSeasonArt then
    M.attachSeasonArt(logo,33,M.logo,28,38)
  end
  M.label(f,49,19,414,title,"GameFontNormalLarge")
  local close=M.control(f)
  close:SetSize(26,26); close:SetText("X")
  close:SetPoint("TOPRIGHT",-4,-6)
  close:SetScript("OnClick",function() if not locked() then f:Hide() end end)
  M.btn(f,470,14,95,"Modules",function() if not locked() then f:Hide(); M.toggle() end end)
  if not protected then table.insert(UISpecialFrames,name) end
  return f,strip
end

function M.check()
  M.say("4.1.0  •  module check")
  if M.loaded("HunterForever") then
    M.say("Standalone HunterForever owns /hf. Disable it and reload for the MRF bar.")
  elseif M.active.bar and M.hunter.fieldBar then
    local id,n=M.hunter.ammo.slot()
    M.say("MRF Hunter • bar "..M.hunter.db.fieldBarMode.." • ammo "..(id and ("#"..id.." x"..n) or "none"))
  else M.say("Hunter bar • "..(M.blocked.bar or "off or waiting for login")) end
  local F=M.goals
  if M.active.goals and F.db then
    local ok,rows=pcall(F.collect)
    M.say(ok and ("Fieldbook • "..#rows.." goals, including watched quests") or "Fieldbook • goal read failed")
    for _,w in ipairs(F.warnings or {}) do M.say(w) end
    local n=0
    for _ in pairs(F.recipes) do n=n+1 end
    local r=F.recipes[2657]
    M.say(not M.active.recipes and "Recipes off" or
      (n==2191 and r and r[3]==2770 and r[4]==1 and "2,191 recipes • Copper Bar ingredient check passed" or "Check Recipes.lua"))
    M.say(M.active.journal and ("Journal • "..#F.history().." locations • recording "..(F.db.record and "on" or "off")) or "Journal off")
  else M.say("Fieldbook • "..(M.blocked.goals or "off")) end
end
