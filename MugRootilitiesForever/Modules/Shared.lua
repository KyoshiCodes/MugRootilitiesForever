local _,M=...
-- Client data can be missing, especially while loading or in combat.
function M.read(fn,...)
  if type(fn)=="function" then
    local ok,a,b,c,d,e,f,g,h,i,j,k,l=pcall(fn,...)
    if ok then
      local function value(x) if not issecretvalue or not issecretvalue(x) then return x end end
      return value(a),value(b),value(c),value(d),value(e),value(f),value(g),value(h),value(i),value(j),value(k),value(l)
    end
  end
  return nil
end
do
  local goldIcon="|TInterface\\MoneyFrame\\UI-GoldIcon:12:12|t"
  local silverIcon="|TInterface\\MoneyFrame\\UI-SilverIcon:12:12|t"
  local copperIcon="|TInterface\\MoneyFrame\\UI-CopperIcon:12:12|t"
  function M.coinText(amount)
    if type(amount)~="number" or (issecretvalue and issecretvalue(amount)) or amount~=amount or math.abs(amount)==math.huge then return end
    local value=math.floor(math.abs(amount)+.5)
    local gold=math.floor(value/10000)
    local silver=math.floor(value/100)%100
    local copper=value%100
    local sign=amount<0 and value>0 and "-" or ""
    if gold>0 then return ("%s%d%s %02d%s %02d%s"):format(sign,gold,goldIcon,silver,silverIcon,copper,copperIcon) end
    if silver>0 then return ("%s%d%s %02d%s"):format(sign,silver,silverIcon,copper,copperIcon) end
    return ("%s%d%s"):format(sign,copper,copperIcon)
  end
end
do
  local function pattern(fmt)
    return "^"..fmt:gsub("%%[%d%$]*s","\001"):gsub("%%[%d%$]*d","\002")
      :gsub("([%(%)%.%+%-%*%?%[%]%^%$%%])","%%%1"):gsub("\001","(.+)"):gsub("\002","(%%d+)").."$"
  end
  local single=pattern(LOOT_ITEM_SELF or "You receive loot: %s.")
  local multi=pattern(LOOT_ITEM_SELF_MULTIPLE or "You receive loot: %sx%d.")
  function M.personalLoot(msg)
    if type(msg)~="string" or (issecretvalue and issecretvalue(msg)) then return end
    local link,n=msg:match(multi)
    if not link then link=msg:match(single); n=1 end
    if tonumber(link) then link,n=n,link end
    local id=link and tonumber(link:match("item:(%d+)"))
    n=tonumber(n)
    if not id or not n or n<=0 then return end
    return id,n,link
  end
  M.chatPattern=pattern
end
function M.shoppingPriorities()
  local settings=MRFCharacter.tripShoppingHUD or {}
  MRFCharacter.tripShoppingHUD=settings
  settings.priorities=settings.priorities or {}
  return settings.priorities
end

function M.shoppingPriority(id)
  return M.shoppingPriorities()[id]
end

function M.shoppingPriorityCount(shopping)
  local priorities,count=M.shoppingPriorities(),0
  for id in pairs(shopping or {}) do
    if priorities[id] then count=count+1 end
  end
  return count
end

function M.toggleShoppingPriority(id)
  local priorities=M.shoppingPriorities()
  priorities[id]=not priorities[id] or nil
  if M.refreshTripShopping then M.refreshTripShopping() end
  if M.refreshTripTasks then M.refreshTripTasks() end
end

function M.itemInputID(text)
  return tonumber(text:match("^%s*(%d+)%s*$") or text:match("^%s*item:(%d+)[%d:%-]*%s*$")
    or text:match("|[Hh]item:(%d+)[:|]"))
end

function M.icon(texture,size)
  return "|T"..(texture or 134400)..":"..(size or 16).."|t "
end
function M.classBadge(id,name)
  if not id then return name end
  local c=RAID_CLASS_COLORS and RAID_CLASS_COLORS[id]
  local hex=c and ("%02x%02x%02x"):format(c.r*255+.5,c.g*255+.5,c.b*255+.5) or "ffffff"
  return M.icon("Interface\\Icons\\ClassIcon_"..id,18).."|cff"..hex..name.."|r"
end
function M.flat(parent,x,y,width,style)
  local t=M.label(parent,x,y,width,"",style)
  t:SetWordWrap(false)
  if t.SetMaxLines then t:SetMaxLines(1) end
  return t
end
function M.drag(frame,saved,x,y)
  local function place()
    frame:ClearAllPoints()
    frame:SetPoint("CENTER",UIParent,"CENTER",saved.x or x,saved.y or y)
  end
  place()
  frame:SetClampedToScreen(true); frame:SetMovable(true); frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart",function(self) if IsShiftKeyDown() then self:StartMoving() end end)
  frame:SetScript("OnDragStop",function(self)
    self:StopMovingOrSizing()
    local px,py=self:GetCenter()
    local cx,cy=UIParent:GetCenter()
    local factor=UIParent:GetEffectiveScale()/self:GetEffectiveScale()
    saved.x,saved.y=px-cx*factor,py-cy*factor
    place()
  end)
