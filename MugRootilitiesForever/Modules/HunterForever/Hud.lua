-- MRF integration, modified 2026-12-12. See CREDITS.md and module notices.
local _, M = ...
M.file("hunter", function(...)
-- Hunter Forever: the pieces we put on your screen (the Feed button, the reminders) and the code that lets you
-- drag them: /hf move shows a yellow box on each one, drag it, /hf move again locks them.
-- Copyright (C) 2026 Memarised. GPL-3.0, see LICENSE.txt.
local _, ns = ...
local L = ns.L
local U = ns.ui

-- piece = { key = name of its saved point, label, w, h, place = function() puts the real frame on its point,
--           refresh = function() (optional, re-draws after lock / unlock),
--           point = function() (optional: where it is now, instead of its saved point), reset = function() (optional) }
local H = { pieces = {} }
ns.hud = H

function H.add(piece) H.pieces[#H.pieces + 1] = piece; return piece end
function H.point(key)
  local p = ns.db[key] or ns.defaults[key]
  return p[1], UIParent, p[2], p[3], p[4]
end
-- where a piece is now: its own answer when it has one (the threat number follows the target frame until moved)
local function where(p) if p.point then return p.point() end return H.point(p.key) end
-- true while the pieces show sample content: unlocked for dragging, or the 8 second preview
function H.demo() return H.unlocked or (H.previewUntil and GetTime() < H.previewUntil) or false end

local function mover(piece)
  if piece.mover then return piece.mover end
  local m = CreateFrame("Frame", nil, UIParent)
  m:SetFrameStrata("DIALOG"); m:SetSize(piece.w, piece.h)
  m:SetMovable(true); m:EnableMouse(true); m:SetClampedToScreen(true); m:RegisterForDrag("LeftButton")
  local bg = m:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(1, 0.82, 0, 0.35)
  local t = U.text(m, 11, { 1, 1, 1 }, "OUTLINE"); t:SetPoint("BOTTOM", m, "TOP", 0, 3); t:SetText(L("%s: drag me", L(piece.label)))
  m:SetScript("OnDragStart", function(self) self.dragging = true; self:StartMoving() end)
  m:SetScript("OnDragStop", function() H.drop(piece) end)
  m:Hide()
  piece.mover = m
  return m
end
-- the box was let go: remember where, and put the real piece there
function H.drop(piece)
  local m = piece.mover
  if not (m and m:IsShown()) then return end
  m:StopMovingOrSizing()
  m.dragging = nil
  local a, _, b, x, y = m:GetPoint()
  if ns.str(a) and ns.num(x) and ns.num(y) then ns.db[piece.key] = { a, ns.str(b) or a, x, y } end
  pcall(piece.place)
end
function H.unlock(on)
  on = on and true or false
  if on and InCombatLockdown and InCombatLockdown() then ns.say(L("not in a fight: move the pieces after it.")); return end
  if on == (H.unlocked or false) then return end
  H.unlocked = on
  for _, p in ipairs(H.pieces) do
    local m = mover(p)
    if on then
      m:ClearAllPoints(); m:SetPoint(where(p)); m:Show()
    else
      -- only a box still in your hand is saved here: one you let go was saved then, and an untouched piece
      -- keeps its place (the threat number keeps following the target frame)
      if m.dragging then H.drop(p) end
      m:Hide()
    end
    pcall(p.place)
    if p.refresh then pcall(p.refresh) end
  end
  ns.say(on and L("pieces unlocked: drag the yellow boxes, then type %s again to lock them.", "/hf move") or L("pieces locked."))
end
function H.reset()
  for _, p in ipairs(H.pieces) do
    if p.reset then p.reset() else
      local d = ns.defaults[p.key]
      ns.db[p.key] = { d[1], d[2], d[3], d[4] }
    end
    pcall(p.place)
    if p.mover and p.mover:IsShown() then p.mover:ClearAllPoints(); p.mover:SetPoint(where(p)) end
  end
  ns.say(L("pieces are back where they started."))
end
-- show every piece with sample content for a few seconds
function H.preview()
  H.previewUntil = GetTime() + 8
  for _, p in ipairs(H.pieces) do if p.refresh then pcall(p.refresh) end end
  ns.say(L("preview for 8 seconds: every piece with sample content. %s lets you drag them.", "/hf move"))
  if C_Timer and C_Timer.After then
    C_Timer.After(8.2, function() for _, p in ipairs(H.pieces) do if p.refresh then pcall(p.refresh) end end end)
  end
end
-- a fight starts: lock, while the game still lets us touch every piece
ns.on("PLAYER_REGEN_DISABLED", function() if H.unlocked then H.unlock(false) end end)
end)
