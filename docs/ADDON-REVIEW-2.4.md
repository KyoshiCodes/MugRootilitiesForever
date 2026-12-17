# December 17 installed addon review

Compared live WoW Forever TOCs after the December 16 morning inventory. Where an earlier version is shown, it comes from the recorded December 16 review or the workspace snapshot. Fourteen gameplay addon families had newer versions. QuestieTrace was reinstalled or touched at the same version, and WowUp rewrote its generated metadata. This is a local source and changelog review. See the in-game smoke tests in [TESTING.md](../TESTING.md).

| Live package | MRF impact and reuse |
| --- | --- |
| Auctionator 360 | The v1 item-ID price signature still matches MRF Economy and Fieldbook. The bundled notes describe improved first-run initialization and price database saving. Retest one cached quote after closing the Auction House. |
| BigWigs Forever v12.1.14 | Bundled release notes cover timer updates. MRF does not consume BigWigs timers. Keep those encounters with BigWigs. |
| ForeverCore 1.18.13 | Tracker changes prioritize earlier sections when vertical space runs out. That ordering is a useful model for a future Field Dock with more optional rows. MRF calls Shortest Path Forever rather than ForeverCore directly. |
| GearQuest Forever 1.5.0 | Main, class, item-stat and language packages moved together. GetTrackedEntries, GetEntriesByItemId, GetEntryInstructions, ScoreItemLinkStats and ToggleCollapsed remain present. Comparison and generated data changed, so retest a tracked hunt and an item score. |
| HunterGod 1.12.3 | No direct MRF API call. Check shared pet reminders and map hints if both are in use. |
| LFG Forever 3.10.0 | The LFGFOREVER handler still toggles its window. MRF Dungeon Prep can continue to hand off to it. LFG now owns its own one-star player warning and fresh-run filters. Leave its group ratings with the group finder. |
| NagHunter 1.3.3 | Its new coordinate, map, price tooltip and buff overlap checks reinforce a feature-level view. MRF 2.4.0 adds its own HUD Overlap Review using installed provider status and MRF module state. |
| Overlord 2.9.1 | Adds local code for shared faction lifetime HK boards and side-board synchronization. MRF PvP continues to gather personal records independently. The side-by-side presentation is a candidate for local-only PvP comparison. |
| Questie 12.21.0 | The questie tracker command still dispatches to QuestieTracker:Toggle. Check the Field Dock shortcut with the new tracker build. |
| QuestieDB 1.1.15 | Item.npcDrops and GetAllIds remain in the shipped interface. Updated quest XP, objectives and drop-source corrections can flow into existing lookups. Retest a known item and rebuild the optional Drop Explorer index if already built in the current session. |
| RareScanner 1.60.1.23 | Source changes include map and minimap markers, tooltips and recent data. MRF has no direct dependency. The clickable icon-to-detail approach fits World Atlas. |
| RestedXP Guides v4.11.44 | The rxp toggle handler remains present. The release hides EmergencyActions on Forever where client health values cannot be used for those thresholds. Keep the guide toggle and leave health alerts to existing supported MRF features. |
| Scrap 12.1.14 | Main, configuration and merchant packages updated. The main diff includes merchant learning and supporting libraries. MRF's supply and merchant review does not call Scrap. |
| Sentinel Hunter Tools 1.7.81 | The notes add an opt-in Serpent Sting refresh warning for target and focus. MRF makes no direct calls to Sentinel. Keep its warning if you use it. A future MRF version could evaluate a read-only timer with verified Forever aura access. |
| QuestieTrace 1.15.0 | Compared Lua, XML, TOC and Markdown files match the workspace. The manifest timestamp alone does not indicate a code change. |
| WowUp data addon 1.0.30 | Only generated data.lua differed from the workspace. MRF does not use this metadata. |

The checked provider entry points show no source-level break. GearQuest output, the Questie tracker, the QuestieDB index, group finder navigation and Auctionator quotes still need client checks.
