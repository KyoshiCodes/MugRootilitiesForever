# MRF handoff · 2026-12-12 · Codex

## Checkpoint

0.53.0 is live with a verified 0.52.0 backup. Keep 0.54.0 separate until requested.

0.54.0 adds /mrf bag locations, a bag filter, and a Shift-click drill-down from Carried. Highlighting uses an MRF-owned mouse-transparent frame and verifies the bag, slot, item ID and known stack link. The native and ElvUI button lookup was checked against installed addon source. The merchant locator shares the outline visual. No inventory pickup, move, sale or restack calls are used. Exercise real bag frame visibility, relocation and filter interactions with TESTING.md.

0.53.0 adds /mrf dungeon prep and a Dungeons view in Class Field Guide. The buttons call the optional LFG Forever and Forever Dungeon Journal slash handlers. Known dungeon names in a party or raid instance use the corresponding verified journal alias. If a provider is missing or blocked during combat the guide stays open. Compare the nine revised packages, saved activation evidence and reuse candidates in [ADDON-REVIEW-0.53.md](ADDON-REVIEW-0.53.md). Test live provider handoff, the dungeon tracker and the normal journal fallback using TESTING.md.

0.52.0 adds /mrf run compare live, a Session Meter right-click shortcut, and the pending run in Select runs. Comparisons read measured active time from Session Meter. The suggested reference favors a same-tag session of at least one minute. The active comparison updates from the existing meter ticker. The same run stays selected as it pauses, resumes, or becomes a saved run. Test live rendering, loot, zone transitions and retention with TESTING.md.

0.51.0 adds /mrf run compare and a Compare run shortcut in the Run Journal editor. The comparison suggests an earlier tagged match when possible and keeps manual choices in memory. The rate mode is saved per character. Summary and Loot show A minus B, with hourly values only for at least 60 active seconds. Loot sums personal receipts by item ID. Zones uses the shared Farm Zones attribution and keeps older ambiguous sessions out. Verify live layout, item links and changing run selections using TESTING.md.

0.50.0 adds /mrf run journal. Search saved runs by title, tag, notes or recorded location, then edit the title, farm tag and multiline notes. Search and filters are local to the open game session. Journal fields save on the run itself, and the existing export format stays compatible. Start tagged run copies the saved tag into a new active recording and refuses to replace a pending session. Test the native edit boxes, scroll frame and reload with TESTING.md.

0.49.0 adds a Recent visit option in /mrf pace. Runtime checkpoints every ten seconds retain at most the five-minute window plus a small margin. Rates use actual sampled duration in the same visit and require a minute of evidence. The window resets when a zone transition makes attribution uncertain or when recording resumes. Pausing freezes the view and hides ETAs. Pinned material receipts use independent matching checkpoints. The optional Zone pace HUD follows the chosen window. Verify continued play, zone changes and HUD layout with TESTING.md.

0.48.0 adds /mrf pace. It reads the current or paused Session Meter run and uses the measured bucket for its latest zone. Hourly rates need 60 seconds of measured time, and estimates require an active run and a positive relevant rate. Paused, maximum-level and unavailable bag data receive their own states. The pane can pin one material per character and compare against saved Farm Zones data. Meter display can reuse the existing Session Meter HUD for a compact zone view. Verify actual XP changes, receipt counts and HUD layout with TESTING.md.

0.47.0 records measured zone portions in Session Meter. A time interval is assigned to a zone only when its samples bracket the same known zone without a transition. XP and gold deltas that span a transition or a missing baseline across zones remain unassigned. Pause time is excluded. The new Zones tab reports known portions, transition totals and any pre-upgrade prefix. Farm Zones uses at least one minute of active measured time per zone per run, combines repeat visits, and subtracts earlier receipts from resumed pre-upgrade runs. Legacy full-session inference still works. Check live zone events and multi-zone reconciliation with TESTING.md.

0.46.0 adds /mrf farm zones. Session Meter records the zone when starting or resuming a run and flags a run if it sees more than one zone during active recording. Farm Zones infers a single zone for older runs only if their receipt and enemy evidence agrees. It uses total gains divided by time for runs of at least one minute. Material rates include sessions in that zone with zero receipts for the selected item and never add attributed enemy drops a second time. Entry points include the Dashboard, Field Dock and Supply Run. Verify actual leveling sessions, zone transitions, and map placement in the Forever client using TESTING.md.

