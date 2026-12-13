local _,M=...
local R=M.read
M.file("pvp",function()
  local char=MRFCharacter
  char.kdHUD=char.kdHUD or {show={k=true,d=true,ratio=true},scope=1,shade=1}
  local cfg=char.kdHUD
  local scopes={"All PvP","World","BG / arena","This login"}
  local modes={"Personal records","Auto switch in matches","Current match only"}
  cfg.mode=cfg.mode or 1
  cfg.match=cfg.match or {k=true,d=true,ratio=true}
  local shades={"Transparent","Dim","Dark"}
  local alphas={0,.35,.78}
  local hud,view,background,button,labels,summary
  local finished,recap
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

  local function compact(n)
    if type(n)~="number" or n~=n then return "?" end
    if n>=1000000 then return ("%.1fM"):format(n/1000000) end
    if n>=1000 then return ("%.1fk"):format(n/1000) end
    return tostring(n)
  end
  local matchCounters={
    {"k","Killing blows","KB",function(s) return compact(s.blows) end,"Killing blows on the current scoreboard."},
    {"d","Scoreboard deaths","D",function(s) return compact(s.deaths) end,"All player deaths shown on the current scoreboard."},
    {"ratio","Match K/D","K/D",function(s)
      if not s.blows or not s.deaths then return "?" end
      if s.deaths==0 then return "—" end
      local ratio=s.blows/s.deaths
      return ratio>999 and "999+" or ("%.2f"):format(ratio)
    end,"Killing blows divided by scoreboard deaths. A dash indicates zero deaths."},
    {"hk","Honorable kills","HK",function(s) return compact(s.hk) end,"Honorable kills from the current scoreboard."},
    {"damage","Damage","Dmg",function(s) return compact(s.damage) end,"Damage from the current scoreboard."},
    {"healing","Healing","Heal",function(s) return compact(s.healing) end,"Healing from the current scoreboard."},
  }
  local function inMatch()
    local _,kind=R(IsInInstance)
    return kind=="pvp" or kind=="arena"
  end
  local function shownStats(match,result)
    if match then
      local score=result or R(M.currentMatchScore) or {}
      local result={}
      for _,entry in ipairs(matchCounters) do
        if cfg.match[entry[1]] then result[#result+1]={entry[3],entry[4](score),entry[1]} end
      end
      return result
    end
    local scope,all=M.personalPvPStats(cfg.scope)
    local result={}
    for _,entry in ipairs(counters) do
      if cfg.show[entry[1]] then
        result[#result+1]={entry[3],entry[4](scope,all),entry[1]}
      end
    end
    return result
  end

  function M.updateKD(scoreEvent)
    if not hud then return end
    local match=cfg.mode~=1 and inMatch()
    local result=cfg.recap and recap or nil
    if scoreEvent and not match then return end
    if not cfg.on then M.hudShow(hud,false); return end
    if cfg.mode==3 and not match and not result then M.hudShow(hud,false); return end
    local cells=shownStats(match or result~=nil,result)
    local offset=result and 19 or 0
    summary:SetShown(result~=nil)
    if result then
      local outcome=result.won and "|cff98d97bWin|r" or "|cffff9090Loss|r"
      summary:SetText(outcome.."    •    "..result.area)
    end
    local width=result and 198 or math.max(1,math.min(3,#cells))*66
    local height=math.max(1,math.ceil(#cells/3))*19+4
    hud:SetSize(width,height+offset)
    M.paint(background,.06,.06,.07,alphas[cfg.shade])
    for i,label in ipairs(labels) do
      local value=cells[i]
      label:SetShown(value~=nil)
      if value then
        label:ClearAllPoints()
        label:SetPoint("TOPLEFT",4+((i-1)%3)*66,-3-math.floor((i-1)/3)*19-offset)
        local color=value[3]=="k" and "a4e17c" or value[3]=="d" and "ff9090" or "f3f3e8"
        label:SetText("|cff"..color..value[1].." "..value[2].."|r")
      end
    end
    M.hudShow(hud,#cells>0 or result~=nil)
  end

  function M.noteKDMatch(record)
    finished=record
  end

  function M.kdWorld()
    if inMatch() then
      recap=nil
      if finished and finished.area~=(R(GetRealZoneText) or R(GetZoneText) or "Instance") then finished=nil end
    elseif finished then
      if cfg.on and cfg.recap and C_Timer and C_Timer.After then
        local result=finished
        recap=result
        C_Timer.After(15,function()
          if recap==result then recap=nil; M.updateKD() end
        end)
      end
      finished=nil
    end
    M.updateKD()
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
      elseif cfg.recap and recap then M.battleOpen(nil,recap)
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
      local result=cfg.recap and recap or nil
      local match=result~=nil or cfg.mode~=1 and inMatch()
      GameTooltip:SetText("PvP stats    •    "..(result and "Finished match" or match and "Current match scoreboard" or scopes[cfg.scope]))
      local set=match and matchCounters or counters
      local chosen=match and cfg.match or cfg.show
      for _,entry in ipairs(set) do
        if chosen[entry[1]] then GameTooltip:AddLine(entry[3].."   "..entry[5],1,1,1,true) end
      end
      GameTooltip:AddLine("Left-click for PvP results. Right-click for settings. Shift-drag to move.",.8,.85,1,true)
      GameTooltip:Show()
    end)
    button:SetScript("OnLeave",function() GameTooltip:Hide() end)
    summary=M.flat(button,4,3,190,"GameFontHighlightSmall")
    summary:SetShadowOffset(1,-1)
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
    if v.tab==2 or v.tab==3 then
      local rows={}
      local set=v.tab==3 and matchCounters or counters
      local chosen=v.tab==3 and cfg.match or cfg.show
      for _,entry in ipairs(set) do
        local key=entry[1]
        rows[#rows+1]={entry[2].."    •    "..(chosen[key] and "Shown" or "Hidden"),entry[5],function()
          chosen[key]=not chosen[key] or nil
          M.updateKD()
        end}
      end
      return rows,v.tab==3 and "Current match counters" or "Personal record counters",
        "The overlay adds rows only as needed. Missing scoreboard values show a question mark."
    end
    return {
      {"PvP HUD    •    "..(cfg.on and "On" or "Off"),"Click to toggle the overlay.",function()
        cfg.on=not cfg.on
        if cfg.on then makeHUD() end
        M.updateKD()
      end},
      {"Mode    •    "..modes[cfg.mode],"Click to choose when the HUD uses the live scoreboard.",function()
        cfg.mode=cfg.mode%#modes+1
        M.updateKD()
      end},
      {"Scope    •    "..scopes[cfg.scope],"Choose the scope for personal records.",function()
        cfg.scope=cfg.scope%#scopes+1
        M.updateKD()
      end},
      {"After-match recap    •    "..(cfg.recap and "On" or "Off"),
        "Keep the finished scoreboard on this HUD for 15 seconds after leaving a match.",function()
          cfg.recap=not cfg.recap
          if not cfg.recap then recap=nil end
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
      view=M.sheet("KD","MRF   /   PvP Stats HUD",{"Display","Counters","Match counters"},build)
      M.btn(view.frame,277,489,145,"PvP statistics",function() view.frame:Hide(); M.statsOpen() end)
      M.btn(view.frame,433,489,159,"Last match",function() view.frame:Hide(); M.lastMatchOpen() end)
    end
    view.open(1)
  end

  if cfg.on then makeHUD(); M.updateKD() end
end)