end
local R=M.read
function M.containerSlotInfo(api,bag,slot)
  if api.GetContainerItemInfo then
    local info=api.GetContainerItemInfo(bag,slot)
    if info then
      return info.itemID,info.stackCount,info.hyperlink,info.iconFileID,
        info.isLocked,info.isBound,info.hasNoValue
    end
  elseif GetContainerItemInfo then
    local icon,count,locked,_,_,_,link,_,noValue,id,bound=GetContainerItemInfo(bag,slot)
    return id or (link and tonumber(link:match("item:(%d+)"))),count,link,icon,locked,bound,noValue
  end
end

function M.containerButtonMatches(button,loc)
  if not button or not R(button.IsVisible,button) then return false end
  local slot,bag=R(button.GetSlotAndBagID,button)
  if type(slot)~="number" or type(bag)~="number" then
    bag=R(button.GetBagID,button) or R(function() return button.BagID end)
    slot=R(function() return button.SlotID end) or R(button.GetID,button)
  end
  return bag==loc.bag and slot==loc.slot
end

function M.nativeContainerSlot(frame,loc)
  if not frame or not R(frame.IsVisible,frame) then return end
  if type(frame.Items)=="table" then
    for _,button in ipairs(frame.Items) do
      if M.containerButtonMatches(button,loc) then return button end
    end
  elseif type(frame.EnumerateValidItems)=="function" then
    for _,button in frame:EnumerateValidItems() do
      if M.containerButtonMatches(button,loc) then return button end
    end
  end
end

function M.itemOutline(name)
  local marker=CreateFrame("Frame",name,UIParent)
  marker:SetFrameStrata("TOOLTIP")
  marker:EnableMouse(false)
  for _,anchor in ipairs({"TOP","BOTTOM","LEFT","RIGHT"}) do
    local edge=marker:CreateTexture(nil,"OVERLAY")
    if anchor=="TOP" or anchor=="BOTTOM" then
      edge:SetPoint(anchor.."LEFT"); edge:SetPoint(anchor.."RIGHT"); edge:SetHeight(2)
    else
      edge:SetPoint("TOP"..anchor); edge:SetPoint("BOTTOM"..anchor); edge:SetWidth(2)
    end
    M.paint(edge,.96,.76,.24,1)
  end
  marker:Hide()
  return marker
end
function M.strip(name,saved,w,h,x,y,fold)
  local f=CreateFrame("Frame",name,UIParent)
  f:SetSize(w,h); M.drag(f,saved,x,y); M.styleFrame(f)
  M.outline(f)
  local bg=M.chrome(f,"frame","BORDER")
  bg:SetPoint("TOPLEFT",1,-1); bg:SetPoint("BOTTOMRIGHT",-1,1)
  if M.attachTavernScene then M.attachTavernScene(f,1,true) end
  local line=f:CreateTexture(nil,"ARTWORK"); line:SetPoint("TOPLEFT"); line:SetSize(w,2); M.paint(line,.9,.65,.25,1)
  f:Hide()
  local names={MRFPvPWarning="PvP warning",MRFTransitStrip="Departures",MRFSupplyWarning="Supplies",MRFRunMeter="Session meter",MRFLootReceipt="Loot receipt",MRFRewardPrompt="Quest reward prompt",MRFTripHUD="Itinerary HUD",MRFMerchantHUD="Merchant HUD",MRFNativeWaypoint="Navigation waypoint"}
  M.widget(f,name,names[name],saved,x,y,nil,fold or name=="MRFRunMeter" and function() saved.fold=not saved.fold; M.renderMeter() end or nil)
  return f
end
-- Bounded, paged list. Rows contain title, detail, optional click and tooltip.
local shell,active
local groups={"Home","FieldDesk","Hub","Center"}
local labels={"Dashboard","Field Desk","Adventure Hub","Operations"}
local pages,nav,navMarks={},{},{}
local function initializeShell()
  shell=CreateFrame("Frame","MRFWorkspace",UIParent)
  shell:SetSize(610,591)
  shell:SetPoint("CENTER")
  shell:SetFrameStrata("DIALOG")
  shell:SetClampedToScreen(true)
  shell:EnableMouse(true)
  shell:SetMovable(true)
  shell:RegisterForDrag("LeftButton")
  shell:SetScript("OnDragStart",shell.StartMoving)
  shell:SetScript("OnDragStop",shell.StopMovingOrSizing)
  local background=M.chrome(shell,"header")
  background:SetPoint("TOPLEFT")
  background:SetPoint("TOPRIGHT")
  background:SetHeight(37)
  M.styleFrame(shell)
  table.insert(UISpecialFrames,"MRFWorkspace")
  for i,key in ipairs(groups) do
    nav[key]=M.btn(shell,13+(i-1)*147,6,141,labels[i],function()
      if pages[key] then pages[key].resume()
      elseif key=="Home" then M.action("home")
      elseif key=="FieldDesk" then M.deskOpen()
      elseif key=="Hub" then M.hubOpen()
      else M.centerOpen() end
    end)
    navMarks[key]=M.selection(nav[key])
  end
  shell:Hide()