0.45.0 attaches a locator to live quoted rows in Trip Shopping and the Merchant HUD. It rechecks the matching vendor, the live offer and the Buy tab. Outside combat, it can turn to the chosen merchant page and outline the safely identified item button. The locator does not buy or click vendor items. Without a confirmed button it prints the page number. Hide filled is a persisted checklist filter. Verify native and ElvUI grid paging and normal merchant click behavior in the Forever client using TESTING.md.

0.44.0 adds the opt-in Merchant HUD through /mrf trip shopping hud. It matches the open merchant by name, map and position against shopping stops on the active itinerary. The full checklist and strip share a per-refresh quote model, which reads the offer list only if a matching merchant is needed. Up to three goals are shown, with a partial quote or gold shortfall when applicable. Close or change merchants and change active itineraries to verify visibility. Check default adjacency to the WoW merchant window and saved position in the Forever client using TESTING.md.

0.43.0 adds compact class and level rows to PvP Watch and Threat Radar. Set zero to three attack rows under HUD Alerts. The scan reuses the unit tokens, reads each visible opponent by GUID and merges targeting from alternate tokens before writing threat history or choosing the HUD rows. Harmful effects retain their own line. Trip Tasks now checks route availability in its preview, including combat, provider loading and ownership. Test PvP icons, HUD layout and the Shortest Path status transitions in the Forever client using TESTING.md.

0.42.0 adds /mrf trip route and a Route tab in Trip Tasks. The preview groups exact map coordinates, follows itinerary order by default and offers current-map priority plus optional check stops. Ready turn-ins and supply shortages can be routed after a prior visit. Failed or in-progress quest turn-ins remain off the routing list. Clicking Start tasks recomputes the preview and uses the existing owner-scoped route machinery. Verified arrivals can mark all grouped stops visited. Quest and supply evidence still drives task completion separately. Verify the grouped routes, arrival callbacks and visual layout in the Forever client using TESTING.md.

0.41.0 adds Open tasks to /mrf itinerary hud. The existing travel strip can display the next unresolved quest or supply stop, task counts, and completed fraction. Preference for current map or itinerary order is saved with the HUD. The list and HUD share one task snapshot routine. Bag, quest and zone events refresh task mode, and its five-second fallback catches local setting changes that have no client event. Left-click opens Trip Tasks. Shift-click uses the existing directions path and its route ownership guard. Retest visibility, layout and routing in the Forever client using TESTING.md.

0.40.0 adds /mrf trip tasks and independent progress for itinerary turn-ins and supply goals. Quest stops created from ready reward plans save their quest IDs. QUEST_TURNED_IN records completion on matching saved stops, including inactive trips. Requeue a ready quest to clear a prior turn-in on that stop. The live view also checks the current quest log and client completion flags. Supply status uses shared Bag Desk goal counts and can reopen when carried stock falls. Missing evidence shows as Check. The Open list and map include unresolved tasks even when their travel stops are visited. Legacy stops appear in All stops. Verify the live quest events, map and theme layout in TESTING.md.

0.39.0 adds /mrf trip shopping and a saved shopping snapshot on itinerary vendor stops created or updated by Errands. Requeueing the same vendor replaces its shopping snapshot and keeps its visit state and place in the itinerary. Live quotes require the merchant name, map and recorded location to match. They use carried item counts from current Bag Desk goals, available coin offers and current gold. Shopping can be opened from All Tools, a Field Dock slot or a vendor row in Itinerary Progress. Verify actual merchant timing, counts and visual layout in TESTING.md.

0.38.0 adds /mrf errands, available from All Tools and as a configurable Field Dock shortcut. Errands combines Quest Rewards, Bag Desk, Supply Run, account stock and the active Itinerary. It shows what still needs sourcing, prefers qualifying saved merchants on the current map, and stages each vendor once across multiple supply goals. Itinerary batching reports which requested stops were saved or already present, so Errands retains only overflow. Staging lasts for the current login. Test the command, vendor estimates and the layout in the Forever client using TESTING.md.

0.37.0 adds a Battle Reports comparison tab and /mrf matchcompare. Persisted settings live under MRFCharacter.pvp.compare. The sample is earlier saved matches only. Timed rates use the combined valid duration for each metric. Use TESTING.md to check actual match scores and visual layout.

0.36.0 reuses saved match rows for a temporary post-match HUD and /mrf lastmatch. PvP.lua runs zone cleanup and distinguishes same-map repeat matches from repeated scoreboard events. Test actual exit order, result attribution and HUD legibility with TESTING.md.

