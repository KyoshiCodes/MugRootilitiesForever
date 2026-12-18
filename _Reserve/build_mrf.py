"""Refresh vendored MRF modules from the pinned local HunterForever and Fieldbook copies."""
from pathlib import Path
from shutil import copyfile

root = Path(__file__).resolve().parents[1]
def locate(name):
    folder = root / name
    if not folder.is_dir():
        folder = root / '_Reserve' / 'Parked' / name
    if not folder.is_dir():
        raise FileNotFoundError(folder)
    return folder

dest = locate('MugRootilitiesForever')
toc = r"""## Interface: 16001
## Title: Mug Rootilities Forever (MRF)
## Notes: Type /mrf to choose your modules and open their tools.
## Author: Mug Rootilities project
## Version: 4.1.0
## X-License: GPL-3.0-only
## X-Credits: Hunter Forever by Memarised. Data from ForeverDB.net (https://foreverdb.net). Recipe index from OneForAll by Smoergi.
## IconTexture: Interface\AddOns\MugRootilitiesForever\Media\MRF
## AddonCompartmentFunc: MugRootilitiesForever_Open
## OptionalDeps: HunterForever, Fieldbook, BetterVendorPrice, OneForAll, GearQuestForever, Mastercraft, Auctionator, TomTom, HawkTimer, QuestieDB, ElvUI, ElvUI_MerathilisUI, OpenXP, ShortestPathForever, LFGForever
## SavedVariables: MRFAccount
## SavedVariablesPerCharacter: MRFCharacter

Registry.lua
Windows.lua
Manager.lua
Modules\Shared.lua
Modules\Editor.lua
Modules\Audit.lua
Modules\ConsolidationData.lua
Modules\Consolidation.lua
Modules\Overlap.lua
Modules\NativeTools.lua
Modules\Utilities.lua
Modules\BetterVendorPrice\BetterVendorPrice.lua
Modules\BetterVendorPrice\enUS.lua
Modules\BetterVendorPrice\deDE.lua
Modules\BetterVendorPrice\frFR.lua
Modules\BetterVendorPrice\esES.lua
Modules\BetterVendorPrice\zhTW.lua
Modules\BetterVendorPrice\zhCN.lua
Modules\BetterVendorPrice\koKR.lua
Modules\BetterVendorPrice\ruRU.lua
Modules\BetterVendorPrice\ptBR.lua
Modules\BetterVendorPrice\itIT.lua
Modules\BetterVendorPrice\Bags.lua
Modules\BetterVendorPrice\KeepList.lua
Modules\BetterVendorPrice\Restack.lua
Modules\BetterVendorPrice\Options.lua
Modules\VendorMigration.lua
Modules\Companion.lua
Modules\Travel.lua
Modules\HudIdentity.lua
Modules\Appearance.lua
Modules\Tavern.lua
Modules\Launcher.lua
Modules\Guild.lua
Modules\Recruit.lua
Modules\QuickDock.lua
Modules\Dock.lua
Modules\Layout.lua
Modules\Quests.lua
Modules\TalentReference.lua
Modules\Talents.lua
Modules\TalentTree.lua
Modules\Gear.lua
Modules\Planner.lua
Modules\Timetable.lua
Modules\Transit.lua
Modules\PvP.lua
Modules\Drops.lua
Modules\Meter.lua
Modules\Runs.lua
Modules\Paths.lua
Modules\Builds.lua
Modules\Routes.lua
Modules\FarmZones.lua
Modules\RunCompare.lua
Modules\FarmPace.lua
Modules\Dashboard.lua
Modules\Scout.lua
Modules\FarmMap.lua
Modules\Command.lua
Modules\PvPStats.lua
Modules\PvPReview.lua
Modules\KillDeathHUD.lua
Modules\Errands.lua
Modules\TripShopping.lua
Modules\TripTasks.lua
Modules\Intel.lua
Modules\Review.lua
Modules\Music.lua
Modules\Economy.lua
Modules\Outputs.lua
Modules\Craft.lua
Modules\Progress.lua
Modules\Battle.lua
Modules\Character.lua
Modules\World.lua
Modules\RecipeCheck.lua
Modules\Workshop.lua
Modules\TradeDesk.lua
Modules\FieldDesk.lua
Modules\MaterialProjects.lua
Modules\Readiness.lua
Modules\Hub.lua
Modules\Harvest.lua
Modules\Center.lua
Modules\Reports.lua
Modules\OverviewReports.lua
Modules\Pack.lua
Modules\SupplyRun.lua
Modules\Itinerary.lua
Modules\LootReceipt.lua
Modules\QuestRewards.lua
Modules\PvPProviders.lua
Modules\FieldGuide.lua
Modules\DungeonLoot.lua
Modules\DungeonTargets.lua
GuildSnapshot.lua
"""
def swap(text, old, new):
    if text.count(old) != 1:
        raise ValueError("Source changed: " + old)
    return text.replace(old,new)

