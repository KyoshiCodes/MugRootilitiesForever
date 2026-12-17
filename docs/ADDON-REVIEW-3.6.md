# MRF 3.6.0 standalone replacement review

The 3.5.0 review groups 73 enabled folders into 30 families across the saved characters it inspected. This pass starts with two narrowly scoped disable trials. The live install is 3.5.0. Better Vendor Tools requires 3.6.0.

| Standalone | Decision | Evidence and verification needed |
|---|---|---|
| BetterVendorPrice 2.1.4 | Trial after staging on 3.6.0 | No installed TOC hard-requires it. The bundled adaptation includes the source behavior for sales tooltips, cheapest-slot highlights in default bags, full-bag chat, keep lists and partial-stack restacking. The saved profile had highlighting, full-stack prices, full-bag chat and automatic restacking enabled. MRF imports those flags and kept IDs. AuctionDB optionally checks for the standalone before showing its unit vendor price. MRF checks whether AuctionDB will supply that line and leaves the other vendor details to Better Vendor Tools. Compare the workflow with the actual bag UI and tooltip stack in the client. |
| QuestieTrace 1.15.0 | Keep for the enabled profile | The saved profile that enables Trace has granted collection consent. Trace can start capture automatically with consent. Questie declares it optional and checks for QuestieTraceAPI.v1 before offering capture features. No installed TOC hard-requires it. For characters without trace capture, verify map pins and the quest tracker after reloading with Questie and QuestieDB enabled. |
| TomTom | Keep where external waypoints are used | MRF Navigation covers destinations sent from MRF and a native heading HUD. External addon arrows and waypoints still need a workflow comparison. |
| GatheringTracker | Keep | MRF records gathering and session history. Existing pins, sharing and historical workflows still need coverage and migration checks. |
| Questie and QuestieDB | Keep | Quest and NPC data, map pins and quest tracking still support the broader workflow. |

Cutover reads the current character’s addon state and checks required dependencies of enabled addons. It holds a recommendation when it sees a required dependent or cannot determine the state. For QuestieTrace it also reads the addon’s capture and consent API. Staging changes the MRF module setting for that character and copies the standalone settings into MRF’s account data. The WoW addon switches are applied by the player.

Trial one standalone on one character at a time, following [the client checklist](../TESTING.md). Keep the standalone folders and settings available during testing. For rollback, re-enable the standalone and reload. With BetterVendorPrice loaded again, MRF defers to it. Repeat assessment per character before applying a broader change.
