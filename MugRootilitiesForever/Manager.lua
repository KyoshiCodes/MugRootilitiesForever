-- Settings are staged until the player clicks Apply & Reload.
local _, M = ...
local window, footer, apply, recording, summary
local controls, choices = {}, {}
local record, pages
local page, perPage=1,7
local function bg(parent,r,g,b,a)
  local tex = parent:CreateTexture(nil,"BACKGROUND")
  tex:SetAllPoints()
  M.paint(tex,r,g,b,a or 1)
  return tex
end
local function font(p,style,x,y,w,s)
  local f=p:CreateFontString(nil,"OVERLAY",style)
  f:SetPoint("TOPLEFT",x,-y)
  f:SetJustifyH("LEFT")
  f:SetWidth(w)
  f:SetWordWrap(false)
  f:SetText(s)
  M.styleFont(f,style)
  return f
end
local function icon(p,texture,x,y,size)
  local t=p:CreateTexture(nil,"ARTWORK")
  t:SetSize(size,size)
  t:SetPoint("TOPLEFT",x,-y)
  t:SetTexture(texture)
  if texture~=M.logo then t:SetTexCoord(.07,.93,.07,.93) end
end
local function button(p,x,y,w,s,fn)
  local b=M.control(p)
  b:SetPoint("TOPLEFT",x,-y)
  b:SetSize(w,25)
  b:SetText(s)
  b:SetScript("OnClick",fn)
  return b
end
local function planned(row)
  return choices[row.id] and not M.reason(row) and (not row.parent or planned(M.byID[row.parent]))
