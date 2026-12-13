local _,M=...
local R=M.read
M.file("pvp",function()
  local char=MRFCharacter
  char.kdHUD=char.kdHUD or {show={k=true,d=true,ratio=true},scope=1,shade=1}
  local cfg=char.kdHUD
  local scopes={"All PvP","World","BG / arena","This login"}
  local shades={"Transparent","Dim","Dark"}
  local alphas={0,.35,.78}
  local hud,view,background,button,labels
  local counters={
    {"k","Kills","K",function(t) return t.k or 0 end,"Confirmed personal final blows within the selected scope."},
    {"d","Deaths","D",function(t) return t.d or 0 end,"Deaths attributed to a player within the selected scope."},
    {"ratio","Kill/death ratio","K/D",function(t)
      local d=t.d or 0
      if d==0 then return "—" end
      local rate=(t.k or 0)/d
      return rate>999 and "999+" or ("%.2f"):format(rate)
    end,"Confirmed kills divided by attributed deaths. A dash indicates zero attributed deaths."},
    {"streak","Current streak","St",function(_,all) return all.streak or 0 end,"All scopes. Resets on a player death event."},
    {"best","Best streak","Best",function(_,all) return all.best or 0 end,"Best recorded streak across all scopes."},
    {"revenge","Revenge","Rev",function(_,all) return all.revenge or 0 end,"Recorded revenge returns across all scopes."},
    {"unknown","Unattributed deaths","Unk",function(_,all) return all.unresolved or 0 end,"Recorded unresolved PvP deaths across all scopes. Excluded from K/D."},
  }

  local function shownStats()
    local scope,all=M.personalPvPStats(cfg.scope)
    local result={}
    for _,entry in ipairs(counters) do
      if cfg.show[entry[1]] then
        result[#result+1]={entry[3],entry[4](scope,all),entry[1]}
      end
    end
    return result
  end

  function M.updateKD()
    if not hud then return end
    if not cfg.on then M.hudShow(hud,false); return end
    local cells=shownStats()
    local width=math.max(1,math.min(3,#cells))*66
    local height=math.max(1,math.ceil(#cells/3))*19+4
    hud:SetSize(width,height)
    M.paint(background,.06,.06,.07,alphas[cfg.shade])
    for i,label in ipairs(labels) do
      local value=cells[i]
      label:SetShown(value~=nil)
      if value then
        local color=value[3]=="k" and "a4e17c" or value[3]=="d" and "ff9090" or "f3f3e8"
        label:SetText("|cff"..color..value[1].." "..value[2].."|r")
      end
    end
    M.hudShow(hud,#cells>0)
  end

  local function makeHUD()
    if hud then return end
    hud=CreateFrame("Frame","MRFKillDeathHUD",UIParent)
    hud:SetSize(198,23)
    M.drag(hud,cfg,-254,171)
    M.styleFrame(hud)
    background=hud:CreateTexture(nil,"BACKGROUND")
    background:SetAllPoints()
    button=CreateFrame("Button",nil,hud)
    button:SetAllPoints()
    button:RegisterForClicks("LeftButtonUp","RightButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetScript("OnClick",function(_,mouse)
      if mouse=="RightButton" then M.kdOpen()
      else M.statsOpen() end
    end)
    button:SetScript("OnDragStart",function()
      if R(IsShiftKeyDown) then hud:StartMoving() end
    end)
    button:SetScript("OnDragStop",function()
      local stop=hud:GetScript("OnDragStop")
      if stop then stop(hud) end
    end)
    button:SetScript("OnEnter",function()
      GameTooltip:SetOwner(button,"ANCHOR_RIGHT")
      GameTooltip:SetText("PvP stats    •    "..scopes[cfg.scope])
      for _,entry in ipairs(counters) do
        if cfg.show[entry[1]] then GameTooltip:AddLine(entry[3].."   "..entry[5],1,1,1,true) end
      end
      GameTooltip:AddLine("Left-click for PvP results. Right-click for settings. Shift-drag to move.",.8,.85,1,true)
      GameTooltip:Show()
    end)
    button:SetScript("OnLeave",function() GameTooltip:Hide() end)
    labels={}
    for i=1,#counters do
      labels[i]=M.flat(button,4+((i-1)%3)*66,3+math.floor((i-1)/3)*19,62,"GameFontHighlightSmall")
      labels[i]:SetShadowColor(0,0,0,1)
      labels[i]:SetShadowOffset(1,-1)
    end
    hud:Hide()
    M.widget(hud,"MRFKillDeathHUD","PvP stats HUD",cfg,-254,171)
  end

  local function build(v)
    if v.tab==2 then
      local rows={}
      for _,entry in ipairs(counters) do
        local key=entry[1]
        rows[#rows+1]={entry[2].."    •    "..(cfg.show[key] and "Shown" or "Hidden"),entry[5],function()
          cfg.show[key]=not cfg.show[key] or nil
          M.updateKD()
        end}
      end
      return rows,"PvP HUD counters","Pick up to seven counters. The overlay adds rows only as needed."
    end
    return {
      {"PvP HUD    •    "..(cfg.on and "On" or "Off"),"Click to toggle the overlay.",function()
        cfg.on=not cfg.on
        if cfg.on then makeHUD() end
        M.updateKD()
      end},
      {"Scope    •    "..scopes[cfg.scope],"Choose the counters' kill and death scope.",function()
        cfg.scope=cfg.scope%#scopes+1
        M.updateKD()
      end},
      {"Background    •    "..shades[cfg.shade],"Transparent, Dim, or Dark.",function()
        cfg.shade=cfg.shade%#shades+1
        M.updateKD()
      end},
    },"PvP stats HUD","Shift-drag to move. Use HUD Editor for scale and contextual visibility."
  end

  function M.kdOpen()
    if not view then
      view=M.sheet("KD","MRF   /   PvP Stats HUD",{"Display","Counters"},build)
      M.btn(view.frame,277,489,145,"PvP statistics",function() view.frame:Hide(); M.statsOpen() end)
    end
    view.open(1)
  end

  if cfg.on then makeHUD(); M.updateKD() end
end)
