from test_mrf import boot
l=boot("""
time=50
function GetTime() return time end
function GetServerTime() return 1800000000 end
function GetRealZoneText() return "Durotar" end
function GetZoneText() return "Durotar" end
function GetNumTalentTabs() return 3 end
function GetNumTalents() return 2 end
function GetTalentTabInfo() return "Tree" end
function GetTalentInfo(t,i) return "Talent "..i,123,1,1,1,5 end
function GetUnspentTalentPoints() return 2 end
function UnitXP() return xp end
function UnitXPMax() return 1000 end
function GetMoney() return money end
function GetPVPLifetimeStats() return hk end
function UnitIsPlayer(u) return enemy and u=="target" end
function UnitCanAttack(_,u) return enemy and u=="target" end
function UnitIsUnit(u,t) return enemy and u=="targettarget" end
function UnitName(u) return enemy and "Rival" or "Boar" end
local mob="Creature-0-1-2-3-400-111"
function UnitGUID(u)
 if u=="player" then return "Player-1" end
 if u=="target" then return enemy and "Player-2" or mob end
end
function GetNumLootItems() return 1 end
function GetLootSlotLink() return "|Hitem:100|h[Drop]|h" end
function GetLootSourceInfo() return mob,3 end
xp,money,hk=200,12345,20
RAID_CLASS_COLORS={HUNTER={r=.6,g=.9,b=.3}}
C_Map={GetBestMapForUnit=function() return 1411 end,GetPlayerMapPosition=function() return {GetXY=function() return .508,.135 end} end}
ticks={}
C_Timer.NewTicker=function(_,fn) ticks[#ticks+1]=fn; return {Cancel=function() end} end
""")
l.execute("""
fire("PLAYER_LOGIN")
for _,k in ipairs({"plan","meter","transit","pvp"}) do assert(M.active[k],k..table.concat(logs,"/")) end
local function find(s)
 for i=#frames,1,-1 do
  local b=frames[i]
  if rawget(b,"text") and b.text:find(s,1,true) and b:IsVisible() then return b end
 end
 error("Not found: "..s)
end
local function click(s,mouse)
 local b=find(s)
 if not b.scripts.OnClick then b=b.parent end
 assert(b.enabled~=false,s)
 b.scripts.OnClick(b,mouse or "LeftButton")
end
local cmd=SlashCmdList.MUGROOTILITIESFOREVER
cmd("plan")
click("Talents");click("Talent 1")
assert(MRFCharacter.plans.Solo["1-1-Talent 1"]==2)
click("Talent 1","RightButton");assert(MRFCharacter.plans.Solo["1-1-Talent 1"]==1)
click("Equipment");click("Pet care");find("No active pet")
MRFPanelPlanner:Hide()
cmd("transit");find("Undercity")
assert(M.depart("1411:Undercity",55).wait==0)
for k in pairs(M.times.at) do
 local d=M.depart(k,1800000000)
 assert(d and d.leave>=d.wait and d.wait>=0)
end
click("Nearby off")
MRFPanelTransit:Hide()
cmd("meter");click("Start")
local function meter(ev,a,b)
 for _,f in ipairs(frames) do if f.events[ev] and f.events.PARTY_KILL and f.events.CHAT_MSG_LOOT then f.scripts.OnEvent(f,ev,a,b) end end
end
meter("PARTY_KILL","Player-1",UnitGUID("target"));meter("PARTY_KILL","Player-1",UnitGUID("target"))
meter("LOOT_OPENED")
meter("CHAT_MSG_LOOT","Someone receives loot: |Hitem:100|h[Drop]|hx5.")
meter("CHAT_MSG_LOOT","You receive loot: |Hitem:100|h[Drop]|hx3.")
meter("CHAT_MSG_COMBAT_FACTION_CHANGE","Reputation with Org increased by 20.")
time,xp,money=110,450,22345
meter("PLAYER_MONEY")
money=21345;meter("PLAYER_MONEY")
click("Pause")
local s=MRFCharacter.meter.pending
assert(s.count==3 and s.rep==20 and s.net==9000 and s.income==10000 and s.kills==1 and s.xp==250)
assert(s.mobs["400@Durotar"].drops[100]==3)
time,xp,money=210,600,32345
click("Resume");time=270;click("Save run")
assert(s.elapsed==120 and s.xp==250 and s.net==9000)
click("Durotar","RightButton");click("Durotar");find("Reference")
click("Enemies");click("Boar");find("Confirmed receipt")
click("Target");find("Observed across")
MRFPanelMeter:Hide()
enemy=true
cmd("pvp");click("Alerts off")
local function pvp(ev,a,b)
 for _,f in ipairs(frames) do if f.events[ev] and f.events.PLAYER_PVP_KILLS_CHANGED then f.scripts.OnEvent(f,ev,a,b) end end
end
pvp("PLAYER_REGEN_DISABLED")
pvp("PARTY_KILL","Player-1","Player-2");hk=21;pvp("PLAYER_PVP_KILLS_CHANGED")
time=280;pvp("PLAYER_DEAD")
local w=MRFCharacter.pvp.world
assert(w.hk==1 and w.blows==1 and w.deaths==1 and w.seconds==10)
click("Nemeses");click("Rival");assert(MRFCharacter.pvp.rivals["Player-2"].star)
click("Cooldowns");click("Debuffs");click("Buffs")
for _,fn in ipairs(ticks) do fn() end
assert(MRFPvPWarning.shown and MRFTransitStrip.shown)
""")
off=boot("MRFCharacter={enabled={class=false,pvp=false,meter=false,transit=false}}")
off.execute('assert(not M.active.plan and not M.times and not MRFRunMeter and not MRFPvPWarning)')
print('MRF 0.5.0 planner, departures, meter receipts, pause/resume, comparison, enemy history, PvP and disabled paths passed.')

from test_mrf import render, sid
code=render(sid,dict(id=sid,presence_count=6,channels=[dict(id=sid,name='Guild "room" |T123')],members=[dict(username="private",channel_id=sid)]))
assert "private" not in code
l.compile(code)("MRF", l.globals().M)
l.execute('assert(M.snapshot.channels[1].online==1 and not M.snapshot.channels[1].name:find("|",1,true))')
print("Offline widget channel encoding and member redaction passed.")

# 0.5.1: simulate a Forever client without GetNumTalentTabs.
from test_mrf import folder
import struct
header=(folder/'Media'/'MRF.tga').read_bytes()
assert header[2]==2 and struct.unpack_from('<HHB',header,12)==(256,256,24)
assert len(header)>=18+256*256*3
tal=boot()
tal.execute("""
fire("PLAYER_LOGIN")
local function find(s)
  for _,b in ipairs(frames) do if rawget(b,"text")==s and b.kind=="Button" and b:IsVisible() then return b end end
  for _,b in ipairs(frames) do
    if rawget(b,"text") and b.text:find(s,1,true) and b:IsVisible() then return b end
  end
  error("Missing "..s)
end
local function click(s)
  local b=find(s)
  if not b.scripts.OnClick then b=b.parent end
  b.scripts.OnClick(b,"LeftButton")
end
local cmd=SlashCmdList.MUGROOTILITIESFOREVER
cmd("talents")
find("Catalog only")
find("Deadly Aspects   ? / 5")
local rank=2
C_ClassTalents={GetActiveConfigID=function() return 51 end}
C_Traits={
 GetConfigInfo=function(c) assert(c==51);return {treeIDs={23}} end,
 GetTreeNodes=function(tree) return {1,2,3} end,
 GetNodeInfo=function(c,n)
  if n==3 then return {entryIDs={33},ranksPurchased=0} end
  return {activeEntry={entryID=11},currentRank=n==1 and rank or 0,maxRanks=5}
 end,
 GetEntryInfo=function(c,e) return {definitionID=e+1} end,
 GetDefinitionInfo=function(d) return {spellID=d==12 and 19552 or 19583} end
}
C_Spell={GetSpellName=function(id) if id==19552 then return "Translated" end end}
click("Refresh")
find("Translated   2 / 5")
find("Endurance Training   0 / 5")
local d=M.scanTalents()
assert(d.spent[1]==2 and d.providers.traits==2 and d.live==2)
click("Translated   2 / 5")
assert(MRFCharacter.plans.Solo["1-1-Deadly Aspects"]==3)
C_Timer.After=function(_,fn) fn() end
rank=4; fire("TRAIT_CONFIG_UPDATED")
find("Translated   4 / 5")
C_ClassTalents=nil
C_SpecializationInfo={GetTalentInfo=function(q)
 if q.specializationIndex==1 and q.talentIndex==1 then
  return {name="Improved Aspect of the Hawk",rank=1,maxRank=5,icon=123}
 end
end}
click("Refresh")
find("Improved Aspect of the Hawk   1 / 5")
assert(M.scanTalents().providers.spec==1)
click("Beast Mastery");click("Marksmanship");click("Survival")
find("Planned")
find("Improved Aspect of the Hawk   1 / 5")
cmd("talentcheck")
assert(logs[#logs-1]:find("spec 1"))
""")
for cls in ['HUNTER','MAGE','DRUID','PALADIN','WARLOCK','WARRIOR','SHAMAN','PRIEST','ROGUE']:
    case=boot('class="'+cls+'"')
    case.execute("""
    local data=M.scanTalents()
    assert(#data.rows==#M.talentRef.talents and #data.rows>30)
    assert(data.live==0 and data.free==nil)
    M.planOpen(2)
    local places={}
    for _,t in ipairs(data.rows) do
      assert(t.col>=1 and t.col<=4 and t.tier>=1 and t.tier<=7)
      local k=t.tab*100+t.tier*10+t.col
      assert(not places[k],t.name)
      places[k]=true
    end
    for tab=1,3 do M.showTree(tab,1) end
    """)
print('0.5.1 logo, 9 class catalogs, refresh, duplicate nodes, trait IDs, aliases, live events and target persistence passed.')

# 0.6.0: exercise actual button handlers and provider boundaries.
major=boot("""
function GetTime() return tick or 20 end
function GetServerTime() return 123456+(tick or 20) end
function GetBattlefieldInstanceRunTime() return GetTime()*1000 end
function GetBattlefieldWinner() return winner end
function IsInInstance() return true,"pvp" end
function UnitFullName(u) return u=="player" and "Hero" or "Foe","Realm" end
function UnitGUID(u) return u=="player" and "Player-1" or "Player-2" end
function UnitIsPlayer() return true end
function UnitCanAttack(_,u) return u=="target" end
function GetNumBattlefieldScores() return 2 end
function GetBattlefieldScore(i)
 if i==1 then return "Hero-Elsewhere",100,200,3,0,1 end
 return "Hero-Realm",3,12,2,90,0,nil,nil,nil,nil,5010,75
end
function GetInventoryItemLink(_,i) return ({[11]="item:11",[12]="item:12"})[i] end
C_Container.GetContainerNumSlots=function(bag) return bag==0 and 2 or 0 end
C_Container.GetContainerItemLink=function(bag,s) return "item:"..(20+s) end
C_Item.GetItemInfo=function(link)
 if not link then return end
 return "Ring "..link,link,2,30,link=="item:22" and 60 or 1,nil,nil,nil,"INVTYPE_FINGER",123,50
end
C_Item.GetItemStats=function(link)
 return {ITEM_MOD_AGILITY_SHORT=({["item:11"]=8,["item:12"]=3,["item:21"]=5})[link],ITEM_MOD_STAMINA_SHORT=link=="item:12" and 4 or 0}
end
C_Timer.NewTicker=function(_,fn) timer=fn; return {Cancel=function() cancelled=true end} end
function InCombatLockdown() return locked end
LibQuestieDB={Item={GetAllIds=function() return {101,102,103} end,npcDrops=function(i) return i==103 and {8} or {7} end}}
""")
major.execute("""
fire("PLAYER_LOGIN")
local cmd=SlashCmdList.MUGROOTILITIESFOREVER
local function match(s)
 for _,f in ipairs(frames) do
  if f:IsVisible() and rawget(f,"text") and f.text:find(s,1,true) then return f end
 end
 error("Missing "..s)
end
local function click(s)
 for _,f in ipairs(frames) do
  if f:IsVisible() and f.kind=="Button" and f.text==s then f.scripts.OnClick(f); return end
 end
 error("Missing button "..s)
end
cmd("tree")
local function press()
 for _,f in ipairs(frames) do
  if f.parent==MRFPanelTree and f.kind=="Button" and f:IsVisible() and f.x==124 and f.y==-123 then f.scripts.OnClick(f,"LeftButton");return end
 end
 error("Missing tree node")
end
press()
assert(MRFCharacter.plans.Solo["1-1-Deadly Aspects"]==1)
click("Undo");assert(not MRFCharacter.plans.Solo["1-1-Deadly Aspects"])
press();click("List view");match("Target 1")
MRFPanelPlanner:Hide()
cmd("meter");click("Start")
for _,b in ipairs(frames) do
 if b.parent==MRFPanelMeter and b.kind=="EditBox" then b:SetText("Boars |1"); b.scripts.OnEnterPressed() end
end
assert(MRFCharacter.meter.pending.title=="Boars 1")
click("Save run");MRFPanelMeter:Hide()
cmd("gear");match("Ring item:21");match("Ring item:12")
click("PvP");match("No scored improvements")
MRFPanelGear:Hide()
M.dropOpen(7,"Boar");click("Build index")
locked=true;timer();assert(not cancelled)
locked=false;timer();assert(cancelled)
local r=match("Ring 101")
r.parent.scripts.OnClick(r.parent)
assert(M.goals.db.goals[101]==1 and not M.goals.db.goals[103])
click("Free index");match("No matching records")
MRFPanelDrops:Hide()
cmd("pvp")
local function ev(name,a,b)
 for _,f in ipairs(frames) do if f.events.PARTY_KILL and f.events.UPDATE_BATTLEFIELD_SCORE then f.scripts.OnEvent(f,name,a,b) end end
end
ev("PLAYER_REGEN_DISABLED");tick=30;ev("PARTY_KILL","Player-1","Player-2");ev("PLAYER_REGEN_ENABLED")
local d=MRFCharacter.pvp
assert(#d.history==1 and d.history[1].blows==1 and d.history[1].duration==10)
ev("UPDATE_BATTLEFIELD_SCORE");assert(#d.matches==0)
winner=0;ev("UPDATE_BATTLEFIELD_SCORE");tick=75;ev("UPDATE_BATTLEFIELD_SCORE")
assert(#d.matches==1 and d.matches[1].won and d.matches[1].healing==75)
click("Matches");match("5010 damage")
click("Fights");match("Combat ended")
""")
print("0.6.0 tree and undo, weaker ring, priority, optional index, Fieldbook, fight timeline and match verification passed.")
# 0.7.0 integration checks
ui7 = """
local cmd=SlashCmdList.MUGROOTILITIESFOREVER
local function tap(label,mouse)
 for i=#frames,1,-1 do
  local b=frames[i]
  if b:IsVisible() and type(rawget(b,"text"))=="string" and ((label~="PvP" and label~="Layers" and label~="Planned") or b.text==label) and b.text:find(label,1,true) then
    if not b.scripts.OnClick then b=b.parent end
    if b.scripts and b.scripts.OnClick then b.scripts.OnClick(b,mouse or "LeftButton");return end
  end
 end
 error("Missing control "..label)
end
"""
for token in ("HUNTER","WARLOCK","PALADIN"):
    guide=boot('class="'+token+'"')
    guide.execute(ui7+"""
    local d=M.scanTalents()
    local steps,plan=M.levelSteps(d)
    assert(steps,tostring(plan)); assert(#steps==51,#steps)
    local ranks=M.targetRanks(d,{})
    for i,s in ipairs(steps) do
      local t=s.talent
      assert(not M.requirements(d,ranks,t),t.name)
      assert(s.rank==ranks[t.reference]+1 and s.rank<=t.max)
      ranks[t.reference]=s.rank
    end
    cmd("home");tap("All tools");tap("|t Leveling builds","RightButton")
    assert(MRFCharacter.favorites.builds)
    tap("Favorites");tap("* |rLeveling builds")
    assert(MRFPanelBuilds:IsShown())
    tap("Level 40");tap("Overview");tap("Copy all 51")
    assert(not next(MRFCharacter.plans.Guide))
    tap("Confirm replacement")
    local _,_,total=M.targetRanks(d,MRFCharacter.plans.Guide)
    assert(total==51 and not next(MRFCharacter.plans.Solo) and MRFPanelTree:IsShown())
    """)
l.execute(ui7+"""
local d=MRFCharacter
local rival=d.pvp.rivals["Player-2"]
assert(rival.recent[1].blows==1 and rival.recent[1].ending=="Died")
tap("Nemeses");tap("Rival","RightButton")
for _,b in ipairs(frames) do
 if b.kind=="EditBox" and b.parent==MRFPanelRival then b:SetText("  Test|note "); b.scripts.OnEnterPressed(b) end
end
assert(rival.note=="Testnote")
tap("Encounters");tap("Zones");MRFPanelRival:Hide()
cmd("alerts");tap("PvP");tap("Visible opponents");tap("Nemesis priority")
assert(d.hudAlerts.pressure==2 and not MRFPvPWarning.shown)
tap("Supplies");tap("Supply strip")
d.hudAlerts.ammo=800
for _,fn in ipairs(ticks) do fn() end
assert(MRFSupplyWarning.shown)
MRFSupplyWarning.scripts.OnMouseUp(nil,"RightButton")
assert(not MRFSupplyWarning.shown)
MRFPanelAlerts:Hide()
d.fieldbook.goals[100]=5
local a=M.farms(1)[1]
assert(a.value==2 and a.rate==60 and a.stops[1].r.x==.508)
assert(M.farms(2)[1].rate==7500 and M.farms(3)[1].rate==27)
M.route=function(map,x,y) assert(map==1411 and x==.508 and y==.135); routed=true;return true end
cmd("routes");tap("Durotar");tap("Boar");assert(routed)
d.fieldbook.goals[100]=3
assert(#M.farms(1)==0)
local mob=a.stops[1].r
mob.map,mob.x,mob.y,mob.at=nil,nil,nil,nil
assert(#M.farms(4)==1)
routed=false;tap("XP");tap("Durotar");tap("Boar");assert(not routed)
local function fightEvent(e)
 for _,f in ipairs(frames) do if f.events.PLAYER_PVP_KILLS_CHANGED then f.scripts.OnEvent(f,e) end end
end
for i=1,14 do
 fightEvent("PLAYER_REGEN_DISABLED");M.refreshPvP();M.refreshPvP();fightEvent("PLAYER_REGEN_ENABLED")
end
assert(#rival.recent==12 and rival.focus==14 and rival.recent[1].focus)
assert(rival.blows==1 and rival.recent[1].blows==0)
""")
off.execute(ui7+"""cmd("home");tap("All tools");cmd("alerts");tap("PvP")""")
minimal=boot('class="MAGE"; MRFCharacter={enabled={home=false,alerts=false}}')
minimal.execute(ui7+"""assert(not M.active.home and not MRFSupplyWarning);cmd("builds");assert(MRFPanelBuilds:IsShown())""")
print("0.7.0 passed 153 leveling steps, plan isolation, favorites, profiles, HUD, goal caps and routing.")
# 0.8.0. Verify every rank independently against the loaded class catalog.
paths=0
for token in "WARRIOR MAGE PRIEST HUNTER DRUID PALADIN SHAMAN WARLOCK ROGUE".split():
    player=boot('class="'+token+'"')
    paths+=player.eval('#M.paths')
    player.execute(ui7+"""
    local data=M.scanTalents()
    assert(#M.paths>=2)
    for i,p in ipairs(M.paths) do
      local steps,plan=M.levelSteps(data,p)
      assert(steps,tostring(plan)); assert(#steps==51)
      local ranks=M.targetRanks(data,{})
      for lvl,s in ipairs(steps) do
        local t=s.talent
        assert(not M.requirements(data,ranks,t),t.name)
        assert(s.rank==ranks[t.reference]+1 and s.rank<=t.max)
        ranks[t.reference]=s.rank
      end
      assert(steps[31].talent.tier==7)
    end
    cmd("builds");tap("Solo   >");assert(M.levelPath==M.paths[2])
    tap("Copy all 51");tap("Confirm replacement");assert(MRFCharacter.guideIndex==2)
    if class=="DRUID" then
      data.spent={3,25,10}
      assert(M.talentPriority(data)=="Agility")
      data.spent={25,25,10}
      assert(M.talentPriority(data)=="Intellect")
    end
    """)
assert paths==19
exp=boot("""
function GetTrainerServiceInfo(i)
 if i==1 then return "Mend Pet","Rank 3","available" end
 return "Multi-Shot","unavailable","class",42,"Rank 4"
end
function GetNumTrainerServices() return 2 end
function GetTrainerServiceCost() return 1200 end
function GetInventoryItemLink(_,slot) if slot==9 then return "item:101:0:0" end end
GearQuest={Tracker={GetTrackedEntries=function() return {{name="Test",itemId=321,sourceType="quest",instructions="Return to town"}} end}}
""")
exp.execute(ui7+"""
local function visible(s)
 for _,f in ipairs(frames) do if f:IsVisible() and type(rawget(f,"text"))=="string" and f.text:find(s,1,true) then return true end end
end
cmd("training");assert(visible("1200") and visible("Mend Pet") and visible("Level 42"))
MRFPanelBuilds:Hide()
cmd("home");tap("Layout")
local db=MRFCharacter
tap("2.  Class Planner");assert(db.layouts[1].order[1]=="plan")
tap("1.  Class Planner","RightButton");assert(db.layouts[1].hidden.plan)
tap("Leveling   >");assert(db.layout==2 and not db.layouts[2].hidden.plan)
tap("PvP   >");tap("Farming   >");assert(db.layouts[1].hidden.plan)
tap("Reset layout");assert(not db.layouts[1].hidden.plan)
MRFPanelHome:Hide()
cmd("gear");tap("Enchants");assert(visible("No enchant"))
tap("Auto off");assert(db.gearAuto);tap("Sources");assert(visible("Return to town"))
tap("Enchants");tap("Enchant Bracer");assert(M.goals.query:find("enchant bracer",1,true))
""")
major.execute(ui7+"""
MRFPanelPvP:Hide()
local d=MRFCharacter.pvp
local stats=M.matchStats({{damage=2,won=true},{won=false},{damage=0,won=true}})
assert(stats.damage.n==2 and stats.damage.sum==2 and stats.games==3 and stats.wins==2)
local function cast(cast,id)
 for _,f in ipairs(frames) do
  if f.events.UNIT_SPELLCAST_SUCCEEDED and f.events.PLAYER_ENTERING_WORLD then
    f.scripts.OnEvent(f,"UNIT_SPELLCAST_SUCCEEDED","target",cast,id)
  end
 end
end
local played=0
function PlaySound() played=played+1 end
function GetSpellBaseCooldown(i) return 65000 end
d.alerts=true
cmd("scout");tap("Audio");tap("Long cooldown")
cast("A",101);cast("A",101);cast("B",102);assert(played==1)
tick=tick+15;cast("A",101);assert(played==1)
cast("C",102);assert(played==2)
d.alerts=false;tick=tick+35;cast("D",101);assert(played==2)
tap("Enemy casts");tap("Performance");tap("Battlefields")
""")
l.execute(ui7+"""
local run=MRFCharacter.meter.saved[1]
local mob=run.mobs["400@Durotar"]
mob.map,mob.x,mob.y=1411,.508,.135
MRFCharacter.fieldbook.goals[100]=9
assert(M.farms(1)[1].details[1]:find("4.0 min",1,true))
assert(#M.farms(5)==0)
Auctionator={API={v1={GetAuctionPriceByItemID=function(_,id) if id==100 then return 5000 end end}}}
local a=M.farms(5)[1];assert(a.value==1.5 and a.rate==45)
local stops={{r=mob},{r={map=1411,x=.01,y=.03}},{r={map=2,x=.02,y=.02}}}
local order=M.nearestStops(stops,1411,.02,.02)
assert(order[1]==stops[2] and order[2]==stops[1] and order[3]==stops[3])
GameTooltip.Hide=function() end
local canvas=CreateFrame("Frame")
function canvas:GetSize() return 1000,800 end
function canvas:GetEffectiveScale() return 2 end
WorldMapFrame=CreateFrame("Frame")
function WorldMapFrame:GetCanvas() return canvas end
function WorldMapFrame:SetMapID(m) self.map=m end
function WorldMapFrame:GetMapID() return self.map end
function WorldMapFrame:GetEffectiveScale() return 1 end
function ShowUIPanel(f) f:Show() end
assert(M.farmMap(a.stops))
for _,b in ipairs(frames) do
 if b.parent==canvas and b.kind=="Button" then
  b.scripts.OnClick(b,"LeftButton");b.scripts.OnClick(b,"RightButton")
  assert(not b.shown);pinTest=true
 end
end
assert(pinTest)
""")
print("0.8.0 passed 969 ranks, 19 paths, training, layouts, gear, alerts, match analytics, ETA, prices and map pins.")
# 0.9.0 editor, new receipts, snapshots and combat reports
hud=boot("""
MRFCharacter={enabled={coords=true}}
function InCombatLockdown() return combat end
function UIParent:GetCenter() return 800,450 end
function UIParent:GetEffectiveScale() return 1 end
""")
hud.execute(ui7+"""
fire("PLAYER_LOGIN")
local db=MRFCharacter
assert(M.active.editor and db.widgets.ammo and db.widgets.coords)
cmd("editor");tap("Size");tap("Field Dock")
assert(db.widgets.dock.size==110)
tap("Visibility");tap("Field Dock")
combat=true;fire("PLAYER_REGEN_DISABLED");assert(not MRFFieldDock.shown)
combat=false;fire("PLAYER_REGEN_ENABLED");assert(MRFFieldDock.shown)
tap("Fold / reset");tap("Field Dock","RightButton");assert(db.widgets.dock.size==100 and db.widgets.dock.mode==1)
tap("Session meter");assert(db.meter.fold)
tap("Move");tap("Supplies")
function MRFWidgetMover:GetCenter() return 900,600 end
function MRFWidgetMover:GetEffectiveScale() return 1 end
MRFWidgetMover.scripts.OnDragStop()
assert(db.hudAlerts.x==100 and db.hudAlerts.y==150)
tap("Supplies");MRFWidgetMover.scripts.OnClick()
assert(db.hudAlerts.x==100 and MRFPanelEditor.shown)
""")
l.execute(ui7+"""
local cells=M.hotspots()
assert(#cells==1 and cells[1].r.heat==3)
local run=MRFCharacter.meter.saved[1]
M.receiptCell(run,1411,.51,.14,4,"Durotar");M.receiptCell(run,1411,.90,.7,2,"Durotar")
cells=M.hotspots();assert(#cells==2 and cells[1].r.heat==7 and cells[2].r.peak==7)
cmd("economy");tap("Capture prices");tap("Returns");tap("Heatmap");tap("World map")
assert(not MRFPanelEconomy.shown)
for i=1,22 do assert(M.capturePrices()) end
assert(#MRFCharacter.meter.quotes==20 and MRFCharacter.meter.quotes[1].values[100]==5000)
Auctionator=nil
assert(not M.capturePrices() and #MRFCharacter.meter.quotes==20)
""")
major.execute(ui7+"""
MRFPanelScout:Hide()
local function emit(ev,a,b,c)
 for _,f in ipairs(frames) do
  if f.events[ev] and (f.events.PLAYER_PVP_KILLS_CHANGED or f.events.LOSS_OF_CONTROL_ADDED) then f.scripts.OnEvent(f,ev,a,b,c) end
 end
end
local p=MRFCharacter.pvp
p.alerts=true
C_LossOfControl={GetActiveLossOfControlDataCount=function() return 1 end,
 GetActiveLossOfControlData=function() return {locType="STUN",startTime=10,timeRemaining=2} end}
function GetSpellInfo(id) return id==2 and "Feign Death" or "Test cast" end
function GetActionInfo(i) if i==1 then return "spell",2 end end
function GetActionCooldown(i) return 0,0,1 end
emit("PLAYER_REGEN_DISABLED");emit("LOSS_OF_CONTROL_UPDATE")
emit("UNIT_SPELLCAST_SUCCEEDED","target","A",1)
emit("UNIT_SPELLCAST_SUCCEEDED","target","A",1)
emit("UNIT_SPELLCAST_SUCCEEDED","player","B",2)
cmd("command");tap("Defensives")
emit("PLAYER_REGEN_ENABLED")
local r=p.history[1].report
assert(r.casts==1 and r.used==1 and r.cc==1 and #r.events==3)
tap("Encounters");tap("enemy casts")
p.alerts=false;emit("PLAYER_REGEN_DISABLED");emit("UNIT_SPELLCAST_SUCCEEDED","target","C",1);emit("PLAYER_REGEN_ENABLED")
assert(#p.history[1].report.events==0)
""")
for token in "WARRIOR MAGE PRIEST HUNTER DRUID PALADIN SHAMAN WARLOCK ROGUE".split():
    guide=boot('class="'+token+'";MRFCharacter={enabled={editor=false}}')
    guide.execute(ui7+"""
    assert(not M.active.editor and not MRFCharacter.widgets)
    cmd("guide");tap("Supplies");tap("Healing    •")
    assert(MRFCharacter.fieldbook.goals[1710]==5)
    MRFCharacter.fieldbook.goals[1710]=12;tap("Healing    •");assert(MRFCharacter.fieldbook.goals[1710]==12)
    tap("Dungeons");tap("Pets");tap("Rotation")
    """)
print("0.9.0 passed HUD edit, combat visibility, heat bins, snapshot cap, cast and CC deduplication, all nine guides.")
audit=boot("enabled.BetterVendorPrice=true;enabled.Auctionator=true")
audit.execute(ui7+"""
cmd("audit"); tap("Providers"); tap("Complementary"); tap("Refresh")
assert(MRFPanelAudit:IsShown() and not M.active.vendor and enabled.BetterVendorPrice)
MRFPanelAudit:Hide()
cmd("home");tap("All tools");tap("Addon audit");assert(MRFPanelAudit:IsShown())
""")
print("Read-only audit and dashboard entry passed.")
# 0.10.0. Exercise saved-run migration, variable duration, export and retention.
library=boot()
library.execute(ui7+"""
local db=MRFCharacter.meter
local function fixture(title,elapsed,xp)
 return {title=title,elapsed=elapsed,xp=xp,net=-10000,income=0,rep=-3,count=2,kills=1,
   factions={Horde=-3},items={a={zone="Vale",id=5,n=2}},
   mobs={a={zone="Vale",id=7,name="Boar",n=1,drops={[5]=2}}}}
end
local a,b,c=fixture("Hills",60,180),fixture("River",540,120),fixture("Too short",59,200)
db.saved={a,b,c}
local g=M.repeatFarms(1)[1]
assert(#g.runs==2 and g.rate==1800 and g.low==800 and g.high==10800)
assert(M.repeatFarms(2)[1].rate==-12)
b.mobs.b={zone="Hills",name="Fox",id=1,n=0,drops={}}
assert(#M.repeatFarms(1)[1].runs==1)
cmd("runs")
local function tag(name)
 for _,f in ipairs(frames) do
  if f.parent==MRFPanelRuns and f.kind=="CheckButton" then f:SetChecked(true) end
  if f.parent==MRFPanelRuns and f.kind=="EditBox" then f:SetText("Test farm") end
 end
 tap(name)
end
tag("Hills");tag("River")
assert(a.farm==b.farm and a.farm=="Test farm" and #M.repeatFarms(1)[1].runs==2)
tap("Repeat farms");tap("Test farm");tap("River");assert(MRFPanelMeter.shown)
tap("Saved");tap("Run library");tap("Hills","RightButton");assert(a.protected)
tap("Retention");tap("10 runs");assert(db.limit==10)
tap("River");assert(#db.saved==3);tap("River");assert(#db.saved==2)
tap("Undo removal");assert(db.saved[2]==b)
tap("Export");tap("Copy all run totals");assert(MRFPanelRunExport.shown)
tap("Run library");tap("Hills");assert(MRFPanelRunExport.shown);MRFPanelRunExport:Hide()
a.title="=unsafe\\tentry|"
local totals=M.runExport()[1]
assert(totals:find("'=unsafe entry",1,true) and totals:find("-10000",1,true))
local data=M.runExport(a)[1]
assert(data:find("Attributed subset") and data:find("Receipt") and data:find("Reputation"))
for i=1,300 do a.items[i]={zone="Vale",id=i,n=1} end
local pages=M.runExport(a)
assert(#pages>1)
for _,p in ipairs(pages) do assert(#p<=3200 and p:sub(-1)=="\\n") end
for i=4,10 do table.insert(db.saved,fixture("Old "..i,600,50)) end
for _,s in ipairs(db.saved) do s.protected=true end
cmd("meter");tap("Start");tap("Save run")
assert(db.pending and #db.saved==10)
local pending=db.pending
db.saved[8].protected=false
tap("Save run")
assert(not db.pending and db.saved[1]==pending and #db.saved==10 and db.saved[10].title=="Old 10")
tap("Run library");tap("Retention");tap("20 runs");tap("Undo removal")
assert(#db.saved==11 and db.saved[9].title=="Old 8")
tap("10 runs");assert(db.limit==20 and #db.saved==11)
""")
print("0.10.0 run library, repeat farms, protected overflow, restore and export tests passed.")
l=boot()
l.execute(ui7+"""
local p
for _,f in ipairs(frames) do if f.events.PLAYER_PVP_KILLS_CHANGED then p=f end end
local function fire(...) p.scripts.OnEvent(p,...) end
local now,mode=1000,"none"
function GetTime() return now end
function GetServerTime() return now end
function IsInInstance() return mode~="none",mode end
function GetZoneText() return "Vale" end
function GetPlayerInfoByGUID(g)
 if g=="Player-2" then return "Mage","MAGE","Gnome","Gnome",2,"Test","Realm" end
end
local function kill() fire("PARTY_KILL",UnitGUID("player"),"Player-2") end
cmd("stats"); assert(MRFPanelPvPStats:IsShown())
fire("PARTY_KILL","Player-3","Player-2")
kill(); kill()
local s=MRFCharacter.pvp.stats
assert(s.world.k==1 and s.all.lastKill.name=="Test-Realm" and s.best==1)
cmd("lastkill"); tap("Races");tap("By kills");tap("Classes");tap("Zones");tap("History")
mode="pvp";now=1010
local pending={}
C_Timer.After=function(_,fn) table.insert(pending,fn) end
local hit={timestamp=900,overkill=0,sourceGUID="Player-2",sourceFlags=64,spellName="Test spell"}
C_DeathRecap={GetRecapEvents=function() return {hit} end}
fire("PLAYER_DEAD");table.remove(pending,1)();assert(not s.all.lastDeath)
hit.timestamp=now;table.remove(pending,1)()
assert(s.bg.d==1 and s.all.race.Gnome.d==1 and s.all.class.MAGE.k==1 and s.streak==0)
assert(s.all.lastDeath.spell=="Test spell" and s.all.zone.Vale.d==1)
now=1030;fire("PLAYER_DEAD")
while #pending>0 do table.remove(pending,1)() end
assert(s.unresolved==1 and s.all.d==1)
now=1040;hit.timestamp=now;hit.sourceGUID="Creature-2";fire("PLAYER_DEAD");table.remove(pending,1)()
assert(s.all.d==1 and s.unresolved==1)
tap("All   >");tap("World   >");tap("BG / arena   >");tap("Summary");tap("This login   >");tap("Nemeses");tap("Test-Realm");tap("Head to head")
assert(#MRFCharacter.pvp.rivals["Player-2"].duel.recent==2)
for i=1,65 do now=now+2;kill() end
assert(#s.recent==60 and s.all.k==66 and #MRFCharacter.pvp.rivals["Player-2"].duel.recent==12)
cmd("music");assert(MRFPanelMusic:IsShown())
assert(not M.youtubeLink("https://youtube.com.evil/watch?v=abcdefghijk"))
assert(M.youtubeLink("https://music.youtube.com/playlist?list=PL123&x=1")=="https://www.youtube.com/playlist?list=PL123")
local fields={}
for _,f in ipairs(frames) do if f.parent==MRFPanelMusic and f.kind=="EditBox" then table.insert(fields,f) end end
fields[1]:SetText("https://youtu.be/abcdefghijk?si=secret");fields[2]:SetText("Test song");tap("Save / rename")
assert(MRFCharacter.music[1].url=="https://www.youtube.com/watch?v=abcdefghijk")
tap("Test song","RightButton");assert(#MRFCharacter.music==0)
tap("Save / rename");assert(#MRFCharacter.music==1)
""")
print("0.11.0 PvP events, recap retry, deduplication, timelines, scopes, name lookup and music bookmarks passed.")
l=boot("MRFCharacter={enabled={meter=false}}")
l.execute(ui7+"""
local p=MRFCharacter.pvp
local event
for _,f in ipairs(frames) do if f.events.PARTY_KILL then event=function(...) f.scripts.OnEvent(f,...) end end end
local t,map=100,42
function GetTime() return t end
function GetServerTime() return t end
function GetZoneText() return "Basin" end
function GetPlayerInfoByGUID() return "Mage","MAGE","Gnome","Gnome",2,"Rival","Realm" end
C_Map={GetBestMapForUnit=function() return map end, GetPlayerMapPosition=function() return {GetXY=function() return .13,.32 end} end}
C_Timer.After=function(_,fn) fn() end
C_DeathRecap={GetRecapEvents=function() return {{timestamp=t,overkill=0,sourceGUID="Player-2",sourceFlags=64}} end}
event("PLAYER_DEAD"); t=105;event("PLAYER_DEAD")
local duel=p.rivals["Player-2"].duel
assert(duel.pending==2 and not duel.revenge)
t=110;event("PARTY_KILL",UnitGUID("player"),"Player-3")
assert(duel.pending==2)
p.alerts=true
event("PLAYER_REGEN_DISABLED")
event("PARTY_KILL",UnitGUID("player"),"Player-2")
t=115;M.recordCast("casts","test","Enemy cast")
event("PARTY_KILL",UnitGUID("player"),"Player-2")
event("PLAYER_REGEN_ENABLED")
assert(p.stats.revenge==1 and duel.revenge==1 and duel.pending==0)
assert(MRFCharacter.milestones.revenge1 and MRFCharacter.milestones.level10)
local fight=p.history[1]
assert(fight.combined and fight.lines[1]:find("Final blow") and fight.lines[2]:find("Enemy cast"))
M.commandOpen(fight)
map=99;t=120;event("PARTY_KILL",UnitGUID("player"),"Player-2")
map=nil;t=125;event("PARTY_KILL",UnitGUID("player"),"Player-2")
local cells,n=M.pvpCells(p.stats.recent,"all")
assert(#cells==2 and n==1 and cells[1].map==42 and cells[1].d==2 and cells[1].k==3)
assert(#M.pvpCells(p.stats.recent,"bg")==0)
assert(not M.farmMap)
local canvas=CreateFrame("Frame")
function canvas:GetSize() return 1000,800 end
function canvas:GetEffectiveScale() return 2 end
WorldMapFrame=CreateFrame("Frame")
function WorldMapFrame:GetCanvas() return canvas end
function WorldMapFrame:SetMapID(m) self.map=m end
function WorldMapFrame:GetMapID() return self.map end
function WorldMapFrame:GetEffectiveScale() return 1 end
function ShowUIPanel(f) f:Show() end
function HideUIPanel(f) f:Hide() end
cmd("intel");tap("3 kills    •    2 deaths","RightButton")
assert(WorldMapFrame.map==42 and not MRFPanelIntel:IsShown())
local pin
for _,f in ipairs(frames) do if f.parent==canvas and f.kind=="Button" then pin=f end end
function GameTooltip:Hide() end
pin.scripts.OnClick(pin,"LeftButton")
assert(MRFPanelIntel:IsShown())
tap("Rival-Realm");assert(MRFPanelPvPStats:IsShown())
cmd("revenge");tap("Matchups");tap("Milestones");tap("Refresh")
""")
l=boot("MRFCharacter={enabled={pvp=false}}")
l.execute(ui7+"""
cmd("feats");assert(MRFPanelIntel:IsShown())
assert(M.archiveRun({count=120,net=110000,kills=55,xp=11000}))
local saved=MRFCharacter.milestones
assert(saved.items100 and saved.gold10 and saved.kills50 and saved.xp10000)
MRFCharacter.meter.saved={}; M.checkFeats(60)
assert(saved.level60 and saved.items100)
""")
print("0.12.0 revenge, map isolation, pin drilldown, combined timeline, milestones and disabled providers passed.")
l=boot("MRFCharacter={enabled={guild=true}}")
l.execute(ui7+"""
function GetNumAddOns() return 2 end
function GetAddOnInfo(i) return i==1 and "OneForAll" or "HunterForever" end
function GetAddOnMetadata(name) return name=="OneForAll" and "6.14.0" or "1.8.15" end
cmd("updates");tap("Providers");tap("Installed");tap("Save baseline");tap("Changes");tap("Overlap")
assert(MRFAccount.versionBaseline.HunterForever=="1.8.15")
cmd("coach");tap("Refresh");assert(MRFPanelCoach:IsShown())
local db=MRFCharacter.meter
db.saved={{farm="Vale",elapsed=600,net=10000,items={{id=5,n=3},{id=6,n=2}}},{farm="Vale",elapsed=1200,net=20000,items={{id=5,n=1}}}}
db.quotes={{values={[5]=20000}},{values={[5]=10000}}}
local rows=M.profitRows(3,5)
assert(#rows==1 and math.abs(rows[1][5]-11.4)<.001 and rows[1][2]:find("2 unpriced"))
cmd("profit");tap("Current estimate");tap("Latest saved");tap("Fee 5%")
cmd("feats");tap("Unlock alerts on");assert(MRFCharacter.featAlerts==false)
cmd("discord")
local fields={}
for _,f in ipairs(frames) do if f.parent==MRFPanelDiscord and f.kind=="EditBox" then fields[#fields+1]=f end end
fields[1]:SetText("https://discord.com/channels/123/456/789");fields[2]:SetText("Raid plan")
tap("Bookmark link");tap("Directory");tap("Messages");tap("Raid plan","RightButton")
assert(#MRFCharacter.discordLinks==0)
local p=MRFCharacter.pvp
p.alerts=true
function UnitGUID(u) if u=="target" or u=="nameplate1" then return "Player-2" elseif u=="player" then return "Player-1" end end
function UnitIsPlayer(u) return UnitGUID(u)=="Player-2" end
function UnitCanAttack() return true end
function UnitFullName() return "Rival" end
function UnitIsUnit(u) return u=="targettarget" end
cmd("radar");M.refreshPvP()
assert(#p.threatLog==1 and p.threatLog[1].focus)
tap("Threat history");tap("Sight alert off");assert(p.warnSight)
""")
for token in ("HUNTER","WARRIOR","MAGE","PRIEST","PALADIN","ROGUE","SHAMAN","WARLOCK","DRUID"):
    c=boot('class="'+token+'"')
    c.execute(ui7+"""
    function IsInInstance() return true,"pvp" end
    cmd("coach");tap("Refresh")
    assert(MRFPanelCoach:IsShown())
    """)
print("0.13.0 baseline, radar, coach, profits, milestones and Discord directory passed.")
l=boot()
l.execute(ui7+"""
C_Item.GetItemInfo=function(id) return 'Item #'..id end
local prices={[2840]=100,[3576]=200,[2841]=300,[2770]=30,[2771]=50}
Auctionator={API={v1={GetAuctionPriceByItemID=function(_,id) return prices[id] end}}}
assert(M.active.recipes and M.outputs[2659]==2841)
M.goals.db.plan[2659]=4
local q=M.craftQuote(2659,4,5)
assert(q.units==8 and q.cost==1200 and q.profit==1080)
prices[2840]=nil
assert(not M.craftQuote(2659,4,5).profit)
prices[2840]=100
cmd("craft");tap("Bronze Bar","RightButton")
local w=MRFCharacter.meter.watches[2841]
assert(w and w.high and w.limit==330)
prices[2841]=400
local before=#logs
M.capturePrices(); M.capturePrices()
assert(w.hit and #logs==before+1)
tap("Item #2841","RightButton");assert(not MRFCharacter.meter.watches[2841])
tap("Materials");tap("Item #2840")
assert(MRFCharacter.meter.watches[2840].limit==90)
local history=MRFCharacter.pvp.stats.recent
for i=1,21 do history[i]={kind=i<=10 and "k" or "d",mode=i==3 and "bg" or "world",class="MAGE",guid="Player-2",name="Test",zone="Zone",when="Today"} end
local groups,used=M.trendGroups("class","world",10)
assert(used==20 and groups.MAGE[1].k==9 and groups.MAGE[1].d==1 and groups.MAGE[2].d==10)
cmd("trends");tap("Opponents");tap("Zones");tap("Defensive review");tap("Refresh")
cmd("roadmap");tap("Next 5 levels");tap("Equipment");tap("Leveling   >");tap("Gear hunts");tap("Training")
function GetNumAddOns() return 1 end
function GetAddOnInfo(i) if i==1 then return "TestAddon" end end
function GetAddOnDependencies(id) return "MissingAddon" end
cmd("updates");tap("Dependencies")
local seen=false
for _,f in ipairs(frames) do if type(f.text)=="string" and f.text:find("MissingAddon") then seen=true end end
assert(seen)
""")
off=boot("MRFCharacter={enabled={recipes=false,pvp=false,plan=false}}")
off.execute(ui7+"""cmd("craft");tap("Materials");tap("Watches");assert(not M.outputs and not M.trendsOpen and not M.roadmapOpen)""")
print("0.14.0 crafting, price crossings, matchup windows, roadmap, dependency and disabled paths passed.")
l=boot()
l.execute(ui7+"""
fire("PLAYER_LOGIN")
cmd("audit");tap("Compare");assert(MRFPanelAudit:IsShown())
cmd("hud compact")
assert(MRFFieldDock.height==186)
cmd("dock");tap("Battle");tap("Radar","RightButton")
assert(MRFCharacter.dock.slots[2][1]==6)
tap("Reset page");assert(not MRFCharacter.dock.slots[2][1])
tap("Compact")
local p=MRFCharacter.pvp
p.matches={{area="Gulch",when="Today",won=true,duration=300,damage=4000},{area="Gulch",when="Prior",won=false,damage=2000}}
local rival=M.saveOpponent("Player-2",{name="Enemy",class="MAGE",star=true})
assert(rival.guid=="Player-2")
p.stats.recent={{map=2,x=.2,y=.4,mode="world",guid="Player-2",name="Enemy",zone="Vale",kind="k"},{map=2,x=.2,y=.4,mode="world",guid="Player-3",zone="Vale",kind="d"}}
local cells=M.rivalCells()
assert(#cells==1 and cells[1].k==1 and cells[1].d==0)
for i=1,125 do M.observeAbility({guid="Player-2",name="Enemy",class="MAGE",id=i,spell="Spell "..i,duration=10}) end
assert(#p.observed==120 and p.observed[120].id==6)
cmd("battle");tap("Gulch");tap("Rival map");tap("Abilities");tap("Spell 125");tap("Map / spells")
assert(MRFPanelBattle:IsShown())
M.goals.db.plan[2659]=5
local db=MRFCharacter.meter
db.shopping={[2840]=6,[3576]=2}
Auctionator={API={v1={GetAuctionPriceByItemID=function(_,id) if id==2840 then return 10 end end}}}
local items,need,cost,unpriced=M.shoppingList()
assert(#items==2 and need[2840]==3 and need[3576]==2 and cost==30 and unpriced==1)
db.saved={{elapsed=1200,net=0,count=8,xp=1,title="Test farm",mobs={{id=1,name="Mob",zone="Vale",n=2,drops={[2840]=7}}}}}
local farms=M.farms(1,need)
assert(#farms==1 and farms[1].value==3)
cmd("shop");tap("Find farms");tap("Test farm")
assert(MRFPanelRoutes:IsShown())
cmd("shop");tap("Targets")
local field
for _,f in ipairs(frames) do if f.parent==MRFPanelCraft and f.kind=="EditBox" then field=f end end
field:SetText("200 12");tap("Save");assert(db.shopping[200]==12)
field:SetText("200 12");tap("Remove");assert(not db.shopping[200])
""")
print("0.15.0 compact dock, rivals, battle reports, cast retention, shopping and route filtering passed.")
l=boot()
l.execute(ui7+"""
cmd("character");tap("Gear");tap("Talents");tap("Skills");tap("Stats");tap("Customize")
tap("Equipment","RightButton");assert(MRFCharacter.characterCards.hidden[2])
C_Map={GetBestMapForUnit=function()return 42 end,GetPlayerMapPosition=function()return {GetXY=function()return .2,.4 end} end}
function UnitName() return "Fixture" end
cmd("world");tap("Layers")
fire("MERCHANT_SHOW");assert(#MRFCharacter.atlas.vendors==0)
tap("Record merchant visits");fire("MERCHANT_SHOW");fire("MERCHANT_SHOW")
assert(#MRFCharacter.atlas.vendors==1)
local count=#M.worldPoints()
MRFCharacter.atlas.off[3]=true
assert(#M.worldPoints()==count-1)
tap("Locations")
M.goals.db.plan[2659]=4
local prices={[2840]=100,[3576]=200,[2841]=300,[2770]=30,[2771]=50}
local q=M.chain(2659,4,prices,5)
assert(q and q.cost==320 and q.margin==1960 and q.base[2770]==4)
assert(not M.chain(2659,4,{[2840]=10},5))
Auctionator={API={v1={GetAuctionPriceByItemID=function(_,id) return prices[id] end}}}
local captured=M.capturePrices()
assert(captured.values[2770]==30 and captured.values[2771]==50)
cmd("workshop");tap("Bronze Bar");tap("History");tap("Market moves")
function UnitGUID(u) if u=="target" then return "Player-2" elseif u=="player" then return "Player-1" end end
function UnitIsPlayer(u) return UnitGUID(u)=="Player-2" end
function UnitCanAttack() return true end
function UnitFullName() return "Enemy" end
local p=M.saveOpponent("Player-2",{name="Enemy",class="MAGE"})
MRFCharacter.pvp.alerts=true
M.rivalOpen(p);tap("Patterns");tap("Spell alerts");assert(p.alertMode=="Selected")
p.watched[1]=true
local a={guid="Player-2",id=1,name="Enemy",class="MAGE",spell="Spell",duration=10}
local before=#logs
M.observeAbility(a);M.observeAbility(a);assert(#logs==before+1)
fire("PLAYER_REGEN_DISABLED");M.observeAbility(a);fire("PLAYER_REGEN_ENABLED")
assert(p.recent[1].summary.n==1 and p.recent[1].summary.times[1]==0)
assert(p.recent[1].reportID==MRFCharacter.pvp.history[1].reportID)
cmd("recap");tap("Enemy");tap("observations");assert(MRFPanelCommand:IsShown())
""")
off=boot('MRFCharacter={enabled={meter=false,plan=false,pvp=false,hunter=false,transit=false,quests=false}}')
off.execute(ui7+"""cmd("character");tap("Gear");tap("Stats");cmd("world");tap("Layers")""")
print("0.16.0 character, map layers, opt-in merchant pins, crafting chains, rival alerts and disabled modules passed.")
l=boot()
l.execute(ui7+"""
local day="2026-12-12"
local oldDate=date
local rank=49
function GetProfessions() return 1 end
function GetProfessionInfo() return "Alchemy",123,rank,75 end
function date(fmt,...) if fmt=="%Y-%m-%d" then return day end return oldDate(fmt,...) end
cmd("today")
local d=MRFCharacter.desk
tap("Review equipment","RightButton");assert(d.done.gear)
tap("Hide completed");assert(d.fold and d.startRanks["skill:Alchemy"]==49)
rank=50;cmd("today");tap("Today +1","RightButton");assert(d.done["skill:Alchemy"])
day="2026-12-13";cmd("today");assert(not d.done.gear and d.startRanks["skill:Alchemy"]==50)
cmd("upgrades");tap("Scoring");assert(d.battle)
local a=M.saveOpponent("Player-2",{name="Ice",class="MAGE",duel={pending=2,d=2}})
local b=M.saveOpponent("Player-3",{name="Ember",class="WARLOCK",duel={k=3}})
cmd("war");tap("Ice");tap("Ember","RightButton");assert(d.a==a.guid and d.b==b.guid)
tap("Rival reminders");assert(d.warn)
local before=#logs
MRFCharacter.pvp.alerts=false;M.rivalReminder(a);assert(#logs==before)
MRFCharacter.pvp.alerts=true;M.rivalReminder(a);M.rivalReminder(a);M.rivalReminder(b);assert(#logs==before+1)
local px=.2
C_Map={GetBestMapForUnit=function()return 42 end,GetPlayerMapPosition=function()return {GetXY=function()return px,.4 end} end}
cmd("circuit");tap("Save current position");tap("Save current position")
M.saveStop({name="Other",map=43,x=.4,y=.2,zone="Other"})
assert(#d.circuits[1]==1)
px=.7;tap("Save current position");tap("Show circuit","RightButton")
assert(#d.circuits[1]==2 and d.circuits[1][1].x==.7)
tap("Next stop","RightButton");assert(d.progress[1]==2)
cmd("circuit");tap("Next stop","RightButton");assert(d.progress[1]==1)
tap("70.0, 40.0","RightButton");assert(#d.circuits[1]==1 and not d.progress[1])
tap("Circuit 1");assert(d.slot==2)
local prices={[2840]=100,[3576]=200,[2841]=300,[2770]=30,[2771]=50}
Auctionator={API={v1={GetAuctionPriceByItemID=function(_,id) return prices[id] end}}}
M.goals.db.plan[2659]=4
function GetItemCount(id) return 3 end
cmd("stock")
local rows,short,spent,owned,unknown,skipped=M.deskStock(false)
assert(#rows==2 and short[2840]==1 and spent==300 and owned==900 and unknown==0 and skipped==0)
tap("Materials");assert(d.chain)
local _,base,cost=M.deskStock(true);assert(base[2770]==1 and cost==80)
for i=1,3 do M.capturePrices() end
assert(not M.marginHistory(2659,4))
prices[2841]=400;M.capturePrices()
local current,mid,n=M.marginHistory(2659,4)
assert(current==2720 and mid==1960 and n==3)
cmd("market");tap("Filter");tap("Bronze Bar");assert(MRFPanelWorkshop:IsShown())
prices[2770]=nil;prices[2840]=nil;M.capturePrices()
assert(not M.marginHistory(2659,4))
local _,_,_,_,missing=M.deskStock(false);assert(missing==1)
""")
off=boot('MRFCharacter={enabled={meter=false,plan=false,pvp=false,hunter=false,transit=false,quests=false}}')
off.execute(ui7+"""cmd("today");cmd("upgrades");cmd("stock");cmd("war");cmd("circuit");cmd("market")""")
print("0.17.0 daily reset, scoring, rivals, reminder limits, circuits, bag costs, margin history and disabled modules passed.")
l=boot()
l.execute(ui7+"""
local user="First"
function UnitFullName() return user,"Realm" end
local money=42000
function GetMoney() return money end
function GetProfessions() return 1 end
function GetProfessionInfo() return "Mining",123,80,150 end
C_Container.GetContainerNumSlots=function(i) return i==0 and 3 or 0 end
C_Container.GetContainerItemInfo=function(b,i) if i<3 then return {itemID=2770,stackCount=i} end end
local roster=MRFAccount.roster
cmd("hub");assert(not next(roster))
tap("Save this character");local a=roster["First-Realm"]
assert(a.items[2770]==3 and a.skills.Mining.rank==80 and a.money==42000)
tap("Hide character cards");assert(MRFCharacter.hub.fold);tap("Show character cards")
money=43000;C_Container.GetContainerNumSlots=nil;M.captureAlt()
a=roster["First-Realm"];assert(a.change==1000 and a.stale and a.items[2770]==3)
GetProfessions=nil
C_Container.GetContainerNumSlots=function() return 1 end
C_Container.GetContainerItemInfo=function() error("unavailable") end
tap("Save this character","RightButton");fire("PLAYER_LOGOUT")
a=roster["First-Realm"];assert(a.stale and a.items[2770]==3 and a.skillsStale and a.skills.Mining.rank==80)
tap("Save this character","RightButton")
user="Second";cmd("alts");tap("Save this character");tap("First-Realm");tap("Trades");tap("First-Realm","RightButton")
cmd("find 2770");cmd("inventory");cmd("alts");tap("Second-Realm","RightButton");tap("Second-Realm","RightButton")
assert(roster["First-Realm"] and not roster["Second-Realm"])
cmd("wish 77");assert(MRFCharacter.hub.wishes[77])
GearQuest={Tracker={GetTrackedEntries=function() return {{itemId=88,name="Helm",sourceType="Dungeon",zone="Test cavern"}} end}}
tap("Saved targets");tap("Test cavern");assert(MRFCharacter.hub.wishes[88].zone=="Test cavern")
function C_Item.GetItemInfo(id) return "Hat","item:"..id,2,30,10,"Armor","Cloth",1,"INVTYPE_HEAD",123 end
function GetInventoryItemLink() return "item:66" end
function GetItemStats(link) if link=="item:88" then return {Agility=8,Stamina=8} end return {Agility=4,Stamina=4} end
local x,y=M.wishScores(88,"Agility");assert(x==5 and y==8)
local p=MRFCharacter.pvp
for i=1,20 do p.stats.recent[i]={kind=i<=2 and "d" or "k",mode="world",guid="Player-2",name="Fixture",class="MAGE"} end
cmd("timeline");tap("Repeat threat");tap("Clear opponent");tap("Previous 10","RightButton")
local px=.2
C_Map={GetBestMapForUnit=function()return 42 end,GetPlayerMapPosition=function()return {GetXY=function()return px,.4 end} end}
cmd("harvest");tap("Save gathering spot");tap("Manual spot")
px=.7;tap("Save gathering spot");tap("70.0, 40.0")
local d=MRFCharacter.desk;assert(#d.circuits[1]==2)
tap("Automatic advancement");px=.2;M.stepCircuit();assert(d.progress[1]==2)
M.stepCircuit();assert(d.progress[1]==2)
px=.7;M.stepCircuit();assert(d.progress[1]==1)
tap("Gathering cast history")
for _,f in ipairs(frames) do if f.events.UNIT_SPELLCAST_SUCCEEDED then f.scripts.OnEvent(f,"UNIT_SPELLCAST_SUCCEEDED","player","abc",2575) end end
assert(MRFCharacter.hub.nodes[1].name=="Mining")
M.markNode("Mining");assert(MRFCharacter.hub.nodes[1].visits==2)
assert(not M.circuitTag());cmd("yields");tap("Tag new Meter runs");local t=M.circuitTag();assert(t)
local clock=10
function GetTime() return clock end
cmd("meter");tap("Start")
assert(MRFCharacter.meter.pending.circuit.key==t.key)
clock=70;tap("Save run")
assert(MRFCharacter.meter.saved[1].circuit.key==t.key)
Auctionator={API={v1={GetAuctionPriceByItemID=function(_,id) if id==2770 then return 20 end end}}}
MRFCharacter.meter.saved={{title="One",net=-200,elapsed=900,circuit=t,items={{id=2770,n=3},{id=2771,n=4}}},{title="Two",net=500,elapsed=1800,circuit=t,items={}}}
local g=M.routeReturns()[t.key]
assert(g.net==300 and g.seconds==2700 and g.loot==60 and g.missing==4 and g.n==2)
cmd("yields");cmd("audit");tap("Compare")
""")
off=boot('MRFCharacter={enabled={meter=false,plan=false,pvp=false,hunter=false,transit=false,quests=false}}')
off.execute(ui7+"""cmd("hub");cmd("timeline");cmd("wishlist");cmd("harvest");cmd("yields")""")
print("0.18.0 local snapshots, bag retention, trades, stat deltas, timelines, gathering, circuits and weighted returns passed.")
l=boot()
l.execute(ui7+"""
local player="Main"
function UnitFullName() return player,"Realm" end
function GetMoney() return 50000 end
function GetInventoryItemLink(_,i) if i==1 then return "item:77:0:0:" end end
function C_Item.GetItemInfo(id) return "Hat",id,2,30,10,"Armor","Cloth",1,"INVTYPE_HEAD",123 end
C_Container.GetContainerNumSlots=function(i) return (i==0 or i==-1) and 1 or 0 end
C_Container.GetContainerItemInfo=function(i) return {itemID=2770,stackCount=i==-1 and 4 or 3} end
cmd("center");tap("Edit cards");tap("Transfers");assert(MRFCharacter.hub.cards[4]);tap("Done")
assert(not M.captureBank())
fire("BANKFRAME_OPENED");cmd("bank");tap("Save main bank")
local r=MRFAccount.roster["Main-Realm"]
assert(r.bank[2770]==4 and r.worn[1].id==77)
C_Container.GetContainerNumSlots=function(i) return i==0 and 1 or 0 end
assert(not M.captureBank() and r.bank[2770]==4)
fire("BANKFRAME_CLOSED");assert(not M.captureBank())
player="Alt";assert(M.captureAlt())
player="Other";function UnitFullName() return player,"Elsewhere" end
assert(M.captureAlt())
function UnitFullName() return "Main","Realm" end
assert(M.captureAlt() and MRFAccount.roster["Main-Realm"].bank[2770]==4)
local plans=M.transferPlan({[2770]=12})
assert(plans[1].left==5 and #plans[1].lines==2)
cmd("loadouts");cmd("transfers")
local p=M.saveOpponent("Player-2",{name="Rival",class="MAGE"})
p.recent={{when="Now",area="Town",duration=18,ending="Died",summary={names={"Fireball","Blink"},times={2,9},n=2}}}
cmd("recap");tap("Rival");tap("All rivals")
MRFCharacter.hub.nodes={{name="Mining",map=4,x=.2,y=.2,zone="Hill",visits=3},{name="Mining",map=4,x=.201,y=.203,zone="Hill",visits=2}}
local cells=M.gatherCells();assert(#cells==1 and cells[1].heat==5)
local tag={key="abc",name="Mining loop"}
MRFCharacter.meter.saved={{circuit=tag,elapsed=1800,items={{id=2770,n=6}}},{circuit=tag,elapsed=1800,items={}}}
local best=M.materialRates({[2770]=3})
assert(best[2770].minutes==30 and best[2770].rate==6)
MRFCharacter.meter.shopping={[2770]=6}
cmd("heat");tap("Gathering clusters");assert(MRFCharacter.hub.eta)
M.addWish(88,"Boss","Cavern")
cmd("hunts");tap("Cavern");tap("Owned");assert(MRFCharacter.hub.wishes[88].done)
tap("Gear targets");assert(MRFPanelCenter:IsShown())
""")
off=boot('MRFCharacter={enabled={meter=false,plan=false,pvp=false,hunter=false,transit=false,quests=false}}')
off.execute(ui7+"""cmd("center");cmd("recap");cmd("hunts");cmd("heat");cmd("transfers")""")
print("0.19.0 bank guards, equipment, realm isolation, recaps, heat cells, material ETA and hunts passed.")

l=boot()
l.execute(ui7+"""
cmd("home");assert(MRFWorkspace:IsShown() and MRFPanelHome.parent==MRFWorkspace)
tap("Field Desk");assert(MRFPanelFieldDesk:IsShown() and not MRFPanelHome:IsShown())
tap("Adventure Hub");assert(MRFPanelHub:IsShown() and not MRFPanelFieldDesk:IsShown())
tap("Operations");assert(MRFPanelCenter:IsShown() and not MRFPanelHub:IsShown())
MRFPanelCenter:Hide();assert(not MRFWorkspace:IsShown())
cmd("hud presets")
local prefs=MRFCharacter.widgets.dock
local priorMode,priorSize=prefs.mode,prefs.size
tap("Minimal");assert(prefs.mode==2 and prefs.size==80)
tap("Undo last preset");assert(prefs.mode==priorMode and prefs.size==priorSize)
function UnitFullName() return "Fixture","Realm" end
function GetMoney() return 50000 end
function date() return "2026-12-13" end
function GetNumBankSlots() return 1 end
C_Container.GetContainerNumSlots=function(i) return (i==-1 or i==5 or i==0) and 1 or 0 end
C_Container.GetContainerItemInfo=function(i) return {itemID=2770,stackCount=i==5 and 6 or 3} end
fire("BANKFRAME_OPENED")
assert(M.captureBank() and MRFAccount.roster["Fixture-Realm"].bank[2770]==9)
assert(#MRFAccount.wealth==1 and MRFAccount.wealth[1].gold==50000)
assert(M.captureAlt() and #MRFAccount.wealth==1)
cmd("wealth");cmd("forecast")
local db=MRFCharacter.pvp
db.matches={{area="Gulch",duration=300,blows=3,deaths=1,won=true,when="Now"},
            {area="Gulch",duration=600,blows=6,deaths=2,won=false,when="Then"}}
local s=M.matchSummary(db.matches).Gulch
assert(s.wins==1 and s.games==2 and s.duration==900 and s.deaths==3)
cmd("battlegrounds");tap("Gulch")
db.history={{area="Gulch",duration=20,ending="Ended",when="Now",blows=0,lines={"+5s Test"}}}
cmd("combat");tap("Gulch");tap("Review full encounter");assert(MRFPanelCommand:IsShown())
cmd("performance")
""")
print("0.20.0 workspace transitions, HUD preset undo, bank bags, wealth, map rates and combat drill-down passed.")

l=boot()
l.execute(ui7+"""
local installed="2.0.17"
function GetNumAddOns() return 1 end
function GetAddOnInfo() return "OpenXP" end
function GetAddOnMetadata() return installed end
enabled.OpenXP=true
local batch="MRF22;OpenXP:2.0.17:0123456789abcdef"
cmd("provider review")
for _,frame in ipairs(frames) do
  if frame.parent==MRFPanelUpdates and frame.kind=="EditBox" then frame:SetText(batch); break end
end
tap("Import")
tap("OpenXP","RightButton")
assert(MRFCharacter.providerReview.OpenXP.result=="Verified")
tap("Export results")
for _,frame in ipairs(frames) do
  if frame.parent==MRFPanelUpdates and frame.kind=="EditBox" then
    assert(frame:GetText()=="MRF23;OpenXP:2.0.17:0123456789abcdef:V"); break
  end
end
assert(M.importProviderReview(batch))
assert(MRFCharacter.providerReview.OpenXP.result=="Verified")
assert(not M.importProviderReview(batch..";OpenXP:2.0.17:0123456789abcdef"))
assert(not M.importProviderReview("MRF22;;OpenXP:2.0.17:0123456789abcdef"))
assert(not M.importProviderReview("MRF22;Unlisted:2.0.17:0123456789abcdef"))
assert(MRFCharacter.providerReview.OpenXP.result=="Verified")
assert(M.importProviderReview("MRF22;OpenXP:2.0.17:1123456789abcdef"))
assert(MRFCharacter.providerReview.OpenXP.result==nil)
installed="2.0.18"
cmd("provider review");tap("OpenXP","RightButton");tap("Export results")
assert(logs[#logs]:find("load matching provider versions",1,true))
assert(MRFCharacter.providerReview.OpenXP.result==nil)
installed="2.0.17"
cmd("provider review");tap("OpenXP")
assert(MRFPanelTravel:IsShown())
""")
print("0.23.0 provider import, result export, fingerprint and version guards passed.")

l=boot()
l.execute(ui7+"""
local names={"OpenXP","QuestieDB"}
function GetNumAddOns() return #names end
function GetAddOnInfo(i) return names[i] end
function GetAddOnMetadata() return "1.0" end
enabled.OpenXP=true
enabled.QuestieDB=true
local ox="OpenXP:1.0:0123456789abcdef"
local qd="QuestieDB:1.0:1123456789abcdef"
assert(M.importProviderReview("MRF22;"..ox..";"..qd))
cmd("provider review");tap("OpenXP","RightButton")
assert(M.importProviderReview("MRF24;"..qd))
local queue=MRFCharacter.providerReview
assert(queue.OpenXP.result=="Verified" and not queue.QuestieDB.result)
assert(not M.importProviderReview("MRF24;"..qd..";"))
assert(MRFCharacter.providerReview==queue)
cmd("provider review");tap("Show All")
tap("QuestieDB","RightButton")
tap("No checks match")
tap("Show Pending");tap("No checks match")
tap("Show Needs attention");tap("OpenXP","RightButton")
assert(queue.OpenXP.result=="Needs attention")
tap("Export results")
for _,frame in ipairs(frames) do
  if frame.parent==MRFPanelUpdates and frame.kind=="EditBox" then
    assert(frame:GetText():find(ox..":A",1,true));break
  end
end
assert(M.importProviderReview("MRF22;"..qd))
assert(not MRFCharacter.providerReview.OpenXP)
""")
print("0.24.0 selective merge, replacement, status filters and complete export passed.")

l=boot()
l.execute(ui7+"""
local bags={
 [0]={{107,7,false,false},{107,8,false,false},{107,2,true,false},{107,1,false,true},
      {208,4,false,false},{309,1,false,false},{410,2,false,false},{511,1,false,false}},
}
local meta={
 [107]={"Copper Ore",1,"Trade Goods","Metal",20,5,7},
 [208]={"Torn Cloth",0,"Miscellaneous","Junk",20,3,15},
 [309]={"Sealed Note",0,"Miscellaneous","Junk",1,100,15},
 [410]={"Worn Token",0,"Miscellaneous","Junk",20,7,15},
}
function C_Item.GetItemInfo(key)
  local id=tonumber(tostring(key):match("%d+"))
  local m=meta[id]
  if m then return m[1],"item:"..id,m[2],1,1,m[3],m[4],m[5],"",123,m[6],m[7] end
end
function C_Container.GetContainerNumSlots(bag) return bags[bag] and #bags[bag] or 0 end
function C_Container.GetContainerItemInfo(bag,slot)
  local s=bags[bag] and bags[bag][slot]
  if s then return {itemID=s[1],stackCount=s[2],hyperlink="item:"..s[1],isLocked=s[3],isBound=s[4],iconFileID=123} end
end
function C_Container.GetContainerItemQuestInfo(_,slot) return {isQuestItem=slot==6} end
local data=M.scanPack()
assert(data.items[107].n==18 and data.items[107].value==90 and data.uncached==1)
assert(data.stacks["item:107false"].count==2 and data.stacks["item:107false"].total==15)
assert(data.stacks["item:107true"].count==1 and data.items[309].quest)
cmd("pack metal");tap("Copper Ore")
cmd("pack");tap("Stacks");tap("possible slots")
cmd("pack");tap("Vendor");tap("Torn Cloth","RightButton")
assert(MRFCharacter.pack.keep[208])
local f
for _,frame in ipairs(frames) do
  if frame.parent==MRFPanelPack and frame.kind=="EditBox" then f=frame; break end
end
f:SetText("410 3");tap("Target")
assert(MRFCharacter.pack.targets[410]==3)
f:SetText("410 5");tap("Target")
local rows,short=M.deskStock(false)
assert(short[410]==2)
f:SetText("410 3");tap("Target")
tap("Short 1");tap("Vendor");tap("No matching items")
cmd("pack");tap("Materials");tap("Short 1")
f:SetText("410 0");tap("Target");assert(not MRFCharacter.pack.targets[410])
cmd("supplies");tap("General bag space")
""")
off=boot('MRFCharacter={enabled={goals=false,meter=false,home=false,hunter=false}}')
off.execute(ui7+"""cmd("pack");tap("Materials");tap("Vendor");tap("Supplies");tap("Stacks")""")
print("0.25.0 inventory, locked and bound stacks, quest protection, targets and optional modules passed.")

l=boot()
l.execute(ui7+"""
local entries={{107,125,5,-1,true,false},{208,10,1,-1,true,true},
               {309,30,5,2,true,false},{410,90,1,0,true,false}}
C_MerchantFrame={GetNumItems=function() return #entries end,GetItemInfo=function(i)
  local a=entries[i]
  return {itemID=a[1],name="Offer "..a[1],price=a[2],stackCount=a[3],numAvailable=a[4],isPurchasable=a[5],hasExtendedCost=a[6]}
end}
function UnitFullName() return "Tester","Realm" end
function UnitName(unit) if unit=="npc" then return "Test merchant" end end
C_Map={GetBestMapForUnit=function() return 2 end,
       GetPlayerMapPosition=function() return {GetXY=function() return .4,.5 end} end,
       GetMapInfo=function() return {name="Test zone"} end}
MRFAccount.roster["Tester-Realm"]={when="Now",bank={[107]=2},bankTime="Now"}
MRFCharacter.pack.targets[107]=12
local short=M.packShortages()
assert(short[107]==9)
local order,plan=M.supplyPlan(short,{{id=107,price=125,bundle=5,left=-1},{id=107,price=110,bundle=5,left=5}})
assert(#order==1 and plan[107].left==7 and plan[107].vendor.cost==250 and plan[107].vendor.qty==10)
local function visible(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
end
cmd("merchant");assert(visible("No merchant stock"))
tap("Save shop");assert(#M.supplyMerchants()==0)
fire("MERCHANT_SHOW")
cmd("merchant");assert(visible("Special cost") and visible("Unavailable"));tap("Save shop")
local saved=M.supplyMerchants()
assert(#saved==1 and #saved[1].offers==2)
assert(saved[1].offers[1].id==107 and saved[1].offers[2].id==309)
local found=false
for _,p in ipairs(M.worldPoints()) do if p.name=="Test merchant" and p.detail:find("Saved supply catalog") then found=true end end
assert(found)
cmd("supplyrun");tap("Short 9");tap("Current merchant")
fire("MERCHANT_CLOSED");cmd("merchant");assert(visible("No merchant stock"))
cmd("supplyrun");tap("Short 9");tap("Test merchant")
tap("Catalog");tap("Test merchant","RightButton");tap("Test merchant","RightButton")
assert(#saved==0)
C_MerchantFrame=nil
function GetMerchantNumItems() return 1 end
function GetMerchantItemLink() return "item:502" end
function GetMerchantItemInfo() return "Legacy Offer",123,10,2,-1,true,true,false end
fire("MERCHANT_SHOW");cmd("merchant");assert(visible("Legacy Offer"))
tap("Save shop")
assert(saved[1].offers[1].id==502)
""")
off=boot('MRFCharacter={enabled={home=false,meter=false,goals=false}}')
off.execute(ui7+"""cmd("supplyrun");tap("Merchant");tap("Catalog");tap("Item sources")""")
print("0.26.0 supply checklist, bundle pricing, merchant guards, saved map pins and legacy API passed.")

l=boot()
l.execute(ui7+"""
local busy,owner,blocked=false,nil,nil
local sent,cancelled
ShortestPathForever={API={
  JourneyState=function() return {busy=busy,owner=owner,blocked=blocked} end,
  NavigateRoute=function(label,stops) sent=stops;busy=true;owner=label;return true end,
  Cancel=function(label) cancelled=label;busy=false;owner=nil;return true end,
}}
local a={map=7,x=.2,y=.3,zone="First zone",name="First stop"}
local b={map=8,x=.6,y=.3,zone="Second zone",name="Second stop",kind=3}
assert(M.itinerarySave(a))
assert(not M.itinerarySave(a) and not M.itinerarySave({map=7,x=0,y=0,name="Bad"}))
assert(M.itinerarySave(b))
cmd("itinerary")
busy=true;owner="OpenXP";tap("Launch")
assert(not sent and owner=="OpenXP")
tap("Stop route");assert(not cancelled)
busy=false;blocked="combat";tap("Launch");assert(not sent)
blocked=nil;tap("Launch")
assert(#sent==2 and sent[1].map==7 and sent[2].map==8 and sent[2].title=="Second stop")
tap("Stop route");assert(cancelled=="MRF Itinerary")
tap("Second stop");tap("Launch");assert(#sent==1 and sent[1].map==8)
function IsShiftKeyDown() return true end
tap("Second stop");tap("Launch");assert(#sent==2 and sent[1].map==8)
local plotted
M.drawMap=function(stops) plotted=stops;return true end
tap("Show map");assert(plotted[1].r.layer=="I" and plotted[2].r.name=="First stop")
cmd("itinerary");tap("Second stop","RightButton");assert(#MRFCharacter.itinerary.trips[1]==1)
tap("Itinerary 1");assert(MRFCharacter.itinerary.active==2)
M.worldPoints=function() return {{kind=3,map=8,x=.6,y=.3,zone="Second zone",name="Atlas shop",layer="V"}} end
C_Map={GetBestMapForUnit=function() return 8 end}
tap("Sources");tap("Atlas shop")
assert(MRFCharacter.itinerary.trips[2][1].name=="Atlas shop")
tap("Add stops");tap("Open World atlas")
function IsAltKeyDown() return true end
tap("Atlas shop");assert(#MRFCharacter.itinerary.trips[2]==1)
ShortestPathForever=nil
local ok,message=M.launchItinerary()
assert(not ok and message:find("unavailable",1,true))
""")
print("0.27.0 saved lists, mixed-map routing, ownership, start/reorder, pins and optional provider passed.")

l=boot()
l.execute(ui7+"""
local timers={}
C_Timer.After=function(delay,fn) timers[#timers+1]={delay,fn} end
local function runTimer(delay)
  for i,t in ipairs(timers) do
    if t[1]==delay then table.remove(timers,i);t[2]();return end
  end
  error("Missing timer "..delay)
end
local count=2
function C_Item.GetItemCount(id) return id==107 and count or 1 end
function C_Item.GetItemInfo(id) return id==107 and "Copper Ore" or "Cloth",nil,1,1,1,"Trade Goods","Metal",20,"",123,5,7 end
MRFCharacter.pack.targets[107]=8
cmd("receipt settings");tap("HUD")
local ev
for _,frame in ipairs(frames) do
  if frame.events.CHAT_MSG_LOOT and frame.events.BAG_UPDATE_DELAYED then ev=frame;break end
end
assert(ev)
local function msg(text,id)
  ev.scripts.OnEvent(ev,"CHAT_MSG_LOOT",text,nil,nil,nil,nil,nil,nil,nil,nil,nil,id)
end
local function visible(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
  return false
end
msg("Other receives loot: item:107.",91)
assert(#timers==0)
msg("You receive loot: item:107x2.",101)
msg("You receive loot: item:107x2.",101)
msg("You receive loot: item:107x3.",102)
assert(#timers==1 and not MRFLootReceipt:IsShown())
runTimer(.2)
assert(MRFLootReceipt:IsShown() and visible("+5") and visible("Short 6"))
count=8
fire("BAG_UPDATE_DELAYED")
assert(visible("8 / 8") and visible("Ready"))
msg("You receive loot: item:208.",103);runTimer(.2)
assert(visible("+5"))
tap("Folded")
assert(MRFLootReceipt:IsShown() and MRFLootReceipt.height==29)
runTimer(6)
assert(not MRFLootReceipt:IsShown())
cmd("receipt");assert(visible("Cloth") and visible("Copper Ore"))
tap("Goals");assert(visible("8 / 8"))
local id,n=M.personalLoot("You receive loot: item:107x3.")
assert(id==107 and n==3)
assert(not M.personalLoot("Other receives loot: item:107x3."))
cmd("meter");tap("Start")
fire("CHAT_MSG_LOOT","You receive loot: item:107x3.")
assert(MRFCharacter.meter.pending.count==3)
runTimer(.2)
assert(MRFCharacter.meter.pending.count==3)
""")
off=boot('MRFCharacter={enabled={pack=false,meter=false}}')
off.execute(ui7+"""cmd("receipt");tap("Goals");tap("Settings")""")
print("0.28.0 personal loot, burst batching, line IDs, live goals, HUD folding and optional providers passed.")

l=boot()
l.execute(ui7+"""
local function visible(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
  return false
end
C_QuestLog={GetSelectedQuest=function() return 42 end,GetTitleForQuestID=function() return "Test quest" end}
GetNumQuestLogChoices=function(id) assert(id==42);return 2 end
GetNumQuestLogRewards=function() return 1 end
GetQuestLogChoiceInfo=function(i) return i==1 and "Usable helm" or "Unusable helm",123,1,2,i==1,106+i end
GetQuestLogRewardInfo=function() return "Guaranteed token",123,2,1,true,109 end
function C_Item.GetItemInfo(key)
  local id=tonumber(tostring(key):match("%d+"))
  return "Helm","item:"..id,2,20,1,"Armor","Cloth",1,"INVTYPE_HEAD",123,50
end
function GetInventoryItemLink() return "item:10" end
function GetItemStats(link)
  return link=="item:10" and {Agility=4,Stamina=4} or {Agility=8,Stamina=8}
end
local rows,id,title=M.visibleQuestRewards()
assert(id==42 and title=="Test quest" and #rows==3 and rows[1].id==107 and rows[3].kind=="reward")
cmd("rewards");assert(visible("Leveling +5.0") and visible("Reported unusable") and visible("Guaranteed token"))
tap("Usable helm","RightButton");assert(MRFCharacter.hub.wishes[107])
tap("Leveling ranking");assert(visible("PvP ranking"))
QuestFrameRewardPanel={IsShown=function() return true end}
GetQuestID=function() return 43 end
GetNumQuestChoices=function() return 1 end
GetNumQuestRewards=function() return 0 end
GetQuestItemInfo=function(kind,i) assert(kind=="choice" and i==1);return "Turn-in item",123,1,1,true,120 end
tap("Refresh");assert(visible("Turn-in item") and not visible("Guaranteed token"))
local inPvP=false
function IsInInstance() return inPvP,inPvP and "pvp" or "party" end
C_UIWidgetManager={
  GetTopCenterWidgetSetID=function() return 123 end,
  GetAllWidgetsBySetID=function() return {{widgetType=3,widgetID=8},{widgetType=0,widgetID=9},{widgetType=2,widgetID=10}} end,
  GetDoubleStatusBarWidgetVisualizationInfo=function() return {shownState=1,leftBarValue=300,rightBarValue=400,leftBarMax=1500} end,
  GetIconAndTextWidgetVisualizationInfo=function() return {state=0,text="Hidden objective"} end,
  GetStatusBarWidgetVisualizationInfo=function() return {shownState=1,barValue=20,barMax=80,text="Control point"} end,
}
assert(#M.visibleObjectives()==0)
inPvP=true
assert(#M.visibleObjectives()==2)
cmd("objectives");assert(visible("Control point") and not visible("Hidden objective"))
function UnitFullName() return "Tester","Realm" end
local combat={GetCombatName=function() return "Test fight" end,GetCombatTime=function() return 30 end,
              GetActor=function(_,container,key)
                if key=="Tester-Realm" then return {serial=container==1 and UnitGUID("player") or "Player-other",total=5000} end
              end}
local damage,healing=M.detailsPlayerTotals(combat)
assert(damage==5000 and healing==nil)
cmd("details recap");assert(visible("No readable Details segments"))
enabled.Details=true
Details={GetCurrentCombat=function() return combat end,GetCombatSegments=function() return {combat} end}
cmd("details recap");tap("Test fight");assert(visible("Personal damage") and visible("5.0k"))
tap("Back to Details segments");assert(visible("1 visible segments"))
""")
print("0.29.0 quest rewards, wishlist, objective visibility, and isolated Details totals passed.")

l=boot()
l.execute(ui7+"""
local itemData={
 [1]={"Old sword","INVTYPE_WEAPONMAINHAND",5,2},
 [2]={"Old shield","INVTYPE_SHIELD",4,5},
 [3]={"New two-hander","INVTYPE_2HWEAPON",12,5},
 [4]={"New ring","INVTYPE_FINGER",6,3},
 [5]={"Old ring","INVTYPE_FINGER",3,2},
 [6]={"Strong ring","INVTYPE_FINGER",8,8},
 [7]={"Off hand reward","INVTYPE_WEAPONOFFHAND",4,1},
}
local function id(link) return tonumber(tostring(link):match("%d+")) end
function C_Item.GetItemInfo(link)
  local n=id(link)
  local data=itemData[n]
  if data then return data[1],"item:"..n,2,20,1,"Weapon",nil,1,data[2],123,50 end
end
function GetItemStats(link)
 local data=itemData[id(link)]
 if data then return {Agility=data[3],Stamina=data[4]} end
end
local worn={[16]="item:1",[17]="item:2",[11]="item:5",[12]="item:6"}
function GetInventoryItemLink(_,slot) return worn[slot] end
local a=M.rewardComparison(3,"item:3","Agility",1)
assert(a.a==2.5 and a.b==1 and a.replaces=="Old sword + Old shield")
assert(a.changes:find("+3 Agility",1,true))
local ring=M.rewardComparison(4,"item:4","Agility",2)
assert(ring.replaces=="Old ring" and ring.b==4)
worn[16],worn[17]="item:3",nil
local check,reason=M.rewardComparison(7,"item:7","Agility",1)
assert(not check and reason:find("compatible"))
worn[16],worn[17]="item:1","item:2"
C_QuestLog={GetSelectedQuest=function() return 42 end,GetTitleForQuestID=function() return "Trip reward" end}
GetNumQuestLogChoices=function() return 2 end
GetQuestLogChoiceInfo=function(i) local n=i+2;return itemData[n][1],123,1,2,true,n end
cmd("rewards");tap("New two-hander")
assert(MRFCharacter.rewardPlan.picks[42].item==3)
tap("New ring");assert(MRFCharacter.rewardPlan.picks[42].item==4)
tap("Planned");tap("Trip reward","RightButton")
assert(not MRFCharacter.rewardPlan.picks[42])
tap("Settings");tap("Turn-in shortcut")
assert(MRFCharacter.rewardPlan.prompt and not MRFRewardPrompt:IsShown())
QuestFrameRewardPanel={IsShown=function() return true end}
GetQuestID=function() return 42 end
GetTitleText=function() return "Trip reward" end
GetNumQuestChoices=function() return 1 end
C_Timer.After=function(_,fn) fn() end
fire("QUEST_COMPLETE");assert(MRFRewardPrompt:IsShown())
fire("QUEST_FINISHED");assert(not MRFRewardPrompt:IsShown())
""")
print("0.30.0 two-slot rewards, ring choices, off-hand safety, reward plans and turn-in prompt passed.")

l=boot("C_QuestLog={}")
l.execute(ui7+"""
local qlog={{41,"Far reward",1},{42,"Near reward",1},{43,"Waypoint only",1},
            {44,"In progress",0},{45,"Failed quest",-1},{46,"Unplanned reward",1},
            {47,"Start marker only",1}}
function GetNumQuestLogEntries() return #qlog end
function GetQuestLogTitle(i)
  local q=qlog[i]
  return q[2],20,nil,false,false,q[3],nil,q[1]
end
function GetQuestUiMapID(id) return id==41 and 2 or 1 end
C_Map={GetBestMapForUnit=function() return 1 end,GetMapInfo=function(id)return {name="Zone "..id} end}
C_QuestLog.GetNextWaypoint=function() return 1,.9,.9 end
C_QuestLog.GetQuestsOnMap=function(map)
  if map==2 then return {{questID=41,x=.2,y=.3}} end
  return {{questID=42,x=.3,y=.4},{questID=46,x=.4,y=.4},{questID=47,x=.5,y=.5,isQuestStart=true}}
end
local picks=MRFCharacter.rewardPlan.picks
for _,q in ipairs(qlog) do
  if q[1]~=46 then picks[q[1]]={item=q[1]+100,title=q[2],itemName="Reward",kind="choice"} end
end
local result=M.plannedQuestStops(picks)
assert(result[42].ready and result[42].stop.x==.3)
assert(result[43].ready and not result[43].stop)
assert(result[47].ready and not result[47].stop)
assert(not result[44].ready and result[45].failed and not result[46])
assert(M.itinerarySave({name="Existing stop",map=2,x=.1,y=.3}))
cmd("turnins")
tap("Queue mapped")
local trip=MRFCharacter.itinerary.trips[1]
assert(#trip==3 and trip[1].name=="Existing stop" and trip[2].name=="Near reward" and trip[3].name=="Far reward")
tap("Queue mapped");assert(#trip==3)
local plotted
M.drawMap=function(points) plotted=points;return true end
tap("Near reward","RightButton")
assert(plotted[1].r.name=="Near reward")
cmd("turnins");tap("Itinerary");assert(MRFPanelItinerary:IsShown())
for i=1,15 do M.itinerarySaveMany({{name="Extra "..i,map=2,x=.1,y=.3}}) end
assert(#trip==12)
""")
off=boot('MRFCharacter={enabled={travel=false,quests=false}}')
off.execute(ui7+"""cmd("turnins");assert(MRFPanelQuestRewards:IsShown())""")
print("0.31.0 ready-only turn-ins, visible map pins, nearby ordering, duplicate limits and provider fallbacks passed.")

l=boot()
l.execute(ui7+"""
local observer,owner,packet,stopped
local reject=false
ShortestPathForever={API={
 JourneyState=function() return {owner=owner,busy=owner~=nil} end,
 ObserveStops=function(who,cb)
   assert(who=="MRF Itinerary")
   observer=cb
   return function() stopped=(stopped or 0)+1 end
 end,
 NavigateRoute=function(who,stops)
   if reject then return false end
   owner=who;packet=stops;return true
 end,
 Cancel=function(who) assert(who==owner);owner=nil end
}}
local function add(name,x) assert(M.itinerarySave({name=name,map=7,x=x,y=.3})) end
add("First point",.2);add("Second point",.3);add("Third point",.4)
local trip=MRFCharacter.itinerary.trips[1]
cmd("itinerary");tap("Launch")
assert(#packet==3)
observer("settled",1,packet[1],{owner=owner})
observer("arrived",1,packet[1],{owner="Other"})
observer("arrived",1,{title="First point",map=7,x=.9,y=.3},{owner=owner})
assert(not trip[1].visited)
observer("arrived",1,packet[1],{owner=owner})
assert(trip[1].visited)
local callback=observer
cmd("itinerary progress")
tap("Second point");assert(trip[2].visited)
tap("Launch");assert(#packet==1 and packet[1].title=="Third point" and stopped==1)
callback("arrived",3,packet[1],{owner=owner})
assert(not trip[3].visited)
observer("arrived",1,packet[1],{owner=owner})
assert(trip[3].visited)
local ok,message=M.launchItinerary()
assert(not ok and message:find("No unvisited"))
tap("Itinerary 1","RightButton");tap("Itinerary 1","RightButton")
assert(not trip[1].visited and not trip[2].visited and not trip[3].visited)
tap("Stop route");assert(not owner and stopped==2)
reject=true
assert(not M.launchItinerary() and stopped==3)
observer("arrived",1,packet[1],{owner="MRF Itinerary"});assert(not trip[3].visited)
""")
print("0.32.0 owner-scoped arrivals, manual progress, resume, reset and failed route cleanup passed.")

l=boot()
l.execute(ui7+"""
local tick,canceled
C_Timer.NewTicker=function(n,fn)
  assert(n==1 or n==5);tick=fn
  return {Cancel=function() canceled=true;tick=nil end}
end
local locked=false
function InCombatLockdown() return locked end
local function shown(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
  return false
end
assert(M.itinerarySave({name="Alpha stop",map=7,x=.2,y=.3}))
assert(M.itinerarySave({name="Beta stop",map=7,x=.4,y=.3}))
local who,current,index,pending
local journeyReads=0
ShortestPathForever={API={
 JourneyState=function() return {owner=who,busy=who~=nil,pending=pending} end,
 NavigateRoute=function(owner,stops) who=owner;current=stops;index=1;return true end,
 CurrentStop=function(owner) if owner==who then return index end end,
 Journey=function()
   journeyReads=journeyReads+1
   return {owner=who,goal={title="Restored destination"},secondsLeft=64.1}
 end,
}}
cmd("itinerary hud");assert(not tick and not MRFTripHUD)
tap("Travel HUD");assert(tick and not MRFTripHUD:IsShown())
who="Another addon";tick();assert(not MRFTripHUD:IsShown() and journeyReads==0)
who=nil
tap("Travel HUD");assert(MRFTripHUD:IsShown() and shown("Alpha stop") and shown("Saved itinerary"))
tap("Launch");assert(MRFTripHUD:IsShown() and shown("~1:05 to stop"))
index=2;pending=true;tick();assert(shown("Beta stop") and shown("Planning route") and not shown("~1:05"))
pending=false;tick();assert(shown("~1:05"))
local hud=MRFTripHUD.button
hud.scripts.OnClick(hud,"RightButton");assert(MRFTripHUD.height==27 and not shown("~1:05"))
hud.scripts.OnClick(hud,"RightButton");assert(MRFTripHUD.height==48)
locked=true;fire("PLAYER_REGEN_DISABLED");assert(not MRFTripHUD:IsShown())
locked=false;fire("PLAYER_REGEN_ENABLED");assert(MRFTripHUD:IsShown())
hud.scripts.OnClick(hud,"LeftButton");assert(shown("Saved itinerary progress"))
cmd("itinerary hud");tap("Travel HUD");assert(tick and not MRFTripHUD:IsShown())
tap("Travel HUD");assert(canceled and not tick and not MRFTripHUD:IsShown())
""")
print("0.33.0 opt-in itinerary HUD, current stop, owner guards, ETA, folding and combat visibility passed.")

l=boot()
l.execute(ui7+"""
local lastAlpha
local paint=M.paint
M.paint=function(texture,r,g,b,a) lastAlpha=a;paint(texture,r,g,b,a) end
local function visible(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
  return false
end
cmd("kd");assert(not MRFKillDeathHUD)
tap("PvP HUD");assert(MRFKillDeathHUD:IsShown() and lastAlpha==0 and visible("K 0"))
assert(visible("K/D —"))
M.statsKill("Player-2",nil)
assert(visible("K 1"))
function GetServerTime() return 1688 end
local t=GetServerTime()
C_DeathRecap={GetRecapEvents=function()
  return {{timestamp=t,overkill=0,sourceGUID="Player-2",sourceFlags=64}}
end}
C_Timer.After=function(_,fn) fn() end
M.statsDeath({active=true,start=GetTime()})
assert(visible("D 1") and visible("K/D 1.00"))
tap("Scope");assert(visible("K 1"))
tap("Scope");assert(visible("K 0") and visible("D 0"))
tap("Background");assert(lastAlpha==.35)
tap("Counters");tap("Current streak")
assert(visible("St 0"))
tap("Unattributed deaths");assert(visible("Unk 0"))
assert(MRFCharacter.kdHUD.show.streak and MRFCharacter.kdHUD.show.unknown)
tap("Display");tap("PvP HUD");assert(not MRFKillDeathHUD:IsShown())
cmd("itinerary");tap("Names")
local field
for _,frame in ipairs(frames) do
  if frame.parent==MRFPanelItinerary and frame.kind=="EditBox" then field=frame;break end
end
field:SetText("  Coast trip  ");tap("Save name")
assert(MRFCharacter.itinerary.names[1]=="Coast trip")
tap("Trip");assert(visible("Coast trip"))
cmd("itinerary");tap("Names");field:SetText(" ");tap("Save name")
assert(not MRFCharacter.itinerary.names[1])
""")
off=boot('MRFCharacter={enabled={pvp=false}}')
off.execute(ui7+"""cmd("kd");assert(not MRFKillDeathHUD and not M.kdOpen)""")
print("0.34.0 transparent PvP HUD, live kills and deaths, scope, counter choices and itinerary names passed.")

l=boot()
l.execute(ui7+"""
local kind="none"
function IsInInstance() return kind~="none",kind end
local reads,kills=0,4
C_PvP={GetScoreInfoByPlayerGuid=function(guid)
  assert(guid==UnitGUID("player"))
  reads=reads+1
  return {killingBlows=kills,deaths=2,honorableKills=8,damageDone=12500,faction=0}
end}
local function shown(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
  return false
end
cmd("kd");tap("PvP HUD");assert(shown("K 0"))
kind="pvp";fire("PLAYER_ENTERING_WORLD")
assert(reads==0 and shown("K 0"))
tap("Mode");assert(shown("KB 4") and shown("K/D 2.00"))
kills=5
fire("UPDATE_BATTLEFIELD_SCORE");assert(shown("KB 5") and shown("K/D 2.50"))
tap("Match counters");tap("Honorable kills");tap("Damage");tap("Healing")
assert(shown("HK 8") and shown("Dmg 12.5k") and shown("Heal ?"))
assert(MRFCharacter.kdHUD.show.k and not MRFCharacter.kdHUD.show.hk)
kind="none";fire("PLAYER_ENTERING_WORLD")
assert(shown("K 0") and not shown("KB 5"))
tap("Display");tap("Mode")
assert(not MRFKillDeathHUD:IsShown())
kind="arena";fire("PLAYER_ENTERING_WORLD");assert(MRFKillDeathHUD:IsShown())
C_PvP=nil
function UnitFullName() return "Twin","Home" end
function GetNumBattlefieldScores() return 2 end
local other="Twin-Elsewhere"
function GetBattlefieldScore(i)
  if i==1 then return other,99,50,0,nil,0 end
  return "Twin-Home",3,4,1,nil,0
end
assert(M.currentMatchScore().blows==3)
other="Twin"
function UnitFullName() return "Twin" end
assert(not M.currentMatchScore())
fire("UPDATE_BATTLEFIELD_SCORE");assert(shown("KB ?") and not shown("KB 5"))
""")
print("0.35.0 scoreboard mode, separate counter sets, instance transitions, exact player identity and missing data passed.")

l=boot()
l.execute(ui7+"""
local kind,winner,now,blows="pvp",nil,1800,3
local timers={}
C_Timer.After=function(t,fn) if t==15 then timers[#timers+1]=fn end end
function IsInInstance() return kind~="none",kind end
function GetBattlefieldWinner() return winner end
function GetServerTime() return now end
function GetBattlefieldInstanceRunTime() return 120000 end
function GetRealZoneText() return "Warsong Gulch" end
C_PvP={GetScoreInfoByPlayerGuid=function()
  return {killingBlows=blows,deaths=2,honorableKills=8,faction=0}
end}
local function shown(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
  return false
end
local matches=MRFCharacter.pvp.matches
cmd("kd");tap("PvP HUD");tap("After-match recap")
tap("Mode");tap("Mode")
fire("UPDATE_BATTLEFIELD_SCORE");assert(#matches==0 and shown("KB 3"))
winner=0;fire("PVP_MATCH_COMPLETE")
blows=4;fire("UPDATE_BATTLEFIELD_SCORE")
assert(#matches==1 and matches[1].won and matches[1].blows==4)
kind="none";fire("PLAYER_ENTERING_WORLD")
assert(#timers==1 and shown("KB 4") and shown("Win"))
cmd("lastmatch");assert(MRFPanelBattle:IsShown() and shown("Warsong Gulch") and shown("Final blows    •    4"))
timers[1]();assert(not MRFKillDeathHUD:IsShown())
kind,winner,now,blows="pvp",1,2400,7
fire("PLAYER_ENTERING_WORLD");fire("PVP_MATCH_COMPLETE")
assert(#matches==2 and matches[1].blows==7 and not matches[1].won and matches[2].blows==4)
kind="none";fire("PLAYER_ENTERING_WORLD");assert(shown("KB 7"))
kind,winner="arena",nil;fire("PLAYER_ENTERING_WORLD")
timers[2]();assert(MRFKillDeathHUD:IsShown())
""")
print("0.36.0 finished recap, delayed expiry, repeated map history and latest match inspection passed.")

l=boot()
l.execute(ui7+"""
local function shown(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
  return false
end
local history=MRFCharacter.pvp.matches
history[1]={area="Gulch",when="Later",won=true,blows=99,duration=600}
local selected={area="Gulch",when="Selected",won=false,blows=9,deaths=3,duration=600}
history[2]=selected
history[3]={area="Basin",when="Other",won=true,blows=33,deaths=8,duration=600}
history[4]={area="Gulch",when="Older",won=true,blows=6,deaths=2,duration=300}
history[5]={area="Gulch",when="Older still",won=false,blows=15,duration=900}
history[6]={area="Gulch",when="Untimed",won=false,blows=10,deaths=5}
local raw=M.compareMatch(selected,3,false,false)
assert(raw.n==3 and raw.wins==1 and raw.values.blows.prior==31/3 and raw.values.deaths.count==2)
local timed=M.compareMatch(selected,3,true,false)
assert(timed.values.blows.prior==10.5 and timed.values.blows.delta==-1.5 and timed.values.blows.count==2)
assert(timed.values.deaths.prior==4 and timed.values.deaths.count==1)
assert(not timed.values.damage.actual and not timed.values.damage.prior)
local all=M.compareMatch(selected,2,false,true)
assert(all.n==2 and all.wins==2 and all.values.blows.prior==19.5)
cmd("battle");tap("Selected");tap("Compare recent games")
assert(shown("Gulch") and shown("Change -1.3"))
tap("View");assert(shown("Change -1.5"))
tap("Baseline","RightButton");assert(shown("Last 5 games"))
tap("Baseline");assert(shown("Last 10 games"))
cmd("matchcompare");assert(shown("Final blows    •    99.0"))
""")
print("0.37.0 earlier-only samples, weighted rates, missing fields, map scope and comparison navigation passed.")

l=boot('MRFCharacter={enabled={pvp=false}}')
l.execute(ui7+"""
local function shown(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
  return false
end
C_Map={GetBestMapForUnit=function() return 1 end}
GetCoinTextureString=nil
C_Item.GetItemInfo=function() end
local turnIn={map=1,x=.2,y=.3,name="Saved turn-in",zone="City"}
M.readyQuestTurnIns=function()
  return {{id=54,title=turnIn.name,pick={itemName="Ring"},stop=turnIn},
    {id=55,title="Unmapped quest",pick={itemName="Cape"}}}
end
M.packShortages=function() return {[41]=9,[42]=1,[43]=4,[44]=1},1 end
M.transferPlan=function()
  return {{id=41,want=9,left=6,lines={}},{id=43,want=4,left=0,lines={}}}
end
M.supplyMerchants=function()
  return {
    {map=1,x=.3,y=.4,name="Low stock",zone="City",
     offers={{id=41,name="Thread",price=1,bundle=5,left=5}}},
    {map=2,x=.3,y=.4,name="Far shop",zone="Other",
     offers={{id=41,name="Thread",price=1,bundle=5,left=-1}}},
    {map=1,x=.5,y=.6,name="Local shop",zone="City",
     offers={{id=41,name="Thread",price=100,bundle=5,left=-1},{id=42,name="Lye",price=25,bundle=1,left=2},
             {id=44,name="Specimen",price=25,bundle=1,left=2,reason="Special cost"}}}
  }
end
local trip=MRFCharacter.itinerary.trips[1]
assert(M.itinerarySave(turnIn))
for i=1,11 do assert(M.itinerarySave({map=1,x=.8,y=.8,name="Previous "..i})) end
local head=trip[1]
local sent
M.navigateStop=function(p) sent=p end
cmd("errands")
assert(MRFPanelErrands:IsShown() and shown("2 ready turn-ins") and shown("1 awaiting item counts"))
tap("Turn-ins");assert(shown("No visible turn-in pin"))
tap("Saved turn-in","RightButton");assert(sent==turnIn)
tap("Saved turn-in");tap("Supplies")
assert(shown("200c for 10") and shown("Local shop") and not shown("Far shop") and not shown("Low stock"))
assert(shown("Covered by recorded") and shown("No qualifying saved merchant"))
tap("Stage vendors");assert(shown("2 staged"))
tap("Lye");assert(shown("1 staged"));tap("Stage vendors")
tap("Route");assert(shown("2 supply goals") and shown("2 staged"))
assert(shown("0 new") and shown("1 already saved") and shown("1 will stay staged"))
assert(shown("Staged supply estimate: 225c"))
local actualPins
M.drawMap=function(pins) actualPins=pins;return true end
tap("Map staged")
assert(#trip==12 and #actualPins==2 and actualPins[1].r.layer=="Q" and actualPins[2].r.layer=="S")
assert(actualPins[2].r.detail:find("225c",1,true))
cmd("errands")
tap("Add to trip");assert(#trip==12 and trip[1]==head and shown("1 staged") and not shown(turnIn.name))
table.remove(trip)
tap("Refresh");assert(shown("1 new") and shown("0 will stay staged"))
tap("Add to trip");assert(#trip==12 and trip[12].name=="Local shop" and shown("No stops staged"))
""")
off=boot('MRFCharacter={enabled={travel=false,pack=false,quests=false}}')
off.execute(ui7+"""cmd("errands");assert(MRFPanelErrands:IsShown());tap("Route");assert(not M.itinerarySaveMany)""")
print("0.38.0 Errands with PvP off, stock-aware quotes, vendor deduplication, partial capacity and disabled providers passed.")

l=boot('MRFCharacter={enabled={pvp=false}}')
l.execute(ui7+"""
local function shown(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
  return false
end
local x,carried,stock,cash,shift=.4,2,-1,200,false
function IsShiftKeyDown() return shift end
function UnitName(unit) if unit=="npc" then return "Trip merchant" end end
function GetMoney() return cash end
GetCoinTextureString=nil
C_Map={GetBestMapForUnit=function() return 2 end,
       GetPlayerMapPosition=function() return {GetXY=function() return x,.5 end} end,
       GetMapInfo=function() return {name="Test zone"} end}
C_Item.GetItemCount=function(id,bank) assert(bank==false);return carried end
C_Item.GetItemInfo=function() return "Thread" end
C_MerchantFrame={GetNumItems=function() return 1 end,GetItemInfo=function()
  return {itemID=107,name="Thread",price=125,stackCount=5,numAvailable=stock,isPurchasable=true,hasExtendedCost=false}
end}
MRFCharacter.pack.targets[107]=10
local vendor={map=2,x=.4,y=.5,name="Trip merchant",zone="Test zone",when="Earlier",
  offers={{id=107,name="Thread",price=100,bundle=5,left=-1}}}
M.supplyMerchants=function() return {vendor} end
cmd("errands");tap("Supplies");tap("Thread");tap("Route")
shift=true;tap("Trip merchant");shift=false
assert(MRFPanelTripShopping:IsShown() and shown("200c saved estimate"))
MRFPanelTripShopping:Hide()
cmd("errands");tap("Add to trip")
local trip=MRFCharacter.itinerary.trips[1]
assert(#trip==1 and trip[1].shopping[107].qty==10 and trip[1].shopping[107].cost==200)
MRFPanelErrands:Hide()
cmd("trip shopping");assert(shown("1 item    •") and shown("200c saved estimate"));tap("Trip merchant")
x=.8;fire("MERCHANT_SHOW");assert(shown("Still need 8") and not shown("Live total"))
x=.4;fire("MERCHANT_UPDATE");assert(shown("Live total") and shown("250c for 10") and shown("Need 50c more"))
stock=5;fire("MERCHANT_UPDATE");assert(shown("Partial live quote") and shown("Stock cannot cover"))
stock=-1;carried=7;fire("BAG_UPDATE_DELAYED");assert(shown("125c for 5") and not shown("Need 50c more"))
cash=80;fire("PLAYER_MONEY");assert(shown("Need 45c more"))
carried=10;fire("BAG_UPDATE_DELAYED");assert(shown("Goal met in bags"))
carried=5;fire("MERCHANT_CLOSED");assert(shown("Still need 5") and not shown("Live total"))
MRFPanelTripShopping:Hide()
cmd("itinerary progress");shift=true;tap("Trip merchant");shift=false
assert(MRFPanelTripShopping:IsShown() and not trip[1].visited)
MRFPanelTripShopping:Hide()
trip[1].visited=true
vendor.offers[1].price=110
cmd("errands");tap("Supplies");tap("Thread");tap("Route");tap("Add to trip")
assert(#trip==1 and trip[1].visited and trip[1].shopping[107].cost==110 and trip[1].shopping[107].qty==5)
""")
off=boot('MRFCharacter={enabled={travel=false,pack=false}}')
off.execute(ui7+"""cmd("trip shopping");assert(MRFPanelTripShopping:IsShown())""")
restored=boot("""MRFCharacter={enabled={pack=false},itinerary={active=2,trips={{},
  {{map=2,x=.4,y=.5,name='Saved vendor',zone='Test zone',shopping={
    [107]={name='Thread',need=3,qty=5,cost=110}}}},{}},names={[2]='Supply loop'}}}""")
restored.execute(ui7+"""cmd("trip shopping");tap("Saved vendor");assert(MRFPanelTripShopping:IsShown())""")
print("0.39.0 saved vendor shopping, reload, distinct merchants, live changes, budget, and revising an existing stop passed.")

l=boot('C_QuestLog={}; MRFCharacter={enabled={pvp=false}}')
l.execute(ui7+"""
local function shown(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
  return false
end
local active,ready,carried,flag=true,true,2,false
function GetNumQuestLogEntries() return active and 1 or 0 end
function GetQuestLogTitle()
  return "Quest delivery",20,nil,false,false,ready and 1 or 0,nil,12
end
function GetQuestUiMapID() return 1 end
C_QuestLog.GetQuestsOnMap=function() return {{questID=12,x=.25,y=.4}} end
C_QuestLog.IsQuestFlaggedCompleted=function(id) return id==12 and flag end
C_Map={GetBestMapForUnit=function() return 1 end,GetMapInfo=function() return {name="City"} end}
C_Item.GetItemCount=function() return carried end
local vendor={map=1,x=.2,y=.3,name="Supply stop",zone="City",
  shopping={[42]={name="Thread",need=6,qty=6,cost=12}}}
local old={map=1,x=.25,y=.4,name="Quest delivery",zone="City"}
assert(M.itinerarySave(old))
assert(M.itinerarySave(vendor))
assert(M.itinerarySave({map=1,x=.6,y=.7,name="Flight stop",zone="City"}))
local trip=MRFCharacter.itinerary.trips[1]
trip[1].visited=true
trip[2].visited=true
MRFCharacter.pack.targets[42]=8
MRFCharacter.rewardPlan.picks[12]={title="Quest delivery",itemName="Reward",item=15,kind="choice"}
cmd("turnins");tap("Queue mapped");assert(#trip==3 and trip[1].questID==12 and trip[1].visited)
MRFPanelQuestRewards:Hide()
cmd("trip tasks")
assert(shown("2 open") and shown("Ready to turn in") and shown("1 short") and not shown("Flight stop"))
local plotted,route
M.drawMap=function(data) plotted=data end
M.navigateStop=function(stop) route=stop end
tap("Map open");assert(#plotted==2 and plotted[1].r.name=="Quest delivery")
tap("Supply stop","RightButton");assert(route==trip[2])
active=false
fire("QUEST_LOG_UPDATE");assert(shown("Turn-in unconfirmed") and not trip[1].questComplete)
flag=true
fire("QUEST_LOG_UPDATE");tap("Done");assert(shown("Quest completion confirmed"))
flag=false
fire("QUEST_TURNED_IN",12);assert(trip[1].questComplete and shown("Turn-in recorded"))
carried=8;fire("BAG_UPDATE_DELAYED");assert(shown("1 goal met in bags") and shown("2 done"))
tap("All stops");assert(shown("Flight stop") and shown("Travel only"))
carried=nil;fire("BAG_UPDATE_DELAYED")
tap("Open");assert(shown("1 untracked or unknown") and not shown("Quest delivery"))
carried=2;active=true;ready=true
cmd("turnins");tap("Queue mapped")
assert(#trip==3 and trip[1].visited and not trip[1].questComplete)
MRFPanelQuestRewards:Hide()
cmd("trip tasks");assert(shown("Ready to turn in"))
tap("Supply stop");assert(MRFPanelTripShopping:IsShown())
""")
off=boot("""MRFCharacter={enabled={pack=false,quests=false},itinerary={active=1,trips={{{
  map=1,x=.1,y=.1,name='Quest',zone='City',questID=102,visited=true},{
  map=1,x=.2,y=.3,name='Vendor',zone='City',shopping={[42]={need=2,cost=1,qty=2}}}},{},{}}}}""")
off.execute(ui7+"""
local pins
M.drawMap=function(points) pins=points end
cmd("trip tasks");tap("Map open")
assert(MRFPanelTripTasks:IsShown() and #pins==2)
assert(pins[1].r.detail:find("Enable Quest Desk",1,true) and pins[2].r.detail:find("Enable Bag Desk",1,true))
""")
print("0.40.0 Trip Tasks, legacy stop upgrades, quest proof, repeatable reset, carried goals, map and optional modules passed.")

l=boot('MRFCharacter={enabled={pvp=false}}')
l.execute(ui7+"""
local function shown(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
  return false
end
local have={[51]=1,[52]=1}
local shift,combat=false,false
local zone=1
function IsShiftKeyDown() return shift end
function InCombatLockdown() return combat end
C_Map={GetBestMapForUnit=function() return zone end}
C_Item.GetItemCount=function(id) return have[id] end
local function stop(name,map,id)
  return {map=map,x=.3,y=.4,name=name,zone="Test zone",shopping={[id]={need=5,qty=5,cost=1}}}
end
local far=stop("Far supplies",2,51)
local close=stop("Local supplies",1,52)
local unknown=stop("Retired goal",1,53)
assert(M.itinerarySave(unknown) and M.itinerarySave(far) and M.itinerarySave(close))
local trip=MRFCharacter.itinerary.trips[1]
trip[3].visited=true
MRFCharacter.pack.targets={[51]=5,[52]=5}
local tick,interval,cancels
C_Timer.NewTicker=function(n,fn)
  tick,interval=fn,n
  return {Cancel=function() cancels=(cancels or 0)+1 end}
end
cmd("itinerary hud");tap("Travel HUD");tap("Travel HUD");tap("Travel HUD")
assert(interval==5 and cancels==1 and MRFTripHUD:IsShown())
assert(shown("Local supplies") and shown("2 open") and shown("1 to check"))
tap("Task order");assert(shown("Far supplies"))
tap("Task order");zone=2;fire("ZONE_CHANGED_NEW_AREA");assert(shown("Far supplies"))
zone=1;fire("ZONE_CHANGED_NEW_AREA");assert(shown("Local supplies"))
local routed
M.navigateStop=function(p) routed=p end
local hud=MRFTripHUD.button
shift=true;hud.scripts.OnClick(hud,"LeftButton");shift=false
assert(routed==trip[3] and not MRFPanelTripTasks)
hud.scripts.OnClick(hud,"LeftButton");assert(MRFPanelTripTasks:IsShown())
MRFPanelTripTasks:Hide()
hud.scripts.OnClick(hud,"RightButton");assert(MRFTripHUD.height==27)
hud.scripts.OnClick(hud,"RightButton");assert(MRFTripHUD.height==48)
combat=true;fire("PLAYER_REGEN_DISABLED");assert(not MRFTripHUD:IsShown())
combat=false;fire("PLAYER_REGEN_ENABLED");assert(MRFTripHUD:IsShown())
have[51],have[52]=5,5;fire("BAG_UPDATE_DELAYED")
assert(shown("Retired goal") and shown("0 open"))
MRFCharacter.pack.targets[53]=5;have[53]=5;tick()
assert(not MRFTripHUD:IsShown())
tap("Show completed trips");assert(shown("Trip tasks complete"))
have[52]=0;fire("BAG_UPDATE_DELAYED")
assert(shown("Local supplies") and shown("1 open"))
cmd("itinerary");tap("Itinerary 1");assert(not MRFTripHUD:IsShown())
cmd("itinerary hud");tap("Travel HUD");assert(not MRFTripHUD:IsShown() and cancels==2)
""")
print("0.41.0 Open tasks HUD, map and itinerary priority, controls, visibility, and refresh behavior passed.")

l=boot('MRFCharacter={enabled={pvp=false}}')
l.execute(ui7+"""
local function shown(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
  return false
end
local stock=0
C_Item.GetItemCount=function() return stock end
C_Map={GetBestMapForUnit=function() return 1 end}
MRFCharacter.pack.targets[107]=5
M.questLogEntry=function(id)
  if id==1 then return {ready=true} end
  if id==2 then return {ready=false} end
  if id==4 then return {failed=true} end
end
local function save(name,map,x,quest,shopping)
  assert(M.itinerarySave({name=name,map=map,x=x,y=.4,zone="Zone "..map,questID=quest,shopping=shopping}))
end
save("Far vendor",2,.1,nil,{[107]={qty=5,cost=100,need=5}})
save("Local turn-in",1,.2,1)
save("Local vendor",1,.2,nil,{[107]={qty=5,cost=90,need=5}})
save("Still questing",1,.3,2)
save("Unknown turn-in",1,.4,3)
save("Failed turn-in",1,.5,4)
save("Travel only",1,.6)
local trip=MRFCharacter.itinerary.trips[1]
trip[1].visited=true
local owner,observer,packet,launched,reject
ShortestPathForever={API={
  JourneyState=function() return {owner=owner,busy=owner~=nil} end,
  ObserveStops=function(_,cb) observer=cb end,
  NavigateRoute=function(who,points)
    if reject then return false end
    owner,packet=who,points
    launched=(launched or 0)+1
    return true
  end,
  CurrentStop=function() return 1 end
}}
cmd("itinerary hud");tap("Travel HUD")
MRFPanelItinerary:Hide()
cmd("trip route")
assert(shown("2 route destinations") and shown("1.  Far vendor") and shown("2.  Local turn-in"))
assert(not shown("Local vendor") and not shown("Still questing") and not shown("Unknown turn-in") and not shown("Travel only"))
tap("Route order");assert(shown("1.  Local turn-in"))
tap("Include checks");assert(shown("3 route destinations") and shown("Unknown turn-in") and not shown("Failed turn-in"))
local plotted
M.drawMap=function(points) plotted=points end
tap("Map route");assert(#plotted==3 and plotted[1].r.name=="Local turn-in")
tap("Include checks")
owner="OpenXP";tap("Start tasks");assert(not packet and owner=="OpenXP" and MRFPanelTripTasks:IsShown())
owner=nil;reject=true;tap("Start tasks");assert(not packet and MRFPanelTripTasks:IsShown())
reject=false;tap("Start tasks")
assert(not MRFPanelTripTasks:IsShown() and #packet==2 and launched==1 and packet[1].title=="Local turn-in")
observer("arrived",1,packet[1],{owner="Other"});assert(not trip[2].visited and not trip[3].visited)
observer("arrived",1,packet[1],{owner=owner})
assert(trip[2].visited and trip[3].visited and not trip[2].questComplete)
assert(#trip==7 and trip[1].name=="Far vendor" and trip[4].name=="Still questing")
fire("PLAYER_ENTERING_WORLD");assert(shown("1 / 2 reached"))
cmd("trip route");assert(shown("2 route destinations"))
stock=5;fire("BAG_UPDATE_DELAYED");assert(shown("1 route destinations"))
fire("QUEST_TURNED_IN",1);assert(shown("No destinations to route"))
tap("Start tasks");assert(launched==1 and owner=="MRF Itinerary")
""")
print("0.42.0 task route preview, filtering, mixed errands, grouped arrivals, ownership, and progress passed.")

l=boot()
l.execute(ui7+"""
local function has(parent,text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame.parent==parent and frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
  return false
end
local db,prefs=MRFCharacter.pvp,MRFCharacter.hudAlerts
local showAura=true
local ids={target="Player-2",focus="Player-2",nameplate1="Player-2",nameplate2="Player-3",nameplate3="Player-4"}
local names={["Player-2"]="VeryLongHunterName",["Player-3"]="Ambusher",["Player-4"]="Cloud"}
local levels={["Player-2"]=48,["Player-3"]=-1}
local levelCalls={}
RAID_CLASS_COLORS={HUNTER={r=.6,g=.9,b=.3},ROGUE={r=1,g=.9,b=.4}}
function UnitGUID(u) return ids[u] end
function UnitIsPlayer(u) return ids[u]~=nil end
function UnitCanAttack() return true end
function UnitIsUnit(u) return u=="nameplate1target" or u=="nameplate2target" or u=="nameplate3target" end
function UnitFullName(u) return names[ids[u]],"Realm" end
function UnitClass(u)
  if ids[u]=="Player-2" then return "Hunter","HUNTER" end
  if ids[u]=="Player-3" then return "Rogue","ROGUE" end
end
function UnitLevel(u)
  local id=ids[u]
  if id then levelCalls[id]=(levelCalls[id] or 0)+1;return levels[id] end
end
C_UnitAuras={GetAuraDataByIndex=function(_,i,filter)
  if showAura and i==1 and filter=="HARMFUL" then return {name="Test curse",icon=17,dispelName="Curse"} end
end}
db.alerts=true
db.rivals["Player-2"]={name="VeryLongHunterName",star=true}
M.refreshPvP()
local strip=MRFPvPWarning
assert(has(strip,"3 visible") and has(strip,"+1 more") and has(strip,"Test curse"))
assert(has(strip,"ClassIcon_HUNTER") and has(strip,"Lv 48") and has(strip,"Hunter"))
assert(has(strip,"UI-RaidTargetingIcon_8") and has(strip,"Rogue") and not has(strip,"Cloud"))
assert(levelCalls["Player-2"]==1 and #db.threatLog==3)
prefs.attackerRows=3
M.refreshPvP()
assert(has(strip,"Lv ?") and has(strip,"Unknown class") and not has(strip,"+1 more") and #db.threatLog==3)
strip.scripts.OnMouseUp(strip,"LeftButton");assert(MRFPanelRadar:IsShown())
tap("Threat history")
MRFPanelRadar:Hide()
cmd("alerts");tap("PvP");tap("Attacker detail rows");assert(prefs.attackerRows==0)
assert(has(strip,"3 visible") and has(strip,"Test curse") and not has(strip,"Lv 48"))
prefs.pressure=5;prefs.marked=false
M.refreshPvP()
assert(has(strip,"Harmful effect") and not has(strip,"3 visible"))
showAura=false;M.refreshPvP();assert(not strip:IsShown())
prefs.marked=true;M.refreshPvP();assert(has(strip,"Nemesis targeting you"))
db.alerts=false;M.refreshPvP();assert(not strip:IsShown())
""")

l=boot()
l.execute(ui7+"""
local owner,locked=nil,false
function InCombatLockdown() return locked end
local stop={name="Vendor",map=1,x=.3,y=.4,shopping={[51]={need=3,qty=3,cost=5}}}
C_Item.GetItemCount=function() return 0 end
MRFCharacter.pack.targets[51]=3
assert(M.itinerarySave(stop))
local function start()
  for _,f in ipairs(frames) do
    if f:IsVisible() and rawget(f,"text")=="Start tasks" then return f end
  end
end
cmd("trip route");assert(start().enabled==false)
ShortestPathForever={API={
  JourneyState=function() return {busy=owner~=nil,owner=owner} end,
  NavigateRoute=function() return true end
}}
local panel=MRFPanelTripTasks
panel.scripts.OnUpdate(panel,1);assert(start().enabled)
owner="Another addon";panel.scripts.OnUpdate(panel,1);assert(start().enabled==false)
owner=nil;locked=true;fire("PLAYER_REGEN_DISABLED");assert(start().enabled==false)
locked=false;fire("PLAYER_REGEN_ENABLED");assert(start().enabled)
""")
print("0.43.0 PvP attacker icons, levels, alias deduplication, compact controls, and route preflight passed.")

l=boot('MRFCharacter={enabled={pvp=false}}')
l.execute(ui7+"""
local function has(parent,text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    local owner=rawget(frame,"parent")
    if (owner==parent or type(owner)=="table" and rawget(owner,"parent")==parent)
      and frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
  return false
end
local x,stock,cash,reads=.4,-1,300,0
local carried={}
function UnitName(unit) if unit=="npc" then return "Supply vendor" end end
function GetMoney() return cash end
GetCoinTextureString=nil
C_Map={GetBestMapForUnit=function() return 2 end,
       GetPlayerMapPosition=function() return {GetXY=function() return x,.5 end} end,
       GetMapInfo=function() return {name="Test zone"} end}
C_Item.GetItemCount=function(id,bank) assert(bank==false);return carried[id] or 1 end
C_Item.GetItemInfo=function(id) return "Item "..id end
C_MerchantFrame={GetNumItems=function() reads=reads+1;return 4 end,GetItemInfo=function(i)
  return {itemID=106+i,name="Item "..(106+i),price=100,stackCount=5,numAvailable=stock,
    isPurchasable=true,hasExtendedCost=false}
end}
local shopping={}
for id=107,110 do
  MRFCharacter.pack.targets[id]=5
  shopping[id]={name="Item "..id,need=4,qty=5,cost=100}
end
local stop={map=2,x=.4,y=.5,name="Supply vendor",zone="Test zone",shopping=shopping}
assert(M.itinerarySave(stop))
fire("MERCHANT_SHOW")
assert(not MRFMerchantHUD and reads==0)
cmd("trip shopping hud");tap("Merchant HUD")
local hud=MRFMerchantHUD
assert(hud:IsShown() and has(hud,"4 left") and has(hud,"+1 more") and has(hud,"Need 100c more"))
tap("Merchant HUD");assert(not hud:IsShown())
tap("Merchant HUD");assert(hud:IsShown())
MRFPanelTripShopping:Hide()
hud.scripts.OnMouseUp(hud,"LeftButton")
assert(MRFPanelTripShopping:IsShown())
local before=reads
carried[107]=5;cash=250;fire("BAG_UPDATE_DELAYED")
assert(hud:IsShown() and has(hud,"3 left") and not has(hud,"Item 107") and has(hud,"Need 50c more"))
assert(reads==before+1)
hud.scripts.OnMouseUp(hud,"RightButton")
assert(hud.height==27 and not has(hud,"Need 50c more"))
hud.scripts.OnMouseUp(hud,"RightButton")
assert(hud.height>27 and has(hud,"Item 108"))
stock=1;fire("MERCHANT_UPDATE")
assert(has(hud,"No live quotes available") and has(hud,"Stock cannot cover the goal"))
for id=108,110 do carried[id]=5 end
fire("BAG_UPDATE_DELAYED");assert(has(hud,"Tracked goals met in bags") and has(hud,"0 left"))
x=.8;before=reads;fire("MERCHANT_UPDATE");assert(not hud:IsShown() and reads==before)
x=.4;fire("MERCHANT_UPDATE");assert(hud:IsShown())
cmd("itinerary");tap("Itinerary 1");assert(not hud:IsShown())
tap("Itinerary 2");tap("Itinerary 3");assert(hud:IsShown())
fire("MERCHANT_CLOSED");assert(not hud:IsShown())
""")

off=boot('MRFCharacter={enabled={pack=false},tripShoppingHUD={on=true}}')
off.execute(ui7+"""cmd("trip shopping hud");fire("BAG_UPDATE_DELAYED");assert(not MRFMerchantHUD)""")
print("0.44.0 compact merchant match, active trip, shared quotes, stock updates, controls and optional modules passed.")

l=boot('MRFCharacter={enabled={pvp=false}}')
l.execute(ui7+"""
local function shown(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
  return false
end
local now,locked,turns=10,false,0
function GetTime() return now end
function InCombatLockdown() return locked end
function UnitName(unit) if unit=="npc" then return "Page vendor" end end
GetCoinTextureString=nil
C_Map={GetBestMapForUnit=function() return 2 end,
  GetPlayerMapPosition=function() return {GetXY=function() return .4,.5 end} end,
  GetMapInfo=function() return {name="Test zone"} end}
local counts={[71]=1,[72]=5}
C_Item.GetItemCount=function(id) return counts[id] end
C_Item.GetItemInfo=function(id) return "Item "..id end
local items={71,72,71,73}
C_MerchantFrame={GetNumItems=function() return #items end,GetItemInfo=function(i)
  return {itemID=items[i],price=i==1 and 100 or 50,stackCount=5,numAvailable=-1,
    isPurchasable=true,hasExtendedCost=false}
end}
MERCHANT_ITEMS_PER_PAGE=2
MerchantFrame=CreateFrame("Frame","MerchantFrame",UIParent)
MerchantFrame.page=1
MerchantFrame.selectedTab=1
local button=CreateFrame("Button","MerchantItem1ItemButton",MerchantFrame)
function MerchantFrame_UpdateMerchantInfo()
  turns=turns+1
  local index=1+(MerchantFrame.page-1)*MERCHANT_ITEMS_PER_PAGE
  button.link="item:"..items[index]
end
local buyCalls=0
function BuyMerchantItem() buyCalls=buyCalls+1 end
local stop={map=2,x=.4,y=.5,name="Page vendor",zone="Test zone",shopping={}}
for id=71,73 do
  stop.shopping[id]={name="Item "..id,need=4,qty=5,cost=100}
  MRFCharacter.pack.targets[id]=5
end
assert(M.itinerarySave(stop))
fire("MERCHANT_SHOW")
cmd("trip shopping");tap("Page vendor")
assert(shown("Item 72") and shown("Item 73"))
tap("Hide filled");assert(not shown("Item 72") and shown("Item 73") and shown("Bag count unavailable"))
tap("Show all");assert(shown("Item 72"))
tap("Item 71")
assert(turns==1 and MerchantFrame.page==2 and MRFMerchantItemMarker:IsShown() and buyCalls==0)
assert(not MRFPanelTripShopping:IsShown())
MerchantFrame.page=1
MRFMerchantItemMarker.scripts.OnUpdate(MRFMerchantItemMarker,.1)
assert(not MRFMerchantItemMarker:IsShown())
locked=true;assert(not M.locateSupplyOffer(71,3) and turns==1);locked=false
MerchantFrame.selectedTab=2;assert(not M.locateSupplyOffer(71,3) and turns==1);MerchantFrame.selectedTab=1
items[3]=74;assert(not M.locateSupplyOffer(71,3) and turns==1);items[3]=71
cmd("trip shopping hud");tap("Merchant HUD");MRFPanelTripShopping:Hide()
tap("Item 71");assert(turns==2 and MRFMerchantItemMarker:IsShown() and buyCalls==0)
now=20;MRFMerchantItemMarker.scripts.OnUpdate(MRFMerchantItemMarker,.1);assert(not MRFMerchantItemMarker:IsShown())
MerchantFrame.page=1
MerchantFrame_UpdateMerchantInfo=nil
local ok,hint=M.locateSupplyOffer(71,3)
assert(not ok and hint:find("page 2",1,true) and MerchantFrame.page==1)
fire("MERCHANT_CLOSED");assert(not MRFMerchantHUD:IsShown())
""")
print("0.45.0 merchant quote selection, native item locator, compact rows, filtering and compatibility fallbacks passed.")

l=boot('MRFCharacter={enabled={pvp=false}}')
l.execute(ui7+"""
local function shown(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
  return false
end
C_Item.GetItemInfo=function(id) return "Material "..id end
C_Item.GetItemCount=function() return 2 end
MRFCharacter.pack.targets[81]=10
local saved=MRFCharacter.meter.saved
local source={zone="Barrens",id=123,name="Test creature",map=1,x=.4,y=.5,n=1,drops={[81]=4}}
saved[1]={title="Recent run",recordedZone="Barrens",elapsed=600,xp=3000,net=10000,
  items={{zone="Barrens",id=81,n=4}},mobs={source}}
saved[2]={title="No drops",recordedZone="Barrens",elapsed=1200,xp=2000,net=-30000,items={},mobs={}}
saved[3]={title="Old camp",elapsed=900,xp=1000,net=25000,items={},mobs={{zone="Durotar"}}}
saved[4]={title="Mixed old",elapsed=600,xp=100,net=100,items={{zone="Barrens"}},mobs={{zone="Durotar"}}}
saved[5]={title="Mixed new",recordedZone="Barrens",mixedZones=true,elapsed=900,xp=1,net=1,items={},mobs={}}
saved[6]={title="Short",recordedZone="Barrens",elapsed=59,xp=1,net=1,items={},mobs={}}
saved[7]={title="Unknown old",elapsed=600,xp=1,net=1,items={},mobs={}}
local _,groups,excluded=M.farmZoneStats(81)
local b=groups.Barrens
assert(excluded==4 and b.seconds==1800 and b.xpRate==10000 and b.goldRate==-4)
assert(b.quantity==4 and b.itemRate==8 and #b.runs==2 and groups.Durotar.legacy==1)
cmd("farm zones");assert(shown("10000 XP/h") and shown("4 runs excluded"))
tap("Gold");assert(shown("-4.00g net/h") and shown("10.00g net/h"))
tap("Materials");tap("Material 81")
assert(shown("8.0 items/h") and shown("60 min for 8"))
tap("Barrens");assert(shown("2 runs") and shown("Recent run") and not shown("Mixed old"))
local plotted
M.drawMap=function(points) plotted=points end
tap("Map stops")
assert(#plotted==1 and plotted[1].r.name=="Test creature")
cmd("farm zones 81");assert(shown("8.0 items/h"))
MRFPanelFarmZones:Hide()
local t,xp,zone=0,0,"First area"
function GetTime() return t end
function UnitXP() return xp end
function UnitXPMax() return 1000 end
function GetRealZoneText() return zone end
function GetMoney() return 1 end
cmd("meter");tap("Start")
t=90;xp=200;tap("Save run")
assert(saved[1].recordedZone=="First area" and saved[1].elapsed==90 and saved[1].xp==200 and not saved[1].mixedZones)
local _,after=M.farmZoneStats()
assert(after["First area"].xpRate==8000)
tap("Start")
zone="Second area";t=150;fire("ZONE_CHANGED_NEW_AREA")
zone="First area";t=170;fire("ZONE_CHANGED_NEW_AREA")
tap("Save run")
assert(saved[1].mixedZones)
local _,new=M.farmZoneStats()
assert(#new["First area"].runs==1)
""")
off=boot('MRFCharacter={enabled={pack=false}}')
off.execute(ui7+"""cmd("farm zones 81");assert(MRFPanelFarmZones:IsShown())""")
print("0.46.0 farm zone weighted rates, cross-zone exclusions, material estimates and recording passed.")

l=boot()
l.execute(ui7+"""
local function shown(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
  return false
end
local t,xp,cash,area=0,0,100,"West"
function GetTime() return t end
function UnitXP() return xp end
function UnitXPMax() return 1000 end
function GetMoney() return cash end
function GetRealZoneText() return area end
cmd("meter");tap("Start")
t,xp,cash=80,100,200
fire("PLAYER_XP_UPDATE")
fire("CHAT_MSG_LOOT","You receive loot: item:81x2.")
t,xp,cash,area=85,120,250,"East"
fire("ZONE_CHANGED_NEW_AREA")
t,xp,cash=145,240,650
fire("PLAYER_MONEY")
fire("CHAT_MSG_LOOT","You receive loot: item:81x3.")
t=150;tap("Pause")
t,xp,cash,area=250,270,1000,"Unrecorded"
fire("ZONE_CHANGED_NEW_AREA")
t,area=300,"West"
tap("Resume")
t,xp,cash=340,330,1050
fire("PLAYER_XP_UPDATE")
tap("Zones")
assert(shown("West") and shown("East") and shown("Unassigned transitions"))
tap("Save run")
local run=MRFCharacter.meter.saved[1]
local split=run.zoneBreakdown
assert(run.elapsed==190 and run.xp==300 and run.net==600 and run.mixedZones)
assert(split.areas.West.elapsed==120 and split.areas.West.xp==160 and split.areas.West.net==150)
assert(split.areas.East.elapsed==65 and split.areas.East.xp==120 and split.areas.East.net==400)
assert(split.unassigned.elapsed==5 and split.unassigned.xp==20 and split.unassigned.net==50)
assert(not split.areas.Unrecorded)
local _,groups,excluded=M.farmZoneStats(81)
assert(excluded==0 and groups.West.quantity==2 and groups.East.quantity==3)
assert(groups.West.xpRate==4800 and groups.West.seconds==120 and groups.East.seconds==65)
cmd("farm zones 81");tap("West");assert(shown("2.0 min here") and shown("160 XP"))
""")
restored=boot("""MRFCharacter={meter={saved={},pending={title="Older paused run",elapsed=300,xp=200,net=100,
  income=100,rep=0,kills=0,count=10,items={["81@West"]={id=81,n=10,zone="West"}},mobs={},factions={}}}}""")
restored.execute(ui7+"""
local t,xp,cash=0,200,100
function GetTime() return t end
function UnitXP() return xp end
function UnitXPMax() return 1000 end
function GetMoney() return cash end
function GetRealZoneText() return "West" end
cmd("meter");tap("Resume")
t,xp,cash=80,300,130
fire("PLAYER_XP_UPDATE")
fire("CHAT_MSG_LOOT","You receive loot: item:81x3.")
tap("Save run")
local run=MRFCharacter.meter.saved[1]
local _,groups=M.farmZoneStats(81)
assert(run.elapsed==380 and run.xp==300 and run.net==130 and run.count==13)
assert(run.zoneBreakdown.previous.elapsed==300 and groups.West.seconds==80 and groups.West.quantity==3)
assert(groups.West.xp==100 and groups.West.net==30)
""")
print("0.47.0 timed zone splits, repeat visits, pauses, uncertain boundaries and pre-upgrade receipts passed.")

local_data=boot()
local_data.execute(ui7+"""
local t,xp,cash,area=0,10,100,"West"
function GetTime() return t end
function UnitXP() return xp end
function UnitXPMax() return 1000 end
function GetMoney() return cash end
function GetRealZoneText() return area end
cmd("meter");tap("Start")
t,xp,cash=60,70,160
fire("PLAYER_MONEY")
t,xp,cash,area=65,nil,nil,"East"
fire("ZONE_CHANGED_NEW_AREA")
t,xp,cash=80,110,200
fire("PLAYER_MONEY")
t,xp,cash=140,170,260
fire("PLAYER_MONEY")
tap("Save run")
local split=MRFCharacter.meter.saved[1].zoneBreakdown
assert(split.unassigned.elapsed==5 and split.unassigned.xp==40 and split.unassigned.net==40)
assert(split.areas.East.elapsed==75 and split.areas.East.xp==60 and split.areas.East.net==60)
""")
print("0.47.0 delayed metric samples cannot assign pre-transition gains to the next zone.")

l=boot('MRFCharacter={enabled={pvp=false}}')
l.execute(ui7+"""
local function shown(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
  return false
end
local t,xp,cash,area,bags,max=0,0,100,"West",2,60
function GetTime() return t end
function UnitXP() return xp end
function UnitXPMax() return 1000 end
function GetMoney() return cash end
function GetRealZoneText() return area end
function GetMaxPlayerLevel() return max end
C_Item.GetItemCount=function() return bags end
C_Item.GetItemInfo=function(id) return "Material "..id end
MRFCharacter.pack.targets[81]=10
local db=MRFCharacter.meter
db.saved[1]={title="West baseline",recordedZone="West",elapsed=1800,xp=500,net=10000,
  items={{zone="West",id=81,n=3}},mobs={}}
cmd("pace");assert(shown("No active or paused session"))
tap("Session Meter");tap("Start")
cmd("pace 81");assert(db.paceItem==81 and shown("Collecting pace"))
t,xp,cash=60,200,300
fire("PLAYER_XP_UPDATE")
fire("CHAT_MSG_LOOT","You receive loot: item:81x2.")
M.refreshFarmPace()
assert(shown("12000 XP/h") and shown("~4 min to level") and shown("1.20g net/h"))
assert(shown("120.0 items/h") and shown("~4 min for 8 remaining") and shown("1000 XP/h"))
tap("Meter display")
assert(db.zonePace and MRFRunMeter:IsShown() and MRFRunMeter.height==95)
local title,lines=M.zonePaceHUD(true)
assert(title=="West" and #lines==0)
bags=10;M.refreshFarmPace();assert(shown("Goal met in bags"))
max=24;M.refreshFarmPace();assert(shown("Maximum level"));max=60
t,area=65,"East";fire("ZONE_CHANGED_NEW_AREA")
M.refreshFarmPace();assert(shown("Collecting pace") and shown("No saved baseline"))
t,area=70,"West";fire("ZONE_CHANGED_NEW_AREA")
M.refreshFarmPace();assert(shown("12000 XP/h"))
MRFPanelFarmPace:Hide()
cmd("meter");tap("Pause")
MRFPanelMeter:Hide()
cmd("pace");assert(shown("Resume to estimate time to level"))
tap("Meter display");assert(not db.zonePace and MRFRunMeter.height==141)
tap("Material");tap("Clear pinned material");assert(not db.paceItem and shown("Pin a material"))
""")
off=boot('MRFCharacter={enabled={meter=false}}')
off.execute(ui7+"""cmd("pace");assert(not MRFPanelFarmPace)""")
print("0.48.0 zone pace, saved comparisons, level and material estimates, paused runs and HUD modes passed.")

l=boot()
l.execute(ui7+"""
local function shown(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
  return false
end
local t,xp,cash,area=0,0,1000,"West"
function GetTime() return t end
function UnitXP() return xp end
function UnitXPMax() return 1000 end
function GetMoney() return cash end
function GetRealZoneText() return area end
cmd("pace 81");tap("Pace window");tap("Session Meter");tap("Start")
for second=10,360,10 do
  t=second
  xp=xp+(t<=60 and 20 or 10)
  cash=cash+(t<=60 and 5 or -2)
  if t==10 then fire("CHAT_MSG_LOOT","You receive loot: item:81x8.") end
  if t==100 then fire("CHAT_MSG_LOOT","You receive loot: item:81x2.") end
  fire("PLAYER_XP_UPDATE")
end
local recent,whole=M.liveRecentPace(81),M.liveZonePace(81)
assert(recent.seconds==300 and recent.xp==300 and recent.net==-60 and recent.quantity==2)
assert(recent.materialSeconds==300 and whole.seconds==360 and whole.xp==420 and whole.quantity==10)
cmd("pace");assert(shown("3600 XP/h") and shown("4200 XP/h") and shown("Whole-zone pace") and shown("24.0 items/h"))
tap("Meter display")
local header=M.zonePaceHUD(false)
assert(header:find("Recent",1,true))
cmd("pace 82")
t=370;fire("PLAYER_XP_UPDATE")
assert(M.liveRecentPace(82).materialSeconds==0)
t=380;fire("CHAT_MSG_LOOT","You receive loot: item:82x2.")
fire("PLAYER_XP_UPDATE")
t=430;fire("PLAYER_XP_UPDATE")
recent=M.liveRecentPace(82)
assert(recent.materialSeconds==60 and recent.quantity==2)
t,area=435,"East";fire("ZONE_CHANGED_NEW_AREA")
assert(M.liveRecentPace(82).seconds==0)
t=505;fire("PLAYER_XP_UPDATE")
assert(M.liveRecentPace(82).seconds==70)
t,area=510,"West";fire("ZONE_CHANGED_NEW_AREA")
assert(M.liveRecentPace(82).seconds==0 and M.liveZonePace(82).seconds==430)
MRFPanelFarmPace:Hide()
cmd("meter");tap("Pause")
t=900;tap("Resume")
assert(M.liveRecentPace(82).seconds==0 and M.liveZonePace(82).seconds==430)
""")
print("0.49.0 rolling recent pace, receipt windows, comparisons and zone and pause resets passed.")

l=boot('MRFCharacter={enabled={pvp=false}}')
l.execute(ui7+r"""
local function shown(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
  return false
end
local function saved(title,zone,tag,note,protected)
  return {title=title,elapsed=300,xp=2000,net=1000,count=0,income=1000,kills=0,rep=0,
    items={},mobs={},factions={},recordedZone=zone,farm=tag,note=note,protected=protected}
end
local db=MRFCharacter.meter
local a,b=saved("Long ridge","West","Ridge loop","Started at the bridge",true),saved("Short trail","East")
a.zoneBreakdown={areas={West={elapsed=90},Marsh={elapsed=90}}}
db.saved={a,b}
cmd("run journal")
local box
for _,f in ipairs(frames) do
  if f.parent==MRFPanelRuns and f.kind=="EditBox" and f:IsVisible() then box=f end
end
local function search(value)
  box:SetText(value)
  box.scripts.OnEnterPressed(box)
end
search("mARsh");assert(shown("Long ridge") and not shown("Short trail"))
search("[");assert(shown("No matching runs"))
search("");tap("All runs");assert(shown("Protected") and not shown("Short trail"))
tap("Protected");tap("Tagged");assert(shown("With notes") and not shown("Short trail"))
tap("With notes")
tap("Long ridge")
assert(MRFPanelRunNotes:IsShown() and not MRFPanelRuns:IsShown())
local fields={}
for _,f in ipairs(frames) do
  if f.kind=="EditBox" and (f.parent==MRFPanelRunNotes or type(rawget(f,"parent"))=="table" and f.parent.parent==MRFPanelRunNotes) then
    fields[#fields+1]=f
  end
end
fields[1]:SetText(" ")
tap("Save entry");assert(a.title=="Long ridge" and shown("Enter a run title"))
fields[1]:SetText("  Ridge evening  ")
fields[2]:SetText(" New circuit ")
fields[3]:SetText("  Start at gate|\nTake the north path  ")
tap("Save entry")
assert(a.title=="Ridge evening" and a.farm=="New circuit" and a.note=="Start at gate \nTake the north path")
assert(a.xp==2000 and a.net==1000 and a.protected and #db.saved==2)
search("NORTH PATH");assert(shown("Ridge evening"))
tap("Ridge evening")
fields[1]:SetText("Unsaved title");tap("Back to library")
assert(a.title=="Ridge evening")
tap("Ridge evening");tap("Start tagged run")
local first=db.pending
assert(first and first~=a and first.farm==a.farm and first.title:find("New circuit",1,true))
assert(not first.note and not first.circuit and first.xp==0 and #db.saved==2)
tap("Pause")
cmd("run journal");tap("Ridge evening");tap("Start tagged run")
assert(db.pending==first and shown("Save or resume the current session"))
tap("Inspect run");assert(MRFPanelMeter:IsShown())
""")
print("0.50.0 run journal search, filters, editing, and independent tagged runs passed.")

l=boot('MRFCharacter={enabled={pvp=false}}')
l.execute(ui7+"""
local function shown(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
  return false
end
local function fixture(name,seconds,xp,tag)
  return {title=name,farm=tag,elapsed=seconds,xp=xp,net=-20000,count=4,kills=3,
    rep=0,income=0,items={},mobs={},factions={}}
end
local a=fixture("New route",600,900,"Loop")
local b=fixture("Old route",300,600,"Loop")
local c=fixture("Short trial",30,100)
local d=fixture("Unrelated run",120,50,"Other")
a.items={{id=42,n=1,zone="East"},{id=42,n=3,zone="West"}}
a.mobs={{zone="West",id=11,n=1,drops={[42]=3}}}
b.items={{id=42,n=2,zone="West"},{id=55,n=2,zone="West"}}
b.recordedZone="West"
a.zoneBreakdown={areas={West={elapsed=300,xp=400,net=-8000},East={elapsed=240,xp=450,net=-12000}}}
c.mixedZones=true
local db=MRFCharacter.meter
db.saved={a,d,b,c}
C_Item.GetItemInfo=function(id) return "Material "..id end
cmd("run compare")
assert(shown("A    •    New route") and shown("B    •    Old route"))
assert(shown("A 900    •    B 600    •    Change +300"))
tap("Totals")
assert(shown("A 5400    •    B 7200    •    Change -1800") and db.compareRate)
tap("Swap A and B");assert(shown("Change +1800"))
tap("Swap A and B");tap("Per hour");tap("Loot")
assert(shown("Material 42") and shown("A 4    •    B 2    •    Change +2"))
assert(shown("Material 55") and shown("A 0    •    B 2    •    Change -2"))
tap("Zones");assert(shown("A 4.0m    450 XP") and shown("B 5.0m    600 XP"))
tap("Select runs");tap("Short trial");tap("Totals");tap("Summary")
assert(shown("B    •    Short trial") and shown("A 5400    •    B —    •    Change —"))
MRFPanelRunCompare:Hide()
cmd("run journal");tap("Old route");tap("Compare run")
assert(shown("A    •    Old route") and shown("B    •    Short trial"))
cmd("runs");tap("Retention");tap("Next");tap("Short trial");tap("Short trial")
assert(#db.saved==3 and shown("B    •    Choose run B"))
""")
off=boot('MRFCharacter={enabled={meter=false}}')
off.execute(ui7+"""cmd("run compare");assert(not MRFPanelRunCompare)""")
print("0.51.0 run comparisons, rates, receipt differences, zone portions, and journal entry passed.")

l=boot('MRFCharacter={enabled={pvp=false}}')
l.execute(ui7+"""
local function shown(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
  return false
end
local t,xp,cash,zone=0,0,100,"West"
function GetTime() return t end
function UnitXP() return xp end
function UnitXPMax() return 1000 end
function GetMoney() return cash end
function GetRealZoneText() return zone end
C_Item.GetItemInfo=function(id) return "Material "..id end
local function saved(title,duration,xpGain,tag)
  return {title=title,farm=tag,elapsed=duration,xp=xpGain,net=100,count=1,kills=0,
    rep=0,income=100,recordedZone="West",items={{id=42,n=1,zone="West"}},mobs={},factions={}}
end
local short=saved("Short matching route",30,50,"Loop")
local earlier=saved("Measured route",120,160,"Loop")
local db=MRFCharacter.meter
db.saved={short,saved("Other farm",120,120,"Other"),earlier}
cmd("run compare live");assert(not MRFPanelRunCompare)
assert(M.startRepeatFarm(earlier))
cmd("run compare live")
assert(shown("A    •    Live") and shown("B    •    Measured route"))
tap("Totals")
assert(shown("A —    •    B 4800    •    Change —"))
t,xp,cash=60,120,500
fire("PLAYER_XP_UPDATE")
M.refreshLiveRunCompare()
assert(shown("A 7200    •    B 4800    •    Change +2400"))
tap("Loot")
t=63;fire("CHAT_MSG_LOOT","You receive loot: item:42x3.")
fire("PLAYER_XP_UPDATE")
M.refreshLiveRunCompare();assert(shown("Material 42") and shown("Change +"))
tap("Zones")
assert(shown("A 1.1m") and shown("B 2.0m"))
zone,t="East",65;fire("ZONE_CHANGED_NEW_AREA")
t=130;fire("PLAYER_XP_UPDATE")
M.refreshLiveRunCompare();assert(shown("East"))
tap("Summary");tap("Swap A and B");assert(shown("B    •    Live"))
tap("Swap A and B")
cmd("meter");tap("Pause")
local pending,elapsed,active=M.meterPendingRun()
assert(not active and elapsed==130 and shown("A    •    Paused"))
t=300;M.refreshLiveRunCompare()
local _,pausedTime=M.meterPendingRun()
assert(pausedTime==elapsed)
tap("Save run")
assert(not M.meterPendingRun() and db.saved[1]==pending and shown("A    •    "..pending.title))
assert(not shown("A    •    Paused") and shown("B    •    Measured route"))
""")
print("0.52.0 live comparisons, eligible references, loot and zone refresh, pause and promotion passed.")

l=boot()
l.execute(ui7+"""
local kind,instance,combat="none","Maraudon",false
function GetInstanceInfo() return instance,kind end
function InCombatLockdown() return combat end
local calls={}
local function called(arg) calls[#calls+1]=arg end
SlashCmdList.FOREVERDUNGEONJOURNAL=called
SlashCmdList.LFGFOREVER=function(arg) assert(arg=="");called("group") end
cmd("dungeon prep");tap("Dungeon journal");assert(calls[1]=="" and not MRFPanelFieldGuide:IsShown())
kind="party"
cmd("dungeon prep");tap("Dungeon journal");assert(calls[2]=="mara")
cmd("dungeon prep");tap("Find a group");assert(calls[3]=="group")
cmd("dungeon prep");tap("Dungeon tracker");assert(calls[4]=="tracker")
cmd("dungeon prep");tap("Dungeon run log");assert(calls[5]=="log")
instance="Unsupported instance"
cmd("dungeon prep");tap("Dungeon journal");assert(calls[6]=="")
cmd("dungeon prep");tap("Encounter reminders");tap("Dungeons")
combat=true;tap("Find a group");assert(#calls==6 and MRFPanelFieldGuide:IsShown())
combat=false;SlashCmdList.FOREVERDUNGEONJOURNAL=nil
cmd("dungeon prep");tap("Dungeon journal");assert(#calls==6 and MRFPanelFieldGuide:IsShown())
cmd("guide");assert(MRFPanelFieldGuide:IsShown())
""")
off=boot('MRFCharacter={enabled={plan=false}}')
off.execute(ui7+"""cmd("dungeon prep");assert(not MRFPanelFieldGuide)""")
print("0.53.0 dungeon prep, contextual journal aliases, group handoff and provider guards passed.")

l=boot()
l.execute(ui7+"""
local function shown(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
  return false
end
local shift,combat,now,opened,pickups=false,false,10,0,0
function IsShiftKeyDown() return shift end
function InCombatLockdown() return combat end
function GetTime() return now end
function OpenAllBags() opened=opened+1 end
C_Container.PickupContainerItem=function() pickups=pickups+1 end
C_Container.GetContainerNumSlots=function(bag) return bag<=2 and 2 or 0 end
local bags={
  [0]={[1]={itemID=42,stackCount=3,hyperlink="item:42"}},
  [1]={[2]={itemID=42,stackCount=5,hyperlink="item:42"}},
  [2]={[1]={itemID=81,stackCount=1,hyperlink="item:81"}}
}
C_Container.GetContainerItemInfo=function(bag,slot) return bags[bag] and bags[bag][slot] end
C_Item.GetItemInfo=function(id)
  if id==42 or id=="item:42" then return "Thread","item:42",1 end
  return "Stone","item:81",1
end
cmd("pack");shift=true;tap("Thread ×8");shift=false
assert(shown("Backpack, slot 1") and shown("Bag 1, slot 2") and not shown("Stone"))
tap("Bag filter");assert(shown("Backpack, slot 1") and not shown("Bag 1, slot 2"))
tap("Bag filter");assert(shown("Bag 1, slot 2") and not shown("Backpack, slot 1"))
ContainerFrameCombinedBags=CreateFrame("Frame","ContainerFrameCombinedBags",UIParent)
local native=CreateFrame("Button",nil,ContainerFrameCombinedBags)
native.GetSlotAndBagID=function() return 2,1 end
ContainerFrameCombinedBags.Items={native}
tap("Thread ×5")
local marker=MRFBagItemMarker
assert(marker:IsShown() and not MRFPanelPack:IsShown() and opened==0 and pickups==0)
fire("BAG_UPDATE_DELAYED")
assert(not marker:IsShown())
ContainerFrameCombinedBags:Hide()
ElvUI_ContainerFrame=CreateFrame("Frame","ElvUI_ContainerFrame",UIParent)
local elv=CreateFrame("Button",nil,ElvUI_ContainerFrame)
elv.BagID,elv.SlotID=0,1
ElvUI_ContainerFrame.Bags={[0]={[1]=elv}}
cmd("bag locations 42")
tap("Thread ×3");assert(marker:IsShown() and opened==0)
now=19;marker.scripts.OnUpdate(marker,.1);assert(not marker:IsShown())
cmd("bag locations 42")
combat=true;tap("Thread ×3");assert(not marker:IsShown() and opened==0)
combat=false
bags[0][1]={itemID=81,stackCount=1,hyperlink="item:81"}
tap("Thread ×3");assert(not marker:IsShown() and not shown("Thread ×3"))
tap("Thread ×5");assert(opened==1 and not marker:IsShown() and pickups==0)
""")
off=boot('MRFCharacter={enabled={pack=false}}')
off.execute(ui7+"""cmd("bag locations");assert(not MRFPanelPack)""")
print("0.54.0 per-stack bag locations, filters, native and ElvUI outlines, and changed-slot guards passed.")

l=boot()
l.execute(ui7+"""
local function shown(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
  return false
end
local cached,combat=false,false
local lookups,requests,opened=0,0,nil
function InCombatLockdown() return combat end
C_Item.GetItemInfo=function(id)
  if cached then return "Test blade","item:"..id,nil,nil,nil,nil,nil,nil,nil,123 end
end
C_Item.RequestLoadItemDataByID=function(id) requests=requests+1 end
M.rewardComparison=function(id,link)
  assert(link=="item:"..id)
  return {a=2,b=-1,replaces="Old blade",changes="+4 Strength"}
end
ForeverDungeonJournal_NS={
  GetItemSource=function(id)
    lookups=lookups+1
    if id==42 then return {mode="bosses",dungeonName="Maraudon",bossName="Test boss"} end
    if id==43 then return {mode="quests",dungeonName="The Deadmines",questName="Test quest"} end
    if id==44 then error("fixture failure") end
  end,
  OpenItemSource=function(id) opened=id;return true end
}
cmd("dungeon prep");tap("Review loot")
assert(MRFPanelDungeonLoot:IsShown())
cmd("dungeon loot |Hitem:42:0|h[Test blade]|h")
assert(lookups==1 and requests==1 and shown("Maraudon") and shown("Waiting for the item"))
cached=true;fire("GET_ITEM_INFO_RECEIVED",42)
assert(shown("Leveling +2.0") and shown("Old blade") and shown("+4 Strength"))
tap("Save to Wishlist")
local wish=MRFCharacter.hub.wishes[42]
assert(wish.zone=="Maraudon" and wish.provider=="Dungeon Journal" and wish.detail:find("Test boss",1,true))
tap("Save to Wishlist");assert(MRFCharacter.hub.wishes[42]==wish)
tap("Wishlist");tap("Test blade")
assert(opened==42 and not MRFPanelHub:IsShown())
combat=true;cmd("dungeon loot 43")
assert(lookups==1 and shown("Look up the dungeon source after combat"))
combat=false;fire("PLAYER_REGEN_ENABLED")
assert(lookups==2 and shown("Test quest"))
tap("Open source");assert(opened==43 and not MRFPanelDungeonLoot:IsShown())
cmd("dungeon loot 44");assert(shown("could not look up"))
ForeverDungeonJournal_NS=nil
cmd("dungeon loot 45");assert(shown("Enable Forever Dungeon Journal") and shown("Leveling +2.0"))
tap("Save to Wishlist");assert(MRFCharacter.hub.wishes[45] and not MRFCharacter.hub.wishes[45].provider)
cmd("dungeon loot invalid");assert(shown("Choose an item"))
""")
off=boot('MRFCharacter={enabled={plan=false}}')
off.execute(ui7+"""cmd("dungeon loot 42");assert(not MRFPanelDungeonLoot)""")
print("0.55.0 dungeon loot source, item data refresh, tracked links, combat and optional providers passed.")

l=boot()
l.execute(ui7+"""
local function shown(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
  return false
end
local name,kind="City","none"
local owned,wear={[41]=0,[42]=1,[44]=0},nil
function GetInstanceInfo() return name,kind end
function GetInventoryItemID(_,slot) return slot==16 and wear or nil end
C_Item.GetItemInfo=function(id) return "Item "..id,"item:"..id end
C_Item.GetItemCount=function(id) return owned[id] end
C_Timer.After=function(delay,fn) if delay<1 then fn() end end
local opened
ForeverDungeonJournal_NS={
  LocalizeDungeonName=function(zone) return zone=="Maraudon" and "Maraudon local" or zone end,
  OpenItemSource=function(id) opened=id;return true end
}
assert(M.addWish(41,"Boss A","Maraudon","Dungeon Journal"))
assert(M.addWish(42,"Boss B","Maraudon","Dungeon Journal"))
assert(M.addWish(43,"Quest A","Maraudon","Dungeon Journal"))
assert(M.addWish(44,"Boss C","Wailing Caverns","Dungeon Journal"))
assert(M.addWish(45,"Tracked hunt","Maraudon"))
cmd("dungeon targets")
assert(shown("Maraudon local") and shown("1 needed") and shown("1 to check"))
tap("Maraudon local")
assert(shown("Item 41") and shown("Item 43") and shown("Count unavailable"))
assert(not shown("Item 42") and not shown("Item 45"))
tap("Show owned");assert(shown("Item 42") and shown("Owned ×1"))
name,kind="Maraudon local","party"
cmd("dungeon targets")
tap("Hide owned");assert(shown("Item 41") and not shown("Item 44"))
wear=41;fire("PLAYER_EQUIPMENT_CHANGED")
assert(not shown("Item 41"))
tap("Show owned");assert(shown("Equipped"))
tap("Item 43","RightButton");assert(opened==43 and not MRFPanelDungeonTargets:IsShown())
cmd("dungeon targets");tap("All targets");assert(shown("Item 44"))
MRFPanelDungeonTargets:Hide()
local db=MRFCharacter.receipt
db.hud,db.goalsOnly=true,true
fire("CHAT_MSG_LOOT","You receive loot: item:90.")
assert(not MRFLootReceipt:IsShown())
fire("CHAT_MSG_LOOT","You receive loot: item:41.")
assert(MRFLootReceipt:IsShown() and shown("Dungeon target"))
cmd("receipt");tap("Item 41")
assert(MRFPanelDungeonLoot:IsShown())
""")
off=boot('MRFCharacter={enabled={home=false}}')
off.execute(ui7+"""cmd("dungeon targets");assert(MRFPanelDungeonTargets:IsShown() and not M.dungeonTarget(41))""")
print("0.56.0 dungeon target scopes, ownership, journal navigation and tracked receipts passed.")

l=boot()
l.execute(ui7+"""
local function shown(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
  return false
end
local shift=false
function IsShiftKeyDown() return shift end
function GetRealZoneText() return "Undercity" end
C_Item.GetItemInfo=function(id) return "Item "..id,"item:"..id end
C_Item.GetItemCount=function() return 0 end
C_Timer.After=function(delay,fn) if delay<1 then fn() end end
local db=MRFCharacter
assert(M.addWish(81,"Boss","Maraudon","Dungeon Journal"))
assert(M.addWish(82,"Manual wish"))
local event
for _,f in ipairs(frames) do
  if f.events.CHAT_MSG_LOOT and f.events.BAG_UPDATE_DELAYED then event=f;break end
end
assert(event)
local function msg(text,id)
  event.scripts.OnEvent(event,"CHAT_MSG_LOOT",text,nil,nil,nil,nil,nil,nil,nil,nil,nil,id)
end
msg("Other receives loot: item:81.",91)
msg("You receive loot: item:82.",92)
assert(not db.dungeonPickupHistory)
msg("You receive loot: item:81x2.",93)
msg("You receive loot: item:81x2.",93)
local record=db.dungeonPickupHistory[1]
assert(#db.dungeonPickupHistory==1 and record.quantity==2 and record.where=="Undercity" and record.source=="Maraudon")
assert(not db.hub.wishes[81].done and not MRFLootReceipt:IsShown())
cmd("dungeon pickups");assert(shown("Item 81") and shown("Received in Undercity"))
tap("All targets");assert(shown("Item 81"))
shift=true;tap("Item 81");shift=false
assert(db.hub.wishes[81].done and not shown("Item 81"))
tap("Completed");assert(shown("Item 81"))
shift=true;tap("Item 81");shift=false
tap("All targets");assert(shown("Item 81") and not db.hub.wishes[81].done)
for i=100,151 do msg("You receive loot: item:81.",i) end
assert(#db.dungeonPickupHistory==50 and db.dungeonPickupHistory[50]~=record)
db.hub.wishes[81]=nil
cmd("dungeon pickups");assert(shown("Item 81"))
tap("Item 81");assert(MRFPanelDungeonLoot:IsShown())
""")
restored=boot('MRFCharacter={enabled={receipt=false},dungeonPickupHistory={{id=81,quantity=1,where="West",source="Maraudon",when="Earlier"}}}')
restored.execute(ui7+"""cmd("dungeon pickups");assert(MRFPanelDungeonTargets:IsShown() and #MRFCharacter.dungeonPickupHistory==1)""")
print("0.57.0 dungeon pickups, explicit completion, deduplication, retention and restored history passed.")

l=boot()
l.execute(ui7+"""
local function position(text)
  for i,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return i end
  end
end
local combat, cached=false,false
function InCombatLockdown() return combat end
function UnitLevel() return 50 end
C_Timer.After=function(delay,fn) if delay<1 then fn() end end
local gear={[91]={13,0},[92]={4,12},[93]={50,0},[94]={15,0},[95]={1,0},[96]={10,0},[97]={2,12},[98]={20,20}}
local worn={[11]=96,[12]=97}
function GetInventoryItemLink(_,slot) return worn[slot] and "item:"..worn[slot] end
C_Item.GetItemCount=function() return 0 end
C_Item.GetItemInfo=function(item)
  local id=tonumber(item) or tonumber((item or ""):match("item:(%d+)"))
  if not gear[id] or id==94 and not cached then return end
  return "Ring "..id,"item:"..id,2,40,id==93 and 55 or 1,nil,nil,nil,"INVTYPE_FINGER",123
end
C_Item.GetItemStats=function(link)
  local item=gear[tonumber(link:match("item:(%d+)"))]
  return {ITEM_MOD_AGILITY_SHORT=item[1],ITEM_MOD_STAMINA_SHORT=item[2]}
end
MRFCharacter.gearPriority="Agility"
for id=91,95 do assert(M.addWish(id,"Boss","Maraudon","Dungeon Journal")) end
cmd("dungeon targets")
assert(position("By status"))
tap("All targets")
tap("By status")
assert(position("Ring 91")<position("Ring 92"))
assert(position("+8.0") and position("-4.0"))
assert(position("Requires level 55") and position("Waiting for item data"))
tap("Leveling")
assert(position("Ring 92")<position("Ring 91"))
assert(position("+6.0") and MRFCharacter.dungeonTargetOrder==3)
tap("Ring 92")
assert(position("Replaces Ring 96") and position("PvP slot choice"))
MRFPanelDungeonLoot:Hide()
cmd("dungeon targets");tap("All targets")
assert(position("PvP score") and position("Ring 92")<position("Ring 91"))
cached=true;fire("GET_ITEM_INFO_RECEIVED",94)
assert(position("Ring 94") and not position("Waiting for item data"))
worn[11]=98;fire("PLAYER_EQUIPMENT_CHANGED")
assert(not position("+6.0") and position("+2.0"))
combat=true;fire("PLAYER_REGEN_DISABLED")
assert(position("Scores resume after combat") and not position("+2.0"))
combat=false;fire("PLAYER_REGEN_ENABLED")
assert(position("+2.0"))
tap("Completed");assert(not position("PvP score"))
tap("All targets");tap("PvP score");assert(position("By status") and not position("+2.0"))
""")
saved_order=boot('MRFCharacter={dungeonTargetOrder=3}')
saved_order.execute(ui7+"""cmd("dungeon targets");tap("All targets");tap("PvP score");assert(MRFCharacter.dungeonTargetOrder==1)""")
print("0.58.0 dungeon target gear ranking, PvP slot handoff, combat and refresh passed.")

l=boot()
l.execute(ui7+"""
local function visible(text)
  for i,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return i,frame end
  end
end
local combat,cached=false,false
function InCombatLockdown() return combat end
C_Timer.After=function(delay,fn) if delay<1 then fn() end end
local function key(item) return tonumber(item) or tonumber((item or ""):match("item:(%d+)")) end
C_Item.GetItemInfo=function(item)
  local id=key(item)
  if id==109 and not cached then return end
  return "Gear "..id,"item:"..id
end
C_Item.GetItemCount=function(id)
  if id==106 then return end
  return id==105 and 1 or 0
end
local estimates={[101]={2,12},[102]={7,3},[103]={1,1},[104]={25,25},[105]={30,30},[106]={35,35},[109]={40,40}}
M.rewardComparison=function(id,link,priority,kind)
  local p=estimates[id]
  if p then return {rank=p[kind],a=p[1],b=p[2],replaces="Worn gear",changes=""} end
  return nil,"Requires level 65"
end
assert(M.addWish(101,"Boss","Alpha","Dungeon Journal"))
assert(M.addWish(109,"Boss","Alpha","Dungeon Journal"))
for _,id in ipairs({102,103,104,105,106,107,110,111,112}) do
  assert(M.addWish(id,"Boss","Zulu","Dungeon Journal"))
end
MRFCharacter.hub.wishes[104].done=true
assert(M.addWish(108,"Boss","Beta","Dungeon Journal"))
cmd("dungeon targets")
assert(visible("Alpha")<visible("Zulu"))
tap("By status")
assert(visible("Zulu")<visible("Alpha"))
assert(visible("2 positive") and visible("4 unscored") and visible("1 to check"))
local tooltip
GameTooltip.SetOwner=function() end
GameTooltip.SetText=function() end
GameTooltip.AddLine=function(_,text) tooltip=text end
GameTooltip.Show=function() end
local _,zulu=visible("Zulu")
zulu.parent.scripts.OnEnter()
assert(tooltip:find("Best target: Gear 102",1,true) and tooltip:find("1 owned",1,true) and tooltip:find("1 complete",1,true))
tap("Leveling")
assert(visible("Alpha")<visible("Zulu"))
tap("Zulu");tap("Next")
assert(visible("2 / 2") and visible("Gear 112"))
tap("Gear 112");tap("Loot targets")
assert(visible("2 / 2") and visible("Gear 112") and visible("PvP score"))
cmd("dungeon targets")
cached=true;fire("GET_ITEM_INFO_RECEIVED",109)
assert(visible("+40.0") and visible("Alpha")<visible("Zulu"))
combat=true;fire("PLAYER_REGEN_DISABLED")
assert(not visible("+40.0") and visible("Scores resume after combat"))
combat=false;fire("PLAYER_REGEN_ENABLED")
assert(visible("+40.0"))
MRFCharacter.dungeonPickupHistory={{id=102,quantity=2,where="Zulu",source="Zulu",when="Today"}}
cmd("dungeon pickups");tap("Gear 102");tap("Loot targets")
assert(visible("Dungeon target pickup history") and visible("Received in Zulu"))
""")
print("0.59.0 dungeon overview ranking, eligibility, tooltips and review return passed.")

local_turnins=boot("C_QuestLog={}")
local_turnins.execute(ui7+"""
local function shown(text)
  for i,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return i end
  end
end
local quests={{61,"Nearby ready",1},{62,"Far ready",1},{63,"Ready without map pin",1},
  {64,"Incomplete task",0},{65,"Failed task",-1},{66,"Duplicate entry",1}}
local current=1
function GetNumQuestLogEntries() return #quests end
function GetQuestLogTitle(i)
  local q=quests[i]
  return q[2],20,nil,false,false,q[3],nil,i==6 and 61 or q[1]
end
function GetQuestUiMapID(id) return id==62 and 2 or 1 end
C_Map={GetBestMapForUnit=function() return current end,GetMapInfo=function(id) return {name="Area "..id} end}
C_QuestLog.IsComplete=function(id) return id==65 end
C_QuestLog.GetNextWaypoint=function() return 1,.8,.8 end
C_QuestLog.GetQuestsOnMap=function(map)
  if map==2 then return {{questID=62,x=.2,y=.2}} end
  return {{questID=61,x=.4,y=.4},{questID=63,x=.5,y=.5,isQuestStart=true},
    {questID=64,x=.6,y=.6},{questID=65,x=.7,y=.7}}
end
C_Timer.After=function(_,fn) fn() end
MRFCharacter.rewardPlan.picks[62]={title="Far ready",itemName="Far reward item",item=901}
local sent
M.navigateStop=function(stop) sent=stop end
cmd("quests");tap("Quest errands")
assert(shown("Nearby ready")<shown("Far ready") and shown("Far reward item"))
assert(shown("Ready without map pin") and shown("No visible turn-in pin"))
assert(not shown("Incomplete task") and not shown("Failed task") and not shown("Duplicate entry"))
tap("Nearby ready","RightButton");assert(sent.questID==61)
tap("All ready")
tap("Stage filtered")
assert(shown("1 staged") and shown("Nearby ready") and not shown("Far ready") and not shown("Ready without map pin"))
current=2;fire("ZONE_CHANGED_NEW_AREA")
assert(shown("Far ready") and not shown("Nearby ready"))
tap("Stage filtered");tap("This map")
assert(shown("2 staged") and shown("Far ready") and not shown("Nearby ready"))
tap("Route");assert(shown("Nearby ready") and shown("Far ready"))
table.remove(quests,2)
table.remove(quests)
fire("QUEST_TURNED_IN",62)
assert(shown("Nearby ready") and not shown("Far ready"))
tap("Add to trip")
local trip=MRFCharacter.itinerary.trips[1]
assert(#trip==1 and trip[1].questID==61)
cmd("errands turnins")
assert(shown("No matching turn-ins") and shown("Reward plans"))
tap("Reward plans")
assert(shown("Watched ready") and not shown("Nearby ready"))
tap("Watched ready");assert(shown("Nearby ready"))
""")
without_plan=boot('MRFCharacter={enabled={plan=false},errandQuestFilter=3}; C_QuestLog={}')
without_plan.execute(ui7+"""
function GetNumQuestLogEntries() return 1 end
function GetQuestLogTitle() return "Quest Desk only",20,nil,false,false,1,nil,61 end
cmd("errands turnins")
assert(MRFPanelErrands:IsShown() and #M.readyQuestTurnIns()==1)
tap("All ready");tap("This map");tap("Watched ready");tap("All ready")
""")
print("0.60.0 quest errands, map and plan filters, live turn-in updates and itinerary staging passed.")

preview=boot()
preview.execute("""
local stops=M.itineraryCurrent()
for i=1,11 do assert(M.itinerarySave({name="Prior "..i,map=1,x=.3,y=.3})) end
local existing=stops[1]
existing.questComplete=true
existing.shopping={[5]={cost=50}}
local points={
  {name="Prior 1",map=1,x=.3,y=.3,questID=1,shopping={[6]={cost=60}}},
  {name="New",map=1,x=.4,y=.4,questID=2},
  {name="New",map=1,x=.4,y=.4,questID=2},
  {name="New",map=1,x=.4,y=.4,questID=3}
}
local plan=M.itineraryPreview(points)
assert(plan.used==11 and plan.limit==12 and plan.added==1 and plan.existing==2 and plan.pending==1)
assert(#stops==11 and existing.questComplete and not existing.questID and existing.shopping[5])
local added,total,handled,matched=M.itinerarySaveMany(points)
assert(added==plan.added and matched==plan.existing and total==12)
assert(handled[points[1]] and handled[points[2]] and handled[points[3]] and not handled[points[4]])
assert(existing.questID==1 and not existing.questComplete and existing.shopping[6])
""")
print("0.61.0 batch staging, map and budget preview, overflow and mutation-free itinerary forecast passed.")

destinations=boot()
destinations.execute(ui7+"""
local function shown(text)
  for i,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return i end
  end
end
local db=MRFCharacter.itinerary
db.names[1],db.names[2],db.names[3]="Main journey","Trade route","Separate"
local active=db.trips[1]
for i=1,12 do assert(M.itinerarySave({name="Prior "..i,map=1,x=.2,y=.2})) end
local q={map=1,x=.4,y=.4,name="Ready quest",zone="City",questID=71}
local merchant={map=1,x=.6,y=.6,name="Supply shop",zone="City",left=-1,
  offers={{id=88,name="Thread",bundle=1,price=10,left=-1}}}
M.readyQuestTurnIns=function() return {{id=71,title=q.name,stop=q,near=true}} end
M.packShortages=function() return {[88]=2},0 end
M.supplyPlan=function() return {{id=88,want=2,left=2}} end
M.supplyMerchants=function() return {merchant} end
local refreshed
M.refreshTripShopping=function() refreshed=true end
ShortestPathForever={API={
  JourneyState=function() return {busy=true,owner="MRF Itinerary"} end,
  NavigateRoute=function() error("Route should stay in place") end,
  Cancel=function() error("Route should stay in place") end
}}
cmd("errands turnins");tap("Stage filtered");tap("Supplies");tap("Stage vendors");tap("Route")
assert(shown("2 will stay staged"))
tap("Choose trip")
assert(shown("Main journey") and shown("Trade route") and shown("Separate") and shown("2 new"))
assert(not M.itineraryPreview({q},99))
tap("Trade route");assert(shown("Trade route") and shown("2 new"))
assert(MRFCharacter.errandDraft.destination==2)
assert(MRFCharacter.errandDraft.stops["quest:71"].name=="Ready quest")
tap("Add to trip")
assert(not next(MRFCharacter.errandDraft.stops))
assert(db.active==1 and #active==12 and #db.trips[2]==2 and not refreshed)
assert(db.trips[2][1].questID==71 and db.trips[2][2].shopping[88].cost==20)
assert(shown("Trade route") and shown("No stops staged") and not shown("Route open tasks"))
tap("Choose trip");tap("Follow active trip")
assert(shown("Main journey") and shown("Route open tasks"))
tap("Route open tasks");assert(MRFPanelTripTasks:IsShown())
table.remove(active)
local desk=MRFCharacter.desk
desk.circuits[desk.slot]={{map=2,x=.3,y=.5,name="Herb spot",zone="Field"}}
cmd("itinerary");tap("Add stops");tap("Add active farming circuit")
assert(#active==12 and active[12].name=="Herb spot" and #db.trips[2]==2)
tap("Add active farming circuit");assert(#active==12)
""")
print("0.62.0 alternate itinerary previews, isolated routing and farming circuit import passed.")

draft=boot("""MRFCharacter={errandDraft={destination=2,stops={
    ["quest:70"]={questID=70,name="Already turned in"},
    ["quest:71"]={questID=71,name="Quest ready"},
    ["vendor:1:Saved merchant:0.30000:0.40000"]={name="Saved merchant"},
    ["vendor:1:Obsolete merchant:0.40000:0.40000"]={name="Obsolete merchant"}}}}""")
draft.execute(ui7+"""
local function shown(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
end
local saved=MRFCharacter.errandDraft
GetCoinTextureString=nil
local merchant={map=1,x=.3,y=.4,name="Saved merchant",zone="City",
  offers={{id=88,name="Thread",bundle=1,price=25,left=-1}}}
local quest={map=1,x=.1,y=.2,name="Quest ready",zone="City",questID=71}
local available=false
local need=3
M.readyQuestTurnIns=function() return {{id=71,title=quest.name,stop=quest,near=true}} end
M.packShortages=function() return {[88]=need},0 end
M.supplyPlan=function() return {{id=88,want=need,left=need}} end
M.supplyMerchants=function() return available and {merchant} or {} end
C_Timer.After=function(_,fn) fn() end
fire("QUEST_TURNED_IN",70)
assert(not saved.stops["quest:70"] and not MRFPanelErrands)
cmd("errands")
assert(shown("3 staged") and shown("2 unavailable") and shown("Itinerary 2"))
local pins
M.drawMap=function(rows) pins=rows; return true end
tap("Map staged");assert(#pins==1 and pins[1].r.name=="Quest ready")
cmd("errands route");tap("Obsolete merchant")
assert(shown("2 staged") and not shown("Obsolete merchant"))
tap("Add to trip")
local trips=MRFCharacter.itinerary.trips
assert(#trips[1]==0 and #trips[2]==1 and trips[2][1].questID==71)
assert(not saved.stops["quest:71"] and next(saved.stops) and shown("1 unavailable"))
available=true;fire("BAG_UPDATE_DELAYED")
assert(shown("Saved merchant") and shown("Staged supply estimate: 75c") and not shown("1 unavailable"))
need=5;fire("BAG_UPDATE_DELAYED")
assert(shown("Staged supply estimate: 125c"))
tap("Add to trip")
assert(not next(saved.stops) and trips[2][2].shopping[88].qty==5 and trips[2][2].shopping[88].cost==125)
tap("Choose trip");tap("Follow active trip")
assert(not saved.destination and shown("Itinerary 1"))
""")
print("0.63.0 restored errand drafts, unavailable retention, live requoting and dismissal passed.")

merchants=boot()
merchants.execute(ui7+"""
local function shown(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
end
local current=1
local original={map=1,x=.3,y=.4,name="Original vendor",zone="One",offers={
  {id=80,name="Thread",bundle=1,price=10,left=2},
  {id=81,name="Dye",bundle=1,price=5,left=-1},
  {id=82,name="Salt",bundle=1,price=15,left=1}}}
local alternate={map=2,x=.2,y=.2,name="Alternate vendor",zone="Two",offers={
  {id=80,name="Thread",bundle=1,price=7,left=-1},
  {id=83,name="Unstaged item",bundle=1,price=8,left=-1}}}
C_Map={GetBestMapForUnit=function() return current end}
GetCoinTextureString=nil
C_Timer.After=function(_,fn) fn() end
M.supplyMerchants=function() return {original,alternate} end
M.packShortages=function() return {},0 end
local needThread,needSalt,includeOther=2,1,false
M.supplyPlan=function()
  local rows={{id=80,left=needThread},{id=81,left=1},{id=82,left=needSalt}}
  if includeOther then rows[4]={id=83,left=1} end
  return rows
end
cmd("errands");tap("Supplies");tap("Stage vendors");tap("Route")
assert(shown("3 supply goals") and shown("Staged supply estimate: 40c"))
current=2;includeOther=true;fire("ZONE_CHANGED_NEW_AREA")
assert(shown("Original vendor") and not shown("Alternate vendor") and shown("Staged supply estimate: 40c"))
needThread,needSalt=4,2
fire("BAG_UPDATE_DELAYED")
assert(shown("2 unavailable") and shown("Replace quotes from Original vendor"))
tap("Replace quotes from Original vendor")
assert(shown("Original vendor") and shown("Alternate vendor") and shown("1 unavailable"))
assert(shown("Staged supply estimate: 33c") and not shown("Replace quotes from Original vendor"))
tap("Add to trip")
local trip=MRFCharacter.itinerary.trips[1]
assert(#trip==2 and trip[1].name=="Alternate vendor" and trip[1].shopping[80].qty==4 and not trip[1].shopping[83])
assert(trip[2].name=="Original vendor" and trip[2].shopping[81] and not trip[2].shopping[82])
local draft=MRFCharacter.errandDraft.stops["vendor:1:Original vendor:0.30000:0.40000"]
assert(draft.items[82] and not draft.items[80] and not draft.items[81] and shown("1 unavailable"))
needSalt=1;fire("BAG_UPDATE_DELAYED")
assert(shown("Staged supply estimate: 15c"))
assert(not trip[2].shopping[82])
tap("Add to trip")
assert(#trip==2 and trip[2].shopping[81] and trip[2].shopping[82])
""")
print("0.64.0 stable merchant selection, explicit replacements and unmatched goal retention passed.")

quotes=boot()
quotes.execute(ui7+"""
local function shown(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
end
local function saveButton()
  for _,f in ipairs(frames) do
    if f:IsVisible() and rawget(f,"text")=="Save quotes" then return f end
  end
end
GetCoinTextureString=nil
local merchant={map=1,x=.3,y=.4,name="Merchant",zone="City"}
local inventory={[80]=5,[81]=1,[82]=0,[83]=3}
local price,combat=125,false
function InCombatLockdown() return combat end
M.packTargets=function() return {[80]=10,[81]=2,[82]=1,[83]=6} end
M.packGoalRemaining=function(id,target) return target-inventory[id] end
M.supplyMerchantLocation=function() return merchant end
M.liveSupplyOffers=function()
  return {{id=80,index=1,price=price,bundle=5,left=-1},{id=81,index=2,price=5,bundle=1,left=-1},
    {id=82,index=3,price=4,bundle=1,left=0},{id=83,index=4,price=9,bundle=3,left=-1}}
end
local baseline={[80]={cost=200,qty=10,need=10,name="Thread"},[81]={cost=20,qty=2,need=2,name="Dye"},
  [82]={cost=4,qty=1,need=1,name="Salt"},[83]={cost=18,qty=6,need=6,name="Cloth"}}
local p={map=1,x=.3,y=.4,name="Merchant",zone="City",shopping=baseline}
assert(M.itinerarySave(p))
M.itinerarySaveMany({p},2)
local db=MRFCharacter.itinerary
local stop=db.trips[1][1]
stop.visited=true
cmd("trip shopping quotes")
assert(shown("3 live quotes") and shown("1 unavailable"))
assert(shown("Saved ~100c") and shown("+25c") and shown("-5c") and shown("Same price"))
assert(shown("Stock cannot cover"))
merchant.x=.8
saveButton().scripts.OnClick()
assert(stop.shopping[80].cost==200)
M.refreshTripShopping();assert(shown("Open a planned merchant"))
merchant.x=.3;M.refreshTripShopping()
combat=true;fire("PLAYER_REGEN_DISABLED")
assert(saveButton().enabled==false)
saveButton().scripts.OnClick();assert(stop.shopping[80].cost==200)
combat=false;fire("PLAYER_REGEN_ENABLED")
tap("Save quotes")
assert(stop.visited and stop.shopping[80].cost==125 and stop.shopping[80].qty==5 and stop.shopping[80].need==5)
assert(stop.shopping[82].cost==4 and db.trips[2][1].shopping[80].cost==200)
assert(shown("Same price") and saveButton().enabled==false)
price=150;M.refreshTripShopping()
assert(shown("+25c"))
M.tripShoppingOpen(db.trips[2][1],4)
assert(saveButton().enabled==false and shown("Save this merchant to the active itinerary"))
""")
print("0.65.0 comparable merchant quotes, partial updates, stale checks and itinerary isolation passed.")

budget=boot('MRFCharacter={tripShoppingHUD={budget=200}}')
budget.execute(ui7+"""
local function shown(text)
  for i,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return i end
  end
end
local function field()
  for _,frame in ipairs(frames) do
    if frame.kind=="EditBox" and frame:IsVisible() then return frame end
  end
end
local function cap(value)
  local input=field()
  input:SetText(value)
  input.scripts.OnEnterPressed(input)
end
GetCoinTextureString=nil
local cash,need=170,4
function GetMoney() return cash end
local merchant={map=1,x=.3,y=.4,name="Merchant",zone="City"}
M.supplyMerchantLocation=function() return merchant end
M.packTargets=function() return {[81]=4,[82]=1,[83]=2,[84]=1} end
M.packGoalRemaining=function(id,want) return id==81 and need or want end
M.liveSupplyOffers=function()
  return {{id=81,index=1,price=30,bundle=2,left=-1},{id=82,index=2,price=100,bundle=1,left=-1},
    {id=83,index=3,price=65,bundle=1,left=-1},{id=84,index=4,price=10,bundle=1,left=0}}
end
C_Item.GetItemInfo=function(id) return "Item "..id end
local items={}
for id=81,84 do items[id]={cost=100,qty=4,need=4,name="Item "..id} end
assert(M.itinerarySave({map=1,x=.3,y=.4,name="Merchant",zone="City",shopping=items}))
cmd("trip shopping budget")
assert(field():GetText()=="200" and shown("2 of 3 quoted goals fit"))
assert(shown("160c for selected bundles") and shown("10c left"))
assert(shown("Item 81")<shown("Item 82") and shown("Item 82")<shown("Item 83"))
assert(shown("1 unavailable") and shown("Stock cannot cover"))
cap("1s")
assert(MRFCharacter.tripShoppingHUD.budget==100 and shown("1 of 3 quoted goals fit") and shown("40c left"))
cap("1g 2g");assert(MRFCharacter.tripShoppingHUD.budget==100)
cap("2g50s");assert(MRFCharacter.tripShoppingHUD.budget==25000 and shown("2 of 3 quoted goals fit"))
cash=95;fire("PLAYER_MONEY")
assert(shown("1 of 3 quoted goals fit") and shown("35c left"))
need=2;fire("BAG_UPDATE_DELAYED")
assert(shown("30c for selected bundles") and shown("65c left"))
cap("0");assert(shown("0 of 3 quoted goals fit"))
tap("Clear cap");assert(not MRFCharacter.tripShoppingHUD.budget and shown("1 of 3 quoted goals fit"))
cash=nil;fire("PLAYER_MONEY")
assert(shown("Coin balance unavailable") and shown("Check coin balance"))
cap("1s");assert(shown("1 of 3 quoted goals fit the cap"))
local located
M.locateSupplyOffer=function(id,index) located=id+index;return true end
tap("Item 81");assert(located==82 and not MRFPanelTripShopping:IsShown())
merchant.x=.8;cmd("trip shopping budget");assert(shown("Open a planned merchant") and not shown("Item 81"))
""")
print("0.66.0 shopping budgets, bundle ordering, cap persistence, unavailable stock and live refresh passed.")

priority=boot('MRFCharacter={tripShoppingHUD={budget=170,priorities={[84]=true}}}')
priority.execute(ui7+"""
local function shown(text,parent)
  for i,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    local owner=rawget(frame,"parent")
    local child=not parent or owner==parent or type(owner)=="table" and rawget(owner,"parent")==parent
    if child and frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return i end
  end
end
GetCoinTextureString=nil
function GetMoney() return 300 end
local location={map=1,x=.2,y=.3,name="Merchant",zone="City"}
local open=false
M.supplyMerchantLocation=function() return open and location or nil end
M.packTargets=function() return {[81]=1,[82]=1,[83]=2,[84]=1} end
M.packGoalRemaining=function(_,want) return want end
local expensive=65
M.liveSupplyOffers=function()
  return {{id=81,index=1,price=60,bundle=1,left=-1},{id=82,index=2,price=100,bundle=1,left=-1},
    {id=83,index=3,price=expensive,bundle=1,left=-1},{id=84,index=4,price=10,bundle=1,left=0}}
end
C_Item.GetItemInfo=function(id) return "Item "..id end
local items={}
for id=81,84 do items[id]={cost=100,qty=1,need=1,name="Item "..id} end
assert(M.itinerarySave({map=1,x=.2,y=.3,name="Merchant",zone="City",shopping=items}))
cmd("trip shopping");tap("Merchant");tap("Item 83","RightButton")
assert(MRFCharacter.tripShoppingHUD.priorities[83] and shown("[Priority]"))
open=true
cmd("trip shopping budget")
assert(shown("Item 83")<shown("Item 81") and shown("Item 84")<shown("Item 81"))
assert(shown("1 of 3 quoted goals fit") and shown("1 / 2 priority") and shown("40c left"))
expensive=100;fire("PLAYER_MONEY")
assert(shown("2 of 3 quoted goals fit") and shown("0 / 2 priority") and shown("10c left"))
expensive=65
cmd("trip shopping hud");tap("Merchant HUD");tap("Budget preview")
local hud=MRFMerchantHUD
assert(shown("1 fit",hud) and shown("40c left",hud) and shown("Item 83",hud)<shown("Item 81",hud))
MRFPanelTripShopping:Hide()
hud.scripts.OnMouseUp(hud,"LeftButton")
assert(shown("1 / 2 priority"))
for _,name in ipairs({"Item 83","Item 84"}) do
  local title=frames[shown(name,MRFPanelTripShopping)]
  title.parent.scripts.OnClick(title.parent,"RightButton")
end
assert(not next(MRFCharacter.tripShoppingHUD.priorities) and shown("2 of 3 quoted goals fit"))
assert(shown("2 fit",hud))
cmd("trip shopping hud");tap("Budget preview")
assert(not shown("2 fit",hud) and shown("4 left",hud))
""")
print("0.67.0 persistent shopping priorities, unaffordable fallbacks and shared merchant HUD budget passed.")

priorityErrands=boot()
priorityErrands.execute(ui7+"""
local function shown(text)
  for i,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return i end
  end
end
GetCoinTextureString=nil
local shift=false
function IsShiftKeyDown() return shift end
C_Item.GetItemInfo=function(id) return "Item "..id end
local point={name="Turn-in",map=1,x=.1,y=.2,zone="City",questID=23}
local vendor={name="Priority vendor",map=1,x=.5,y=.5,zone="City",offers={
  {id=80,name="Item 80",price=10,bundle=1,left=-1},{id=81,name="Item 81",price=20,bundle=1,left=-1}}}
M.readyQuestTurnIns=function() return {{id=23,title=point.name,stop=point,near=true}} end
M.packShortages=function() return {},0 end
M.supplyPlan=function() return {{id=80,left=2},{id=81,left=2},{id=82,left=1}} end
M.supplyMerchants=function() return {vendor} end
for i=1,11 do assert(M.itinerarySave({name="Existing "..i,map=1,x=.2,y=.3})) end
cmd("errands");tap("Supplies")
shift=true;tap("Item 80");tap("Item 82");shift=false
assert(M.shoppingPriority(80) and M.shoppingPriority(82) and not next(MRFCharacter.errandDraft.stops))
tap("All supplies")
assert(shown("Item 80") and shown("Item 82") and not shown("Item 81"))
tap("Stage priority")
local key="vendor:1:Priority vendor:0.50000:0.50000"
local draft=MRFCharacter.errandDraft
assert(draft.stops[key].items[80] and not draft.stops[key].items[81])
tap("Item 80");assert(not draft.stops[key])
tap("Item 80");assert(draft.stops[key].items[80] and not draft.stops[key].items[81])
tap("Turn-ins");tap("Turn-in");tap("Route")
assert(shown("1. Turn-in") and shown("2. Priority vendor"))
assert(shown("1 priority vendor") and shown("Staged supply estimate: 20c"))
tap("Order")
assert(shown("1. Priority vendor") and shown("2. Turn-in"))
local pins
M.drawMap=function(data) pins=data;return true end
tap("Map staged")
assert(pins[1].r.name=="Priority vendor" and pins[2].r.name=="Turn-in")
cmd("errands route");tap("Add to trip")
local list=M.itineraryCurrent()
assert(#list==12 and list[1].name=="Existing 1" and list[12].shopping[80] and not list[12].shopping[81])
assert(draft.priorityFirst and draft.stops["quest:23"] and not draft.stops[key])
cmd("trip shopping")
assert(shown("1 priority") and shown("Priority vendor"))
""")
print("0.68.0 priority toggles, scoped staging and route order across map and itinerary passed.")

priorityTrip=boot('MRFCharacter={tripShoppingHUD={priorities={[80]=true,[82]=true}}}')
priorityTrip.execute(ui7+"""
local function shown(text,parent)
  for i,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    local owner=rawget(frame,"parent")
    local child=not parent or owner==parent or type(owner)=="table" and rawget(owner,"parent")==parent
    if child and frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return i end
  end
end
C_Map={GetBestMapForUnit=function() return 1 end}
local need={[80]=2,[81]=1}
M.packTargets=function() return {[80]=5,[81]=5,[82]=5} end
M.packGoalRemaining=function(id) return need[id] end
M.questLogEntry=function() return {ready=true} end
local function save(name,map,x,quest,id)
  assert(M.itinerarySave({name=name,map=map,x=x,y=.5,zone="Map "..map,questID=quest,
    shopping=id and {[id]={cost=20,need=5,qty=5}} or nil}))
end
save("Nearby quest",1,.1,41)
save("Shared turn-in",2,.2,42)
save("Needed vendor",2,.2,nil,80)
save("Regular vendor",1,.3,nil,81)
save("Uncertain vendor",1,.4,nil,82)
local list=M.itineraryCurrent()
cmd("itinerary hud");tap("Travel HUD");tap("Travel HUD");tap("Travel HUD")
local hud=MRFTripHUD
assert(shown("Nearby quest",hud))
tap("Priority supplies first")
assert(shown("Needed vendor",hud) and shown("Priority supplies",hud))
MRFPanelItinerary:Hide()
cmd("trip priority")
assert(shown("Needed vendor") and shown("1 priority short") and shown("1 priority to check"))
assert(not shown("Regular vendor"))
local pins
M.drawMap=function(rows) pins=rows end
tap("Map priority")
assert(#pins==2 and pins[1].r.name=="Needed vendor" and pins[2].r.name=="Uncertain vendor")
local submitted
M.tripRouteAvailability=function() return true,"Ready" end
M.launchTripTaskRoute=function(destinations) submitted=destinations;return true,"Test route started" end
cmd("trip route");tap("Route order");tap("Route order")
assert(shown("Priority first") and shown("1.  Shared turn-in"))
assert(not shown("Uncertain vendor"))
tap("Map route");assert(#pins==3 and pins[1].r.name=="Shared turn-in")
tap("Start tasks")
assert(#submitted==3 and submitted[1].point==list[2] and #submitted[1].stops==2)
cmd("trip route");tap("Include checks");assert(shown("Uncertain vendor"))
need[80]=0;fire("BAG_UPDATE_DELAYED")
assert(shown("1.  Nearby quest") and shown("Nearby quest",hud) and not shown("Priority supplies",hud))
cmd("trip priority");assert(not shown("Needed vendor") and shown("Uncertain vendor"))
M.toggleShoppingPriority(82)
assert(shown("No outstanding priority supplies") and list[1].name=="Nearby quest")
""")
print("0.69.0 active-trip priority tasks, grouped launch order and live priority HUD updates passed.")

priorityPack=boot('MRFCharacter={tripShoppingHUD={priorities={[81]=true,[82]=true,[83]=true}}}')
priorityPack.execute(ui7+"""
local function shown(text)
  for i,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return i end
  end
end
local shift=false
function IsShiftKeyDown() return shift end
local counts={[80]=2,[82]=5,[84]=0}
C_Item.GetItemCount=function(id,bank) assert(bank==false);return counts[id] end
C_Item.GetItemInfo=function(id) return "Item "..id end
C_Timer.After=function(_,fn) fn() end
M.scanPack=function() return {items={},used=0,slots=20,uncached=0} end
M.goals.collect=function() return {{id=80,want=3,note="Fieldbook"}} end
MRFCharacter.pack.targets={[80]=10,[81]=4,[82]=5,[84]=3}
M.transferPlan=function(shortages)
  local rows={}
  for id,want in pairs(shortages) do
    local available=id==80 and math.min(want,3) or 0
    rows[#rows+1]={id=id,want=want,left=want-available,lines={"Bank snapshot"}}
  end
  return rows
end
cmd("pack");tap("Materials")
shift=true;tap("Item 80");shift=false
assert(M.shoppingPriority(80) and MRFCharacter.tripShoppingHUD.priorities[80])
cmd("bag priorities")
assert(shown("Short 8 of 10") and shown("3 recorded in bank or on alts"))
assert(shown("Bag count unavailable") and shown("Goal met in bags") and shown("No supply target"))
assert(shown("1 short") and shown("1 to check") and shown("1 ready") and shown("1 without a target"))
assert(not shown("Item 84"))
local farm
M.routesOpen=function(short) farm=short end
tap("Item 80","RightButton");assert(farm[80]==5)
cmd("bag priorities");tap("Priority errands")
assert(MRFPanelErrands:IsShown() and MRFCharacter.errandDraft.priorityOnly and shown("Item 80") and not shown("Item 84"))
MRFPanelErrands:Hide()
cmd("bag priorities");counts[80]=10;fire("BAG_UPDATE_DELAYED")
assert(shown("0 short") and not shown("3 recorded in bank"))
tap("Item 80");assert(shown("No matching slots"))
cmd("bag priorities");shift=true;tap("Item 83");shift=false
assert(not M.shoppingPriority(83) and not shown("Item 83"))
""")
packStandalone=boot('MRFCharacter={enabled={home=false},tripShoppingHUD={priorities={[80]=true}}}')
packStandalone.execute(ui7+"""
C_Item.GetItemInfo=function(id) return "Item "..id end
function IsShiftKeyDown() return true end
cmd("bag priorities");tap("Item 80")
assert(not M.shoppingPriority(80) and MRFPanelPack:IsShown())
""")
print("0.70.0 shared Bag Desk priorities, carried counts, transfer estimates and Errands handoff passed.")

priorityTransfers=boot('MRFCharacter={tripShoppingHUD={priorities={[80]=true,[81]=true,[82]=true}}}')
priorityTransfers.execute(ui7+"""
local function shown(text)
  for i,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return i end
  end
end
local counts={[80]=2,[81]=0,[83]=0}
C_Item.GetItemCount=function(id) return counts[id] end
C_Item.GetItemInfo=function(id) return "Item "..id end
M.altKey=function() return "Main-Realm" end
M.scanPack=function() return {items={},used=0,slots=20,uncached=0} end
MRFCharacter.pack.targets={[80]=12,[81]=3,[82]=5,[83]=2}
local roster=MRFAccount.roster
roster["Main-Realm"]={when="Today",bankTime="Main scan",bank={[80]=3,[81]=3}}
roster["Alt-Realm"]={when="Yesterday",bagTime="Alt bag scan",bankTime="Alt bank scan",items={[80]=2},bank={[80]=1}}
roster["Other-Elsewhere"]={when="Yesterday",bankTime="Remote scan",bank={[80]=100}}
local allocations=M.transferPlan({[80]=10})
assert(#allocations==1 and allocations[1].left==4 and #allocations[1].sources==3)
assert(allocations[1].sources[1].owner=="Main-Realm" and allocations[1].sources[2].kind=="Bags")
cmd("bag priorities");tap("Priority transfers")
assert(shown("Priority transfers") and shown("1 bag counts to check"))
assert(shown("Main-Realm")<shown("Alt-Realm"))
assert(not shown("Other-Elsewhere") and shown("Uncovered priority supplies"))
tap("Main-Realm")
assert(shown("Pick up 3") and shown("Main scan") and shown("Item 81") and not shown("Item 83"))
tap("Item 80");assert(shown("Live bank locations") and shown("Open your bank outside combat"))
tap("Back to priority transfers");assert(shown("Pick up 3") and shown("Main scan"))
counts[81]=3;fire("BAG_UPDATE_DELAYED")
assert(shown("Item 80") and not shown("Item 81"))
tap("Back to transfer sources");tap("Alt-Realm    •    Bags")
assert(shown("Pick up 2") and shown("Alt bag scan"))
local farm
M.routesOpen=function(shortage) farm=shortage end
tap("Back to transfer sources");tap("Uncovered priority supplies")
assert(shown("Still need 4"))
tap("Item 80");assert(farm[80]==4)
cmd("bag priorities");tap("Priority transfers")
fire("BANKFRAME_OPENED")
local refreshed=false
M.captureBank=function() refreshed=true;roster["Main-Realm"].bankTime="New scan";return "Main-Realm" end
tap("Refresh bank snapshot");assert(refreshed and shown("New scan"))
tap("Back to Bag Desk");assert(MRFPanelPack:IsShown() and shown("Short 10 of 12"))
cmd("priority transfers")
tap("Transfer plan");assert(shown("Crafting supplies"))
tap("Transfer plan");assert(shown("Priority supplies"))
""")
noMeterTransfers=boot('MRFCharacter={enabled={meter=false},tripShoppingHUD={priorities={[80]=true}}}')
noMeterTransfers.execute(ui7+"""
C_Item.GetItemCount=function() return 0 end
MRFCharacter.pack.targets[80]=5
M.altKey=function() return nil end
cmd("priority transfers");tap("Uncovered priority supplies");tap("Back to transfer sources")
assert(MRFPanelCenter:IsVisible())
""")
print("0.71.0 priority transfer pick lists, same-realm snapshots, live quantities and return navigation passed.")

bankSlots=boot()
bankSlots.execute(ui7+"""
local function shown(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
end
local combat,time,pickups=false,10,0
function GetTime() return time end
function InCombatLockdown() return combat end
function GetNumBankSlots() return 1 end
BANK_CONTAINER=-1
C_Container.PickupContainerItem=function() pickups=pickups+1 end
C_Container.GetContainerNumSlots=function(bag) return (bag==-1 or bag==5) and 2 or 0 end
local main={itemID=80,stackCount=2,hyperlink="item:80:2"}
local bag={itemID=80,stackCount=7,hyperlink="item:80:7"}
C_Container.GetContainerItemInfo=function(container,slot)
  return container==-1 and slot==1 and main or container==5 and slot==2 and bag or nil
end
C_Item.GetItemInfo=function(id) return "Item "..id end
cmd("bank find 80")
assert(shown("Open your bank outside combat") and not shown("9 found"))
fire("BANKFRAME_OPENED")
assert(shown("9 found") and shown("Main bank    •    Slot 1") and shown("Bank bag 1    •    Slot 2"))
BankFrame=CreateFrame("Frame","BankFrame",UIParent)
BankFrameItem1=CreateFrame("Button","BankFrameItem1",BankFrame)
BankFrameItem1.GetID=function() return 1 end
tap("Item 80 ×2")
local marker=MRFBankItemMarker
assert(marker:IsShown() and not MRFPanelCenter:IsVisible() and pickups==0)
main.hyperlink="item:80:8"
marker.scripts.OnUpdate(marker,.2)
assert(not marker:IsShown())
BankFrame:Hide()
ElvUI_BankContainerFrame=CreateFrame("Frame","ElvUI_BankContainerFrame",UIParent)
local button=CreateFrame("Button",nil,ElvUI_BankContainerFrame)
button.BagID,button.SlotID=5,2
ElvUI_BankContainerFrame.Bags={[5]={[2]=button}}
cmd("bank find 80");tap("Item 80 ×7")
assert(marker:IsShown())
fire("BANKFRAME_CLOSED");assert(not marker:IsShown())
fire("BANKFRAME_OPENED")
cmd("bank find 80");button:Hide();tap("Item 80 ×7")
assert(not marker:IsShown() and shown("Bank bag 1"))
button:Show()
bag.itemID=81
tap("Item 80 ×7")
assert(not marker:IsShown() and shown("2 found") and not shown("Item 80 ×7"))
combat=true;fire("PLAYER_REGEN_DISABLED")
assert(shown("Open your bank outside combat") and not shown("2 found") and pickups==0)
""")
print("0.72.0 bank slot coordinates, native and ElvUI highlights and stale slot checks passed.")

bankPick=boot('MRFCharacter={tripShoppingHUD={priorities={[80]=true,[81]=true,[82]=true}}}')
bankPick.execute(ui7+"""
local function shown(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
end
local shift,reads=false,0
function IsShiftKeyDown() return shift end
function GetNumBankSlots() return 1 end
BANK_CONTAINER=-1
local carried={[80]=2,[81]=0,[83]=0}
C_Item.GetItemCount=function(id) return carried[id] end
C_Item.GetItemInfo=function(id) return "Item "..id end
MRFCharacter.pack.targets={[80]=7,[81]=2,[82]=1,[83]=9}
local main={{itemID=80,stackCount=2,hyperlink="item:80"},{itemID=81,stackCount=2,hyperlink="item:81",isLocked=true}}
local bag={{itemID=80,stackCount=7,hyperlink="item:80"},{itemID=83,stackCount=9,hyperlink="item:83"}}
C_Container.GetContainerNumSlots=function(id) return (id==-1 or id==5) and 2 or 0 end
C_Container.GetContainerItemInfo=function(id,slot)
  reads=reads+1
  return id==-1 and main[slot] or id==5 and bag[slot] or nil
end
C_Container.PickupContainerItem=function() error("Pick list must not move items") end
cmd("bank pick");assert(shown("Open your bank outside combat") and reads==0)
fire("BANKFRAME_OPENED")
assert(reads==4 and shown("Item 80    •    Take 2") and shown("Item 80    •    Take 3"))
assert(shown("Item 81    •    Locked") and shown("1 still short after bank") and shown("1 bag counts to check"))
assert(not shown("Item 83"))
BankFrame=CreateFrame("Frame","BankFrame",UIParent)
BankFrameItem1=CreateFrame("Button","BankFrameItem1",BankFrame)
BankFrameItem1.GetID=function() return 1 end
shift=true;tap("Item 80    •    Take 2");shift=false
assert(MRFBankItemMarker:IsShown() and MRFPanelCenter:IsVisible())
main[1]=nil;carried[80]=4
fire("PLAYERBANKSLOTS_CHANGED")
assert(not MRFBankItemMarker:IsShown() and not shown("Take 2") and shown("Take 3"))
carried[80]=7; main[2].isLocked=false
fire("BAG_UPDATE_DELAYED")
assert(not shown("Item 80") and shown("Item 81    •    Take 2") and shown("0 still short after bank"))
local roster=MRFAccount.roster
M.altKey=function() return "Main-Realm" end
roster["Main-Realm"]={when="Saved",bankTime="Earlier",bank={[81]=2}}
cmd("priority transfers");tap("Main-Realm");tap("Live bank pick list")
assert(shown("Live bank pick list") and shown("Item 81    •    Take 2"))
tap("Back to priority transfers");assert(shown("Pick up 2") and shown("Back to transfer sources"))
""")
print("0.73.0 live batch bank lookup, quantity caps, locked stacks and kept-open highlights passed.")

attackerCasts=boot()
attackerCasts.execute(ui7+"""
local function has(parent,text)
  for _,f in ipairs(frames) do
    local value=rawget(f,"text")
    if f.parent==parent and f:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
end
local now=100
function GetTime() return now end
local ids={target="Player-1",nameplate1="Player-1",nameplate2="Player-2",nameplate3="Player-3"}
local names={["Player-1"]="Alpha",["Player-2"]="Zulu",["Player-3"]="Observer"}
local targets={nameplate1target=true,nameplate2target=true}
function UnitGUID(u) return ids[u] end
function UnitIsPlayer(u) return ids[u]~=nil end
function UnitCanAttack() return true end
function UnitIsUnit(u) return targets[u] end
function UnitName(u) return names[ids[u]] end
function UnitClass() return "Mage","MAGE" end
function UnitLevel() return 48 end
local cast,channel
function UnitCastingInfo(u)
  if u=="nameplate2" and cast then return "Frostbolt","",23,100000,cast end
  if u=="nameplate3" then return "Ignored spell","",24,100000,110000 end
end
function UnitChannelInfo(u)
  if u=="nameplate1" and channel then return "Blizzard","",25,100000,channel end
end
local db,prefs=MRFCharacter.pvp,MRFCharacter.hudAlerts
db.alerts=true;prefs.attackerRows=1
local strip=MRFPvPWarning
M.refreshPvP()
assert(has(strip,"2 visible") and has(strip,"Alpha") and not has(strip,"Zulu"))
cast=104000;fire("UNIT_SPELLCAST_START","nameplate2")
assert(has(strip,"Casting Frostbolt") and has(strip,"Zulu") and not has(strip,"Ignored spell"))
assert(#db.threatLog==2 and not db.threatLog[1].cast and not db.threatLog[1].since)
now=102;M.refreshPvP();assert(has(strip,"2s") and has(strip,"2.0s"))
channel=103000;fire("UNIT_SPELLCAST_CHANNEL_START","nameplate1")
assert(has(strip,"Channeling Blizzard") and has(strip,"Alpha"))
channel=nil;fire("UNIT_SPELLCAST_CHANNEL_STOP","nameplate1")
assert(has(strip,"Casting Frostbolt") and not has(strip,"Channeling Blizzard"))
targets.nameplate2target=nil
M.refreshPvP();assert(not has(strip,"Frostbolt") and has(strip,"1 visible"))
now=103;targets.nameplate2target=true
M.refreshPvP();assert(has(strip,"0s") and has(strip,"1.0s"))
prefs.attackerCasts=false;prefs.attackerAge=false
M.refreshPvP()
assert(not has(strip,"Frostbolt") and has(strip,"Alpha") and has(strip,"Lv 48") and not has(strip,"3s"))
cmd("bank find |cff1eff00|Hitem:80:0:0:0|h[Thread]|h|r")
assert(MRFPanelCenter:IsVisible())
""")
print("0.74.0 attacker timing, cast and channel order, scope guards and bank item links passed.")

recentThreat=boot()
recentThreat.execute(ui7+"""
local function shown(panel,text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then
      local owner=frame
      while owner do
        if owner==panel then return true end
        owner=rawget(owner,"parent")
      end
    end
  end
end
local now=100
function GetTime() return now end
local ids={player="Player-0",target="Player-1",nameplate1="Player-1",nameplate2="Player-2",nameplate3="Player-3",
  nameplate1target="Player-0",nameplate2target="Player-0",nameplate3target="Player-0"}
local names={["Player-1"]="Alpha",["Player-2"]="Bravo",["Player-3"]="Charlie"}
function UnitGUID(u) return ids[u] end
function UnitIsPlayer(u) return names[ids[u]]~=nil end
function UnitCanAttack() return true end
function UnitIsUnit(u) return ids[u]=="Player-0" end
function UnitName(u) return names[ids[u]] end
function UnitClass() return "Mage","MAGE" end
function UnitLevel() return 48 end
local db=MRFCharacter.pvp
db.alerts=true
M.refreshPvP();local hud=MRFPvPWarning
assert(shown(hud,"3 visible") and #db.threatLog==3)
now=102;M.refreshPvP()
now=103
ids.nameplate1target="Player-other";fire("UNIT_TARGET","nameplate1")
assert(shown(hud,"2 visible"))
ids.nameplate2target=nil;fire("UNIT_TARGET","nameplate2")
ids.nameplate3=nil;ids.nameplate3target=nil
M.refreshPvP();assert(not hud:IsShown())
cmd("radar recent");local panel=MRFPanelRadar
assert(shown(panel,"Alpha") and shown(panel,"Target switched"))
assert(shown(panel,"Bravo") and shown(panel,"Target unconfirmed"))
assert(shown(panel,"Charlie") and shown(panel,"Lost contact"))
assert(shown(panel,"Seen 2s") and shown(panel,"3 recent targeting changes") and #db.threatLog==3)
ids.nameplate1target="Player-0";fire("UNIT_TARGET","nameplate1")
assert(not shown(panel,"Alpha") and shown(hud,"1 visible"))
now=105;ids.nameplate1target="Player-other";fire("UNIT_TARGET","nameplate1")
assert(shown(panel,"3 recent targeting changes") and #db.threatLog==4)
now=194;cmd("radar recent")
assert(shown(panel,"Alpha") and not shown(panel,"Bravo") and not shown(panel,"Charlie"))
now=196;cmd("radar recent")
assert(shown(panel,"No recent targeting changes"))
ids.nameplate1target="Player-0";fire("UNIT_TARGET","nameplate1")
ids.nameplate1target="Player-other";fire("UNIT_TARGET","nameplate1")
assert(shown(panel,"Target switched"))
fire("PLAYER_ENTERING_WORLD");cmd("radar recent")
assert(shown(panel,"No recent targeting changes"))
""")
print("0.75.0 recent targeting transitions, live target events, reacquisition and expiration passed.")


fightTargeting=boot()
fightTargeting.execute(ui7+"""
local now=98
local player="Player-0"
local targetOfEnemy=player
function GetTime() return now end
function UnitGUID(u)
  if u=="player" then return player end
  if u=="target" or u=="nameplate1" then return "Player-1" end
  if u=="targettarget" or u=="nameplate1target" then return targetOfEnemy end
end
function UnitIsPlayer(u) return UnitGUID(u)=="Player-1" end
function UnitCanAttack() return true end
function UnitIsUnit(a,b) return UnitGUID(a)~=nil and UnitGUID(a)==UnitGUID(b) end
function UnitName() return "Alpha" end
function UnitClass() return "Mage","MAGE" end
function UnitLevel() return 48 end

local db=MRFCharacter.pvp
db.alerts=true
M.refreshPvP()
now=100;fire("PLAYER_REGEN_DISABLED");M.refreshPvP()
now=101.5;M.refreshPvP()
now=102;targetOfEnemy="Player-2";fire("UNIT_TARGET","nameplate1")
now=104;targetOfEnemy=player;fire("UNIT_TARGET","nameplate1")
now=108;M.refreshPvP()
now=109;M.refreshPvP()
now=110;db.alerts=false;M.refreshPvP()
now=111;db.alerts=true;M.refreshPvP()
now=112;fire("PLAYER_REGEN_ENABLED")
local record=db.history[1]
local rows=record.targeting
assert(#rows==4 and record.peak==1 and record.targetingSampled)
assert(rows[1].name=="Alpha" and rows[1].class=="MAGE" and rows[1].first==0 and rows[1].last==1.5 and rows[1].ending=="Target switched")
assert(rows[2].first==4 and rows[2].last==4 and rows[2].ending=="Sampling gap")
assert(rows[3].first==8 and rows[3].last==9 and rows[3].ending=="Sampling paused")
assert(rows[4].first==11 and rows[4].last==11 and rows[4].ending=="Combat ended")
M.commandOpen(record);tap("Review targeting")
local function panelHas(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then
      local owner=frame
      while owner do
        if owner==MRFPanelCommand then return true end
        owner=rawget(owner,"parent")
      end
    end
  end
end
assert(panelHas("Alpha") and panelHas("1.5s sampled") and panelHas("Sampling paused"))
fire("PLAYER_REGEN_DISABLED");M.refreshPvP()
for i=1,25 do
  targetOfEnemy=nil;M.refreshPvP()
  targetOfEnemy=player;M.refreshPvP()
end
fire("PLAYER_REGEN_ENABLED")
assert(#db.history[1].targeting==24 and db.history[1].targetingCapped)
db.alerts=false
fire("PLAYER_REGEN_DISABLED");fire("PLAYER_REGEN_ENABLED")
assert(#db.history[1].targeting==0 and not db.history[1].targetingSampled)
M.commandOpen(db.history[1]);tap("Targeting");assert(panelHas("samples unavailable"))
M.commandOpen({when="Earlier",area="Test",duration=1,ending="Combat ended",blows=0,lines={}})
tap("Targeting");assert(panelHas("Earlier fight"))
""")
print("0.76.0 per-fight targeting intervals, pause and gap boundaries, cap and review passed.")


wishlist77=boot()
wishlist77.execute(ui7+"""
local counts={[42]=0,[43]=2,[45]=0}
C_Item.GetItemCount=function(id,bank) assert(bank==false);return counts[id] end
C_Item.GetItemInfo=function(id) return "Target "..id,"item:"..id,nil,nil,nil,nil,nil,nil,nil,123 end
M.wishScores=function() return 2,-1 end
M.rewardComparison=function() end
local shift=false
function IsShiftKeyDown() return shift end
local opened
ForeverDungeonJournal_NS={
  GetItemSource=function() return {mode="bosses",dungeonName="Maraudon",bossName="Test boss"} end,
  OpenItemSource=function(id) opened=id; return true end
}
local function has(text)
  for _,f in ipairs(frames) do
    local value=rawget(f,"text")
    if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
end
assert(M.itemInputID("|Hitem:42|h[Target]|h")==42 and M.itemInputID("item:42:0:-3")==42)
cmd("wish |cff1eff00|Hitem:42:0|h[Target 42]|h|r")
local saved=MRFCharacter.hub.wishes
local original=saved[42]
assert(original and not original.provider and has("Target 42"))
cmd("dungeon loot 42");tap("Attach source")
assert(saved[42]==original and original.provider=="Dungeon Journal" and original.zone=="Maraudon")
tap("Wishlist");tap("Target 42")
assert(opened==42 and not MRFPanelHub:IsShown())
cmd("wish 43");cmd("wish 44")
M.addWish(45,"Completed target");saved[45].done=true
cmd("wishlist")
assert(has("1 missing") and has("1 unknown") and has("1 on hand") and has("1 complete"))
tap("All targets");assert(has("Target 42") and has("Target 44") and not has("Target 43") and not has("Target 45"))
tap("To collect");assert(has("Target 43") and not has("Target 42"))
counts[42]=1;fire("BAG_UPDATE_DELAYED");assert(has("Target 42"))
counts[42]=0;fire("PLAYER_EQUIPMENT_CHANGED");assert(not has("Target 42"))
tap("On hand");assert(has("Target 45") and not has("Target 43"))
tap("Completed")
shift=true;tap("Target 42");shift=false
assert(original.done and opened==42)
cmd("wish 42")
assert(saved[42]==original and original.done and original.provider=="Dungeon Journal")
tap("Target 42","RightButton");assert(not saved[42])
cmd("wish invalid");assert(not saved[0])
""")
print("0.77.0 Wishlist item links, source attachment, completion, stock filters and live refresh passed.")


source78=boot()
source78.execute(ui7+"""
local location="Zulu"
function GetInstanceInfo() return location,"party" end
C_Timer.After=function(delay,fn) if delay<1 then fn() end end
local counts={[202]=1}
C_Item.GetItemCount=function(id)
  if id==206 then return end
  return counts[id] or 0
end
C_Item.GetItemInfo=function(id) return "Gear "..id,"item:"..id end
M.rewardComparison=function() return nil,"No comparable slot" end
local function visible(text)
  for i,f in ipairs(frames) do
    local value=rawget(f,"text")
    if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then return i end
  end
end
local function save(id,zone,source) assert(M.addWish(id,source,zone,"Dungeon Journal")) end
save(201,"Zulu","Boss Sentinel")
save(202,"Zulu","Boss Sentinel")
save(203,"Zulu","Boss Sentinel")
save(206,"Zulu","Boss Sentinel")
save(204,"Zulu","Quest Supplies")
save(205,"Alpha","Boss Sentinel")
for id=207,210 do save(id,"Zulu","Boss Sentinel") end
local wishes=MRFCharacter.hub.wishes
wishes[203].done=true
cmd("dungeon sources")
assert(visible("Zulu    •    Boss Sentinel")<visible("Alpha    •    Boss Sentinel"))
assert(visible("5 needed    •    1 to check    •    1 owned    •    1 complete"))
tap("Zulu    •    Boss Sentinel")
assert(visible("Gear 201") and not visible("Gear 204") and not visible("Gear 205"))
tap("Next");assert(visible("2 / 2") and visible("Gear 203"))
tap("Gear 203");tap("Loot targets")
assert(visible("2 / 2") and visible("Gear 203") and not visible("Gear 204"))
function IsShiftKeyDown() return true end
tap("Gear 203");assert(not wishes[203].done)
tap("Back");tap("All dungeon sources")
assert(visible("6 needed    •    1 to check    •    1 owned    •    0 complete"))
counts[201]=1;fire("BAG_UPDATE_DELAYED")
assert(visible("5 needed    •    1 to check    •    2 owned    •    0 complete"))
location="Alpha";fire("ZONE_CHANGED_NEW_AREA")
assert(visible("Alpha    •    Boss Sentinel")<visible("Zulu    •    Boss Sentinel"))
tap("Alpha    •    Boss Sentinel")
assert(visible("Gear 205") and not visible("Gear 201"))
""")
sourceOff78=boot('MRFCharacter={enabled={home=false}}')
sourceOff78.execute(ui7+"""cmd("dungeon sources");assert(MRFPanelDungeonTargets:IsShown())""")
print("0.78.0 dungeon source isolation, live counts, current-dungeon priority and review return passed.")


pickup79=boot()
pickup79.execute(ui7+"""
local where="Orgrimmar"
function GetRealZoneText() return where end
C_Item.GetItemInfo=function(id) return "Pickup "..id,"item:"..id end
C_Timer.After=function(delay,fn) if delay<1 then fn() end end
local function shown(text)
  for _,frame in ipairs(frames) do
    local value=rawget(frame,"text")
    if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return frame end
  end
end
local actual="|cff1eff00|Hitem:501:0:2|h[Actual item]|h|r"
local function receive(link,suffix,line)
  for _,f in ipairs(frames) do
    if f.events.CHAT_MSG_LOOT and f.events.BAG_UPDATE_DELAYED then
      f.scripts.OnEvent(f,"CHAT_MSG_LOOT","You receive loot: "..link..suffix..".",nil,nil,nil,nil,nil,nil,nil,nil,nil,line)
    end
  end
end
M.addWish(501,"Boss Sentinel","Maraudon","Dungeon Journal")
M.addWish(502,"Quest Scenario","Other dungeon","Dungeon Journal")
receive(actual,"x2",501)
where="Thunder Bluff";receive(actual,"",502)
receive("item:502","",503)
local db=MRFCharacter
assert(db.dungeonPickupHistory[3].link==actual and db.dungeonPickupHistory[3].sourceDetail=="Boss Sentinel")
db.hub.wishes[501]=nil
cmd("dungeon pickups "..actual)
assert(shown("3 received in 2 records") and shown("Received in Orgrimmar") and shown("Received in Thunder Bluff"))
assert(not shown("Pickup 502"))
local tooltip,link
GameTooltip.SetOwner=function() end
GameTooltip.SetHyperlink=function(_,v) link=v end
GameTooltip.AddLine=function(_,v) tooltip=v end
GameTooltip.Show=function() end
shown("Pickup 501    +2").parent.scripts.OnEnter()
assert(link==actual and tooltip:find("Boss Sentinel",1,true) and tooltip:find("Orgrimmar",1,true))
tap("Pickup 501    +2");tap("Loot targets");assert(shown("3 received in 2 records"))
tap("All pickups");assert(shown("Pickup 502"))
tap("Pickup 502","RightButton");assert(shown("1 received in 1 record") and not shown("Pickup 501"))
cmd("receipt");tap("Pickup 501","RightButton")
assert(MRFPanelDungeonTargets:IsShown() and shown("3 received in 2 records"))
cmd("dungeon pickups 999");assert(shown("No retained pickups for this item"))
""")
print("0.79.0 dungeon pickup filters, exact link, source snapshot and receipt handoff passed.")


transit80=boot("""
MRFCharacter={transit={pinned="1411:Undercity"}}
map80,combat80,time80=1411,false,55
function GetServerTime() return time80 end
function InCombatLockdown() return combat80 end
C_Map={GetBestMapForUnit=function() return map80 end,
  GetPlayerMapPosition=function() return {GetXY=function() return .508,.135 end} end}
ticks80={}
C_Timer.NewTicker=function(_,fn) ticks80[#ticks80+1]=fn;return {Cancel=function() end} end
""")
transit80.execute(ui7+"""
local function shown(panel,text)
  for _,f in ipairs(frames) do
    local value=rawget(f,"text")
    if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then
      local owner=f
      while owner do
        if owner==panel then return true end
        owner=rawget(owner,"parent")
      end
    end
  end
end
local function tick()
  for _,fn in ipairs(ticks80) do fn() end
end
local db=MRFCharacter.transit
local hud=MRFTransitStrip
local shift,alt=false,false
function IsShiftKeyDown() return shift end
function IsAltKeyDown() return alt end
tick()
assert(hud:IsShown() and shown(hud,"Undercity") and shown(hud,"Docked"))
hud.scripts.OnMouseUp(hud,"RightButton")
local panel=MRFPanelTransit
assert(shown(panel,"Clear pinned departure"))
local routed,saved=0,0
M.route=function(id,x,y,name) assert(id==1411 and x==.508 and y==.135);routed=routed+1;return true end
M.itinerarySave=function(stop) assert(stop.map==1411);saved=saved+1 end
tap("Undercity")
alt=true;tap("Undercity");alt=false
tap("Undercity","RightButton")
assert(routed==1 and saved==1 and db["1411:Undercity"])
tap("Clear pinned departure")
assert(not db.pinned and not hud:IsShown())
tap("Nearby off");assert(hud:IsShown() and not shown(hud,"Pinned departure"))
tap("Current map")
shift=true;tap("Undercity")
assert(db.pinned=="1411:Undercity")
tap("Grom'gol");shift=false
assert(db.pinned=="1411:Grom'gol, Stranglethorn Vale" and shown(hud,"Grom'gol"))
map80=0
tick();assert(hud:IsShown())
combat80=true;tick();assert(not hud:IsShown())
combat80=false;time80=nil;tick();assert(shown(hud,"Waiting for server clock"))
time80=56
cmd("transit pinned")
tap("Clear pinned departure");assert(not hud:IsShown() and not db.pinned)
map80=1411;tick();assert(hud:IsShown() and shown(hud,"Departures"))
""")
stale80=boot('MRFCharacter={transit={pinned="unknown",auto=false,["1411:Undercity"]=true}}')
stale80.execute(ui7+"""
assert(not MRFCharacter.transit.pinned and MRFCharacter.transit["1411:Undercity"])
cmd("transit pinned");tap("No pinned departure")
assert(MRFPanelTransit:IsShown())
""")
print("0.80.0 persisted transit pin, route modifiers, HUD priority and nearby fallback passed.")


dock81=boot("""
time81=55
function GetServerTime() return time81 end
C_Map={GetBestMapForUnit=function() return 1411 end}
MRFCharacter={itinerary={active=1,trips={{{map=1411,x=.508,y=.135,name="Dock to Undercity",zone="Orgrimmar",icon=4},
  {map=1411,x=.7,y=.2,zone="Orgrimmar",name="Ordinary stop"}},{},{}},hud={mode=3,peaceful=true}}}
""")
dock81.execute(ui7+"""
local function shown(panel,text)
  for _,f in ipairs(frames) do
    local value=rawget(f,"text")
    if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then
      local owner=f
      while owner do
        if owner==panel then return value end
        owner=rawget(owner,"parent")
      end
    end
  end
end
local trip=M.itineraryCurrent()
local old=trip[1]
local stop=M.transitForStop(old)
assert(stop and stop.key=="1411:Undercity")
assert(not M.transitForStop({icon=4,map=1411,x=.7,y=.2,name=old.name}))
assert(not M.transitForStop({transitKey=stop.key,map=1}))
fire("PLAYER_ENTERING_WORLD")
assert(shown(MRFTripHUD,"Leaves"))
cmd("itinerary")
local panel=MRFPanelItinerary
local before=shown(panel,"Leaves")
assert(before and shown(panel,"Ordinary stop"))
time81=56;panel.scripts.OnUpdate(panel,1)
assert(shown(panel,"Leaves")~=before)
local alt=true
function IsAltKeyDown() return alt end
tap("Dock to Undercity")
assert(MRFCharacter.transit.pinned==stop.key and shown(MRFTransitStrip,"Pinned departure"))
cmd("transit");tap("Undercity");alt=false
assert(#trip==2 and trip[1]==old and old.transitKey==stop.key)
local atlas
for _,point in ipairs(M.worldPoints()) do if point.transitKey==stop.key then atlas=point end end
assert(atlas and M.itinerarySave(atlas) and trip[3].transitKey==stop.key)
MRFPanelTransit:Hide()
local active,blocked,index=false,false,1
ShortestPathForever={API={
  JourneyState=function() return {owner="MRF Itinerary",busy=active,blocked=blocked} end,
  Journey=function() return {owner="MRF Itinerary",secondsLeft=42} end,
  NavigateRoute=function() active=true; return true end,
  CurrentStop=function() return index end,
}}
assert(M.launchItinerary())
assert(shown(MRFTripHUD,"~0:42 to stop") and shown(MRFTripHUD,"Leaves"))
index=2;fire("PLAYER_ENTERING_WORLD")
assert(shown(MRFTripHUD,"Ordinary stop") and not shown(MRFTripHUD,"Leaves"))
index=1;blocked=true;fire("PLAYER_ENTERING_WORLD")
assert(shown(MRFTripHUD,"Route blocked") and not shown(MRFTripHUD,"Leaves"))
""")
noTransit81=boot('MRFCharacter={enabled={transit=false}}')
noTransit81.execute(ui7+"""assert(not M.transitForStop);cmd("itinerary");assert(MRFPanelItinerary:IsShown())""")
print("0.81.0 legacy dock matching, live estimates, itinerary pin and active route ETA passed.")


rep82=boot("""
repTime82,repZone82=10,"Barrens"
function GetTime() return repTime82 end
function GetRealZoneText() return repZone82 end
function GetZoneText() return repZone82 end
""")
rep82.execute(ui7+"""
local function shown(text)
  for _,f in ipairs(frames) do
    local value=rawget(f,"text")
    if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then return true end
  end
end
local function change(text) fire("CHAT_MSG_COMBAT_FACTION_CHANGE",text) end
cmd("meter");tap("Start")
change("Reputation with Timbermaw Hold increased by 50.")
change("Reputation with Timbermaw Hold decreased by 20.")
repTime82=70;fire("PLAYER_MONEY")
repZone82="Felwood";fire("ZONE_CHANGED_NEW_AREA")
change("Reputation with Timbermaw Hold decreased by 10.")
change("Reputation with Cenarion Circle increased by 15.")
repTime82=130;fire("PLAYER_MONEY")
repZone82="";fire("ZONE_CHANGED_NEW_AREA")
change("Reputation with Timbermaw Hold increased by 100.")
tap("Save run")
local db=MRFCharacter.meter
local run=db.saved[1]
local areas=run.zoneBreakdown.areas
assert(run.rep==135 and run.factions["Timbermaw Hold"]==120)
assert(areas.Barrens.repElapsed==60 and areas.Barrens.factions["Timbermaw Hold"]==30)
assert(areas.Felwood.repElapsed==60 and areas.Felwood.factions["Timbermaw Hold"]==-10)
assert(not areas["Unknown area"])
repZone82="Barrens"
cmd("meter");tap("Start")
repTime82=190;tap("Save run")
local inactive=run.rep
change("Reputation with Timbermaw Hold increased by 5.")
assert(run.rep==inactive and db.saved[1].rep==0)
db.saved[3]={title="Older totals",recordedZone="Legacy",rep=800,elapsed=160,xp=0,net=0,
  factions={["Legacy faction"]=800}}
db.saved[4]={title="Short run",rep=100,zoneBreakdown={areas={Short={repElapsed=59,factions={["Timbermaw Hold"]=100}}}}}
MRFPanelMeter:Hide()
cmd("farm reputation")
assert(shown("Timbermaw Hold") and shown("Cenarion Circle") and not shown("Legacy faction"))
tap("Timbermaw Hold")
assert(shown("+900 rep/h") and shown("-600 rep/h") and not shown("Short") and not shown("Legacy"))
tap("Barrens")
assert(shown("+30 reputation") and shown("+0 reputation"))
tap("Back to zone rankings")
tap("Timbermaw Hold");tap("Cenarion Circle")
assert(shown("+900 rep/h") and shown("Felwood") and not shown("Barrens"))
""")
print("0.82.0 faction reputation gains, losses, stable-zone time and saved-run rankings passed.")


rep83=boot("""
repTime83,repZone83=10,"Barrens"
function GetTime() return repTime83 end
function GetRealZoneText() return repZone83 end
""")
rep83.execute(ui7+"""
local function shown(panel,text)
  for _,f in ipairs(frames) do
    local value=rawget(f,"text")
    if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then
      local owner=f
      while owner do
        if owner==panel then return true end
        owner=rawget(owner,"parent")
      end
    end
  end
end
local function change(text) fire("CHAT_MSG_COMBAT_FACTION_CHANGE",text) end
local db=MRFCharacter.meter
db.saved[1]={title="Saved camp",zoneBreakdown={areas={Barrens={repElapsed=60,factions={["Cenarion Circle"]=10}}}}}
cmd("meter");tap("Start")
change("Reputation with Timbermaw Hold increased by 10.")
MRFPanelMeter:Hide()
cmd("pace");tap("Reputation")
local panel=MRFPanelFarmPace
assert(shown(panel,"Timbermaw Hold") and shown(panel,"Cenarion Circle"))
tap("Timbermaw Hold");tap("Meter display")
repTime83=20;fire("PLAYER_MONEY")
change("Reputation with Timbermaw Hold increased by 20.")
repTime83=80;fire("PLAYER_MONEY");M.refreshFarmPace();M.renderMeter()
assert(shown(panel,"+1543 rep/h") and shown(MRFRunMeter,"+1543 rep/h"))
tap("Pace window")
assert(shown(panel,"+1200 rep/h") and shown(MRFRunMeter,"+1200 rep/h"))
repZone83="Felwood";repTime83=81;fire("ZONE_CHANGED_NEW_AREA");M.refreshFarmPace();M.renderMeter()
assert(not shown(MRFRunMeter,"+1200 rep/h") and shown(MRFRunMeter,"Timbermaw Hold"))
change("Reputation with Timbermaw Hold decreased by 10.")
repTime83=141;fire("PLAYER_MONEY");M.refreshFarmPace();M.renderMeter()
assert(shown(panel,"-600 rep/h") and shown(MRFRunMeter,"-600 rep/h"))
tap("Timbermaw Hold","RightButton")
assert(shown(MRFPanelFarmZones,"Saved reputation by zone"))
tap("Timbermaw Hold");tap("Cenarion Circle","RightButton")
assert(db.paceFaction=="Cenarion Circle" and shown(MRFRunMeter,"Cenarion Circle") and not shown(MRFRunMeter,"-600 rep/h"))
C_Item.GetItemInfo=function(id) return "Test material "..id end
cmd("pace 43");assert(db.paceItem==43 and shown(MRFRunMeter,"Cenarion Circle") and shown(MRFRunMeter,"Test material 43"))
tap("Reputation");tap("Clear pinned faction")
assert(not db.paceFaction and db.paceItem==43 and not shown(MRFRunMeter,"Cenarion Circle"))
""")
print("0.83.0 pinned faction, whole and recent pace, zone transitions, HUD and saved rankings passed.")


goal84=boot("""
time84=10
function GetTime() return time84 end
function GetRealZoneText() return "Barrens" end
MRFCharacter={meter={saved={},paceFaction="Timbermaw Hold",zonePace=true}}
""")
goal84.execute(ui7+"""
local function shown(panel,text)
  for _,f in ipairs(frames) do
    local value=rawget(f,"text")
    if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then
      local owner=f
      while owner do
        if owner==panel then return true end
        owner=rawget(owner,"parent")
      end
    end
  end
end
local function change(text) fire("CHAT_MSG_COMBAT_FACTION_CHANGE",text) end
local db=MRFCharacter.meter
cmd("rep goal")
local panel=MRFPanelFarmPace
local entry
for _,f in ipairs(frames) do
  if f.kind=="EditBox" and f.parent==panel then entry=f end
end
assert(entry and entry:IsVisible())
local function set(n) entry:SetText(tostring(n));entry.scripts.OnEnterPressed(entry) end
set(-1);assert(not db.repGoals)
set(100)
local target=db.repGoals["Timbermaw Hold"]
assert(target.target==100 and target.net==0)
MRFPanelFarmPace:Hide()
cmd("meter");tap("Start")
change("Reputation with Timbermaw Hold increased by 30.")
change("Reputation with Cenarion Circle increased by 45.")
time84=70;fire("PLAYER_MONEY");M.renderMeter()
assert(target.net==30 and not db.repGoals["Cenarion Circle"])
assert(shown(MRFRunMeter,"~3 min for 70 remaining"))
tap("Pause")
change("Reputation with Timbermaw Hold increased by 300.")
assert(target.net==30 and shown(MRFRunMeter,"70 reputation remaining"))
tap("Save run");tap("Start")
change("Reputation with Timbermaw Hold increased by 70.")
M.renderMeter();assert(target.net==100 and shown(MRFRunMeter,"Goal reached"))
change("Reputation with Timbermaw Hold decreased by 5.")
M.renderMeter();assert(target.net==95 and shown(MRFRunMeter,"5 reputation remaining"))
MRFPanelMeter:Hide();cmd("rep goal")
assert(entry:GetText()=="100")
entry:SetText("110");M.refreshFarmPace();assert(entry:GetText()=="110")
set(110);assert(target.net==95 and target.target==110 and shown(panel,"15 reputation remaining"))
M.farmPaceOpen(nil,"Cenarion Circle",4);set(50)
assert(db.repGoals["Cenarion Circle"].net==0)
tap("Clear");assert(not db.repGoals["Cenarion Circle"] and db.repGoals["Timbermaw Hold"]==target)
""")
restored84=boot('MRFCharacter={meter={saved={},paceFaction="Test faction",repGoals={["Test faction"]={target=500,net=300}}}}')
restored84.execute(ui7+"""cmd("rep goal");assert(MRFPanelFarmPace:IsShown() and MRFCharacter.meter.repGoals["Test faction"].net==300)""")
print("0.84.0 faction goal validation, recorded net progress, ETA, editing and reload passed.")


watch85=boot("""
questList85={{id=501,title="Camp supplies"},{id=502,title="Road patrol"},{id=503,title="Other quest"}}
done85=false
function GetNumQuestLogEntries() return #questList85 end
function GetQuestLogTitle(i)
  local r=questList85[i]
  return r.title,10,nil,false,nil,0,nil,r.id
end
C_QuestLog={GetQuestObjectives=function(id)
  if id==501 then return {{text="First task",finished=true},{text="Second task",finished=done85}} end
  return {{text="Talk to the scout",finished=false}}
end}
""")
watch85.execute(ui7+"""
C_Timer.After=function(_,fn) fn() end
local function frameText(text)
  for _,f in ipairs(frames) do
    local value=rawget(f,"text")
    if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then
      local owner=f
      while owner do
        if owner==MRFPanelQuests then return f end
        owner=rawget(owner,"parent")
      end
    end
  end
end
local function clickRow(label,button)
  local row=frameText(label).parent
  for _,f in ipairs(frames) do
    if f:IsVisible() and f.parent==row and rawget(f,"text")==button then
      f.scripts.OnClick(f);return
    end
  end
  error("Missing "..button)
end
cmd("quests");clickRow("Camp supplies","Watch");clickRow("Road patrol","Watch")
clickRow("Camp supplies","Pin")
local db=MRFCharacter
assert(db.questPin==501 and db.questWatch[501]=="Camp supplies" and db.questWatch[502]=="Road patrol")
cmd("quest watch")
assert(frameText("2 watched") and frameText("1/2") and not frameText("Other quest"))
assert(frameText("Second task"))
done85=true;fire("QUEST_LOG_UPDATE")
assert(frameText("2/2"))
table.remove(questList85,1);fire("QUEST_TURNED_IN",501)
assert(not db.questPin and not db.questWatch[501] and frameText("1 watched") and not frameText("Camp supplies"))
table.remove(questList85,1);fire("QUEST_LOG_UPDATE")
assert(frameText("Road patrol") and frameText("Quest unavailable") and db.questWatch[502])
clickRow("Road patrol","Unwatch")
assert(not db.questWatch[502] and frameText("Watch quests from"))
""")
restored85=boot('MRFCharacter={questWatch={[550]="Saved quest"}}')
restored85.execute(ui7+"""cmd("quest watch");assert(MRFPanelQuests:IsShown() and MRFCharacter.questWatch[550]=="Saved quest");tap("Unwatch");assert(not MRFCharacter.questWatch[550])""")
print("0.85.0 watched quests, objective status, dock pin isolation, turn-in and reload passed.")


errand86=boot("""
MRFCharacter={questWatch={[601]="Watched have pin",[602]="Watched no pin",[603]="Watched unfinished"}}
quests86={{601,"Watched have pin",1},{602,"Watched no pin",1},{603,"Watched unfinished",0},{604,"Ready elsewhere",1}}
function GetNumQuestLogEntries() return #quests86 end
function GetQuestLogTitle(i)
  local r=quests86[i]
  return r[2],20,nil,false,nil,r[3],nil,r[1]
end
function GetQuestUiMapID() return 1 end
C_QuestLog={GetQuestsOnMap=function() return {
  {questID=601,x=.4,y=.3},{questID=602,x=.4,y=.3,isQuestStart=true},
  {questID=603,x=.5,y=.3},{questID=604,x=.6,y=.3}}
end}
C_Map={GetBestMapForUnit=function() return 1 end}
""")
errand86.execute(ui7+"""
C_Timer.After=function(_,fn) fn() end
local function shown(panel,text)
  for _,f in ipairs(frames) do
    local value=rawget(f,"text")
    if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then
      local owner=f
      while owner do
        if owner==panel then return f end
        owner=rawget(owner,"parent")
      end
    end
  end
end
cmd("errands turnins");tap("Ready elsewhere")
cmd("quest watch");tap("Watched errands")
local panel=MRFPanelErrands
assert(shown(panel,"2 watched ready") and shown(panel,"1 mapped"))
assert(shown(panel,"Watched have pin") and shown(panel,"Watched no pin") and shown(panel,"No visible turn-in pin"))
assert(not shown(panel,"Watched unfinished") and not shown(panel,"Ready elsewhere"))
tap("Stage filtered")
local draft=MRFCharacter.errandDraft.stops
assert(draft["quest:601"] and not draft["quest:602"] and not draft["quest:603"] and draft["quest:604"])
tap("Quest watchlist");assert(MRFPanelQuests:IsShown() and shown(MRFPanelQuests,"3 watched"))
table.remove(quests86,1);fire("QUEST_TURNED_IN",601)
assert(not draft["quest:601"] and not MRFCharacter.questWatch[601] and draft["quest:604"])
MRFPanelQuests:Hide();cmd("errands watched")
assert(shown(panel,"1 watched ready") and shown(panel,"0 mapped") and not shown(panel,"Stage filtered").enabled)
tap("Route");tap("Add to trip")
local trip=M.itineraryCurrent()
assert(#trip==1 and trip[1].questID==604)
""")
print("0.86.0 watched errands, mapped staging, filter handoff and turn-in cleanup passed.")


questMap87=boot("""
MRFCharacter={questWatch={[701]="Watched objective",[702]="Watched turn-in",[704]="Watched no map"}}
quest87={{701,"Watched objective",0},{702,"Watched turn-in",1},{703,"Unwatched objective",0},{704,"Watched no map",0}}
map87=1
function GetNumQuestLogEntries() return #quest87 end
function GetQuestLogTitle(i)
  local q=quest87[i]
  return q[2],20,nil,false,nil,q[3],nil,q[1]
end
function GetQuestUiMapID(id) return id==702 and 2 or 1 end
C_Map={GetBestMapForUnit=function() return map87 end,GetMapInfo=function(id) return {name="Zone "..id} end}
C_QuestLog={
  GetNextWaypoint=function(id) if id==701 or id==703 then return 1,.25,.3 end end,
  GetQuestsOnMap=function(id)
    if id==2 then return {{questID=702,x=.4,y=.5},{questID=704,x=.4,y=.5,isQuestStart=true}} end
    return {}
  end
}
""")
questMap87.execute(ui7+"""
C_Timer.After=function(_,fn) fn() end
local function shown(panel,text)
  for i,f in ipairs(frames) do
    local value=rawget(f,"text")
    if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then
      local owner=f
      while owner do
        if owner==panel then return i end
        owner=rawget(owner,"parent")
      end
    end
  end
end
local sent,pins
M.navigateStop=function(p) sent=p end
M.drawMap=function(stops) pins=stops;return true end
cmd("quest watch");tap("Map watched")
local panel=MRFPanelWorld
assert(shown(panel,"2 mapped watched quests") and shown(panel,"1 on this map"))
assert(shown(panel,"Watched objective")<shown(panel,"Watched turn-in"))
assert(not shown(panel,"Unwatched objective") and not shown(panel,"Watched no map"))
tap("Watched turn-in");assert(sent.map==2 and sent.turnIn)
tap("Watched objective","RightButton")
assert(#pins==1 and pins[1].r.name=="Watched objective")
cmd("quest map")
function IsAltKeyDown() return true end
tap("Watched objective")
function IsAltKeyDown() return false end
local trip=M.itineraryCurrent();assert(#trip==1 and trip[1].map==1)
table.remove(quest87,1);fire("QUEST_TURNED_IN",701)
assert(not shown(panel,"Watched objective") and shown(panel,"1 mapped watched quests"))
map87=2;fire("ZONE_CHANGED_NEW_AREA");assert(shown(panel,"1 on this map"))
tap("Layers");tap("Q    •    Quest    •    Shown");tap("Watched quests")
assert(shown(panel,"Enable Quest under Layers"))
tap("Layers");tap("Q    •    Quest    •    Hidden")
map87=1;tap("Locations");assert(shown(panel,"Unwatched objective"))
""")
print("0.87.0 watched quest maps, mapped-only routing, itinerary and live refresh passed.")


where88=boot()
where88.execute(ui7+"""
C_Timer.After=function(_,fn) fn() end
local bank,bag=0,3
C_Container={
  GetContainerNumSlots=function(id) return (id==0 or id==-1) and 1 or 0 end,
  GetContainerItemInfo=function(id)
    local n=id==0 and bag or bank
    if n>0 then return {itemID=808,stackCount=n,hyperlink="item:808"} end
  end
}
C_Item.GetItemInfo=function(id) return "Cloth "..id,"item:"..id end
M.altKey=function() return "Main-Realm" end
local roster=MRFAccount.roster
roster["Main-Realm"]={items={[808]=8},bank={[808]=9},bagTime="Old bags",bankTime="Old bank"}
roster["Bankalt-Realm"]={bank={[808]=21},bankTime="Alt bank date"}
roster["Bagalt-Realm"]={items={[808]=4},bagTime="Alt bag date"}
local function shown(panel,text)
  for _,f in ipairs(frames) do
    local value=rawget(f,"text")
    if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then
      local owner=f
      while owner do
        if owner==panel then return true end
        owner=rawget(owner,"parent")
      end
    end
  end
end
cmd("where |cff1eff00|Hitem:808:0|h[Cloth]|h|r")
local panel=MRFPanelHub
assert(shown(panel,"3 live") and shown(panel,"9 recorded") and shown(panel,"Old bank"))
assert(shown(panel,"Bags ?") and shown(panel,"Bank 21") and shown(panel,"Bags 4") and not shown(panel,"Main-Realm"))
fire("BANKFRAME_OPENED")
assert(shown(panel,"0 live") and not shown(panel,"9 recorded"))
bank=7;fire("PLAYERBANKSLOTS_CHANGED");assert(shown(panel,"7 live"))
bag=1;fire("BAG_UPDATE_DELAYED");assert(shown(panel,"1 live"))
assert(roster["Main-Realm"].items[808]==8 and roster["Main-Realm"].bank[808]==9)
tap("Your bank");assert(shown(MRFPanelCenter,"Live bank locations"))
fire("BANKFRAME_CLOSED");cmd("where 808");assert(shown(panel,"9 recorded"))
local tab,query
M.packOpen=function(t,q) tab,query=t,q end
cmd("find cloth");tap("Cloth 808");assert(shown(panel,"Your carried bags"))
tap("Cloth 808");assert(shown(panel,"All saved characters") and shown(panel,"cloth"))
tap("Cloth 808");tap("Your carried bags");assert(tab==6 and query=="808")
""")
print("0.88.0 item locations, live zero counts, snapshot separation and locator handoffs passed.")


where89=boot()
where89.execute(ui7+"""
C_Timer.After=function(_,fn) fn() end
C_Container={
  GetContainerNumSlots=function(id) return (id==0 or id==-1) and 1 or 0 end,
  GetContainerItemInfo=function(id)
    if id==0 then return {itemID=801,stackCount=2,hyperlink="item:801"} end
  end
}
local names={[801]="Linen Cloth",[802]="Runecloth",[803]="Wool Cloth"}
C_Item.GetItemInfo=function(id) return names[id],names[id] and "item:"..id end
M.altKey=function() return "Main-Realm" end
local roster=MRFAccount.roster
roster["Main-Realm"]={items={[801]=88,[803]=70},bank={[801]=5},bankTime="Saved bank date"}
roster["Alt-Realm"]={bank={[802]=12,[810]=3},bankTime="Alt bank date"}
local function shown(panel,text)
  for _,f in ipairs(frames) do
    local value=rawget(f,"text")
    if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then
      local owner=f
      while owner do
        if owner==panel then return true end
        owner=rawget(owner,"parent")
      end
    end
  end
end
cmd("where cloth")
local panel=MRFPanelHub
assert(shown(panel,"Linen Cloth") and shown(panel,"Runecloth") and not shown(panel,"Wool Cloth"))
assert(shown(panel,"2 matching items") and shown(panel,"1 name unavailable"))
assert(shown(panel,"Bags 2    •    Bank 5") and shown(panel,"Bags 0    •    Bank 12"))
tap("Runecloth");assert(shown(panel,"Alt-Realm") and shown(panel,"Bank 12"))
tap("Runecloth");assert(shown(panel,"2 matching items"))
fire("BANKFRAME_OPENED");tap("Refresh")
assert(shown(panel,"Bags 2    •    Bank 0") and not shown(panel,"Bank 5"))
tap("Trades");tap("All saved characters");tap("Bags");assert(shown(panel,"2 matching items"))
cmd("where");assert(shown(panel,"Find an item"))
local box
for _,f in ipairs(frames) do if f.parent==panel and f.kind=="EditBox" and f:IsVisible() then box=f end end
assert(box and box:IsVisible())
box:SetText("|Hitem:802:0|h[Runecloth]|h");box.scripts.OnEnterPressed(box)
assert(shown(panel,"Item locations") and shown(panel,"Bank 12"))
box:SetText("missing");box.scripts.OnEnterPressed(box)
assert(shown(panel,"No matching item names"))
""")
print("0.89.0 item name totals, bank-only matches, live precedence, search form and view switching passed.")


target90=boot()
target90.execute(ui7+"""
C_Item.GetItemInfo=function(id) return "Supply "..id,"item:"..id end
C_Item.GetItemCount=function() return 3 end
local function shown(panel,text)
  for _,f in ipairs(frames) do
    local value=rawget(f,"text")
    if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then
      local owner=f
      while owner do
        if owner==panel then return true end
        owner=rawget(owner,"parent")
      end
    end
  end
end
local function input(panel)
  for _,f in ipairs(frames) do
    if f.parent==panel and f.kind=="EditBox" and f:IsVisible() then return f end
  end
end
local function save(panel,text)
  local box=assert(input(panel))
  box:SetText(text);box.scripts.OnEnterPressed(box)
end
local targets=MRFCharacter.pack.targets
MRFAccount.roster["Alt-Realm"]={bank={[900]=5}}
cmd("where supply");tap("Supply 900")
local panel=MRFPanelHub
tap("Supply target")
assert(shown(panel,"Edit supply target"))
save(panel,"-1");assert(not targets[900] and shown(panel,"Edit supply target"))
save(panel,"10")
assert(shown(panel,"Manual target 10") and shown(panel,"Short 7") and targets[900]==10)
tap("Supply target","RightButton");assert(M.shoppingPriority(900))
tap("Supply target");assert(input(panel):GetText()=="10")
M.goals.collect=function() return {{id=900,want=15,note="Recipe goal"}} end
save(panel,"0")
assert(not targets[900] and shown(panel,"Short 12") and M.shoppingPriority(900))
tap("Supply 900");assert(shown(panel,"1 matching item"))
tap("Supply 900");tap("Supply target");save(panel,"20")
assert(M.packShortages()[900]==17)
cmd("pack");tap("Supplies")
local pack=MRFPanelPack
local box=assert(input(pack))
box:SetText("900 25");tap("Target")
assert(targets[900]==25 and M.packManualTarget(900)==25)
""")
noPack90=boot('MRFCharacter={enabled={pack=false}}')
noPack90.execute(ui7+"""cmd("where 900");assert(MRFPanelHub:IsShown() and not M.setPackTarget)""")
print("0.90.0 item location goal editing, priority, provider fallback and Bag Desk interoperability passed.")


source91=boot()
source91.execute(ui7+"""
C_Timer.After=function(_,fn) fn() end
local carried,bank=2,1
C_Container={
  GetContainerNumSlots=function(bag) return (bag==0 or bag==-1) and 1 or 0 end,
  GetContainerItemInfo=function(bag)
    local n=bag==0 and carried or bank
    if n>0 then return {itemID=910,stackCount=n,hyperlink="item:910"} end
  end
}
C_Item.GetItemInfo=function(id) return "Stock "..id,"item:"..id end
C_Item.GetItemCount=function(id) return id==910 and carried or 0 end
M.altKey=function() return "Main-Realm" end
local roster=MRFAccount.roster
roster["Main-Realm"]={bank={[910]=5},bankTime="Saved bank date"}
roster["Alt-Realm"]={items={[910]=2},bagTime="Saved alt date",when="Earlier"}
roster["Alt-Other"]={items={[910]=40},bagTime="Other date",when="Earlier"}
MRFCharacter.pack.targets[910]=10
local function shown(panel,text)
  for _,f in ipairs(frames) do
    local value=rawget(f,"text")
    if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then
      local owner=f
      while owner do
        if owner==panel then return true end
        owner=rawget(owner,"parent")
      end
    end
  end
end
cmd("where 910");tap("Plan shortage")
local panel=MRFPanelSupplyRun
assert(shown(panel,"Stock 910") and shown(panel,"Need 1 after transfers"))
fire("BANKFRAME_OPENED")
assert(shown(panel,"Need 5 after transfers") and shown(panel,"Live count"))
bank=0;fire("PLAYERBANKSLOTS_CHANGED")
assert(shown(panel,"Need 6 after transfers") and shown(panel,"Alt-Realm"))
tap("Item locations")
assert(shown(MRFPanelHub,"Stock 910") and shown(MRFPanelHub,"0 live"))
MRFPanelHub:Hide()
cmd("supply item |Hitem:910:0|h[Stock]|h")
assert(shown(panel,"Need 6 after transfers"))
fire("BANKFRAME_CLOSED");assert(shown(panel,"Need 1 after transfers"))
carried=10;fire("BAG_UPDATE_DELAYED");assert(shown(panel,"No confirmed shortage now."))
cmd("supply item 911");assert(shown(panel,"Stock 911") and shown(panel,"No confirmed shortage now."))
""")
print("0.91.0 shortage plan handoff, live bank precedence, realm scope and source refresh passed.")


dock92=boot("""
MRFCharacter={questWatch={[921]="Bounty contract",[922]="Ready supplies",[923]="Scout patrol",[924]="Hidden objective",[925]="Far route"}}
watch92={{921,"Bounty contract",0},{922,"Ready supplies",1},{923,"Scout patrol",0},{925,"Far route",0}}
function GetNumQuestLogEntries() return #watch92 end
function GetQuestLogTitle(i)
  local r=watch92[i]
  return r[2],20,nil,false,nil,r[3],nil,r[1]
end
C_QuestLog={GetQuestObjectives=function(id) return {{text="Test objective",finished=id==922}} end}
combat92=false
function InCombatLockdown() return combat92 end
""")
dock92.execute(ui7+"""
fire("PLAYER_LOGIN")
local dock=MRFFieldDock
local function shown(text)
  for i,f in ipairs(frames) do
    local value=rawget(f,"text")
    if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then
      local owner=f
      while owner do
        if owner==dock then return i,f end
        owner=rawget(owner,"parent")
      end
    end
  end
end
cmd("hud compact")
assert(dock.height==186 and not shown("Watched quests"))
cmd("hud watch")
assert(dock.height==284 and shown("Watched quests"))
assert(shown("Ready supplies")<shown("Bounty contract") and shown("Far route") and not shown("Scout patrol"))
assert(not shown("Hidden objective"))
local _,bounty=shown("Bounty contract")
bounty.parent.scripts.OnClick(bounty.parent,"LeftButton")
assert(MRFCharacter.questPin==921 and shown("Bounty contract")<shown("Ready supplies"))
bounty.parent.scripts.OnClick(bounty.parent,"RightButton")
assert(MRFPanelQuests:IsShown())
MRFPanelQuests:Hide()
table.remove(watch92,1);fire("QUEST_TURNED_IN",921)
assert(not MRFCharacter.questPin and not MRFCharacter.questWatch[921])
combat92=true;fire("PLAYER_REGEN_DISABLED")
assert(dock.height==32 and not shown("Watched quests"))
combat92=false;fire("PLAYER_REGEN_ENABLED")
assert(dock.height==284 and shown("Scout patrol") and not shown("Bounty contract"))
cmd("hud watch");assert(dock.height==186 and not shown("Watched quests"))
cmd("hud full");assert(dock.height==339)
""")
noQuest92=boot('MRFCharacter={enabled={quests=false},dock={watchQuests=true,open=true,compact=true}}')
noQuest92.execute(ui7+"""fire("PLAYER_LOGIN");cmd("hud compact");assert(MRFFieldDock.height==186)""")
print("0.92.0 compact watch preview, pin priority, combat folding and optional modules passed.")


pet93=boot()
pet93.execute(ui7+"""
C_Timer.After=function(_,fn) fn() end
local out,petLevel,inCombat=true,18,false
local previous=UnitExists
function UnitExists(unit) if unit=="pet" then return out end return previous(unit) end
function UnitLevel(unit) return unit=="pet" and petLevel or 20 end
function InCombatLockdown() return inCombat end
local items={931,932,933}
local counts={[931]=3,[932]=2,[933]=50}
local levels={[931]=17,[932]=7}
C_Container={
  GetContainerNumSlots=function(bag) return bag==0 and #items or 0 end,
  GetContainerItemID=function(_,slot) return items[slot] end,
  GetContainerItemInfo=function(_,slot)
    local id=items[slot]
    if id then return {itemID=id,stackCount=counts[id],hyperlink="item:"..id} end
  end
}
C_PetInfo={CanPetEatItem=function(id) return levels[id]~=nil end,GetPetHappiness=function() return 3 end}
C_Item.GetItemInfo=function(id) return "Food "..id,"item:"..id,1,levels[id] end
C_Item.GetItemInfoInstant=function() return nil,nil,nil,nil,134400 end
local function shown(panel,text)
  for _,f in ipairs(frames) do
    local value=rawget(f,"text")
    if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then
      local owner=f
      while owner do
        if owner==panel then return true end
        owner=rawget(owner,"parent")
      end
    end
  end
end
M.planOpen(4)
local panel=MRFPanelPlanner
assert(shown(panel,"5 confirmed") and shown(panel,"3 full benefit") and not shown(panel,"Food 933"))
tap("Pet food reserve");assert(shown(panel,"Ready"))
tap("Pet food reserve");assert(shown(panel,"Short 5"))
counts[931]=6;fire("BAG_UPDATE_DELAYED");assert(shown(panel,"Short 2"))
petLevel=25;fire("PET_UI_UPDATE");assert(shown(panel,"0 full benefit"))
tap("Food 931")
assert(shown(MRFPanelHub,"Item locations") and shown(MRFPanelHub,"Food 931"))
MRFPanelHub:Hide()
M.fieldGuide(2);assert(shown(MRFPanelFieldGuide,"Short 2"))
MRFPanelFieldGuide:Hide()
M.planOpen(4);out=false;fire("UNIT_PET","player")
assert(shown(panel,"Call your pet") and not shown(panel,"Short 2"))
out=true;inCombat=true;fire("PLAYER_REGEN_DISABLED");assert(shown(panel,"outside combat"))
inCombat=false;fire("PLAYER_REGEN_ENABLED");assert(shown(panel,"Short 2"))
""")
noHunter93=boot('MRFCharacter={enabled={hunter=false}}')
noHunter93.execute('M.planOpen(4);local _,status=M.hunterFoodReserve();assert(status=="Enable MRF Hunter for compatibility checks.")')
print("0.93.0 pet food compatibility, reserve counts, live refresh and item restocking passed.")


lock94=boot('class="WARLOCK"')
lock94.execute(ui7+"""
C_Timer.After=function(_,fn) fn() end
local pet,on,dead=true,false,false
function UnitExists(unit) return unit=="pet" and pet end
function UnitName(unit) return unit=="pet" and "Zilthak" or "Test" end
function UnitCreatureFamily(unit) return unit=="pet" and "Felhunter" end
function UnitIsDead(unit) return unit=="pet" and dead end
function UnitHealth() return 120 end
function UnitHealthMax() return 240 end
function UnitLevel(unit) return unit=="pet" and 38 or 40 end
function GetPetActionInfo(i)
  if i==1 then return "PET_ACTION_ATTACK",134400,true,false,false,false end
  if i==2 then return "Devour Magic",134400,false,false,true,on end
  if i==3 then return "Spell Lock",134400,false,false,false,false end
end
local counts={[6265]=4,[5512]=1,[19008]=2,[16895]=1}
local partial=false
C_Item.GetItemCount=function(id,bank)
  assert(bank==false)
  if partial and id==5510 then return end
  return counts[id] or 0
end
C_Item.GetItemInfo=function(id) return "Item "..id end
MRFCharacter.pack.targets[6265]=6
local function shown(panel,text)
  for _,f in ipairs(frames) do
    local value=rawget(f,"text")
    if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then
      local owner=f
      while owner do
        if owner==panel then return true end
        owner=rawget(owner,"parent")
      end
    end
  end
end
M.planOpen(4)
local panel=MRFPanelPlanner
assert(shown(panel,"Felhunter") and shown(panel,"Health 50%"))
assert(shown(panel,"4 carried    •    Target 6    •    Short 2") and shown(panel,"3 carried"))
assert(shown(panel,"Autocast off") and shown(panel,"Manual action") and not shown(panel,"PET_ACTION_ATTACK"))
on=true;fire("PET_BAR_UPDATE");assert(shown(panel,"Autocast on"))
partial=true;fire("BAG_UPDATE_DELAYED");assert(shown(panel,"3 confirmed"))
dead=true;fire("PET_UI_UPDATE");assert(shown(panel,"Resummon your demon"))
tap("Soul shards");assert(shown(MRFPanelHub,"Item locations") and shown(MRFPanelHub,"#6265"))
MRFPanelHub:Hide();M.fieldGuide(2)
assert(shown(MRFPanelFieldGuide,"Short 2") and shown(MRFPanelFieldGuide,"Healthstones"))
MRFPanelFieldGuide:Hide()
pet=false;M.planOpen(4)
assert(shown(panel,"No active demon") and shown(panel,"Soulstones") and not shown(panel,"Spell Lock"))
""")
withoutPack94=boot('class="WARLOCK";MRFCharacter={enabled={pack=false,home=false}}')
withoutPack94.execute('M.planOpen(4);assert(MRFPanelPlanner:IsShown() and #M.warlockSupplies()==3)')
print("0.94.0 Warlock demon status, stone ranks, shard targets, action refresh and optional modules passed.")


kit95=boot('class="MAGE";MRFCharacter={classSupplyKit={950}}')
kit95.execute(ui7+"""
local count=2
function IsShiftKeyDown() return shift95==true end
C_Item.GetItemCount=function(id) return id==950 and count or 0 end
C_Item.GetItemInfo=function(id) return "Kit item "..id,"item:"..id end
local function shown(panel,text)
  for _,f in ipairs(frames) do
    local value=rawget(f,"text")
    if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then
      local owner=f
      while owner do
        if owner==panel then return true end
        owner=rawget(owner,"parent")
      end
    end
  end
end
assert(M.setPackTarget(950,5))
cmd("class kit")
local panel=MRFPanelFieldGuide
assert(shown(panel,"Kit item 950") and shown(panel,"Short 3"))
count=5;fire("BAG_UPDATE_DELAYED");assert(shown(panel,"Ready"))
local input
for _,f in ipairs(frames) do if f.parent==panel and f.kind=="EditBox" then input=f end end
input:SetText("|Hitem:951:0|h[Second]|h");tap("Add item")
assert(#MRFCharacter.classSupplyKit==2)
input:SetText("951");input.scripts.OnEnterPressed(input);assert(#MRFCharacter.classSupplyKit==2)
shift95=true;tap("Kit item 950");shift95=false
assert(M.shoppingPriority(950))
tap("Kit item 950","RightButton")
assert(M.packManualTarget(950)==5 and M.shoppingPriority(950) and #MRFCharacter.classSupplyKit==1)
tap("Kit item 951");assert(shown(MRFPanelHub,"Item locations"))
cmd("guide");assert(shown(panel,"Preparation") and not input:IsVisible())
""")
print("0.95.0 class supply kit tracking, counts, Bag Desk integration and navigation passed.")


source96=boot()
source96.execute(ui7+"""
local result={mode="bosses",dungeonName="Test dungeon",bossName="Original boss"}
ForeverDungeonJournal_NS={GetItemSource=function() return result end}
C_Item.GetItemInfo=function(id) return "Test item","item:"..id end
M.rewardComparison=function() end
local function visible(text)
  for _,f in ipairs(frames) do
    local value=rawget(f,"text")
    if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then return f end
  end
end
cmd("dungeon loot 42");tap("Save to Wishlist")
local wishes=MRFCharacter.hub.wishes
local saved=wishes[42]
saved.done=true
assert(M.recordDungeonPickup(42,1,"Instance","item:42"))
local old=MRFCharacter.dungeonPickupHistory[1]
assert(not visible("Update source"))

result={mode="quests",dungeonName="New dungeon",questName="New quest"}
tap("Review item")
assert(visible("New dungeon") and visible("Saved source: Test dungeon") and visible("Original boss"))
assert(saved.zone=="Test dungeon" and visible("Update source"))
tap("Update source")
assert(wishes[42]==saved and saved.done and saved.zone=="New dungeon" and saved.detail:find("New quest",1,true))
assert(old.source=="Test dungeon" and old.sourceDetail:find("Original boss",1,true))
assert(not visible("Update source"))
assert(M.recordDungeonPickup(42,1,"New dungeon","item:42"))
assert(MRFCharacter.dungeonPickupHistory[1].source=="New dungeon")

result={mode="bosses",dungeonName="Unknown source"}
tap("Review item");assert(visible("Keeping your saved source") and not visible("Update source"))
result=nil
tap("Review item");assert(visible("No source was found") and not visible("Update source"))
ForeverDungeonJournal_NS=nil
tap("Review item");assert(visible("Enable Forever Dungeon Journal") and saved.zone=="New dungeon")
""")
print("0.96.0 explicit Wishlist source updates, completion and pickup history preservation, and provider fallbacks passed.")


source97=boot()
source97.execute(ui7+"""
local scanCalls,combat,opened=0,false,nil
function InCombatLockdown() return combat end
function GetItemInfo(id) return "Review fixture","item:"..id end
local journal=CreateFrame("Frame","ForeverDungeonJournalFrame")
journal:Hide()
ForeverDungeonJournal_NS={
  GetItemSource=function(id)
    if id==42 then return {mode="bosses",dungeonName="First dungeon",bossName="First boss"} end
  end,
  ItemDropSources=function(id)
    assert(not combat)
    scanCalls=scanCalls+1
    if id~=42 then return {} end
    local alternate={dungeon="Second dungeon",index=2,boss="Second boss"}
    return {{dungeon="First dungeon",index=1,boss="First boss"},alternate,alternate,{dungeon="Incomplete"}}
  end,
  ToggleJournal=function() journal:Show() end,
  OpenSearchResult=function(result) opened=result end
}
local function visible(text)
  for _,f in ipairs(frames) do
    local value=rawget(f,"text")
    if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then return f end
  end
end
M.rewardComparison=function() end
M.addWish(42,"Boss    •    First boss","First dungeon","Dungeon Journal")
cmd("dungeon loot 42")
assert(scanCalls==1 and visible("Source 1/2") and visible("First boss") and not visible("Update source"))
tap("Source 1/2")
assert(visible("Second boss") and visible("Saved source: First dungeon") and scanCalls==1)
local saved=MRFCharacter.hub.wishes[42]
assert(saved.zone=="First dungeon")
saved.done=true
tap("Update source")
assert(saved.zone=="Second dungeon" and saved.done)
cmd("dungeon loot 42")
assert(visible("Source 2/2") and not visible("Update source"))
tap("Open source")
assert(opened.itemID==42 and opened.bossIndex==2 and opened.dungeonName=="Second dungeon")
assert(opened.kind=="item" and opened.mode=="bosses" and not MRFPanelDungeonLoot:IsShown())

combat=true
cmd("dungeon loot 43")
assert(scanCalls==2 and visible("Look up the dungeon source after combat") and not visible("Source 2/2"))
combat=false;fire("PLAYER_REGEN_ENABLED")
assert(scanCalls==3 and visible("No source was found") and not visible("Source 1/2"))
ForeverDungeonJournal_NS.ItemDropSources=function() error("Unsupported optional lookup") end
cmd("dungeon loot 42")
assert(visible("First boss") and visible("Saved source: Second dungeon"))

local provider=ForeverDungeonJournal_NS
provider.SHARED_LOOT_IDS={[44]=true}
provider.SHARED_BY_BOSS={["Open dungeon"]={},["Locked dungeon"]={}}
provider.DB={
  ["Open dungeon"]={bosses={{name="Shared boss"},{name="Hidden boss"}}},
  ["Locked dungeon"]={bosses={{name="Locked boss"}}}
}
provider.IsDungeonLocked=function(zone) return zone=="Locked dungeon" end
provider.RPGBossHidden=function(_,boss) return boss.name=="Hidden boss" end
provider.GetBossSharedLoot=function(zone,boss)
  assert(zone=="Open dungeon" and boss.name=="Shared boss")
  return {{44,"Shared item"}}
end
cmd("dungeon loot 44")
assert(visible("Shared boss") and not visible("Source 1/2"))
tap("Save to Wishlist")
assert(MRFCharacter.hub.wishes[44].zone=="Open dungeon")
""")
print("0.97.0 alternate and shared drops, explicit selection, exact navigation and optional provider fallbacks passed.")


recipe98=boot()
recipe98.execute(ui7+"""
local linked,combat,close=false,false,false
function IsTradeSkillLinked() return linked end
function InCombatLockdown() return combat end
function GetTradeSkillLine() return close and "UNKNOWN" or "Smelting" end
function GetNumTradeSkills() return close and 0 or 5 end
function GetTradeSkillRecipeLink(i)
  return ({[2]="|Henchant:2657|h[Copper Bar]|h",[3]="spell:2659",[4]="spell:2659",[5]="spell:99999"})[i]
end
function GetTradeSkillNumReagents(i) return i==2 and 1 or 2 end
function GetTradeSkillReagentItemLink(i,j)
  if i==3 and j==2 then return nil end
  return "item:"..(i==2 and 2770 or j==1 and 2840 or 3576)
end
function GetTradeSkillReagentInfo(i,j) return nil,nil,i==4 and j==2 and 2 or 1 end
C_Item.GetItemInfo=function(id) return id==3576 and "Tin Bar" or "Test item" end
local function visible(text)
  for _,f in ipairs(frames) do
    local value=rawget(f,"text")
    if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then return f end
  end
end
local pinned=M.goals.recipes[2659]
local original=pinned[6]
assert(original==1)
cmd("workshop");tap("Recipe check");tap("Scan recipes")
assert(visible("2 checked") and visible("1 differ") and visible("0 unreadable"))
assert(visible("Bronze Bar") and visible("Tin Bar  1 → 2"))
assert(pinned[6]==original and not visible("Fee 5%"))
linked=true;tap("Scan recipes")
assert(visible("Open your own profession window") and not visible("Bronze Bar"))
linked=false;combat=true;tap("Scan recipes")
assert(visible("Scan your profession after combat"))
combat=false;close=true;tap("Scan recipes")
assert(visible("Open your profession, show learned recipes"))

C_TradeSkillUI={
  GetBaseProfessionInfo=function() return {professionName="Modern test"} end,
  GetAllRecipeIDs=function() return {2657,2657,2659,99999} end,
  GetRecipeInfo=function(id) return {learned=id~=99999} end,
  GetRecipeSchematic=function(id,recraft)
    assert(recraft==false)
    if id==2657 then return {reagentSlotSchematics={
      {reagentType=1,reagents={{itemID=2770}},quantityRequired=1},
      {reagentType=2,reagents={{itemID=1}},quantityRequired=3}
    }} end
    return {reagentSlotSchematics={{reagentType=1,reagents={{itemID=3576},{itemID=2840}},quantityRequired=1}}}
  end
}
tap("Scan recipes")
assert(visible("1 checked") and visible("0 differ") and visible("1 unreadable"))
assert(visible("No differences in readable recipes"))
tap("Margins")
assert(visible("Fee 5%") and visible("Capture"))
""")
print("0.98.0 recipe checks passed for legacy and schematic readers, duplicate rows, incomplete data, and read-only results.")


recipe99=boot()
recipe99.execute(ui7+"""
function GetTradeSkillLine() return "Smelting" end
function GetNumTradeSkills() return 1 end
function GetTradeSkillRecipeLink() return "spell:2659" end
function GetTradeSkillNumReagents() return 2 end
function GetTradeSkillReagentItemLink(_,j) return "item:"..(j==1 and 2840 or 3576) end
function GetTradeSkillReagentInfo(_,j) return nil,nil,j==1 and 1 or 2 end
local names={[2840]="Copper Bar",[3576]="Tin Bar"}
local counts={[2840]=3,[3576]=1}
local quotes={[3576]=2000}
C_Item.GetItemInfo=function(id) return names[id],"item:"..id end
C_Item.GetItemCount=function(id,bank) assert(bank==false); return counts[id] end
M.marketPrice=function(id) return quotes[id] end
local route,located
M.routesOpen=function(need) route=need end
M.itemLocationSearch=function(id) located=id end
local function visible(text)
  for _,f in ipairs(frames) do
    local value=rawget(f,"text")
    if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then return f end
  end
end
M.goals.db.plan[2659]=3
cmd("workshop");tap("Recipe check");tap("Scan recipes")
tap("Bronze Bar")
assert(visible("3 crafts") and visible("Required 3 → 6") and visible("Short 2 → 5"))
assert(visible("Copper Bar") and visible(M.coinText(4000).." → "..M.coinText(10000)))
tap("Back to recipe results")
assert(visible("1 differ") and visible("Tin Bar  1 → 2"))
tap("Bronze Bar")
counts[3576]=4
fire("BAG_UPDATE_DELAYED")
assert(visible("Short 0 → 2") and visible(M.coinText(0).." → "..M.coinText(4000)))
quotes[3576]=nil
counts[2840]=nil
fire("BAG_UPDATE_DELAYED")
assert(visible("Short ? → ?") and visible("Unknown → Unknown"))
tap("Find farms for scanned shortages")
assert(route[3576]==2 and route[2840]==nil and not MRFPanelWorkshop:IsShown())
assert(M.goals.db.plan[2659]==3 and M.goals.recipes[2659][6]==1)
cmd("workshop");tap("Recipe check");tap("Scan recipes")
M.goals.db.plan[2659]=nil
tap("Bronze Bar")
assert(visible("1 craft") and visible("No confirmed scanned shortages"))
tap("Tin Bar")
assert(located=="3576" and not MRFPanelWorkshop:IsShown())
""")
print("0.99.0 batch reagent review, live bag counts, complete quotes, and scoped handoffs passed.")


one=boot()
one.execute(ui7+"""
local kind,combat=nil,false
function IsInInstance() return kind~=nil,kind end
function InCombatLockdown() return combat end
local function visible(text)
  for _,f in ipairs(frames) do
    local value=rawget(f,"text")
    if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then return f end
  end
end
local function edit()
  for _,f in ipairs(frames) do
    if f.kind=="EditBox" and f.parent==MRFPanelHome and f:IsVisible() then return f end
  end
end
cmd("tools profession shortages")
assert(visible("Recipe check") and not visible("Bag Desk"))
tap("Recipe check","RightButton")
assert(MRFCharacter.favorites.recipecheck and #MRFCharacter.recentTools==0)
local input=assert(edit())
input.scripts.OnEnterPressed(input)
assert(MRFPanelWorkshop:IsShown() and visible("Scan your profession"))
assert(MRFCharacter.recentTools[1]=="recipecheck")
MRFPanelWorkshop:Hide()
cmd("tools");input=assert(edit());input:SetText("no possible results")
input.scripts.OnTextChanged(input,true)
assert(visible("No active tools match"))
tap("Recent")
assert(visible("Recipe check") and not edit())
tap("Recipe check");assert(#MRFCharacter.recentTools==1)
MRFPanelWorkshop:Hide()

M.questWatchSnapshot=function() return {{ready=true},{ready=true,failed=true},{}} end
M.readyQuestTurnIns=function() return {{watched=true,stop={}}, {watched=false,stop={}}} end
M.packShortages=function() return {[100]=2,[101]=4},1 end
M.shoppingPriority=function(id) return id==100 end
cmd("readiness")
assert(visible("3 readable watched") and visible("1 ready to turn in") and visible("1 can be staged"))
assert(visible("2 goals short") and visible("1 priority short"))
tap("Watched quests","RightButton")
tap("Bag Desk supplies","RightButton")
assert(M.readinessQueueCount()==2)
kind="party"
function GetInstanceInfo() return "Example dungeon",kind end
C_Item.GetItemCount=function() return 0 end
M.addWish(101,"Boss Test","Example dungeon","Dungeon Journal")
M.addWish(102,"Boss Elsewhere","Other dungeon","Dungeon Journal")
cmd("readiness")
assert(visible("Example dungeon") and visible("1 needed") and not visible("2 needed"))
tap("Dungeon loot targets","RightButton")
kind="pvp"
M.currentMatchScore=function() return {blows=2,deaths=1,hk=5} end
cmd("readiness")
assert(visible("2 final blows") and visible("5 HK"))
kind=nil
M.dockRun=function() return "Run active" end
M.meterPendingRun=function() return {title="Example farm",count=12},65,true end
cmd("readiness")
assert(visible("Example farm") and visible("1m 05s"))
cmd("action queue")
assert(visible("3 / 12 actions") and visible("Dungeon loot targets"))
local opened
M.packOpen=function(tab) opened=tab end
tap("Bag Desk supplies")
assert(opened==7 and not MRFPanelReadiness:IsShown())
fire("PLAYER_LOGIN")
cmd("hud compact")
assert(MRFFieldDock.height==186)
cmd("hud queue")
assert(MRFFieldDock.height==214 and visible("My queue    •    3 actions"))
tap("My queue    •    3 actions")
assert(MRFPanelReadiness:IsShown() and visible("3 / 12 actions"))
tap("Watched quests","RightButton");assert(M.readinessQueueCount()==2)
cmd("hud queue")
assert(MRFFieldDock.height==186)
""")
oneRestored=boot('MRFCharacter={enabled={pvp=false},actionQueue={"rivals","training"},recentTools={"stats","readiness"}}')
oneRestored.execute(ui7+"""
cmd("action queue")
assert(M.readinessQueueCount()==2)
tap("Nemesis profiles","RightButton")
assert(M.readinessQueueCount()==1 and MRFCharacter.actionQueue[1]=="training")
cmd("tools");tap("Recent")
local found=false
for _,frame in ipairs(frames) do
  if frame:IsVisible() and type(rawget(frame,"text"))=="string" and frame.text:find("PvP statistics",1,true) then found=true end
end
assert(not found)
""")
print("1.0.0 Dashboard search, favorites and recents, contextual readiness, saved queues, and compact dock handoffs passed.")


audit100=boot()
audit100.execute(ui7+"""
local changes=0
function DisableAddOn() changes=changes+1 end
function EnableAddOn() changes=changes+1 end
cmd("audit")
for _,button in ipairs(frames) do
  if button.kind=="Button" and rawget(button,"text")=="Compare" and button:IsVisible() then
    button.scripts.OnClick(button,"LeftButton")
    break
  end
end
tap("HunterForever (");tap("Retest in-game")
assert(MRFCharacter.auditDecisions.HunterForever=="retest")
tap("Back to comparisons");tap("HunterForever (")
tap("Use MRF for this feature")
assert(MRFCharacter.auditDecisions.HunterForever=="mrf")
tap("Clear decision")
assert(not MRFCharacter.auditDecisions.HunterForever and changes==0)
""")
print("1.0.0 per-character overlap decisions and read-only addon review passed.")


queue110=boot('MRFCharacter={enabled={pvp=false},actionQueue={"watched","supplies","training","rivals"},actionQueueDone={training=true}}')
queue110.execute(ui7+"""
local shift,combat=false,false
function IsShiftKeyDown() return shift end
function InCombatLockdown() return combat end
local function visible(text)
  for _,f in ipairs(frames) do
    local value=rawget(f,"text")
    if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then return f end
  end
end
local function finder()
  for _,f in ipairs(frames) do
    if f.kind=="EditBox" and f.parent==MRFPanelHome and f:IsVisible() then return f end
  end
end

cmd("tools dungeon   loot")
local search=assert(finder())
search.scripts.OnEnterPressed(search)
assert(MRFPanelDungeonLoot:IsShown() and MRFCharacter.recentTools[1]=="dungeonreview")
MRFPanelDungeonLoot:Hide()
cmd("tools dungeon loot targets")
search=assert(finder());search.scripts.OnEnterPressed(search)
assert(MRFPanelDungeonTargets:IsShown() and MRFCharacter.recentTools[1]=="dungeontargets")
MRFPanelDungeonTargets:Hide()

cmd("action queue")
assert(visible("4 / 12 actions") and visible("1 done"))
tap("Reorder")
tap("Bag Desk supplies")
assert(MRFCharacter.actionQueue[1]=="supplies")
tap("Watched quests","RightButton")
assert(MRFCharacter.actionQueue[2]=="training" and MRFCharacter.actionQueue[3]=="watched")
tap("Done ordering")
tap("Hide done")
assert(not visible("Ability training") and MRFCharacter.hideDoneActions)
tap("Show all")
assert(visible("Ability training"))
shift=true;tap("Ability training");shift=false
assert(not MRFCharacter.actionQueueDone.training)
shift=true;tap("Ability training");shift=false
assert(MRFCharacter.actionQueueDone.training)
local preview=M.readinessQueuePreview(3)
assert(#preview==2 and preview[1].id=="supplies" and preview[2].id=="watched")
local opened
M.packOpen=function(tab) opened=tab end
cmd("action next")
assert(opened==7 and not MRFPanelReadiness:IsShown())

M.questWatchSnapshot=function()
  return {{id=1234,title="Quest fixture",ready=true,objectiveCount=0,next="Turn in"}}
end
fire("PLAYER_LOGIN")
cmd("hud watch")
assert(MRFFieldDock.height==236)
cmd("hud queue preview")
assert(MRFFieldDock.height==312 and visible("Bag Desk supplies") and visible("Quest fixture"))
shift=true;tap("Bag Desk supplies");shift=false
assert(MRFCharacter.actionQueueDone.supplies and MRFFieldDock.height==288)
local watchOpened
M.actions.quests=function(view) watchOpened=view end
cmd("action next")
assert(watchOpened=="Watched")
watchOpened=nil
combat=true
cmd("action next");assert(not watchOpened)
fire("PLAYER_REGEN_DISABLED");assert(MRFFieldDock.height==32)
combat=false;fire("PLAYER_REGEN_ENABLED")
assert(MRFFieldDock.height==288)
cmd("hud queue preview")
assert(MRFFieldDock.height==264 and not visible("Bag Desk supplies"))

cmd("action queue")
tap("Bag Desk supplies","RightButton")
assert(not MRFCharacter.actionQueueDone.supplies and M.readinessQueueCount()==3)
""")
print("1.1.0 queue ordering, completion, dock previews, combat bounds and ranked tool search passed.")


pvp120=boot()
pvp120.execute(ui7+"""
local now=1800000000
local days=86400
function GetServerTime() return now end
local function event(guid,name,kind,mode,age,zone,class)
 return {guid=guid,name=name,kind=kind,mode=mode,at=age and now-age,zone=zone,when="Fixture",class=class}
end
local rival,other="Player-2","Player-3"
local stats=MRFCharacter.pvp.stats
stats.recent={
 event(rival,"Rival Guy","k","world",90,"Valley","WARRIOR"),
 event(rival,"Rival Guy","d","world",120,"Valley","WARRIOR"),
 event(other,"Other Player","k","bg",2*days,"Battleground","MAGE"),
 event(rival,"Rival Guy","d","world",7*days,"Valley","WARRIOR"),
 event(other,"Other Player","k","bg",8*days,"Battleground","MAGE"),
 event(rival,"Rival Guy","d","world",9*days,"Valley","WARRIOR"),
 event(rival,"Undated","k","world",nil,"Valley","WARRIOR"),
 event(rival,"Future","k","world",-1,"Valley","WARRIOR")
}
local function visible(text)
 for _,f in ipairs(frames) do
  local value=rawget(f,"text")
  if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then return f end
 end
end
cmd("pvp review")
assert(visible("2K / 1D vs 1K / 2D") and visible("2 undated or outside server time"))
tap("Rival breakdown")
assert(visible("Rival Guy") and visible("Current 1K / 1D    •    Prior 0K / 2D"))
tap("Rival Guy")
assert(visible("Clear filter") and visible("Current    •    7 days"))
assert(not visible("Other Player") and not visible("Undated"))
tap("Kill|r    ")
assert(MRFPanelPvPStats:IsShown() and visible("Confirmed by PARTY_KILL"))
tap("Back to review")
assert(MRFPanelPvPReview:IsShown() and visible("Clear filter"))
tap("Current  >")
assert(visible("Preceding    •    7 days") and visible("Rival Guy") and not visible("Other Player"))
tap("Clear filter");assert(visible("Other Player"))
tap("All PvP  >")
assert(visible("World") and not visible("Other Player"))
tap("Zones");assert(visible("Valley") and not visible("Battleground"))
tap("Classes");assert(visible("WARRIOR") and not visible("MAGE"))
assert(MRFCharacter.pvpReview.mode==2)

cmd("pvp review")
assert(visible("1K / 1D vs 0K / 2D"))
assert(M.statsKill("Player-4"))
assert(visible("2K / 1D vs 0K / 2D"))
stats.recent={}
for i=1,60 do stats.recent[i]=event(rival,"Rival Guy","d","world",i,"Valley","WARRIOR") end
M.refreshPvPReview()
assert(visible("The retained history ends within these windows") and visible("Partial retention"))
function GetServerTime() return nil end
M.refreshPvPReview();assert(visible("Time unavailable"))
""")
print("1.2.0 PvP period boundaries, retained coverage, scoped breakdowns, result navigation, and live refresh passed.")


drops130=boot()
drops130.execute(ui7+"""
local combat,calls=false,0
function InCombatLockdown() return combat end
C_Item.GetItemInfo=function(id) return id==42 and "Wind Silk" or "Other item","item:"..id end
LibQuestieDB={
 Item={npcDrops=function(id)
   assert(not combat);calls=calls+1
   return id==42 and {7,9,9,"missing"} or {}
 end},
 Npc={name=function(id) if id==9 then return "Catalog Beast" end end}
}
local db=MRFCharacter.meter
db.saved={{mobs={
 a={id=7,name="Observed Beast",zone="Sand Dunes",n=2,drops={[42]=2}},
 b={id=7,name="Observed Beast",zone="Dry Valley",n=4,drops={[42]=3}},
 c={id=7,name="Observed Beast",zone="No item here",n=1,drops={[43]=1}},
 d={id=8,name="Receipt Beast",zone="Woodland",n=2,drops={[42]=1}}
}}}
local function visible(text)
 for _,f in ipairs(frames) do
  local value=rawget(f,"text")
  if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then return f end
 end
end
cmd("drop sources |Hitem:42:0|h[Wind Silk]|h")
assert(visible("3 creature sources") and visible("Observed ×5") and visible("Dry Valley, Sand Dunes"))
assert(visible("Catalog Beast") and visible("Receipt Beast") and not visible("No item here"))
assert(not visible("Build index"))
tap("All sources")
assert(visible("2 creature sources") and not visible("Catalog Beast"))
for _,button in ipairs(frames) do
  if button.kind=="Button" and button.x==480 and rawget(button,"text")=="Observed" and button:IsVisible() then
    button.scripts.OnClick(button,"LeftButton");break
  end
end
assert(visible("2 creature sources") and not visible("Receipt Beast"))
tap("Catalog Beast")
assert(visible("QuestieDB only") and visible("Wind Silk") and visible("Build index"))
tap("Back to sources")
assert(visible("Catalog Beast") and visible("2 creature sources"))
local before=calls
combat=true;fire("PLAYER_REGEN_DISABLED")
assert(calls==before and visible("QuestieDB lookups resume after combat"))
combat=false;fire("PLAYER_REGEN_ENABLED");assert(calls>before and visible("Catalog Beast"))
LibQuestieDB=nil
cmd("drop sources 42")
assert(visible("QuestieDB is unavailable") and visible("Observed ×5") and not visible("Catalog Beast"))
MRFPanelDrops:Hide()
cmd("where 42");tap("Creature drop sources")
assert(MRFPanelDrops:IsShown() and visible("Wind Silk"))
tap("Return to item")
assert(MRFPanelHub:IsShown() and visible("Your carried bags"))
MRFPanelHub:Hide()
M.packShortages=function() return {[42]=5},0 end
M.supplyRunOpen(2,42)
tap("Creature drop sources")
assert(MRFPanelDrops:IsShown() and visible("Wind Silk"))
tap("Return to item");assert(MRFPanelSupplyRun:IsShown() and visible("Short 5"))
""")
print("1.3.0 item-first drops, observed zones, optional provider, creature drill-down and round-trip handoffs passed.")


spots140=boot()
spots140.execute(ui7+"""
local x,y,extra,id,n=.21,.42,nil,42,3
C_Map={GetBestMapForUnit=function() return 51 end,GetPlayerMapPosition=function()
 return {GetXY=function() return x,y end}
end}
function GetRealZoneText() return "Receipt Valley" end
function GetNumLootItems() return 1 end
function GetLootSlotLink() return "item:"..id end
function GetLootSourceInfo() return "Creature-0-1-2-3-7-111",n,extra end
C_Item.GetItemInfo=function(item) return "Material "..item end
local function visible(text)
 for _,f in ipairs(frames) do
  local value=rawget(f,"text")
  if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then return f end
 end
end
local function receipt()
 fire("LOOT_OPENED");fire("CHAT_MSG_LOOT","You receive loot: |Hitem:"..id.."|h[Material]|hx"..n..".")
end
cmd("meter");tap("Start");MRFPanelMeter:Hide()
receipt()
local run=MRFCharacter.meter.pending
assert(run.itemSpotCount==1 and run.itemSpots["42/51/4/8"].n==3)
cmd("drop sources 42");tap("Farm spots")
assert(visible("1 recorded spot") and visible("21.0, 42.0") and visible("3 attributed units"))
x=.22;receipt()
assert(visible("6 attributed units") and visible("21.0, 42.0"))
x=.51;extra=true;receipt();extra=nil
assert(run.itemSpotCount==1 and visible("6 attributed units"))
id=43;receipt();id=42
assert(run.itemSpotCount==2 and visible("1 recorded spot"))
receipt()
assert(run.itemSpotCount==3 and visible("2 recorded spots"))
run.itemSpotCount=180
x=.72;receipt()
assert(visible("2 recorded spots") and visible("reached the location limit"))
x=.21;receipt()
assert(run.itemSpots["42/51/4/8"].n==9)
local mapped,directed,staged
M.drawMap=function(stops) mapped=stops;return true end
M.navigateStop=function(stop) directed=stop end
M.itinerarySave=function(stop) staged=stop end
local alt=false
function IsAltKeyDown() return alt end
tap("21.0, 42.0");assert(directed.id==nil and directed.map==51 and directed.n==9)
alt=true;tap("51.0, 42.0");assert(staged.x==.51 and staged.n==3)
tap("Show map")
assert(#mapped==2 and mapped[1].r.n==9 and mapped[1].r.layer=="F")
MRFCharacter.meter.pending=nil
MRFCharacter.meter.saved={run,{mobs={}}}
cmd("drop sources 42");tap("Farm spots")
assert(visible("2 recorded spots") and visible("9 attributed units"))
""")
print("1.4.0 attributed item spots, live updates, bounded storage, and map and itinerary handoffs passed.")


trip150=boot()
trip150.execute(ui7+"""
C_Map={GetBestMapForUnit=function() return 51 end,GetPlayerMapPosition=function()
 return {GetXY=function() return .1,.1 end}
end}
C_Item.GetItemInfo=function() return "Route material" end
local farm={mobs={}}
M.recordItemSpot(farm,42,51,.71,.20,5,"Route Valley")
M.recordItemSpot(farm,42,51,.21,.20,2,"Route Valley")
M.recordItemSpot(farm,42,52,.30,.30,1,"Other Valley")
MRFCharacter.meter.saved={farm}
local trips=MRFCharacter.itinerary.trips
for i=1,11 do trips[1][i]={map=51,x=.5,y=.5,name="Existing "..i} end
local function visible(text)
 for _,frame in ipairs(frames) do
  local value=rawget(frame,"text")
  if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return frame end
 end
end
cmd("drop sources 42");tap("Farm spots")
tap("71.0, 20.0","RightButton");tap("21.0, 20.0","RightButton");tap("Other Valley","RightButton")
assert(visible("Selected|r    Route Valley") and not visible("Selected|r    Other Valley"))
tap("Farm trip")
assert(visible("2 selected") and visible("11 / 12 used    •    1 fit"))
assert(visible("1.    Route Valley farm spot (21.0, 20.0)"))
assert(#trips[1]==11 and #trips[2]==0)
tap("Nearest first")
assert(visible("1.    Route Valley farm spot (71.0, 20.0)"))
local displayed
M.drawMap=function(stops) displayed=stops; return true end
tap("Map batch")
assert(#displayed==2 and displayed[1].r.x==.71 and MRFPanelDrops:IsShown())
cmd("drop sources 42");tap("Farm trip")
tap("Selection order")
assert(visible("1.    Route Valley farm spot (21.0, 20.0)"))
tap("Save batch")
assert(#trips[1]==12 and trips[1][12].x==.21 and visible("1 selected"))
tap("Itinerary 2");tap("Save batch")
assert(#trips[1]==12 and #trips[2]==1 and trips[2][1].x==.71 and visible("Choose farm spots"))
tap("Choose farm spots")
tap("71.0, 20.0","RightButton");tap("Farm trip");tap("Itinerary 2")
assert(visible("1 already saved"))
tap("Save batch")
assert(#trips[2]==1 and visible("Choose farm spots"))
""")
print("1.5.0 single-map farm drafts, route order, map preview, trip capacity and duplicate handling passed.")


restock160=boot('class="HUNTER";MRFCharacter={classSupplyKit={101,102,103,104,105}}')
restock160.execute(ui7+"""
local counts={[101]=2,[102]=8,[104]=1,[105]=0,[200]=0}
C_Item.GetItemCount=function(id,bank) assert(bank==false or bank==nil); return counts[id] end
C_Item.GetItemInfo=function(id) return "Kit supply "..id,"item:"..id end
for id,n in pairs({[101]=5,[102]=5,[103]=4,[105]=2,[200]=8}) do assert(M.setPackTarget(id,n)) end
M.toggleShoppingPriority(101)
M.marketPrice=function(id) return id==101 and 125 or nil end
local function visible(text)
 for _,f in ipairs(frames) do
  local value=rawget(f,"text")
  if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then return f end
 end
end
cmd("class kit");tap("Restock kit")
assert(visible("2 short") and visible("1 ready") and visible("2 to check"))
assert(visible("0.0375g auction subtotal") and visible("1 unpriced"))
assert(visible("Kit supply 101") and visible("Kit supply 103") and not visible("Kit supply 200") and not visible("Kit supply 102"))
tap("Kit supply 101")
assert(MRFPanelSupplyRun:IsShown() and visible("Short 3"))
tap("Kit restock")
assert(MRFPanelFieldGuide:IsShown() and visible("Farm kit shortages"))
counts[101]=5;fire("BAG_UPDATE_DELAYED")
assert(visible("1 short") and visible("2 ready") and visible("No cached auction estimates"))
local farming
M.routesOpen=function(needs) farming=needs end
tap("Farm kit shortages")
assert(farming[105]==2 and farming[101]==nil and farming[103]==nil and farming[200]==nil)
assert(M.packManualTarget(101)==5 and M.shoppingPriority(101) and #MRFCharacter.classSupplyKit==5)
cmd("readiness")
assert(visible("Restock class kit") and visible("1 short    •    2 ready"))
tap("Restock class kit")
assert(MRFPanelFieldGuide:IsShown() and visible("Kit supply 105"))
""")
print("1.6.0 class kit restock, live shortages, partial quotes, scope, and sourcing handoffs passed.")


kit170=boot('class="HUNTER";MRFCharacter={classSupplyKit={101,103,104}}')
kit170.execute(ui7+"""
local combat=false
function InCombatLockdown() return combat end
function GetNumBankSlots() return 0 end
BANK_CONTAINER=-1
local count={[101]=2,[103]=0,[104]=1,[200]=0}
local stacks={
 {itemID=101,stackCount=2,hyperlink="item:101"},
 {itemID=103,stackCount=4,hyperlink="item:103",isLocked=true},
 {itemID=200,stackCount=12,hyperlink="item:200"}
}
C_Item.GetItemCount=function(id) return count[id] end
C_Item.GetItemInfo=function(id) return "Kit fixture "..id,"item:"..id end
C_Container.GetContainerNumSlots=function(id) return id==-1 and 3 or 0 end
C_Container.GetContainerItemInfo=function(id,slot) return id==-1 and stacks[slot] or nil end
C_Container.PickupContainerItem=function() error("Kit bank list must not move inventory") end
M.marketPrice=function(id) return id==101 and 125 end
assert(M.setPackTarget(101,5) and M.setPackTarget(103,4) and M.setPackTarget(200,8))
M.toggleShoppingPriority(200)
local function visible(text)
 for _,f in ipairs(frames) do
  local value=rawget(f,"text")
  if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then return f end
 end
end
cmd("class restock")
assert(visible("0.0375g auction subtotal") and not visible("Bank 2"))
tap("Bank pick")
assert(visible("Class kit bank pick list") and visible("Open your bank outside combat"))
fire("BANKFRAME_OPENED")
assert(visible("Kit fixture 101    •    Take 2") and visible("Kit fixture 103    •    Locked") and not visible("Kit fixture 200"))
tap("Back to kit restock")
assert(visible("Bank 2    •    Left 1") and visible("0.0125g auction subtotal") and visible("1 unpriced"))
local farming
M.routesOpen=function(need) farming=need end
tap("Farm kit shortages")
assert(farming[101]==1 and farming[103]==4 and farming[200]==nil)
cmd("class restock")
stacks[2].isLocked=false
fire("PLAYERBANKSLOTS_CHANGED")
assert(visible("Bank 4    •    Left 0") and not visible("1 unpriced"))
stacks[1].stackCount=3
fire("PLAYERBANKSLOTS_CHANGED")
assert(visible("Bank covers kit shortages"))
combat=true;fire("PLAYER_REGEN_DISABLED")
assert(visible("0.0375g auction subtotal") and not visible("Bank covers kit shortages"))
combat=false;fire("PLAYER_REGEN_ENABLED")
assert(visible("Bank covers kit shortages"))
fire("BANKFRAME_CLOSED")
assert(visible("0.0375g auction subtotal"))
cmd("class bank")
assert(MRFPanelCenter:IsShown() and visible("Open your bank outside combat"))
""")
print("1.7.0 kit-only bank picks, locked stacks, residual farming and auction estimates, and bank lifecycle passed.")


dungeon180=boot()
dungeon180.execute(ui7+"""
local alt,shift=false,false
function IsAltKeyDown() return alt end
function IsShiftKeyDown() return shift end
function GetInstanceInfo() return "Here Keep","party" end
local names={[451]="Wanted Ring",[452]="Remote Cloak",[453]="Owned Boots",[454]="Ordinary Bracer"}
local counts={[451]=0,[452]=0,[453]=1,[454]=0}
C_Item.GetItemCount=function(id) return counts[id] end
C_Item.GetItemInfo=function(id) return names[id],"item:"..id end
M.rewardComparison=function() end
for id,zone in pairs({[451]="Here Keep",[452]="Far Keep",[453]="Here Keep",[454]="Here Keep"}) do
 assert(M.addWish(id,"Boss Previous",zone,"Dungeon Journal"))
end
local function visible(text)
 for i,frame in ipairs(frames) do
  local value=rawget(frame,"text")
  if frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return i end
 end
end
cmd("dungeon targets");alt=true;tap("Wanted Ring");alt=false
assert(M.dungeonTarget(451).dungeonPriority and not M.dungeonTarget(451).done)
M.toggleDungeonPriority(452);M.toggleDungeonPriority(453)
cmd("dungeon priority")
assert(visible("Priority dungeon targets") and visible("Wanted Ring")<visible("Remote Cloak"))
assert(not visible("Owned Boots") and not visible("Ordinary Bracer"))
tap("Show owned");assert(visible("Owned Boots"))
shift=true;tap("Wanted Ring");shift=false
assert(not visible("Wanted Ring") and M.dungeonTarget(451).done and M.dungeonTarget(451).dungeonPriority)
tap("Completed");assert(visible("★|r  Wanted Ring"))
shift=true;tap("Wanted Ring");shift=false
cmd("dungeon priority");assert(visible("Wanted Ring"))
local _,_,_,_,_,priority=M.dungeonReadiness()
assert(priority==1)
MRFPanelDungeonTargets:Hide()
ForeverDungeonJournal_NS={GetItemSource=function() return {mode="bosses",dungeonName="Far Keep",bossName="New boss"} end}
cmd("dungeon loot 451")
assert(visible("Clear priority") and visible("Update source"))
tap("Update source")
assert(M.dungeonTarget(451).zone=="Far Keep" and M.dungeonTarget(451).dungeonPriority)
tap("Clear priority");assert(not M.dungeonTarget(451).dungeonPriority)
tap("Mark priority");assert(M.dungeonTarget(451).dungeonPriority)
MRFPanelDungeonLoot:Hide()
cmd("dungeon priority");assert(visible("Wanted Ring"))
alt=true;tap("Remote Cloak");alt=false
assert(not visible("Remote Cloak") and not M.dungeonTarget(452).dungeonPriority)
""")
print("1.8.0 dungeon priority filters, instance ordering, completion, source updates, and Loot Review controls passed.")


dungeon190=boot('MRFCharacter={receipt={hud=true,goalsOnly=true,seconds=6}}')
dungeon190.execute(ui7+"""
local zone,kind,combat="Preview Keep","party",false
function GetInstanceInfo() return zone,kind end
function GetRealZoneText() return zone end
function InCombatLockdown() return combat end
local counts={[451]=0,[452]=0,[453]=1,[454]=0,[455]=0,[456]=0}
local names={[451]="Amber Ring",[452]="Bronze Cloak",[453]="Carried Boots",[454]="Ordinary Bracer",[455]="Far Mantle",[456]="Copper Gloves"}
C_Item.GetItemCount=function(id) return counts[id] end
C_Item.GetItemInfo=function(id) return names[id],"item:"..id,nil,nil,nil,nil,nil,nil,nil,123 end
M.rewardComparison=function() end
for id,name in pairs(names) do
 assert(M.addWish(id,"Boss Fixture",id==455 and "Elsewhere" or zone,"Dungeon Journal"))
 if id~=454 then M.toggleDungeonPriority(id) end
end
local function visible(text,within)
 for i,frame in ipairs(frames) do
  local value=rawget(frame,"text")
  local parent=frame
  while within and type(parent)=="table" and parent~=within do parent=rawget(parent,"parent") end
  if (not within or parent==within) and frame:IsVisible() and type(value)=="string" and value:find(text,1,true) then return frame,i end
 end
end
fire("PLAYER_LOGIN");cmd("hud compact")
assert(MRFFieldDock.height==186 and not visible("Priority loot here",MRFFieldDock))
cmd("hud dungeon")
assert(MRFFieldDock.height==262)
assert(visible("Priority loot here    •    3",MRFFieldDock) and visible("Amber Ring",MRFFieldDock) and visible("Bronze Cloak",MRFFieldDock))
assert(not visible("Copper Gloves",MRFFieldDock) and not visible("Far Mantle",MRFFieldDock))
local dockPanel=visible("Amber Ring",MRFFieldDock).parent
tap("Amber Ring")
assert(MRFPanelDungeonLoot:IsShown())
MRFPanelDungeonLoot:Hide()
combat=true;fire("PLAYER_REGEN_DISABLED")
assert(MRFFieldDock.height==32)
combat=false;fire("PLAYER_REGEN_ENABLED")
assert(MRFFieldDock.height==262)
kind=nil;dockPanel.scripts.OnUpdate(dockPanel,2)
assert(MRFFieldDock.height==186 and not visible("Priority loot here",MRFFieldDock))
kind="party";counts[451]=1;dockPanel.scripts.OnUpdate(dockPanel,2)
assert(visible("Priority loot here    •    2",MRFFieldDock) and visible("Copper Gloves",MRFFieldDock))
tap("Priority loot here");assert(MRFPanelDungeonTargets:IsShown())
MRFPanelDungeonTargets:Hide()
local flush
C_Timer.After=function(delay,fn) if delay==.2 then flush=fn end end
fire("CHAT_MSG_LOOT","You receive loot: |Hitem:454|h[Ordinary]|h.")
fire("CHAT_MSG_LOOT","You receive loot: |Hitem:451|h[Priority]|h.")
assert(flush);flush()
local receipt=MRFLootReceipt
local _,first=visible("Amber Ring",receipt)
local _,second=visible("Ordinary Bracer",receipt)
assert(first and second and first<second and visible("Priority pickup",receipt))
M.toggleDungeonPriority(451)
cmd("dungeon pickups 451")
assert(visible("Priority at pickup",MRFPanelDungeonTargets))
assert(MRFCharacter.dungeonPickupHistory[1].priority)
assert(not M.dungeonTarget(451).done)
""")
print("1.9.0 contextual loot dock, live counts, priority receipts and retained pickup marks passed.")


project200=boot('MRFCharacter={enabled={pack=false}}')
project200.execute(ui7+"""
BANK_CONTAINER=-1
function GetNumBankSlots() return 0 end
local stacks={{itemID=101,stackCount=3},{itemID=102,stackCount=8,isLocked=true},{itemID=200,stackCount=5}}
local carried={[101]=2,[102]=0,[103]=9,[2840]=1,[3576]=1}
C_Container.GetContainerNumSlots=function(id) return id==-1 and 3 or 0 end
C_Container.GetContainerItemInfo=function(id,slot) return id==-1 and stacks[slot] or nil end
C_Item.GetItemCount=function(id) return carried[id] end
C_Item.GetItemInfo=function(id) return "Material "..id,"item:"..id end
M.marketPrice=function(id) return id==101 and 250 or nil end
local function visible(text,root)
 for _,f in ipairs(frames) do
  local value=rawget(f,"text")
  local parent=f
  while root and type(parent)=="table" and parent~=root do parent=rawget(parent,"parent") end
  if (not root or parent==root) and f:IsVisible() and type(value)=="string" and value:find(text,1,true) then return f end
 end
end
local function inputs()
 local result={}
 for _,f in ipairs(frames) do
  if f.kind=="EditBox" and f.parent==MRFPanelMaterialProjects and f:IsVisible() then result[#result+1]=f end
 end
 return result
end
assert(M.importMaterialProject({[101]=6,[102]=8}))
assert(M.importMaterialProject({[101]=3}))
local over={}
for id=110,120 do over[id]=1 end
assert(not M.importMaterialProject(over))
assert(not M.importMaterialProject({[101]=100001}))
cmd("project")
local fields=inputs();fields[1]:SetText("|Hitem:103:0|h[Supply]|h");fields[2]:SetText("9")
tap("Save target")
assert(visible("1 / 3 materials ready"))
tap("Settings");inputs()[1]:SetText("  Bank test  ");tap("Save name")
tap("List 1");assert(visible("Project 2") and not visible("Bank test"))
tap("List 2");tap("List 3");assert(visible("Bank test"))
cmd("project sources");assert(visible("0.1000g quoted subtotal") and visible("1 unpriced"))
fire("BANKFRAME_OPENED");assert(visible("Bank 3    •    Left 1") and visible("0.0250g quoted subtotal"))
tap("Project bank pick")
assert(visible("Material 101    •    Take 3") and visible("Material 102    •    Locked") and not visible("Material 200"))
tap("Back to project sources")
local farming
M.routesOpen=function(needs) farming=needs end
tap("Find farms for project")
assert(farming[101]==1 and farming[102]==8 and farming[103]==nil and farming[200]==nil)
fire("BANKFRAME_CLOSED")
fire("PLAYER_LOGIN");cmd("hud project")
assert(visible("Bank test    •    1 / 3 ready",MRFFieldDock))
tap("Bank test    •    1 / 3 ready");assert(MRFPanelMaterialProjects:IsShown())
tap("Materials");tap("Material 103","RightButton")
local _,ready,total=M.materialProjectProgress()
assert(ready==0 and total==2)
MRFPanelMaterialProjects:Hide()

function GetTradeSkillLine() return "Smelting" end
function GetNumTradeSkills() return 1 end
function GetTradeSkillRecipeLink() return "spell:2659" end
function GetTradeSkillNumReagents() return 2 end
function GetTradeSkillReagentItemLink(_,j) return "item:"..(j==1 and 2840 or 3576) end
function GetTradeSkillReagentInfo(_,j) return nil,nil,j==1 and 1 or 2 end
M.goals.db.plan[2659]=3
cmd("workshop");tap("Recipe check");tap("Scan recipes");tap("Bronze Bar");tap("Add scanned materials to project")
assert(MRFPanelMaterialProjects:IsShown())
local short=M.materialProjectShortages()
assert(short[2840]==2 and short[3576]==5)
assert(MRFCharacter.materialProjects.lists[1].items[3576]==6)
assert(M.goals.db.plan[2659]==3 and M.goals.recipes[2659][6]==1)
""")
print("2.0.0 named material projects, atomic recipe import, live bank picks, scoped farming and dock progress passed.")


project210=boot('MRFCharacter={receipt={hud=true,goalsOnly=true,seconds=6}}')
project210.execute(ui7+"""
BANK_CONTAINER=-1
function GetNumBankSlots() return 0 end
M.altKey=function() return "Main-Realm" end
local roster=MRFAccount.roster
roster["Main-Realm"]={when="Today",bankTime="Saved main",bank={[801]=5}}
roster["Alt-Realm"]={when="Yesterday",bagTime="Saved bags",bankTime="Saved alt bank",items={[801]=4},bank={[801]=3}}
roster["Alt-Elsewhere"]={when="Today",bagTime="Other realm",items={[802]=20}}
local carried={[801]=2,[802]=1}
C_Item.GetItemCount=function(id) return carried[id] end
C_Item.GetItemInfo=function(id) return "Project fixture "..id,"item:"..id end
local stacks={{itemID=801,stackCount=2},{itemID=801,stackCount=8,isLocked=true}}
C_Container.GetContainerNumSlots=function(id) return id==-1 and 2 or 0 end
C_Container.GetContainerItemInfo=function(id,slot) return id==-1 and stacks[slot] or nil end
M.marketPrice=function(id) return id==801 and 100 or nil end
local function visible(text,root)
 for _,f in ipairs(frames) do
  local value=rawget(f,"text")
  local parent=f
  while root and type(parent)=="table" and parent~=root do parent=rawget(parent,"parent") end
  if (not root or parent==root) and f:IsVisible() and type(value)=="string" and value:find(text,1,true) then return f end
 end
end
assert(M.importMaterialProject({[801]=12,[802]=4}))
cmd("project transfers")
assert(visible("Short 10    •    Live bank —    •    Saved 10    •    Left 0"))
assert(visible("Short 3    •    Live bank —    •    Saved 0    •    Left 3"))
tap("Project fixture 801")
assert(visible("Main-Realm    •    5 available") and visible("Saved bank    •    Saved main"))
assert(visible("Saved bags") and not visible("Other realm"))
fire("BANKFRAME_OPENED")
assert(visible("Main-Realm    •    2 available") and visible("Live unlocked bank"))
assert(not visible("Saved bank    •    Saved main") and visible("1 left after these sources"))
tap("Back to project transfers")
assert(visible("Short 10    •    Live bank 2    •    Saved 7    •    Left 1"))
cmd("project sources")
assert(visible("0.0800g quoted subtotal"))
tap("Review project transfers")
assert(visible("Short 10    •    Live bank 2    •    Saved 7    •    Left 1"))
MRFPanelMaterialProjects:Hide()
local flush
C_Timer.After=function(delay,fn) if delay==.2 then flush=fn end end
carried[801]=4
fire("CHAT_MSG_LOOT","You receive loot: |Hitem:801|h[Material]|hx2.")
assert(flush);flush()
local receipt=MRFLootReceipt
assert(visible("Project fixture 801",receipt) and visible("Project 1    •    4 / 12",receipt))
cmd("project");tap("List 1")
assert(MRFCharacter.materialProjects.active==2)
MRFPanelMaterialProjects:Hide()
tap("Project fixture 801")
assert(MRFPanelMaterialProjects:IsShown() and MRFCharacter.materialProjects.active==1)
""")
print("2.1.0 project transfer coverage, live bank replacement, and Loot Receipt project snapshots passed.")


project220=boot()
project220.execute(ui7+"""
C_Item.GetItemInfo=function(id) return "Material "..id,"item:"..id end
assert(M.importMaterialProject({[801]=12,[802]=4}))
local meter=MRFCharacter.meter
local live={title="Current fixture",items={a={id=801,n=2,zone="Meadow"},b={id=999,n=60,zone="Meadow"}}}
local saved={title="Matching fixture",elapsed=600,mobs={},items={
 a={id=801,n=4,zone="Meadow"},b={id=801,n=1,zone="Valley"},c={id=802,n=2,zone="Valley"}
}}
meter.saved={saved,{title="Other fixture",elapsed=60,mobs={},items={{id=999,n=100}}}}
local seconds,recording=30,true
M.meterPendingRun=function() return live,seconds,recording end
local function visible(text)
 for _,f in ipairs(frames) do
  local value=rawget(f,"text")
  if f:IsVisible() and type(value)=="string" and value:find(text,1,true) then return f end
 end
end
cmd("project runs")
assert(visible("Recording    •    Current fixture") and visible("2 units    •    1 material    •    Under 1 min"))
assert(visible("Matching fixture") and visible("42.0 units/h") and not visible("Other fixture"))
tap("Matching fixture")
assert(visible("Material 801    +5") and visible("Meadow ×4    •    Valley ×1"))
tap("Material 801")
assert(MRFPanelDrops:IsShown() and visible("Material 801"))
tap("Return to item")
assert(MRFPanelMaterialProjects:IsShown() and visible("Valley ×1"))
local inspect
M.inspectRun=function(run) inspect=run end
tap("Matching fixture")
assert(inspect==saved)
cmd("project runs")
seconds,recording=120,false
live.items.a.n=5
MRFPanelMaterialProjects.scripts.OnUpdate(MRFPanelMaterialProjects,5)
assert(visible("Paused    •    Current fixture") and visible("150.0 units/h"))
tap("Matching fixture")
meter.saved={}
MRFPanelMaterialProjects.scripts.OnUpdate(MRFPanelMaterialProjects,5)
assert(not visible("Back to project runs") and visible("Current fixture"))
M.active.meter=false
cmd("project runs");assert(visible("Enable Session Meter"))
""")
print("2.2.0 project run matching, chronological receipts, live timing, and source handoffs passed.")

launcher230=boot("""
enabled={ElvUI=true,ElvUI_MerathilisUI=true}
MRFCharacter={enabled={pvp=false}}
local provider={}
function provider:RegisterDatatext(name,category,events,update,periodic,click,hover)
 assert(not launcher and name=="MRF Launcher" and category=="MRF" and not events and not periodic)
 launcher={update=update,click=click,hover=hover}
end
local elv={media={rgbvaluecolor={.22,.62,.56},backdropfadecolor={.08,.09,.10,1}}}
function elv:GetModule(name,silent) assert(name=="DataTexts" and silent); return provider end
function elv.UpdateMedia() end
function hooksecurefunc(obj,method,callback)
 if obj==elv and method=="UpdateMedia" then profileChanged=callback end
end
ElvUI={elv}
""")
launcher230.execute(ui7+"""
local slot={text=CreateFrame("FontString")}
launcher.update(slot)
assert(slot.text.text:find("MRF",1,true))
launcher.click(slot,"LeftButton")
assert(MRFPanelLauncher:IsShown())
tap("Material Projects")
assert(MRFPanelMaterialProjects:IsShown() and not MRFPanelLauncher:IsShown())
MRFPanelMaterialProjects:Hide()
cmd("launcher")
assert(MRFPanelLauncher:IsShown())
launcher.click(slot,"RightButton")
assert(MRFManager:IsShown() and not MRFPanelLauncher:IsShown())
MRFManager:Hide()
InCombatLockdown=function() return true end
launcher.click(slot,"LeftButton")
cmd("launcher")
assert(not MRFPanelLauncher:IsShown())
InCombatLockdown=function() return false end
fire("PLAYER_LOGIN")
for _,button in ipairs(frames) do
 local head=rawget(button,"parent")
 if head and head.parent==MRFFieldDock and rawget(button,"kind")=="Button" then
  button.scripts.OnClick(button,"LeftButton")
  break
 end
end
assert(MRFPanelLauncher:IsShown())
MRFPanelLauncher:Hide()
local r,g,b=M.chromeColor("hover")
assert(r==.22 and g==.62 and b==.56)
ElvUI[1].media.rgbvaluecolor={.15,.23,.42}
assert(profileChanged);profileChanged()
assert(M.chromeColor("hover")==.15)
cmd("style");tap("Classic")
assert(M.chromeColor("control")==.235)
tap("Profile Match")
assert(math.abs(M.chromeColor("control")-.135)<.00001)
""")
fallback230=boot("MRFCharacter={enabled={style=false,hud=false}}")
fallback230.execute(ui7+"""
cmd("launcher")
assert(MRFPanelLauncher:IsShown() and not MRFFieldDock)
tap("Bag Desk")
assert(MRFPanelPack:IsShown())
""")
print("2.3.0 native DataText registration, launcher routes, profile changes, combat and standalone fallback passed.")

launcher240=boot("""
enabled={Questie=true,SentinelHunterTools=true}
MRFCharacter={enabled={pvp=false},dock={watchQuests=true}}
""")
launcher240.execute(ui7+"""
local function filter(query)
 for _,f in ipairs(frames) do
  if f.parent==MRFPanelLauncherSetup and f.kind=="EditBox" then
   f:SetText(query)
   f.scripts.OnTextChanged(f)
   return
  end
 end
 error("Missing shortcut search")
end
cmd("launcher edit")
assert(MRFPanelLauncher:IsShown())
tap("1. Dashboard")
assert(MRFPanelLauncherSetup:IsShown() and not MRFPanelLauncher:IsShown())
filter("Bag Desk")
tap("|t Bag Desk")
local settings=MRFCharacter.launcher.layouts[1]
assert(settings.slots[1]=="pack" and settings.slots[4]=="home")
tap("1. Bag Desk")
filter("Project Runs")
tap("|t Project Runs")
assert(settings.slots[1]=="projectRuns")
tap("2. Quest Desk")
tap("Clear slot")
assert(settings.slots[2]==false)
tap("2. Empty slot")
tap("All tools")
filter("Threat Radar")
tap("|t Threat Radar")
assert(settings.slots[2]=="radar")
tap("Compact cards")
assert(settings.compact and MRFPanelLauncher.height==288)
tap("Done editing")
tap("Project Runs")
assert(MRFPanelMaterialProjects:IsShown() and not MRFPanelLauncher:IsShown())
MRFPanelMaterialProjects:Hide()
cmd("launcher edit")
tap("2. Threat Radar")
filter("not_a_tool")
tap("Cancel")
assert(settings.slots[2]=="radar")
tap("Restore defaults")
assert(settings.slots[1]=="home" and settings.slots[2]=="quests" and settings.compact)
cmd("hud overlap")
assert(MRFPanelAudit:IsShown())
local overlap
for _,f in ipairs(frames) do
 if f:IsVisible() and rawget(f,"text")=="3 possible overlaps   •   Loaded addons and enabled modules" then overlap=f end
end
assert(overlap,"Expected Questie, ammo and pet-reminder overlaps")
tap("Watched quest objectives","RightButton")
assert(not MRFPanelAudit:IsShown())
""")
launcher240saved=boot("""
MRFCharacter={launcher={slots={"runs",false,"gear"},compact=true}}
""")
launcher240saved.execute(ui7+"""
cmd("launcher")
tap("Run Library")
assert(MRFPanelRuns:IsShown())
assert(MRFCharacter.launcher.layouts[1].slots[2]==false and MRFCharacter.launcher.layouts[1].compact)
""")
print("2.4.0 slot search, swap, clear, reset, saved density, destination routes and HUD overlap passed.")

launcher250=boot("""
enabled={OneForAll=true,Questie=true}
MRFCharacter={
  launcher={slots={"runs",false,"gear","pack","projects","meter","pvp","editor"},compact=true},
  widgets={MRFTransitStrip={mode=2,size=110}},
  dock={watchQuests=true},
}
""")
launcher250.execute(ui7+"""
cmd("launcher layouts")
local db=MRFCharacter.launcher
assert(db.active==1 and db.layouts[1].compact and db.layouts[1].slots[2]==false)
local input
for _,f in ipairs(frames) do
 if f.parent==MRFPanelLauncherLayouts and f.kind=="EditBox" then input=f end
end
assert(input)
input:SetText("Questing")
tap("Save name")
assert(db.layouts[1].name=="Questing")
for _,f in ipairs(frames) do
 if f.parent==MRFPanelLauncherLayouts and f.text=="Copy active here" and f.y==-122 then
  f.scripts.OnClick(f)
  break
 end
end
assert(db.active==2 and db.layouts[2].compact and db.layouts[2].slots[1]=="runs")
assert(db.layouts[2].slots~=db.layouts[1].slots)
tap("Roomier cards")
tap("Edit shortcuts")
tap("Restore defaults")
assert(not db.layouts[2].compact and db.layouts[2].slots[1]=="home")
assert(db.layouts[1].slots[1]=="runs" and db.layouts[1].compact)
tap("Layout 2  >")
tap("Questing")
assert(db.active==1 and MRFPanelLauncher.height==288)
tap("Run Library")
assert(MRFPanelRuns:IsShown())
MRFPanelRuns:Hide()
cmd("hud overlap")
tap("Transit popups")
assert(M.widgetVisibility("MRFTransitStrip")=="Peaceful")
tap("Hide this MRF display")
local mode,_,prior=M.widgetVisibility("MRFTransitStrip")
assert(mode=="Hidden" and prior=="Peaceful" and M.active.transit)
assert(MRFCharacter.widgets.MRFTransitStrip.size==110)
tap("Back to HUD overlaps")
local function visibleText(text)
 for _,f in ipairs(frames) do
  if f:IsVisible() and type(rawget(f,"text"))=="string" and f.text:find(text,1,true) then return true end
 end
end
assert(visibleText("MRF display hidden") and visibleText("1 possible overlaps"))
tap("Transit popups")
InCombatLockdown=function() return true end
tap("Restore previous visibility")
assert(M.widgetVisibility("MRFTransitStrip")=="Hidden")
InCombatLockdown=function() return false end
tap("Restore previous visibility")
assert(M.widgetVisibility("MRFTransitStrip")=="Peaceful")
tap("Back to HUD overlaps")
tap("Watched quest objectives")
tap("Hide watched quest rows")
assert(not MRFCharacter.dock.watchQuests and M.active.quests and M.active.hud)
tap("Back to HUD overlaps")
assert(visibleText("MRF watch rows off") and visibleText("1 possible overlaps"))
tap("Watched quest objectives")
tap("Allow watched quest rows")
assert(MRFCharacter.dock.watchQuests)
""")
launcher250saved=boot("""
MRFCharacter={enabled={hud=false,editor=false},launcher={active=3,layouts={{slots={"home"}},[3]={name="PvP setup",slots={"radar"},compact=true}}}}
""")
launcher250saved.execute(ui7+"""
cmd("launcher")
tap("Threat Radar")
assert(MRFPanelRadar:IsShown() and MRFCharacter.launcher.active==3)
MRFPanelRadar:Hide()
cmd("hud overlap")
tap("Watched quest objectives")
assert(MRFPanelAudit:IsShown() and not MRFCharacter.dock)
""")
print("2.5.0 launcher layout migration, copy isolation, persistence, HUD decisions and combat guards passed.")


hud260=boot("""
enabled={OneForAll=true}
MRFCharacter={
  launcher={active=1,layouts={
    {name="Questing",slots={"home"},compact=true},
    {name="PvP setup",slots={"radar"}},
  }},
  widgets={
    MRFTransitStrip={mode=2,size=110},
    MRFPvPWarning={mode=5,size=120},
    MRFRunMeter={mode=3,size=100},
  },
}
""")
hud260.execute(ui7+"""
cmd("launcher")
tap("2")
local db=MRFCharacter.launcher
assert(db.active==2 and MRFPanelLauncher.height==356)
tap("3")
assert(MRFPanelLauncherLayouts:IsShown() and not db.layouts[3] and db.active==2)
cmd("launcher 1")
assert(db.active==1 and MRFPanelLauncher:IsShown() and not MRFPanelLauncherLayouts:IsShown())
assert(MRFPanelLauncher.height==288)
InCombatLockdown=function() return true end
cmd("launcher 2")
assert(db.active==1)
InCombatLockdown=function() return false end
cmd("launcher")

cmd("hud overlap")
tap("Transit popups")
tap("Hide this MRF display")
M.setAuditWidgetHidden("MRFRunMeter",true)
cmd("hud hidden")
local function visibleText(query)
 for _,f in ipairs(frames) do
  if f:IsVisible() and type(rawget(f,"text"))=="string" and f.text:find(query,1,true) then return f end
 end
end
assert(visibleText("3 hidden widgets   •   2 hidden from the review"))
assert(visibleText("Click to restore Peaceful visibility."))
assert(visibleText("Click to restore Combat visibility."))
assert(visibleText("Click to use normal visibility."))

InCombatLockdown=function() return true end
tap("Restore audit hides")
assert(M.widgetVisibility("MRFTransitStrip")=="Hidden" and M.widgetVisibility("MRFRunMeter")=="Hidden")
InCombatLockdown=function() return false end
tap("Restore audit hides")
assert(M.widgetVisibility("MRFTransitStrip")=="Peaceful")
assert(M.widgetVisibility("MRFRunMeter")=="Combat")
assert(M.widgetVisibility("MRFPvPWarning")=="Hidden")
assert(MRFCharacter.widgets.MRFPvPWarning.size==120)
assert(visibleText("1 hidden widget   •   0 hidden from the review"))
tap("PvP warning")
assert(M.widgetVisibility("MRFPvPWarning")=="Normal" and visibleText("No hidden HUD widgets"))
tap("HUD Editor")
assert(MRFPanelEditor:IsShown())
""")

hud260off=boot("MRFCharacter={enabled={editor=false}}")
hud260off.execute(ui7+"""
cmd("hud hidden")
local found
for _,f in ipairs(frames) do
 if f:IsVisible() and rawget(f,"text")=="Enable HUD Editor in Modules to manage individual widgets." then found=true end
end
assert(found)
""")
print("2.6.0 quick layout switching and individual and bulk HUD restoration passed.")


hud270=boot("""
MRFCharacter={
  launcher={active=1,auto=true,rules={general=1,farming=2,pvp=3},layouts={
    {name="Questing",slots={"quests"},compact=true},
    {name="Farm mode",slots={"meter"}},
    {name="War mode",slots={"radar"}},
  }},
  widgets={MRFTransitStrip={mode=5,size=110,auditMode=2},MRFPvPWarning={mode=5,size=120}},
}
local original=CreateFrame
function CreateFrame(kind,name,parent)
  local f=original(kind,name,parent)
  if name=="MRFHiddenHUDPreview" then
    function f:SetAllPoints(target) self.anchor=target end
    function f:EnableMouse(value) self.mouse=value end
  end
  return f
end
previewTimers={}
C_Timer.After=function(delay,fn)
 if delay==5 then previewTimers[#previewTimers+1]=fn end
end
function IsInInstance() return instance~=nil,instance end
""")
hud270.execute(ui7+"""
local db=MRFCharacter.launcher
local function visibleText(query)
 for _,f in ipairs(frames) do
  if f:IsVisible() and rawget(f,"text")==query then return true end
 end
end
local function tick()
 MRFPanelLauncher.scripts.OnUpdate(MRFPanelLauncher,1)
end
M.meterPendingRun=function() return {},120,recording end
cmd("launcher")
assert(visibleText("Questing  >") and visibleText("Auto: On"))
recording=true;tick()
assert(visibleText("Farm mode  >") and db.active==1)
tap("Edit shortcuts")
instance="arena";tick()
assert(visibleText("Farm mode  >"))
tap("Done editing")
assert(visibleText("War mode  >"))
instance=nil;recording=false;tick()
assert(visibleText("Questing  >"))
instance="pvp"
cmd("launcher 2")
assert(visibleText("Farm mode  >") and visibleText("Auto: Off") and db.active==2 and not db.auto)
cmd("launcher rules")
assert(MRFPanelLauncherRules:IsShown())
for _,f in ipairs(frames) do
 if f.parent==MRFPanelLauncherRules and f.x==399 and f.y==-177 then
  f.scripts.OnClick(f,"RightButton")
  break
 end
end
assert(db.rules.pvp==2)
tap("Context switching: Off")
tap("Back to launcher")
assert(db.auto and visibleText("Farm mode  >"))
instance=nil;tick()
assert(visibleText("Questing  >") and db.active==2)
cmd("launcher")

cmd("hud hidden")
tap("Departures","RightButton")
local preview=MRFHiddenHUDPreview
assert(preview:IsShown() and preview.anchor==MRFTransitStrip and preview.mouse==false)
assert(M.widgetVisibility("MRFTransitStrip")=="Hidden" and not MRFTransitStrip:IsShown())
tap("PvP warning","RightButton")
assert(preview.anchor==MRFPvPWarning and preview:IsShown())
previewTimers[1]()
assert(preview:IsShown(),"A replaced preview timer must not hide the current preview")
previewTimers[2]()
assert(not preview:IsShown())
tap("Departures","RightButton")
tap("Departures","RightButton")
assert(not preview:IsShown() and M.widgetVisibility("MRFTransitStrip")=="Hidden")
tap("Departures","RightButton")
fire("PLAYER_REGEN_DISABLED")
assert(not preview:IsShown())
InCombatLockdown=function() return true end
tap("Departures","RightButton")
assert(not preview:IsShown())
InCombatLockdown=function() return false end
tap("Departures","RightButton")
tap("Departures")
assert(not preview:IsShown() and M.widgetVisibility("MRFTransitStrip")=="Peaceful")
tap("PvP warning","RightButton")
MRFPanelAudit:Hide()
assert(not preview:IsShown())
""")
print("2.7.0 context rules, manual override, timed HUD placement previews and cleanup passed.")


hud280=boot("""
MRFCharacter={
  launcher={active=1,auto=true,rules={general=1,farming=2,pvp=3},layouts={
    {name="General setup",slots={"home"}},
    {name="Farm setup",slots={"meter"}},
    {name="Group setup",slots={"radar"}},
  }},
  widgets={MRFTransitStrip={mode=5,size=110},MRFPvPWarning={mode=5,size=120}},
}
local original=CreateFrame
function CreateFrame(kind,name,parent)
 local f=original(kind,name,parent)
 if name and name:find("MRFHiddenHUDPreview",1,true)==1 then
  function f:SetAllPoints(target) self.anchor=target end
  function f:EnableMouse(value) self.mouse=value end
 end
 return f
end
comparisonTimers={}
C_Timer.After=function(delay,fn)
 if delay==5 or delay==8 then comparisonTimers[#comparisonTimers+1]={delay=delay,run=fn} end
end
function IsInInstance() return instance~=nil,instance end
""")
hud280.execute(ui7+"""
local db=MRFCharacter.launcher
local function visibleText(query)
 for _,f in ipairs(frames) do
  if f:IsVisible() and rawget(f,"text")==query then return true end
 end
end
local function tick()
 MRFPanelLauncher.scripts.OnUpdate(MRFPanelLauncher,1)
end
M.meterPendingRun=function() return {},90,recording end
recording=true;instance="raid"
cmd("launcher")
assert(visibleText("Farm setup  >"))
tap("Auto: On","RightButton")
assert(MRFPanelLauncherRules:IsShown() and visibleText("Recording a run  →  Farm setup"))
for _,f in ipairs(frames) do
 if f.parent==MRFPanelLauncherRules and f.x==399 and f.y==-235 then
  f.scripts.OnClick(f,"RightButton")
  break
 end
end
assert(db.rules.dungeon==3 and visibleText("Dungeon or raid  →  Group setup"))
tap("Back to launcher")
assert(visibleText("Group setup  >") and db.active==1)
instance="party";recording=true;tick()
assert(visibleText("Group setup  >"))
instance="arena";tick()
assert(visibleText("Group setup  >"))
instance=nil;tick()
assert(visibleText("Farm setup  >"))
cmd("launcher 1")
assert(not db.auto and db.rules.dungeon==3)

for i=1,7 do
 local key="testHud"..i
 MRFCharacter.widgets[key]={mode=5,size=100}
 M.widget(CreateFrame("Frame"),key,"Z fixture "..i,{},0,0)
end
cmd("hud hidden")
tap("Preview page")
local first,second=MRFHiddenHUDPreview,MRFHiddenHUDPreview2
assert(first:IsShown() and second:IsShown() and MRFHiddenHUDPreview7:IsShown())
assert(first.anchor==MRFTransitStrip and second.anchor==MRFPvPWarning and second.mouse==false)
assert(first.label.text=="1. Departures" and second.label.text=="2. PvP warning")
assert(comparisonTimers[1].delay==8 and M.widgetVisibility("MRFTransitStrip")=="Hidden")

tap("Next")
assert(not first:IsShown() and not second:IsShown())
tap("Preview page")
assert(first.label.text=="8. Z fixture 6" and second.label.text=="9. Z fixture 7" and not MRFHiddenHUDPreview7:IsShown())
comparisonTimers[1].run()
assert(first:IsShown(),"Old page timeout must leave current previews alone")
tap("Preview page","RightButton")
assert(not first:IsShown() and not second:IsShown())
tap("Back")
tap("Preview page")
tap("Departures","RightButton")
assert(first:IsShown() and not second:IsShown() and first.label.text=="Departures  •  Preview")
tap("Departures")
assert(not first:IsShown() and M.widgetVisibility("MRFTransitStrip")=="Normal")
assert(M.widgetVisibility("MRFPvPWarning")=="Hidden" and MRFCharacter.widgets.MRFPvPWarning.size==120)
""")
print("2.8.0 dungeon and raid rules, auto status, numbered HUD page previews and dismissal passed.")


hud290=boot("""
MRFCharacter={
  launcher={active=1,auto=true,rules={general=1,farming=2,pvp=3},layouts={
    {name="General setup",slots={"home"}},
    {name="Farm setup",slots={"meter"}},
    {name="War setup",slots={"radar"}},
  }},
  widgets={MRFTransitStrip={mode=5,size=110},MRFPvPWarning={mode=5,size=120}},
}
local original=CreateFrame
function CreateFrame(kind,name,parent)
 local f=original(kind,name,parent)
 if name and name:find("MRFHiddenHUDPreview",1,true)==1 then
  function f:SetAllPoints(target) self.anchor=target end
 end
 return f
end
now=50
function GetTime() return now end
function IsShiftKeyDown() return shift end
function IsInInstance() return instance~=nil,instance end
""")
hud290.execute(ui7+"""
local db=MRFCharacter.launcher
local function visibleText(query)
 for _,f in ipairs(frames) do
  if f:IsVisible() and rawget(f,"text")==query then return true end
 end
end
local function tick()
 MRFPanelLauncher.scripts.OnUpdate(MRFPanelLauncher,1)
end
cmd("launcher hold 2")
assert(db.auto and db.active==1 and visibleText("Farm setup  >") and visibleText("|cffe6a23cAuto: Held|r"))
instance="arena";now=349;tick()
assert(visibleText("Farm setup  >"))
now=350;tick()
assert(db.auto and visibleText("War setup  >") and visibleText("Auto: On"))
shift=true;tap("2");shift=false
assert(visibleText("Farm setup  >") and db.auto)
tap("Auto: Held")
assert(visibleText("War setup  >") and db.auto)
cmd("launcher hold 1")
assert(visibleText("General setup  >") and db.auto)
cmd("launcher")
now=1000
cmd("launcher")
assert(visibleText("War setup  >") and visibleText("Auto: On"))
cmd("launcher 2")
assert(not db.auto and db.active==2 and visibleText("Farm setup  >"))
cmd("launcher")

for i=1,7 do
 local key="filterHud"..i
 MRFCharacter.widgets[key]={mode=5,size=100}
 M.widget(CreateFrame("Frame"),key,"Z fixture "..i,{},0,0)
end
cmd("hud hidden")
local function filter(query)
 for _,f in ipairs(frames) do
  if f.parent==MRFPanelAudit and f.kind=="EditBox" and f.scripts.OnTextChanged then
   f:SetText(query)
   f.scripts.OnTextChanged(f)
   return
  end
 end
 error("Hidden search missing")
end
filter(" DEPART ")
assert(visibleText("1 of 9 hidden   •   0 selected"))
shift=true;tap("Departures","RightButton");shift=false
assert(visibleText("1. Departures  •  Selected"))
filter("not_here")
assert(visibleText("No matching HUD widgets") and visibleText("0 of 9 hidden   •   1 selected"))
filter("Z fixture 7")
shift=true;tap("Z fixture 7","RightButton");shift=false
assert(visibleText("9. Z fixture 7  •  Selected"))
tap("Preview selected")
local first,second=MRFHiddenHUDPreview,MRFHiddenHUDPreview2
assert(first:IsShown() and second:IsShown() and first.anchor==MRFTransitStrip)
assert(first.label.text=="1. Departures" and second.label.text=="9. Z fixture 7")
tap("Clear picks")
assert(not first:IsShown() and not second:IsShown())
tap("Preview page")
assert(first.label.text=="9. Z fixture 7" and first:IsShown() and not second:IsShown())
filter("")
assert(not first:IsShown())
shift=true;tap("PvP warning","RightButton");shift=false
tap("PvP warning")
assert(M.widgetVisibility("MRFPvPWarning")=="Normal" and visibleText("Preview page"))
assert(MRFCharacter.widgets.MRFPvPWarning.size==120)
""")
print("2.9.0 launcher hold, explicit resume, filtered HUD search and cross-page selection passed.")


hud300=boot("""
MRFCharacter={
  launcher={active=1,auto=true,rules={general=1,pvp=2},layouts={
    {name="General setup",slots={"home"}},
    {name="War setup",slots={"radar"}},
  }},
  widgets={MRFTransitStrip={mode=5,size=110,auditMode=2},MRFPvPWarning={mode=5,size=120}},
}
clock=10
function GetTime() return clock end
function IsShiftKeyDown() return shift end
function IsInInstance() return instance~=nil,instance end
""")
hud300.execute(ui7+"""
local db=MRFCharacter.launcher
local function visibleText(query)
 for _,f in ipairs(frames) do
  if f:IsVisible() and rawget(f,"text")==query then return true end
 end
end
local function tick()
 MRFPanelLauncher.scripts.OnUpdate(MRFPanelLauncher,1)
end
cmd("launcher rules")
tap("Hold length: 5 min","RightButton")
assert(db.holdLength==1 and visibleText("Hold length: 1 min"))
cmd("launcher hold 2")
assert(visibleText("War setup  >") and visibleText("1:00"))
clock=69;tick()
assert(visibleText("0:01") and visibleText("|cffe6a23cAuto: Held|r"))
clock=70;tick()
assert(visibleText("General setup  >") and visibleText("Auto: On"))
cmd("launcher rules")
tap("Hold length: 1 min","RightButton")
assert(db.holdLength==4 and visibleText("Hold length: Until resumed"))
cmd("launcher hold 2")
clock=2000;tick()
assert(visibleText("No timer") and visibleText("War setup  >") and db.auto)
tap("Auto: Held")
assert(visibleText("General setup  >") and db.auto)
cmd("launcher")

cmd("hud hidden")
shift=true;tap("Departures","RightButton");tap("PvP warning","RightButton");shift=false
tap("HUD sets")
tap("Comparison 1")
tap("Save current picks")
local set=MRFCharacter.hudComparisonSets[1]
assert(#set.members==2 and set.members[1].key=="MRFTransitStrip")
local nameBox
for _,f in ipairs(frames) do
 if f.parent==MRFPanelAudit and f.kind=="EditBox" and f:IsVisible() then nameBox=f end
end
assert(nameBox)
nameBox:SetText("Travel vs PvP")
tap("Save set name")
assert(set.name=="Travel vs PvP")
tap("Preview this set")
assert(MRFHiddenHUDPreview:IsShown() and MRFHiddenHUDPreview2:IsShown())
tap("Back to comparison sets")
assert(not MRFHiddenHUDPreview:IsShown())
MRFPanelAudit:Hide()

cmd("hud sets")
tap("Travel vs PvP","RightButton")
assert(MRFHiddenHUDPreview:IsShown() and MRFHiddenHUDPreview2:IsShown())
tap("Travel vs PvP")
tap("Recall hidden widgets")
assert(visibleText("Preview selected") and visibleText("2 of 2 hidden   •   2 selected"))
tap("Departures")
tap("HUD sets")
tap("Travel vs PvP")
assert(visibleText("1 of 2 members are currently hidden."))
tap("Preview this set")
assert(MRFHiddenHUDPreview:IsShown() and not MRFHiddenHUDPreview2:IsShown())
assert(MRFHiddenHUDPreview.label.text=="1. PvP warning")
assert(#set.members==2 and MRFCharacter.widgets.MRFTransitStrip.mode==2)
""")
hud300saved=boot("""
MRFCharacter={launcher={holdLength=3},widgets={MRFTransitStrip={mode=5,size=110}},
 hudComparisonSets={{name="Stored set",members={{key="MRFTransitStrip",title="Departures"}}}},
 enabled={editor=true}}
""")
hud300saved.execute(ui7+"""
cmd("hud sets")
tap("Stored set")
tap("Recall hidden widgets")
tap("Preview selected")
assert(MRFHiddenHUDPreview:IsShown() and MRFHiddenHUDPreview.label.text=="1. Departures")
assert(MRFCharacter.launcher.holdLength==3 and M.widgetVisibility("MRFTransitStrip")=="Hidden")
""")
print("3.0.0 hold lengths, countdown, session holds, saved comparison recall and partial availability passed.")


hud310=boot("""
MRFCharacter={
  launcher={active=1,auto=true,holdLength=1,rules={general=1},layouts={
    {name="General setup",slots={"home"}},
    {name="War setup",slots={"radar"}},
  }},
  widgets={MRFTransitStrip={mode=5,size=110},MRFPvPWarning={mode=5,size=120}},
  hudComparisonSets={
    {name="Travel and friends",members={
      {key="MRFTransitStrip",title="Departures"},
      {key="unavailable",title="Unavailable widget"},
    }},
  },
}
clock=50
function GetTime() return clock end
function IsShiftKeyDown() return shift end
""")
hud310.execute(ui7+"""
local db=MRFCharacter.launcher
local function visibleText(query)
 for _,f in ipairs(frames) do
  if f:IsVisible() and rawget(f,"text")==query then return true end
 end
end
cmd("launcher hold 2")
clock=80
tap("Auto: Held","RightButton")
assert(MRFPanelLauncherHold:IsShown() and visibleText("War setup  •  0:30"))
tap("General setup")
assert(visibleText("General setup  •  0:30") and db.active==1 and db.auto)
tap("War setup")
assert(visibleText("War setup  •  0:30"))
tap("+1 min")
assert(visibleText("War setup  •  1:30") and db.holdLength==1)
tap("+5 min")
assert(visibleText("War setup  •  6:30"))
tap("Until resumed")
assert(visibleText("War setup  •  No timer"))
clock=2000
MRFPanelLauncherHold.scripts.OnUpdate(MRFPanelLauncherHold,1)
assert(visibleText("War setup  •  No timer"))
tap("Restart at default length")
assert(visibleText("War setup  •  1:00"))
InCombatLockdown=function() return true end
tap("+1 min")
assert(visibleText("War setup  •  1:00"))
InCombatLockdown=function() return false end
tap("Resume Auto")
assert(visibleText("General setup  >") and db.auto and db.active==1)
cmd("launcher hold")
assert(visibleText("No active hold"))
tap("Back to launcher")
cmd("launcher")

cmd("hud hidden")
shift=true;tap("PvP warning","RightButton");shift=false
tap("HUD sets")
tap("Travel and friends")
tap("Add current picks to set")
local sets=MRFCharacter.hudComparisonSets
assert(#sets[1].members==3 and sets[1].members[2].key=="unavailable" and sets[1].members[3].key=="MRFPvPWarning")
tap("Make favorite")
assert(MRFCharacter.hudFavoriteComparison==1)
MRFPanelAudit:Hide()
cmd("hud favorite")
assert(MRFHiddenHUDPreview:IsShown() and MRFHiddenHUDPreview2:IsShown())
assert(visibleText("2 of 3 members are currently hidden."))
tap("Remove favorite")
assert(not MRFCharacter.hudFavoriteComparison)
MRFPanelAudit:Hide()
cmd("hud favorite")
assert(visibleText("Travel and friends") and not MRFHiddenHUDPreview:IsShown())

sets[2]={name="Nearly full",members={}}
for i=1,6 do sets[2].members[i]={key="unavailable"..i,title="Unavailable "..i} end
tap("Hidden HUD")
shift=true;tap("Departures","RightButton");tap("PvP warning","RightButton");shift=false
tap("HUD sets");tap("Nearly full")
assert(visibleText("Free slots: 1. Select fewer new widgets."))
tap("Add current picks to set")
assert(#sets[2].members==6)
""")

hud310saved=boot("""
MRFCharacter={
  hudFavoriteComparison=1,
  hudComparisonSets={{name="Persistent favorite",members={{key="MRFTransitStrip",title="Departures"}}}},
  launcher={layouts={{slots={"favoriteSet"}}},active=1},
  widgets={MRFTransitStrip={mode=5,size=110}},
}
""")
hud310saved.execute(ui7+"""
cmd("launcher")
tap("Favorite HUD Set")
assert(MRFPanelAudit:IsShown() and MRFHiddenHUDPreview:IsShown())
assert(MRFHiddenHUDPreview.label.text=="1. Departures" and M.widgetVisibility("MRFTransitStrip")=="Hidden")
""")
print("3.1.0 live hold extensions, default restart, atomic set additions and saved favorites passed.")


identity320=boot("""
local original=CreateFrame
function CreateFrame(kind,name,parent)
 local frame=original(kind,name,parent)
 function frame:CreateTexture()
  local texture=original("Texture",nil,self)
  function texture:SetTexture(value) self.texture=value end
  function texture:SetColorTexture(r,g,b,a) self.rgba={r,g,b,a} end
  return texture
 end
 return frame
end
RAID_CLASS_COLORS={HUNTER={r=.62,g=.77,b=.31}}
function UnitRace() return "Dwarf","Dwarf" end
function UnitFactionGroup() return "Alliance","Alliance" end
function UnitExists(unit) return unit=="pet" and petShown end
function SetPortraitTexture(frame,unit) frame:SetTexture("portrait:"..unit) end
function GetInventoryItemTexture(_,slot)
 if slot==18 then return 32018 end
 if slot==0 then return ammoIcon or 32000 end
end
C_Item.GetItemIconByID=function(id) if id==18606 then return 32186 end end
""")
identity320.execute(ui7+"""
local function descendant(f,root)
 while f do
  if f==root then return true end
  f=rawget(f,"parent")
 end
end
local function hasIcon(value,root)
 for _,f in ipairs(frames) do
  if rawget(f,"texture")==value and f:IsVisible() and descendant(f,root) then return true end
 end
end
local function hasColor(r,g,b)
 for _,f in ipairs(frames) do
  local c=rawget(f,"rgba")
  if c and f.parent==MRFFieldDock and c[1]==r and c[2]==g and c[3]==b and c[4]==.9 then return true end
 end
end
fire("PLAYER_LOGIN")
assert(not hasIcon(32000,MRFFieldDock))
cmd("style")
tap("Class motifs")
assert(hasIcon(32018,MRFFieldDock) and hasIcon(32000,MRFFieldDock))
assert(hasIcon("Interface\\\\Icons\\\\Ability_Hunter_BeastCall",MRFFieldDock))
ammoIcon=32001
petShown=true
fire("UNIT_INVENTORY_CHANGED","player")
fire("UNIT_PET","player")
assert(hasIcon(32001,MRFFieldDock) and hasIcon("portrait:pet",MRFFieldDock))
tap("Accent: Profile")
assert(hasColor(.62,.77,.31))
tap("Race & faction")
assert(hasIcon("portrait:player",MRFFieldDock) and hasIcon(32186,MRFFieldDock))
assert(M.hudIdentityCaption():find("Dwarf",1,true) and M.hudIdentityCaption():find("Alliance",1,true))
tap("Accent: Class")
assert(hasColor(.35,.66,1))
cmd("launcher")
assert(hasIcon("portrait:player",MRFPanelLauncher))
MRFPanelLauncher:Hide()
tap("Profile Match")
assert(hasColor(.35,.66,1))
local off
for _,f in ipairs(frames) do
 if f.parent==MRFPanelStyle and rawget(f,"text")=="Off" then off=f end
end
assert(off);off.scripts.OnClick(off)
assert(not hasIcon("portrait:player",MRFFieldDock))
local favoriteOpened,logo
M.previewFavoriteHudSet=function() favoriteOpened=true end
for _,f in ipairs(frames) do
 local head=rawget(f,"parent")
 if head and rawget(head,"parent")==MRFFieldDock and f.kind=="Button" and f.x==3 then logo=f end
end
assert(logo)
logo.scripts.OnClick(logo,"RightButton")
assert(favoriteOpened)
local manage
M.previewFavoriteHudSet=function(value) manage=value end
function IsShiftKeyDown() return true end
logo.scripts.OnClick(logo,"RightButton")
assert(manage==true)
function IsShiftKeyDown() return false end
tap("Both surfaces")
tap("Class motifs")
assert(hasIcon(32018,MRFFieldDock))
tap("Field Dock")
tap("Race & faction")
cmd("launcher")
assert(hasIcon("portrait:player",MRFPanelLauncher) and hasIcon(32018,MRFFieldDock))
MRFPanelLauncher:Hide()
tap("Launcher")
tap("Class motifs")
assert(MRFCharacter.appearance.hudDockArt==nil and MRFCharacter.appearance.hudLauncherArt==nil)
tap("Both surfaces")
tap("Accent: Faction")
assert(MRFCharacter.appearance.hudDockAccent=="profile" and not hasColor(.35,.66,1))
tap("Field Dock")
tap("Accent: Faction")
tap("Accent: Profile")
assert(MRFCharacter.appearance.hudLauncherAccent=="class")
cmd("launcher")
local launcherClass
for _,f in ipairs(frames) do
 local color=rawget(f,"rgba")
 if f.parent==MRFPanelLauncher and color and color[1]==.62 and color[2]==.77 and color[3]==.31 then launcherClass=true end
end
assert(launcherClass and not hasColor(.62,.77,.31))
MRFPanelLauncher:Hide()
tap("Launcher")
tap("Accent: Mixed")
assert(not MRFCharacter.appearance.hudDockAccent and not MRFCharacter.appearance.hudLauncherAccent)
""")

identity320mage=boot("""
class="MAGE"
MRFCharacter={appearance={theme="classic",size=100,hudArt="class",hudAccent="faction"}}
function UnitFactionGroup() return "Horde","Horde" end
local original=CreateFrame
function CreateFrame(kind,name,parent)
 local frame=original(kind,name,parent)
 function frame:CreateTexture()
  local texture=original("Texture",nil,self)
  function texture:SetTexture(value) self.texture=value end
  return texture
 end
 return frame
end
""")
identity320mage.execute(ui7+"""
fire("PLAYER_LOGIN")
local expected={
 DRUID="Spell_Nature_HealingTouch",HUNTER="INV_Weapon_Bow_07",MAGE="Spell_Frost_FrostBolt02",
 PALADIN="Spell_Holy_HolyBolt",PRIEST="Spell_Holy_PowerWordShield",ROGUE="INV_Weapon_ShortBlade_05",
 SHAMAN="Spell_Nature_Lightning",WARLOCK="Spell_Shadow_ShadowBolt",WARRIOR="INV_Sword_04",
}
for token,texture in pairs(expected) do
 class=token
 M.refreshHudIdentity()
 local found
 local name="Interface\\\\Icons\\\\"..texture
 for _,f in ipairs(frames) do
  if rawget(f,"texture")==name and f:IsVisible() then found=true end
 end
 assert(found,token)
end
assert(MRFCharacter.appearance.hudArt=="class")
""")
print("3.2.0 hold transfers, HUD identity, Hunter gear and portraits, class/faction accents and dock favorite access passed.")


hud330=boot("""
local now=50
function GetTime() return now end
function AdvanceTime(n) now=now+n end
MRFCharacter={
 launcher={active=1,auto=true,holdLength=1,layouts={
  {name="One",slots={"home"}},{name="Two",slots={"radar"}},
 }},
 hudFavoriteComparison=1,
 hudComparisonSets={{name="Favorite fixture",members={{key="MRFTransitStrip",title="Departures"}}}},
 widgets={MRFTransitStrip={mode=5,size=110}},
}
""")
hud330.execute(ui7+"""
cmd("launcher hold 1");AdvanceTime(23);tap("2","RightButton")
local function visible(text)
 for _,f in ipairs(frames) do
  if f:IsVisible() and rawget(f,"text")==text then return true end
 end
end
assert(visible("Two  >") and visible("0:37") and MRFCharacter.launcher.auto)
AdvanceTime(37);MRFPanelLauncher.scripts.OnUpdate(MRFPanelLauncher,1)
assert(visible("One  >") and visible("Auto: On"))
cmd("launcher")
cmd("hud favorite edit")
assert(visible("Favorite fixture") and not MRFHiddenHUDPreview)
cmd("hud favorite")
assert(MRFHiddenHUDPreview:IsShown())
""")
print("3.3.0 per-surface art, quick hold transfer and favorite management passed.")


hud340=boot("""
local now=50
function GetTime() return now end
function AdvanceTime(n) now=now+n end
MRFCharacter={
 launcher={active=1,auto=true,holdLength=1,layouts={
  {name="One",slots={"home"}},{name="Two",slots={"radar"}},
 }},
 hudFavoriteComparison=1,
 hudComparisonSets={
  {name="Favorite fixture",members={{key="MRFTransitStrip",title="Departures"}}},
  {name="Alternate fixture",members={{key="MRFPvPWarning",title="PvP warning"}}},
 },
 widgets={MRFTransitStrip={mode=5,size=110},MRFPvPWarning={mode=5,size=100}},
}
""")
hud340.execute(ui7+"""
local function visible(text)
 for _,f in ipairs(frames) do
  if f:IsVisible() and rawget(f,"text")==text then return true end
 end
end
cmd("launcher hold 1");AdvanceTime(23);tap("2","RightButton")
assert(visible("Two  >") and visible("0:37"))
cmd("launcher hold back")
assert(visible("One  >") and visible("0:37"))
tap("2","RightButton")
cmd("launcher hold")
tap("Undo transfer")
assert(visible("One  •  0:37"))
tap("Back to launcher")
cmd("launcher")
cmd("hud preview 2")
assert(visible("Alternate fixture") and MRFHiddenHUDPreview.label.text:find("PvP warning",1,true))
assert(MRFCharacter.hudFavoriteComparison==1)
cmd("hud preview 3")
assert(not MRFHiddenHUDPreview:IsShown())
cmd("hud favorite")
assert(MRFHiddenHUDPreview.label.text:find("Departures",1,true))
""")
print("3.4.0 independent accents, hold transfer undo and direct set preview passed.")


consolidation350=boot("""
enabled={Auctionator=true}
C_AddOns={
 GetNumAddOns=function() return 5 end,
 GetAddOnInfo=function(i) return ({"TomTom","BigWigs_Core","Auctionator","UnknownFixture","Blizzard_System"})[i] end,
 GetAddOnEnableState=function(id) return id=="TomTom" and 1 or 2 end,
 GetAddOnMetadata=function() return rev or "1.0" end,
 GetAddOnDependencies=function(id) if id=="BigWigs_Core" then return "BigWigs" end end,
 IsAddOnLoaded=function(id) return enabled[id] end,
}
C_Map={
 GetBestMapForUnit=function() return currentMap or 1411 end,
 GetMapInfo=function(id) return {name="Map "..id} end,
 GetPlayerMapPosition=function() return {GetXY=function() return .25,.25 end} end,
}
""")
consolidation350.execute(ui7+"""
local function visible(text,root)
 for _,f in ipairs(frames) do
  if f:IsVisible() and rawget(f,"text")==text and (not root or f.parent==root) then return f end
 end
end
local header="3 enabled families    •    4 installed families    •    4 folders"
cmd("consolidate");assert(visible(header))
tap("BigWigs");assert(visible("Remaining work") and visible("BigWigs_Core"))
tap("Record client check");tap("Back to addon families");local checked=visible("Checked",MRFPanelConsolidation);checked.scripts.OnClick(checked)
assert(visible("BigWigs"))
rev="2.0";tap("Refresh");assert(visible("No matching addon families"))
local installed=visible("All installed",MRFPanelConsolidation);installed.scripts.OnClick(installed);assert(visible("TomTom"))
tap("TomTom");assert(visible("2.0    •    Disabled"))
MRFPanelConsolidation:Hide()
cmd("navigation");tap("Preferred provider: External");tap("Waypoint HUD off")
assert(M.route(1411,.80,.25,"Test destination"))
assert(MRFNativeWaypoint:IsShown() and visible("Test destination   •   E   •   55.0% map offset"))
assert(not M.nativeWaypointSet(1411,2,.2,"bad"))
assert(MRFCharacter.localNavigation.target.title=="Test destination")
InCombatLockdown=function() return true end
assert(M.route(1411,.9,.5,"blocked") and MRFCharacter.localNavigation.target.title=="Test destination")
InCombatLockdown=function() return false end
M.cancelRoute();assert(not MRFCharacter.localNavigation.target and not MRFNativeWaypoint:IsShown())
cmd("price desk")
local fields={}
for _,f in ipairs(frames) do
 if f.parent==MRFPanelPriceDesk and f.kind=="EditBox" then fields[#fields+1]=f end
end
fields[1]:SetText("1234");fields[2]:SetText("750")
tap("Save price");assert(M.marketPrice(1234)==750)
Auctionator={API={v1={GetAuctionPriceByItemID=function() return 800 end}}}
assert(M.marketPrice(1234)==800)
Auctionator=nil
tap("Test","RightButton")
assert(not M.marketPrice(1234))
MRFCharacter.meter.quotes={{when="Fixture date",values={[1234]=600}}}
assert(M.marketPrice(1234)==600)
tap("Saved prices")
assert(visible("1 retained item prices"))
tap("Capture tracked prices")
assert(#MRFCharacter.meter.quotes==1)
""")
print("3.5.0 consolidation status and version checks, provider-free navigation and price fallback passed.")

cutover360=boot("""
local ids={"BetterVendorPrice","QuestieTrace","Questie"}
enabled.BetterVendorPrice=true
enabled.QuestieTrace=true
enabled.Questie=true
betterVendorPriceSaved={settings={autoRestack=true,showFullStack=false},keep={[41]=true,[42]=false,[-1]=true}}
consent="unset"
QuestieTraceAPI={v1={GetConsentState=function() return consent end,IsCaptureRunning=function() return false end}}
C_AddOns={
 GetNumAddOns=function() return #ids end,
 GetAddOnInfo=function(i) return ids[i] end,
 GetAddOnMetadata=function() return "1.0" end,
 GetAddOnEnableState=function(id) return enabled[id] and 2 or 0 end,
 GetAddOnDependencies=function(id) if id=="Questie" and required then return "QuestieTrace" end end,
 IsAddOnLoaded=IsAddOnLoaded,
}
""")
cutover360.execute(ui7+"""
local function visible(text)
 for _,f in ipairs(frames) do if f:IsVisible() and rawget(f,"text")==text then return true end end
end
assert(not M.active.vendorfull and not SlashCmdList.BetterVendorPrice)
assert(MRFAccount.vendorFull.settings.autoRestack and MRFAccount.vendorFull.settings.showFullStack==false)
assert(MRFAccount.vendorFull.keep[41] and not MRFAccount.vendorFull.keep[42] and not MRFAccount.vendorFull.keep[-1])
betterVendorPriceSaved.keep[43]=true
assert(not MRFAccount.vendorFull.keep[43])
cmd("consolidate cutover")
assert(visible("Disable candidate    •    For characters without trace capture"))
consent="granted";tap("Refresh");assert(visible("Keep enabled    •    Trace capture consent granted"))
consent=nil;tap("Refresh");assert(visible("Confirm trace capture settings"))
required=true;tap("Refresh");assert(visible("Required by Questie"))
local dependencies=C_AddOns.GetAddOnDependencies
C_AddOns.GetAddOnDependencies=nil;tap("Refresh");assert(visible("Confirm addon state and dependencies"))
C_AddOns.GetAddOnDependencies=dependencies;tap("Refresh")
InCombatLockdown=function() return true end
assert(not M.stageVendorMigration() and not MRFCharacter.enabled.vendorfull)
InCombatLockdown=function() return false end
tap("BetterVendorPrice")
assert(MRFCharacter.enabled.vendorfull and MRFAccount.vendorFull.keep[43])
assert(enabled.BetterVendorPrice and enabled.QuestieTrace and not reloaded and not M.active.vendorfull)
assert(visible("Staged    •    Ready for a disable trial"))
""")

vendor360=boot("""
MRFAccount={vendorFull={settings={autoRestack=false,reportFull=false},keep={[101]=true}}}
MRFCharacter={enabled={vendor=true,vendorfull=true}}
Enum.BagIndex={Backpack=0,Bag_4=4,ReagentBag=5}
Enum.TooltipDataLineType={SellPrice=1}
C_TooltipInfo={GetItemByID=function() return {lines={{type=1,price=5}}} end}
C_CurrencyInfo={GetCoinTextureString=tostring}
local bag={{itemID=101,stackCount=1,hyperlink="item:101"},{itemID=102,stackCount=2,hyperlink="item:102"},
 {itemID=103,stackCount=3,hyperlink="item:103"},{itemID=103,stackCount=4,hyperlink="item:103"}}
C_Container.GetContainerNumFreeSlots=function() return 0,0 end
C_Container.GetContainerNumSlots=function(id) return id==0 and 4 or 0 end
C_Container.GetContainerItemInfo=function(id,slot) return id==0 and bag[slot] or nil end
C_Container.GetContainerItemQuestInfo=function() return {} end
C_Container.PickupContainerItem=function(_,slot) moves=(moves or "")..slot end
GetCursorInfo=function() end
GetLocale=function() return "enUS" end
hooksecurefunc=function() end
local button=CreateFrame("Button")
button.GetBagID=function() return 0 end
button.GetID=function() return 2 end
button.GetSize=function() return 32,32 end
button.CreateTexture=function(self) return CreateFrame("Texture",nil,self) end
button.bvpCheapest=false
bagButton=button
ContainerFrameCombinedBags={
 IsShown=function() return true end,
 EnumerateValidItems=function() return ipairs({button}) end,
}
itemHooks={}
TooltipDataProcessor.AddTooltipPostCall=function(kind,fn)
 if kind==0 then table.insert(itemHooks,fn) end
end
""")
vendor360.execute("""
assert(M.active.vendorfull and not M.active.vendor and SlashCmdList.BetterVendorPrice,table.concat(logs," / "))
assert(#itemHooks==1)
fire("PLAYER_LOGIN")
assert(M.vendorfull.candidate.itemID==102 and bagButton.bvpCheapest:IsShown())
local freed,links=M.vendorfull:Restackable()
assert(freed==1 and links["item:103"])
local lines={}
local tip={AddLine=function(self,line) lines[#lines+1]=line end,GetOwner=function() return nil end,GetName=function() return "Fixture" end}
local data={id=102,lines={{type=1,price=10}}}
itemHooks[1](tip,data)
assert(#lines==2 and lines[1]:find("per item",1,true) and lines[2]:find("full stack of 20",1,true))
enabled.AuctionDB=true
AuctionDB={db={tooltip=true},SellablePrice=function() return 5 end}
lines={}
itemHooks[1](tip,data)
assert(#lines==1 and lines[1]:find("full stack of 20",1,true))
InCombatLockdown=function() return true end
SlashCmdList.BetterVendorPrice("restack");assert(not moves and not M.vendorfull.restacking)
InCombatLockdown=function() return false end
local after
C_Timer.After=function(_,fn) after=fn end
SlashCmdList.BetterVendorPrice("restack");assert(moves=="34" and M.vendorfull.restacking)
InCombatLockdown=function() return true end
after();assert(moves=="34" and not M.vendorfull.restacking)
""")
print("3.6.0 dependency gates, vendor migration, bag cues, tooltip ownership and restack combat guards passed.")

navigation370=boot("""
enabled.TomTom=true
TomTom={waypointprofile={
 [1411]={a={1411,.36,.44,title="Bank"},b={1411,.36,.44,title="bank"},
  invalid={1411,2,.44,title="Invalid"},mismatch={1412,.36,.44,title="Wrong zone"}},
 [1412]={c={1412,.1,.2,title="Vendor"}},
}}
UiMapPoint={CreateFromCoordinates=function(map,x,y)
 return {uiMapID=map,position={GetXY=function() return x,y end}}
end}
C_Map={
 GetBestMapForUnit=function() return 1411 end,
 GetMapInfo=function(map) return {name="Zone "..map} end,
 CanSetUserWaypointOnMap=function(map) return map==1411 end,
 SetUserWaypoint=function(point) clientPin=point end,
 GetUserWaypoint=function() return clientPin end,
}
""")
navigation370.execute(ui7+"""
local db=MRFCharacter.localNavigation
cmd("navigation bookmarks")
tap("Import TomTom bookmarks");assert(#db.bookmarks==2 and not db.target)
tap("Import TomTom bookmarks");assert(#db.bookmarks==2 and TomTom.waypointprofile[1411].a.title=="Bank")
local bank=db.bookmarks[1].title
tap(bank);assert(db.target.map==1411 and db.target.x==.36)
tap("Bookmark current waypoint");assert(#db.bookmarks==2)
cmd("navigation")
tap("Place a client map pin");assert(clientPin.uiMapID==1411)
clientPin=UiMapPoint.CreateFromCoordinates(1412,.9,.2)
tap("Use current client map pin");assert(db.target.map==1412 and db.target.x==.9)
local original=clientPin
tap("Place a client map pin");assert(clientPin==original)
local input
for _,f in ipairs(frames) do if f.kind=="EditBox" and f.parent==MRFPanelNativeNavigation then input=f end end
input:SetText("1412 30 20 Camp North");input.scripts.OnEnterPressed();assert(db.target.title=="Camp North")
cmd("navigation bookmarks");tap("Bookmark current waypoint");assert(#db.bookmarks==3)
enabled.TomTom=false;TomTom=nil
tap("Vendor");assert(db.target.title=="Vendor" and db.target.map==1412)
tap("Vendor","RightButton");assert(#db.bookmarks==2 and db.target.title=="Vendor")
InCombatLockdown=function() return true end
tap(bank,"RightButton");assert(#db.bookmarks==2)
""")
print("3.7.0 TomTom import, bookmark independence, map-pin handoffs and combat checks passed.")

overlap380=boot("""
local ids={"Auctionator","AuctionDB","ElvUI","Leatrix_Plus","OneForAll","UnlistedProvider"}
for _,id in ipairs(ids) do enabled[id]=true end
Auctionator={Config={Get=function(key) return key=="vendor_tooltips" or key=="auction_tooltips" end}}
AuctionDB={db={tooltip=true}}
ElvUI={{db={general={autoRepair="PLAYER"}}}}
LeaPlusDB={AutoRepairGear="Off",AutoSellJunk="On"}
OneForAllDB={qol={autoRepair=true,sellJunk=true}}
C_AddOns={GetNumAddOns=function() return #ids end,GetAddOnInfo=function(i) return ids[i] end,IsAddOnLoaded=IsAddOnLoaded}
Enum.AddOnProfilerMetric={RecentAverageTime=2}
cpu=.5
memory=100
calls=0
C_AddOnProfiler={
 IsEnabled=function() return true end,
 GetAddOnMetric=function(id,metric) assert(metric==2);return id=="Auctionator" and cpu or .1 end
}
UpdateAddOnMemoryUsage=function() calls=calls+1 end
GetAddOnMemoryUsage=function() return memory end
IsShiftKeyDown=function() return held end
MRFCharacter={enabled={vendor=true}}
""")
overlap380.execute(ui7+"""
local function visible(fragment)
 for _,f in ipairs(frames) do
   local t=rawget(f,"text")
   if f:IsVisible() and t and t:find(fragment,1,true) then return true end
 end
end
cmd("consolidate")
tap("Overlap");tap("Open Feature overlap")
assert(calls==0 and MRFPanelFeatureOverlap:IsShown())
assert(visible("Confirmed overlap   •   3 on"))
tap("Automatic repair")
assert(visible("On   •   General") and visible("Off   •   Automation"))
tap("MRF prices:")
assert(not M.showTooltipPrices() and MRFCharacter.priceDisplay=="shift")
held=true;assert(M.showTooltipPrices())
vendorHook(GameTooltip,{id=1});assert(vendorLine)
tap("MRF prices:")
vendorLine=nil;vendorHook(GameTooltip,{id=1});assert(not vendorLine and not M.showTooltipPrices())
tap("MRF prices:");assert(M.showTooltipPrices())
tap("CPU");assert(calls==0 and visible("No sample yet"))
tap("Sample");assert(calls==1 and visible("CPU 0.500 ms") and visible("UnlistedProvider"))
tap("Save baseline");assert(MRFCharacter.overlapBaseline.rows.Auctionator.cpu==.5)
cpu=.2;memory=115;enabled.UnlistedProvider=false
tap("Sample");assert(calls==2 and visible("CPU -0.300 ms   •   Memory +15 KB"))
assert(visible("Unloaded in current sample") and MRFCharacter.overlapBaseline.rows.Auctionator.cpu==.5)
for _,f in ipairs(frames) do
 if rawget(f,"text")=="Memory" and f.scripts.OnClick then f.scripts.OnClick(f);break end
end
assert(visible("Memory 115 KB"))
C_AddOnProfiler.IsEnabled=function() return false end
tap("Sample");assert(visible("CPU unavailable   •   Memory 115 KB"))
InCombatLockdown=function() return true end
tap("Sample");assert(calls==3)
""")
print("3.8.0 feature status, price display and on-demand addon resource comparisons passed.")

decision390=boot("""
enabled.Auctionator=true
Auctionator={Config={Get=function() return true end}}
C_AddOns={GetNumAddOns=function() return 1 end,GetAddOnInfo=function() return "Auctionator" end,IsAddOnLoaded=IsAddOnLoaded}
Enum.AddOnProfilerMetric={RecentAverageTime=2}
C_AddOnProfiler={IsEnabled=function() return true end,GetAddOnMetric=function() return .01 end}
zone=1411
C_Map={GetBestMapForUnit=function() return zone end}
sounds={}
PlaySound=function(id,channel) table.insert(sounds,{id=id,channel=channel}) end
""")
decision390.execute(ui7+"""
local function visible(fragment)
 for _,f in ipairs(frames) do
  local t=rawget(f,"text")
  if f:IsVisible() and type(t)=="string" and t:find(fragment,1,true) then return true end
 end
 return false
end
cmd("consolidate overlap")
tap("Vendor tooltip prices");tap("Auctionator")
assert(MRFCharacter.overlapOwners["Vendor tooltip prices"]=="Auctionator")
tap("Decisions");assert(visible("Preferred   •   Auctionator"))
tap("Vendor tooltip prices");tap("Auctionator","RightButton")
assert(not MRFCharacter.overlapOwners["Vendor tooltip prices"])
tap("CPU");tap("Activity: Idle");tap("Sample")
assert(MRFCharacter.overlapSample.activity=="Tooltip")
tap("Save baseline");assert(visible("Matching activity and location labels"))
tap("CPU change");assert(visible("Memory change"))
zone=1412;tap("Sample");assert(visible("Activity or location changed"))
assert(MRFCharacter.overlapBaseline.map==1411 and MRFCharacter.overlapSample.map==1412)
MRFPanelFeatureOverlap:Hide()
cmd("launcher");assert(#sounds==0)
cmd("launcher")
M.action("style");tap("Sound: Off");assert(#sounds==0)
tap("Preview");assert(#sounds==1 and sounds[1].id==852 and sounds[1].channel=="SFX")
MRFPanelStyle:Hide()
cmd("launcher");assert(#sounds==2)
cmd("launcher");assert(#sounds==2)
""")
persisted390=boot("""
MRFCharacter={
 overlapSample={label="Current saved",activity="Bags",map=1,rows={Auctionator={cpu=.1,kb=10}}},
 overlapBaseline={label="Baseline saved",rows={Auctionator={cpu=.2,kb=11}}},
 overlapOwners={["Vendor tooltip prices"]="AuctionDB"},
}
""")
persisted390.execute(ui7+"""
cmd("consolidate overlap")
tap("Decisions");tap("Vendor tooltip prices")
assert(MRFCharacter.overlapOwners["Vendor tooltip prices"]=="AuctionDB")
tap("Compare")
local restored,old
for _,f in ipairs(frames) do
 local t=rawget(f,"text")
 if f:IsVisible() and t=="Baseline saved  /  Current saved" then restored=true end
 if f:IsVisible() and type(t)=="string" and t:find("Older baseline.",1,true) then old=true end
end
assert(restored and old)
""")
print("3.9.0 preferred providers, stored comparisons and context checks passed.")

visual400=boot("""
MRFCharacter={appearance={launcherCue=2}}
clock,dateTable,sounds=50,{month=12,day=20},{}
function date() return dateTable end
function GetTime() return clock end
function PlaySound(id) table.insert(sounds,id) end
local create=CreateFrame
function CreateFrame(...)
  local frame=create(...)
  function frame:CreateTexture(_,layer,_,sublevel)
    local texture=create("Texture",nil,self)
    self.layers=rawget(self,"layers") or {}
    table.insert(self.layers,{layer,sublevel or 0})
    return texture
  end
  return frame
end
""")
visual400.execute(ui7+r"""
local settings=MRFCharacter.appearance
assert(M.detectSeason()=="winter")
dateTable={month=1,day=2}; assert(M.detectSeason()=="winter")
dateTable={month=1,day=3}; assert(not M.detectSeason())
settings.seasonDates={winter={{12,20},{1,8}},spring={}}
assert(M.detectSeason()=="winter")
dateTable={month=4,day=10}; assert(M.detectSeason()=="spring")
dateTable={}; assert(not M.detectSeason())

local function texture()
  local f=CreateFrame("Texture")
  function f:SetTexture(path) self.texture=path end
  return f
end
local emblem,preview=texture(),texture()
M.attachSeasonArt(emblem,20,M.logo,15,21)
M.attachSeasonArt(preview,68)
assert(emblem.texture==M.logo and not preview:IsShown())
settings.seasonMode="manual"
for _,key in ipairs({"halloween","winter","spring","summer"}) do
  settings.seasonPack=key; M.refreshFlourishes()
  assert(emblem.texture:sub(-#key)==key and preview.texture==emblem.texture)
end
fire("PLAYER_REGEN_DISABLED"); assert(emblem.texture==M.logo and not preview:IsShown())
fire("PLAYER_REGEN_ENABLED"); assert(preview:IsShown())
settings.artLevel="subtle"; M.refreshFlourishes()
assert(emblem.texture:sub(-6)=="summer" and not preview:IsShown())
settings.seasonMode="off"; M.refreshFlourishes(); assert(emblem.texture==M.logo)

M.playInterfaceCue(); M.playCue("urgent")
assert(#sounds==0)
cmd("style"); tap("Preview"); assert(#sounds==0)
local function checkBorder(frame)
  for i=1,4 do assert(frame.layers[i][1]=="BACKGROUND") end
  assert(frame.layers[5][1]=="BORDER" and frame.layers[5][2]==0)
end
checkBorder(MRFFieldDock)
checkBorder(MRFPanelStyle)
assert(MRFPanelStyle.layers[7][1]=="BORDER" and MRFPanelStyle.layers[7][2]==1)
tap("Scene: Still"); assert(settings.sceneMode=="motion")
local moving
for _,f in ipairs(frames) do
  if f.parent==MRFPanelStyle and f.scripts.OnUpdate then moving=f end
end
assert(moving)
fire("PLAYER_REGEN_DISABLED"); assert(not moving.scripts.OnUpdate)
fire("PLAYER_REGEN_ENABLED"); assert(moving.scripts.OnUpdate)
tap("Fill: 60%"); local _,_,_,alpha=M.chromeColor("frame"); assert(alpha==.75)
tap("Sound: Off"); tap("Preview"); M.playInterfaceCue(); M.playInterfaceCue()
assert(#sounds==2 and sounds[1]==852 and sounds[2]==852)
M.playCue("urgent"); M.playCue("urgent"); assert(#sounds==3 and sounds[3]==8959)
tap("Sound: On"); M.playCue("goal"); assert(#sounds==3)
""")
print("4.0.0 seasonal schedule, artwork, combat fallback and explicit sound opt-in passed.")

market410=boot("""
MRFCharacter={enabled={recruit=true}}
units={nameplate1="Ada",nameplate2="Bo",nameplate3="Cy",target="Ada"}
nearby={Ada=true,Bo=true}
guilds={Bo="Existing Guild"}
inviteNames={}
combat=false
function InCombatLockdown() return combat end
function IsInGuild() return true end
function CanGuildInvite() return true end
function UnitIsPlayer(unit) return units[unit]~=nil end
function UnitIsUnit(a,b) return a==b end
function UnitCanCooperate(_,unit) return units[unit]~=nil end
function CheckInteractDistance(unit,index) assert(index==4); return nearby[units[unit]] end
function UnitFullName(unit) return units[unit],"Ghosts" end
function UnitGUID(unit) return units[unit] and "Player-"..units[unit] end
function GetGuildInfo(unit) return guilds[units[unit]] end
GuildInvite=function(name) table.insert(inviteNames,name) end
function RegisterStateDriver(frame,state,pattern) frame.mrfState=state..":"..pattern end
C_NamePlate={GetNamePlates=function()
 return {{namePlateUnitToken="nameplate1"},{namePlateUnitToken="nameplate2"},{namePlateUnitToken="nameplate3"}}
end}
local create=CreateFrame
function CreateFrame(kind,name,parent,template)
 local frame=create(kind,name,parent)
 frame.template=template
 function frame:SetAttribute(key,value)
  local attrs=rawget(self,"attrs") or {}; self.attrs=attrs; attrs[key]=value
 end
 return frame
end
""")
market410.execute(ui7+"""
local function visible(text)
 for _,f in ipairs(frames) do
  local label=rawget(f,"text")
  if f:IsVisible() and type(label)=="string" and label:find(text,1,true) then return true end
 end
end
C_GuildInfo={Invite=function(name) table.insert(inviteNames,"api:"..name); return true end}
cmd("recruit")
assert(MRFPanelRecruit:IsShown() and visible("1 nearby") and not visible("Bo-Ghosts") and not visible("/targetexact"))
tap("Pin on screen"); assert(MRFCharacter.recruit.pinned)
local function inviteButton()
 for _,f in ipairs(frames) do
  if f:IsVisible() and f.template=="SecureActionButtonTemplate" and type(f.text)=="string" and f.text:find("^Invite") then return f end
 end
end
local function pressInvite()
 local button=inviteButton()
 assert(button and button.scripts.PreClick and button.scripts.PostClick)
 button.scripts.PreClick(button)
 button.scripts.PostClick(button)
end
pressInvite(); assert(#inviteNames==0 and inviteButton().text=="Invite")
local row
for _,f in ipairs(frames) do
 if f:IsVisible() and f.template=="SecureActionButtonTemplate" and f.attrs.unit=="target" then row=f end
end
assert(row and row.attrs.type=="macro" and row.attrs.macrotext=="/targetexact Ada Ghosts")
row.scripts.PreClick(row)
assert(row.attrs.type=="macro" and row.attrs.macrotext=="/targetexact Ada Ghosts" and #inviteNames==0)
assert(visible("Selected: Ada-Ghosts") and row.text:find("▶",1,true) and inviteButton().text=="Invite Ada-Ghosts")
pressInvite(); pressInvite()
assert(#inviteNames==1 and inviteNames[1]=="api:Ada-Ghosts")
units.target="Bo"
row.scripts.PreClick(row); assert(not row.attrs.type)
pressInvite(); assert(#inviteNames==1)
fire("PLAYER_TARGET_CHANGED")
local nearbyRow
for _,f in ipairs(frames) do
 if f:IsVisible() and f.template=="SecureActionButtonTemplate" and f.attrs.unit=="nameplate1" then nearbyRow=f end
end
assert(nearbyRow)
nearbyRow.scripts.PreClick(nearbyRow)
assert(nearbyRow.attrs.type=="macro" and nearbyRow.attrs.macrotext=="/targetexact Ada Ghosts" and #inviteNames==1)
assert(visible("Selected: Ada-Ghosts"))
combat=true
nearbyRow.scripts.PreClick(nearbyRow)
assert(#inviteNames==1)
cmd("recruit"); assert(MRFPanelRecruit:IsShown()); combat=false
cmd("recruit"); assert(not MRFPanelRecruit:IsShown())
cmd("recruit")
function GetTime() return 50 end
function UnitFullName(unit) return units[unit]=="Ada" and "Ada, Ghosts" or units[unit],nil end
units.target=nil
fire("PLAYER_TARGET_CHANGED")
local surname
for _,f in ipairs(frames) do
 if f:IsVisible() and f.template=="SecureActionButtonTemplate" and f.attrs.unit=="nameplate1" then surname=f end
end
assert(surname)
surname.scripts.PreClick(surname)
assert(surname.attrs.macrotext=="/targetexact Ada Ghosts" and visible("Selected: Ada Ghosts") and #inviteNames==1)
pressInvite()
assert(#inviteNames==2 and inviteNames[2]=="api:Ada Ghosts")
function CanGuildInvite() return false end
fire("PLAYER_TARGET_CHANGED")
pressInvite(); assert(#inviteNames==2)
function CanGuildInvite() return true end
units.nameplate1="Ada"..string.char(10).."/ginvite Bob"
fire("PLAYER_TARGET_CHANGED")
local injected=false
for _,f in ipairs(frames) do
 local attrs=rawget(f,"attrs")
 local macro=type(attrs)=="table" and attrs.macrotext
 if type(macro)=="string" and macro:find("ginvite Bob",1,true) then injected=true end
 if f:IsVisible() and type(f.text)=="string" and f.text:find("ginvite Bob",1,true) then injected=true end
end
assert(not injected)
local savedInvite=GuildInvite
C_GuildInfo=nil
GuildInvite=nil
function GetTime() return 90 end
function UnitFullName(unit) return units[unit],"Ghosts" end
units.nameplate1="Cy"
nearby.Cy=true
units.target=nil
fire("PLAYER_TARGET_CHANGED")
local cy
for _,f in ipairs(frames) do
 if f:IsVisible() and f.template=="SecureActionButtonTemplate" and f.attrs.unit=="nameplate1" then cy=f end
end
assert(cy)
cy.scripts.PreClick(cy)
assert(cy.attrs.macrotext=="/targetexact Cy Ghosts" and inviteButton().text=="Invite Cy-Ghosts")
local button=inviteButton()
button.scripts.PreClick(button)
assert(button.attrs.type=="macro" and button.attrs.macrotext=="/ginvite Cy-Ghosts")
button.scripts.PostClick(button)
assert(#inviteNames==2)
GuildInvite=savedInvite
nearby.Cy=nil
units.nameplate1="Ada"
units.target="Ada"
function GetTime() return 10 end
function UnitFullName(unit) return units[unit],"Ghosts" end
function CanGuildInvite() return true end
if MRFPanelRecruit:IsShown() then cmd("recruit") end
assert(not MRFPanelRecruit:IsShown())

M.scanPack=function() return {items={
 [100]={id=100,name="Cloth",n=5,unbound=5,bindingUnknown=0,value=50,cached=true,quality=1},
 [101]={id=101,name="Quest supply",n=1,unbound=1,bindingUnknown=0,value=1,cached=true,quest=true},
 [102]={id=102,name="Bound shield",n=1,unbound=0,bindingUnknown=0,value=70,cached=true},
 [103]={id=103,name="Uncached",n=1,unbound=0,bindingUnknown=1,value=0},
}} end
M.marketQuoteDetails=function(id) if id==100 then return 40,"Manual estimate" end end
cmd("trade desk")
assert(visible("4 carried items") and visible("Auction|r") and visible("Vendor|r") and visible("Keep|r") and visible("Review|r"))
tap("Cloth","RightButton");assert(M.packKept(100))
tap("Cloth","RightButton");assert(not M.packKept(100))
tap("Ledger"); assert(visible("No transactions logged"))
local inputs={}
for _,f in ipairs(frames) do
 if f:IsVisible() and f.kind=="EditBox" and f.parent==MRFPanelTradeDesk then inputs[#inputs+1]=f end
end
assert(#inputs==2)
inputs[1]:SetText("Cloth sold");inputs[2]:SetText("500");tap("Log")
assert(visible("Cloth sold") and visible("Logged net"))
tap("Auction"); assert(visible("Exact item search"))
Auctionator={API={v1={MultiSearchExact=function(caller,terms) assert(caller=="MRF"); searched=terms[1] end}}}
AuctionHouseFrame={IsShown=function() return true end}
for _,f in ipairs(frames) do
 if f:IsVisible() and f.kind=="EditBox" and f.parent==MRFPanelTradeDesk then f:SetText("Linen Cloth") end
end
tap("Search AH"); assert(searched=="Linen Cloth" and not MRFPanelTradeDesk:IsShown())
SlashCmdList.TSM=function(arg) assert(arg==""); openedTSM=true end
cmd("trade desk"); tap("Providers"); tap("TradeSkillMaster")
assert(openedTSM and not MRFPanelTradeDesk:IsShown())

local loaded=M.loaded
local mastercraftLoaded=true
M.loaded=function(name)
 if name=="Mastercraft" then return mastercraftLoaded end
 return loaded(name)
end
MastercraftDB={settings={lootTooltip=true}}
assert(M.tradeTipStatus()==false)
cmd("style"); assert(MRFPanelStyle:IsShown())
cmd("trade rules"); assert(not MRFPanelStyle:IsShown() and MRFPanelTradeRules:IsShown())
tap("Bag tips: Off")
assert(M.tradeTipStatus()=="Waiting for Mastercraft")
local adviceLine
GameTooltip.AddLine=function(_,text) adviceLine=text end
vendorHook(GameTooltip,{id=100})
assert(not adviceLine)
MastercraftDB.settings.lootTooltip=nil
assert(M.tradeTipStatus()=="Waiting for Mastercraft")
MastercraftDB.settings.lootTooltip=false
assert(M.tradeTipStatus()==true)
vendorHook(GameTooltip,{id=100})
assert(adviceLine and adviceLine:find("MRF: Auction",1,true))
mastercraftLoaded=false
MastercraftDB.settings.lootTooltip=true
assert(M.tradeTipStatus()==true)
mastercraftLoaded=true
tap("Bag tips: Fallback")
assert(M.tradeTipStatus()==true and MastercraftDB.settings.lootTooltip)
tap("Bag tips: Compare")
assert(M.tradeTipStatus()==false)
local ruleInputs={}
for _,f in ipairs(frames) do
 if f:IsVisible() and f.kind=="EditBox" and f.parent==MRFPanelTradeRules then ruleInputs[#ruleInputs+1]=f end
end
assert(#ruleInputs==2)
ruleInputs[1]:SetText("140"); ruleInputs[2]:SetText("280")
tap("Save rules")
assert(MRFCharacter.tradeDesk.minAuctionCopper==140 and MRFCharacter.tradeDesk.minAuctionPercent==280)
tap("Back to Trade Desk"); tap("Items")
assert(visible("Auction|r"))
MRFCharacter.tradeDesk.minAuctionPercent=281
tap("Refresh")
assert(not visible("Auction|r"))
MRFCharacter.tradeDesk.minAuctionPercent=0
MRFCharacter.tradeDesk.minAuctionCopper=141
tap("Refresh")
assert(not visible("Auction|r"))
MRFCharacter.tradeDesk.minAuctionCopper=0
M.marketQuoteDetails=function(id)
 if id==100 then return 40,"Saved snapshot","12/12 18:00" end
 if id==101 then error("Quest items must skip lookup") end
end
tap("All items"); tap("Keep"); tap("Auction"); tap("Vendor")
assert(visible("Cloth") and not visible("Quest supply"))
function GetInventoryItemID(unit,slot) assert(unit=="player" and slot==0);return 100 end
tap("Review"); tap("Queued"); tap("All items")
assert(visible("Cloth") and visible("Quest supply") and not visible("Auction|r"))
cmd("style")
assert(MRFPanelStyle:IsShown() and not MRFPanelTradeDesk:IsShown())

GetInventoryItemID=function() return 999 end
local function plainCoin(amount)
 return (M.coinText(amount):gsub("|T.-|t",""))
end
assert(plainCoin(15997)=="1 59 97" and plainCoin(4507)=="45 07")
assert(plainCoin(-10001)=="-1 00 01" and plainCoin(0)=="0" and M.coinText(nil)==nil)
assert(M.coinText(15997):find("UI%-GoldIcon") and M.coinText(15997):find("UI%-SilverIcon") and M.coinText(15997):find("UI%-CopperIcon"))
local lockedBag
M.scanPack=function() return {items={[100]={
 id=100,name="Cloth",n=9,price=10,value=90,unbound=9,bindingUnknown=0,cached=true,
 locked=lockedBag~=nil,
 locations={{bag=0,slot=2,count=4},{bag=1,slot=1,count=5}}
}}} end
M.containerSlotInfo=function(_,bag,slot)
 assert((bag==0 and slot==2) or (bag==1 and slot==1))
 return 100,bag==0 and 4 or 5,nil,nil,lockedBag==bag,false,false
end
M.marketQuoteDetails=function() return 40,"Auctionator cache" end
TSM_API={GetCustomPriceValue=function(key,item)
 assert(item=="i:100")
 if key=="DBMinBuyout" then return 65 end
 if key=="DBMarket" then return 50 end
end}
ItemLocation={CreateFromBagAndSlot=function(_,bag,slot) return {bag=bag,slot=slot} end}
Enum=Enum or {}
Enum.ItemCommodityStatus={Item=1,Commodity=2}
local commodity=true
local deposits=0
C_AuctionHouse={
 GetItemCommodityStatus=function(location) assert(location.bag==0 or location.bag==1);return commodity and 2 or 1 end,
 CalculateCommodityDeposit=function(id,length,count)
  assert(id==100 and (count==4 or count==5))
  deposits=deposits+1
  return 20*length
 end,
 CalculateItemDeposit=function(location,length,count)
  assert(location.slot==2 and length==2 and count==4)
  deposits=deposits+1
  return 25
 end,
}
cmd("trade quote")
assert(visible("Choose a carried item"))
for _,f in ipairs(frames) do
 if f:IsVisible() and f.kind=="EditBox" and f.parent==MRFPanelTradeDesk then f:SetText("100") end
end
tap("Quote")
assert(deposits==1 and visible("Vendor payout  "..M.coinText(40)) and visible(M.coinText(152).." first sale") and visible(M.coinText(16).." each"))
tap("Queue item")
assert(MRFCharacter.tradeDesk.sellQueue[100]=="Cloth")
tap("Bag 0")
assert(visible("Vendor payout  "..M.coinText(50)) and visible(M.coinText(190).." first sale"))
tap("Bag 1")
assert(visible("Vendor payout  "..M.coinText(40)))
tap("TSM minimum buyout")
assert(visible(M.coinText(247).." first sale") and visible(M.coinText(227).." after one expiry"))
tap("Short")
assert(visible(M.coinText(207).." after one expiry"))
commodity=false
tap("Quote")
assert(visible(M.coinText(222).." after one expiry"))
local calls=deposits
AuctionHouseFrame.IsShown=function() return false end
tap("Quote")
assert(deposits==calls and visible("Open the auction house for a client quote.") and visible("Unknown after one expiry"))
lockedBag=0; tap("Quote")
assert(visible("Bag 1 • slot 1") and not visible("No unlocked stack"))
M.tradeDeskOpen(4); tap("Sell queue")
assert(visible("Cloth ×9  •  Queued"))
M.scanPack=function() return {items={}} end
tap("Refresh")
assert(visible("No longer carried"))
function IsControlKeyDown() return true end
tap("Cloth")
assert(not MRFCharacter.tradeDesk.sellQueue[100] and visible("Sell queue is empty"))
local function prospect(entry,count,price)
 M.marketQuoteDetails=function(id) if price(id) then return price(id),"Manual estimate" end end
 return M.disenchantProspect(entry,count)
end
local armor=prospect({id=77,name="Green Bracers",quality=2,classID=4,slot="INVTYPE_WRIST",itemLevel=20,n=1},1,function(id)
 if id==10940 or id==10939 or id==10978 then return 1000 end
end)
assert(armor.value==2225 and armor.source=="Manual estimate" and armor.summary:find("Strange Dust 75%",1,true))
local weapon=prospect({id=78,name="Blade",quality=2,classID=2,slot="INVTYPE_WEAPON",itemLevel=20,n=1},1,function(id)
 if id==10940 or id==10939 or id==10978 then return 1000 end
end)
assert(weapon.value==1675)
local shield=prospect({id=79,name="Shield",quality=2,classID=4,slot="INVTYPE_SHIELD",itemLevel=20,kind="Armor",n=1},1,function(id)
 if id==10940 or id==10939 or id==10978 then return 1000 end
end)
assert(shield.value==1675)
M.marketQuoteDetails=function() end
TSM_API={GetCustomPriceValue=function(key,item)
 assert(key=="DBMarket")
 if item=="i:10940" or item=="i:10939" or item=="i:10978" then return 1000 end
end}
local priced=M.disenchantProspect({id=78,name="Blade",quality=2,classID=2,slot="INVTYPE_WEAPON",itemLevel=20,n=1},1)
assert(priced.value==1675 and priced.source=="TSM market value")
M.marketQuoteDetails=function(id) if id==10940 then return 1000,"Manual estimate" end end
TSM_API={GetCustomPriceValue=function(key,item)
 if key=="DBMarket" and (item=="i:10939" or item=="i:10978") then return 1000 end
end}
local mixed=M.disenchantProspect({id=77,name="Green Bracers",quality=2,classID=4,slot="INVTYPE_WRIST",itemLevel=20,n=2},2)
assert(mixed.value==4450 and mixed.source=="MRF and TSM")
local rare=prospect({id=80,name="Blue",quality=3,classID=4,slot="INVTYPE_CHEST",itemLevel=40,n=1},1,function(id)
 if id==11139 then return 5000 end
end)
assert(rare.value==5000)
local epic=prospect({id=81,name="Epic",quality=4,classID=4,slot="INVTYPE_CHEST",itemLevel=50,n=1},1,function(id)
 if id==11178 then return 1000 end
end)
assert(epic.value==3000)
assert(not M.disenchantProspect({id=100,name="Cloth",quality=1,classID=7,itemLevel=20,n=5},5))
assert(not M.disenchantProspect({id=9,name="Quest",quality=2,classID=4,itemLevel=20,n=1,quest=true},1))
assert(not M.disenchantProspect({id=8,name="High",quality=3,classID=4,itemLevel=70,n=1},1))
M.marketQuoteDetails=function(id)
 if id==10940 or id==10939 or id==10978 then return 1000,"Manual estimate" end
end
M.containerSlotInfo=function(_,bag,slot)
 if bag==0 and slot==1 then return 77,1,nil,nil,false,false,false end
end
M.scanPack=function() return {items={[77]={
 id=77,name="Green Bracers",n=1,unbound=1,bindingUnknown=0,value=100,cached=true,quality=2,
 classID=4,slot="INVTYPE_WRIST",itemLevel=20,icon=1,
 locations={{bag=0,slot=1,count=1,link=nil}}
}}} end
cmd("trade desk")
tap("Craft & Trade")
tap("Disenchant estimates")
assert(visible("Green Bracers") and visible("Strange Dust 75%") and visible(M.coinText(2225)) and visible("Expected"))
tap("Green Bracers")
assert(visible("Disenchant expected") and visible(M.coinText(2225)))
tap("Next")
assert(visible("Disenchant estimate"))
""")
print("Recruiting, loot advice, per-stack quotes, denomination icons, the persistent sell queue, and disenchant estimates passed.")
