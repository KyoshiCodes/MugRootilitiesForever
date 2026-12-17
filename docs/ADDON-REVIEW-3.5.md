# MRF 3.5 addon update and consolidation review

Compared the live WoW Forever install against the [December 17 review](ADDON-REVIEW-2.4.md), saved character addon lists and the earlier workspace copy. The union of 10 saved lists contains 73 installed third-party folders with an explicit enabled entry, across 30 addon families. The three Blizzard entries belong to the game. Enabled folders include libraries, settings panes and load-on-demand packs. The in-game inventory reads current character state.

## Updates after the earlier review

| Updated family | Installed version | Scope and effect on MRF |
| --- | --- | --- |
| BigWigs Forever | v12.1.15 | Upstream notes list timer updates from v12.1.14. MRF uses its own written readiness reminders. Encounter timings remain a separate implementation. |
| Forever Dungeon Journal | 3.0.12 | GetItemSource, OpenItemSource and LocalizeDungeonName remain present. The workspace diff includes quest chains, dungeon entrances, boss data and reward data. Retest a known item and a journal handoff. |
| HunterGod | 1.12.4 | The earlier review recorded 1.12.3. A matching older workspace package is unavailable. Installed source includes ammo, aspects, group needs and gathering. MRF uses its own Hunter tools. |
| NagHunter | 1.3.4 | Adds Auction House panel and tooltip overlap checks and clearer action descriptions. MRF adopts the feature-level inventory approach. |
| Mastercraft | 2.4.5 | The earlier review recorded 2.4.4. Persistence still uses MastercraftDB. The workspace diff includes costs, crafting data, crafters and vendor tools. Retest a personal material-list import. |
| TradeSkillMaster | v4.15.14 | Bundled notes describe exact shopping searches, commodity price handling, graphs and accounting. MRF Price Desk covers manual and saved estimates. Shopping, accounting and sales remain gaps. |
| WowUp metadata | 1.0.30 | The data file changed at the same version. Package discovery and installation remain desktop functions. |

The [fingerprint baseline](ADDON-INVENTORY-3.5.tsv) records versions and a combined Lua, XML and TOC digest for each installed third-party folder. This lets a later review identify same-version source changes.

## Enabled families and migration gaps

