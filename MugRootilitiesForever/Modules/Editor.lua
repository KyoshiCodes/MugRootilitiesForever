local _,M=...
local R=M.read
local widgets,byFrame,byKey={},{},{}
local modes={"Normal","Peaceful","Combat","BG / arena","Hidden"}
local previews,previewed={},{}
local previewKey,previewToken
local function scale(w)
  if M.scale then M.scale(w.f) else w.f:SetScale(1) end
  w.f:SetScale((R(w.f.GetScale,w.f) or 1)*w.pref.size/100)
end
local function show(w)
  local mode=w.pref.mode
  local combat=(mode==2 or mode==3) and R(InCombatLockdown)
  local _,kind=R(mode==4 and IsInInstance)
  local allowed=mode==1 or mode==2 and not combat or mode==3 and combat or mode==4 and (kind=="pvp" or kind=="arena")
  w.f:SetShown(not not (w.request and allowed))
end
function M.hudShow(f,on)
  local w=byFrame[f]
  if w then w.request=on; show(w) else f:SetShown(on) end
end
function M.widget(f,key,title,saved,x,y,anchor,fold)
  if not MRFCharacter.enabled.editor then return end
  local db=MRFCharacter
  db.widgets=db.widgets or {}
  db.widgets[key]=db.widgets[key] or {mode=1,size=100}
  local w={f=f,key=key,title=title,saved=saved,x=x,y=y,anchor=anchor or "CENTER",fold=fold,pref=db.widgets[key],request=f:IsShown()}
  byFrame[f],byKey[key]=w,w; widgets[#widgets+1]=w
  function w.place()
    f:ClearAllPoints()
    f:SetPoint(w.anchor,UIParent,w.anchor,saved.x or x,saved.y or y)
  end
  scale(w); w.place(); show(w)
  return w
end
function M.scaleWidgets()
  for _,w in ipairs(widgets) do scale(w) end
end
function M.widgetVisibility(key)
  local w=key and byKey[key]
  if not w then return end
  local p=w.pref
  return modes[p.mode],w.f:IsShown(),modes[p.auditMode]
end

function M.hiddenWidgets()
  local rows={}
  for _,w in ipairs(widgets) do
    if w.pref.mode==5 then
      rows[#rows+1]={key=w.key,title=w.title,previous=modes[w.pref.auditMode]}
    end
  end
  table.sort(rows,function(a,b)
    if a.title~=b.title then return a.title<b.title end
    return a.key<b.key
  end)
  return rows
end

function M.stopHudPreview()
  for _,preview in ipairs(previews) do
    preview:Hide()
    preview:ClearAllPoints()
  end
  previewKey,previewToken=nil,nil
  previewed={}
end

local function previewFrame(index)
  if previews[index] then return previews[index] end
  local name=index==1 and "MRFHiddenHUDPreview" or "MRFHiddenHUDPreview"..index
  local frame=CreateFrame("Frame",name,UIParent)
  frame:SetFrameStrata("TOOLTIP")
  frame:EnableMouse(false)
  local fill=frame:CreateTexture(nil,"BACKGROUND")
  fill:SetAllPoints()
  M.paint(fill,.88,.61,.23,.10)
  frame.borders={}
  for _,side in ipairs({"TOP","BOTTOM","LEFT","RIGHT"}) do
    local border=frame:CreateTexture(nil,"ARTWORK")
    if side=="TOP" or side=="BOTTOM" then
      border:SetPoint(side.."LEFT"); border:SetPoint(side.."RIGHT"); border:SetHeight(2)
    else
      border:SetPoint("TOP"..side); border:SetPoint("BOTTOM"..side); border:SetWidth(2)
    end
    frame.borders[#frame.borders+1]=border
  end
  frame.label=frame:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
  M.styleFont(frame.label,"GameFontHighlightSmall")
  if index==1 then
    frame:RegisterEvent("PLAYER_REGEN_DISABLED")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:SetScript("OnEvent",M.stopHudPreview)
  end
  previews[index]=frame
  return frame
end

local previewColors={
  {.99,.73,.38},{.48,.82,1},{.75,.92,.52},{.99,.56,.71},{.72,.65,1},{.52,.94,.81},{1,.88,.53},
}

local function showHudPreviews(entries,numbered)
  M.stopHudPreview()
  local count=0
  for i=1,math.min(#entries,#previewColors) do
    local entry=entries[i]
    local w=byKey[entry.key]
    if w and w.pref.mode==5 then
      count=count+1
      local frame=previewFrame(count)
      local r,g,b=unpack(previewColors[count])
      for _,border in ipairs(frame.borders) do border:SetColorTexture(r,g,b,1) end
      frame:SetAllPoints(w.f)
      frame.label:ClearAllPoints()
      if numbered then
        frame.label:SetPoint("BOTTOMLEFT",frame,"TOPLEFT",0,3+12*(count-1))
        frame.label:SetText(entry.number..". "..w.title)
        frame.label:SetTextColor(r,g,b)
      else
        frame.label:SetPoint("BOTTOM",frame,"TOP",0,3)
        frame.label:SetText(w.title.."  •  Preview")
        frame.label:SetTextColor(1,1,1)
      end
      previewed[w.key]=true
      frame:Show()
    end
  end
  if count==0 then return end
  local token={}
  previewToken=token
  C_Timer.After(numbered and 8 or 5,function() if previewToken==token then M.stopHudPreview() end end)
end

function M.previewHiddenWidget(key)
  local w=byKey[key]
  if not w or w.pref.mode~=5 or R(InCombatLockdown) then return end
  if previewKey==key then M.stopHudPreview(); return end
  showHudPreviews({{key=key}})
  previewKey=key
end

function M.previewHiddenPage(entries)
  if R(InCombatLockdown) then return end
  showHudPreviews(entries,true)
end

function M.setAuditWidgetHidden(key,hidden)
  local w=key and byKey[key]
  if not w or R(InCombatLockdown) then return end
  local p=w.pref
  if hidden then
    if p.mode==5 then return end
    p.auditMode,p.mode=p.mode,5
  else
    if p.mode~=5 then return end
    if previewed[key] then M.stopHudPreview() end
    p.mode,p.auditMode=p.auditMode or 1,nil
  end
  show(w)
end

M.file("editor",function()
  local view,moving,handle
  local presetNames={"Exploration","Battleground","Minimal"}
  local function preset(index)
    for _,w in ipairs(widgets) do
      local mode,size=1,100
      if index==1 then
        if w.key=="MRFPvPWarning" then mode=3 end
      elseif index==2 then
        if w.key=="MRFPvPWarning" then mode,size=4,120
        elseif w.key=="dock" or w.key=="ammo" then mode,size=1,90
        else mode=5 end
      elseif w.key=="dock" then mode,size=2,80
      elseif w.key=="MRFSupplyWarning" or w.key=="MRFPvPWarning" then mode,size=1,85
      else mode=5 end
      w.pref.mode,w.pref.size,w.pref.auditMode=mode,size,nil
      scale(w)
      show(w)
    end
  end
  local function finish(save)
    if not moving then return end
    local w=moving
    handle:StopMovingOrSizing()
    if save then
      local x,y=handle:GetCenter()
      local cx,cy=UIParent:GetCenter()
      if w.anchor=="TOPLEFT" then
        x,y=handle:GetLeft(),handle:GetTop()
        cx,cy=UIParent:GetLeft(),UIParent:GetTop()
      end
      local k=UIParent:GetEffectiveScale()/handle:GetEffectiveScale()
      w.saved.x,w.saved.y=x-cx*k,y-cy*k
      w.place()
    end
    moving=nil; handle:Hide()
    if not R(InCombatLockdown) then view.open(1) end
  end
  local function move(w)
    if not handle then
      handle=CreateFrame("Button","MRFWidgetMover",UIParent)
      handle:SetFrameStrata("DIALOG"); handle:SetMovable(true); handle:SetClampedToScreen(true)
      handle:RegisterForClicks("RightButtonUp"); handle:RegisterForDrag("LeftButton")
      local back=handle:CreateTexture(nil,"BACKGROUND"); back:SetAllPoints(); back:SetColorTexture(.02,.14,.18,.95)
      handle.caption=handle:CreateFontString(nil,"OVERLAY","GameFontNormal")
      handle.caption:SetPoint("CENTER")
      handle:SetScript("OnDragStart",function(self) self:StartMoving() end)
      handle:SetScript("OnDragStop",function() finish(true) end)
      handle:SetScript("OnClick",function() finish(false) end)
      table.insert(UISpecialFrames,"MRFWidgetMover")
      handle:SetScript("OnHide",function() if moving then moving=nil; handle:StopMovingOrSizing() end end)
    end
    moving=w; view.frame:Hide()
    handle:SetScale(w.f:GetScale() or 1); handle:SetSize(w.f:GetWidth() or 310,w.f:GetHeight() or 32)
    handle:ClearAllPoints(); handle:SetPoint("CENTER",w.f,"CENTER")
    handle.caption:SetText(w.title.."   •   Drag to place")
    handle:Show()
  end
  local function build(v)
    local rows={}
    if v.tab==5 then
      local saved=MRFCharacter.widgetUndo
      local tips={"Full scale with combat-only PvP warnings.","Larger PvP warnings in scored instances. Small dock and Hunter bar.","Small dock out of combat, with supply and PvP warnings."}
      for i,name in ipairs(presetNames) do
        rows[i]={name,tips[i],function()
          if R(InCombatLockdown) then M.say("Edit after combat."); return end
          local previous={}
          for _,w in ipairs(widgets) do previous[w.key]={mode=w.pref.mode,size=w.pref.size,auditMode=w.pref.auditMode} end
          MRFCharacter.widgetUndo=previous
          preset(i)
        end}
      end
      if saved then rows[4]={"Undo last preset","Restore visibility and size from before the last preset.",function()
        if R(InCombatLockdown) then return end
        for _,w in ipairs(widgets) do
          local prior=saved[w.key]
          if prior then
            w.pref.mode,w.pref.size,w.pref.auditMode=prior.mode,prior.size,prior.auditMode
            scale(w); show(w)
          end
        end
        MRFCharacter.widgetUndo=nil
      end} end
      return rows,"HUD presets    •    Current character","Presets change visibility and size. Use Move and Fold / reset for individual widgets."
    end
    local tips={"Drag the preview to save. Right-click the preview to cancel.","Click to enlarge, right-click to shrink. Range 70–150%.","Click to cycle. Normal follows the module's own visibility rules.","Click to fold or expand. Right-click to reset position, scale and visibility."}
    for _,w in ipairs(widgets) do
      local p=w.pref
      rows[#rows+1]={w.title.."    •    "..p.size.."%    •    "..modes[p.mode],
        v.tab==4 and not w.fold and "Single strip. Right-click to reset." or tips[v.tab],function(mouse)
          if R(InCombatLockdown) then M.say("Edit after combat."); return end
          local right=mouse=="RightButton"
          if v.tab==1 then move(w)
          elseif v.tab==2 then p.size=math.min(150,math.max(70,p.size+(right and -10 or 10))); scale(w)
          elseif v.tab==3 then
            p.mode=(p.mode-1+(right and -1 or 1))%#modes+1
            p.auditMode=nil
            show(w)
          elseif right then
            p.mode,p.size,p.auditMode=1,100,nil; w.saved.x,w.saved.y=nil,nil
            scale(w); (w.resetPlace or w.place)(); show(w)
          elseif w.fold then w.fold() end
        end}
    end
    if #rows==0 then rows[1]={"No widgets enabled","Enable Field Dock or a strip module first."} end
    return rows,"This character    •    "..#widgets.." MRF widgets    •    Changes save immediately",tips[v.tab]
  end
  function M.editorOpen(tab)
    if moving then finish(false); return end
    if not view then
      view=M.sheet("Editor","MRF   /   HUD editor",{"Move","Size","Visibility","Fold / reset","Presets"},build)
      M.btn(view.frame,284,489,150,"HUD overlaps",function() view.frame:Hide(); M.auditOpen(5) end)
      if M.active.hud then M.btn(view.frame,446,489,144,"Dock settings",function() view.frame:Hide(); M.dockSettings() end) end
    end
    view.open(tab or 1)
  end
  M.actions.editor=M.editorOpen
  local events=CreateFrame("Frame")
  for _,e in ipairs({"PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_ENTERING_WORLD","ZONE_CHANGED_NEW_AREA"}) do events:RegisterEvent(e) end
  events:SetScript("OnEvent",function()
    if moving then finish(false) end
    for _,w in ipairs(widgets) do show(w) end
  end)
end)
