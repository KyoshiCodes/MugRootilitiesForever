# Mug Rootilities Forever · credits and sources

MRF 3.9.0 · GPL-3.0-only. The full license is in [COPYING.txt](Modules/HunterForever/COPYING.txt). Upstream notices and additional attribution terms travel with the source.

The MRF Hunter name identifies the adapted Hunter Forever toolkit. Field Dock, ElvUI Layout, Class Companion, Guide & Travel, Appearance and Guild Discord are MRF additions. [HunterGod](https://www.curseforge.com/wow/addons/huntergod) inspired the tracking status and vendor shortcut. ElvUI, MerathilisUI, OpenXP, Shortest Path Forever and LFGForever are optional integrations. Their code, guide text and player profiles are not distributed in this package.

Quest Desk is original MRF code. The local OpenXP quest reader and Shortest Path Forever quest destination logic informed compatibility checks for legacy log entries and map points. No guide content or quest database is bundled with Quest Desk.

**Data from ForeverDB.net (https://foreverdb.net)**

| Module | Source | What changed |
|---|---|---|
| Hunter Forever | Memarised, Hunter Forever 1.8.15, copyright 2026, GPL-3.0-only | Included the Lua modules, localized strings and data. Adapted initialization, saved settings and slash dispatch to the MRF registry. See [LICENSE](Modules/HunterForever/LICENSE.txt) and [NOTICE](Modules/HunterForever/NOTICE.txt), including ForeverDB and CMaNGOS credits. |
| Hunter Field Bar | MRF project, using Hunter Forever’s HUD, inventory and range functions | Adds the combined display, equipped textures and bag recognition. HunterAmmoForever and HunterGod informed the feature selection. |
| Fieldbook | MRF project | Goals, solo inventory deltas, watched quests and optional links to other installed addons. |
| Recipe Planner | Smoergi, OneForAll 6.14.0, GPL-3.0-or-later | Rebuilt the eight Data/Professions catalogs and Data/Smelting.lua into 2,191 compact rows of names, yields, IDs and quantities. The original catalog sources include the Forever client data and ProfessionDB / LibProfessionDB by Pimptasty. Included [license](Modules/Fieldbook/LICENSE.txt) and [upstream notices](Modules/Fieldbook/THIRD_PARTY_LICENSES.txt). Those notices also cover upstream features omitted here. |
| Loot Journal | MRF project | Local loot-window observations, manual marks and optional TomTom handoff. |
| Vendor Lens and Trail Coordinates | MRF project | Original implementations using client APIs. Better Vendor Price and Leatrix tools inspired these use cases. |
| Better Vendor Tools | MooreaTV, BetterVendorPrice v2.1.4, LGPL v3 | Adapts configuration, bag cues, keep list, tooltips and restacking into MRF. See [source and integration notes](Modules/BetterVendorPrice/README.md) and the bundled [GPL](Modules/BetterVendorPrice/COPYING) and [LGPL](Modules/BetterVendorPrice/COPYING.LESSER) texts. |

OneForAll, Mastercraft, GearQuestForever, QuestieDB, Auctionator and TomTom can supply data or services at runtime. They stay separate installations. No client art is packaged. The game supplies inventory textures and interface icons.

## 0.29.0 additions

Quest Rewards uses the game's reward APIs and MRF's existing stat model. GearQuest Forever's item indicator and Questie's reward event handler informed the compatibility checks. Details recap reads segments through Details' in-client API. PvP Objectives uses client widget visualization APIs, with Capping by Funkeh as a compatibility reference for supported widget types. This release bundles no third-party code or data for those tools.

## 0.28.0 additions

Loot Receipt is original MRF code. Yuyuli’s Speedy AutoLoot informed the compact display. The module uses the client’s localized personal-loot messages, MRF’s Goal and Bag Desk sources, and the game’s item icons and tooltips. No upstream loot code or display assets are bundled.

## 0.27.0 additions

Itinerary is original MRF code using Shortest Path Forever’s published in-client NavigateRoute and JourneyState interfaces. It reuses MRF atlas points, recorded circuits, transit references and manual merchant snapshots. Questie and Leatrix Maps informed the map workflow review. Their quest data, map assets and routing code are outside this distribution.

## 0.26.0 additions

Supply Run is original MRF code. Mastercraft’s merchant material estimates and OneForAll’s Craft List informed the merchant price and bundle checks. The panel reuses MRF’s saved stock, farm records and World atlas. No upstream code or vendor catalog is bundled.

## 0.25.0 additions

Bag Desk is original MRF code. MooreaTV’s Better Vendor Price informed the Keep list and partial-stack analysis. Peterodox’s Narcissus Bag Filter informed inventory search. MRF uses the game’s bag and item APIs and its own Fieldbook, Stock and Meter data. Neither addon’s code or assets are bundled.

## 0.6.0 additions

Talent Tree uses the same attributed reference as Class Planner. The game supplies its art and spell icons. OneForAll’s TalentPlanner.lua provided a reference for the game texture names. Drop Explorer reads the installed LibQuestieDB Item API on request. Its reverse index exists only in memory. GearQuestForever optionally supplies eligibility checks and weighted scores. PvP Watch reads the client’s scoreboard. Details and Capping informed compatibility checks.

## 0.5.1 additions

Data from talentsforever.com (https://talentsforever.com), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The planner wraps the December 8 layout, prerequisites and aliases from OneForAll TalentData.lua and spell mappings from TalentSpellIDs.lua by Smoergi. It selects the current class and overlays client ranks. The [upstream notices](Modules/Fieldbook/THIRD_PARTY_LICENSES.txt) remain included. SentinelHunterTools and OneForAll provided local compatibility examples.

Media/MRF.tga was converted from the project owner’s supplied Mug Root Beer Forever artwork for in-game branding. No ownership of third-party marks is claimed.

## 0.5.0 additions

* Transit Board uses the loop values from Azeroth Tripview 1.16.3 by Cloverdev, copyright 2026, GPL-3.0, via Smoergi’s OneForAll 6.14.0. Timetable.lua adapts OneForAll Data/TransportTimes.lua and the transport subset of Data/MapLandmarks.lua. See the [Azeroth Tripview attribution](Modules/Fieldbook/THIRD_PARTY_LICENSES.txt) and [GPL](Modules/Fieldbook/LICENSE.txt). The board and strip are MRF implementations.
* HeadHunter by Vati and Overlord informed local opponent tracking and the separation of honorable kills from final blows. Their code, bounty records and networks are excluded. OneForAll’s run tracker informed the event choices for the Session Meter.
* Class Planner reuses the embedded hunter care routines. GearQuestForever remains optional for tracked hunts and gear weights. Session Meter reads optional LibQuestieDB drop matches at runtime. No QuestieDB catalog is bundled.

The 0.7.0 solo talent sequences are original MRF suggestions checked against the existing attributed Forever catalog. Farming recommendations use this character’s saved observations and optional Fieldbook goals. Navigation uses the installed Shortest Path provider.

0.8.0 extends original suggestions to all nine classes using the same Forever catalog. Enchant suggestions link to the existing OneForAll recipe index. Prices use Auctionator at runtime. GearQuestForever and QuestieDB can supply item sources. The dashboard, PvP analysis, route ordering and map controls are original MRF code.

0.9.0 adds original MRF interfaces and local observations. Potion IDs and level thresholds were checked against the installed OneForAll FirstAid and Alchemy data. The encounter checklist references DBM-Party-Vanilla modules for Gnomeregan, Scarlet Monastery, Razorfen Downs and Maraudon and the LittleWigs_Forever Pyroguard Emberseer warmup. No boss modules are bundled. Auctionator remains optional for cached item values.

## PvP and music

HeadHunter's ForeverDeaths.lua informed the death recap field checks. MRF uses its own result tracking and has no HeadHunter dependency. See [Forever recap data](https://wowaddons.gg/forever-api/C_DeathRecap). The optional external player uses [YouTube embeds](https://developers.google.com/youtube/player_parameters).

## 0.14.0 crafting desk

Outputs.lua maps 2,021 spell IDs to output item IDs from Smoergi's OneForAll 6.14.0 profession and smelting data under GPL-3.0-or-later. See the existing Recipe Planner attribution and notices. The 170 entries without a positive output ID have no sale estimate. The installed 6.15.0 source comparison found only a comment change among the 13 checked OneForAll inputs.

## Feature selection

The [WoW Forever community discussion](https://www.reddit.com/r/wowforever/comments/1xjj541/top_10_addons/) highlights quest, auction and map conveniences. [WowUp’s downloaded addons](https://wowup.io/addons) includes Better Vendor Price. The [Leatrix Plus listing](https://www.curseforge.com/wow/addons/leatrix-plus) describes a popular modular toolkit and lists All Rights Reserved. Its code is not part of MRF. These are discovery signals across different audiences, not a ranking of Forever-only users.

## 4.0 seasonal Mug crests

MRF’s seasonal tankards are original fantasy artwork generated for this project with OpenAI’s built-in image tool. The brief used a transparent four-quadrant sprite sheet with an amber pumpkin tankard, a snow-capped pine tankard, a painted Easter egg tankard with rabbit ears, and a copper Midsummer bonfire tankard. Each crest was exported as a transparent 128×128 TGA for the WoW client.

The game assets are `Media/Seasons/halloween.tga`, `winter.tga`, `spring.tga`, and `summer.tga`. The source sprite sheet is saved locally at D:/AddOns/_Reserve/Gemini-4.0/Seasonal-Mug-Art.png.

## 4.5 disenchant estimates

Disenchant estimates use the public classic yield brackets documented on the [Warcraft Wiki disenchanting tables](https://warcraft.wiki.gg/wiki/Disenchanting_tables), which are published under Creative Commons Attribution-ShareAlike 4.0. Expected quantities use an even split of each published range. Mastercraft’s disenchant comparison informed the decision to show that value beside vendor and auction figures. TradeSkillMaster’s market-value idea informed the optional `DBMarket` fallback. No Mastercraft, TradeSkillMaster, or Auctionator disenchant code or data files are included. MRF prices materials from its own quote path first.

## 4.1 Tavern scenes

OpenAI’s built-in image tool generated the Frost-Forged Tavern interior, four seasonal variants and a sheet of holiday accents from original MRF art prompts. The backgrounds use dark centers and concentrate detail along the edges. The runtime files in `Media/Tavern` are five 512×256 backgrounds and a 512×512 transparent motion atlas. The source sheets are kept in D:/AddOns/_Reserve/MRF-4.1-Art.