0.35.0 extends KillDeathHUD.lua with a separate match counter set and modes. PvP.lua exposes the existing score reader and guards ambiguous legacy names. Test scoreboard updates, missing fields and arena/battleground transitions in WoW using TESTING.md.

0.34.0 adds KillDeathHUD.lua after PvPStats.lua. The overlay uses PvPStats scopes, existing attribution and event-driven updates. It starts off and uses a transparent background. MRFCharacter.kdHUD stores choices. Itinerary names live in MRFCharacter.itinerary.names. Test real combat and visual legibility with TESTING.md.

0.33.0 adds a lazily-created itinerary HUD with an opt-in one-second ticker. Active route mode scopes guidance to MRF. Saved trip mode also shows manual next stops. Reload-restored routes cannot identify the original saved list. Use TESTING.md to check actual ETA, layout and route changes in WoW.

0.32.0 adds visited flags to itinerary stops and an optional Shortest Path observer scoped to a submitted in-session route. Progress supports manual visit markers, resume and reset. Real callback coordinates and visual map behavior should be checked using TESTING.md.

0.31.0 connects QuestRewards.lua, Quests.lua and Itinerary.lua. Planned turn-ins reuse the active quest log and a visible quest map pin. Batches preserve itinerary entries and skip duplicates up to 12 stops, with current-zone entries first. Verify actual client map pin availability with TESTING.md.

0.30.0 extends Quest Rewards and Gear. MRFCharacter.rewardPlan holds picks and turn-in shortcut settings. Weapon scoring compares stat totals only. Two-hand comparisons use both occupied slots, and off-hand comparisons require a compatible main hand. Live tests should check the prompt with actual quest events and both appearances.

0.29.0 adds QuestRewards.lua under Class Planner and PvPProviders.lua under PvP. Quest rewards use supported stat deltas. Details recap reads provider segments separately from MRF combat. Objectives reads the client top-center set while visible. Use TESTING.md for real client API checks.

0.28.0 adds LootReceipt.lua and shares the localized personal loot parser with Meter. The overlay starts off with a tracked-only option. Counts refresh from real bag state. Tests cover line IDs, burst collection, history, goals and interaction with a running Meter. Use TESTING.md for live placement, visual styling and bag update order. The audit recommends quest reward comparison next.

0.27.0 adds Itinerary.lua within Guide & Travel. MRFCharacter.itinerary stores three 12-stop lists. The active request uses a separate MRF Itinerary owner and checks JourneyState before NavigateRoute. The test suite verifies multiple maps, start selection, cancellation ownership and atlas shortcuts. See TESTING.md for a live provider check. The workspace addon audit compares installed integrations and future borrowing candidates.

0.26.0 adds SupplyRun.lua within Bag Desk. MRFCharacter.supplyRun stores manually saved coin offers and vendor positions. Current estimates use the open merchant and full bundles. Tests cover closing the merchant, limited stock and extended costs, both API shapes, atlas pins, saved alts/bank fallbacks and disabled optional modules. Validate actual merchant behavior and appearance with TESTING.md. Companion stays at 0.24.0.

0.25.0 adds the Bag Desk module via Pack.lua. MRFCharacter.pack holds keep flags and supply targets. Stock and Forecast treat those as minimums. The module reads the client bags and registers throttled visible-panel refresh. Better Vendor Price and Narcissus Bag Filter informed feature selection. Verify tooltips, stacking advice and bag event behavior in the live client using TESTING.md. Companion stays at 0.24.0.

0.24.0 supports MRF24 merge batches for Pending and Needs attention. MRF22 remains a full replacement and MRF23 remains the response format. Status filters in WoW do not change result exports. Automated tests cover both import modes, retention, changed fingerprints, export while filtered, and the desktop clipboard. Test actual gameplay with TESTING.md.

0.23.0 adds in-game export and desktop import for provider results. The desktop retains one latest matching result per provider, stored privately in companion-local.json. The game retains its own list per character. Tests cover clipboard transfer, reopen and stale results. Verify with real providers using TESTING.md.

0.22.0 adds a provider checklist copied from Companion into /mrf provider review. Reviews are per character and keyed by imported provider version and file fingerprint. The normal workspace desktop launcher remains at the verified 0.21.0. Development desktop source lives in this checkout. Validate real check imports and provider actions with TESTING.md.

