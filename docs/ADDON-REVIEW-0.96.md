# December 16 installed addon review

Live manifest timestamps identify nine gameplay addon families across 32 folders at 8:17 a.m. ET. WowUp also wrote its data addon, bringing the total to 33 folders. The versions below come from the live manifests. This review uses source and bundled release notes. In-game checks are listed separately in [TESTING.md](../TESTING.md).

| Installed package | Compatibility and reuse |
| --- | --- |
| BigWigs Forever v12.1.12 | The update covers encounter timer data. MRF Dungeon Prep stores written reminders and calls no BigWigs timers. Keep encounter timing in BigWigs, and check for duplicate alerts if another timer addon is enabled. |
| ForeverCore 1.18.12 | Local notes cover simulator macro interaction and Wago build selection. MRF has no direct calls. Shortest Path Forever lists ForeverCore as optional, so retest route start and cancel through MRF. |
| Forever Dungeon Journal 3.0.11 | GetItemSource, OpenItemSource, LocalizeDungeonName and /dj are present. MRF 0.96.0 uses the installed lookup to propose a manual update to an existing Wishlist source. The lookup supplies one indexed result. OpenItemSource may select an alternate source for the current dungeon, so a difference can represent multiple valid sources. |
| GearQuest Forever 1.4.9 | The batch includes ItemStats, Languages and nine class folders. GetTrackedEntries, GetEntriesByItemId, GetEntryInstructions and ScoreItemLinkStats are present. Check a known hunt and the score of a bag upgrade because a class or stat data change can affect the result without changing the API. |
| HunterGod 1.12.1 | MRF makes no runtime calls to HunterGod. Compare overlapping ammo, pet and tracking reminders on a Hunter before selecting which one should alert. |
| LittleWigs v12.1.33 | The base and expansion packages were updated. The Forever package still depends on the installed BigWigs folder. MRF has no timer integration. Keep scheduled dungeon warnings in LittleWigs. |
| Mastercraft 2.4.4 | The personal list still uses the player GUID and rows with id and want. The shared list is faction/server scoped, and Mastercraft can merge character lists when it reads the shared list. Fieldbook deliberately skips shared mode. A future read-only import could use the already saved side list after checking realm normalization and avoiding duplicate quantities. |
| NagHunter 1.3.2 | The local changelog adds duplicate detection across cooldown managers and class resource bars. MRF has no runtime integration. Its feature-level grouping is a useful model for an MRF overlap report, where players can choose which provider to keep for each HUD function. |
| OneForAll 6.17.0 | OpenTab and the character wishlist and craft queue shapes used by MRF remain present. Recipe quantities still differ from MRF's bundled catalog. TransportTimes matches the workspace copy on non-comment lines. The map dataset updates Fayran Elthas to 68.6, 44.1 on map 2482. MRF does not carry that landmark. |
| WowUp data addon 1.0.30 | Timestamp matches the batch. MRF has no runtime dependency on this metadata addon. |

## Recipe differences to validate

The installed OneForAll 6.17.0 and the pinned 6.14.0 input contain the same 2,191 recipe IDs. Names, yields or reagent IDs and quantities changed on 214 records. Tailoring accounts for 101, Leatherworking 35, Blacksmithing 32, Alchemy 26, Enchanting 17 and Engineering 3. Major Mana Potion changed from three Dreamfoil and two Icecap to two Dreamfoil and one Icecap. The newer Runecloth Bag row omits two reagents.

The 0.96.0 bundle retains the 6.14.0 catalog. Verify a sample from the affected professions against the Forever profession window before regenerating the recipe and output tables. Fieldbook and Workshop can currently estimate different material quantities from the newer OneForAll queue.

No update in this batch requires an MRF provider API change based on the inspected source. No third-party addon source, activation flags or accepted inventory baselines were edited.
