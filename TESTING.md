# Test Mug Rootilities Forever (MRF)

### 4.5.0 recruiting and disenchant estimates

On Kyoshi Ghosts, with World of Warcraft fully closed, back up the live 4.4.0 folder before installing 4.5.0. Do not replace SavedVariables or a filled-in GuildSnapshot.lua.

1. Run `/mrf check` and confirm it reports 4.5.0. Open `/mrf style` and confirm the Frost-Forged Tavern panels, brass borders and frost-teal hover still look right, and that decorations hide in combat.
2. Enable Guild Recruiting, reload, and open `/mrf recruit` with friendly nameplates on. Click a nearby guildless player. The row highlights, the status line names that player, and the world target changes without pasting a command. No guild invite appears in chat from the row click.
3. Press **Invite Name** once. One guild invitation goes to the selected player. Press it again within 30 seconds and confirm a second invite is not sent. Enter combat and confirm the recruiting controls hide.
4. Open `/mrf trade desk` → **Craft & Trade** → **Disenchant estimates**. Carry an uncommon armor piece and a weapon if you have them. Confirm the expected value uses gold, silver and copper icons, and compare it with the vendor payout. Shift-click into Listing Quote and read the disenchant footer. Do not disenchant from MRF and do not post an auction.
5. Repeat one estimate with TSM enabled and once with TSM disabled. MRF should still show a value when Auctionator, a manual estimate, or a saved snapshot can price the dust. Quest items and equipped ammunition stay Keep.

### 4.4.0 money display and sell queue

1. Check the Trade Desk list, Shift-hover details, Listing Quote and ledger. A value of 15997 copper should render as 1 gold, 59 silver and 97 copper. A value of 4507 should show 45 silver and 07 copper. Verify zero and a negative ledger balance.
2. Queue a carried item from the Items tab and another from Listing Quote. Open **Auction → Sell queue**, reload, and find both items. Move one out of the bags and refresh. Its entry should remain and show that it is no longer carried. Ctrl-click to remove it.
3. Check that quest items and equipped ammo still show Keep. In Price Desk and the ledger, existing copper entries should keep their values.

### 4.3.0 listing quotes

1. Open `/mrf trade quote` or Shift-click an item in Trade Desk. Pick an item with two carried stacks, click the stack row, and compare its bag coordinates, quantity and vendor payout with the actual stack.
2. With TSM loaded, compare the minimum buyout and market value with TSM. Click a quoted source and confirm the payout changes. Repeat with TSM unloaded or a missing quote. Quest items and equipped ammunition should still show Keep.
3. At an open auction house, quote a commodity and an individual item. Cycle duration and compare each deposit with the game's sell pane for the same stack. Close the auction house and refresh. The deposit and expiry-dependent results should become unknown. No posting is required.
4. For a nameplate-only candidate, copy the exact target command from the Guild Recruiting panel and paste it into WoW chat. Press Enter and confirm that the correct candidate is selected and Invite target enables. Test an actual invite with a willing player.

### 4.2.0 loot advice

Live on Kyoshi Ghosts, the Heavy Mageweave Bandage bag hover showed only the Mastercraft verdict when MRF was set to Fallback. When Mastercraft's verdict was temporarily turned off, the MRF verdict appeared on the same stack, and the Mastercraft deposit and craft lines remained. Jagged Arrows showed Keep with the equipped ammunition reason. Both settings were restored.

The Guild Recruiting list populated and staged the correct full-name command, but pressing Enter on the addon-filled chat field did not select the candidate. Manually entering the identical command selected the candidate and enabled Invite target. No invitation was sent. 4.3.0 provides the command in a copyable field instead.

1. In `/mrf trade rules`, check Off, Fallback and Compare by hovering an item in a bag. With Fallback selected, use Mastercraft's own Loot Recommendation setting to switch its verdict off and back on. Check that MRF yields when the setting is on or unknown and stays available if Mastercraft is unloaded.
2. Hold Shift over an item with a cached quote, manual estimate, or saved snapshot. Check the source, amount and carried count. Check that a quest item and the equipped ammunition are Keep and that a snapshot-only item is Review.
3. Enter minimum copper and percentage gains and compare a stack whose auction net lands below and exactly at those thresholds. Open Appearance and Trade Desk in succession and confirm the translucent panels no longer stack over each other.
4. In Guild Recruiting, click a nearby nameplate candidate and press Enter on the prepared full-name `/targetexact` command. Verify the active target and the Invite target button. Use a willing test player for the actual invitation.

### 4.1.0 live package

On Kyoshi Ghosts, Winter Veil snowfall and the illustrated accent moved with Motion enabled. The game remained visible through 60% fill and the Field Dock stayed legible. Scene Off removed the artwork. Still was restored after testing. See [the Trade Desk trial](docs/ADDON-REVIEW-4.2.md) for observed item prices and provider behavior.

