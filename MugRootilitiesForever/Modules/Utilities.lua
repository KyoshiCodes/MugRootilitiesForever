-- Original MRF utilities. No vendor actions or communication.
local _, M = ...
local function visible(value)
  if issecretvalue and issecretvalue(value) then return nil end
  return value
end

function M.supplies()
  local low
  if GetInventoryItemDurability then
    for slot=1,18 do
      local now,max=GetInventoryItemDurability(slot)
      if now and max and max>0 then low=math.min(low or 100,math.floor(now*100/max)) end
    end
  end
  local free=0
  if C_Container and C_Container.GetContainerNumFreeSlots then
    for bag=0,4 do
      local n,kind=C_Container.GetContainerNumFreeSlots(bag)
      if n and (kind or 0)==0 then free=free+n end
    end
  end
  return free,low
end

M.file("vendor",function()
  local tooltips, item = TooltipDataProcessor, Enum and Enum.TooltipDataType
  local money = C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString or GetCoinTextureString
  if not (tooltips and tooltips.AddTooltipPostCall and item and item.Item and C_Item and C_Item.GetItemInfo and money) then
    error("Item tooltip API unavailable")
  end
  tooltips.AddTooltipPostCall(item.Item,function(tt,data)
    if tt~=GameTooltip or not data or not M.showTooltipPrices() then return end
    local id=visible(data.id)
    if type(id)~="number" or id<=0 then return end
    local ok,_,_,_,_,_,_,_,stack,_,_,price=pcall(C_Item.GetItemInfo,id)
    if not ok or type(visible(price))~="number" or price<=0 then return end
    local value=money(price)
    if type(visible(stack))=="number" and stack>1 then
      value=value.."    "..stack.."x  "..money(price*stack)
    end
    tt:AddDoubleLine("MRF  •  Vendor",value,1,.79,.46,1,1,1)
  end)
end)

M.file("coords",function()
  local f=CreateFrame("Frame",nil,UIParent)
  f:SetSize(254,25)
  f:SetMovable(true)
  f:SetClampedToScreen(true)
  f:EnableMouse(true)
  f:RegisterForDrag("LeftButton")
  local bg=f:CreateTexture(nil,"BACKGROUND")
  bg:SetAllPoints()
  bg:SetColorTexture(.08,.06,.04,.86)
  local label=f:CreateFontString(nil,"OVERLAY","GameFontNormal")
  label:SetPoint("CENTER")
  label:SetWidth(248)
  label:SetWordWrap(false)
  local pos=MRFCharacter.coordPosition or {x=MRFCharacter.mapX,y=MRFCharacter.mapY}
  MRFCharacter.coordPosition=pos
  M.widget(f,"coords","Trail coordinates",pos,0,220)
  local function place()
    f:ClearAllPoints()
    f:SetPoint("CENTER",UIParent,"CENTER",pos.x or 0,pos.y or 220)
  end
  function M.centerCoords()
    pos.x,pos.y=nil,nil
    place()
  end
  place()
  f:SetScript("OnDragStart",function(self) if IsShiftKeyDown() then self:StartMoving() end end)
  f:SetScript("OnDragStop",function(self)
    self:StopMovingOrSizing()
    local x,y=self:GetCenter()
    local cx,cy=UIParent:GetCenter()
    local k=UIParent:GetEffectiveScale()/f:GetEffectiveScale()
    pos.x,pos.y=x-cx*k,y-cy*k; place()
  end)
  local last
  local function read()
    local m=visible(C_Map.GetBestMapForUnit("player"))
    local p=m and C_Map.GetPlayerMapPosition(m,"player")
    local zone=visible(GetZoneText()) or "Unknown zone"
    if p then
      local x,y=p:GetXY()
      if visible(x) and visible(y) and (x~=0 or y~=0) then
        return ("%s  |cffffedc6%.1f, %.1f|r"):format(zone,x*100,y*100)
      end
    end
    return zone
  end
  C_Timer.NewTicker(.5,function()
    local ok,value=pcall(read)
    if not ok then value="Position unavailable" end
    if last~=value then label:SetText(value); last=value end
  end)
end)
