"""Lua 5.1 integration checks for the actual MRF manifest, including disabled paths."""
from pathlib import Path
from lupa.lua51 import LuaRuntime
root=Path(__file__).resolve().parents[1]
folder=root/'MugRootilitiesForever'
if not folder.is_dir(): folder=root/'_Reserve/Parked/MugRootilitiesForever'
name=folder.name
files=[s.replace('\\','/') for s in (folder/(name+'.toc')).read_text().splitlines() if s.endswith('.lua')]
def boot(pre=''):
    lua=LuaRuntime()
    lua.execute("""
    M={}
    frames={}
    UIParent={}
    UISpecialFrames={}
    tinsert=table.insert
    SlashCmdList={}
    enabled={}
    logs={}
    function print(s) table.insert(logs,s) end
    function UnitClass() return 'Hunter',class or 'HUNTER' end
    function UnitGUID() return 'Player-1-123' end
    function UnitLevel() return 24 end
    function UnitFactionGroup() return 'Alliance' end
    function UnitExists() return false end
    function IsAddOnLoaded(id) return enabled[id] or false end
    function GetTime() return 10 end
    function ReloadUI() reloaded=true end
    function GetInventoryItemID(unit,slot) return ({[18]=123,[0]=2,[20]=40})[slot] end
    function GetInventoryItemTexture(unit,slot) return ({[0]=999,[20]=888})[slot] end
    function GetInventoryItemCount() return 420 end
    C_Container={GetContainerNumFreeSlots=function(i) if i==1 then return 4,1 end return 5,0 end}
    C_Item={GetItemInfoInstant=function(i) return i,nil,nil,nil,nil,i==123 and 2 or 6,2 end,
      GetItemInfo=function() return 'Test',nil,nil,nil,nil,nil,nil,20,nil,nil,5 end,
      GetItemCount=function() return 3 end}
    C_Timer={After=function() end,NewTicker=function(_,fn) return {Cancel=function() end} end}
    function GetCoinTextureString(n) return tostring(n) end
    Enum={TooltipDataType={Item=0,Unit=2}}
    TooltipDataProcessor={AddTooltipPostCall=function(k,fn) if k==0 then vendorHook=fn end end}
    GameTooltip={AddDoubleLine=function(self,k,v) vendorLine=v end}
    local noop=function() end
    function CreateFrame(kind,name,parent)
      local f={parent=parent,kind=kind,events={},scripts={},CreateTexture=CreateFrame,CreateFontString=CreateFrame,shown=true}
      function f:CreateFontString() return CreateFrame("FontString",nil,self) end
      function f:RegisterEvent(k) self.events[k]=true end
      function f:UnregisterEvent(k) self.events[k]=nil end
      function f:SetScript(k,v) self.scripts[k]=v end
      function f:Show() self.shown=true; if self.scripts.OnShow then self.scripts.OnShow(self) end end
      function f:Hide()
        local was=self.shown
        self.shown=false
        if was and self.scripts.OnHide then self.scripts.OnHide(self) end
      end
      function f:SetParent(p) self.parent=p end
      function f:GetFrameLevel() return 1 end
      function f:IsShown() return self.shown end
      function f:IsVisible()
        local p=rawget(self,"parent")
        return self.shown and (not p or not p.IsVisible or p:IsVisible())
      end
      function f:SetShown(v) self.shown=v end
      function f:SetEnabled(v) self.enabled=v end
      function f:SetChecked(v) self.checked=v end
      function f:GetChecked() return self.checked end
      function f:SetText(v) self.text=v end
      function f:GetText() return self.text end
      function f:SetWidth(w) self.width=w end
      function f:SetHeight(h) self.height=h end
      function f:SetWordWrap(v) self.wrap=v end
      function f:SetMaxLines(v) self.lines=v end
      function f:SetPoint(anchor,x,y) self.x=x; self.y=y end
      if name then _G[name]=f end
      table.insert(frames,f)
      return setmetatable(f,{__index=function() return noop end})
    end
    function fire(e,arg)
      for i=1,#frames do local f=frames[i]; if f.events[e] then f.scripts.OnEvent(f,e,arg) end end
    end
    """+pre)
    for entry in files:
        lua.compile((folder/entry).read_text(encoding='utf-8-sig'),name=entry)(name,lua.globals().M)
    lua.execute('fire("ADDON_LOADED","MugRootilitiesForever")')
    return lua
