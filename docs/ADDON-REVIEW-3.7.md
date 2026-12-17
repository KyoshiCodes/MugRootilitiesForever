# MRF 3.7.0 consolidation review

The live version is 3.6.0. BetterVendorPrice remains the first one-character replacement trial. Check a partial stack, its full-stack price, the keep list, the preferred bag UI and a two-stack manual restack. Follow [the 3.6.0 client checklist](../TESTING.md#360-live-package).

| Standalone | Decision | Evidence and gaps |
|---|---|---|
| TomTom v4.5.0-release | Keep for external arrow and map workflows | MRF now copies saved waypoints from the active TomTom profile and can read or place the client’s single map pin. Mastercraft’s Places code uses TomTom for arrow waypoints and falls back to the game's own waypoint. Journey calls TomTom waypoint APIs when its TomTom support is enabled. TomTom also provides multiple world map and minimap pins and its own arrow behavior. Test those workflows before a broader switch. |
| QuestieTrace 1.15.0 | Keep on the enabled profile | Saved capture consent remains granted. Cutover reads consent and capture state. |
| CozyFire | Keep | The installed addon marks campfire locations, reads relevant buffs and spellcasts, adds camp object tooltips and shares pins. Browser music and ambiance coverage do not supply these workflows. |
| ls_Toasts | Keep | Loot Receipt provides personal loot and goal progress. Toasts outside that workflow and its skin and placement settings still require coverage. |
| GatheringTracker | Keep for shared sessions | MRF handles personal session tracking. Group sharing and aggregation still require coverage. |

TomTom import copies validated map IDs, coordinates and labels from the running addon's current waypoint profile. MRF saves up to 250 bookmarks per character. Repeat import skips matching copies based on map, coordinates and label. The source profile and active third-party arrows remain available for comparison. MRF sets a client map pin only when requested.
