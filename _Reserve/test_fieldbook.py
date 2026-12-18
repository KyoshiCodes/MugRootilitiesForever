from pathlib import Path
from lupa.lua51 import LuaRuntime
root=Path(__file__).resolve().parents[1]
folder=root/'Fieldbook'
if not folder.exists(): folder=root/'_Reserve'/'Parked'/'Fieldbook'
lua=LuaRuntime()
lua.execute("""
F={}
SlashCmdList={}
UIParent={}
UISpecialFrames={}
tinsert=table.insert
frames={}
local noop=function() end
function CreateFrame(_,name)
 local f={scripts={},events={},shown=true,CreateFontString=CreateFrame,CreateTexture=CreateFrame}
 function f:SetScript(k,v) self.scripts[k]=v end
 function f:RegisterEvent(k) self.events[k]=true end
 function f:UnregisterEvent(k) self.events[k]=nil end
 function f:IsShown() return self.shown end
 function f:Hide() self.shown=false end
 function f:Show() self.shown=true end
 function f:SetText(v) self.value=v end
 function f:SetShown(v) self.shown=v end
 if name then _G[name]=f end
 frames[#frames+1]=f
 return setmetatable(f,{__index=function() return noop end})
end
function print() end
function UnitGUID() return "test" end
C_Timer={After=function(_,f) f() end}
C_Item={GetItemCount=function(i) return i==2770 and 3 or 0 end,
 GetItemInfo=function(i) return "Test "..i end}
""")
for entry in (folder/'Fieldbook.toc').read_text(encoding='utf-8-sig').splitlines():
    if entry.endswith('.lua'):
        entry=entry.replace('\\','/')
        lua.compile((folder/entry).read_text(encoding='utf-8-sig'),name=entry)('Fieldbook',lua.globals().F)
# Validate against declarative input tables in an empty Lua environment.
source=root/'OneForAll'/'Data'
if source.is_dir():
    read=lua.eval('function(text,t) local fn=assert(loadstring(text)); setfenv(fn,{}); fn("OneForAll",t) end')
    data=lua.table()
    for p in sorted((source/'Professions').glob('*.lua'))+[source/'Smelting.lua']:
        text=p.read_text(encoding='utf-8-sig')
        if 'FLT.PROFESSION_RECIPES[' in text or 'FLT.SMELTING =' in text:
            read(text,data)
    total=0
    for rows in list(data.PROFESSION_RECIPES.values())+[data.SMELTING]:
        for r in rows.values():
            target=lua.globals().F.recipes[r.s]
            assert target and target[1]==r.n and target[2]==(r.c or 1),r.s
            assert len(target)==len(r.r)*2+2,r.s
            for j in range(1,len(r.r)+1):
                assert (target[j*2+1],target[j*2+2])==(r.r[j][1],r.r[j][2]),r.s
            total+=1
    assert total==len(list(lua.globals().F.recipes.keys()))
    print('All',total,'recipes match the original names, yields, item IDs and quantities.')
else:
    print('Original OneForAll inputs absent. Running bundled catalog and UI tests only.')
lua.execute("""
local f=frames[1]
local function event(e,arg) if f.events[e] then f.scripts.OnEvent(f,e,arg) end end
event("ADDON_LOADED","Fieldbook")
local run=SlashCmdList.FIELDBOOK
assert(not F.db.record and not f.events.LOOT_READY)
run("add 2770 8")
assert(F.visible())
run("recipe 2657 10")
local r=F.collect()[1]
assert(r.id==2770 and r.want==10 and r.have==3 and not r.cost)
local get=C_Item.GetItemCount
C_Item.GetItemCount=function() return 7 end
assert(F.collect()[1].delta==4)
run("session")
assert(F.collect()[1].delta==0)
C_Item.GetItemCount=get
assert(F.collect()[1].delta==-4)
run("find copper")
run("recipes")
run("goals")
OneForAllDB={chars={test={wish={[2770]=true,["ench:23"]=true}}},craftList={{s=2659,n=5}}}
MastercraftDB={goals={test={{id=2770,want=5},{id=2770,want=7}},other={{id=2770,want=100}}}}
GearQuest={Tracker={GetTrackedEntries=function() return {{itemId=2770,sourceType="vendor"}} end}}
Auctionator={API={v1={GetAuctionPriceByItemID=function(_,id) return 5 end}}}
local rows=F.collect()
assert(#rows==3)
assert(rows[1].id==2770 and rows[1].want==12 and rows[1].cost==45)
assert(rows[2].want==3 and rows[3].want==3)
assert(rows[1].sources.Wishlist and rows[1].sources["Hunt • vendor"])
assert(MastercraftDB.goals.test[1].want==5)
GearQuest.Tracker.GetTrackedEntries=function() error("incompatible") end
assert(#F.collect()==3 and #F.warnings==1)
run("imports off")
run("unplan 2657")
assert(F.collect()[1].want==8)
run("remove 2770")
assert(#F.collect()==0)
C_QuestLog={GetNumQuestWatches=function() return 1 end,GetQuestIDForQuestWatchIndex=function() return 123 end,
 GetLogIndexForQuestID=function() return 5 end,GetInfo=function() return {title="Test quest",isComplete=true} end}
assert(F.collect()[1].done)
run("quests off")
assert(#F.collect()==0)
C_Map={GetBestMapForUnit=function() return 42 end,GetPlayerMapPosition=function()
 return {GetXY=function() return 0.4321,0.25 end} end}
function GetNumLootItems() return 2 end
function GetLootSlotLink(i) if i==1 then return "|Hitem:2770:0|h[Copper Ore]|h" end end
run("record on")
event("LOOT_READY")
event("LOOT_OPENED")
assert(F.db.book[2770].count==1)
event("LOOT_CLOSED")
event("LOOT_READY")
assert(F.db.book[2770].count==2)
run("record off")
event("LOOT_READY")
assert(F.db.book[2770].count==2)
run("mark 765")
assert(F.db.book[765].manual and F.db.book[765].x==432)
local pin
TomTom={AddWaypoint=function(self,m,x,y,opts)
 assert(m==42 and x==0.432 and y==0.25 and not opts.persistent)
 pin={};return pin end,RemoveWaypoint=function(self,v) assert(v==pin);pin=nil end}
run("way 765")
assert(pin)
run("unpin")
assert(not pin)
for i=1,205 do F.observe(i,true) end
assert(#F.history()==200 and not F.db.book[1])
run("forget all confirm")
assert(#F.history()==0)
run("")
assert(not F.visible())
""")
print('Panel, goal merging, provider isolation, quests, privacy defaults, deduplication, retention and navigation passed.')