l=boot()
l.execute("""
assert(M.active.hunter and M.active.bar and M.active.goals and M.active.recipes and M.active.journal,table.concat(logs,' / '))
assert(not M.active.vendor and not M.active.coords and not vendorHook)
assert(M.hunter.db==MRFAccount.hunter and M.goals.db==MRFCharacter.fieldbook)
assert(not HunterForeverDB and not FieldbookDB)
fire("PLAYER_LOGIN")
assert(M.hunter.fieldBar,table.concat(logs,' / '))
assert(not MRFAccount.hunter.errors)
SlashCmdList.HUNTERFOREVER('bar ammo')
local ok=false
for _,f in ipairs(frames) do
  local t=rawget(f,'text')
  if t and t:find('|T999:18') and t:find('|T888:18') and t:find('4 free slots') then ok=true end
end
assert(ok,'Missing equipped textures')
SlashCmdList.FIELDBOOK("recipe 2657 10")
assert(M.goals.collect()[1].want==10)
SlashCmdList.MUGROOTILITIESFOREVER("")
assert(MRFManager:IsShown())
local checks,apply={},nil
for _,f in ipairs(frames) do
  if f.kind=="CheckButton" and f.scripts.OnClick then table.insert(checks,f) end
  if f.text=="Apply & Reload" then apply=f end
end
local first=#checks-#M.list
assert(first>=1 and apply)
local parent=checks[first+2]
parent:SetChecked(false); parent.scripts.OnClick(parent)
assert(not checks[first+3].enabled and not checks[first+4].enabled)
assert(MRFCharacter.enabled.goals and apply.enabled)
InCombatLockdown=function() return true end
apply.scripts.OnClick()
assert(not reloaded and MRFCharacter.enabled.goals)
InCombatLockdown=function() return false end
apply.scripts.OnClick()
assert(reloaded and not MRFCharacter.enabled.goals)
""")
off=boot("MRFCharacter={enabled={hunter=false,goals=false,vendor=true,coords=true}}")
off.execute("""
assert(not M.active.hunter and not M.active.bar and not M.active.recipes and not M.active.journal)
assert(not M.hunter.beasts and not next(M.goals.recipes))
assert(not SlashCmdList.FIELDBOOK and not SlashCmdList.HUNTERFOREVER)
assert(M.active.vendor and M.active.coords)
vendorHook(GameTooltip,{id=765})
assert(vendorLine:find('20x') and vendorLine:find('100'))
""")
partial=boot("class='MAGE'; MRFCharacter={enabled={journal=false,recipes=false},fieldbook={record=true}}")
partial.execute("""
assert(M.active.goals and not M.active.hunter and not M.active.recipes)
assert(not next(M.goals.recipes))
for _,f in ipairs(frames) do assert(not f.events.LOOT_READY) end
for _,cmd in ipairs({'record on','history','recipe 2657 2','goals','add 2770 10'}) do SlashCmdList.FIELDBOOK(cmd) end
assert(M.goals.collect()[1].want==10)
""")
legacy=boot("""
enabled={HunterForever=true,Fieldbook=true,BetterVendorPrice=true}
HunterForeverDB={ammoLow=77}
FieldbookDB={record=true,goals={[765]=10}}
MRFCharacter={enabled={vendor=true}}
""")
legacy.execute("""
assert(not M.active.goals and not M.active.hunter and not M.active.vendor)
assert(MRFAccount.hunter.ammoLow==77 and MRFCharacter.fieldbook.goals[765]==10)
assert(not MRFCharacter.fieldbook.record and FieldbookDB.record)
MRFCharacter.fieldbook.goals[765]=20
assert(FieldbookDB.goals[765]==10)
""")
print(len(files),'Lua files. MRF startup, icons, controls, disabled paths, standalone migration and tooltip tests passed.')

