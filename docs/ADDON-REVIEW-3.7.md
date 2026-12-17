# MRF 3.7.0 consolidation review

The live version is 3.6.0. The BetterVendorPrice replacement is active on the trial character. The settings matched after reload, the empty keep list carried over, and the Heavy Mageweave Bandage tooltip showed a full-stack value of 1 gold 20 silver. Splitting 19 bandages into stacks of 18 and 1, then running /bvp restack, restored the stack of 19 and freed one slot. The standalone is disabled on the trial character, and the four previously enabled alternate character lists still show it enabled. Full-bag alerts and the cheapest-slot highlight in MerathilisUI bags still need a client check. Follow [the 3.6.0 client checklist](../TESTING.md#360-live-package).

| Standalone | Decision | Evidence and gaps |
|---|---|---|
| TomTom v4.5.0-release | Keep for external arrow and map workflows | MRF now copies saved waypoints from the active TomTom profile and can read or place the client’s single map pin. Mastercraft’s Places code uses TomTom for arrow waypoints and falls back to the game's own waypoint. Journey calls TomTom waypoint APIs when its TomTom support is enabled. TomTom also provides multiple world map and minimap pins and its own arrow behavior. Test those workflows before a broader switch. |
| QuestieTrace 1.15.0 | Keep on the enabled profile | Saved capture consent remains granted. Cutover reads consent and capture state. |
| CozyFire | Keep | The installed addon marks campfire locations, reads relevant buffs and spellcasts, adds camp object tooltips and shares pins. Browser music and ambiance coverage do not supply these workflows. |
| ls_Toasts | Keep | Loot Receipt provides personal loot and goal progress. Toasts outside that workflow and its skin and placement settings still require coverage. |
| GatheringTracker | Keep for shared sessions | MRF handles personal session tracking. Group sharing and aggregation still require coverage. |

TomTom import copies validated map IDs, coordinates and labels from the running addon's current waypoint profile. MRF saves up to 250 bookmarks per character. Repeat import skips matching copies based on map, coordinates and label. The source profile and active third-party arrows remain available for comparison. MRF sets a client map pin only when requested.

## Live HUD reference

The Field Dock fits at the upper left, while the ammo and quiver strip sits with the player and pet frames. Three route cues competed for attention around the top and upper-right HUD, with a Journey detail panel at the lower right. Keep one primary direction visible and put secondary destinations behind a menu. Preserve the quest tracker’s lane below the minimap and move optional reward details into an on-demand view when possible.

The MerathilisUI bag window overlaps Questie, GearQuest, Journey and the right-side utility bar when open. Future placement checks should include the inventory-open state. The bag replacement’s cheapest-slot cue currently targets default bag frames. Verify the MerathilisUI slot identity and refresh path before adding its own cue.

The bandage tooltip showed the game’s stack sell price, several other addons’ unit prices and MRF’s full-stack value. Compact item tooltips should keep a coherent price summary and preserve detailed market or crafting information on demand. The live duplicate notices also flagged overlapping Auctionator and TradeSkillMaster auction windows and repeated quest icons across Questie, MerathilisUI and WindTools. Review those feature switches independently before disabling an addon that also supplies other tools.
