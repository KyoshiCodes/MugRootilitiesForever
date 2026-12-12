local addon, F = ...
local frame = CreateFrame("Frame")
local queued
function F.say(s) print("|cff89dec9Fieldbook|r  "..s) end
local function request()
  if queued or not F.visible() then return end
  queued = true
  C_Timer.After(0.3,function() queued=nil; F.refresh() end)
end
local function recording(on)
  F.db.record = on
  for _,e in ipairs({"LOOT_READY","LOOT_OPENED","LOOT_CLOSED"}) do
    if on then frame:RegisterEvent(e) else frame:UnregisterEvent(e) end
  end
  F.loot("LOOT_CLOSED")
end
local function command(msg)
  if not F.db then return end
  local cmd, rest = msg:lower():match("^%s*(%S*)%s*(.-)%s*$")
  local key, amount = rest:match("^(%d+)%s*(%d*)$")
  local id = F.integer(key)
  local n = amount=="" and 1 or F.integer(amount)
  if cmd=="" then F.toggle(); return end
  if cmd=="goals" then F.open(); return end
  if cmd=="session" then F.resetSession(); F.open(); F.say("Net counts reset to current inventory."); return end
  if cmd=="history" then F.open("Sightings"); return end
  if cmd=="recipes" or (cmd=="find" and rest~="") then
    F.query = cmd=="find" and rest or nil
    F.open("Recipes"); return
  end
  if cmd=="add" and id and n then F.db.goals[id]=n; F.open(); return end
  if cmd=="remove" and id then F.db.goals[id]=nil; F.open(); return end
  if cmd=="recipe" and id and n then
    if not F.recipes[id] then F.say("Unknown recipe. Try /fieldbook find copper"); return end
    F.db.plan[id]=n
    F.say(F.recipes[id][1].." • "..n.." crafts")
    F.open(); return
  end
  if cmd=="unplan" and id then F.db.plan[id]=nil; F.open(); return end
  if cmd=="mark" and id then
    if F.observe(id,true) then F.open("Sightings") else F.say("Map position unavailable.") end
    return
  end
  if cmd=="way" and id then F.navigate(id); return end
  if cmd=="unpin" then F.clearPin(); return end
  if cmd=="forget" and id then F.db.book[id]=nil; F.refresh(); return end
  if cmd=="forget" and rest=="all confirm" then
    F.clearPin(); F.db.book={}; F.db.seq=0; F.refresh(); F.say("Sightings cleared."); return
  end
  if (cmd=="record" or cmd=="imports" or cmd=="quests") and (rest=="on" or rest=="off") then
    if cmd=="record" then recording(rest=="on") else F.db[cmd]=rest=="on" end
    F.say(cmd.." "..rest); F.refresh(); return
  end
  if cmd=="status" then
    local rows=F.collect()
    F.say(#rows.." goals • "..#F.history().." locations • recording "..(F.db.record and "on" or "off"))
    for _,warning in ipairs(F.warnings) do F.say(warning) end
    return
  end
  F.say("/fieldbook add ITEM COUNT • remove ITEM • find NAME • recipe SPELL CRAFTS • unplan SPELL")
  F.say("goals • recipes • history • mark ITEM • way ITEM • unpin • forget ITEM")
  F.say("record on/off • imports on/off • quests on/off • session • status")
end
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent",function(self,event,arg)
  if event=="ADDON_LOADED" then
    if arg~=addon then return end
    self:UnregisterEvent(event)
    FieldbookDB = FieldbookDB or {}
    F.db = FieldbookDB
    for _,k in ipairs({"goals","plan","book"}) do F.db[k]=F.db[k] or {} end
    F.db.seq = F.db.seq or 0
    F.db.imports = F.db.imports~=false
    F.db.quests = F.db.quests~=false
    recording(F.db.record==true)
    SLASH_FIELDBOOK1="/fieldbook"
    SlashCmdList.FIELDBOOK=command
    for _,e in ipairs({"BAG_UPDATE_DELAYED","QUEST_LOG_UPDATE","QUEST_WATCH_LIST_CHANGED",
        "PLAYER_EQUIPMENT_CHANGED","PLAYER_ENTERING_WORLD","AUCTION_HOUSE_CLOSED"}) do
      pcall(self.RegisterEvent,self,e)
    end
    if OneForAll_API and OneForAll_API.On then
      pcall(OneForAll_API.On,"WISHLIST_CHANGED",request)
    end
    return
  end
  if event=="LOOT_READY" or event=="LOOT_OPENED" or event=="LOOT_CLOSED" then
    F.loot(event)
  end
  request()
end)