# MRF 0.2: use the on-disk module files; exercise panel buttons and fallback logic.
new=boot("""
MRFCharacter={enabled={guild=true},fieldbook={record=true}}
ElvUI={{media={normFont="Expressway",rgbvaluecolor={.2,.4,.5},backdropfadecolor={.1,.1,.1,1}}}}
OpenXPCharDB={currentGuide="Guide1",guides={Guide1={step=7}}}
SlashCmdList.OPENXP=function(arg) guideAction=arg end
C_Map={GetBestMapForUnit=function() return 1 end,GetPlayerMapPosition=function()
 return {GetXY=function() return .25,.75 end} end}
busy=false
ShortestPathForever={API={
 JourneyState=function() return {busy=busy,owner=busy and "OpenXP" or nil} end,
 Navigate=function(owner,map,x,y,title) captured={owner,map,x,y,title};return true end,
 Cancel=function(owner) assert(owner=="MugRootilitiesForever") end}}
""")
new.execute("""
fire('PLAYER_LOGIN')
assert(not MRFAccount.hunter.errors)
assert(M.active.class and M.active.style and M.active.travel and M.active.guild)
local function click(label)
 for _,b in ipairs(frames) do
  if b:IsVisible() and rawget(b,"text")==label and b.scripts.OnClick then b.scripts.OnClick(b);return end
 end
 error("button missing "..label)
end
local cmd=SlashCmdList.MUGROOTILITIESFOREVER
cmd('check')
assert(table.concat(logs,' '):find('ingredient check passed'))
cmd(''); for i=2,math.ceil(#M.list/7) do click("Page "..i.." / "..math.ceil(#M.list/7).."  >") end; click("<  Main tools")
cmd("class")
assert(MRFPanelCompanion:IsShown())
for _,k in ipairs({"Druid","Hunter","Mage","Paladin","Priest","Rogue","Shaman","Warlock","Warrior","My class"}) do
 click(k)
 for _,label in ipairs({"Leveling","Quests","PvP","Dungeons","Raids","Talents"}) do click(label) end
end
assert(MRFCharacter.companion.selected=="AUTO")
cmd("style"); click("Classic");click("85%")
assert(MRFCharacter.appearance.size==85)
click("Profile Match")
cmd("travel");click("Pick guide");assert(guideAction=="guides")
assert(M.guide():find('Step 7'))
OpenXP={API={GetStep=function() return {map=99,x=52.5,y=20} end}}
click("Route step")
assert(captured[2]==99 and captured[3]==.525 and captured[4]==.2)
busy=true; captured=nil; click("Route step"); assert(not captured)
busy=false
M.goals.observe(765,true);M.goals.navigate(765)
assert(captured[2]==1 and captured[3]==.25 and captured[4]==.75)
M.hunter.waypoint(2,53,31,"Vendor")
assert(captured[2]==2 and captured[3]==.53 and captured[4]==.31)
cmd("guild")
assert(M.validDiscord("https://discord.gg/abcd") and not M.validDiscord("https://discord.com/api/webhooks/1/token"))
assert(MRFCharacter.fieldbook.record==true)
""")
import runpy
render=runpy.run_path(str(root/'_Reserve'/'discord_snapshot.py'))['render']
sid='123456789012345678'
snapshot=render(sid,dict(id=sid,presence_count=14,members=['excluded']))
assert 'excluded' not in snapshot
new.compile(snapshot)(name,new.globals().M)
assert new.globals().M.snapshot.online==14
print('MRF 0.2 panel, 9 class previews, OpenXP, route ownership, appearance and offline Discord fixtures passed.')
ui=boot("""
C_Minimap={GetNumTrackingTypes=function() return 22 end,
 GetTrackingInfo=function(i)
   if i==11 then return {active=true,type="spell",subType=1,name="Track Beasts"} end
   return {active=true,type="other",name="Vendor filter "..i}
 end}
OpenXPCharDB={currentGuide=string.rep("A long guide ",20),guides={}}
GameTooltip.Hide=function() end
GameTooltip.SetOwner=function() end
GameTooltip.SetText=function() end
GameTooltip.AddLine=function(_,msg) hovered=msg end
GameTooltip.Show=function() end
""")
ui.execute("""
fire("PLAYER_LOGIN")
local cmd=SlashCmdList.MUGROOTILITIESFOREVER
cmd("class")
local function match(fn)
  for _,b in ipairs(frames) do if fn(b) then return b end end
  error("missing control")
end
local function click(name)
  local b=match(function(b) return b.text==name and b:IsVisible() and b.scripts.OnClick end)
  assert(b.enabled~=false,name.." disabled")
  b.scripts.OnClick(b)
end
local function label(name) return match(function(b) return b.text==name end) end
local t=label("Tracking: Track Beasts  (+21)")
local a=label("Ammo: 420")
local g=match(function(b) return b.y==-338 end)
assert(t.lines==1 and not t.wrap and t.x+t.width<a.x and t.y-t.height>g.y)
assert(g.lines==1 and not g.wrap)
local h=match(function(b) return b.scripts.OnEnter and b.y==-311 end)
h.scripts.OnEnter(h)
assert(hovered:find("Vendor filter 22") and hovered:find("Track Beasts"))
local F=M.goals
cmd("recipes")
assert(label("Remove").enabled==false)
local search=match(function(b) return b.kind=="EditBox" end)
search:SetText("copper bar")
click("Find")
local function recipe(id)
  return match(function(b) return rawget(b,"data") and b.data.spell==id and b.shown end)
end
local copper=recipe(2657)
local function change(b) assert(b.shown and b.enabled~=false); b.scripts.OnClick(b) end
change(copper.plus); change(copper.plus)
assert(F.db.plan[2657]==2 and F.collect()[1].want==2)
change(copper.minus)
assert(F.db.plan[2657]==1)
click("Planned")
change(recipe(2657).minus)
assert(F.db.plan[2657]==nil and #F.collect()==0)
click("Undo")
assert(F.db.plan[2657]==1)
F.db.goals[2770]=20
change(recipe(2657).remove)
assert(F.db.plan[2657]==nil and F.collect()[1].want==20)
click("Undo")
local n=1
for id in pairs(F.recipes) do
 if id~=2657 then F.db.plan[id]=3; n=n+1 end
 if n==7 then break end
end
F.refresh()
click("Next")
local last=match(function(b) return rawget(b,"data") and b.data.spell and b.shown end)
local id=last.data.spell
assert(last.y==-106)
change(last.remove)
assert(not F.db.plan[id] and label("Next").enabled==false)
click("Undo")
assert(F.db.plan[id]==3)
click("All")
click("Goals")
assert(not last.remove.shown and not last.plus.shown)
""")
print('MRF 0.2.1 simulated 22 tracking filters, tooltip, recipe search, +/-/remove/undo, pagination and independent goals passed.')
dock=boot("""
function UnitXP() return 200 end
function UnitXPMax() return 800 end
function GetXPExhaustion() return 110 end
function GetInventoryItemDurability(i) return i,10 end
function InCombatLockdown() return combat end
function UIParent:GetWidth() return 1920 end
SlashCmdList.ACECONSOLE_QUESTIE=function(arg) q=arg end
SlashCmdList.ACECONSOLE_RXP=function(arg) rxp=arg end
GearQuest={Tracker={ToggleCollapsed=function() gq=true end}}
local bar={enabled=true,buttons=12,buttonsPerRow=12,buttonSize=32,buttonHeight=32,buttonSpacing=2}
E={data={keys={profile="Test"}},db={movers={ElvAB_5="left",PetAB="right",ElvAB_1="center"},
actionbar={bar5=bar,barPet={enabled=true,buttons=9,buttonsPerRow=9,buttonSize=24,buttonSpacing=3}}},
CreatedMovers={ElvAB_5={},PetAB={}}}
function E:GetModule() return {handledBars={bar5={}},UpdateButtonSettings=function(_,k) assert(k=="bar5") end} end
function E:SetMoverPoints(name) if reject then reject=false;error("test rejection") end end
ElvUI={E}
""")
dock.execute("""
local cmd=SlashCmdList.MUGROOTILITIESFOREVER
fire("PLAYER_LOGIN")
assert(M.active.hud and M.active.bars,table.concat(logs," "))
local function find(label)
 for _,b in ipairs(frames) do
  if rawget(b,"text")==label and b:IsVisible() then return b end
 end
 error("missing "..label)
end
local function click(label)
 local b=find(label); assert(b.enabled~=false,label); b.scripts.OnClick(b)
end
local f=MRFFieldDock
assert(f.height==32)
local status=find("|cff6ec6e625%|r   Bags |cff6ec6e620|r   Gear |cffe04f4f[!] 10%|r")
assert(status.lines==1)
M.goals.collect=function() return {{id=5,title="Copper"},{quest=5,title="Adventure"}} end
cmd("hud")
assert(f.height==186)
cmd("hud full")
assert(f.height==339)
click(">")
assert(MRFCharacter.dock.pin=="q5")
find("Adventure")
click("RestedXP"); click("Questie"); click("GearQuest")
assert(rxp=="toggle" and q=="tracker" and gq)
combat=true; fire("PLAYER_REGEN_DISABLED"); cmd("hud"); assert(f.height==32)
combat=false;fire("PLAYER_REGEN_ENABLED");assert(f.height==339)
find("Adventure"); click("Auto focus");find("Copper")
cmd("hud hide");assert(not f.shown)
cmd("hud reset");assert(f.shown and f.height==32)
cmd("bars")
local b=E.db.actionbar.bar5
click("Preview rows");click("Hide preview")
assert(b.buttonSize==32 and not MRFAccount.layouts.Test)
combat=true;click("Apply layout");assert(b.buttonSize==32)
combat=false;reject=true;click("Apply layout");assert(b.buttonSize==32 and not MRFAccount.layouts.Test)
click("Apply layout")
assert(b.buttonSize==28 and b.buttons==12 and E.db.movers.ElvAB_1=="center")
assert(E.db.movers.PetAB:find("335,15") and MRFAccount.layouts.Test.pet=="right")
E.data.keys.profile="Other";click("Restore rows");assert(b.buttonSize==28)
E.data.keys.profile="Test";cmd("bars");click("Restore rows")
assert(b.buttonSize==32 and b.buttonSpacing==2 and E.db.movers.PetAB=="right" and E.db.movers.ElvAB_5=="left")
UIParent.GetWidth=function() return 1300 end
cmd("bars");assert(not find("Apply layout").enabled)
ElvUI=nil;cmd("bars");assert(not find("Preview rows").enabled)
""")
disabled=boot("MRFCharacter={enabled={hud=false,bars=false}}")
disabled.execute('fire("PLAYER_LOGIN");assert(not MRFFieldDock and not M.actions.bars)')
print('0.3.0 dock, goal identity, tracker toggles, combat, layout preview, rollback, profile and scale guards passed.')
quest=boot("""
time,xp,cap,level=10,900,1000,24
function GetTime() return time end
function UnitXP() return xp end
function UnitXPMax() return cap end
function UnitLevel() return level end
function GetNumQuestLogEntries() return 9 end
function GetQuestLogTitle(i)
 if i==1 then return "Header",0,nil,true end
 return "Quest "..i,24,nil,false,nil,i==2 and 1 or nil,nil,i+100
end
function GetNumQuestLeaderBoards() return 1 end
function GetQuestLogLeaderBoard(j,i) return "Legacy "..i,nil,false end
C_Map={GetBestMapForUnit=function() return 45 end}
C_QuestLog={
 GetQuestObjectives=function(id)
  if id==104 then error("not cached") end
  return {{text="Pick up",finished=true},{text="Collect "..id.." 2/5",finished=false}}
 end,
 GetNextWaypoint=function(id)
  if id==108 then return 20,91,95 end
  if id==102 or id==103 then return 45,.2,.3 end
 end,
 GetQuestsOnMap=function(m)
  return {{questID=102,x=.9,y=.9,isQuestStart=true},{questID=102,x=.4,y=.7}}
 end
}
ShortestPathForever={API={
 JourneyState=function() return {busy=busy,owner=busy and "OpenXP"} end,
 Navigate=function(owner,map,x,y,title) route={owner,map,x,y,title};return true end}}
""")
quest.execute("""
fire("PLAYER_LOGIN")
local cmd=SlashCmdList.MUGROOTILITIESFOREVER
cmd("quests")
local function find(s)
 for _,b in ipairs(frames) do
  if rawget(b,"text")==s and b:IsVisible() then return b end
 end
 error("missing "..s)
end
local function click(s)
 local b=find(s)
 assert(b.enabled~=false,s.." disabled")
 b.scripts.OnClick(b)
end
local input
for _,b in ipairs(frames) do if b.kind=="EditBox" and b.parent==MRFPanelQuests then input=b end end
assert(input)
find("8 visible   •   2 in zone   •   1 ready   •   8 matched")
click("Next");find("2 / 2");click("Back")
click("Turn in");click("Route");assert(route[3]==.4 and route[4]==.7)
click("In zone");click("Active");click("Pin")
assert(MRFCharacter.questPin==103)
find("Collect 103 2/5")
busy=true;route=nil;click("Route");assert(not route)
busy=false;click("Route");assert(route[3]==.2 and route[4]==.3)
input:SetText("legacy 4");click("Find");find("Legacy 4")
input:SetText("108");click("Find");assert(not find("Route").enabled)
click("Clear filters")
C_Timer.After=function(t,fn) fn() end
xp,cap,level,time=50,1200,25,130
fire("PLAYER_XP_UPDATE","player")
assert(M.questStats():find("4500 XP/h") and M.questStats():find("150 XP"))
fire("QUEST_TURNED_IN",103);assert(not MRFCharacter.questPin and M.questStats():find("1 turned in"))
click("Reset session");assert(M.questStats():find("0 turned in"))
GetNumQuestLogEntries=nil;GetQuestLogTitle=nil
C_QuestLog.GetNumQuestLogEntries=function() return 1 end
C_QuestLog.GetInfo=function() return {title="Modern",questID=500} end
click("Refresh");find("Modern")
""")
plain=boot("MRFCharacter={enabled={hud=false,travel=false,goals=false}}")
plain.execute('fire("PLAYER_LOGIN");M.action("quests");assert(MRFPanelQuests:IsShown())')
print("0.4.0 quest filters, paging, pin, turn-in POI, route ownership, uncached objectives, level change and optional modules passed.")