Guild Recruiting found nearby candidates and paging, pinning and closing worked. The 4.1.0 row click did not target a candidate shown solely through nameplates. A manually entered full-name `/targetexact` command selected the candidate and activated Invite target. No invitation was sent. The module was left enabled on Kyoshi with the panel closed and unpinned. The 4.2.0 path prepares the verified command from the selected row. [Nameplate unit tokens](https://warcraft.wiki.gg/wiki/Unit)

1. Open Appearance, Launcher, Modules, the expanded Dock, a shared utility panel, and a HUD strip. Try Fill at 45%, 60%, and 75%, and Scene in Still, Motion and Off. Check contrast and that the game world stays visible through the fill. Cycle each season. Enter combat and confirm art and motion clear, with status text still readable.
2. Open `/mrf trade desk`. Test Keep, Auction, Vendor, and Review, including quest items, kept items, materials in a project, mixed binding, and a missing quote. Verify hover details and the opt-in bag recommendation. Check exact search at an open AH with Auctionator and log a sale, buy and fee.
3. Enable Guild Recruiting in Modules and reload. Open `/mrf recruit`, enable friendly nameplates, and check range, paging, pinning after reload, and out-of-combat targeting. A willing guildless test player is required for the invite test. Clicking a name targets the unit, and the separate Invite target button handles the verified current target. Enter combat and check interaction lockout.
4. Follow the [trade consolidation trial](docs/ADDON-REVIEW-4.1.md) before changing standalone settings.

Recruiting enumerates the client’s visible nameplates plus your target, focus and mouseover. It uses the 28-yard follow range check and requires guild invite permission. [Visible nameplate API](https://warcraft.wiki.gg/wiki/API:C_NamePlate.GetNamePlates) · [Range check](https://warcraft.wiki.gg/wiki/API:CheckInteractDistance) · [Invite permissions](https://warcraft.wiki.gg/wiki/API:CanGuildInvite)

### 4.0.0 Frost-Forged Tavern

1. Run `/mrf check`, then open `/mrf style` and try Signature, Profile Match and Classic. Choose Manual and cycle Halloween, Winter Veil, Spring and Midsummer. Full shows the large preview and corner accents. Subtle keeps the small launcher crests. Off restores the regular Mug mark.
2. Confirm **Sound: Off** before enabling sounds. Select a cue, use Preview, and test the Launcher after enabling sound. Click rapidly to check cooldowns, then switch sound Off and verify the Launcher and previews are silent.
3. On a profile with ElvUI, assign **MRF Launcher** under **DataTexts → Panels** to an open slot or use an existing assignment. Left-click to open MRF Launcher, right-click to open Modules, and Shift-click to edit shortcuts. Confirm host font and styling, the framed shortcuts, and the amber Auto hold text.
4. Pick a Manual season and close the panel. Enter regular PvE combat and watch the Field Dock. Its usual Mug icon should replace the seasonal art while status text remains readable. Exit combat and confirm the seasonal art returns. Restore the character’s original settings after testing.

On Kyoshi Ghosts, all four seasonal crests rendered in Appearance and the Field Dock. After correcting the texture draw order, switching from Halloween to Winter Veil retained the dark fill. The native launcher worked in ElvUI 16.04 with MerathilisUI 7.49. A temporary minimap slot opened Launcher on left-click and Modules on right-click. The slot was restored to Gold, the season to Auto and sound stayed Off.

The live combat check passed on Kyoshi Ghosts against a Prairie Wolf Alpha in Mulgore. The Field Dock showed the Winter Veil crest before combat, changed to the regular Mug icon when combat started, and restored Winter Veil automatically afterward. XP, bags, and gear text stayed visible.

### 3.9.0 rollback package

1. Open `/mrf consolidate overlap`, choose a feature and click a loaded provider. Check Decisions and reload. Open the saved row and right-click its owner to clear the selection. Verify the external settings screens still show the actual provider choices.
2. Set an Activity label, take an initial sample and save it as baseline. Repeat a defined workload and sample again. Check the absolute CPU and memory change order and hover a row for both values. Reload and compare again. Sample in another zone or with another activity label and check the context warning. Confirm older 3.8.0 baselines still display.
3. Open `/mrf style` and use the Menu sound selector. Preview Click and Bag, open the Launcher, and then close it. Set Off and check silent behavior. Confirm existing PvP alert preferences and both UI themes in the client.
4. See [live overlap results](docs/ADDON-REVIEW-3.9.md) for proven tooltip coverage and remaining merchant checks. Use [the visual polish brief](docs/UI-POLISH-BRIEF.md) as the reference for design review.

### 3.8.0 rollback package

1. Open `/mrf consolidate overlap`. Search Auctionator, repair, and route, and compare each provider's state with its own settings. Review a case with one provider loaded but no supported setting, then a known disabled flag. Shift-only MRF prices should appear as conditional.
2. Hover a partial stack with **MRF prices** set to Hover, Shift, and Off. Verify that Shift only shows MRF’s pricing when held, and that the client and other addons still show their own price lines. Verify the setting stays selected after reload. Check the cheapest-slot cue and `/bvp restack` separately.
3. Open CPU and Memory and click Sample. Compare recent CPU and memory order with the installed addon usage widgets. Save a baseline, repeat the same activity after changing one option and sample again. Check Compare, reload persistence, an unloaded addon, and a client with CPU profiling disabled.
4. Repeat the resource check while hovering items, opening bags and the merchant, following a route and quest, and fighting a similar encounter. See [the overlap review](docs/ADDON-REVIEW-3.8.md) for the providers and the order of feature checks.

### 3.7.0 package

1. Open `/mrf navigation bookmarks` with TomTom loaded and note the active waypoint profile. Import its saved waypoints, compare names and coordinates, then import again to check for duplicates. Set a named MRF waypoint, bookmark it, and reload. Check a bookmark on another map, removal by right-click and recall with TomTom disabled.
2. In the Waypoint tab, read an existing client map pin into MRF. Place a pin from MRF on a supported map and compare its position. Try an unsupported map and check that the previous pin stays in place. Check that reading a pin requires an explicit click and that an MRF destination can still use the HUD alone.
3. Open Cutover and select TomTom. Check that it opens Bookmarks and reports partial coverage. Compare Journey and Mastercraft navigation before removing TomTom from any regular play profile. See [the replacement review](docs/ADDON-REVIEW-3.7.md).

### 3.6.0 package

1. Choose one character with standalone BetterVendorPrice enabled. With 3.6.0 installed, open `/mrf consolidate cutover`. Record the standalone tooltip lines for one stackable vendor item, its kept-item list and current settings. Click its Cutover row or run `/mrf vendor stage`. Check that the row says Staged.
2. Disable BetterVendorPrice for that character in WoW’s AddOns list and reload. Check Cutover and open `/bvp config`. Compare the original settings and kept list. Open the default bags and check the cheapest-slot highlight and tooltip, including a kept item and a quest item. Repeat with the usual bag UI if it differs.
3. Outside combat, put two small stacks of the same item in separate main-bag slots. Run `/bvp restack` and check the count and free slots. Check that the command leaves bags alone in combat and with an occupied cursor. If AuctionDB is enabled, compare a partial stack with AuctionDB tooltips enabled and disabled. Check the unit price appears once and the full-stack price remains available.
4. Open Cutover on a profile with QuestieTrace capture consent and verify the row recommends keeping it. A profile without trace capture can disable only QuestieTrace, reload and check Questie map pins and quest tracking with Questie and its database enabled. If something regresses, re-enable the standalone in the AddOns list and reload. The standalone blocks the MRF vendor replacement while loaded. See [the replacement review](docs/ADDON-REVIEW-3.6.md).

### 3.5.0 package

1. Open /mrf consolidate. Compare enabled rows with the client add-on list, including load-on-demand components. Search a family, inspect versions and dependencies, and record a client check. Change one component's enable state and reload. Verify the previous check no longer applies.
2. Open /mrf navigation. Set a map ID and coordinates, turn on the HUD, and choose MRF as your provider. Send a destination from World Atlas or a saved Fieldbook sighting. Verify direction, arrival, cross-zone guidance, persistence and cancellation. Retest the external provider setting and its ownership guard.
3. Open /mrf price desk. Save a copper-per-unit estimate and check Economy, Workshop and the Auction view in Farm Routes. Capture tracked provider prices, then test with the provider disabled. Verify a manual estimate takes priority over older saved quotes, and capture cannot make an old quote appear fresh.
4. Verify a known Forever Dungeon Journal item source and Mastercraft personal shopping goal using the updated local addons. Review the family migration gaps before changing activation. See [the 3.5 addon review](docs/ADDON-REVIEW-3.5.md).

### 3.4.0 package

1. On a character with shared artwork and accent settings, verify both still apply. Set one surface to Class accent and the other to Faction or Profile. Check the outlines and reload. Change the accent for Both surfaces and verify it applies to both.
2. Start a timed hold, transfer to another layout and undo it from the hold panel. Repeat with /mrf launcher hold back. Confirm each restores the previously held layout without extending the countdown. Try an expired hold and combat.
3. Save two comparison sets, mark one favorite and preview the other with /mrf hud preview 2. Verify the set and outlines match and the favorite is preserved. Try an empty slot and a saved widget that is currently visible.

### 3.3.0 package

1. On a character with 3.2.0 artwork, verify both surfaces retain it. In Appearance, select Field Dock and choose Class motifs. Select Launcher and choose Race & faction or Off. Check both surfaces and reload. Set Both surfaces to a single mode and verify both follow it. Check the layout at your preferred UI scale.
2. With Auto on, hold a layout and right-click another saved number. Check the held selection and the original deadline. Try an unused slot and combat, then Shift-click a saved layout to start a new hold.
3. With a favorite HUD set, Shift-right-click the Field Dock logo and verify its editor opens with no outlines. Right-click the logo again and verify the hidden members receive outlines. Check /mrf hud favorite edit and the empty-favorite state.

### 3.2.0 package

1. Open /mrf style on a Hunter and choose Class motifs. Confirm the Field Dock shows the equipped ranged weapon and ammo, then swap ammo and summon or dismiss a pet. Check the pin, XP and bag labels on a collapsed and expanded dock. Open the launcher and verify its artwork fits beside the title at small and large UI scales.
2. Select Race & faction and compare a Horde and an Alliance character. Confirm the portrait, class symbol and faction badge. Try Class, Faction and Profile accents in the ElvUI and Classic MRF themes. Return artwork to Off and verify the status area expands. Confirm per-character settings and test at least one non-Hunter class.
3. Hold a layout with Auto enabled. Open the hold controls, switch to another saved layout, and verify the countdown continues. Repeat with an untimed hold and then resume Auto. Right-click the Field Dock logo with a favorite saved set and confirm its hidden widgets receive outlines. Check the same shortcut without a favorite and test the combat guards.

### 3.1.0 package

1. With Auto on, hold a layout for one minute. Right-click Auto: Held or run /mrf launcher hold. Extend by one minute and then five minutes. Verify the countdown is extended from its previous deadline. Choose Until resumed, then Restart at default length. Check that your saved default is unchanged. Let the timer expire while the panel is open, and confirm the edit controls clear. Verify Resume Auto and the combat guard.
2. In HUD sets, save a group, then restore one member and select a different hidden widget. Use Add current picks to set. Confirm the original members remain, including the restored member. Try adding a duplicate and exceeding seven members. Check that the saved set stays intact.
3. Mark a saved set as favorite and run /mrf hud favorite. Confirm the correct set opens and only its hidden members receive outlines. Assign Favorite HUD Set to the launcher and use it from a second layout. Change the favorite, reload, and check the shortcut follows the new favorite. Remove the favorite and verify the command opens the set list.

### 3.0.0 package

1. Open /mrf launcher rules and select a one-minute hold. Shift-click a different layout with Auto enabled. Verify the countdown and wait for the activity rule to resume. Try ten minutes and Until resumed. Verify Auto: Held resumes immediately, and that the chosen length survives reload while an active hold clears.
2. In /mrf hud hidden, select widgets using Shift-right-click. Switch to HUD sets, save them in an empty slot and give it a name. Close the audit and reload. Open /mrf hud sets and right-click the named set to preview, then click it and recall the widgets to Hidden HUD. Check that a second saved set retains independent picks and names.
3. Restore one saved widget and preview the set again. Confirm the set reports the reduced hidden count and outlines only its hidden members. Hide the widget again and check that the same set includes it without another save. Test replacing a set, a set whose widgets are all unavailable, and comparison controls in combat. Verify recall and preview leave saved widget visibility, positions and scales alone.

### 2.9.0 package

1. With Auto enabled and distinct general, recording and PvP layouts, Shift-click a layout number. Verify Auto: Held and the countdown tooltip. Start a run or enter a different assigned activity. Verify the held layout stays selected. Click Auto: Held to resume early. Repeat with /mrf launcher hold 2 and let it expire while the launcher is closed. Verify the active rule applies when it opens again. Check a normal numbered click, combat and a reload.
2. Open /mrf hud hidden with more than one page of widgets and type a case-insensitive partial name into Find hidden widgets. Check the empty state and stable row numbers. Shift-right-click a match, change the search, select a second widget, and preview the selection. Verify both outlines match the original numbers even when the first item is filtered out. Right-clicking a row still shows one outline.
3. Verify a selection stops at seven widgets. Change pages, clear the query or click Clear picks and check the preview behavior. Restore a selected item and verify it leaves the selection. Close and reopen the review, and confirm the search and picks are cleared. Test Restore audit hides with an active search to confirm it still restores audit hides across the full list.

### 2.8.0 package

1. While Session Meter records, open the launcher in a dungeon with the Dungeon or raid rule unassigned. Confirm the recording layout still wins. Right-click Auto, assign a different layout to Dungeon or raid, and confirm the rule summary and launcher switch. Leave the instance, pause the run, and verify the recording and General rules. Test a raid and scored PvP with an active recording.
2. Hide several HUD widgets at different scales, including two placed near the same spot. Open /mrf hud hidden and click Preview page. Confirm the outline numbers match the rows, check the layout near a screen edge, and click through an outline. Check the eight-second timeout and right-click dismissal.
3. With more than seven widgets hidden, preview one page, then move to another page and preview it. Confirm the next outlines use the new row numbers and stay visible past the old timeout. Right-click one row to replace the page with a five-second single preview. Restore a previewed widget, switch tabs, close the audit, and enter combat to check cancellation. Check that visibility filters and the actual widgets stay untouched by preview alone.

### 2.7.0 package

1. Save distinct layouts and open /mrf launcher rules. Assign General, Recording a run and Battleground or arena, then enable Context switching. Start and pause Session Meter and verify the layout changes while the launcher is open. Join or leave scored PvP and verify that the PvP rule takes priority. Check an unassigned rule and the last manual layout.
2. With Auto enabled, enter Edit shortcuts and start a session. Verify the displayed layout stays in place during editing. Select Done editing and check the change. Verify combat blocks switching and choosing a numbered layout turns Auto off. Check the same settings after reload and on a second character.
3. In /mrf hud hidden, right-click a hidden widget near the edge of the screen at a non-default scale. Verify the outline's position and size, the five-second timeout, and that it does not take clicks. Preview a second widget before the first timeout. Test cancellation by right-clicking again, closing the audit, changing tabs, entering combat, and restoring the widget. The preview should leave the hidden setting and module state untouched.

### 2.6.0 package

1. Create two different launcher layouts with different densities. Use the numbered buttons on the launcher and /mrf launcher 1 or 2. Check the accent underline, tooltip name, density and shortcut selection after each switch. Select an unused layout and make sure setup opens with a copy choice. Reload and check the last active layout. Confirm layout changes are blocked in combat.
2. Set the Transit display to Peaceful in the HUD Editor and hide it from HUD Overlap Review. Hide a second display directly in the HUD Editor. Open /mrf hud hidden and verify both appear, with the appropriate restore action for each. Try Restore audit hides. Confirm Transit returns to Peaceful and the manually hidden display remains listed. Restore the latter individually and verify it returns to Normal.
3. Try the Hidden HUD shortcut from the launcher with the MRF classic theme and ElvUI theme. Check the empty state, HUD Editor link, and combat guard. Verify restoring a display keeps its size, position and module settings and still follows the module's own display rules.

### 2.5.0 package

1. On a character with custom 2.4 shortcuts, open /mrf launcher layouts. Verify Layout 1 retains cleared slots and density. Rename it, copy it into an unused layout, and change the copy. Start a third layout with defaults. Switch back, reload, and verify each layout and the active selection. Try swapping on a second character. Check the launcher button and ElvUI tooltip name.
2. In /mrf editor, set the Transit strip to Peaceful. Open HUD overlaps, click Transit popups and select Hide this MRF display. Verify the strip hides while Transit remains enabled and can still show the timetable. Return to the feature and restore it. Repeat while a Session Meter run is recording and review pickup totals. Check that visibility changes are blocked in combat.
3. Open Watched quest objectives with the compact dock expanded. Hide its watch rows, verify the dock stays open and quest pins persist, then restore the rows. Check the summary after hiding an overlap and verify right-click opens the MRF controls. Check the review with HUD Editor or Field Dock disabled.

### 2.4.0 package

1. Open /mrf launcher edit or shift-click the ElvUI DataText or Field Dock logo. Edit the first slot, search for Project Runs and assign it. Assign a tool already in another slot and verify the two positions swap. Try clearing a slot and assigning a disabled module from All tools. Check that Escape closes the picker and Cancel returns to the launcher without changing the slot.
2. Switch to Compact cards and reload. Verify the eight choices and compact density persist on one character and default on another. Hover compact cards for descriptions. Restore the default shortcuts and verify the density setting persists. Test both themes.
3. Open /mrf hud overlap with Questie or RestedXP enabled and click Watched quest objectives to open Field Dock settings. Compare vendor and Hunter rows against an actual tooltip and Hunter overlay. A loaded provider with a disabled display is a possible overlap, so check the visible feature in-game.
4. Retest LFG from Dungeon Preparation, a GearQuest hunt and equipment score, the Questie tracker toggle, a QuestieDB creature source and reverse index, and an Auctionator quote. Details are in [the installed addon review](docs/ADDON-REVIEW-2.4.md).

### 2.3.0 package

1. In ElvUI, open DataTexts → Panels and assign MRF Launcher to a free slot. Verify it inherits the surrounding DataText font and alignment. Left-click opens the launcher and right-click opens Modules. Switch profiles and check the slot follows the assigned profile.
2. Open the launcher with the Field Dock logo and with /mrf launcher. Check navigation to Material Projects and the HUD Editor, a disabled tool, Escape, and the combat guard. Test the launcher with ElvUI and MerathilisUI disabled. Verify the dock body still folds from the rest of its header and shift-drag still moves it.
3. Check Dashboard, Field Desk, Adventure Hub, Operations, and an independent list at 85% and 115%. Verify section underlines, readable row hover, and panel content. Switch between the ElvUI and MRF classic themes, set a custom accent, and change the ElvUI profile palette with an MRF panel already built. Confirm class icons and warning colors remain legible.

### 2.2.0 package

1. Add a material to a project and record one matching pickup and one unrelated item in Session Meter. Open /mrf project runs and compare the live counts. Pause the timer and verify active-time rates. Save the run and confirm it appears once.
2. Open a matching saved run with receipts across several zones. Compare the quantities and zones with Session Meter. Open an item in Drop Explorer, return to the same run, then open the full run in Session Meter.
3. Switch project lists and check that matching runs change. Delete a selected run in the Run Library and reopen Project Runs. Check both themes and verify that enabling no Session Meter produces the module prompt.

### 2.1.0 package

1. With saved stock on the current character and an alt on the same realm, open /mrf project transfers. Verify the quantities and snapshot dates. Open the current character's bank and confirm live unlocked stock replaces the main bank snapshot, including when the live bank contains zero matching items.
2. Click a transfer item for its source breakdown and open Item Locations. Confirm another realm is excluded. Open project Sources and check that cached estimates still use only confirmed bag and live bank stock.
3. Enable Loot Receipt in tracked-pickup mode and loot a project material with no Bag Desk target. Check the carried progress, switch projects, and click the receipt to return to the original list. Check both themes and a pickup that is also a dungeon target.

### 2.0.0 regression checks

1. Use /mrf project to add an item link and quantity, edit a target, name the list in Settings, and switch to another list. Reload to check that the lists, names and active selection persist for the character.
2. In Workshop → Recipe check, scan a changed recipe and add the full material batch to the active project. Check a material already on the list with a larger target. Try importing into a list with insufficient space and confirm the saved targets are preserved.
3. Check Sources with the bank open and closed. Try unlocked stock, a locked stack, a missing quote and an unreadable carried count. Confirm bank picks exclude unrelated materials and Farm Routes receives only the remaining confirmed quantities. Right-click a source for Drop Explorer and use Return to item to return.
4. Toggle /mrf hud project alongside your usual previews. Verify the count updates after moving a material, clicking opens Sources, and the compact dock folds in combat. Check both themes and the Farming Readiness shortcut. Smoke test your existing kit, dungeon, PvP and farm workflows.

### 1.9.0 regression checks

1. Mark three loot targets in one instance and one in another. Enable /mrf hud dungeon inside the first instance. Check the total, the two-item preview, the header shortcut, and the item click. Leave the instance or enter combat and verify the preview folds away.
2. Enable Loot Receipt and receive a priority target and an ordinary target. Confirm the marked item ranks first in the receipt. Clear its priority, then check that the saved Pickups row still shows the original mark.
3. Check both themes with watched quests and the action queue visible. Confirm the dock height follows the visible previews. Check that an owned priority item leaves the dungeon preview after bags refresh.

### 1.8.0 regression checks

1. Save loot targets for two different dungeons. Alt-click one target or choose Mark priority in Loot Review. Open /mrf dungeon priority and verify marked targets from the current instance appear first.
2. Try Show owned, complete a marked item, reopen it, and clear its priority. Verify completion and priority persist across reloads. Check both themes and make sure the Loot Review item tooltip still opens.
3. Change the saved journal source of a priority target and confirm its mark follows the item. Check the priority count in Readiness → Dungeons, including a marked target with an unavailable carried count.

### 1.7.0 regression checks

1. Set two Class Supply Kit shortages and one unrelated priority goal. With the bank closed, open Kit restock and Bank pick. Open the bank and confirm only kit shortages appear. Check a split stack and a locked stack.
2. Click a stack to check the slot outline in the native bank or ElvUI. Shift-click to keep the list open and withdraw some items manually. Verify the pick quantities and return to Kit restock.
3. Confirm farming and auction estimates use the shortage remaining after unlocked bank stock. Close the bank and verify the view returns to carried shortages. Check both themes and the existing /mrf bank pick command.

### 1.6.0 regression checks

1. Put items with different Bag Desk targets in your Class Supply Kit. Include a priority shortage, a filled target and an item with no target. Open /mrf class restock and confirm the states. Move items between your bags and bank to verify the carried counts update.
2. Compare the cached auction subtotal with Auctionator, including a material with no cached quote. Open a shortage in Supply Run and use Kit restock to return. Open Farm kit shortages and confirm unrelated Bag Desk goals are excluded.
3. Open Readiness and check the kit summary and its restock action. Check both themes and repeat with Bag Desk or Session Meter disabled.

### 1.5.0 regression checks

1. With at least two mapped spots for an item, run /mrf drop sources ITEM. Right-click two spots on the same map. Check their selection marks and try choosing a spot on another map.
2. Open Farm trip and compare nearest-first and selection order. Use Map batch to confirm the selected pins match the preview. Check both themes and reopen the farm trip after inspecting the map.
3. Save the batch to a nearly full itinerary. Confirm the preview reports which stops fit and which were already saved. Save the overflow to a different itinerary. Verify both destinations and their stop order in Itinerary.

### 1.4.0 regression checks

1. Start Session Meter, loot a single creature, then run /mrf drop sources ITEM and open Farm spots. Verify the item and coordinates. Repeat in the same area, then a different area. Confirm the quantities update and points group by map cell.
2. Open Show map and click a point for directions with Guide & Travel and Shortest Path enabled. Alt-click a row to save it, then inspect the active itinerary. Check both themes and a map with multiple clusters.
3. Save the run and reload. Verify the recorded points remain, along with existing item sources and run data. Compare a run from before 1.4.0 and a pickup from a mixed-source loot window to the normal item history.

### 1.3.0 regression checks

1. Run /mrf drop sources with a known material ID and with a pasted item link. Check an item that has a confirmed personal receipt in a saved run, an item listed only by QuestieDB, and an item with no matching source. Toggle the evidence filter and check both themes.
2. Click a creature to inspect its drops, then choose Back to sources. Verify the selected item and page are restored. Check that the item that led you into a QuestieDB-only creature appears in the creature's list before building the optional full index.
3. Open Creature drop sources from Item Locations and from a Supply Run shortage. Use Return to item to go back to each original panel. Verify the clue from a saved run shows the zone of the receipt. Repeat with QuestieDB disabled and during combat to check that local observations are still shown.

### 1.2.0 regression checks

1. On a character with recorded PvP results, run /mrf pvp review. Check the current and preceding periods against PvP Statistics → History. Try all three time windows and verify World versus BG / arena matches the recorded result types.
2. Open a rival, zone and class breakdown. Click a row, compare Current and Prior, and open a result. Use Back to review to return to the same filtered results. Right-click a retained rival to open their profile.
3. With the review open, verify a confirmed personal final blow or attributed PvP death updates the panel. Check both themes. With a short retained history, check the oldest dated result. On a character with at least 60 tracked results, verify that the panel flags affected windows when the oldest retained record falls inside them.

### 1.1.0 regression checks

1. Queue at least three actions. Enter Reorder, move one up with left-click and another down with right-click, then select Done ordering. Shift-click to mark an action done, hide completed actions, show all, and reopen the action. Reload and check ordering and completion.
2. Turn on /mrf hud queue preview alongside the watched quest preview. Check the layout in both themes. Verify only the first two unfinished actions from enabled tools appear. Click one, Shift-click another, and check /mrf action next follows the same order. Enter combat and confirm preview clicks and the slash handoff are blocked. Disable the preview and verify the compact queue header is still visible.
3. Run /mrf tools dungeon loot and press Enter for Dungeon Loot Review. Search for dungeon loot targets and verify the exact title wins. Try a description-only search and check that Favorites and Recent still open the intended panels.

### 1.0.0 regression checks

1. Run /mrf tools dungeon loot, press Enter, and confirm the first match opens. Search for Recipe check, right-click to favorite it, open it, then verify Favorites and Recent. Try multiple search words, Clear, a punctuation-only search and a query with no results.
2. Open /mrf readiness in the open world, a dungeon and a battleground. Start or resume a farm outside an instance and verify the Farming tab opens. Compare watched turn-ins, Bag Desk priority shortages, dungeon Wishlist targets, the player scoreboard and the current farm session to their source panels.
3. Right-click rows in different activity tabs to queue them. Toggle /mrf hud queue, also enable the watched quest preview, and check both layouts at your usual UI scale. Click the queue header and open one action. Reload, remove an entry, and verify the queue is character-specific. Check that a queued action whose module is disabled can still be removed. Fold the dock and enter combat to verify its existing visibility rules.
4. Open /mrf audit → Compare. Review HunterForever and OneForAll separately. Record a decision, return to the list, and reload. Confirm that the decision persists locally and neither addon was enabled or disabled. Check both Classic and MerathilisUI styles.
5. Smoke test the existing tools from 0.99.0 that you use most often. Verify Hunter ammo and pet tracking, the Wishlist and dungeon journal handoff, a saved session and its drop list, Trip Tasks, Workshop Recipe Check, and the PvP targeting HUD.

### 0.99.0 regression checks

1. With a learned recipe that differs from the bundled catalog, open your profession and scan in Workshop → Recipe check. Click the changed recipe. Check the comparison with no plan and again with a Fieldbook plan for several crafts.
2. Move a reagent between bags and bank. Confirm carried counts, catalog and scanned shortages, and the purchase estimates update. Check a missing Auctionator quote and a reagent used only by one side.
3. Open Item Locations from a reagent and Farm Routes from the confirmed scanned shortages. Verify the farm list uses the scanned bag need and that no shopping goals, craft plans or saved recipes were changed. Check both themes.

### 0.98.0 regression checks

1. Open a familiar learned profession and expand its recipe categories. Run /mrf workshop, open Recipe check, and click Scan recipes. Compare the checked count to the catalog recipes visible in the window.
2. Use a character with an affected Alchemy or Tailoring recipe, such as Major Mana Potion or Runecloth Bag. Verify each difference by hovering over that recipe in MRF and comparing the listed quantities against the client. Test Enchanting too where the client exposes learned recipe schematics.
3. Try a linked profession, a missing or uncached reagent link and a scan in combat. Incomplete or variable recipes should be reported as unreadable. Confirm the scan does not alter Fieldbook goals or Workshop margins, and check both themes.

### 0.97.0 regression checks

1. With Forever Dungeon Journal 3.0.11 loaded, run /mrf dungeon loot 252512. The installed data lists Brawler's Leather Helm under multiple encounters. Cycle the Source button and check that the listed dungeon and encounter change. Check both themes.
2. Choose a different source and select Save to Wishlist or Update source. Start a new review for the same item and confirm the saved source is selected. Open the selected alternate with Open source and check the journal lands on that encounter. Verify Dungeon Targets groups the item under the saved source.
3. Review a single-source item and confirm the cycle button is hidden. Try an item with no source, a review during combat, and a reload with the journal disabled. Verify older Wishlist and pickup records are readable.

### 0.96.0 regression checks

1. Review a known boss or quest item via /mrf dungeon loot ITEM. Save it to the Wishlist, mark it complete, then reopen Loot Review. Check that an unchanged source offers no update.
2. If a saved Wishlist source differs from the journal result, check both labels in each theme. Select Update source, then verify the Wishlist and Dungeon Targets reflect the new source and completion is still marked. Verify older pickup records retain their recorded source.
3. Reload with Forever Dungeon Journal disabled. Review the saved item and confirm the unavailable message and the saved Wishlist entry. Re-enable the journal, and check Open source on one boss and one quest item.

### December 16 provider retests

Check GearQuest hunts and scored gear, one Mastercraft personal material goal, and one OneForAll craft queue in MRF. Verify Shortest Path handoff and cancel after the ForeverCore update. See [the provider review](docs/ADDON-REVIEW-0.96.md) for scope and version details.

### 0.95.0 regression checks

1. Open /mrf class kit, add an item by ID and another by link, and check duplicate handling. Move items between bags and bank and verify carried counts update.
2. Give an item a Bag Desk target and confirm its shortage and progress in the kit. Click through to Item Locations, toggle its priority with Shift-click, and remove it from the kit. Check the Bag Desk target and priority.
3. Reload and confirm the kit is retained for the character. Open the standard Supplies and Dungeon tabs and check the layout in both themes.

### 0.94.0 regression checks

1. On a Warlock, open Class Planner → Pet care with and without an active demon. Confirm the demon name, family, health and level. Toggle autocast on the pet bar and verify the panel updates.
2. Carry Soul Shards, Healthstones of different ranks, and a Soulstone. Check the counts, set a Bag Desk shard goal, and verify the shortage and Item Locations shortcut. Move stones to the bank and verify the carried counts update.
3. Check Field Guide → Supplies and Pets. Verify optional module behavior and Hunter Pet care after switching characters. Check both themes.

### 0.93.0 regression checks

1. On a hunter with an active pet, carry compatible food of two levels and an incompatible item. Open Class Planner → Pet care. Check the total, full-benefit count, and reserve cycle. Move food in or out and verify the counts update.
2. Swap pets, level a pet, and enter or leave combat. Verify the reserve updates when readable and explains when a pet, bags, or compatibility data are unavailable.
3. Click a food for Item Locations and check the reserve in Field Guide Supplies. Verify other classes and hunters with the Hunter module disabled still open Class Planner. Check both themes.

### 0.92.0 regression checks

1. Watch at least four quests, including a ready turn-in, then run /mrf hud watch. Verify that only three available quests appear, with the current pin and ready quests first. Check objective updates and open the full watchlist.
2. Click a row to pin or unpin it. Turn it in and confirm the preview refreshes. Fold, enter combat, leave combat, and reopen the dock. Check that the compact height follows the row count.
3. Toggle the preview off, verify the original compact shortcuts and Full dock still work, and reload with the preview enabled. Check both themes.

### 0.91.0 regression checks

1. Search for an item with a supply shortage and choose Plan shortage. Check that Supply Run opens the correct item, then return to the same item page. Try the /mrf supply item command with a link.
2. Compare the plan with the bank closed and open. If the open bank contains fewer items than the snapshot, verify the remaining shortage increases. Remove the last stack and verify live zero replaces the old snapshot.
3. Check an item with no confirmed shortage and an item with saved alt stock. Verify shopping and farming estimates use the post-transfer amount when available. Check both themes.

### 0.90.0 regression checks

1. Find an item in /mrf where, open Supply target, and save a quantity. Check the shortage and verify the same target appears in Bag Desk Supplies and downstream stock checks.
2. Right-click Supply target to toggle priority. Edit the quantity, use 0 to clear it, and try an invalid input. Check that clearing the manual quantity preserves any existing recipe or provider goal.
3. Open an item from name search, edit a target, and return to the same search. Try with Bag Desk disabled and check both themes.

### 0.89.0 regression checks

1. Use /mrf where with part of an item name, including an item stored only in an alt bank. Check the bag and bank totals and click a result for details. Return to the same search, try an exact item link, and try a name that has no matches.
2. Check a stale current-character bank snapshot against an open bank with fewer items or zero items. Refresh the name search and verify live data replaces the corresponding saved count while other characters keep their recorded counts.
3. Switch to Trades, Alts and back to Bags. Verify the legacy /mrf find search, the item detail view and both themes.

### 0.88.0 regression checks

1. Save bank and bag snapshots on two characters, then search for a shared item using /mrf where with an ID and a pasted item link. Compare live bags, bank, and recorded quantities and dates. Check that a missing snapshot shows an unknown count.
2. Open your bank, move or remove a stack, and then close the bank. Check live counts, including zero, and verify the view returns to the saved estimate when closed. Click the bank and bag rows to verify each slot locator.
3. Use /mrf find with a name, click a result, and return to the same search. Check both themes and verify that the saved character and trades views still open.

### 0.87.0 regression checks

1. Watch a quest with an objective waypoint and a ready quest in another zone. Keep one mapped quest unwatched. Open /mrf quest map and verify that only watched quests with usable coordinates appear, with current-map entries first.
2. Click a watched quest for directions, right-click for its zone map, and Alt-click to save its location. Verify the map contains only watched pins for that zone. Check that normal World Atlas still shows its other enabled layers.
3. Complete an objective and turn a quest in while the atlas is open. Check pin updates and cleanup. Toggle the Quest layer off and back on and verify both themes.

### 0.86.0 regression checks

1. Watch a mapped ready quest, a ready quest without a visible turn-in pin, and an unfinished quest. Leave another ready quest unwatched. Open /mrf quest watch → Watched errands. Check that both watched ready quests appear and only the mapped quest is eligible to stage.
2. Click Stage filtered, review Route, and add the stop to an itinerary. Confirm the draft preserves any separately staged errands. Turn in a staged watched quest and verify it clears from both Watchlist and the draft.
3. Cycle the turn-in filters with and without Class Planner enabled. Use /mrf errands watched and the Quest watchlist shortcut. Check both themes and the existing route and reward shortcuts.

### 0.85.0 regression checks

1. Watch two quests in Quest Desk and pin one to the Field Dock. Open Watched or /mrf quest watch. Check that both quests appear and only the pinned quest appears on the dock.
2. Complete an objective and verify the completed-objective count and next objective refresh. Turn one in and verify it leaves the watchlist. Check search and try routing a watched quest with a valid quest map point.
3. Reload and verify the remaining watchlist. Abandon a watched quest and confirm it shows as unavailable and can be removed with Unwatch. Check row text and button spacing in both themes.

### 0.84.0 regression checks

1. Pin a faction in /mrf pace, open Rep goal, and enter a target. While Session Meter records, earn and lose reputation. Verify the progress bar, goal reached indicator, and return to an open goal if a loss takes progress below the target.
2. Pause and gain reputation. Verify paused gains do not count and the goal shows remaining reputation without an ETA. Save a run, start a new run, and /reload to check the goal and progress carry forward.
3. Edit the target and verify progress stays intact. Switch factions to verify separate goals, then clear one. Test an invalid input and check the expanded HUD with both a material and reputation pinned in both themes.

### 0.83.0 regression checks

1. Start Session Meter and earn reputation. Open /mrf pace → Reputation, pin that faction, and enable Zone pace. Check the HUD after one minute, gain or lose more reputation, and compare the rate to the recorded elapsed time.
2. Switch between Whole zone and Recent visit. Change zones, pause and resume, and try another faction. Check that the recent rate waits for enough measured time and that the pinned faction survives /reload.
3. Right-click the pinned faction to see its saved zone rankings. Right-click a faction in the rankings to pin it. Verify the material row can display alongside reputation, clear the faction pin, and check both themes.

### 0.82.0 regression checks

1. Start Session Meter, gain reputation, spend at least one minute in that zone, and save. Repeat in another zone for the same faction. Open /mrf farm reputation and verify signed net rates, measured time, and ranking order. Open a zone and a contributing run.
2. Record a qualifying visit in a ranked zone without gaining reputation. Check that the added time lowers the rate, and that a short visit under one minute stays out of the ranking.
3. Verify previous runs keep their original totals, inactive and unknown-location events stay out of zone rankings, and the existing Leveling, Gold and Materials tabs work in both themes.

### 0.81.0 regression checks

1. Alt-click a route in Transit Board and add a second dock from Itinerary Sources or World Atlas. Open /mrf itinerary and check that both countdowns refresh. Verify a dock saved in an older version and a regular stop.
2. Alt-click a saved dock and check the Departures HUD. Use the Itinerary HUD in Saved trip mode, then launch a route with Shortest Path. Check that the countdown follows the current dock and leaves ordinary travel and blocked-route messages readable.
3. Mark a dock visited, switch trips, and reload. Verify countdowns follow the next pending stop and normal reorder, removal, and directions still work. Check both themes.

### 0.80.0 regression checks

1. Open /mrf transit, choose All routes, and Shift-click a boat or zeppelin while away from its dock. Verify the HUD identifies the route and updates arrival and departure estimates. Enter and leave combat, then /reload and check pin persistence.
2. Right-click the HUD or use /mrf transit pinned. Confirm the route opens directions, then select Clear pinned departure. With Nearby enabled, check that the original dock countdown resumes when in range. Repeat with Nearby disabled.
3. Confirm that right-click still favorites, Alt-click still saves a stop, and pinning a different route replaces the prior pin. Check both themes and the Departures visibility and position in the HUD editor.

### 0.79.0 regression checks

1. Save two items with dungeon sources. Pick up copies of both, including an item received somewhere other than its Wishlist dungeon. Run /mrf dungeon pickups and check that the actual location and saved source are distinct and the tooltip preserves the original item link.
2. Right-click a pickup to isolate its item. Check the number of records and total quantity, open Loot Review and return to the same filter. Use All pickups to clear the filter and verify filtering by an item ID or pasted link.
3. Open /mrf receipt and right-click the tracked item. Verify it opens the same filtered history, including after marking the item complete or removing it from Wishlist. Reload and check that old pickup records still appear.

### 0.78.0 regression checks

1. Save two items from the same boss, one from another boss, and one from a quest or trash source. Open /mrf dungeon sources and verify they group by dungeon and saved source. Check that a different dungeon with the same source label stays separate and the current dungeon appears first.
2. Open a group with needed, owned, and completed items. Shift-click a target to toggle completion and verify group counts. Equip or move a target between bank and bags and check the visible group updates.
3. Open an item's loot review and return with Loot targets. Verify the same source and page open. Check both themes and the existing Current dungeon, Choose dungeon and Pickups tabs.

### 0.77.0 regression checks

1. Paste a colored item link after /mrf wish. Add a second item by ID. Verify icons, source and score labels, and the four status filters. Move an item between bank and bags, equip it, and check that On hand updates while the list is open.
2. Shift-click a target to complete it and check the same status in Gear Targets and Dungeon Targets. Shift-click again to reopen it. Right-click to remove a test item.
3. Add a dungeon item by link, attach its source in /mrf dungeon loot, then re-add the link. Verify the source and completion are still present. Confirm that clicking the Wishlist row opens the journal and that /mrf bank find still accepts item links. Check both themes.

### 0.76.0 regression checks

1. Enable PvP Watch alerts. Enter combat while a visible enemy is already targeting you. Have the enemy switch away, retarget you, then move out of view. After combat, open /mrf command → Encounters → select the fight → Targeting. Check the class badge, relative times, and separate intervals.
2. Review a fight that ends while an enemy is still targeting you. Check that its last time is the final confirmed sample. Test disabling alerts during combat and loading a recorded 0.75.0 fight. Verify regular fight review and Threat Radar still work.
3. Repeat with two enemies, including one whose target cannot be verified. Check row readability in both themes and after /reload.

### 0.75.0 regression checks

1. With PvP Watch active, have a visible hostile player target you for several seconds, then target someone else. Check the HUD clears promptly, and /mrf radar recent shows Target switched and the sampled duration. Have them retarget you and check the entry returns to Visible.
2. Repeat with a visible player who clears their target, then with an enemy who moves out of view. Compare Target unconfirmed and Lost contact. Verify recent entries expire after 90 seconds and clear on zone changes or disabling alerts.
3. Check a current cast, nemesis bypass, and harmful effects during a target change, then verify the Radar tabs and row text in both themes.

### 0.74.0 regression checks

1. With enemy nameplates visible, ask two hostile players to target you, then have one cast and the other channel. Check level, class, observed target time, and the active spell line. Check that changing targets or interrupting the cast clears the line.
2. Compare the PvP Watch strip and Threat Radar. Toggle cast and age details, raise the pressure threshold, and verify that a configured nemesis bypass and harmful-effect alerts still work. Check crowded PvP and both themes.
3. Paste a full item link into /mrf bank find. Verify the bank location list opens for the linked item. After the addon updates, exercise Shortest Path itinerary launch/cancel, Dungeon Journal loot source lookup, QuestieDB drops, OpenXP guide progress and LFG shortcuts. Spot-check the changed OneForAll ingredients against the native profession panel.

### 0.73.0 regression checks

1. Set priority shortages for several items across the main bank and bank bags. Open /mrf bank pick and confirm suggested quantities are capped at each shortage, including when an item spans two stacks. Check a locked stack and an unreadable carried count.
2. Highlight a stack with Shift-click, then pick up the suggested quantity manually. Verify both the marker and quantities update correctly. Try the default bank and ElvUI.
3. Open the list from your current bank source in Priority transfers and return to the same source. Check behavior with the bank closed, Dashboard or Bag Desk disabled, and both themes.

### 0.72.0 regression checks

1. Put stacks of an item in the main bank and a bank bag. With the default bank UI, open /mrf bank find ITEM_ID, verify both counts and coordinates, and click a visible stack. Repeat with ElvUI.
2. Click a stack on a hidden bank bag or tab, then open the bag and try again. Move or replace a stack while the outline is showing, and test bank close and combat. Verify the highlight clears and no item moves on click.
3. Open the lookup from your current character’s Priority transfers bank pick list and return to the same source. Verify an alt bank entry stays a saved estimate, and check both themes.

### 0.71.0 regression checks

1. Record stock in your current bank and the bags and bank of a same-realm alt. Mark a shortage that spans those sources. From Bag Desk Priorities, open Priority transfers. Check each source, its saved timestamp, the requested quantities and the uncovered amount.
2. Move part of the stock to your bags manually. Verify the pick list updates and stops asking for covered quantities. Try Refresh bank snapshot while the bank is open and check that the source details update.
3. Open the view with Session Meter disabled, check that unreadable counts are reported, and verify Back to Bag Desk and both themes.

### 0.70.0 regression checks

1. Shift-click goals from Bag Desk Materials and Supplies, including an item tracked in Fieldbook and with a larger shopping target. In /mrf bag priorities, verify its current shortage uses the largest target. Test a filled goal, an unreadable bag count and a marked item without a target.
2. With saved bank or alt stock, verify the estimate and its tooltip before opening Priority errands. Check that vendor suggestions and Trip Shopping use the same priorities. Click for bag locations and right-click an uncovered shortage for saved farm suggestions.
3. Disable Dashboard while keeping Bag Desk enabled. Check that priorities can still be edited. Reload to verify persistence and try the layout in both themes.

### 0.69.0 regression checks

1. On the active trip, save a nearby quest, a distant priority vendor, and a vendor with a priority goal whose count is unknown. Open /mrf trip priority. Check the confirmed shortage, the goal that needs checking, and the priority-only map.
2. Cycle Route order to Priority first. Compare the map and the Shortest Path launch order, including a quest sharing the priority vendor's coordinates. Verify that Include checks governs uncertain-only destinations.
3. Enable Priority supplies first for the Open tasks travel HUD. Fill the priority goal and verify the next suggested task updates, the saved itinerary order stays intact, and both themes fit the labels.

### 0.68.0 regression checks

1. In Errands → Supplies, Shift-click an item to set priority. Switch to Priority only, then Stage priority. Verify that ordinary items at the same vendor stay unstaged. Switch back to All supplies and confirm the merchant preview and Trip Shopping list show the priority count.
2. Stage a quest and a priority vendor with one itinerary slot left. Toggle Order in Route. Check that the vendor is first on both the list and map, then add the trip and confirm the quest stays staged. Verify the order of existing stops.
3. Test Shift-click with no saved quote, priority changes at a planned merchant, and the layout in both themes.

### 0.67.0 regression checks

1. Open a saved merchant checklist before visiting. Right-click a higher-cost item to prioritize it. Open Budget at the merchant and use a cap that fits that item or several cheaper items. Verify the priority receives first consideration and can be removed with another right-click.
2. Mark a goal that is out of stock or over budget. Confirm it stays visible, consumes no coin, and other goals can still fit. Check that a priority carries to another merchant and persists after reload.
3. Enable Merchant HUD and Budget preview. Compare the compact rows with Budget, then click the header, fold the HUD, and switch Budget preview off. Verify the result in both themes.

### 0.66.0 regression checks

1. At a planned vendor, open /mrf trip shopping budget with three goals at different prices, including a multi-unit bundle. Set a cap below the quoted total. Verify the preview uses complete bundles, fits the cheapest goals first, and shows the right subtotal and remainder.
2. Set the cap above carried coin, then spend money or buy one planned item manually. Confirm the preview updates as money and bag counts change. Check a zero cap, invalid input, Clear cap, and persistence after reload.
3. Check an out-of-stock line and a different merchant with the same name. Use the item locator and inspect the Budget layout in both themes.

### 0.65.0 regression checks

1. Save a merchant stop with a quote for ten units. Open the matching merchant and obtain enough items elsewhere that you only need five. In Quote review, check same-price, higher-price, and lower-price comparisons for the live quantity.
2. Include an out-of-stock item and click Save quotes while another line has changed. Verify that only the quoted line updates, the shopping stop keeps its visit marker, and another itinerary remains independent.
3. Open a merchant with the same name at a different location, close the merchant window, and enter combat. Verify stale quotes cannot be saved. Check live refresh, the item locator, and both themes.

### 0.64.0 regression checks

1. Stage two shortages at one vendor and move to another map with a cheaper suggestion. Check the draft keeps the original merchant while it can still quote both goals.
2. Increase one shortage beyond the saved stock at that merchant. Check its remaining quote and the replacement row, then click the replacement. Verify both vendors show their respective goals, and only the previewed quotes appear in the itinerary.
3. Leave one staged item without a valid alternate and add the valid stops. Confirm the unresolved item remains in the draft. Test a legacy draft saved on 0.63.0 and review both themes.

### 0.63.0 regression checks

1. Stage a quest and a supply vendor, choose a saved trip, then reload. Open /mrf errands and verify Route resumes the draft with the chosen trip. Change a supply quantity and verify the estimate updates.
2. Change map or fill the shortage so a staged merchant is no longer suggested. Confirm it appears as Unavailable and is excluded from Map staged and Add to trip. Restore the matching quote or click the unavailable stop to remove it.
3. Turn in a staged quest with Errands closed, then reopen Route and verify it is removed. Add ready stops to a nearly full itinerary and check that overflow and unavailable rows survive another reload.
4. Review the unavailable rows in both themes and check /mrf errands route from another MRF panel.

### 0.62.0 regression checks

1. Name two saved itineraries, fill one, and leave the other partly empty. Stage mixed errands and open Choose trip. Check the capacity and match counts for each destination, save to the non-active trip, and verify the active trip and any running route remain in place.
2. Choose Follow active trip, then save errands and open Route open tasks. Verify the task list uses the active trip and that routing starts only through the existing explicit launch action.
3. Copy a Field Desk farming circuit into an itinerary twice. Verify the stops appear once. Review the trip picker and its counts with both themes.

### 0.61.0 regression checks

1. Use This map in Errand Planner → Turn-ins and click Stage filtered. Switch filters and confirm only mapped quests from the original filter were staged. Then click Stage vendors on Supplies, with at least two items sold by one merchant, and verify Route shows one stop for that merchant and one sum for staged quotes.
2. Preview a full itinerary containing one staged stop. Check the existing match and overflow counts, then click Add to trip. Confirm the match clears and the overflow remains staged. Free one slot or switch itineraries and compare the preview with the next save.
3. Click Map staged and check the numbered quest and supply pins on each destination map. Verify that bag updates refresh staged quantities and both themes fit the Route summary.

### 0.60.0 regression checks

1. Finish objectives for several quests across two maps, leaving one unfinished. Save a reward for one ready quest. In Quest Desk, click Quest errands. Check All ready, This map and Reward plans. Verify the reward stays visible and the unfinished quest is absent.
2. Include a ready quest that lacks a visible turn-in pin. Confirm that it appears in All ready and cannot be staged. Stage a mapped quest and supply vendor, change the turn-in filter, and verify Route retains both stops. Add them to an itinerary and check Trip Tasks.
3. Turn in a staged quest before adding it to the itinerary. Verify the live list refreshes and the staged quest is removed. Confirm the list works with Class Planner disabled and check layout under both themes.

### 0.59.0 regression checks

1. Save several journal targets across at least two dungeons. In Dungeon Targets → Choose dungeon, cycle By status, Leveling, and PvP score. Verify alphabetical and gear ordering, and hover to check the best item and replaced gear.
2. Include an owned target, a completed target, an uncached item, a level-locked item and a target with unknown ownership. Verify only confirmed needed items with positive estimates influence dungeon rank. Check sorting on equip, after the cache fills, and during and after combat.
3. Open a target on a later page and use Loot targets from Loot Review. Verify the previous dungeon, tab, page, and ordering return. Repeat from Pickups.
4. Check labels and tooltips in both themes.

### 0.58.0 regression checks

1. Save several Dungeon Journal items, including two comparable items and one unavailable or level-locked item. Toggle By status, Leveling, and PvP score. Check signed estimates and compare the ordering against Dungeon Loot Review.
2. Test a pair of rings with different Stamina and primary stats. Confirm that a PvP-sorted row carries the PvP slot choice into Loot Review. Change equipped gear and verify the list recalculates.
3. Check that cached and unsupported items remain visible, ranked modes suspend in combat and resume afterwards, and Show owned and Completed still work. Reload in both themes and verify the selected order persists.

### 0.57.0 regression checks

1. Save a sourced dungeon item and receive it personally with the Loot Receipt HUD off. Check /mrf dungeon pickups for the count, time and actual location, then reload. Verify that items received by another player and non-wishlist items stay out of this history.
2. Shift-click a saved loot target and verify it leaves the active list and appears in Completed. Move the item out of your bags and confirm it stays complete. Shift-click it in Completed to reopen and verify the Wishlist entry remains.
3. Remove a Wishlist entry after receiving it. Confirm that you can still review its earlier receipt. Turn Loot Receipt off in Modules and check that existing history remains accessible, then enable it again for new pickups.
4. Test both themes, right-click journal source navigation, and unknown ownership counts. A receipt should not automatically complete a target.

### 0.56.0 regression checks

1. Save sourced Wishlist items for two different dungeons. Outside an instance, open /mrf dungeon targets and choose a dungeon. Inside a matching instance, verify Current dungeon and switch to All targets. Check localization where the installed journal provides translated dungeon names.
2. Equip a target or place it in your carried bags. Verify that it leaves the open list and appears under Show owned. Move it out of carried inventory and check that it returns. Try an unavailable count and confirm the item remains visible.
3. With the Loot Receipt HUD enabled for tracked pickups, collect a saved dungeon target. Compare the HUD and Recent tab, and click the item to open Dungeon Loot Review. Verify that a regular untracked pickup still stays out of the tracked HUD.
4. Disable Forever Dungeon Journal and verify that already saved sources remain visible. Check the optional module states, item tooltips, and both themes.

### 0.55.0 regression checks

1. Open /mrf dungeon loot with a numeric item ID, then paste an item link from chat. Inspect a known dungeon boss item and a quest reward. Verify the source and gear estimate, and check that Open source lands at the selected item in Forever Dungeon Journal.
2. Save the item to Wishlist, click it from Saved targets to reopen the source, and check that saving the same target again keeps the saved record. Test Wishlist full and with Dashboard disabled.
3. Review an uncached item and a journal-unknown item. Disable Forever Dungeon Journal and confirm cached comparisons and Wishlist still work. Try in combat and verify the journal lookup defers until combat ends.
4. Open Review loot from Dungeon Prep and try both themes. Check the item tooltip, long source labels and two-handed or off-hand comparison messages.

### 0.54.0 regression checks

1. Carry the same item in two bags. Open /mrf bag locations and search by name or ID. Check each slot and count, cycle the bag filter, and Shift-click the item from the Carried tab.
2. With the default bag UI, locate a stack in separate bags and combined bags. Repeat with ElvUI. Verify that the outline clears after moving an item, closing the bags, or waiting eight seconds.
3. Test a stack that moves before the Bag Desk refresh, a hidden or filtered bag slot, and combat. Verify the locator leaves the cursor and backpack contents alone. Test with Narcissus Bag Filter and BetterVendorPrice already enabled if you use them.

### 0.53.0 regression checks

1. Open /mrf dungeon prep outside an instance and in a supported dungeon such as Maraudon. Check role, bag space and durability. Verify the journal opens normally outdoors and opens the supported dungeon inside.
2. Test Find a group, Dungeon tracker, Dungeon run log and Encounter reminders. Disable either provider and verify the relevant shortcut explains what to enable while the rest of the Class Field Guide remains usable. Try a shortcut in combat and confirm the guide stays open.
3. After the nine addon updates, verify OpenXP guide selection and saved progress, test one Shortest Path route with another owner active, and compare boss timers if you use both DBM and BigWigs. Check the full update report in addon_audit.md.

### 0.52.0 regression checks

1. Start a tagged Session Meter run with two earlier matching runs of different lengths, one under a minute. Use /mrf run compare live and check that the longer matching reference is selected. Open Select runs and choose another reference, then swap sides.
2. Compare live totals and rates before and after the active minute threshold. Loot an item and change zones while comparing. Check Summary, Loot, and Zones against the active Session Meter data.
3. Pause and verify hourly values hold steady, then resume. Save the live run and check that the comparison retains the same side as a saved run. If retention removes the reference, verify that the comparison allows you to choose another.
4. Try the command with no pending session, then right-click Live zone pace in Session Meter. Check labels and item tooltips in both themes.

### 0.51.0 regression checks

1. Save two runs with the same farm tag at different durations and open /mrf run compare. Verify that the totals and per-hour changes match the actual runs and Swap A and B reverses the changes.
2. Open Compare run from an older Journal entry. Verify that the suggested reference is an earlier run with the same tag, when available. Pick both sides manually in Select runs, including short recordings and an older run.
3. Check Loot with shared and unique item IDs, and Zones with split sessions and an older mixed-zone run. Confirm that only personal receipts count and that unreadable hourly values and missing zone times display as unavailable.
4. Remove one selected run in Retention and reopen comparison. Verify no stale run remains selected. Check layout in both themes and review item tooltips.

### 0.50.0 regression checks

1. Open /mrf run journal. Search by title, tag, note, and the recorded zone of a mixed-zone run. Try the protection and notes filters, then clear the search.
2. Open a saved run, edit its title and farm tag, add multiline notes, and save. Reload and verify that all fields persist. Confirm that closing the editor discards unsaved changes and that Session Meter still opens the saved run.
3. Start a tagged run from the editor. Verify that Session Meter records a separate run with the same tag and that the original totals and notes remain intact. Try while a session is paused and check that MRF preserves the pending run.
4. Open Journal from the Dashboard or Field Dock. Check the search and editor under both themes. In the Run Library, verify direct tagging, protection, retention, and export.

### 0.49.0 regression checks

1. Start Session Meter and choose Recent visit in /mrf pace. Check that the view starts without a rate, then shows one after a minute. Observe a session longer than five minutes and check that older gains drop out of the recent view.
2. Compare Recent visit with Whole zone and the saved baseline. Change zones and return. Pause and resume. Confirm that the recent rate warms up again and the whole-zone totals are still available.
3. Pin a new material during a session, confirm its recent rate warms up separately, and verify its estimate after looting. Use Zone pace on the HUD and verify the selected window, folding and both themes.

### 0.48.0 regression checks

1. Start Session Meter and open /mrf pace. Check that rates appear after one minute, and compare them with a known XP gain and gold balance change. Pause the run and verify that recorded rates stay visible while estimates suspend.
2. Cross into a different zone and return. Verify that the new location begins its own sample and that your earlier measurements return when you re-enter the original zone. Compare the live values with a saved run.
3. Pin a material with a Bag Desk shortage. Loot it, then fill its goal or spend some units. Verify the rate, ETA and fulfilled state. Try an item without a Bag Desk goal and a character with no available next level.
4. Choose Zone pace under Meter display. Verify the existing Session Meter HUD, folding and both themes, then switch back to Session totals.

### 0.47.0 regression checks

1. Start Session Meter, spend at least a minute in each of two zones, and gain XP or gold in both. Save the run and check Zones plus /mrf farm zones. Confirm each zone uses its own time and totals.
2. Pause, travel to another zone, resume, and later return to the first area. Check that pause time is excluded and visits to the same zone combine. Check Unassigned transitions against the whole-run totals when crossing a map boundary.
3. Collect different materials in both zones. Test a material with zero copies in one run and a visit under a minute. Check that Farm Zones maps enemy receipts for the selected zone.
4. Load an older single-zone saved run and an older paused run. Check that the saved run can still qualify using legacy evidence. Resume the paused run and confirm that only newly recorded zone portions contribute, while whole-run totals retain the pre-upgrade time and gains.

### 0.46.0 regression checks

1. Save two runs in one zone with different durations and XP or gold results. Compare the Farm zones rates against combined totals and active time. Save a run with XP and no loot or kill records and verify that its recorded zone is available.
2. Save a shorter-than-one-minute session and a session that crosses zones. Confirm they count as excluded. Try an older saved run whose loot and enemies identify a single zone, and check its inferred-zone note.
3. Set a material goal in Bag Desk. Use Materials or /mrf farm zones plus an item ID. Check that a longer zero-drop run lowers the reported rate and that the goal ETA reflects your current shortage. Compare the zone detail with the saved sessions and inspect Map stops for an item-linked enemy location.
4. Try the Dashboard and Field Dock shortcuts and the Compare zones link under Supply Run item sources. Verify the view with Bag Desk disabled, and verify that the command is unavailable with Session Meter disabled.

### 0.45.0 regression checks

1. Save a vendor with several Bag Desk goals and at least one item on a later merchant page. Open its Buy tab and click a quoted item from Trip Shopping. Check that the Buy page changes and the correct native item gets an outline. Repeat from the compact HUD and with the ElvUI merchant grid if enabled.
2. Switch pages or close the shop after locating an item and check that the outline clears. Try Buyback, combat and a vendor without a complete quote. Check that purchases still use the native item button.
3. Use Hide filled, then fill one goal and verify that it disappears while unknown counts and unavailable offers stay visible. Use Show all to restore the whole saved list.

### 0.44.0 regression checks

1. Add a saved vendor with several Bag Desk goals to a trip. Open it before enabling /mrf trip shopping hud and check that the strip stays off. Enable it and verify it appears alongside the merchant window. Open a different vendor or switch to a trip without this stop and check that it hides.
2. Buy part of a target, then finish it. Check bundle quantities, remaining counts and the gold shortfall. Test stock that cannot cover a goal, a pending bag count and a removed goal. Check that four or more goals show the overflow hint and that clicking opens the full checklist with the same quote.
3. Right-click to fold, Shift-drag to move, and try the HUD Editor and both themes. Close and reopen the merchant, then reload and check the saved setting and placement.

### 0.43.0 regression checks

1. Enable PvP Watch in /mrf alerts. Have one hostile player target you. Check the icon, class color, level and class. Target or focus that same player and verify the count still shows one. Have more players target you and check the overflow count with zero, one, two and three detail rows.
2. Test a skull-level enemy and an unavailable class or level. Mark a nemesis and check ordering, the pressure threshold and harmful effects. Click the strip to open Threat Radar, compare Visible with Threat history, then try both themes and shift-drag placement.
3. Open /mrf trip route without Shortest Path, with a foreign route active, and during combat. Check that the ready message and Start tasks update as each condition changes. Confirm Map route still works during a blocked launch when the world map is available.

### 0.42.0 regression checks

1. Prepare a ready quest turn-in and a vendor with a supply shortage. Mark one destination visited and add a travel-only stop. Open /mrf trip route and check that both tasks appear while the travel-only stop stays out. Test two task records at identical coordinates and check that the preview shows one destination.
2. Change route order and Include checks. Test with an unconfirmed turn-in, a quest that has unfinished objectives, and a quest that is already complete. Open Map route and check its destinations against the preview.
3. Start tasks with Shortest Path installed. Follow a stop and verify that arrival updates the visit marker and the active route HUD count, while the task remains open. Turn it in or fill the supply goal, then reopen and start the route to verify the finished task drops out.
4. Test with another addon owning a Shortest Path route, then in combat and without Shortest Path. Check the start message and confirm existing routes and visit state are preserved when the task route cannot start.

### 0.41.0 regression checks

1. In /mrf itinerary hud, cycle to Open tasks. With unfinished errands on two maps, verify the local one is shown by default and switch to Itinerary order. Mark a stop visited and verify its remaining errands still qualify. Put an unconfirmed task first and check that confirmed open tasks take precedence.
2. Complete a quest or fill a Bag Desk goal. Check the title, counts and progress line; spend the supply again and check that it reappears. With all tracked tasks done, try Show completed trips. Try a trip with travel-only stops and switch between two named trips.
3. Click the strip to open Trip Tasks. Shift-click outside combat for directions, including when another Shortest Path owner is active. Right-click to fold, Shift-drag to move, and try both themes and Hide in combat. Cycle back to Off, Active route and Saved trip to verify the previous modes still work.

### 0.40.0 regression checks

1. Queue a mapped reward turn-in and a supply vendor under Errands. Mark both travel stops visited. Open /mrf trip tasks and check that both can still have open tasks. Verify Map open and the right-click directions.
2. Turn in the quest, then check Done and reload. Requeue a ready repeatable quest to start a new task at the same stop. Try an abandoned quest and confirm its stop remains under Check.
3. Buy or obtain the tracked supply items manually and check that the vendor task moves to Done. Spend the items and confirm it opens again. Remove a Bag Desk goal and check the result against a goal with temporarily unavailable counts.
4. Open Trip tasks from Itinerary Progress and the Field Dock. Check a legacy stop under All stops, multiple saved trips, both themes, and the view with Bag Desk or Quest Desk disabled.

### 0.39.0 regression checks

1. Stage two supply goals sold by one vendor in Errands. Shift-click the vendor in Route and check the saved quantities and price estimate. Add the vendor to an itinerary and reload. Open /mrf trip shopping and check that the list survives and switches with the active trip.
2. Open the saved vendor and check current bag counts, bundle prices, and a gold shortfall. Buy one item manually, then check that its goal status and the total update. Test limited stock, untracked goals, an unrelated merchant and closing the shop.
3. Shift-click a vendor in Itinerary Progress. Requeue the same vendor after changing a goal, and check that its plan refreshes without creating a duplicate or clearing its visit marker. Test a stop created in an earlier version, with Travel disabled, and with Bag Desk disabled.

### 0.38.0 regression checks

1. Save a quest reward plan for a ready quest and another for an unfinished quest. Open /mrf errands from chat, All Tools, and a configured Field Dock slot. Check that only the ready quest appears under Turn-ins. A ready quest with no visible pin should remain in the list without staging.
2. Set Bag Desk goals with usable bank or alt stock, then record a merchant in Supply Run. Verify that the supply estimate covers the remaining shortage in whole bundles. Check that a stock-limited vendor cannot cover a larger shortage. Test the farm link for a shortage with no qualifying vendor.
3. Stage two items from the same vendor and a quest. Check that Route has one vendor and one quest. Remove a stop, stage it again, and try right-click directions. Add the stops to a nearly full existing trip and check that duplicates clear, overflow remains staged, and existing visit progress is preserved.
4. Disable the PvP module and repeat the main flow. Try both MRF themes and turn off each of Travel, Quests and Bag Desk to verify the planner remains usable with partial data.

### 0.37.0 regression checks

1. Save multiple scored matches. Open /mrf matchcompare. Compare the rows against the current match and earlier games on that map. Change the window and switch to all maps.
2. Switch to Per 10 minutes. Check the rate using total valid counts and total valid time. Confirm that unknown values and untimed games reduce the metric sample.
3. Select an older match in History and open Compare recent games. Check that newer records are excluded. Reload to confirm the settings persist.

### 0.36.0 regression checks

1. Enable PvP HUD and After-match recap. Finish a battleground with a readable scoreboard and leave. Verify the outcome, map and selected counters. Click the recap or open /mrf lastmatch. Confirm it fades after 15 seconds.
2. Play two matches on the same map. Check both in Battle Reports and that repeated score updates did not add copies of either. Enter another PvP instance before a recap expires and check the live display.
3. Leave with no readable winning side or scoreboard and check that no recap appears. Try the feature off and both HUD background styles.

### 0.35.0 regression checks

1. Open /mrf kd and check that Personal records retains the previous scope and counters. Choose Auto switch in matches, then enter a battleground and compare the HUD with your own scoreboard row.
2. Toggle honorable kills, damage and healing independently. Check the display before scores arrive and when a value is unavailable. Leave the instance and check that personal counters return.
3. Try Current match only in an arena and outside PvP. Check both themes and size at the default transparent setting. Verify finished match reports still save and match numbers stay separate from /mrf stats.

### 0.34.0 regression checks

1. Open /mrf kd, enable PvP HUD and check that kills, deaths and K/D fit on one transparent line. Try Dim and Dark, both themes, moving it and scaling it with the HUD Editor. Add extra counters, then hide them all.
2. Compare the HUD with /mrf stats after a confirmed kill and a player-attributed death. Switch the scope and check zero deaths, unattributed deaths and global streak counters. Reload to check settings and the This login scope.
3. Rename two saved itineraries from Names. Confirm their labels in Trip, Progress and the travel HUD. Clear a name and confirm stops and visit markers remain unchanged.

### 0.33.0 regression checks

1. Open /mrf itinerary hud and confirm Off. Save two stops. Switch to Saved trip and check the next unvisited stop and progress. Mark a visit and check the update. Fold, open Progress, drag and change the MRF theme.
2. Switch to Active route. Launch an MRF itinerary and compare the current stop and estimate with Shortest Path. Check planning, combat, stop completion and cancellation. Start a route from another addon and verify Active route stays hidden.
3. Test a restored route and an environment without Shortest Path. Check that only available progress and estimates show. Turn the overlay off and verify it disappears.

### 0.32.0 regression checks

1. Launch an itinerary with two nearby stops using Shortest Path. Reach the first, then open /mrf itinerary progress and verify only that stop is marked. Inspect map markers. Relaunch from Progress and confirm only the pending stop is submitted.
2. Mark a stop manually, reload, and check that it remains visited. Clear the trip markers with two right-clicks. Try the Progress tab without Shortest Path and confirm manual marks remain available.
3. Try a route owned by another addon, a failed itinerary, and a route restored by Shortest Path after logging in. Check that MRF leaves unrelated stops pending and only cancels its own route.

### 0.31.0 regression checks

1. Plan rewards for two quests in different zones. Complete their objectives, then compare /mrf turnins against the native map. Check a turn-in with no visible pin.
2. Seed an itinerary with a vendor or transit stop. Queue mapped turn-ins twice and confirm local quests append first, existing stops stay in place, and duplicates are skipped. Open Itinerary, check the stop limit and launch manually.
3. Test single-stop click, map and shift-click. Turn in one planned quest and refresh. It should leave the ready list and remain recorded in Planned. Verify behavior with Quest Desk or Guide & Travel disabled.

### 0.30.0 regression checks

1. Compare quest rewards from a selected quest and a turn-in. Hover weapon and ring rewards. For a two-hander, verify both occupied hand items are listed. Try an off-hand reward while carrying a two-handed main hand. Compare leveling and PvP with different equipped rings.
2. Click a reward to plan it. Pick a different reward from the same quest, then reload. Confirm only the latest planned item remains. Turn in a quest and check that completion and carried quantities are independent. Remove the test plan.
3. Enable the turn-in shortcut in Settings. Open and close a turn-in with item rewards. Check the overlay location, combat visibility, and native quest controls. Disable the shortcut afterward if desired.

### 0.29.0 regression checks

1. Select a quest with gear choices and guaranteed items. Open /mrf rewards and switch ranking modes. Compare against your equipped stats and check an unusable or uncached item. Save a test reward to Wishlist, then open a quest turn-in and refresh. The native quest window handles reward selection and turn-in.
2. With Details enabled, finish a fight and open /mrf details recap. Select the matching Details segment manually and compare personal damage and healing. Hide or disable Details and check the absent-provider view.
3. Enter a battleground and open /mrf objectives. Verify supported scores and bars update alongside the game. Leave the instance and check the outside-match message. Compare Capping timers separately.

### 0.28.0 regression checks

1. Set a Bag Desk supply target, open /mrf receipt settings and turn on HUD. Loot several stacks quickly and verify the shown quantity and shortage against your bags. Cause an unrelated pickup to check Tracked pickups and All personal loot. Loot with a party member and confirm their pickups do not appear.
2. Verify the tooltip and Bag Desk link. Fold and expand, move the receipt in HUD Editor, switch appearance themes and check visibility modes. Check expiration and inspect Recent after the HUD disappears.
3. Repeat during a Meter run and confirm each personal pickup increases its quantity once. Check Recent with Meter disabled. With Bag Desk disabled, try All personal loot and verify the missing targets fallback.

### 0.27.0 regression checks

1. Open /mrf itinerary. Add one quest, one vendor and one transit stop from different zones. Try the filters and Alt-click shortcuts. Switch lists and reload to confirm saved stops.
2. Move one stop earlier, select a later starting point and launch with Shortest Path loaded. Compare its destinations with the selected suffix. Stop the itinerary. Try again with an OpenXP route running and in combat. Confirm the active route is preserved.
3. Check Show map, Add current position and copying a farming circuit. Try without Shortest Path and confirm the itinerary remains available for planning. Check both MRF themes.

### 0.26.0 regression checks

1. Set a supply target and open /mrf supplyrun. Compare carried quantities, saved stock and residual needs. With Auctionator and saved farm runs, verify cost and time estimates. Disable optional modules and repeat.
2. Open /mrf merchant away from and then beside a merchant. Verify opening and closing the shop changes the list. Compare a bundled offer, a limited-stock offer and a special-cost offer with the merchant's own display.
3. Click Save shop. Check the catalog date and World atlas pin. Save again from the same location and confirm one entry. Close the vendor and compare historical data with the current merchant section. Right-click twice to remove the fixture.

### 0.25.0 regression checks

1. Open /mrf pack, search by item name, category and ID, and hover a row for the native tooltip and slots. Check both themes and the compact dock shortcuts.
2. Review Vendor with grey items, a locked slot and a quest item. Mark a candidate Keep and verify it clears from Vendor. Right-click it again in Carried to restore it.
3. Split a stack manually in a general bag. Compare Stacks with the real slots. Repeat with a full or locked stack and a specialized bag. Verify the panel updates after bag changes.
4. Set a target using item ID and quantity. Compare Supplies and Materials with Stock, Transfers and Forecast. Right-click a shortage with saved farms. Remove the target using quantity 0. On a Hunter, compare the shown ammo and durability with the game.

### 0.24.0 regression checks

1. Import a full checklist and mark one provider Verified and another Needs attention. Export and paste the results into Companion. Copy a Needs attention batch and import it back. Verify the other entry and its result are retained.
2. Try Pending after changing one provider in a fixture. The new files should qualify despite the old result. In WoW, cycle the status filter. Confirm exporting still includes eligible hidden rows. Verify an All batch replaces the list.

### 0.23.0 regression checks

1. Complete a provider check in /mrf provider review. Click Export results, press Ctrl+C, and use Paste in-game results in Companion. Check the provider detail, counts, and baseline confirmation. Close and reopen Companion to confirm persistence.
2. Attempt an import after refreshing the desktop scan against changed provider files. Check that stale rows are skipped and matching rows are retained. Paste malformed text and confirm prior results survive.

### 0.22.0 regression checks

1. In Companion, run a local scan against a baseline with a supported changed provider. Copy the in-game checks. Paste and import from /mrf provider review.
2. Click a row to open its MRF feature. Test the provider and mark the result with a right-click. Reload and reimport the same batch. Verify the result persists. Try an invalid paste and confirm the existing checklist stays intact.
3. Change a supported provider or language module in a fixture while keeping its version. Scan and copy again. Verify its old result clears and unchanged results survive. Test mismatched or unloaded providers.

### 0.21.0 regression checks

1. In /mrf updates, inspect Providers. Select an OpenXP guide, try a route from /mrf world, add a Mastercraft target and check /mrf goals, review known drops, and switch MRF appearance. Compare with each provider's own view.
2. In Companion, review a changed fixture or current installation twice. Confirm the local changes remain visible across both scans. Verify provider guidance and the HTML baseline. Use Accept baseline only after reviewing the changes.

### 0.20.0 regression checks

1. Open /mrf home, drag the window and switch among all four sections. Return to a tab, open an external panel from a row and check Escape. Repeat in both appearance styles.
2. Open /mrf hud presets. Apply all three presets, test transitions into combat and a battleground, then undo. Confirm saved widget positions and supported fold controls.
3. Capture a bank with an item in an equipped bank bag. Check the combined counts, then confirm closing the bank blocks the scan. Save multiple characters and check /mrf wealth against their known balances.
4. In /mrf forecast set a shopping shortage covered in part by your recorded stock. Check the remaining need, purchase estimate and circuit link. Try with no tagged receipts or quotes.
5. Open /mrf battlegrounds after a scored match. Check the map win share and timed rates, then inspect /mrf combat and /mrf recap after a fight. Compare with the full report.
6. Check /mrf performance and /mrf updates. In Modules, test Dashboard, Meter and PvP off and on. The consolidation audit remains read-only.

### 0.19.0 live package

1. Open /mrf center and hide a card. Reopen, use its sidebar entry, restore the card and compare both appearance styles.
2. Open /mrf bank away from a banker and confirm the scan refuses. Open the bank, scan and compare stacks against the main pane. Reopen after closing the bank. Confirm a regular alt snapshot preserves the bank date. Save another equipped character. Compare loadout A and B, then add an item to the wishlist.
3. Add a shopping target larger than carried stock. Check /mrf transfers uses the main bank first and only same-realm alts. Verify each source quantity by hovering. Verify closed and empty bank behavior separately.
4. With PvP alerts enabled, inspect /mrf recap after combat. Check observed timestamps, opening patterns and full fight review. Verify old encounters without reports remain readable.
5. Record gathering locations and save two timed sessions with the same circuit tag. Include a run with zero receipts of the target. Compare /mrf heat clusters and the material estimate to totals divided by both durations. Verify map pin colors and saved positions.
6. Save targets from different sources and check /mrf hunts grouping, completion after reload, enchant sorting and recipe links.
7. In Companion import six timed runs, compare the two three-run windows and draft a summary from selected rows. Check the absence of labels and decline overwriting a draft. No sending required. Filter the Inbox, acknowledge one item and restore it.

### 0.18.0 regression checks

1. Use /mrf alts on two characters. Confirm no capture by default, then save both. Compare the level bars, balances, skills and /mrf find results with each character. Enable logout updates on one, move a stack, log out and check the timestamp from the other. Disable updates afterward.
2. Review /mrf timeline after PvP. Change scope and size. Check repeat threats against confirmed deaths and inspect a retained profile.
3. Save a bag upgrade and a tracked GearQuest hunt in /mrf wishlist. Compare both score columns against Gear. Reload and remove a test target. Check the fallback with no provider or uncached item.
4. Use /mrf harvest to save two separated stops and add them to an empty circuit. Turn on advancement and approach them in order. Verify the cursor and manual controls. Test gathering history with a known herb or ore and verify it stops recording when disabled.
5. Turn on /mrf yields tagging, start a new Meter session, save after one minute, then repeat at a different duration. Verify net gold per total active hour and unpriced loot. Check a changed circuit stays separate. Turn tagging off.
6. Check /mrf audit → Compare, active tab accents, folded cards, both themes and disabled module fallbacks. Leave standalone addons installed during verification.

### 0.17.0 regression checks

1. Enable Dashboard. In /mrf today mark and fold a task, reload, then restore it. Review a profession, gain a point and refresh. Check the next day’s baseline. Switch appearance themes and verify the active tab indicator.
2. Open /mrf upgrades. Compare the top candidate with /mrf gear in both modes and check the enchant and source links.
3. In /mrf war assign A and B with left and right clicks. Compare their totals with their rival profiles. Test a pending rival in combat with both alert switches on. Check the gap and turn reminders off.
4. In /mrf circuit save two points while moving. Shift-click a location from the atlas. Order, map and advance the route. Confirm the cursor survives reload. Verify other-zone rejection and switch circuits. Remove test stops.
5. Check /mrf stock with shared ingredients, manual targets and partial bag coverage. Compare direct and base totals. In /mrf market inspect a craft with four complete samples. Open History and verify the exact craft. Check missing samples and modules disabled.

### 0.16.0 regression checks

1. Open /mrf character. Compare gear, XP and visible professions with the game. Open a tree, move and hide a row in Customize, reload and restore it. Check the fallback with Class Planner disabled.
2. Open /mrf world. Compare two zones, hide a layer and map a location. Check the legend, pin clicks, zoom and right-click clearing. Confirm a shop visit is absent until recording is enabled. Visit twice and check for one entry.
3. With PvP alerts enabled, inspect a rival under Patterns. Watch one recorded ability. Check repeated warnings respect the gap. Verify the sequence on the encounter tooltip after combat. Disable alerts afterward.
4. Add Bronze Bar to a recipe plan. In /mrf workshop compare bars versus ore, vary the sale fee and check History after Capture. Confirm missing quotes stay unknown. Check Market moves after four priced samples.
5. In Companion import two labeled /mrf runs exports. Compare XP and net gold, hover a point, save a profile and reopen. Import a changed snapshot and check the history. Forget a test character and verify removal of linked profiles.

### 0.15.0 regression checks

1. Open /mrf hud compact. Switch pages, adjust /mrf dock slots and reset one page. Use Auto, start the meter, enter combat and check the dock after combat. Check both appearance options and the return to /mrf hud full.
2. Open /mrf battle after a scored match. Compare a row to earlier results on that map. With alerts enabled, check Abilities after a visible enemy cooldown. Review a profile with Map / spells. Test right-click pins outside combat and verify they show your result position.
3. Plan five Bronze Bar crafts. Add 2840 6 in /mrf shop → Targets. Confirm six Copper Bars before subtracting stock. Check a shortage, price watch and farm route. Reopen after bag changes. Remove the manual target.
4. Run MRF Companion. Copy an all-run totals export into Sessions and check the row count, net gold and weighted XP/hour. Reimport to verify replacement. Review Inbox and acknowledge one alert. Confirm local persistence after reopening.
5. Compare /mrf audit → Compare with the desktop checklist. Use python -B MRF-Tools/test_tools.py for the reversible folder test in a temporary directory. No live retirement is required.

### 0.14.0 regression checks

1. Open /mrf trends. Compare two windows against History, then change modes. Check repeated opponents, small samples, and a sampled encounter with control. Verify the defensive actions against actual spell buttons.
2. Plan four Bronze Bar crafts in Fieldbook. In /mrf craft check eight bars against four Copper Bars and four Tin Bars. Compare fee choices and bag shortages. Check an unpriced recipe. Set a watch, refresh Auctionator, capture twice and verify one notification per threshold crossing. Remove with right-click.
3. In /mrf roadmap inspect the five, ten and full-path ranges, click a talent, compare the two gear modes and the tracked hunts. Open a trainer and refresh. Preview on an alt.
4. Compare /mrf updates Dependencies with Update Watch. Test Local scan first. Verify an optional provider is distinct from a missing requirement. Select a Borrowed row and inspect the recorded version.
5. Start MRF Companion and switch tabs. Try a copied playlist and confirm browser playback manually. Check Discord channel links without using bot credentials. Never test live actions without authorization.

### 0.13.0 regression checks

1. Open /mrf updates and compare Installed with the AddOns menu. Save the baseline. After reload, Changes should be empty if versions are unchanged. Review active overlaps against /mrf audit. Run Check Updates.cmd twice and inspect the second report.
2. With PvP alerts enabled, use /mrf radar. Target a visible enemy already on a nameplate. Confirm a single row and check threat history when they target you. Mark a rival and toggle sight alerts. Turn sampling off and confirm the visible list clears.
3. Save two runs with the same tag but different durations. Capture prices after two Auctionator scans. In /mrf profit switch price modes and fee assumptions. Confirm unpriced units and net cash remain separate from loot estimates.
4. Test /mrf coach at a trainer and in a battleground. Compare the highlighted talent, trainer service and bag item with the underlying panels. Toggle /mrf feats unlock alerts before earning a new milestone.
5. Enable Guild Discord, reload and use /mrf discord. Bookmark, copy and remove a test channel, message and event. Check rejection of webhook URLs. Try Discord Desk without credentials first. Run MRF-Tools/test_tools.py for simulated bot and update checks. For live actions use only a permitted test server and dedicated bot.

### 0.12.0 regression checks

1. Upgrade a test copy with 0.11.0 history. Confirm totals and old encounter reviews still work. Earlier results without map IDs should have no pins.
2. In world PvP, record a final blow and a player-attributed death. Compare /mrf intel against the player's position. Right-click a row out of combat. Click a pin, select an event and verify its details. Repeat for a battleground if coordinates are available. Check clearing and zoom, then try with Meter disabled.
3. Check /mrf revenge after two confirmed deaths to one rival. A kill of someone else leaves two unanswered. One personal kill of the rival closes the streak. A second kill earns no further return. Compare Matchups to Classes in /mrf stats.
4. With sampling enabled, check /mrf command after a fight. Inspect sightings and casts together. Confirm /mrf feats shows your level. Save a qualifying farm run, reload and verify earned milestones persist.
5. Start MRF Music, load a video and press play. Focus the page outside the video and press M. Confirm continuity and try the bracket keys, S and /. Check typing in the title box.

### 0.11.0 regression checks

1. On a separate test installation, open /mrf stats. Confirm that prior fights remain in PvP Watch. Check the Statistics buttons in both PvP panels.
2. Take a personal player final blow. Check /mrf lastkill against the target. Compare race, class, zone and world or battleground counts. An assist alone should add nothing.
3. After a death, wait three seconds. Check the recap against the attributed killer and spell. A missing source must never credit your target by guesswork. Open Nemeses, select the opponent, mark them and review Head to head.
4. Reload. Check that This login clears, All persists and the saved profile remains. Compare battleground totals after a match. Verify long names and both themes.
5. Open /mrf music. Save a video, rename, remove, restore and reload. Copy it to the optional desktop player and start playback manually. Check a playlist and Open on YouTube. Disable Music library and verify /mrf stats still works.

### 0.10.0 regression checks

Use expendable sessions when testing removal.

1. Open /mrf runs. Check existing saves and the default limit of 20. Right-click a run to protect it. Reload and verify the star persists.
2. Tag two runs with different durations using the same label. Under Repeat farms check total XP multiplied by 3,600 and divided by their combined active seconds. Compare the range with the individual hourly rates. Check an untagged multi-zone run is omitted until tagged.
3. Export summaries, then details for one run. Copy and paste each part into a spreadsheet. Check columns, negative net copper and item IDs. Keep attributed drops separate from total receipts.
4. With disposable runs test the two-click removal and Undo. Confirm a protected session cannot be removed. Check that a full protected library leaves a new run paused. Raise capacity and save again.

### MRF 0.9.0 in-game checks

1. Check /mrf check for 0.9.0. Run /mrf editor outside combat. Move Supplies by dragging the preview, increase its scale twice, then use /mrf alerts to preview. Verify placement after /reload. Set the dock to Peaceful and verify combat hides it. Restore Normal and check both Fold controls. Right-click a different preview to cancel.
2. Open /mrf command. Check Defensives against a direct spell button. With PvP Watch enabled, finish a PvP encounter and inspect Encounters → Review. Check that one sustained control effect counts once and visible enemy casts remain separate from effects on you. Compare with PvP Watch off in a second encounter.
3. In /mrf guide review Rotation and Pets. In Supplies click a potion if you want a five-item goal. Verify a larger existing goal stays intact. Check Dungeons in Maraudon or another listed instance. Review role changes via /mrf builds.
4. In /mrf economy compare the shopping subtotal with Auctionator. Capture two snapshots around a scan and check the same item under Prices. Collect loot at two distinct locations in a new /mrf meter run and save it. Check Returns and Heatmap. Zoom the world map, verify direction requests and clear the pins with right-click.
5. In /mrf audit compare all three tabs with the in-game AddOns panel. Load an optional tool and refresh. Confirm no switches change. Verify editor, pricing and guide behavior with optional providers disabled. Report the exact Lua error, active theme and relevant module settings for any failure.

### MRF 0.8.0 in-game checks

1. Run /mrf check and confirm 0.8.0. In /mrf home → Layout move the second widget up, hide a widget with right-click, switch to Farming and return. After /reload verify each layout and favorites. Repeat in both themes.
2. In /mrf builds compare Solo and a role path through levels 40 and 60. Preview without copying and confirm Guide stays intact. Check /mrf training away from a trainer, then at your class trainer. Compare a known rank, level and fee before and after changing a filter.
3. In /mrf scout → Audio preview a sound. Enable PvP Watch and one trigger. Compare visible enemy casts and the warning gap in combat. Check that disabling it silences warnings. Stay through a final scoreboard and compare Performance and Battlefields with Matches. Note any hidden client fields.
4. Save a /mrf meter run with multiple mapped enemies. In /mrf routes compare original and nearest order. Open World map outside combat, zoom, change zones and right-click a pin to clear. Check one material estimate against actual units and time. Compare a priced stack with Auctionator and verify that Net gold remains unchanged.
5. In /mrf gear test manual and Auto priorities against your live talents. Click a suggested enchant and verify its recipe. Check one tracked GearQuest hunt, then disable optional providers and repeat. Report any Lua error, UI scale, class, active theme and exact reproduction steps.

### MRF 0.7.0 in-game checks

1. Confirm /mrf check shows 0.7.0. In /mrf home → All tools, right-click Farm routes and check Favorites after /reload. Check both themes and a disabled module. Confirm the overview updates XP and bag space.
2. Run /mrf builds. Compare Outstanding against your book and /mrf talentcheck. The Hunter level 40 milestone is Bestial Wrath, Warlock gets Wrack and Paladin gets Unsealed Wrath. If you want to replace Guide, confirm Copy twice. Compare /mrf tree and /mrf talents. Solo, Group, PvP and live ranks must stay unchanged.
3. Preview /mrf alerts and Shift-drag the strip. Enable supplies and increase a threshold to trigger a warning. Right-click to snooze and resume in settings. Verify combat suppression. Check PvP count, priority and harmful effects separately.
4. With PvP alerts enabled, observe a hostile player in combat. After combat open /mrf pvp → Nemeses, right-click their name, enter a note and press Enter. Check Encounters and Zones, then verify the note after /reload. Repeated samples in one fight count once.
5. Start /mrf meter, loot identifiable enemies for five minutes and save. Track a shortage for a received item. In /mrf routes compare XP and Fieldbook, inspect a stop, right-click for drops and test navigation out of combat. Check an older zone-only session and confirm another guide’s active route stays intact.

### MRF 0.6.0 in-game checks

1. Run /mrf check. Open /mrf tree, compare your ranks with the native book, then switch trees. Add two target ranks, undo one, open List view and check the remaining target. Verify independent PvP and Solo targets after reloading. Report unknown live ranks with /mrf talentcheck.
2. In /mrf gear, compare a known piece in your bags with the equipped piece. Try different priorities and PvP, then compare both rings. Check the hover text and bag slot. Verify GearQuest independently if installed.
3. Open /mrf meter, start a run, rename it and loot a creature. Compare /mrf drops with and without Build index. Target a second creature. Confirm the Target button changes lookup, the Observed tab shows receipts only, and clicking a drop preserves any existing Fieldbook quantity. Save the named session.
4. With PvP Alerts enabled, confirm visible threats, time and final blows under Fights. Complete a battleground and stay for the scoreboard. Compare your own Matches row with the final scoreboard. Check no duplicate appears after reopening. Hidden data should stay unknown.
5. Repeat with optional providers off. Verify ElvUI and classic MRF styles. Exercise the existing tests below if controls move or report errors.

### MRF 0.5.1 in-game checks

1. Start WoW from a full exit. Check the logo in AddOns, /mrf, the dock and /mrf talents. Confirm /mrf check shows 0.5.1.
2. Compare the three totals and several learned and unlearned ranks against the game. Run /mrf talentcheck to see the source counts. Unknown ranks display a question mark. Record the diagnostic lines if the planner shows only the catalog.
3. Set a Solo target above a known rank. Cycle the named tree button to Planned. Check the Leveling shortcut, switch to PvP and back, right-click to undo, then reload. Confirm the game spent no points.
4. Verify a normal talent change updates the planner. A free-point estimate carries a tilde. Check that the hunter portrait and Fieldbook buttons remain legible at your UI scale.

### MRF 0.5.0 in-game checks

1. Run /mrf check and verify 0.5.0. Open /mrf and cycle More tools, New tools and Main tools. Switch themes in /mrf style. Verify the dock fits at your UI scale.
2. Open /mrf plan. Adjust one Solo talent target and switch to PvP. Verify independence and persistence after reload. Inspect equipment with GearQuest hunts and compare pet food and Growl to the pet bar.
3. At the Durotar tower compare /mrf transit to a real docking cycle. Enable Nearby, test Favorites and shift-drag, then turn Nearby off. Check that OpenXP keeps an active journey.
4. Run /mrf meter. Start a run with known XP and gold. Kill and loot a creature, check a stack quantity, test a full bag and inspect Enemies and Target. Pause, spend money, resume, earn reputation and save. Repeat, then right-click the earlier run and left-click the new run. Compare rates after ten seconds.
5. Open /mrf pvp. Star a hostile target, enable alerts and check targeting, debuffs, cooldowns and the separate battleground counters. Verify friendly targets do not trigger the strip. Compare the HK change to the client.
6. Optional Guild Discord test with a permitted widget only. Close WoW, run the helper, log back in and compare the timestamp and public counts. A copied link should open in Discord when pasted. MRF sends nothing.
7. Disable all four modules and reload. Verify that the old tools still work. Re-enable from the third page.

### MRF 0.4.0 in-game checks

1. Confirm /mrf check reports 0.4.0. Right-click the dock to open Quest Desk. Search a visible quest by title or ID. Check In zone and Turn in, then clear filters.
2. Pin an unfinished quest and fold the dock. Advance the objective and check the count updates. Expand and verify the original Fieldbook goal remains selected. Turn in the quest or clear its pin and check that the folded strip restores bag space and durability.
3. Hover a quest with a map point and compare it to the map. Test Route and Stop MRF route when no guide is navigating. A missing waypoint or absent provider should disable Route.
4. Gain XP over a minute or more. Compare the session summary to the dock tooltip. Reset session and verify the totals clear.

### MRF 0.3.0 in-game checks

1. Run `/mrf check`. Look for 0.3.0 and a small strip at upper left. Shift-drag it, reload, then use `/mrf hud reset`. Try hide and show. Confirm the strip stays clear of chat, the center clock and minimap.
2. Click the strip. Compare free general bag space and lowest durability with Class Companion. Pin a recipe material or watched quest with the arrows. Check its tooltip and try removing and undoing the recipe in Fieldbook. Enter combat with the dock open and confirm it folds until combat ends.
3. Try each available tracker toggle twice. Keep the unused RestedXP window hidden and GearQuest folded while questing. Leave Questie visible unless actively following a different guide.
4. Outside combat, run `/mrf bars`. Preview the two cyan rows. Check both ends against chat and Bar 1 at your current UI scale. Only apply if the rows fit. Check all twelve slots, pet commands and a cast. Reload, use **Restore rows**, and compare with the original. The ElvUI profile is shared if another character selects it.
5. Switch between ElvUI and classic under `/mrf style`. Check disabled tabs, the dark buttons, the manager and the recipe catalog. Verify that turning off Field Dock and ElvUI Layout under More tools removes their UI.

### Previous 0.2.1 build

1. Run `/mrf check` and verify version 0.2.1. Open `/mrf class` on the hunter with multiple minimap filters enabled. Hover the tracking summary to see all active filters. Check that ammo remains at the right and guide progress stays below it.
2. Open `/mrf recipes`. Search for a recipe you have not planned. Click **+** twice, then **Planned**. The count should be two. Use **−** once, then **Remove**. The row should disappear. Click **Undo** and verify it returns at one. Remove the test recipe again.
3. A material shared with a different goal should remain in Goals. Hover it to see its remaining sources. No character settings need to be reset.

The [0.2.1 ZIP](_Reserve/MugRootilitiesForever-0.2.1.zip) is a spare. The previous live folder is in `_Reserve/LiveBackup-0.2.0`. For a rollback of just these fixes, close the client and replace the live MugRootilitiesForever folder with a copy of that backup named MugRootilitiesForever.

### Previous 0.2.0 build

The live client has already been updated. **Skip installation and migration on the character with MRF settings.** The [0.2.0 archive](_Reserve/MugRootilitiesForever-0.2.0.zip) is a spare. The previous installation and original character AddOns.txt are in `_Reserve/LiveBackup-0.1.0`. Keep this backup private.

1. Start WoW Forever on the same character. Run `/mrf check`. Expect version 0.2.0, MRF Hunter, a Fieldbook goal count, the Copper Bar check and a journal status. If the check reports standalone HunterForever, verify that the character selection screen still has it disabled.
2. Run `/hf bar on` and compare the real ammo and matching specialty bag icons with your inventory. Use `/hf test hud` to see the placeholder preview, then wait eight seconds before comparing again.
3. Run `/mrf recipes` or `/fieldbook find copper`. Inspect results without clicking to avoid changing your plan. Run `/mrf goals` to see your actual goals. Zero rows is valid. The optional synthetic arithmetic test is below.
4. Try `/mrf class`, select an activity and click **Ammo vendor** if you want a route. Switch class previews, then choose **My class**. Check the original toolkit with `/hf`.
5. Use `/mrf travel` to view guide progress and open the OpenXP picker. Direct step routing needs an exposed step API. Leave existing guide arrows in place if coordinates are unavailable. Use `/mrf style` to adjust MRF colors and scale.
6. Guild Discord is off by default. Enable it on the second page of `/mrf` for a local link and event reminder. The [optional desktop helper](_Reserve/discord_snapshot.py) has only been tested with sample data. No Discord server was contacted for widget data.

**Rollback** — With WoW closed, move the live MugRootilitiesForever folder outside AddOns. Copy the backed-up MugRootilitiesForever folder back, then re-enable standalone HunterForever at character selection. The original character settings file is available if needed. Avoid overwriting newer unrelated addon preferences.

### First installation on another character

1. Quit WoW. Back up WTF and the old addon folders. Extract only `MugRootilitiesForever` into the Forever client's `Interface\AddOns` folder.
2. **For a settings transfer**, leave standalone HunterForever and Fieldbook enabled on the first login. Check for the copy messages and type `/mrf status`. Their bundled counterparts should pause. Log out, disable the standalone copies at character select, and log back in. The Fieldbook transfer is per character. For new settings, start with both standalone copies disabled.
3. Type `/mrf`. Check the seven rows, their authors and effective states. Disable Recipe Planner alone and apply. After reload, Goals should work and the Recipes tab should be unavailable. Re-enable Recipe Planner. Switch off Fieldbook, verify its two child rows pause, then click Revert.
4. With Hunter Forever and Hunter Field Bar enabled, run `/hf bar on`. Check the equipped ammo icon against the character sheet and the matching bag icon against your quiver or pouch. If possible, switch arrow and bullet setups. The icons and counts should follow. Wait for the eight-second preview to end before checking live data.
5. Enable Vendor Lens with BetterVendorPrice disabled and hover a sellable stackable item. Enable Trail Coordinates, Shift-drag the display and reload. Check the position persists. Both utilities start off.
6. Try the arithmetic and journal tests below without installing separate addons. Use `/mrf status`, `/hf errors` and the first new Lua error to report issues. To roll back, disable MRF and enable the standalone versions.

## Earlier standalone test build

The remaining instructions describe the previous two-folder package. Skip its installation steps when testing MRF.

**Use one character and change one addon at a time.** This workspace is a copy. Changing profiles here does not install anything in WoW. The [test ZIP](_Reserve/Fieldbook-Test.zip) contains only the two addon folders.

## 1. Prepare a rollback

1. Quit WoW completely. In Battle.net, use the Forever game’s folder option and locate the client folder containing both `Interface` and `WTF`. Back up the live HunterForever folder and your WTF folder outside the game directory. If you already have an unrelated Fieldbook folder, keep a copy and avoid overwriting it.
2. Extract the ZIP to a temporary location. Replace just the live `Interface\AddOns\HunterForever` folder with the extracted HunterForever. Verify the path ends in `HunterForever\HunterForever.toc`, with no second HunterForever directory inside. Avoid addon manager updates during the test.
3. At character select, enable HunterForever. Disable HunterAmmoForever and HunterGod for your test hunter. Keep unrelated settings unchanged. A full restart is necessary for newly added files.

## 2. Hunter bar

| Action | Expected result |
|---|---|
| Run `/hf test hud` | The movable HUD shows an eight-second sample. The sample shows 420 arrows and six free slots. Wait for it to expire. |
| With a bow or gun equipped, run `/hf bar on` | The live count matches the equipped ammo. Free slots appear only if the client reports a matching quiver or pouch family. |
| Use `/hf bar ammo`, then change the amount of ammo | The number updates. Low stock uses the existing HunterForever threshold. No second sound plays. |
| Use `/hf bar range` and target a living hostile unit from a safe position in game | A broad range label appears when information is available. Clear the target and the label disappears. Some restrictions can leave it blank. |
| Use `/hf bar on`, then `/hf move`, drag the yellow Field bar box, run `/hf move` again and `/reload` | The position and mode persist. |
| Run `/hf bar off`, then `/hf errors` | The bar hides outside previews. Note the first new error. Restore with `/hf bar on`. |

If the command is missing, verify the live TOC ends in `FieldBar.lua`, the addon is enabled and you restarted the correct client. On a non-hunter the bar stays hidden.

## 3. Fieldbook in isolation

Quit the client. Copy the extracted Fieldbook folder beside HunterForever and verify `Interface\AddOns\Fieldbook\Fieldbook.toc`. Start WoW and enable Fieldbook. Disable GatheringTracker for this solo test if you want the same layout as the project profile. Leave it available for group play.

Use a fresh test character or substitute items you have no existing plans for. The add and recipe commands set the specified target. They replace previous targets with the same ID.

| Action | Expected result |
|---|---|
| `/fieldbook imports off` and `/fieldbook quests off` | Hide imported lists and quest rows for the arithmetic test. |
| `/fieldbook add 2770 8` | One Copper Ore goal with your current carried count out of eight. The ID may show until the item name is cached. |
| `/fieldbook recipe 2657 10` | Ten Copper Bar crafts require ten Copper Ore. The same row now targets **10**, not 18. Hover to see both sources. |
| `/fieldbook find copper` | Recipe search by English name. Click a recipe to add one craft. Use `/fieldbook recipes` for planned crafts and `/fieldbook unplan SPELL_ID` to remove a plan. |
| `/fieldbook session`, then move one tracked item into or out of inventory | The Goals tab shows the net difference from the reset count. This baseline restarts after a reload. |
| `/fieldbook mark 2770` in a mapped outdoor location, then `/fieldbook way 2770` | Coordinates appear in chat. With TomTom enabled, check for one temporary waypoint. Use `/fieldbook unpin` to clear it. |
| Optionally use `/fieldbook record on`, open a loot window, then `/fieldbook record off` and `/fieldbook history` | A visible item with an available link and position can appear once per loot window. A sighting means the item appeared in loot, even if left behind. Auto-loot may close before the link is available. |
| `/reload`, then `/fieldbook status` | Saved goals and locations persist. Recording should still be off. The panel starts closed. |

## 4. Test integrations one at a time

Run `/fieldbook imports on` and `/fieldbook quests on`. Open Goals. After each source change click **Refresh**. Individual sources can be absent.

- Watch a quest in the default log and check for its title and first available objective. A private Questie-only watch list may differ.
- Star a piece of gear in OneForAll for the current character, or add a recipe to its craft list. Confirm the wishlist item or direct materials appear.
- Track a hunt in GearQuestForever. Check that the item appears with a Hunt source.
- Add an item to Mastercraft’s personal tracking list. Shared-list mode is skipped. Confirm `/fieldbook status` reports any skipped source.
- Hover a missing material with Auctionator enabled and cached prices. Check the estimate equals the missing count times the cached unit price. No auction scan is started.

## 5. Clean up and report

Remove the test targets with `/fieldbook unplan 2657` and `/fieldbook remove 2770`. Use `/fieldbook forget 2770` for just that marker. Undo any test goals you created in the source addons. Deleting a Fieldbook goal does not remove an imported one.

For a failure, send the command, expected and actual behavior, first new Lua error including file and line, and which optional addons were enabled. Omit character identifiers. If the whole UI fails, exit the client, restore the backed-up HunterForever folder, disable Fieldbook and re-enable the previous specialists. Restore backed-up settings only if needed.

The [audit](addon_audit.md) covers local profiles, data provenance and limitations.
