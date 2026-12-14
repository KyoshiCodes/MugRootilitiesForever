# MRF 0.53.0 addon review · 2026-12-14

Compared the live Forever AddOns folder against the December 13, 2026 9:44 a.m. ET Companion inventory. Both scans have 188 manifest-bearing folders. The nine named package families match the recent install batch. OpenXP carries navigation and locale folders, and the BigWigs and LittleWigs distributions carry child packs. The table uses local manifests, packaged release notes where present, and verified integration points. Actual activation and protected UI behavior still need an in-client check.

| Package | Previous → installed | MRF impact and next use |
| --- | --- | --- |
| Shortest Path Forever | 1.59.2 → 1.59.3 | Packaged notes identify a ForeverCore code sync. The route, journey-state, owner-scoped stop observer and cancel signatures MRF uses are present. Keep external routing and retest a saved itinerary. |
| BigWigs | v430.1 → v431.1 | Latest packaged notes include emphasized-message compatibility. MRF uses its own prep notes and no BigWigs callbacks. Test overlapping encounter alerts only on characters where DBM is also enabled. |
| LittleWigs | v12.1.31 → v12.1.32 | Includes callback scheduling changes in later-client packs. LittleWigs Forever still declares BigWigs; keep their dungeon alerts with the engine. |
| OpenXP | 2.0.17 → 2.1.0 | The saved current guide and step schema, plus guide and settings commands, remain present. The installed source does not expose the old GetStep waypoint entry point. Use OpenXP navigation for those guide waypoints and Shortest Path for MRF stops. |
| BigWigs Forever | v12.1.4 → v12.1.6 | Latest notes include Khalith encounter timer changes and emphasis defaults. The pack declares BigWigs. Leave the timing implementation in the provider. |
| ls_Toasts | 120105.08 → 120107.01 | The installed TOC still lists Forever. MRF does not call this addon. Compare visual overlap with Loot Receipt later if you prefer one pickup display. |
| LayerSwap | 1.14.83 → 1.14.84 | The Forever-enabled TOC and /ls registration remain present. No MRF dependency or shared data path. Keep layer and invite behavior isolated. |
| LFG Forever | 3.7.0 → 3.8.0 | Adds activity search and per-character Compact mode. The /lfg handler MRF uses is present. Dungeon Prep opens the existing window. Raid group application stays under the provider's controls. |
| Forever Dungeon Journal | 3.0.8 → 3.0.9 | The local README identifies the current journal package and /dj. The installed command supports specific dungeon aliases, tracker and run log. Dungeon Prep links to these interfaces. No packaged per-version changelog was available for this comparison. |

Baseline drift outside the batch includes HunterGod 1.11.5 → 1.11.6, MRF's own releases, and changed files in the same-version WowUp data addon. No tracked Hunter Forever source files differed. OneForAll's pinned MapLandmarks input still has a hash difference; its non-comment lines match the workspace copy. Recipes and transport timing pins had no new fingerprint differences. The nine updated package manifests reported no missing required third-party folders.

**Usage and reuse decisions.** Ten saved character configuration files were sampled. Unlisted entries are inconclusive and enable flags are not runtime activity. DBM Core is explicitly enabled in five, BigWigs and LittleWigs Forever in two, and Dungeon Journal and OpenXP in one each. Plater is explicitly disabled in all ten. HunterGod and standalone Hunter Forever are disabled where explicitly listed, and RXPGuides also has no explicit enable in that sample. LFG Forever and LayerSwap are unlisted, so the new shortcut reports provider availability in game.

| Area | MRF coverage and next useful step |
| --- | --- |
| Classes and pets | MRF Hunter, Field Bar, Class Companion and Class Planner cover pet care, ammo, builds and readiness. Leave HunterGod, HunterAmmoForever and SentinelHunterTools optional. Compare unique alerts or ammo workflows on a Hunter before consolidating them. |
| Dungeons and gearing | Keep Dungeon Journal for loot, boss data and tracked runs, and GearQuest for sourced gear hunts. MRF can unify readiness and access now. Compare DBM and BigWigs by encounter before changing either. |
| Questing and travel | Quest Desk, Transit Board and itineraries cover pins, errands and local departures. Keep Questie, OpenXP and Shortest Path for discovery, guides and pathfinding. The OneForAll dock popup is a candidate to switch off individually when using MRF transit. |
| Bags, crafting and economy | Bag Desk, Gear review, Recipe Planner, Loot Receipt, Workshop and Supply Run cover local decisions. Keep Auctionator for prices and Altoholic/DataStore for account, mail and bank data. Evaluate native bag highlighting, restacking, salvage safeguards and shared inventory independently. |
| Combat and farming | PvP Watch, the PvP HUD and Session Meter cover local records. Keep Details for breakdowns, Capping for objectives, GatheringTracker for shared sessions, and Overlord or HeadHunter for guild and shared PvP features where used. |
| Interface and optional tools | Use ElvUI and its installed extensions for protected bars, skins and profiles. Keep specialised rare, nameplate, cooldown, toast, loot automation, chat and layer tools optional. Before replicating something, verify it fills a gap in the active character's workflow. Guild Discord and Music remain opt-in desktop or web shortcuts. |

**Next candidates.** Bring a small native-bag location filter to Bag Desk after checking the ElvUI, Narcissus Bag Filter and Scrap hooks together. Add a per-character review of Auto Loot owners before changing SpeedyAutoLoot, OpenXP or OneForAll options. Use Dungeon Journal loot-source links from Gear Planner after verifying a documented lookup entry point. Compare HunterGod and SentinelHunterTools alerts against MRF Hunter using the same pet and ammo setup. These are feature candidates for MRF's own implementation, with source licensing and the user's active workflow checked before any direct reuse.

No third-party addon activation settings changed. The Markdown audit records local evidence and handoff checks. It does not mark these provider versions as verified in the Forever client.