0.21.0 adds a Providers tab and durable desktop update baseline. December 13 scan found 50 changed folders including MRF across 188 installed folders, with no missing third-party requirements. Tracked OneForAll changes were comment-only and HunterForever inputs matched. Check real provider behavior using TESTING.md. Do not commit the local inventory or generated report.

0.20.0 shares the Dashboard, Field Desk, Adventure Hub and Operations frame through Shared.lua. OverviewReports.lua handles wealth snapshots, farming forecasts, battleground statistics, combat timelines and initialization timings. Widget presets store one undo in MRFCharacter. Verify panel scale and Escape, client bank-bag IDs and existing saved data with TESTING.md. Companion stays at 0.19.0.

0.19.0 adds Center.lua and Reports.lua under Dashboard. Main bank scans and equipped slots extend MRFAccount.roster. PvP report IDs associate new encounters with retained full reports. Heatmaps use local gathering observations. Transfer lists are advisory only. Companion 0.19.0 adds anonymous local drafts, session trends and maintenance filters. Verify real bank events and container IDs, item cache, report links, map pins and desktop layout with TESTING.md. No Discord send is required. Do not commit local inventory, snapshots or credentials.

0.18.0 adds Modules/Hub.lua and Harvest.lua after FieldDesk under Dashboard. Account snapshots use MRFAccount.roster by character and realm. MRFCharacter.hub stores recording options, targets and gathering positions. Meter tags fresh runs only. Keep SavedVariables private. Verify real bag reads at logout, gathering spell IDs, map threshold, gear caching and auction coverage using TESTING.md. Existing external providers remain installed. Companion stays at 0.16.0.

0.17.0 adds Modules/FieldDesk.lua under Dashboard. MRFCharacter.desk stores checklist dates, skill baselines, rival selection, reminder preferences, circuits and cursors. World forwards shift-clicks. PvP sends first sighting events. Workshop provides its session fee and plan. Shared.lua draws active tab accents. Verify appearance, original-client combat flags, live coordinates, real inventory and prices using TESTING.md. Companion stays at 0.16.0.

0.16.0 adds Character.lua (Dashboard), World.lua (shared map renderer, opt-in merchant visits), Workshop.lua (meter, uses Fieldbook and captured quotes), PvP and Battle rival summaries and charts.py in Companion. Keep companion-local.json private. Validate real world pins, professions, actual rival cast sequences and auction quotes with TESTING.md. Build through _Reserve/build_mrf.py. The Lua tests require lupa with lua51. No new external dependencies.

0.15.0 uses QuickDock.lua inside the existing Field Dock. Battle.lua consumes stored matches and Scout observations. Shopping combines Fieldbook recipes and meter.shopping targets. Routes gets a snapshot of missing items. Companion panels.py and library.py import totals, store private snapshots and acknowledgment keys, and gate optional standalone parking. Never commit local data. No live retirement performed. Run MRF-Tools/test_tools.py for temporary folder tests and the Lua suites for addon regressions. Validate appearance, shopping data, scoreboard and real casting events next.

0.14.0 adds Craft.lua, Outputs.lua and Progress.lua. Price watches live in meter.watches and trigger on captures. Trend windows filter before counting. Roadmap uses the selected leveling path and gear data. Use _Reserve/build_outputs.py --check with the original OneForAll/Data workspace files and lupa to verify 2,021 output IDs. The bundled table remains available without upstream sources. The 6.15.0 installed inputs matched 6.14.0 except a map revision comment. MRF Companion uses both sibling folders. Keep local scan results and tokens private. Test actual auction quotes, talent ranks, combat observations and playback next.

0.13.0 uses Review.lua for account baselines and class recommendations. Radar shares the PvP sample loop. Economy compares repeat farms. Intel adds milestone progress and alerts. Guild stores per-character bookmarks. [Desktop tools](../MRF-Tools/README.md) run independently. Never commit generated inventories, Discord details or credentials. Reconfirm versions and update sources.json only after source review. Run python -B MRF-Tools/test_tools.py as well as existing Lua tests. Next validate live UI and optional bot permissions. API key and authenticated bot calls were simulated. No other addons were disabled.

0.12.0 adds Intel.lua. PvPStats records numeric map positions for new results and per-rival unanswered deaths. FarmMap shares one overlay between farming and PvP. Combined fight lines retain up to 60 observations. MRFCharacter.milestones tracks first observation on login, level changes, confirmed results and run archival. The browser player keeps the iframe when toggling compact mode. Test map pins, real death recaps and playback next. No other addons have been retired.

