-- MRF integration, modified 2026-12-12. See CREDITS.md and module notices.
local _, M = ...
M.file("goals", function(...)
local _, F = ...
local window, status, pageLabel, back, nextPage, tabs
local page, view, perPage = 1, "Goals", 7
local buttons = {}
local filters, all, planned, search, undo, removed
local function text(parent, template, x,y,width,align)
  local t = parent:CreateFontString(nil,"OVERLAY",template)
  t:SetPoint("TOPLEFT",x,y)
  t:SetWidth(width)
  t:SetJustifyH(align or "LEFT")
  t:SetWordWrap(false)
  M.styleFont(t,template)
  return t
end
local function button(parent,title,x,y,w,action)
  local b = M.control(parent)
  b:SetSize(w,24)
  b:SetPoint("TOPLEFT",x,y)
  b:SetText(title)
  b:SetScript("OnClick",action)
  return b
end
local function background(obj,r,g,b,a)
  local bg = obj:CreateTexture(nil,"BACKGROUND")
  bg:SetAllPoints()
  M.paint(bg,r,g,b,a)
end
local function tooltip(self)
  local r = self.data
  if not r then return end
  GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
  GameTooltip:SetText(r.title)
  GameTooltip:AddLine(r.note,1,1,1,true)
  if r.id then
    GameTooltip:AddLine("Item #"..r.id,0.8,0.8,0.8)
    if r.want then
      if r.cost then GameTooltip:AddLine("Missing at cached prices: "..GetCoinTextureString(r.cost))
      elseif not r.done then GameTooltip:AddLine("No cached estimate") end
    end
    local v = F.hasJournal and F.db.book[r.id]
    if v then
      GameTooltip:AddLine(F.location(v),0.5,1,0.8)
      GameTooltip:AddLine("Click for coordinates or navigation")
    elseif F.hasJournal then
      GameTooltip:AddLine("Save this spot with /fieldbook mark "..r.id)
    end
  elseif r.spell then
    GameTooltip:AddLine("Click the name or + to add one craft.")
    GameTooltip:AddLine("Minus subtracts one. Remove clears this recipe.",1,1,1,true)
  else
    GameTooltip:AddLine("Quest #"..r.quest)
  end
  GameTooltip:Show()
end
local function adjust(row,delta)
  local id=row.data and row.data.spell
  if not id then return end
  local before=F.db.plan[id] or 0
  local count=delta and before+delta or 0
  if count>0 then
    F.db.plan[id]=count
    if removed and removed.id==id then removed=nil end
  elseif before>0 then
    removed={id=id,count=before}
    F.db.plan[id]=nil
  end
  GameTooltip:Hide()
  F.refresh()
end
local function filter(query)
  F.query=query
  search:SetText(query or "")
  search:ClearFocus()
  page=1
  F.refresh()
end
local function build()
  window = CreateFrame("Frame","FieldbookPanel",UIParent)
  M.styleFrame(window)
  window:SetSize(384,426)
  window:SetClampedToScreen(true)
  window:SetMovable(true)
  window:EnableMouse(true)
  window:RegisterForDrag("LeftButton")
  window:SetFrameStrata("DIALOG")
  window:SetPoint("CENTER",UIParent,"CENTER",F.db.x or 0,F.db.y or 0)
  window:SetScript("OnDragStart",window.StartMoving)
  window:SetScript("OnDragStop",function(self)
    self:StopMovingOrSizing()
    local x,y = self:GetCenter()
    local a,b = UIParent:GetCenter()
    F.db.x,F.db.y = x-a,y-b
  end)
  background(window,0.035,0.065,0.085,0.97)
  text(window,"GameFontNormalLarge",12,-10,175):SetText(M.icon(M.logo,22).."Fieldbook")
  button(window,"Refresh",266,-9,75,function() F.refresh() end)
  local close = M.control(window)
  close:SetSize(26,26); close:SetText("X")
  close:SetPoint("TOPRIGHT",-3,-4)
  close:SetScript("OnClick",function() window:Hide() end)
  tinsert(UISpecialFrames,"FieldbookPanel")
  tabs = {}
  for i,kind in ipairs({"Goals","Recipes","Sightings"}) do
    tabs[kind] = button(window,kind,12+(i-1)*121,-43,117,function()
      if kind=="Recipes" then F.query="" end
      F.open(kind)
    end)
  end
  filters=CreateFrame("Frame",nil,window)
  filters:SetSize(360,30)
  filters:SetPoint("TOPLEFT",12,-72)
  all=button(filters,"All",0,-2,46,function() filter("") end)
  planned=button(filters,"Planned",48,-2,84,function() filter(nil) end)
  search=CreateFrame("EditBox",nil,filters,"InputBoxTemplate")
  search:SetPoint("TOPLEFT",146,-2)
  search:SetSize(148,24)
  search:SetMaxLetters(65)
  search:SetAutoFocus(false)
  local function submit()
    filter(search:GetText():lower():match("^%s*(.-)%s*$"))
  end
  search:SetScript("OnEnterPressed",submit)
  search:SetScript("OnEscapePressed",function() search:ClearFocus() end)
  button(filters,"Find",300,-2,60,submit)
  undo=button(window,"Undo",192,-9,70,function()
    if not removed then return end
    if not F.db.plan[removed.id] then F.db.plan[removed.id]=removed.count end
    removed=nil
    F.refresh()
  end)
  for i=1,perPage do
    local b = CreateFrame("Button",nil,window)
    buttons[i] = b
    b:SetSize(360,39)
    b:SetPoint("TOPLEFT",12,-74-(i-1)*41)
    background(b,0.10,0.16,0.20,i%2==1 and 0.94 or 0.50)
    b.title = text(b,"GameFontHighlight",8,-4,245)
    b.note = text(b,"GameFontHighlightSmall",8,-22,342)
    b.note:SetTextColor(0.67,0.77,0.82)
    b.value = text(b,"GameFontNormalSmall",253,-6,98,"RIGHT")
    b.minus=button(b,"-",224,-7,29,function() adjust(b,-1) end)
    b.plus=button(b,"+",255,-7,29,function() adjust(b,1) end)
    b.remove=button(b,"Remove",286,-7,72,function() adjust(b,nil) end)
    b:SetScript("OnEnter",tooltip)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    b:SetScript("OnClick",function(self)
      local r = self.data
      if r.id and F.hasJournal then F.navigate(r.id)
      elseif r.spell then adjust(self,1) end
    end)
  end
  status = text(window,"GameFontHighlightSmall",15,-366,355)
  back = button(window,"Previous",12,-391,92,function() page=page-1; F.refresh() end)
  pageLabel = text(window,"GameFontNormal",106,-397,170,"CENTER")
  nextPage = button(window,"Next",280,-391,92,function() page=page+1; F.refresh() end)
end
local lastQuery, matches
local function recipes()
  if matches and F.query and lastQuery==F.query then return matches end
  local rows = {}
  for id,r in pairs(F.recipes) do
    local count = F.db.plan[id]
    if (F.query and r[1]:lower():find(F.query,1,true)) or (not F.query and count) then
      rows[#rows+1] = {spell=id,title=r[1],note="Spell #"..id.."   •   Makes "..r[2].." per craft",
        amount=count and count.." planned" or "+ 1 craft"}
    end
  end
  table.sort(rows,function(a,b) return a.spell < b.spell end)
  lastQuery, matches = F.query, F.query and rows or nil
  return rows
end
function F.visible() return window and window:IsShown() end
function F.refresh()
  if M.refreshGoals then M.refreshGoals() end
  if not F.visible() then return end
  local catalog=view=="Recipes"
  perPage=catalog and 6 or 7
  filters:SetShown(catalog)
  all:SetEnabled(F.query~="")
  planned:SetEnabled(F.query~=nil)
  undo:SetShown(catalog and removed~=nil)
  local rows = view=="Goals" and F.collect() or view=="Recipes" and recipes() or F.history()
  local pages = math.max(1,math.ceil(#rows/perPage))
  page = math.min(math.max(1,page),pages)
  for name,tab in pairs(tabs) do tab:SetEnabled(name~=view and (name=="Goals" or (name=="Recipes" and F.hasRecipes) or (name=="Sightings" and F.hasJournal))) end
  for i,b in ipairs(buttons) do
    local r = i<=perPage and rows[(page-1)*perPage+i] or nil
    b.data = r
    b:SetShown(r~=nil)
    if r then
      b:ClearAllPoints()
      b:SetPoint("TOPLEFT",12,(catalog and -106 or -74)-(i-1)*41)
      b.title:SetWidth(catalog and 210 or 241)
      b.note:SetWidth(catalog and 210 or 342)
      b.value:SetShown(not catalog)
      b.minus:SetShown(catalog)
      b.plus:SetShown(catalog)
      b.remove:SetShown(catalog)
      local n=r.spell and F.db.plan[r.spell]
      b.minus:SetEnabled(n~=nil)
      b.remove:SetEnabled(n~=nil)
      b.title:SetText(r.title)
      b.note:SetText(catalog and ((n or 0).." planned  •  Makes "..F.recipes[r.spell][2].." each") or r.note)
      b.value:SetText(r.done and "|cff79dfac"..r.amount.."|r" or r.amount)
    end
  end
  local hint
  if view=="Goals" then
    hint = F.warnings[1] or (#rows==0 and "Try /fieldbook add 2770 20" or "Personal stock • hover for sources and prices")
  elseif view=="Recipes" then
    hint = #rows==0 and (F.query and "No matches. Try All or another name." or "Nothing planned. Select All to add a recipe.")
      or "Click + or - for one craft. Remove clears the recipe."
  else
    hint = F.db.record and "Recording loot sightings • Click to navigate" or "Recording off • /fieldbook record on"
  end
  status:SetText(hint)
  pageLabel:SetText(page.." / "..pages.."    •    "..#rows.." rows")
  back:SetEnabled(page>1)
  nextPage:SetEnabled(page<pages)
end
function F.open(kind)
  if not window then build() end
  view, page = kind or "Goals", 1
  if view~="Recipes" then F.query=nil end
  search:SetText(F.query or "")
  search:ClearFocus()
  window:Show()
  F.refresh()
end
function F.toggle()
  if F.visible() then window:Hide() else F.open() end
end
end)
