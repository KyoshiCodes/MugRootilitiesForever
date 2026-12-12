-- MRF integration, modified 2026-12-12. See CREDITS.md and module notices.
local _, M = ...
M.file("journal", function(...)
local _, F = ...
local current, seen
local limit = 200

local function position()
  if not C_Map then return end
  local m = F.integer(C_Map.GetBestMapForUnit("player"))
  local p = m and C_Map.GetPlayerMapPosition(m,"player")
  if not p then return end
  local x,y = p:GetXY()
  if not (F.safe(x) and F.safe(y)) or x < 0 or y < 0 or x > 1 or y > 1 or (x == 0 and y == 0) then return end
  return m, math.floor(x*1000+0.5), math.floor(y*1000+0.5)
end

-- One last observation per item, plus cumulative sightings, capped by recency.
function F.observe(id, manual)
  local ok, map, x, y = pcall(position)
  if not ok or not map then return false end
  local book = F.db.book
  local old = book[id]
  if not old then
    local n, oldest = 0, nil
    for k,v in pairs(book) do
      n = n+1
      if not oldest or v.seq < book[oldest].seq then oldest = k end
    end
    if n >= limit then book[oldest] = nil end
  end
  F.db.seq = F.db.seq + 1
  book[id] = {seq=F.db.seq, map=map, x=x, y=y, manual=manual,
              count=(old and old.count or 0) + (manual and 0 or 1)}
  return true
end

function F.loot(event)
  if event == "LOOT_CLOSED" then seen = nil; return end
  if not F.db.record then return end
  seen = seen or {}
  for i = 1, GetNumLootItems() do
    local link = F.safe(GetLootSlotLink(i))
    local id = link and F.integer(link:match("item:(%d+)"))
    if id and not seen[id] and F.observe(id,false) then seen[id] = true end
  end
end

function F.location(v)
  local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(v.map)
  return ("%s  %.1f, %.1f"):format(info and info.name or ("Map "..v.map),v.x/10,v.y/10)
end

function F.history()
  local rows = {}
  for id,v in pairs(F.db.book) do
    rows[#rows+1] = {id=id, title=F.name(id), note=F.location(v), seq=v.seq,
        amount=v.manual and "Marked" or v.count .. " seen"}
  end
  table.sort(rows,function(a,b) return a.seq > b.seq end)
  return rows
end

function F.clearPin()
  if M.cancelRoute then M.cancelRoute() end
  if current and TomTom and TomTom.RemoveWaypoint then
    pcall(TomTom.RemoveWaypoint,TomTom,current)
  end
  current = nil
end

function F.navigate(id)
  local v = F.db.book[id]
  if not v then F.say("No sighting yet. Use /fieldbook mark "..id.." at a useful spot."); return end
  F.say(F.name(id).." • "..F.location(v))
  F.clearPin()
  if M.route and M.route(v.map,v.x/1000,v.y/1000,F.name(id)) then return end
  if not (TomTom and TomTom.AddWaypoint) then return end
  local ok, pin = pcall(TomTom.AddWaypoint,TomTom,v.map,v.x/1000,v.y/1000,
    {title="Fieldbook • "..F.name(id),from="Fieldbook",persistent=false,crazy=true})
  if ok then current = pin end
end
end)
