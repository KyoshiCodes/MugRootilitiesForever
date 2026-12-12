-- MRF integration, modified 2026-12-12. See CREDITS.md and module notices.
local _, M = ...
M.file("hunter", function(...)
-- Hunter Forever: the look (dark panels, thin bronze edge, gold headings) and the main window with its tabs.
-- Copyright (C) 2026 Memarised. GPL-3.0, see LICENSE.txt.
local _, ns = ...
local L = ns.L
local U = {}
ns.ui = U

U.FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
U.GOLD = { 1, 0.82, 0 }
U.BRONZE = { 0.62, 0.47, 0.22 }
U.TEXT = { 0.92, 0.89, 0.82 }
U.DIM = { 0.62, 0.59, 0.53 }
U.GREEN = { 0.35, 0.9, 0.45 }
U.RED = { 1, 0.4, 0.35 }
U.BLUE = { 0.45, 0.75, 1 }
function U.hex(c) return ("|cff%02x%02x%02x"):format(c[1] * 255, c[2] * 255, c[3] * 255) end
function U.col(c, s) return U.hex(c) .. tostring(s) .. "|r" end

-- background + 1px edge on any frame
-- Without an edge colour a panel gets the game's own sunken "inset" border (as in the professions window),
-- where the client has it; with one (Feed button, messages) the thin coloured edge.
function U.skin(f, bgA, edge)
  local bg = f:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints(); bg:SetColorTexture(0.05, 0.045, 0.04, bgA or 0.95)
  f.bg = bg
  f.edges = {}
  if not edge and NineSliceUtil and NineSliceUtil.ApplyLayoutByName
    and pcall(NineSliceUtil.ApplyLayoutByName, f, "InsetFrameTemplate") then
    bg:SetColorTexture(0.03, 0.028, 0.025, math.min(bgA or 0.95, 0.8))
    f.inset = true
    return f
  end
  edge = edge or U.BRONZE
  local function line(p1, p2, w, h)
    local t = f:CreateTexture(nil, "BORDER")
    t:SetColorTexture(edge[1], edge[2], edge[3], 1)
    t:SetPoint(p1); t:SetPoint(p2)
    if w then t:SetWidth(w) else t:SetHeight(h) end
    f.edges[#f.edges + 1] = t
  end
  line("TOPLEFT", "TOPRIGHT", nil, 1); line("BOTTOMLEFT", "BOTTOMRIGHT", nil, 1)
  line("TOPLEFT", "BOTTOMLEFT", 1); line("TOPRIGHT", "BOTTOMRIGHT", 1)
  return f
end
function U.edgeColor(f, c)
  for _, t in ipairs(f.edges or {}) do t:SetColorTexture(c[1], c[2], c[3], 1) end
end

-- The game's font has the letters of the game's language only. When the addon speaks another one, use the
-- game's font for that script (every client ships them); if the file is missing, SetFont fails and the default stays.
local SCRIPT_FONT = { ruRU = "Fonts\\FRIZQT___CYR.TTF", koKR = "Fonts\\2002.TTF", zhCN = "Fonts\\ARKai_T.ttf", zhTW = "Fonts\\bLEI00D.ttf" }
function U.font()
  local client = GetLocale and GetLocale()
  if ns.lang and ns.lang ~= client and SCRIPT_FONT[ns.lang] then return SCRIPT_FONT[ns.lang] end
  return U.FONT
end
-- every text we make goes through here, so the letters of the addon's language always show
function U.setFont(t, size, outline)
  local font = U.font()
  if t:SetFont(font, size or 12, outline or "") == false and font ~= U.FONT then t:SetFont(U.FONT, size or 12, outline or "") end
end
function U.text(parent, size, color, outline)
  local t = parent:CreateFontString(nil, "OVERLAY")
  U.setFont(t, size, outline)
  if not outline then t:SetShadowColor(0, 0, 0, 1); t:SetShadowOffset(1, -1) end
  color = color or U.TEXT
  t:SetTextColor(color[1], color[2], color[3])
  t:SetJustifyH("LEFT"); t:SetJustifyV("TOP")
  return t
end
-- Shrink a one-line text until it is no wider than maxW (other languages are longer), never below 70 %.
function U.fit(fs, maxW)
  if not (fs and maxW and maxW > 0 and fs.GetFont and fs.SetFont) then return end
  pcall(function()
    local font, size, flags = fs:GetFont()
    fs.fitBase = fs.fitBase or size
    if not (font and fs.fitBase) then return end
    local function width()
      return (fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth()) or fs:GetStringWidth() or 0
    end
    size = fs.fitBase
    fs:SetFont(font, size, flags or "")
    while width() > maxW and size > fs.fitBase * 0.7 do
      size = size - 0.5
      fs:SetFont(font, size, flags or "")
    end
  end)
end

-- The same for a wrapped text: shrinks it (not below 75%) until it is at most maxH high.
function U.fitHeight(fs, maxH)
  pcall(function()
    local font, size, flags = fs:GetFont()
    fs.fitBase = fs.fitBase or size
    size = fs.fitBase
    fs:SetFont(font, size, flags or "")
    while (fs:GetStringHeight() or 0) > maxH and size > fs.fitBase * 0.75 do
      size = size - 0.5
      fs:SetFont(font, size, flags or "")
    end
  end)
end

-- A gradient from colour c1 (alpha a1) to c2 (alpha a2): "VERTICAL" runs bottom -> top, "HORIZONTAL" left -> right.
-- Where the client draws no gradients it falls back to the flat mix of the two.
function U.grad(tex, dir, c1, a1, c2, a2)
  tex:SetColorTexture(1, 1, 1, 1)
  local ok = false
  if tex.SetGradient and CreateColor then
    ok = pcall(tex.SetGradient, tex, dir, CreateColor(c1[1], c1[2], c1[3], a1), CreateColor(c2[1], c2[2], c2[3], a2))
  end
  if not ok and tex.SetGradientAlpha then
    ok = pcall(tex.SetGradientAlpha, tex, dir, c1[1], c1[2], c1[3], a1, c2[1], c2[2], c2[3], a2)
  end
  if not ok then
    tex:SetColorTexture((c1[1] + c2[1]) / 2, (c1[2] + c2[2]) / 2, (c1[3] + c2[3]) / 2, (a1 + a2) / 2)
  end
end
-- A fill that is lighter at the top than at the bottom.
function U.fill(tex, top, bottom, a)
  a = a or 1
  U.grad(tex, "VERTICAL", bottom, a, top, a)
end

-- A section title as in the professions list ("Bandages"): gold words on a dark bronze bar. Returns the title text.
function U.heading(parent, text, x, y, w)
  local bar = CreateFrame("Frame", nil, parent)
  bar:SetPoint("TOPLEFT", x, y + 3); bar:SetSize(w or 420, 22)
  local bg = bar:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints()
  U.fill(bg, { 0.33, 0.22, 0.07 }, { 0.13, 0.085, 0.03 }, 0.95)
  local gloss = bar:CreateTexture(nil, "BORDER"); gloss:SetPoint("TOPLEFT", 1, -1); gloss:SetPoint("TOPRIGHT", -1, -1); gloss:SetHeight(1)
  gloss:SetColorTexture(1, 0.85, 0.45, 0.35)
  for _, e in ipairs({ { "TOPLEFT", "TOPRIGHT", nil, 1 }, { "BOTTOMLEFT", "BOTTOMRIGHT", nil, 1 }, { "TOPLEFT", "BOTTOMLEFT", 1 }, { "TOPRIGHT", "BOTTOMRIGHT", 1 } }) do
    local t = bar:CreateTexture(nil, "BORDER"); t:SetPoint(e[1]); t:SetPoint(e[2])
    if e[3] then t:SetWidth(1) else t:SetHeight(1) end
    t:SetColorTexture(0.62, 0.47, 0.2, 1)
  end
  local t = U.text(bar, 14, U.GOLD); t:SetPoint("LEFT", 8, 0); t:SetJustifyV("MIDDLE"); t:SetText(text)
  t.bar = bar
  return t
end

-- A soft dark shadow just outside a frame (three fading rings).
function U.shadow(f, size)
  size = size or 3
  for i = 1, size do
    local s = f:CreateTexture(nil, "BACKGROUND", nil, -8)
    s:SetPoint("TOPLEFT", -i, i); s:SetPoint("BOTTOMRIGHT", i, -i)
    s:SetColorTexture(0, 0, 0, 0.28 - i * 0.07)
  end
end

-- An icon with a thin gold ring around it.
function U.icon(parent, size, tex)
  local ring = parent:CreateTexture(nil, "BORDER"); ring:SetSize(size + 2, size + 2); ring:SetColorTexture(U.GOLD[1], U.GOLD[2], U.GOLD[3], 0.9)
  local inner = parent:CreateTexture(nil, "ARTWORK", nil, -1); inner:SetSize(size, size); inner:SetPoint("CENTER", ring, "CENTER"); inner:SetColorTexture(0, 0, 0, 1)
  local i = parent:CreateTexture(nil, "ARTWORK"); i:SetSize(size - 2, size - 2); i:SetPoint("CENTER", ring, "CENTER")
  i:SetTexture(tex); i:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  i.ring = ring
  return i, ring
end

-- Fades a frame in each time it is shown (nothing where the client has no animations).
function U.popIn(f, seconds)
  if not f.CreateAnimationGroup then return end
  local g = f:CreateAnimationGroup()
  local a = g and g:CreateAnimation("Alpha")
  if not a then return end
  a:SetFromAlpha(0); a:SetToAlpha(1); a:SetDuration(seconds or 0.15)
  if a.SetSmoothing then a:SetSmoothing("OUT") end
  f:HookScript("OnShow", function() g:Stop(); g:Play() end)
end
function U.clickSound()
  if PlaySound and SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON then PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) end
end

-- how a button is filled: plain, under the mouse, switched on, switched on under the mouse
local FILL = {
  off = { { 0.17, 0.13, 0.08 }, { 0.09, 0.07, 0.04 } },
  over = { { 0.31, 0.23, 0.10 }, { 0.19, 0.14, 0.06 } },
  on = { { 0.60, 0.43, 0.10 }, { 0.37, 0.26, 0.05 } },
  onOver = { { 0.70, 0.51, 0.14 }, { 0.45, 0.32, 0.07 } },
}
local WHITE = { 1, 1, 1 }
local function paintButton(b)
  if b.classic then
    -- the game's red button: pressed in and lit while switched on; gold words, white under the mouse or when on
    local c = (b.on or b.over) and WHITE or b.faint and U.DIM or U.GOLD
    b.label:SetTextColor(c[1], c[2], c[3])
    if b.num then
      c = (b.on or b.over) and WHITE or U.DIM
      b.num:SetTextColor(c[1], c[2], c[3])
    end
    if not b.noLock then
      if b.on then b:LockHighlight() else b:UnlockHighlight() end
      b:SetButtonState(b.on and "PUSHED" or "NORMAL", b.on and true or false)
    end
    if b.onPaint then b.onPaint(b) end
    return
  end
  local k = b.on and (b.over and "onOver" or "on") or (b.over and "over" or "off")
  U.fill(b.bg, FILL[k][1], FILL[k][2], 0.95)
  U.edgeColor(b, (b.on or b.over) and U.GOLD or U.BRONZE)
  local c = b.on and WHITE or (b.faint and not b.over) and U.DIM or U.GOLD
  b.label:SetTextColor(c[1], c[2], c[3])
  if b.num then
    c = b.on and WHITE or U.DIM
    b.num:SetTextColor(c[1], c[2], c[3])
  end
  if b.onPaint then b.onPaint(b) end
end

-- mouse, click and the SetLabel / SetOn / SetCount methods every button-like thing here shares
local function wire(b, onClick)
  b:SetScript("OnEnter", function(self)
    self.over = true; paintButton(self)
    if self.tip then GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText(self.tip, 1, 1, 1, 1, true); GameTooltip:Show() end
  end)
  b:SetScript("OnLeave", function(self) self.over = false; paintButton(self); GameTooltip:Hide() end)
  b:SetScript("OnHide", function(self) if self.over then self.over = false; paintButton(self) end end)
  b:SetScript("OnClick", function(self, button)
    U.clickSound()
    if onClick then onClick(self, button) end
  end)
  function b:SetLabel(s) self.label:SetText(s); if self.fitW then U.fit(self.label, self.fitW) end end
  function b:SetOn(on)
    self.on = on and true or false
    paintButton(self)
  end
  -- a number at the right end: how many things this button stands for (the label moves to the left end)
  function b:SetCount(n)
    if not self.num then
      self.num = U.text(self, 10, U.DIM); self.num:SetWordWrap(false)
      if self.numAfter then self.num:SetPoint("LEFT", self.label, "RIGHT", 5, 0) else self.num:SetPoint("RIGHT", -9, 0) end
    end
    self.num:SetText(tostring(n or ""))
    self.faint = (n == 0)
    paintButton(self)
  end
  paintButton(b)
  return b
end

-- A button: the game's red panel button where the client has it, else our own dark one.
function U.button(parent, label, w, h, onClick)
  local ok, b = pcall(CreateFrame, "Button", nil, parent, "UIPanelButtonTemplate")
  if ok and b then
    b.classic = true
    if b.SetText then b:SetText("") end         -- our own label below draws the words
  else
    b = CreateFrame("Button", nil, parent)
    U.skin(b, 0.9, U.BRONZE)
  end
  b:SetSize(w or 90, h or 22)
  b.label = U.text(b, 11, U.GOLD)
  b.label:SetPoint("CENTER"); b.label:SetWordWrap(false); b.label:SetText(label or "")
  b.fitW = (w or 90) - 10; U.fit(b.label, b.fitW)
  return wire(b, onClick)
end

-- the game's tick box textures
local CHECK = "Interface\\Buttons\\UI-CheckBox-"
local function checkBox(parent, size)
  local box = parent:CreateTexture(nil, "ARTWORK"); box:SetSize(size, size); box:SetTexture(CHECK .. "Up")
  local tick = parent:CreateTexture(nil, "OVERLAY"); tick:SetAllPoints(box); tick:SetTexture(CHECK .. "Check")
  local hl = parent:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(box); hl:SetTexture(CHECK .. "Highlight"); hl:SetBlendMode("ADD")
  return box, tick
end

-- A filter you switch on and off: the game's tick box, a label and how many it leaves.
function U.chip(parent, label, w, onClick)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(w, 26)
  b.classic, b.noLock, b.numAfter = true, true, true
  b.box, b.tick = checkBox(b, 24)
  b.box:SetPoint("LEFT", -2, 0)
  b.label = U.text(b, 11, U.GOLD); b.label:SetPoint("LEFT", b.box, "RIGHT", 1, 0); b.label:SetWordWrap(false); b.label:SetText(label or "")
  b.fitW = w - 50; U.fit(b.label, b.fitW)
  b.onPaint = function(self) self.tick:SetShown(self.on and true or false) end
  wire(b, onClick)
  b:SetOn(false)
  return b
end

-- A choice of one: the game's round radio buttons in a row, each with a label and a count.
-- items = { { value, "label", width, "tip" }, ... }
local RADIO = "Interface\\Buttons\\UI-RadioButton"
function U.segments(parent, items, onPick)
  local s = CreateFrame("Frame", nil, parent)
  s.segs = {}
  local x = 0
  for i, it in ipairs(items) do
    local b = CreateFrame("Button", nil, s)
    b:SetSize(it[3], 26); b:SetPoint("TOPLEFT", x, 0)
    b.classic, b.noLock, b.numAfter = true, true, true
    b.dot = b:CreateTexture(nil, "ARTWORK"); b.dot:SetSize(16, 16); b.dot:SetPoint("LEFT", 2, 0); b.dot:SetTexture(RADIO)
    local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(b.dot); hl:SetTexture(RADIO)
    hl:SetTexCoord(0.5, 0.75, 0, 1); hl:SetBlendMode("ADD")
    b.label = U.text(b, 11, U.GOLD); b.label:SetPoint("LEFT", b.dot, "RIGHT", 5, 0); b.label:SetWordWrap(false); b.label:SetText(it[2])
    b.fitW = it[3] - 50; U.fit(b.label, b.fitW)
    b.onPaint = function(self)
      if self.on then self.dot:SetTexCoord(0.25, 0.5, 0, 1) else self.dot:SetTexCoord(0, 0.25, 0, 1) end
    end
    wire(b, function() onPick(it[1]) end)
    b.value, b.tip = it[1], it[4]
    s.segs[i] = b
    x = x + it[3]
  end
  s:SetSize(x, 26)
  function s:SetValue(v) for _, b in ipairs(self.segs) do b:SetOn(b.value == v) end end
  function s:SetCounts(t) for _, b in ipairs(self.segs) do b:SetCount(t[b.value] or 0) end end
  return s
end

function U.editbox(parent, w, hint, onChange)
  -- the game's search box (magnifier, grey hint, a clear button), as in the professions window
  local ok, s = pcall(CreateFrame, "EditBox", nil, parent, "SearchBoxTemplate")
  if ok and s and type(s.Instructions) == "table" then
    s:SetSize(w, 22); s:SetAutoFocus(false); s:SetMaxLetters(40)
    s.Instructions:SetText(hint or "")
    s:HookScript("OnTextChanged", function(self) if onChange then onChange(self:GetText() or "") end end)
    s:HookScript("OnEnterPressed", function(self) self:ClearFocus() end)
    return s
  end
  if ok and s then s:Hide() end
  local e = CreateFrame("EditBox", nil, parent)
  e:SetSize(w, 26); U.skin(e, 0.9)
  e.bg:SetColorTexture(0, 0, 0, 0.6)
  e:SetFont(U.FONT, 12, ""); e:SetTextColor(1, 1, 1)
  e:SetTextInsets(8, 8, 0, 0); e:SetAutoFocus(false); e:SetMaxLetters(40)
  e.hint = U.text(e, 12, U.DIM); e.hint:SetPoint("LEFT", 8, 0); e.hint:SetPoint("RIGHT", -8, 0); e.hint:SetWordWrap(false); e.hint:SetText(hint or "")
  e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
  e:SetScript("OnTextChanged", function(self)
    local text = self:GetText() or ""
    if text == "" then self.hint:Show() else self.hint:Hide() end
    if onChange then onChange(text) end
  end)
  return e
end

-- A tick box with a label, and an optional line of help under it. The page keeps them in f.checks and calls
-- each one's sync() when it is shown.
function U.check(f, y, label, help, get, set)
  local b = CreateFrame("Button", nil, f)
  b:SetSize(24, 24); b:SetPoint("TOPLEFT", -3, y + 3)
  b.box, b.tick = checkBox(b, 24)
  b.box:SetPoint("CENTER")
  local t = U.text(f, 13); t:SetPoint("LEFT", b, "RIGHT", 5, 0); t:SetText(label); U.fit(t, math.min(440, (f.W or 470) - 30))
  if help then local h = U.text(f, 11, U.DIM); h:SetPoint("TOPLEFT", 26, y - 20); h:SetWidth(f.W - 30); h:SetText(help) end
  b.sync = function() b.tick:SetShown(get() and true or false) end
  b:SetScript("OnClick", function() U.clickSound(); set(not get()); b.sync() end)
  f.checks[#f.checks + 1] = b
  return b
end
-- A label with a button that steps through values = { { value, "shown as" }, ... }.
function U.cycle(f, y, label, values, get, set)
  local t = U.text(f, 13); t:SetPoint("TOPLEFT", 0, y - 3); t:SetText(label); U.fit(t, 290)
  local b = U.button(f, "", 150, 22, function(self)
    local cur, nextI = get(), 1
    for i, v in ipairs(values) do if v[1] == cur then nextI = i % #values + 1 end end
    set(values[nextI][1]); self.sync()
  end)
  b:SetPoint("TOPLEFT", 300, y)
  b.sync = function() for _, v in ipairs(values) do if v[1] == get() then b:SetLabel(v[2]) end end end
  f.checks[#f.checks + 1] = b
  return b
end

-- A scrolling list with re-used rows. make(row) builds a row once; fill(row, item, index) shows an item in it.
-- Scroll with the wheel, the arrows, or by dragging the knob / clicking the bar on the right.
local function atlas(name)
  return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name)
end
local function arrow(parent, dir)          -- dir "top" (up) or "bottom" (down)
  local b = CreateFrame("Button", nil, parent)
  local base = "minimal-scrollbar-arrow-" .. dir
  local info = atlas(base)
  if info then
    b:SetSize(info.width or 17, info.height or 11)
    b:SetNormalAtlas(base)
    if atlas(base .. "-down") then b:SetPushedAtlas(base .. "-down") end
    if atlas(base .. "-over") then b:SetHighlightAtlas(base .. "-over") end
    b.atlas = true
  else
    -- a small gold triangle drawn from four lines
    b:SetSize(16, 12)
    b.lines = {}
    for i = 1, 4 do
      local t = b:CreateTexture(nil, "ARTWORK"); t:SetColorTexture(0.85, 0.68, 0.3, 1)
      local w = 2 * i - 1
      t:SetSize(w, 1)
      t:SetPoint("CENTER", 0, (dir == "top" and 1 or -1) * (2.5 - i))
      b.lines[i] = t
    end
    local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetAllPoints(); hl:SetColorTexture(1, 0.85, 0.4, 0.15)
  end
  -- greyed at the end of the list
  b:HookScript("OnDisable", function(self) self:SetAlpha(0.35) end)
  b:HookScript("OnEnable", function(self) self:SetAlpha(1) end)
  return b
end
function U.list(parent, w, h, rowH, make, fill)
  local list = CreateFrame("Frame", nil, parent)
  list:SetSize(w, h); U.skin(list, 0.55)
  list.rows, list.items, list.offset, list.rowH = {}, {}, 0, rowH
  list.visible = math.max(1, math.floor((h - 6) / rowH))
  list.empty = U.text(list, 12, U.DIM); list.empty:SetPoint("TOPLEFT", 10, -10); list.empty:SetWidth(w - 34)

  -- the scroll bar: arrow up, a dark track with a gold knob you drag (or click the track), arrow down
  list.up = arrow(list, "top"); list.up:SetPoint("TOPRIGHT", -5, -5)
  list.down = arrow(list, "bottom"); list.down:SetPoint("BOTTOMRIGHT", -5, 5)
  list.up:SetScript("OnClick", function() list:ScrollTo(list.offset - 1) end)
  list.down:SetScript("OnClick", function() list:ScrollTo(list.offset + 1) end)
  local track = CreateFrame("Button", nil, list)
  track:SetPoint("TOP", list.up, "BOTTOM", 0, -3); track:SetPoint("BOTTOM", list.down, "TOP", 0, 3); track:SetWidth(10)
  local tbg = track:CreateTexture(nil, "BACKGROUND"); tbg:SetAllPoints(); tbg:SetColorTexture(0, 0, 0, 0.6)
  local tedge = track:CreateTexture(nil, "BACKGROUND", nil, -1); tedge:SetPoint("TOPLEFT", -1, 1); tedge:SetPoint("BOTTOMRIGHT", 1, -1)
  tedge:SetColorTexture(0.36, 0.27, 0.12, 1)
  list.bar = track
  local knob = CreateFrame("Button", nil, track)
  knob:SetWidth(10); knob:SetPoint("TOP", 0, 0); knob:SetHeight(30)
  knob.edge = knob:CreateTexture(nil, "BORDER"); knob.edge:SetAllPoints(); knob.edge:SetColorTexture(0.22, 0.15, 0.05, 1)
  knob.body = knob:CreateTexture(nil, "ARTWORK"); knob.body:SetPoint("TOPLEFT", 1, -1); knob.body:SetPoint("BOTTOMRIGHT", -1, 1)
  knob.shine = knob:CreateTexture(nil, "OVERLAY"); knob.shine:SetPoint("TOPLEFT", 2, -2); knob.shine:SetPoint("BOTTOMLEFT", 2, 2); knob.shine:SetWidth(2)
  knob.shine:SetColorTexture(1, 0.93, 0.65, 0.55)
  local function paintKnob(lit)
    if lit then U.grad(knob.body, "HORIZONTAL", { 1, 0.86, 0.45 }, 1, { 0.78, 0.58, 0.2 }, 1)
    else U.grad(knob.body, "HORIZONTAL", { 0.9, 0.72, 0.32 }, 1, { 0.6, 0.43, 0.14 }, 1) end
  end
  paintKnob(false)
  list.knob = knob
  local function cursorY(f)
    local _, y = GetCursorPosition()
    return (y or 0) / ((f.GetEffectiveScale and f:GetEffectiveScale()) or 1)
  end
  knob:SetScript("OnEnter", function() paintKnob(true) end)
  knob:SetScript("OnLeave", function(self) if not self.drag then paintKnob(false) end end)
  knob:SetScript("OnMouseDown", function(self)
    self.drag, self.y0, self.off0 = true, cursorY(self), list.offset
    paintKnob(true)
  end)
  knob:SetScript("OnMouseUp", function(self) self.drag = false; if not self:IsMouseOver() then paintKnob(false) end end)
  knob:SetScript("OnUpdate", function(self)
    if not self.drag then return end
    if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then self.drag = false; paintKnob(false); return end
    local free = (track:GetHeight() or 0) - (self:GetHeight() or 0)
    local maxOff = math.max(0, #list.items - list.visible)
    if free <= 0 or maxOff == 0 then return end
    list:ScrollTo(math.floor(self.off0 + (self.y0 - cursorY(self)) / free * maxOff + 0.5))
  end)
  -- a click on the track jumps there
  track:SetScript("OnMouseDown", function(self)
    local top, th = self:GetTop(), self:GetHeight()
    local maxOff = math.max(0, #list.items - list.visible)
    if not top or not th or th <= 0 or maxOff == 0 then return end
    local frac = (top - cursorY(self)) / th
    list:ScrollTo(math.floor(frac * maxOff + 0.5))
  end)
  function list:ScrollTo(v)
    if v ~= self.offset then self.offset = v; self:Refresh() end
  end

  function list:Refresh()
    local n = #self.items
    local maxOff = math.max(0, n - self.visible)
    if self.offset > maxOff then self.offset = maxOff end
    if self.offset < 0 then self.offset = 0 end
    for i = 1, self.visible do
      local row = self.rows[i]
      if not row then
        row = CreateFrame("Button", nil, self)
        row:SetSize(w - 28, rowH)
        row:SetPoint("TOPLEFT", 4, -3 - (i - 1) * rowH)
        -- the game's list highlights: a soft light under the mouse, a gold bar on the picked row
        row.hl = row:CreateTexture(nil, "BACKGROUND"); row.hl:SetAllPoints()
        row.hl:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight"); row.hl:SetBlendMode("ADD"); row.hl:SetAlpha(0.7); row.hl:Hide()
        row.sel = row:CreateTexture(nil, "BACKGROUND"); row.sel:SetAllPoints()
        row.sel:SetTexture("Interface\\QuestFrame\\UI-QuestLogTitleHighlight"); row.sel:SetBlendMode("ADD")
        row.sel:SetVertexColor(1, 0.82, 0, 0.75); row.sel:Hide()
        row:SetScript("OnEnter", function(r) r.hl:Show(); if r.onEnter then r.onEnter(r) end end)
        row:SetScript("OnLeave", function(r) r.hl:Hide(); GameTooltip:Hide() end)
        row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        make(row)
        self.rows[i] = row
      end
      local item = self.items[i + self.offset]
      if item then row.item = item; fill(row, item, i + self.offset); row:Show() else row.item = nil; row:Hide() end
    end
    if n == 0 then self.empty:Show() else self.empty:Hide() end
    local scrolls = maxOff > 0
    self.bar:SetShown(scrolls); self.up:SetShown(scrolls); self.down:SetShown(scrolls)
    if scrolls then
      local th = self.bar:GetHeight() or 0
      local kh = math.max(24, math.floor(th * self.visible / n))
      if th > 0 and kh > th then kh = th end
      self.knob:SetHeight(kh)
      self.knob:ClearAllPoints()
      self.knob:SetPoint("TOP", self.bar, "TOP", 0, -math.max(0, th - kh) * self.offset / maxOff)
      if self.offset > 0 then self.up:Enable() else self.up:Disable() end
      if self.offset < maxOff then self.down:Enable() else self.down:Disable() end
    end
  end
  function list:SetItems(items, emptyText, keepScroll)
    self.items = items or {}
    if not keepScroll then self.offset = 0 end
    self.empty:SetText(emptyText or "")
    self:Refresh()
  end
  list:EnableMouseWheel(true)
  list:SetScript("OnMouseWheel", function(self, delta) self.offset = self.offset - delta * 3; self:Refresh() end)
  return list
end

-- ---------------------------------------------------------------- the game's own on-screen art
-- A piece of the game's art by its atlas name. False where the client does not know the name.
function U.art(tex, name)
  if not (tex and tex.SetAtlas) or not pcall(tex.SetAtlas, tex, name) then return false end
  if tex.GetAtlas and tex:GetAtlas() then return true end
  return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name) and true or false
end

-- A bar that looks like the game's swing timer ("Main Hand", "Ranged"): dark inside, bronze frame with caps.
-- b.inner is the space inside the frame; where the client lacks the art it is a dark box with a thin bronze edge.
U.BAR_X, U.BAR_Y = 5, 4
function U.barFrame(parent, w, h)
  local b = CreateFrame("Frame", nil, parent)
  b:SetSize(w, h)
  local bg = b:CreateTexture(nil, "BACKGROUND", nil, -1); bg:SetAllPoints()
  local edge = b:CreateTexture(nil, "BACKGROUND", nil, 1); edge:SetAllPoints()
  if not (U.art(bg, "ui-swingtimerbar-background") and U.art(edge, "ui-swingtimerbar-frame")) then
    bg:Hide(); edge:Hide(); U.skin(b, 0.8, U.BRONZE)
  end
  b.inner = CreateFrame("Frame", nil, b)
  b.inner:SetPoint("TOPLEFT", U.BAR_X, -U.BAR_Y); b.inner:SetPoint("BOTTOMRIGHT", -U.BAR_X, U.BAR_Y)
  b.inner.W, b.inner.H = w - 2 * U.BAR_X, h - 2 * U.BAR_Y
  return b
end

-- An icon as in the game's Cooldown Manager: rounded, a soft dark rim, a swipe while it cools down, the game's
-- glow while it is the one to press.  i:SetIcon(file)  i:SetTint(0..1)  i:SetCooldown(start, length)  i:SetGlow(on)
function U.cooldownIcon(parent, size)
  local i = CreateFrame("Frame", nil, parent)
  i:SetSize(size, size)
  i.tex = i:CreateTexture(nil, "ARTWORK"); i.tex:SetAllPoints()
  local rim = i:CreateTexture(nil, "OVERLAY")
  if U.art(rim, "UI-HUD-CoolDownManager-IconOverlay") then
    local x, y = math.floor(size * 0.2 + 0.5), math.floor(size / 6 + 0.5)
    rim:SetPoint("TOPLEFT", -x, y); rim:SetPoint("BOTTOMRIGHT", x, -y)
    local mask = i.CreateMaskTexture and i:CreateMaskTexture()
    if mask and i.tex.AddMaskTexture and U.art(mask, "UI-HUD-CoolDownManager-Mask") then
      mask:SetAllPoints(i.tex); i.tex:AddMaskTexture(mask)
    end
  else
    rim:Hide(); i.tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  end
  local ok, cd = pcall(CreateFrame, "Cooldown", nil, i)
  if ok and cd and cd.SetCooldown then
    cd:SetAllPoints()
    pcall(cd.SetSwipeTexture, cd, "Interface\\HUD\\UI-HUD-CoolDownManager-Icon-Swipe")
    pcall(cd.SetSwipeColor, cd, 0, 0, 0, 0.7)
    pcall(cd.SetHideCountdownNumbers, cd, true)
    pcall(cd.SetDrawBling, cd, false)
    pcall(cd.SetDrawEdge, cd, false)
    i.cd = cd
  end
  -- the number stands above the swipe and the glow
  local top = CreateFrame("Frame", nil, i)
  top:SetAllPoints(); top:SetFrameLevel((i:GetFrameLevel() or 1) + 6)
  i.time = U.text(top, 13, { 1, 1, 1 }, "OUTLINE"); i.time:SetPoint("CENTER"); i.time:SetJustifyH("CENTER")

  function i:SetIcon(file) if file ~= self.file then self.file = file; self.tex:SetTexture(file) end end
  function i:SetTint(v) if v ~= self.tint then self.tint = v; self.tex:SetVertexColor(v, v, v) end end
  function i:SetCooldown(start, length)
    if not self.cd or (self.cdStart == start and self.cdLength == length) then return end
    self.cdStart, self.cdLength = start, length
    if start and length then self.cd:SetCooldown(start, length) elseif self.cd.Clear then self.cd:Clear() end
  end
  function i:SetGlow(on)
    on = on and true or false
    if on == (self.glowing or false) then return end
    self.glowing = on
    if not self.glow then
      -- the game's proc glow; only the template is used, never its manager, which the action bars share
      local okG, g = pcall(CreateFrame, "Frame", nil, self, "ActionButtonSpellAlertTemplate")
      if okG and g and type(g.ProcLoop) == "table" then
        g:SetSize(size * 1.4, size * 1.4); g:SetPoint("CENTER")
        if g.ProcStartFlipbook then g.ProcStartFlipbook:Hide() end
        g:SetFrameLevel((self:GetFrameLevel() or 1) + 4)
      else
        if okG and g then g:Hide() end
        g = CreateFrame("Frame", nil, self); g:SetPoint("TOPLEFT", -2, 2); g:SetPoint("BOTTOMRIGHT", 2, -2)
        U.skin(g, 0, U.GOLD)
      end
      self.glow = g
    end
    self.glow:SetShown(on)
    if self.glow.ProcLoop then if on then self.glow.ProcLoop:Play() else self.glow.ProcLoop:Stop() end end
  end
  return i
end

-- Tabs on top of a panel, as in the Talents window. items = { { value, "label" }, ... }; s:SetValue(v)
function U.topTabs(parent, items, onPick)
  local s = CreateFrame("Frame", nil, parent)
  s:SetSize(#items * 130, 32); s.tabs = {}
  for n, it in ipairs(items) do
    local ok, t = pcall(CreateFrame, "Button", "HunterForeverTopTab" .. it[1], s, "PanelTopTabButtonTemplate")
    if ok and t then
      t:SetText(it[2])
      if t.GetFontString then U.fit(t:GetFontString(), 98) end
      local function size(self) if PanelTemplates_TabResize then pcall(PanelTemplates_TabResize, self, 0, 122) end end
      size(t); t:SetScript("OnShow", size)
      t:SetScript("OnEnter", nil); t:SetScript("OnLeave", nil)
      t:SetScript("OnClick", function() U.clickSound(); onPick(it[1]) end)
      t.SetOn = function(self, on)
        if on and PanelTemplates_SelectTab then PanelTemplates_SelectTab(self)
        elseif not on and PanelTemplates_DeselectTab then PanelTemplates_DeselectTab(self) end
      end
    else
      t = U.button(s, it[2], 122, 24, function() onPick(it[1]) end)
    end
    t:SetPoint("BOTTOMLEFT", 6 + (n - 1) * 126, 0)
    t.value = it[1]; s.tabs[n] = t
  end
  function s:SetValue(v) for _, t in ipairs(self.tabs) do t:SetOn(t.value == v) end end
  return s
end

-- ---------------------------------------------------------------- the window
local W, H = 920, 612
local PAGE_TOP, PAGE_BOTTOM = -66, 30        -- where the pages sit inside the window
local win
local pages, order, tabs = {}, {}, {}
local current

-- build(frame) is called once, on first show; refresh(frame) every time the page is shown
function ns.addPage(key, title, build, refresh)
  pages[key] = { key = key, title = title, build = build, refresh = refresh }
  order[#order + 1] = key
end

local function showPage(key)
  if not pages[key] then key = order[1] end
  current = key
  ns.db.page = key
  for k, p in pairs(pages) do
    if k == key then
      if not p.frame then
        p.frame = CreateFrame("Frame", nil, win)
        p.frame:SetPoint("TOPLEFT", 16, PAGE_TOP); p.frame:SetPoint("BOTTOMRIGHT", -16, PAGE_BOTTOM)
        p.frame.W, p.frame.H = W - 32, H + PAGE_TOP - PAGE_BOTTOM
        p.build(p.frame)
      end
      p.frame:Show()
      if p.refresh then p.refresh(p.frame) end
    elseif p.frame then
      p.frame:Hide()
    end
  end
  for k, t in pairs(tabs) do t:SetOn(k == key) end
  if win.crumb then win.crumb:SetText(L(pages[key].title)) end
end

-- The window as the game draws its own (professions, character): round portrait, title bar, red close
-- button, tabs hanging under the bottom edge. Needs the client's PortraitFrameTemplate; false = not there.
local function dragArea(parent)
  local d = CreateFrame("Frame", nil, parent)
  d:EnableMouse(true); d:RegisterForDrag("LeftButton")
  d:SetScript("OnDragStart", function() win:StartMoving() end)
  d:SetScript("OnDragStop", function()
    win:StopMovingOrSizing()
    local a, _, b, x, y = win:GetPoint()
    ns.db.winPoint = { a, b, x, y }
  end)
  return d
end
local function classicTab(key, i)
  for _, tpl in ipairs({ "CharacterFrameTabButtonTemplate", "PanelTabButtonTemplate" }) do
    local ok, t = pcall(CreateFrame, "Button", "HunterForeverWindowTab" .. i, win, tpl)
    if ok and t then
      t:SetText(L(pages[key].title))
      if t.GetFontString then U.fit(t:GetFontString(), 108 - 24) end
      -- a fixed width the longest title fits in; the template would shrink it again each time it is shown
      local function size(self) if PanelTemplates_TabResize then pcall(PanelTemplates_TabResize, self, 0, 108) end end
      size(t); t:SetScript("OnShow", size)
      t:SetScript("OnClick", function() U.clickSound(); showPage(key) end)
      t:SetScript("OnEnter", nil); t:SetScript("OnLeave", nil)      -- the template's own hover text is for the character window
      t.SetOn = function(self, on)
        if on and PanelTemplates_SelectTab then PanelTemplates_SelectTab(self)
        elseif not on and PanelTemplates_DeselectTab then PanelTemplates_DeselectTab(self) end
      end
      return t
    end
  end
end
local function buildClassic()
  local ok, w = pcall(CreateFrame, "Frame", "HunterForeverWindow", UIParent, "PortraitFrameTemplate")
  if not (ok and w and type(w.CloseButton) == "table") then
    if ok and w then w:Hide() end
    return false
  end
  win = w
  win:SetSize(W, H); win:SetFrameStrata("HIGH"); win:SetToplevel(true)
  win:SetClampedToScreen(true); win:SetMovable(true); win:EnableMouse(true)
  local p = ns.db.winPoint
  win:ClearAllPoints(); win:SetPoint(p[1], UIParent, p[2], p[3], p[4])
  if not win.Bg then         -- a template without its own background: the game's dark rock
    local bg = win:CreateTexture(nil, "BACKGROUND", nil, -6); bg:SetPoint("TOPLEFT", 2, -21); bg:SetPoint("BOTTOMRIGHT", -2, 2)
    bg:SetTexture("Interface\\FrameGeneral\\UI-Background-Rock", true, true); bg:SetHorizTile(true); bg:SetVertTile(true)
  end

  -- the round portrait. The template's own portrait texture stayed empty in Forever (something of the frame
  -- art covers it), so the icon gets its own frame on top, a little smaller than the ring so the ring shows.
  local pt = win.portrait or (win.PortraitContainer and win.PortraitContainer.portrait)
  local holder = CreateFrame("Frame", nil, win)
  holder:SetFrameLevel((win:GetFrameLevel() or 1) + 20)
  holder:SetSize(50, 50)
  if type(pt) == "table" and pt.GetCenter then holder:SetPoint("CENTER", pt, "CENTER", 0, 0)
  else holder:SetPoint("CENTER", win, "TOPLEFT", 24, -22) end
  local face = holder:CreateTexture(nil, "ARTWORK"); face:SetAllPoints()
  local round = SetPortraitToTexture and pcall(SetPortraitToTexture, face, "Interface\\Icons\\Ability_Hunter_BeastCall")
  if not round then
    face:SetTexture("Interface\\Icons\\Ability_Hunter_BeastCall"); face:SetTexCoord(0.06, 0.94, 0.06, 0.94)
    if holder.CreateMaskTexture and face.AddMaskTexture then
      local m = holder:CreateMaskTexture()
      m:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
      m:SetAllPoints(face); face:AddMaskTexture(m)
    end
  end
  win.face = face
  if win.SetTitle then win:SetTitle(ns.name)
  else
    local tt = win.TitleText or (win.TitleContainer and win.TitleContainer.TitleText)
    if tt then tt:SetText(ns.name) end
  end
  local drag = dragArea(win); drag:SetPoint("TOPLEFT", 60, 0); drag:SetPoint("TOPRIGHT", -30, 0); drag:SetHeight(24)

  -- under the title bar, beside the portrait: the open page, big, and the version
  win.crumb = U.text(win, 18, U.GOLD); win.crumb:SetPoint("TOPLEFT", 72, -34)
  local ver = U.text(win, 10, U.DIM); ver:SetPoint("TOPRIGHT", -14, -40); ver:SetJustifyH("RIGHT"); ver:SetText(ns.name .. " v" .. ns.version)

  -- the tabs, under the bottom edge as on the character window; spaced the way this client spaces its own
  local prev
  for i, key in ipairs(order) do
    local t = assert(classicTab(key, i), "the client has no tab button template")
    if prev then t:SetPoint("LEFT", prev, "RIGHT", -6, 0)
    else t:SetPoint("TOPLEFT", win, "BOTTOMLEFT", 12, 2) end
    tabs[key] = t; prev = t
  end

  local foot = U.text(win, 10, U.DIM)
  foot:SetPoint("BOTTOMLEFT", 16, 10)
  foot:SetText(L("Data from ForeverDB.net (https://foreverdb.net), game build %s   |   /hf", ns.dataBuild or "?"))
  win.foot = foot
  return true
end

-- The window is the client's own PortraitFrameTemplate (Forever has it). A client without it gets an error report
-- instead of a second, never-seen window of our own.
local function build()
  assert(buildClassic(), "the client has no PortraitFrameTemplate")
  if UISpecialFrames then table.insert(UISpecialFrames, "HunterForeverWindow") end
  win:Hide()
end

function ns.showWindow(page)
  if not ns.db then return end
  if not win then build() end
  win:Show()
  showPage(page or current or ns.db.page or order[1])
end
-- Builds and fills every page inside the closed window, as on first opening; the page you last had stays yours.
-- Returns how many pages built without an error, and how many there are.
function ns.selfTest()
  if not ns.db then return 0, #order end
  if not win then build() end
  local shown, page, cur = win:IsShown(), ns.db.page, current
  local n = 0
  for _, key in ipairs(order) do if ns.try("self-check, page " .. key, showPage, key) then n = n + 1 end end
  ns.db.page, current = page, cur
  if shown and cur then showPage(cur) elseif not shown then win:Hide() end
  return n, #order
end
function ns.toggleWindow()
  if win and win:IsShown() then win:Hide() else ns.showWindow() end
end
function ns.refreshWindow()
  if win and win:IsShown() and current then showPage(current) end
end

-- ---------------------------------------------------------------- a short message in the middle of the screen
local toast
function ns.toast(title, line)
  if not toast then
    toast = CreateFrame("Frame", nil, UIParent)
    toast:SetSize(420, 54); toast:SetPoint("TOP", UIParent, "TOP", 0, -170); toast:SetFrameStrata("HIGH")
    U.skin(toast, 0.92, U.GOLD)
    U.grad(toast.bg, "HORIZONTAL", { 0.20, 0.14, 0.05 }, 0.95, { 0.04, 0.035, 0.03 }, 0.92)
    U.shadow(toast, 3)
    local accent = toast:CreateTexture(nil, "ARTWORK"); accent:SetWidth(3)
    accent:SetPoint("TOPLEFT", 1, -1); accent:SetPoint("BOTTOMLEFT", 1, 1); accent:SetColorTexture(1, 0.82, 0, 1)
    local ring
    toast.icon, ring = U.icon(toast, 36, "Interface\\Icons\\Ability_Hunter_BeastCall")
    ring:SetPoint("LEFT", 10, 0)
    U.popIn(toast, 0.2)
    toast.title = U.text(toast, 14, U.GOLD); toast.title:SetPoint("TOPLEFT", 56, -9)
    toast.line = U.text(toast, 12, U.TEXT); toast.line:SetPoint("TOPLEFT", 56, -29); toast.line:SetWidth(354)
    toast:Hide()
  end
  toast.icon:SetTexture("Interface\\Icons\\Ability_Hunter_BeastCall")
  toast.title:SetText(title or ""); toast.line:SetText(line or "")
  toast:SetAlpha(1); toast:Show()
  toast.until_ = GetTime() + 7
  toast:SetScript("OnUpdate", function(self)
    local left = self.until_ - GetTime()
    if left <= 0 then self:Hide(); self:SetScript("OnUpdate", nil) elseif left < 1 then self:SetAlpha(left) end
  end)
  ns.say(title .. (line and line ~= "" and (": " .. line) or ""))
end
function ns.toastIcon(tex) if toast and tex then toast.icon:SetTexture(tex) end end
end)