end
local function refresh()
  local changes, count=0,0
  for _,row in ipairs(M.list) do
    local id, c=row.id,controls[row.id]
    local live, pending=M.active[id],planned(row)
    c.line:SetShown(c.page==page)
    if live then count=count+1 end
    if choices[id]~=MRFCharacter.enabled[id] then changes=changes+1 end
    c.check:SetChecked(choices[id])
    local reason=M.reason(row)
    if id=="vendor" and planned(M.byID.vendorfull) then reason="Better Vendor Tools supplies these tooltips" end
    if row.parent and not planned(M.byID[row.parent]) then reason="Requires "..M.byID[row.parent].title end
    if M.blocked[id]=="Load error" then reason="Load error • see chat" end
    local detail = reason and ("|cffffbc73"..reason.."|r") or ("|cffb5c4c0"..row.description.."|r")
    c.note:SetText(detail)
    c.check:SetEnabled(not reason or reason:find("Load error")~=nil)
    c.state:SetText(reason and "|cffce9e71Paused|r" or
      ((not not live)~=(not not pending) and "|cffffcc72Pending|r" or
      (live and "|cff87e0baOn|r" or "|cff9baaa8Off|r")))
  end
  if record~=M.recording() then changes=changes+1 end
  for id,c in pairs(controls) do
    if c.open then c.open:SetEnabled(changes==0 and M.active[id] or false) end
  end
  recording:SetChecked(record)
  recording:SetEnabled(planned(M.byID.journal) or false)
  summary:SetText(count.." / "..#M.list.." active    •    This character")
  local countPages=math.ceil(#M.list/perPage)
  pages:SetText(page==countPages and "<  Main tools" or ("Page "..(page+1).." / "..countPages.."  >"))
  footer:SetText(changes>0 and ("Pending changes - "..changes..". Apply outside combat.") or "Check the modules you want, then apply.")
  apply:SetEnabled(changes>0)
end
local function reset()
  for _,r in ipairs(M.list) do choices[r.id]=MRFCharacter.enabled[r.id] end
  record=M.recording()
  refresh()
end
local function save()
  if InCombatLockdown and InCombatLockdown() then M.say("Apply changes after combat."); return end
  local reload = ReloadUI or (C_UI and C_UI.Reload)
  if not reload then M.say("Reload unavailable. No changes saved."); return end
  for id,v in pairs(choices) do MRFCharacter.enabled[id]=v end
  MRFCharacter.fieldbook.record = record
  reload()
end
local function build()
  window=CreateFrame("Frame","MRFManager",UIParent)
  local base=80+perPage*59
  M.styleFrame(window)
  window:SetSize(680,base+119)
  window:SetPoint("CENTER")
  window:SetFrameStrata("DIALOG")
  window:SetClampedToScreen(true)
  window:SetMovable(true)
  window:EnableMouse(true)
  window:RegisterForDrag("LeftButton")
  window:SetScript("OnDragStart",window.StartMoving)
  window:SetScript("OnDragStop",window.StopMovingOrSizing)
  table.insert(UISpecialFrames,"MRFManager")
  M.chrome(window,"frame"):SetAllPoints()
  if M.attachTavernScene then M.attachTavernScene(window,72,false) end
  local header=CreateFrame("Frame",nil,window)
  header:SetSize(680,70)
  header:SetPoint("TOP")
  M.chrome(header,"header"):SetAllPoints()
  local line=header:CreateTexture(nil,"ARTWORK")
  line:SetPoint("TOPLEFT"); line:SetSize(680,2)
  M.paint(line,.86,.57,.27,1)
  icon(header,M.logo,17,13,43)
  font(header,"GameFontNormalLarge",74,14,302,"Mug Rootilities Forever (MRF)")
  summary=font(header,"GameFontHighlightSmall",75,39,300,"")
  if M.active.home or M.active.class then
    M.btn(header,380,23,120,M.active.home and "Dashboard" or "Companion",function()
      if apply:IsEnabled() then M.say("Apply or revert pending settings first."); return end
      window:Hide(); M.action(M.active.home and "home" or "class")
    end)
  end
  pages=button(header,506,23,126,"More tools",function()
    page=page%math.ceil(#M.list/perPage)+1
    refresh()
  end)
  local close=M.control(header)
  close:SetSize(26,26); close:SetText("X")
  close:SetPoint("TOPRIGHT",-4,-4)
  close:SetScript("OnClick",function() window:Hide() end)
  for index,row in ipairs(M.list) do
    local id=row.id
    local line=CreateFrame("Frame",nil,window)
    line:SetPoint("TOPLEFT",12,-80-((index-1)%perPage)*59)
    line:SetSize(656,56)
    bg(line,.125,.123,.114,index%2==0 and .60 or .98)
    local c={line=line,page=math.ceil(index/perPage)}
    controls[id]=c
    c.check=CreateFrame("CheckButton",nil,line,"UICheckButtonTemplate")
    c.check:SetSize(28,28)
    c.check:SetPoint("LEFT",7,0)
    c.check:SetScript("OnClick",function(self)
      choices[id]=not not self:GetChecked()
      refresh()
    end)
    local x=row.parent and 59 or 42
    icon(line,row.icon,x,12,32)
    font(line,"GameFontHighlight",x+43,10,405,row.title.."  |cff8abfc9•  "..row.origin.."|r")
    c.note=font(line,"GameFontHighlightSmall",x+43,31,410,"")
    c.state=font(line,"GameFontNormalSmall",510,21,64,"")
    if row.action then
      c.open=button(line,574,15,75,row.action,function() window:Hide(); M.action(id) end)
    end
  end
  recording=CreateFrame("CheckButton",nil,window,"UICheckButtonTemplate")
  recording:SetSize(26,26)
  recording:SetPoint("TOPLEFT",16,-base-3)
  recording:SetScript("OnClick",function(self) record=not not self:GetChecked(); refresh() end)
  font(window,"GameFontHighlightSmall",46,base+10,617,"Record local loot sightings • last position per item, up to 200 items")
  font(window,"GameFontHighlightSmall",19,base+37,645,"Data from ForeverDB.net (https://foreverdb.net)   •   OneForAll by Smoergi   •   /mrf credits")
  footer=font(window,"GameFontNormalSmall",19,base+78,388,"")
  button(window,416,base+70,91,"Revert",reset)
  apply=button(window,512,base+70,151,"Apply & Reload",save)
  window:SetScript("OnShow",reset)
end
function M.toggle()
  if not window then build(); reset()
  elseif window:IsShown() then window:Hide()
  else window:Show() end
end
