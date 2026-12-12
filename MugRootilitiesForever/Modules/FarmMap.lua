local _,M=...
M.file("meter",function()
  local R=M.read
  -- Greedy ordering in normalized map space. Never compare two different maps.
  function M.nearestStops(stops,map,x,y)
    local pool,out={},{}
    for _,s in ipairs(stops) do pool[#pool+1]=s end
    while #pool>0 do
      local best,distance=1,math.huge
      for i,s in ipairs(pool) do
        local r=s.r
        if map and r.map==map and x and y then
          local d=((r.x-x)*1.5)^2+(r.y-y)^2
          if d<distance then best,distance=i,d end
        end
      end
      local nextStop=table.remove(pool,best)
      out[#out+1]=nextStop
      local r=nextStop.r
      map,x,y=r.map,r.x,r.y
    end
    return out
  end
end)
do
  function M.navigateStop(r)
    if not r.map or not M.active.travel or not M.route(r.map,r.x,r.y,r.name) then
      M.say(r.zone.."    •    "..(r.map and ("%.1f, %.1f"):format(r.x*100,r.y*100) or "Zone only").."    •    Directions need Guide & Travel and Shortest Path.")
    end
  end
end
-- Map drawing is shared by PvP and farming. Neither requires the other.
do
  local R=M.read
  local pins,overlay,watch={},nil,nil
  local function clear()
    for _,b in ipairs(pins) do b:Hide(); b.mob=nil end
    overlay=nil
    if watch then watch:SetScript("OnUpdate",nil); watch:Hide() end
  end
  function M.drawMap(stops)
    local w=WorldMapFrame
    local first=stops[1] and stops[1].r.map
    if not first then M.say("This run has no mapped receipts."); return end
    if R(InCombatLockdown) or not (w and w.GetCanvas and w.SetMapID and w.GetMapID and ShowUIPanel) then
      M.say("Open the world map once and try again outside combat."); return
    end
    clear()
    ShowUIPanel(w)
    if not w:IsShown() then return end
    w:SetMapID(first)
    local canvas=w:GetCanvas()
    if not canvas then return end
    overlay=stops
    if not watch then
      watch=CreateFrame("Frame",nil,w)
      watch:SetSize(1,1); watch:SetPoint("CENTER")
      watch:SetScript("OnHide",function() if overlay then clear() end end)
    end
    local prev,width,height,scale
    local function draw()
      if not overlay then return end
      local map=w:GetMapID()
      local a,b=canvas:GetSize()
      local factor=w:GetEffectiveScale()/canvas:GetEffectiveScale()
      if prev==map and width==a and height==b and scale==factor then return end
      prev,width,height,scale=map,a,b,factor
      local count=0
      for i,s in ipairs(overlay) do
        local r=s.r
        if r.map==map and count<40 then
          count=count+1
          local pin=pins[count]
          if not pin then
            pin=CreateFrame("Button",nil,canvas)
            pin:SetSize(26,26)
            local tex=pin:CreateTexture(nil,"BACKGROUND"); tex:SetAllPoints(); tex:SetColorTexture(.03,.09,.11,.96)
            pin.fill=tex
            pin.text=pin:CreateFontString(nil,"OVERLAY","GameFontNormal")
            pin.text:SetPoint("CENTER"); pin.text:SetTextColor(.54,.95,1)
            pin:RegisterForClicks("LeftButtonUp","RightButtonUp")
            pin:SetScript("OnClick",function(self,button)
              if button=="RightButton" then clear(); GameTooltip:Hide() elseif self.mob.pvp then GameTooltip:Hide(); self.mob.open() else M.navigateStop(self.mob) end
            end)
            pin:SetScript("OnEnter",function(self)
              GameTooltip:SetOwner(self,"ANCHOR_RIGHT"); GameTooltip:SetText(self.mob.name)
              if self.mob.layer then GameTooltip:AddLine(self.mob.detail,1,.85,.4,true)
              elseif self.mob.pvp then
                GameTooltip:AddLine(self.mob.detail,1,.85,.4,true)
                GameTooltip:AddLine("Click to inspect. Right-click to clear MRF pins.",1,1,1,true); GameTooltip:Show(); return
              elseif self.mob.heat then GameTooltip:AddLine(self.mob.heat.." loot units in this cell",1,.85,.4) end
              GameTooltip:AddLine("Click for directions. Right-click to clear MRF pins.",1,1,1,true); GameTooltip:Show()
            end)
            pin:SetScript("OnLeave",function() GameTooltip:Hide() end)
            pins[count]=pin
          end
          if r.tint then pin.fill:SetColorTexture(unpack(r.tint))
          elseif r.pvp then
            local t=r.heat/r.peak
            pin.fill:SetColorTexture(.12+.77*t,.51-.39*t,.31-.2*t,.97)
          elseif r.heat then
            local t=r.heat/r.peak
            pin.fill:SetColorTexture(.15+.7*t,.38-.26*t,.5-.42*t,.93)
          else pin.fill:SetColorTexture(.03,.09,.11,.96) end
          pin.mob=r; pin.text:SetText(r.layer and r.layer..i or i); pin:ClearAllPoints(); pin:SetScale(factor)
          pin:SetPoint("CENTER",canvas,"TOPLEFT",a*r.x/factor,-b*r.y/factor); pin:Show()
        end
      end
      for i=count+1,#pins do pins[i]:Hide() end
    end
    watch:SetScript("OnUpdate",draw); watch:Show(); draw()
    return true
  end
end
M.file("meter",function() M.farmMap=M.drawMap end)