0.11.0 adds Modules/PvPStats.lua under the PvP switch. MRFCharacter.pvp.stats retains totals and a bounded history. Profiles store duel results. Only personal PARTY_KILL and fresh player recap hits count. Test actual Forever timestamps, overkill and GUID availability in both environments before considering addon retirement. Module pagination now adapts to 22 modules. Music.lua stores character links. The independent MRF-Music loopback server serves only three static files. No game access. Offline browser tests exclude real playback. See [test steps](../TESTING.md).

## Earlier 0.10.0 checkpoint

0.9.0 is installed. All 72 backup files match 0.8.0, and all 77 installed files match 0.9.0. No other addons or character settings were changed. Live visual validation remains outstanding.

The workspace has advanced to 0.10.0 for separate testing. Runs.lua uses the meter switch and shares the saved array with Meter.lua. New fields are meter.limit, farm, protected and savedAt. A full protected library keeps the incoming session paused. Undo is local to this login. One-minute minimum, observed single enemy zone or explicit tag, and active-time weighting govern comparisons. The export contains manual tab-separated pages. Do not interpret sample sizes or observed ranges as a guarantee. Verify Ctrl+C, multi-part pasting and retained state with the [test guide](../TESTING.md). Keep 0.9.0 live until an upgrade is requested.

## 0.9.0

0.9.0 is ready for [client testing](../TESTING.md). Editor.lua registers widget adapters before module initialization. The registry now fills three pages of seven. Add pagination before expanding that list. Regenerate the embedded hunter bar with _Reserve/build_mrf.py. The editor only filters requested visibility. Command.lua reads PvP.lua reports and keeps up to 60 events for each of the latest 30 fights. Economy.lua samples Auctionator by request and consumes new Meter.lua receipt cells. FarmMap.lua reuses the same pins. FieldGuide.lua reads the selected preview role. Audit.lua reports runtime load state without changing it.

The local workspace audit covers all live directories. Keep the personal addon list and saved data out of Git. No enabled addon was judged a universal replacement candidate. Preserve specialist gathering, vendor, boss, PvP and scan features unless individually tested. Verify HUD drag at different scales, crowd-control event coverage, localized ability names, market cache freshness and map zoom. Automated Lua tests cover the editor, all nine guides, sampling, heat aggregation, report deduplication and audit navigation. The new screens remain unverified in the live client.

## 0.8.0

0.8.0 is ready for [client testing](../TESTING.md). Start at /mrf home → Layout. The same 20 module switches apply. Paths.lua contains new class and role sequences, with the original three solo paths in Builds.lua. Keep role ordering stable because buildIndex selects a preview and guideIndex identifies the imported sequence. Gear.lua reads gearAuto separately from manual priority. Dashboard.lua uses per-character layouts with ordered and hidden keys. Scout.lua retains casts in memory and keeps pvp.sound preferences. Routes.lua reads live Auctionator prices and FarmMap.lua owns temporary canvas pins. No saved variable reset is required.

Lua tests cover 969 rank steps, both trainer result formats, layouts, enchants, gear, warning throttling, missing scoreboard data, farm estimates, map clicks and legacy records. Verify trainer filtering, actual cooldown availability, sound preferences, zoom alignment and GearQuest instructions in game. Keep personal data out of version control.

## Earlier checkpoints

0.7.0 is ready for [client testing](../TESTING.md). Start at /mrf home. Dashboard.lua registers home and alerts. Builds.lua uses the plan switch and adds a separate Guide target table. Routes.lua reads saved meter runs with optional mob map, x, y and at fields. PvP.lua bounds each local rival to 12 recent encounters and records per-fight focus only with alerts enabled. Existing saved records need no reset. Automated Lua tests cover all 153 steps, isolated import, favorites, repeated focus, note editing, route ranking, unmapped stops, snooze and disabled paths. Confirm visual layout, real talent data, PvP visibility and provider behavior on Forever. No real gameplay simulated by the client yet for this milestone.

The player confirmed 0.5.0 loads but reported missing talent data. Version 0.5.1 adds active trait, specialization and legacy readers and an attributed planning catalog. Confirm /mrf talentcheck in the client. Unknowns are marked and the plan never spends points. Start with [the checklist](../TESTING.md). Record client build, role, active modules, UI scale, observed behavior and any exact Lua error. Preserve character data. Never replace an existing local GuildSnapshot.lua with a packaged template during an update.