for name, key in [('HunterForever','hunter'),('Fieldbook','goals')]:
    src = locate(name)
    out = dest / 'Modules' / name
    out.mkdir(parents=True,exist_ok=True)
    for note in src.glob('*.txt'):
        copyfile(note,out/note.name)
    entries = (src/(name+'.toc')).read_text(encoding='utf-8-sig').splitlines()
    if key=='hunter' and 'FieldBar.lua' not in entries:
        raise ValueError('Build from a merged profile, not Original')
    for entry in entries:
        if not entry.endswith('.lua'): continue
        mod = {'FieldBar.lua':'bar','Recipes.lua':'recipes','Journal.lua':'journal'}.get(entry,key)
        code = (src/entry).read_text(encoding='utf-8-sig')
        if key=='hunter' and entry=='FieldBar.lua':
            code = swap(code,'bar:SetShown(text ~= "")','M.hudShow(bar,text ~= "")')
            code = swap(code,'  bar:SetSize(316, 26)','''  bar:SetSize(316, 26)
  MRFCharacter.ammoPosition=MRFCharacter.ammoPosition or {}
  local widget=M.widget(bar,"ammo","Hunter field bar",MRFCharacter.ammoPosition,0,-212)
  if widget then
    local original=place
    place=function()
      if widget.saved.x then widget.place() else original() end
    end
    widget.resetPlace=original
  end''')
        if key=='hunter' and entry=='UI.lua':
            code = code.replace(r'"Interface\\Icons\\Ability_Hunter_BeastCall"', 'M.logo')
        if key=='hunter' and entry=='Core.lua':
            code = code.replace('"Hunter Forever"', '"MRF Hunter"').replace('d9a441Hunter Forever|r','d9a441MRF Hunter|r')
            code = swap(code, 'function ns.waypoint(m, x, y, title)', '''function ns.waypoint(m, x, y, title)
  if M.route and M.route(m,x/100,y/100,title) then return end''')
            code = swap(code,'  HunterForeverDB = HunterForeverDB or {}\n  ns.db = HunterForeverDB',
                '  MRFAccount.hunter = MRFAccount.hunter or {}\n  ns.db = MRFAccount.hunter')
            code = swap(code,'ns.on("ADDON_LOADED", function(name)','ns.on("HF_CONFIG", function(name)')
            code = swap(code,'event ~= "HF_READY"','event ~= "HF_READY" and event ~= "HF_CONFIG"')
            code = swap(code,'if ns.fieldBar then ns.fieldBar(arg) else ns.say(restart) end',
                        'if ns.fieldBar then ns.fieldBar(arg) else ns.say("Enable Hunter Field Bar in /mrf.") end')
        if key=='goals' and entry=='Core.lua':
            code = swap(code,'    FieldbookDB = FieldbookDB or {}\n    F.db = FieldbookDB',
                         '    MRFCharacter.fieldbook = MRFCharacter.fieldbook or {}\n    F.db = MRFCharacter.fieldbook')
            code = swap(code,'frame:RegisterEvent("ADDON_LOADED")\nframe:SetScript("OnEvent",function(self,event,arg)',
                         'local function dispatch(self,event,arg)')
            code = code.rstrip().removesuffix('end)') + 'end\nframe:SetScript("OnEvent",dispatch)\nF.start=function() dispatch(frame,"ADDON_LOADED",addon) end\n'
            code = swap(code,'    recording(F.db.record==true)','    if F.hasJournal then recording(F.db.record==true) end')
            code = swap(code,'  if cmd=="" then', '''  if not F.hasJournal and (cmd=="record" or cmd=="history" or cmd=="way" or cmd=="mark" or cmd=="forget" or cmd=="unpin") then
    F.say("Enable Loot Journal in /mrf."); return
  end
  if not F.hasRecipes and (cmd=="find" or cmd=="recipes" or cmd=="recipe" or cmd=="unplan") then
    F.say("Enable Recipe Planner in /mrf."); return
  end
  if cmd=="" then''')
        if key=='goals' and entry=='Journal.lua':
            code = swap(code,'function F.clearPin()', 'function F.clearPin()\n  if M.cancelRoute then M.cancelRoute() end')
            code = swap(code,'  if not (TomTom and TomTom.AddWaypoint) then return end\n  F.clearPin()', '''  F.clearPin()
  if M.route and M.route(v.map,v.x/1000,v.y/1000,F.name(id)) then return end
  if not (TomTom and TomTom.AddWaypoint) then return end''')
        if key=='goals' and entry=='Goals.lua':
            code = swap(code,'local function prices(id, need)','local function prices(id, need)\n  if M.marketPrice and need > 0 then\n    local estimate = M.marketPrice(id)\n    if estimate then return estimate * need end\n  end')
        if key=='goals' and entry=='Panel.lua':
            code=swap(code,'15,-13,234):SetText("Fieldbook")','12,-10,175):SetText(M.icon(M.logo,22).."Fieldbook")')
            code = swap(code,'CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")','M.control(parent)')
            code = swap(code,'CreateFrame("Button",nil,window,"UIPanelCloseButton")','M.control(window)\n  close:SetSize(26,26); close:SetText("X")')
            code = swap(code,'function F.refresh()', 'function F.refresh()\n  if M.refreshGoals then M.refreshGoals() end')
            code = swap(code,'  window:SetSize(384,426)','  M.styleFrame(window)\n  window:SetSize(384,426)')
            code = swap(code,'  return t\nend\nlocal function button','  M.styleFont(t,template)\n  return t\nend\nlocal function button')
            code = swap(code,'  bg:SetColorTexture(r,g,b,a)','  M.paint(bg,r,g,b,a)')
            code = code.replace('Click for coordinates or a TomTom pin','Click for coordinates or navigation')
            code = swap(code,'tab:SetEnabled(name~=view)','tab:SetEnabled(name~=view and (name=="Goals" or (name=="Recipes" and F.hasRecipes) or (name=="Sightings" and F.hasJournal)))')
            code = swap(code,'local v = F.db.book[r.id]', 'local v = F.hasJournal and F.db.book[r.id]')
            code = swap(code,'    else\n      GameTooltip:AddLine("Save this spot','    elseif F.hasJournal then\n      GameTooltip:AddLine("Save this spot')
            code = swap(code,'if r.id then F.navigate(r.id)', 'if r.id and F.hasJournal then F.navigate(r.id)')
        code = ('-- MRF integration, modified 2026-12-12. See CREDITS.md and module notices.\n'
                'local _, M = ...\nM.file("'+mod+'", function(...)\n'+code.rstrip()+'\nend)\n')
        f = out / entry
        f.parent.mkdir(parents=True,exist_ok=True)
        f.write_text(code,encoding='utf-8')
        toc += str(f.relative_to(dest))+'\n'
(dest/'MugRootilitiesForever.toc').write_text(toc+'\nStart.lua\n',encoding='utf-8')
print('Integrated', toc.count('.lua')+1, 'Lua entries')
