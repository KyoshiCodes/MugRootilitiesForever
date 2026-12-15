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
local windows,fonts,fills={},{},{}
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
function M.control(parent)
  local b=CreateFrame("Button",nil,parent)
  b:SetNormalFontObject("GameFontHighlightSmall")
  b:SetHighlightFontObject("GameFontNormalSmall")
  b:SetDisabledFontObject("GameFontDisableSmall")
  local edge=b:CreateTexture(nil,"BACKGROUND")
  edge:SetAllPoints()
  edge:SetColorTexture(.015,.015,.018,1)
  local function inset(layer)
    local t=b:CreateTexture(nil,layer)
    t:SetPoint("TOPLEFT",1,-1)
    t:SetPoint("BOTTOMRIGHT",-1,1)
    return t
  end
  M.paint(inset("BORDER"),.16,.16,.17,.98)
  local rule=b:CreateTexture(nil,"ARTWORK")
  rule:SetPoint("TOPLEFT",1,-1)
  rule:SetPoint("TOPRIGHT",-1,-1)
  rule:SetHeight(1)
  rule:SetColorTexture(1,1,1,.12)
  local glow=inset("HIGHLIGHT")
  M.paint(glow,.84,.69,.32,.24)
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
function M.panel(id,title,h)
  local name="MRFPanel"..id
  local f=CreateFrame("Frame",name,UIParent)
  f:SetSize(610,h)
  f:SetPoint("CENTER")
  f:SetClampedToScreen(true)
  f:SetFrameStrata("DIALOG")
  f:EnableMouse(true)
  f:SetMovable(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart",f.StartMoving)
  f:SetScript("OnDragStop",f.StopMovingOrSizing)
  M.styleFrame(f)
  local bg=f:CreateTexture(nil,"BACKGROUND")
  bg:SetAllPoints()
  M.paint(bg,.063,.059,.055,.98)
  local strip=f:CreateTexture(nil,"ARTWORK")
  strip:SetPoint("TOPLEFT")
  strip:SetSize(610,3)
  M.paint(strip,.86,.57,.27,1)
  local logo=f:CreateTexture(nil,"OVERLAY")
  logo:SetTexture(M.logo); logo:SetPoint("TOPLEFT",13,-7); logo:SetSize(28,38)
  M.label(f,49,19,414,title,"GameFontNormalLarge")
  local close=M.control(f)
  close:SetSize(26,26); close:SetText("X")
  close:SetPoint("TOPRIGHT",-4,-6)
  close:SetScript("OnClick",function() f:Hide() end)
  M.btn(f,470,14,95,"Modules",function() f:Hide(); M.toggle() end)
  table.insert(UISpecialFrames,name)
  return f
end

function M.check()
  M.say("0.73.0  •  module check")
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
