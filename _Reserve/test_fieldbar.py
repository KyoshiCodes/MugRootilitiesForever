from pathlib import Path
from lupa.lua51 import LuaRuntime
root = Path(__file__).resolve().parents[1] / 'HunterForever'
if not root.is_dir(): root = root.parent / '_Reserve' / 'Parked' / 'HunterForever'
lua = LuaRuntime()
def source(name):
    return (root / name).read_text('utf-8-sig')
manifest = source('HunterForever.toc').splitlines()
files = [s.replace('\\','/') for s in manifest if s.endswith('.lua')]
for name in files:
    lua.compile(source(name), name=name)
print('Lua 5.1 compiled',len(files),'files')
lua.execute("""
SlashCmdList = {}
UIParent = {}
ns = {ui={}, addPage=function() end}
local function noop() end
function CreateFrame()
  local f = {CreateTexture=CreateFrame, CreateFontString=CreateFrame}
  function f:SetText(v) lastText=v end
  function f:SetShown(v) visible=v end
  return setmetatable(f,{__index=function() return noop end})
end
function UnitClass() return 'Hunter', class end
function UnitGUID() return 'mock' end
function UnitExists() return enemy end
function UnitCanAttack() return true end
function UnitIsDeadOrGhost() return false end
function GetInventoryItemID(unit,slot) if slot==18 then return 123 else return ammo end end
function GetInventoryItemCount() return count end
function GetInventoryItemTexture(unit,slot)
  if slot==0 then return ammo and 100+ammo end
  if slot==20 then return 320 end
  if slot==21 then return 321 end
end
C_Item = {
  GetItemInfoInstant=function(id)
    if id==123 then return id,nil,nil,nil,nil,2,weapon end
    return id,nil,nil,nil,nil,6,id
  end,
  IsItemInRange=function(id) return distances[id] end
}
C_Container={GetContainerNumFreeSlots=function(b)
  if b==1 then return 6,1 elseif b==2 then return 0,2 else return 9,32 end
end}
C_Spell={IsSpellInRange=function(id) if id==75 then return shoot end return clip end}
C_Timer={NewTicker=function(t,fn)
   assert(not ticker or ticker.cancelled)
   ticker={tick=fn,Cancel=function(self) self.cancelled=true end}
   return ticker
end,After=noop}
class='HUNTER'
enemy=false
ammo=2
weapon=2
count=420
distances={}
function print() end
function geterrorhandler() return error end
""")
for name in ['Core.lua','Ammo.lua','Hud.lua','Weave.lua','FieldBar.lua']:
    lua.compile(source(name),name=name)('HunterForever',lua.globals().ns)
lua.execute("""
ns.fire('ADDON_LOADED','HunterForever')
ns.fire('HF_READY')
assert(visible and lastText:find('420') and lastText:find('6 free slots'))
assert(lastText:find('|T102:') and lastText:find('|T320:') and not lastText:find('|T321:'))
count=50
ns.fire('BAG_UPDATE_DELAYED')
assert(lastText:find('ffff895b50'))
ammo=3
ns.fire('UNIT_INVENTORY_CHANGED','player')
assert(lastText:find('Wrong ammo'))
weapon=3
ns.fire('BAG_UPDATE_DELAYED')
assert(lastText:find('Bullets') and lastText:find('0 free slots'))
assert(lastText:find('|T103:') and lastText:find('|T321:') and not lastText:find('|T320:'))
ammo=nil
ns.fire('BAG_UPDATE_DELAYED')
assert(lastText:find('No ammo'))
enemy=true
shoot=true
distances[9606]=false
ns.fire('PLAYER_TARGET_CHANGED')
ticker.tick()
assert(lastText:find('In range'))
shoot=false
clip=true
ticker.tick()
assert(lastText:find('Melee'))
clip=false
distances[9606]=true
ticker.tick()
assert(lastText:find('Dead zone'))
SlashCmdList.HUNTERFOREVER('bar range')
ticker.tick()
assert(lastText=='Dead zone')
distances={}
shoot=nil
clip=nil
ticker.tick()
assert(not visible)
enemy=false
ns.fire('PLAYER_TARGET_CHANGED')
assert(ticker.cancelled and not visible)
SlashCmdList.HUNTERFOREVER('bar ammo')
assert(visible)
SlashCmdList.HUNTERFOREVER('bar off')
ns.fire('BAG_UPDATE_DELAYED')
assert(not visible and ns.db.fieldBarMode=='off')
assert(not ns.db.errors)
""")
print('Field bar mock tests passed')