end
function M.sheet(id,title,tabs,build,sidebar)
  local f=M.panel(id,title,554)
  local v={frame=f,page=1,tab=1}
  local shared
  for _,key in ipairs(groups) do if key==id then shared=true; break end end
  if shared then
    if not shell then initializeShell() end
    f:SetParent(shell)
    f:SetFrameStrata("DIALOG")
    f:SetFrameLevel(shell:GetFrameLevel()+1)
    f:SetScale(1)
    if M.unstyleFrame then M.unstyleFrame(f) end
    f:SetScript("OnDragStart",function() shell:StartMoving() end)
    f:SetScript("OnDragStop",function() shell:StopMovingOrSizing() end)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT",shell,"TOPLEFT",0,-37)
    for i,name in ipairs(UISpecialFrames) do
      if name=="MRFPanel"..id then table.remove(UISpecialFrames,i); break end
    end
    f:Hide()
    f:SetScript("OnHide",function(self)
      if active==v and not self:IsShown() then shell:Hide() end
    end)
    pages[id]=v
  end
  local buttons,rows,marks={},{},{}
  local side=sidebar or id=="Center"
  local offset=side and 119 or 0
  local summary=M.flat(f,20,90,(id=="Planner" or id=="Meter" or id=="Pack") and 430 or 570,"GameFontNormal")
  local footer=M.flat(f,20,532,570,"GameFontHighlightSmall")
  local page=M.flat(f,110,498,72)
  local prev=M.btn(f,16,489,86,"Back",function() v.page=math.max(1,v.page-1); v.refresh() end)
  local nextB=M.btn(f,180,489,86,"Next",function() v.page=v.page+1; v.refresh() end)
  function v.select(i) v.tab=i; v.page=1; v.refresh() end
  local width=math.floor(580/#tabs)
  for i,label in ipairs(tabs) do
    buttons[i]=M.btn(f,side and 16 or 16+(i-1)*width,side and 115+(i-1)*53 or 52,side and 112 or width-4,label,function() v.select(i) end)
    if side then buttons[i]:SetHeight(50) end
    marks[i]=M.selection(buttons[i])
  end
  for i=1,7 do
    local b=M.control(f,"row"); b:SetSize(578-offset,50); b:SetPoint("TOPLEFT",16+offset,-115-(i-1)*53)
    local row={button=b,title=M.flat(b,10,8,555-offset),note=M.flat(b,10,29,555-offset,"GameFontHighlightSmall")}
    rows[i]=row
    b:RegisterForClicks("LeftButtonUp","RightButtonUp")
    b:SetScript("OnClick",function(_,mouse)
      if row.data and row.data[3] then row.data[3](mouse); v.refresh() end
    end)
    b:SetScript("OnEnter",function()
      if not row.data then return end
      GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
      if row.data.link and GameTooltip.SetHyperlink then
        GameTooltip:SetHyperlink(row.data.link)
      else GameTooltip:SetText(row.data[1]) end
      GameTooltip:AddLine(row.data[4] or row.data[2] or "",1,1,1,true); GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
  end
  function v.refresh()
    local list,top,bottom=build(v)
    local n=math.max(1,math.ceil(#list/7))
    v.page=math.min(v.page,n)
    for i,b in ipairs(buttons) do b:SetEnabled(i~=v.tab); marks[i]:SetShown(i==v.tab) end
    page:SetText(v.page.." / "..n); prev:SetEnabled(v.page>1); nextB:SetEnabled(v.page<n)
    summary:SetText(top or ""); footer:SetText(bottom or "")
    for i,row in ipairs(rows) do
      local r=list[7*(v.page-1)+i]
      row.data=r; row.button:SetShown(r~=nil)
      if r then row.title:SetText(r[1]); row.note:SetText(r[2] or "") end
      if r and r.progress and r.progress>0 then
        if not row.fill then
          row.fill=row.button:CreateTexture(nil,"ARTWORK")
          row.fill:SetPoint("BOTTOMLEFT",1,1); row.fill:SetHeight(3)
          M.paint(row.fill,.84,.69,.32,.92)
        end
        row.fill:SetWidth(math.max(1,(576-offset)*math.min(1,r.progress))); row.fill:Show()
      elseif row.fill then row.fill:Hide() end
    end
  end
  local function activate()
    if shared then
      local previous=active
      active=v
      if previous and previous~=v then previous.frame:Hide() end
      for key,button in pairs(nav) do
        button:SetEnabled(key~=id)
        navMarks[key]:SetShown(key==id)
      end
      shell:Show()
    end
    f:Show()
  end
  function v.open(tab) activate(); v.select(tab or v.tab) end
  function v.resume() activate(); v.refresh() end
  return v
end
