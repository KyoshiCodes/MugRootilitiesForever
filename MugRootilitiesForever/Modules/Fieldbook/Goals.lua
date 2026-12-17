-- MRF integration, modified 2026-12-12. See CREDITS.md and module notices.
local _, M = ...
M.file("goals", function(...)
local _, F = ...
local baseline = {}
function F.resetSession()
  baseline = {}
  F.collect()
end
local function safe(v)
  if issecretvalue and issecretvalue(v) then return nil end
  return v
end
F.safe = safe

function F.integer(value)
  local n = tonumber(safe(value))
  if n and n > 0 and n < 2147483648 and n == math.floor(n) then return n end
end

function F.name(id)
  local fn = C_Item and C_Item.GetItemInfo or GetItemInfo
  if fn then
    local ok, name = pcall(fn, id)
    if ok and safe(name) then return name end
  end
  return "Item #" .. id
end

local function watched(rows)
  local q = C_QuestLog or {}
  local count = q.GetNumQuestWatches or GetNumQuestWatches
  if not count then return end
  for i = 1, count() do
    local id, title, complete, detail
    if q.GetQuestIDForQuestWatchIndex and q.GetLogIndexForQuestID and q.GetInfo then
      id = safe(q.GetQuestIDForQuestWatchIndex(i))
      local index = id and q.GetLogIndexForQuestID(id)
      local info = index and q.GetInfo(index)
      if info then title, complete = safe(info.title), safe(info.isComplete) end
      if id and q.GetQuestObjectives then
        for _, o in ipairs(q.GetQuestObjectives(id) or {}) do
          if safe(o.finished) == false and safe(o.text) then detail = o.text; break end
        end
      end
    elseif GetQuestIndexForWatch and GetQuestLogTitle then
      local index = GetQuestIndexForWatch(i)
      if index then
        local t, _, _, _, _, done, _, quest = GetQuestLogTitle(index)
        title, complete, id = safe(t), safe(done), safe(quest)
        if GetNumQuestLeaderBoards and GetQuestLogLeaderBoard then
          for j = 1, GetNumQuestLeaderBoards(index) or 0 do
            local text, _, finished = GetQuestLogLeaderBoard(j,index)
            if not safe(finished) then detail = safe(text); break end
          end
        end
      end
    end
    if title then
      local done = complete == true or complete == 1
      rows[#rows+1] = {quest=id or 0, title=title, done=done,
        note=detail or "Watched quest", amount=done and "Ready" or "Quest"}
    end
  end
end

local function wish(add)
  local guid = safe(UnitGUID("player"))
  local c = OneForAllDB and OneForAllDB.chars and OneForAllDB.chars[guid]
  for id, yes in pairs(c and c.wish or {}) do
    if yes then add(id, 1, "Wishlist") end
  end
end

local function hunts(add)
  local tracker = GearQuest and GearQuest.Tracker
  if not (tracker and tracker.GetTrackedEntries) then return end
  for _, entry in ipairs(tracker:GetTrackedEntries()) do
    add(entry.itemId, 1, "Hunt • " .. tostring(entry.sourceType or "gear"))
  end
end

local function craft(add)
  local db = MastercraftDB
  if not db then return end
  if db.settings and db.settings.sharedGoals then
    F.warnings[#F.warnings+1] = "Mastercraft shared list skipped"
    return
  end
  local list = db.goals and db.goals[safe(UnitGUID("player"))]
  local totals = {}
  for _, g in ipairs(list or {}) do
    local id, n = F.integer(g.id), F.integer(g.want)
    if id and n then totals[id] = (totals[id] or 0) + n end
  end
  for id, n in pairs(totals) do add(id, n, "Mastercraft") end
end

-- Distinct recipes consume separate materials. Across trackers use the largest
-- target so that pinning the same shopping list twice doesn't double it.
local function materials(plan, add, source)
  local totals = {}
  for spell, times in pairs(plan) do
    local r = F.recipes[spell]
    if r then
      for j = 3, #r, 2 do
        local id = r[j]
        totals[id] = (totals[id] or 0) + times * r[j+1]
      end
    end
  end
  for id,n in pairs(totals) do add(id,n,source) end
end

local function shopping(add)
  local plan = {}
  for _, g in ipairs(OneForAllDB and OneForAllDB.craftList or {}) do
    local spell, n = F.integer(g.s), F.integer(g.n or 1)
    local r = F.recipes[spell]
    if r and n then plan[spell] = (plan[spell] or 0) + math.ceil(n / r[2]) end
  end
  materials(plan, add, "OneForAll")
end

local function prices(id, need)
  if M.marketPrice and need > 0 then
    local estimate = M.marketPrice(id)
    if estimate then return estimate * need end
  end
  local api = Auctionator and Auctionator.API and Auctionator.API.v1
  if api and api.GetAuctionPriceByItemID and need > 0 then
    local ok, price = pcall(api.GetAuctionPriceByItemID, "Fieldbook", id)
    if ok and safe(price) and type(price) == "number" and price > 0 then return price * need end
  end
end

function F.collect()
  local rows, items = {}, {}
  F.warnings = {}
  local function add(key, count, source)
    local id, n = F.integer(key), F.integer(count)
    if not id or not n then return end
    local row = items[id]
    if not row then
      row = {id=id, want=0, sources={}}
      items[id] = row
      rows[#rows+1] = row
    end
    row.want = math.max(row.want,n)
    row.sources[source] = true
  end
  for id,n in pairs(F.db.goals) do add(id,n,"Personal") end
  materials(F.db.plan, add, "Recipe")
  local function provider(label, fn, arg)
    if not pcall(fn,arg) then F.warnings[#F.warnings+1] = label .. " unavailable" end
  end
  if F.db.imports then
    provider("Wishlist",wish,add)
    provider("GearQuest",hunts,add)
    provider("Mastercraft",craft,add)
    provider("Craft list",shopping,add)
  end
  local count = C_Item and C_Item.GetItemCount or GetItemCount
  for _, r in ipairs(rows) do
    r.title = F.name(r.id)
    local ok, have = pcall(count, r.id, false)
    if ok and type(safe(have)) == "number" then
      r.have, r.done = have, have >= r.want
      baseline[r.id] = baseline[r.id] or have
      r.delta = have - baseline[r.id]
      r.cost = prices(r.id, r.want - have)
    end
    local names = {}
    for name in pairs(r.sources) do names[#names+1] = name end
    table.sort(names)
    r.note = table.concat(names," + ")
    if r.delta and r.delta ~= 0 then r.note = ("%+d net  •  "):format(r.delta)..r.note end
    r.amount = (r.have or "?") .. " / " .. r.want
  end
  if F.db.quests then provider("Quest log",watched,rows) end
  table.sort(rows,function(a,b)
    if (not not a.done) ~= (not not b.done) then return not a.done end
    if a.title ~= b.title then return a.title < b.title end
    return (a.id or -a.quest) < (b.id or -b.quest)
  end)
  return rows
end
end)