Version 0.6.0 builds on 0.5.1. Automated checks cover all nine talent layouts, grid/list plan sharing, undo, weaker-ring comparison, session naming, drop indexing and cancellation, combat pauses, goal creation, fight timelines and repeated scoreboard updates. In-game confirmation remains outstanding.

## History

* 0.1 brought Hunter Forever and Fieldbook into one registry with independent character switches. The hunter bar gained ammo and quiver imagery. The goal tools merge recipes and inventory needs.
* 0.2 added class and activity previews, guide progress, route handoff, appearance, Discord links and local widget count. 0.2.1 fixed crowded tracking text and added recipe search, quantity, removal and undo.
* 0.3 added Field Dock and the reversible ElvUI utility and pet bar layout. Preserve the gap for the cast bar. Applying a layout requires the player to click Apply.
* 0.4 added Quest Desk with filters, pinning, map routes and session leveling estimates.
* 0.5 adds Class Planner, Transit Board, PvP Watch and Session Meter. Three pages now use the same staging and reload flow. Voice snapshots list public channels with aggregate visible counts. See the [feature guide](../MugRootilitiesForever/README.md) for controls and limitations.

* 0.5.1 adds /mrf talents, /mrf talentcheck, per-tree totals, target review, prerequisite hints, automatic refresh and Media/MRF.tga. Check actual point counts and logo orientation at first login. The class reference lives in Modules/TalentReference.lua. Keep CC BY attribution and aliases intact.

* 0.6.0 adds Modules/TalentTree.lua and Gear.lua under plan, plus Drops.lua under meter. Talent reference rows retain their column, tier and a spell ID hint. The grid and list share M.targetRanks and M.requirements. MRFCharacter.gearPriority holds the chosen stat. PvP Watch stores the latest 30 combat windows and 30 team results. Current meter records support a custom title. The optional QuestieDB reverse index runs in batches of up to 100 items with a time budget when profiling is available. No provider rows enter SavedVariables.

## Ownership and dependencies

Registry.lua defines module order, conflicts, parents and dispatch. Start.lua initializes missing per-character defaults, handles migration and installs slash commands. Windows.lua, Manager.lua and Modules/Shared.lua supply reusable controls. Appearance.lua follows installed ElvUI media or MRF’s classic palette. The separately adapted hunter window retains its original appearance. Do not reparent protected action bars or automatically mutate ElvUI profiles.

MRFAccount holds hunter data and ElvUI layout recovery by profile. MRFCharacter holds settings, Fieldbook, talent targets, PvP history, pending and archived meter runs. No external storage is required. Data flow stays local. Quest Desk XP starts at login. Session Meter starts only on request and counts active intervals. Keep both semantics distinct.

Keep OneForAll for unrelated utilities, GearQuest for its hunt data and equipment weights, Questie for its map and drop index, Shortest Path Forever for routes and OpenXP for guide content. Keep Overlord and HeadHunter for their social systems. Do not disable any standalone addon simply because MRF includes a subset. OneForAll MapLandmarks.lua dockTimer is the likely original popup. Its default and an observed saved position support this. ShortestPathForever UI/Alert.lua also issues arrival alerts. Avoid duplicate popups by testing one at a time.

## Work queue

1. Verify the ten-second meter threshold and the live event signatures in open world, grouped loot and a battleground. Compare a known stack, copper transaction, kill and turn-in to the UI. Track missing data explicitly. Do not infer killers or attach unidentified loot to the current target.
2. Test real departure cycles at Durotar and Booty Bay. Verify time drift and map boundaries before considering automatic nearby mode by default.
3. Verify talent ranks, GearQuest score deltas and hunter care at multiple levels. Compare role paths with actual rank data and trainer costs. Expand non-hunter utilities one class at a time.
4. Verify PvP personal scoreboard fields, repeated result updates and fight timelines against real client events. Review opt-in audio and base cooldown estimates with real casts. Full DoT classification remains future work.
5. Test export, retention controls and sample evidence for farm comparisons. Check multilingual reputation templates, area loot and XP rollover. Check memory and coverage for the optional QuestieDB index on the actual client.
6. Evaluate a separate Discord companion only after owner approval for a specific guild and permissions. See [Discord notes](DISCORD.md).

## Working agreement

Use an isolated checkout. Only the addon and needed source inputs belong here. Back up the live addon and preserve user files before any install while the client is closed. Keep release assets and local backups separate. Update these notes, tests and the master vault at each checkpoint. Never commit account paths, saved variables, personal screenshots or server identifiers.