| Enabled folders | Area | MRF coverage | Remaining work |
| --- | --- | --- | --- |
| `Auctionator` | Market | Price Desk, Workshop estimates, price history | Auction scans, listings and purchases |
| `AuctionDB` | Market | Price Desk, saved quotes and farming value | Auction browsing, listings, sale history and graphs |
| `BetterVendorPrice` | Bags | Vendor Lens and Bag Desk vendor values | Compare tooltip contexts, restacking and highlighting before switching |
| `!mMT_MediaPack`, `ElvUI`, `ElvUI_Libraries`, `ElvUI_Options`, `ElvUI_MerathilisUI`, `ElvUI_mMediaTag`, `ElvUI_WindTools` | Interface | MRF styling, standalone launcher and HUD layout | Action bars, bags, unit frames, chat, skins, media and profile migration |
| `BigWigs`, `BigWigs_Core`, `BigWigs_Options`, `BigWigs_Plugins`, `LittleWigs`, `LittleWigs_Forever` | Encounters | Dungeon prep and written reminders | Encounter timers, warnings and expansion coverage as a dependency group |
| `DBM-Core`, `DBM-GUI`, `DBM-Party-Forever`, `DBM-Party-Vanilla`, `DBM-StatusBarTimers`, `DBM-VPVEM` | Encounters | Dungeon prep and written reminders | Encounter timers, warnings and voice assets |
| `Capping`, `Capping_Options` | PvP | Visible battlefield score and objective review | Per-map timers and battleground callouts |
| `Details`, `Details_Compare2`, `Details_DataStorage`, `Details_EncounterDetails`, `Details_RaidCheck`, `Details_Streamer`, `Details_TinyThreat`, `Details_Vanguard` | Combat | Personal PvP and fight review, optional segment reads | Live meter capture, shared segments, threat, raid checks and plugins |
| `CozyFire` | Interface | Music bookmarks and browser playback | In-game ambience and bundled audio |
| `ForeverCore` | Libraries | MRF uses client APIs directly for its own panels | Runtime services required by remaining providers |
| `ForeverDungeonJournal` | Dungeons | Dungeon prep, target lists and stored source review | Dungeon and boss reference catalog, complete loot sources and journal tools |
| `GatheringTracker` | Farming | Session Meter, farming history and local route suggestions | Shared gathering sessions and group aggregation |
| `GearQuestForever`, `GearQuestForever_HUNTER`, `GearQuestForever_ItemStats`, `GearQuestForever_Languages`, `GearQuestForever_MAGE`, `GearQuestForever_PALADIN`, `GearQuestForever_SHAMAN`, `GearQuestForever_WARRIOR` | Gear | Class Planner, bag upgrades and wishlist | Hunt database, trainer and source details, provider scoring and class packs |
| `HeadHunter` | PvP | Personal rivals, observed cooldowns and PvP results | Shared bounties and community features |
| `Immersion` | Quests | Quest Desk and turn-in readiness | Quest dialogue presentation and interaction flow |
| `Journey` | Quests | Quest Desk and World Atlas | World quest catalog and display |
| `Leatrix_Maps` | Map | World Atlas, coordinates and MRF Navigation | Native world-map styling, unexplored areas and map extensions |
| `Leatrix_Plus` | Utilities | Bag Desk, vendor review and independent MRF HUD | General quality-of-life switches, repair and inventory automation, frame utilities |
| `ls_Toasts` | Interface | Loot Receipt and MRF alerts | Other toast event categories and toast skins |
| `Narcissus`, `Narcissus_Achievements`, `Narcissus_BagFilter`, `Narcissus_Barbershop`, `Narcissus_Database_Item`, `Narcissus_Database_NPC`, `Narcissus_GamePad` | Interface | Bag Desk searches, item locations and Class Planner | Character presentation, achievements, merchant filters, barber and controller features |
| `OneForAll` | Utilities | Transit, recipe and talent data, wishlist, item locations and projects | Remaining modules, map and social tools, newer recipe differences |
| `OpenXP`, `OpenXP_Nav` | Quests | XP tracking, class readiness and MRF Navigation | Guide content, progression engine and multi-step navigation |
| `Overlord` | PvP | Personal tracking, targeting alerts and rival review | Guild and faction campaigns, shared war data and boards |
| `Questie`, `QuestieDB`, `QuestieTrace` | Quests | Quest Desk, watched goals, Atlas pins and Drop Explorer | Full quest data, objective map pins, trace contribution and mob/item corrections |
| `RareScanner` | Map | World Atlas and locally observed encounters | Rare detection, atlas data, alerts and collectibles |
| `RatingBuster`, `StatLogic` | Gear | Bag upgrades and customizable equipment priorities | Per-tooltip rating conversion and supported class/stat rules |
| `ShortestPathForever` | Travel | MRF Navigation, itinerary and destination routing | Road, flight, travel graphs and cross-map handoffs |
| `TellMeWhen`, `TellMeWhen_Options` | HUD | MRF alerts, targeting radar and known warning widgets | General configurable proc, aura and cooldown engine |
| `TomTom` | Travel | MRF Navigation and stored waypoints | External waypoint ingress, map pin integration and cross-zone arrow behavior |
| `WowUp`, `wowup_data_addon` | Maintenance | MRF Update Watch and this migration inventory | Desktop package discovery and installation |

## Migration order

1. Verify owned tools first. Route a recorded destination in MRF Navigation, price tracked items in Price Desk, and compare Vendor Lens, the watched quest view and Loot Receipt against the displays you currently use. Record client checks in /mrf consolidate.
2. Preserve user data before switching a provider. Capture market estimates, document gear targets and routes, and retain UI profiles and alert rules.
3. Replace dependency families together. Keep UI skins and libraries, boss packs, data packages and optional plugins while their remaining consumers need them.
4. Implement the major remaining functions in stages. Quest map and guide content, combat and encounter tracking, market scans and accounting, then shared PvP and gathering. Review source and redistribution terms, preserve settings, and validate each family in-game before retirement.

3.5.0 delivers the workbench and provider-free waypoint and pricing tools. This review covers all 73 enabled third-party folders. Full replacement of the remaining feature gaps is pending.
