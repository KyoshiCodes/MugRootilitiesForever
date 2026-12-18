# Mug Rootilities Forever (MRF)

**4.5.0 · WoW Forever · interface 16001**

### New in 4.5.0

- Guild Recruiting selects a nearby guildless player when you click the row. Out of combat, that click targets them with `/targetexact` on a secure button. The row highlights and the status line names the selection. **Invite Name** is the only control that sends a guild invite, and it invites the selected player by name.
- Names reported as `First, Surname` are normalized before targeting or inviting. A second invite for the same player is ignored for 30 seconds. The old copy box is gone.
- **Craft & Trade → Disenchant estimates** prices classic dust, essence and shard yields for carried uncommon, rare and epic armor and weapons. Listing Quote shows the same expected value. Prices come from MRF first and use TSM market value only when MRF has no quote. Nothing is disenchanted or posted for you.

### New in 4.4.0

- Trade Desk recommendations, bag advice, listing quotes, and the ledger show exact amounts using WoW’s gold, silver, and copper icons. Price Desk, Workshop and Economy use the same display.
- Ctrl-click an item in Trade Desk or use **Queue item** in Listing Quote. Open **Auction → Sell queue** to review those items and price their current stacks. The queue is saved per character and retains items that leave your bags.

### 4.3.0

- Open **Listing quote** in the Mug Trade Desk, run **/mrf trade quote**, or Shift-click a carried item in the Items tab. Choose a stack and compare vendor payout, the MRF estimate, TSM minimum buyout, and TSM market value.
- At an open auction house, choose a duration to see the game's deposit quote. The worksheet shows proceeds on the first sale, proceeds after one expiry, and the price per item needed to match a vendor sale after that expiry.
- Guild Recruiting shows a copyable target command for nameplate candidates. Paste it into WoW chat and press Enter, or select the player in the world.

### 4.2.0

- Open **Loot advice rules** in **/mrf trade desk**, or run **/mrf trade rules**. Fallback shows one MRF verdict when Mastercraft's loot verdict is off or unloaded. Compare shows both while you evaluate the match. Bag tips remain opt-in.
- Require a minimum auction gain in copper and as a percentage of the vendor payout. Hold Shift on a carried item to see stack values and the quote source. Quest items and equipped ammo are kept. Historical snapshots go to Review.
- For nearby Guild Recruiting candidates shown through nameplates, clicking a row fills in the exact target command. Press Enter to target, then use **Invite target** for the eligible current target.

### 4.1.0

- **/mrf style** adds translucent tavern artwork for menus and HUDs. Set Fill to 45%, 60%, or 75%. Scene offers Still, Motion, and Off. Seasonal art clears during combat.
- **/mrf trade desk** brings together Keep, Auction, Vendor and Review recommendations, optional bag tips, crafting tools, auction searches, and a personal ledger. The Providers sidebar keeps the current standalone tools accessible during migration.
- **/mrf recruit** opens a pinnable recruiting panel after you enable Guild Recruiting in Modules. Click a nearby player's name to target them, then use **Invite target** to send one guild invitation. The client must expose the player as a target, focus, mouseover, or friendly nameplate.

### 4.0.0

- Frost-Forged Tavern introduced Signature, Profile Match and Classic skins, four seasonal Mug crests, and explicit opt-in interface cues.

### New in 3.9.0

- In **/mrf consolidate overlap**, click a loaded provider to record it as the preferred owner for a feature. Right-click its row to clear the choice. The **Decisions** tab recalls saved choices for the current character.
- Label CPU and memory samples by activity and compare before-and-after values across reloads. The comparison shows changed activity or location and sorts by CPU or memory change.
- **/mrf style** adds optional **Menu sound** for opening the Launcher. Choose Off, Click or Bag and preview it.

### New in 3.8.0

- Use **/mrf consolidate overlap** to compare 20 feature groups. Search by feature or addon name, then open a group to see the detected settings and where to check other providers.
- Cycle **MRF prices** between **Hover**, **Shift**, and **Off**. The setting applies to Vendor Lens and Better Vendor Tools. Bag highlighting and restacking use their existing settings.
- Select **CPU** or **Memory** and click **Sample** for a resource snapshot of all loaded addons. Save one baseline per character, repeat the same activity after one change, and use **Compare** to see differences and newly loaded or unloaded addons.

### New in 3.7.0

- Open **/mrf navigation bookmarks** to save the current waypoint or import saved points from the active TomTom profile. Click a bookmark for MRF guidance. Right-click to remove it from MRF. Imported bookmarks remain available after TomTom is disabled.
- The **Waypoint** tab reads the client's current map pin and can place a client pin for the current MRF destination on supported maps. Coordinates accept an optional label.
- **/mrf consolidate cutover** links TomTom to Bookmarks and identifies the navigation workflows that still need it.

### New in 3.6.0

- Open **/mrf consolidate cutover** to review replacement candidates for the current character. The view checks enabled addons for required dependencies and shows whether to stage, test or hold a replacement.
- **Better Vendor Tools** brings MooreaTV’s BetterVendorPrice into MRF. It preserves price tooltips, bag cues, kept items, full-bag alerts and restacking. While the standalone is loaded, run **/mrf vendor stage** to import its preferences. Disable BetterVendorPrice for that character and reload to try the MRF module. Open **/bvp config** for settings.
- Players who use Questie without recording or contributing traces can trial disabling **QuestieTrace**. Keep Questie and its database components enabled.

### New in 3.5.0

- **/mrf consolidate** groups the character's enabled and installed addons into families. Open a family to check MRF coverage, remaining features, versions, activation and required addons. A recorded client check follows the specific versions and activation state you tested.
- **/mrf navigation** stores a local waypoint and offers a compact heading HUD. Select **Preferred provider: MRF** to send existing destination buttons to it. It uses map-relative headings in the destination zone and gives the target map and coordinates elsewhere.
- **/mrf price desk** stores manual unit price estimates and shows retained price snapshots. MRF uses a current provider price when available, then a manual estimate. With the provider removed or disabled, the latest saved estimate is also available. Capture tracked prices while providers are available to keep a local history.

### New in 3.4.0

- In **/mrf style → HUD identity**, select Field Dock or Launcher to set its accent independently. Profile, Class and Faction are available for either surface. Choosing an accent with Both surfaces selected applies it to both.
- Use **Undo transfer** in the hold panel or **/mrf launcher hold back** to return to the layout you held before the most recent transfer. The deadline stays in place.
- Use **/mrf hud preview 1**, **2**, or **3** to open that comparison and outline its currently hidden widgets. Your favorite remains selected.

### New in 3.3.0

- Choose **Field Dock**, **Launcher**, or **Both surfaces** in **/mrf style → HUD identity** before setting the artwork. Existing artwork carries over to both surfaces. One surface can use class motifs while the other uses the character portrait or stays off. The accent setting remains shared.
- Right-click a saved layout number in the launcher to transfer an active hold with its original deadline. Shift-click starts a new hold at the configured length.
- Shift-right-click the Field Dock logo or run **/mrf hud favorite edit** to manage the favorite set. A regular right-click still starts its preview.

### New in 3.2.0

- **Theme the Field Dock and launcher.** Open **/mrf style → HUD identity** and choose **Class motifs** or **Race & faction**. Class motifs use native WoW icons for all nine Forever classes. Hunters show their equipped ranged weapon and ammo icons plus the active pet portrait when available. Race & faction uses your character portrait, class icon, and faction badge. Independently choose a profile, class, or faction accent. Artwork is off by default and choices are saved per character.
- **Transfer a launcher hold.** In **/mrf launcher hold**, click another saved layout while a hold is active. Its remaining time and your Auto rules carry over.
- **Preview your favorite HUD set from the dock.** Right-click the MRF logo in the Field Dock to preview its hidden members. Left-click still opens the launcher.

### New in 3.1.0

- **Adjust an active hold.** Right-click **Auto: Held** or use **/mrf launcher hold**. Add one or five minutes to the time left, switch to **Until resumed**, or restart the hold at your default length. Use **Resume Auto** to return to your current activity rule.
- **Keep and extend HUD sets.** Choose **Add current picks to set** to add newly selected widgets while preserving its current members, including widgets that are visible or unavailable. Each set still holds up to seven.
- **Open your favorite comparison.** Choose **Make favorite** on a saved set, then run **/mrf hud favorite** or assign **Favorite HUD Set** to a launcher slot. It opens the saved set and previews the members that are currently hidden.

### New in 3.0.0

- **Adjust your launcher hold.** In **/mrf launcher rules**, choose a hold length of one, five or ten minutes, or **Until resumed**. The launcher shows the time left. Click **Auto: Held** when you want the current activity rule back. The length is saved per character and applies to new holds. A hold ends if you reload.
- **Save HUD comparisons.** In **/mrf hud hidden**, Shift-right-click the widgets you want to compare, then switch to **HUD sets** and save the picks in one of three named slots. Open **/mrf hud sets** later to recall the hidden members, or right-click a set to preview them directly. Restored or unavailable widgets remain in the saved set for future comparisons.

### New in 2.9.0

- With Auto on, **Shift-click a layout number** or enter **/mrf launcher hold 1**, **2**, or **3**. The selected layout holds for five minutes, then your Auto rules resume. Click **Auto: Held** to resume immediately. Hover it to see the time left. Clicking a number normally still switches to manual mode.
- In **/mrf hud hidden**, use **Find hidden widgets** to filter by name. **Shift-right-click** up to seven rows, then click **Preview selected** to compare them across pages and searches. **Clear picks** clears the selection. With no picks, **Preview page** outlines the current filtered page. Left-clicking a row still restores its widget.

### New in 2.8.0

- In **/mrf launcher rules**, assign an optional **Dungeon or raid** layout. When assigned, it takes priority over an active Session Meter run in party and raid instances. With no assignment, your existing recording and General rules apply. The rules panel explains the resolved layout. Right-click **Auto** in the launcher header to open the rules.
- In **/mrf hud hidden**, click **Preview page** to compare up to seven numbered, color-coded outlines at once for eight seconds. The numbers match the visible rows. Right-click the button to clear all outlines or right-click a row for its five-second single preview. The actual widgets stay hidden.

### New in 2.7.0

- Open **/mrf launcher rules** to assign a saved layout for general play, an active Session Meter recording, and battlegrounds or arenas. Turn on **Context switching** to use these rules. PvP takes priority over recording, and any unassigned rule uses the last manually selected layout. Choosing a numbered layout turns Auto off. Auto also pauses while editing shortcuts or during combat.
- In **/mrf hud hidden**, right-click a row to preview its saved screen position and size for five seconds. The outline stays click-through and leaves the widget hidden. Left-click still restores the widget. Closing the review or entering combat cancels the preview.

### New in 2.6.0

- Switch launcher layouts with the numbered buttons in the header or **/mrf launcher 1**, **2**, or **3**. The accent underline marks the current layout. Hover a number for its name. An unused slot opens layout setup so you can start from defaults or copy the active layout.
- Open **/mrf hud hidden** to see registered MRF widgets with Hidden visibility. Click a row to restore its previous filter if the overlap review hid it, or to use Normal visibility. **Restore audit hides** only restores displays hidden through the overlap review. Hidden HUD is also available as a launcher shortcut.

### New in 2.5.0

- Open **/mrf launcher layouts** or click the current layout name on the launcher. Each character can keep three named layouts, each with its own slots and card density. Start a new layout with defaults or choose **Copy active here**. Your existing launcher becomes Layout 1.
- In **/mrf hud overlap**, click a feature to see loaded providers and display controls. Hide or restore the Hunter ammo bar, transit strip, PvP warning or Session Meter without disabling its module. The watched quest action changes only the compact dock's watch rows. Right-click a feature to jump to its MRF settings.
- The HUD Editor now links directly to the overlap review. A display hidden through the review remembers its previous visibility filter for restoration.

### New in 2.4.0

- Open **/mrf launcher edit** or choose **Edit shortcuts** in the launcher. Click a slot to search for a tool. Assigning a tool already on the launcher swaps its two slots. Use **Clear slot** to free space or **Restore defaults** to restore the original eight shortcuts.
- Use **Compact cards** to reduce the launcher's height. Hover for the description. Your layout and density are saved per character. Shift-click the Field Dock logo or ElvUI DataText to go straight to editing.
- Open **/mrf hud overlap** to compare possible duplicate displays and alerts by feature. The review uses loaded provider and enabled MRF module state. Hover each row for the comparison, or click to review the MRF feature.

### New in 2.3.0

- Open **/mrf launcher** or click the MRF logo on the Field Dock for eight shortcuts. The launcher indicates which tools need to be enabled.
- In **/elvui → DataTexts → Panels**, select **MRF Launcher** for an open slot. It uses the slot's existing font and panel styling, including on ElvUI layouts configured by MerathilisUI. Left-click opens the launcher. Right-click opens Modules.
- Shared panels have distinct headers and content rows with an accent underline for the active section. **/mrf style** follows the ElvUI profile palette when available, with subtler MerathilisUI stripes. The classic theme, custom accent and scale controls remain available.

### New in 2.2.0

Open **/mrf project runs** to see which receipts from your current and saved Session Meter runs match the active material project. Click a run for item quantities and recorded zones, then open the run in Session Meter or click an item for Drop Explorer. Hourly rates appear after at least one minute of active time.

### New in 2.1.0

Open **/mrf project transfers** to review the active project's shortages against live bank stock and saved same-realm character snapshots. Click an item for the character, container, quantity, and snapshot date. Check saved stock and binding before transferring. Loot Receipt now includes materials from the active project, even in tracked-pickup mode. Click a project pickup to return to its list.

### New in 2.0.0

- **Save material projects.** Open **/mrf project** to manage three named lists per character. Enter an item ID or link and the quantity you want to carry. Click a material to edit it or right-click to remove it.
- **Turn a recipe scan into a project.** Open a changed recipe in **Workshop → Recipe check**, then choose **Add scanned materials to project**. This copies the full scanned quantities for the batch and keeps the larger target for any material already on the active list.
- **Work through the shortages.** Open **/mrf project sources** for current bank stacks, cached auction quotes, item locations and farm suggestions. With the bank open, farming and purchase estimates use the shortfall after unlocked bank stock.
- **Keep progress on screen.** **/mrf hud project** adds an optional shortcut to the compact Field Dock. Farming Readiness can also open project sources.

### New in 1.9.0

Toggle **/mrf hud dungeon** to preview up to two priority loot targets from your current instance in the compact Field Dock. Click an item for Loot Review or the header for the full shortlist. Priority pickups appear first in the Loot Receipt HUD, and saved dungeon pickup history records whether an item was marked when you received it.

### New in 1.8.0

Alt-click a saved Dungeon Loot Target or choose **Mark priority** in Loot Review to add it to your shortlist. Open **/mrf dungeon priority** to see marked targets, with your current instance first. Use **Show owned** to include gear already carried or equipped. Readiness → Dungeons shows the count of marked targets that are needed or still need a count check.

### New in 1.7.0

Open your bank, then choose **Bank pick** from **/mrf class restock** or run **/mrf class bank**. The pick list shows which live stacks cover your kit shortages and how many items to withdraw. Click to outline a stack, or Shift-click to keep the list open. Kit Restock uses unlocked bank stock to show what remains to buy or farm.

### New in 1.6.0

Open **/mrf class restock** to see which Class Supply Kit items are below their Bag Desk targets. The view shows carried shortages, cached Auctionator estimates, and items that need a target or a readable count. Click a shortage for Supply Run, or use **Farm kit shortages** to find saved farms for just those items. Readiness also shows the kit's status and opens the same restock view.

### New in 1.5.0

In **/mrf drop sources ITEM → Farm spots**, right-click up to 12 spots on one map. Open **Farm trip** to preview the stop order and see what fits in each itinerary. Choose nearest-first or selection order, use **Map batch** to preview the selected pins, then choose a destination and click **Save batch**. Spots that do not fit stay selected for another itinerary.

### New in 1.4.0

Open **/mrf drop sources ITEM → Farm spots** to see mapped places where Session Meter attributed that item to a single creature. Rows show recorded units and the number of contributing sessions. Use **Show map** to view the pins, click a row for directions, or Alt-click to save it to the active itinerary. Pins use the recorded player position at pickup.

### New in 1.3.0

Open **/mrf drop sources ITEM** with an item ID or pasted link to find the creatures that may drop it. The list combines confirmed personal receipts from current and saved runs with possible drops from the installed QuestieDB. Observed entries show quantities and the zones where your runs recorded them. Pick a creature to open its normal drop list, or use **Creature drop sources** from Item Locations and Supply Run.

### New in 1.2.0

Open **/mrf pvp review** to compare the last 24 hours, 7 days or 30 days with the preceding period of the same length. Switch between all PvP, world PvP, and battlegrounds or arenas. Click a rival, zone or class to see the results behind that comparison. Right-click a rival to open their retained profile. The coverage row shows the oldest dated result, and partial windows are flagged when the 60-result history limit cuts into them.

### New in 1.1.0

- **Work through your queue.** Open **/mrf action queue**, Shift-click to mark an action done or reopen it, and choose **Hide done** to focus on unfinished work. Use **Reorder** to move actions up with left-click or down with right-click. **/mrf action next** opens the first unfinished action with an enabled tool.
- **Preview next actions.** **/mrf hud queue preview** shows up to two unfinished actions beneath the compact Field Dock. Click to open one or Shift-click to mark it done.
- **Find tools by name.** Dashboard search ranks exact names and title matches above description matches. **/mrf tools dungeon loot** now opens Dungeon Loot Review when you press Enter.

### New in 1.0.0

- **Find tools.** Open **/mrf tools** or search directly with **/mrf tools dungeon loot**. Press Enter to open the first matching tool. Right-click a tool to favorite it, and use Dashboard → Recent to revisit tools opened from Dashboard.
- **Check readiness.** Use **/mrf readiness** for Adventure, Dungeons, PvP and Farming. The opening tab follows your instance or an active farm session. Click a row to open the tool behind its live summary.
- **Build a personal action queue.** Right-click a Readiness row to add or remove it. **/mrf action queue** opens the list. **/mrf hud queue** toggles a compact Field Dock shortcut with the queued count.
- **Review standalone overlaps.** Open **/mrf audit → Compare**, pick an addon, and record whether to keep its standalone feature, use MRF for it, or retest in-game. These are character checklist decisions.

### New in 0.99.0

In **Workshop → Recipe check**, click a changed recipe to compare the catalog and scanned requirements for your planned batch. With no Fieldbook plan, the comparison uses one craft. Workshop shows carried quantities, bag shortages and estimated purchase costs from cached Auctionator quotes. Click a reagent for Item Locations, or choose **Find farms for scanned shortages** to look up confirmed needs from the scanned recipe.

### New in 0.98.0

Open your profession, then open **/mrf workshop → Recipe check → Scan recipes**. Workshop compares readable reagent quantities with the bundled catalog. Hover over a changed recipe for every material difference. The scan is read-only and reports incomplete or variable material lists separately.

### New in 0.97.0

When Forever Dungeon Journal lists multiple sources for a reviewed item, click **Source 1/N** to cycle through them, including shared boss loot. **Open source** opens the selected alternate encounter when the journal supports it. **Update source** selects that source for the Wishlist. Reopening review selects the saved source when it is still listed.

### New in 0.96.0

Open **Dungeon loot review** from a saved Dungeon Target or use **/mrf dungeon loot ITEM**. **Review item** looks up the current Forever Dungeon Journal source. If it differs from your saved source, compare the two and choose **Update source**. Your completion flag and earlier pickup records keep their original values.

### New in 0.95.0

Open **/mrf class kit** or the **Supply kit** tab in Class Field Guide. Add up to 12 items per character by ID or pasted link. Each row shows how many you carry and any Bag Desk target or shortage. Click an item for its locations, Shift-click to toggle shopping priority, and right-click to remove it from the kit. Its Bag Desk target and priority stay saved.

### New in 0.94.0

Warlocks can open **Class Planner → Pet care** for active demon status, visible pet abilities and autocast settings, and carried Soul Shard, Healthstone, and Soulstone counts. Soul shards use the existing Bag Desk target for shortage checks. Click a carried supply for Item Locations. **Field Guide → Supplies** shows the same counts. The stone rank list was checked against the installed ElvUI bag data.

### New in 0.93.0

In **Class Planner → Pet care**, click **Pet food reserve** to cycle through no minimum, 5, 10, or 20. The reserve counts food the active pet can eat, skips items on your never-feed list, and shows how much gives full feeding benefit. Click a food to open Item Locations for bank counts, Bag Desk targets, and restocking options. The Field Guide Supplies tab shows the same reserve.

### New in 0.92.0

Run **/mrf hud watch** to toggle a watched-quest preview beneath the compact Field Dock. It shows up to three available quests with the pinned quest and ready turn-ins first. Click a quest to toggle its dock pin, or right-click to open the full watchlist. Fold the dock to hide the preview.

### New in 0.91.0

Choose **Plan shortage** in Item Locations or run **/mrf supply item** with an item ID or link. Supply Run opens directly to that item's sources and shows what remains after potential transfers, alongside available merchant and farming estimates. The planner uses your live bank count when the bank is open and a saved estimate otherwise. Use **Item locations** to return when you opened the plan from an item page.

### New in 0.90.0

Open an item in **/mrf where** and select **Supply target** to set or edit its manual Bag Desk quantity. The item page shows your current shortage and priority status. Right-click **Supply target** to toggle priority. Enter zero to clear the manual target. Recipe and other provider goals still contribute to the effective quantity.

### New in 0.89.0

Open **/mrf where** and search by part of an item name, an item ID, or a pasted link. Name results include live bags, your open bank, and saved bag and bank snapshots. Live data takes precedence over the corresponding current-character snapshot. Click a result to see the individual character counts and snapshot dates.

### New in 0.88.0

Run **/mrf where** followed by an item ID or link, or click a saved bag search result. Item locations shows your current bag count, your live bank count while the bank is open, and recorded bags and banks on other characters. If a live count is unavailable, the view shows the saved count and date when available. Click your bag or bank row to open its slot locator.

### New in 0.87.0

Open **/mrf quest map** or choose **Map watched** in Quest Desk to see watched objectives and turn-ins with usable coordinates. World Atlas lists points on your current map first. Click a quest for directions, right-click it to show watched pins on its map, or Alt-click to save it to your itinerary. The Watched quests view respects the Quest layer setting.

### New in 0.86.0

Run **/mrf errands watched**, or choose **Watched errands** from Quest Desk’s Watched view. Errand Planner shows watched quests that are ready to turn in and identifies those with a usable turn-in pin. **Stage filtered** adds only mapped quests from that view to the draft. Review the Route tab and add the staged stops to an itinerary when ready.

### New in 0.85.0

Use **Watch** on a Quest Desk row to keep it in a per-character watchlist. Open **Watched** or run **/mrf quest watch** to see watched quests, completed objective counts and the next objective. The watchlist supports up to 30 quests and keeps the existing single dock pin available. Turning in a quest removes it from the list. If an entry becomes unavailable, use **Unwatch** to clear it.

### New in 0.84.0

Pin a faction in **/mrf pace → Reputation**, then open **Rep goal** or run **/mrf rep goal** to enter a net reputation target. Progress starts when you set the goal and carries across saved Session Meter runs. Gains and losses count while recording. The Zone pace HUD shows goal progress and estimates time remaining when your measured rate is positive. Editing a target keeps your progress. Clear the goal to start over.

### New in 0.83.0

Open **/mrf pace → Reputation** to pin a faction from the current session or saved Farm Zones samples. The Zone pace HUD shows net reputation per hour once it has at least one minute of measured time. **Whole zone** combines visits in this run. **Recent visit** uses up to five minutes and needs enough samples for the pinned faction. Right-click the faction row in Pace to open its saved zone rankings, or clear the pin from the Reputation tab.

### New in 0.82.0

Open **/mrf farm reputation** or the **Reputation** tab in Farm Zones. Save a run with at least one minute of measured time in a zone to compare factions by net reputation per hour. Select a faction and then a zone to see the contributing runs. Reputation is assigned to the zone where the client reports the change. A zone needs a gain or loss for the selected faction to appear. Its rate includes qualifying runs in that zone with zero change. Runs saved before 0.82.0 keep their session totals and supply no zone reputation samples.

### New in 0.81.0

Saved docks in **/mrf itinerary** show live timetable estimates. Alt-click a dock in the Trip tab to pin it to the Departures HUD. The Itinerary HUD also shows the departure estimate for its next dock, alongside the travel ETA when Shortest Path supplies one. Matching older dock stops are recognized by their saved map, coordinates, and destination name.

### New in 0.80.0

Open **/mrf transit** and Shift-click a route to pin its arrival and departure estimates to the HUD, even away from the dock. The single pin is saved per character and takes priority over nearby departures. Right-click the HUD or run **/mrf transit pinned** to reopen the pinned route, get dock directions, or clear it. Estimates use the existing timetable and display its uncertainty. The HUD hides during combat.

### New in 0.79.0

Run **/mrf dungeon pickups** and right-click a record to see the retained pickup count and quantity for that item. You can also append an item ID or pasted link to the command, or right-click a tracked dungeon pickup in Loot Receipt. The pickup shows where you received the item. Its tooltip shows the Wishlist source recorded at the time, including the boss, quest, or trash detail when available. The history retains the last 50 tracked pickups.

### New in 0.78.0

Open **/mrf dungeon sources** or the **By source** tab in Dungeon Targets to group saved loot targets by dungeon and journal source. The current instance appears first. Each group shows needed, unknown, owned and completed counts. Open a group to review items or Shift-click them to toggle completion. Use **Loot targets** in Dungeon Loot Review to return to the same group and page.

### New in 0.77.0

Open **/mrf wishlist** to see item icons and live status counts, or use **/mrf wish** followed by an item ID or a pasted item link. Cycle through All targets, To collect, On hand and Completed. To collect includes items whose count the client could not verify. On hand reflects bags and equipment, excluding bank stock. Shift-click an item to toggle the same completion flag used by Gear Targets. Right-click removes it.

If an item saved by link has a known dungeon source, open it in **/mrf dungeon loot** and choose **Attach source**. Re-adding the item by ID or link preserves its source and completion.

### New in 0.76.0

Run **/mrf command**, choose an encounter, then open **Targeting**. PvP Watch alerts save the first 24 confirmed targeting intervals per fight. Each row shows the opponent with their class badge, the first and last confirmed times relative to combat start, and why sampling ended. If an opponent targets you again, a new interval begins. A sampling gap longer than three seconds closes the old interval. A single confirmed sample shows 0.0 seconds of elapsed observation.

### New in 0.75.0

Open **Threat Radar → Recent** or **/mrf radar recent** to see ended targeting observations from the last 90 seconds. **Target switched** means the client reported a different target. **Lost contact** means the enemy dropped out of the visible sample. **Target unconfirmed** means the enemy was visible but its target could not be verified.

Each row shows how long the enemy was observed targeting you and how recently the observation ended. Opponents targeting you again return to **Visible**. The Recent list is temporary. PvP Watch also refreshes when a watched unit changes targets.

### New in 0.74.0

**PvP Watch** shows how long a visible enemy has been observed targeting you. When a targeting enemy starts a readable cast or channel, it moves up the attacker list and the strip shows its spell icon, name, and remaining cast time. The spell destination is unknown. Toggle both details separately under **HUD Alerts → PvP**. Threat Radar shows the same live cast and targeting context.

**/mrf bank find** now accepts a pasted WoW item link as well as an item ID.

### New in 0.73.0

Open **/mrf bank pick** while your bank is open. The live pick list matches all confirmed priority shortages to bank stacks in one scan. It shows how many to take from each slot, stops allocating once an item’s goal is covered, and labels locked stacks separately. Carried counts and bank changes refresh the list.

Click a stack to highlight it, or **Shift-click** to keep the list open while it highlights. The current character’s bank source in Priority transfers also links to this list.

### New in 0.72.0

With your bank open, click an item in your current character’s **Priority transfers → Bank** pick list, or use **/mrf bank find ITEM_ID**. The live view lists matching stacks with their bank bag and slot. Click a stack to outline its visible slot. If the button cannot be verified, the coordinates still tell you where to look. Items stay where they are until you move them.

### New in 0.71.0

Open **Priority transfers** from Bag Desk’s **Priorities** tab or run **/mrf priority transfers**. The pick list groups confirmed shortages by the bank or alt bags where stock was recorded. Open a source to see item quantities and the snapshot timestamp. The list updates as your carried counts change.

**Uncovered priority supplies** shows the remaining quantities after saved stock. If your bank is open, use **Refresh bank snapshot** to update that character’s counts before making a transfer.

### New in 0.70.0

Open **Bag Desk → Priorities** or **/mrf bag priorities** for a single list of marked items across Fieldbook, crafting and shopping targets. Shift-click a goal in **Materials** or **Supplies** to toggle its priority. The list separates confirmed shortages, unavailable bag counts, filled goals and items without a target. Saved bank and alt stock is shown where available.

Use **Priority errands** to review just those shortages in Errands. Click an item for bag locations, or right-click a shortage for saved farm suggestions when Session Meter is enabled.

### New in 0.69.0

Open **Trip Tasks → Priority** or **/mrf trip priority** to see vendor stops with outstanding priority supplies on the active itinerary. It distinguishes confirmed shortages from goals that need checking and updates as your bags change. **Map priority** plots those stops.

In **Trip Tasks → Route**, cycle **Route order** to **Priority first** to put confirmed priority vendors ahead of other destinations when you launch. The **Open tasks** travel HUD has a separate **Priority supplies first** setting.

### New in 0.68.0

In **Errands → Supplies**, Shift-click a shortage to toggle the same priority used by the merchant budget. Switch to **Priority only** and click **Stage priority** to stage just the quoted priority items, even when a merchant sells other supplies. **Errands → Route** and **Trip Shopping → Trip list** label the stops that cover priority items.

Use **Order** in the staged Route to put priority vendors first. The preview, map and itinerary save use that order when you have limited space. Saved stops keep their existing order.

### New in 0.67.0

Right-click an item in Trip Shopping to mark it as a **shopping priority**. Priority is saved per item on your character and carries between merchants. Budget checks priority items first, cheapest within each group. A priority item with no valid quote or insufficient funds stays visible, and other goals can still fit. You can set priorities on a saved merchant checklist before visiting.

Turn on **Budget preview** under **Trip Shopping → HUD** to show the same order, affordability, and budget remainder in the compact merchant HUD. Click its header to open Budget.

### New in 0.66.0

At a planned merchant, open **Trip Shopping → Budget** or **/mrf trip shopping budget**. The preview uses your carried coin and an optional cap, which you can enter as copper or as an amount like **2g 50s**. The cap is saved per character and applies to the current checkout. The preview lists the cheapest complete goals first using merchant bundle sizes, shows the subtotal and remaining budget, and lists unavailable quotes separately. Click an item to locate it in the merchant window.

### New in 0.65.0

Open **Trip Shopping → Quote review** or **/mrf trip shopping quotes** while visiting a planned merchant. Each live offer shows the price difference against the saved price scaled to the same bundle quantity. Missing stock or unreadable counts are labeled. Click a quoted item to locate it in the merchant window.

Use **Save quotes** to update the changed offers on this merchant stop in the active itinerary. Unavailable items keep their saved estimates.

### New in 0.64.0

Staged supply goals keep their chosen merchant when changing zones as long as its saved quote still covers the shortage. **Errands → Route** shows replacement merchants for goals whose quotes changed. Click **Replace quotes from …** to move eligible goals to the current suggestions. Goals without a quote stay in the draft. Saving to an existing merchant stop updates the matching quotes and keeps its other shopping items. Any goals the itinerary did not receive stay staged.

Older drafts can still be saved. To track specific supply goals in a merchant stop staged in 0.63.0, remove it and stage it again from Supplies when a quote is available.

### New in 0.63.0

**Errands** remembers staged quest and vendor stops and your chosen itinerary on each character. After a reload, **/mrf errands** opens the draft if you have one. Use **/mrf errands route** to go directly to Route. Quest pins and vendor quotes are checked again before saving.

A stop with no current match appears as **Unavailable**. It stays in the draft until a match returns or you click to remove it. Map and itinerary actions use the ready stops. Turning in a quest removes its staged stop, and adding stops to an itinerary clears the ones it accepted.

### New in 0.62.0

Open **Errands → Route → Choose trip** to compare capacity and existing matches across your three saved itineraries. Choose a destination, then use **Add to trip** to save there. Your active itinerary and any running route stay in place. **Follow active trip** restores the default destination. When saving to the active trip, use **Route open tasks** to review the remaining quest and shopping stops.

**Itinerary → Add stops → Add active farming circuit** works again. Repeated imports continue to skip duplicates.

### New in 0.61.0

In **Errands**, use **Stage filtered** to stage every mapped turn-in matching the current filter, or **Stage vendors** to stage the suggested vendors for your supply shortages. The **Route** tab shows the active itinerary, how many stops will be added or matched, how many will stay staged, and the estimated cost of staged supplies. **Map staged** opens numbered quest and supply pins. Review the plan before clicking **Add to trip**.

### New in 0.60.0

Open **/mrf errands turnins** or click **Quest errands** in Quest Desk. Turn-ins lists ready quests from your quest log, with saved reward details when available. Cycle **All ready**, **This map**, or **Reward plans**. Mapped quests on your current map appear first. Left-click a mapped row to stage it, or right-click for directions. Add the staged quests and supply vendors together from the **Route** tab. Readiness and map changes refresh the list. Quests without a visible turn-in pin stay visible for reference.

### New in 0.59.0

In **Dungeon Targets → Choose dungeon**, select **Leveling** or **PvP score** to put the dungeon with the strongest needed Wishlist item first. Each row shows how many needed items improve the score, how many could not be scored, and how many have unknown ownership. Hover to see the best item and what it would replace. The ranking uses your current equipment and saved Journal targets. Click a dungeon to see its full list.

When you open a target or recent pickup in **Loot Review**, the **Loot targets** button returns to the same view and page.

### New in 0.58.0

In **Dungeon Targets**, cycle **By status → Leveling → PvP score** to rank your active Wishlist targets against equipped gear. The score uses the same class stat priority and slot comparison as Dungeon Loot Review. A positive or negative score reflects the included stats. Uncached or unsupported comparisons stay visible below scored items with an explanation. PvP uses extra Stamina weight and carries its recommended slot into Loot Review. The last sort mode is saved per character.

### New in 0.57.0

Use **/mrf dungeon pickups** or the **Pickups** tab in Dungeon Targets to see the last 50 personal receipts for saved dungeon targets. Loot Receipt records the quantity, time, and location, and the history survives reloads even when the HUD is off. The listed location is where you received the item. The Wishlist source remains separate.

Shift-click a target to mark it complete once you're done pursuing it. Completed targets stay in Wishlist and appear under **Completed**, even after leaving your bags. Shift-click again to reopen one. Picking up an item updates the history without automatically changing your target status.

### New in 0.56.0

Open **/mrf dungeon targets** or **Loot targets** in Dungeon Prep. The list shows Wishlist items with a Dungeon Journal source. It starts with your current dungeon when available, and you can choose a dungeon before entering or view all targets. Owned and equipped items are hidden by default. Use **Show owned** to include them. Unavailable counts stay visible for review.

Pick up a saved dungeon target and it will appear in Loot Receipt, including when the optional HUD is set to tracked pickups. Click the receipt or target row to review the item. Right-click a target row to open its source in the journal.

### New in 0.55.0

Open **/mrf dungeon loot** and enter an item ID or paste a WoW item link, or choose **Review loot** in Dungeon Prep. MRF checks the installed Forever Dungeon Journal for a boss, trash, or quest source, and compares cached stats with your equipped gear. Save the item to Wishlist to keep the source with it. Reopen the source directly from the review or from its Wishlist entry.

You can still compare an item or save it without a journal source. Existing Wishlist entries keep their saved source when you review the same item again.

### New in 0.54.0

Open **/mrf bag locations** to see one row per carried stack, with its bag, slot, and quantity. Search by name, category, or item ID and cycle the bag filter to narrow the list. Shift-click an item in Bag Desk's Carried tab to jump straight to its stacks.

Click a stack outside combat to outline its slot in the default or ElvUI bag window when MRF can confirm the button. If a bag layout exposes no matching button, the listed bag and slot still tell you where to look. The locator leaves the item in place.

### New in 0.53.0

Open **/mrf dungeon prep** or the Dungeons tab in the Class Field Guide. Review your bag and repair status, class role, and encounter reminders. If installed and enabled, LFG Forever and Forever Dungeon Journal open from here, including the journal's live tracker and saved run log. In a supported dungeon the journal shortcut opens that dungeon directly.

### New in 0.52.0

Run **/mrf run compare live** to compare your current or paused Session Meter recording with a saved run. MRF suggests a same-tag reference when available, preferring one with at least a minute of recorded time. Use **Select runs** to choose a different reference or put the current session on either side.

Summary, Loot and Zones update while recording. The live side uses measured active time, so pauses stay out of hourly rates. When you save the current run, the comparison keeps it selected under its saved title.

### New in 0.51.0

Open **/mrf run compare** or **Compare run** from a Run Journal entry. MRF suggests an earlier run with the same farm tag when possible. Pick either side under **Select runs**, or use **Swap A and B**.

Compare XP, net gold, personal loot, group kills, and reputation as totals or per active hour. **Change** is run A minus run B. Hourly values require at least one minute of measured time. Loot compares item quantities, and Zones shows the time, XP, and gold attributed to each location.

### New in 0.50.0

Open **/mrf run journal** to find saved sessions by title, farm tag, notes, or recorded zone. Enter a search and press Enter. Use the filter to show protected, tagged, or annotated runs.

Click a run to edit its title, tag, and notes. Shift-click opens the same editor from the Run Library. After saving a farm tag, **Start tagged run** starts a separate Session Meter recording with that tag. The original record stays available. Save or resume any pending session before starting another.

### New in 0.49.0

Choose **Recent visit** under **Pace window** in **/mrf pace** to compare your last five minutes of measured activity with your whole-zone pace and saved runs. The existing Zone pace HUD follows that selection. The recent window starts fresh when you change zones or resume recording, and it shows rates after one minute. A newly pinned material may need a separate minute before its recent rate is available.

### New in 0.48.0

Open **/mrf pace** to see XP and net gold per hour in your current zone alongside your saved pace for that zone. Rates appear after one minute of measured time and combine repeat visits within the active run. At a positive XP pace, MRF estimates the time to your next level from your remaining XP.

Pin a material from Bag Desk or use **/mrf pace 123** with an item ID. The view shows your confirmed receipt rate and estimates how long a tracked shortage will take to fill. Switch **Meter display** to **Zone pace** to put those details on the existing Session Meter HUD. Paused runs keep their recorded rates and suspend estimates.

### New in 0.47.0

Farm Zones can now use a session that crosses zones. Session Meter records active time, XP, and net gold by zone. Each zone needs at least one minute of recorded active time in that run, and repeat visits to the same zone are combined. Material rankings use receipts recorded in the matching zone.

Open **Zones** in Session Meter to review the split for a current or saved run. Time and gains that cross an uncertain transition show under **Unassigned transitions** and stay out of the zone rankings. Older saved runs keep their existing single-zone comparisons. A resumed run from an older release retains its previous totals, and only its newly recorded portions qualify for the zone split.

### New in 0.46.0

Open **/mrf farm zones** to compare leveling XP, net gold and material yields across your saved sessions. Rates divide total gains by total active time, so a short run does not carry the same weight as a long one. Each zone shows its run count and duration. Runs shorter than a minute, mixed-zone runs and runs without usable zone evidence stay out of the comparison.

Materials uses Bag Desk shortages, or enter an item ID with **/mrf farm zones 123**. Material estimates use personal loot receipts and include zero-drop runs in the time total. Select a zone to inspect the contributing sessions and plot observed enemy locations. For material comparisons, the map includes only enemies linked to that item's receipts.

### New in 0.45.0

Click a quoted item in **Trip Shopping** or the compact **Merchant HUD** to locate that offer in the vendor window. With the Buy tab open, MRF can turn to the offer's page and outline its item button. If the native button cannot be confirmed, MRF reports the page number. You decide what to buy and use the normal vendor controls.

Use **Hide filled** on the full Merchant checklist to focus on outstanding goals, and **Show all** to restore the complete saved plan. Missing counts and stock issues remain visible. On the compact HUD, click the header for the checklist or a quoted row to locate the item.

### New in 0.44.0

Enable the compact **Merchant HUD** from **/mrf trip shopping hud**. It appears beside a matching merchant on the active itinerary and shows up to three remaining goals, current whole-bundle prices and any gold shortfall on a complete quote. A partial total covers only the goals the shop can quote. Carried counts, stock and money changes refresh the list, so completed items drop out as you shop.

Click the strip for the full checklist, right-click to fold it, and Shift-drag to place it. It also uses the HUD Editor and the MRF theme. The strip closes with the shop. Purchase items in the normal merchant window.

### New in 0.43.0

PvP Watch shows enemy class icons, class-colored names, levels and class names when those details are visible to the client. The targeting strip puts marked nemeses first when priority is enabled. Set **Attacker detail rows** under **/mrf alerts → PvP** to show zero to three opponents. Harmful effects keep their own line, and clicking the strip opens Threat Radar for the rest of the list. Threat Radar shows the same level and class information on new observations. Duplicated target, focus and nameplate tokens count as one enemy, and missing details are marked unknown.

The **/mrf trip route** preview now shows whether Shortest Path is ready. Start tasks is disabled while combat, an unavailable provider or another owner's route prevents launch. You can still inspect the preview and its map.

### New in 0.42.0

Open **/mrf trip route** or the Route tab in Trip Tasks to preview a route for ready turn-ins and outstanding supply goals. Stops you already visited remain eligible while they have work to do. The preview groups tasks at identical coordinates into one destination. Choose itinerary order or bring stops on the current map to the front. Enable Include checks to add stops with unconfirmed status. Quests with unfinished objectives or a known failure stay off the turn-in route.

Click Start tasks to hand the preview to Shortest Path. It protects active routes owned by other addons. Arrival records the travel visit, and the quest or supply task remains open until its own progress is confirmed. The route is recalculated each time you start it. Use Itinerary to stop the route or the Task route Field Dock shortcut to reopen the preview.

### New in 0.41.0

Choose **Open tasks** in **/mrf itinerary hud** to put the next errand on the existing travel HUD. The strip shows your next quest or supply stop, open and check counts, and a progress line. Already visited stops stay eligible while their errands remain open. Choose current map first or itinerary order. Confirmed open tasks take precedence over tasks that need checking.

Click the strip for Trip Tasks, Shift-click for directions to the displayed stop, and right-click to fold it. The HUD uses your existing position, scale, theme and combat visibility settings. It hides when the list is clear unless you enable Show completed trips.

### New in 0.40.0

**/mrf trip tasks** shows quest turn-ins and vendor supply goals attached to the active itinerary. Use Open, Done and All stops to check what still needs attention. Arrival and task progress are tracked independently, so a visited shop can still have supply goals and a quest turned in remotely can still have an unvisited waypoint.

Queue mapped turn-ins through Errands or Quest Rewards to attach quest IDs. Existing quest stops gain a task when you queue them again. Turn-ins use the quest log, client completion flags and observed turn-in events. Supply goals update against the items currently in your bags. Unknown counts or retired goals show as Check. Map open shows the outstanding locations, and right-clicking a row requests directions. The Trip tasks shortcut is available from the Field Dock, Errands and Itinerary Progress.

### New in 0.39.0

**/mrf trip shopping** shows the active itinerary's vendor shopping lists and saved budget. Add a vendor through Errands to save the planned items, bundle quantities and historical prices with the stop. Requeueing the same vendor refreshes its shopping list and preserves its position and visit marker. Older stops gain a list when requeued from Errands.

Shift-click a vendor in Errands Route for a preview, or in Itinerary Progress to review its saved list. Open the matching shop to see live coin prices, the remaining Bag Desk goals based on carried stock, and any gold shortfall for a complete quote. Partial quotes cover only the visible items with sufficient stock. Purchases still go through the WoW merchant. Trip shop is also available as a Field Dock shortcut.

### New in 0.38.0

Open **/mrf errands** from the Dashboard's All Tools page or add Errands to a Field Dock slot. The planner brings together ready quest turn-ins with saved reward picks, supply shortages, and the active Itinerary. It also links to World Atlas and Workshop.

Stage a mapped turn-in or a vendor with a full recorded offer. Supplies checks what you still need after recorded bank and alt stock, then estimates whole-bundle merchant costs. It prefers a qualifying vendor on your map, then the lowest recorded full cost. Each merchant appears once on the Route tab even when several items point there. Right-click a mapped stop for directions. With Session Meter enabled, shortages without a qualifying merchant link to farming suggestions.

Click Add to trip to append the staged stops to your active itinerary. Existing stops and visit progress are preserved. Duplicates clear from staging, and new stops that exceed the trip capacity remain staged.

### New in 0.37.0

**/mrf matchcompare** opens the latest saved scoreboard against earlier games in Battle Reports. You can also choose any saved match from History, then select Compare recent games. The comparison starts with the previous five games on the same map. Click Baseline to choose three, five or ten games. Right-click it to compare all maps.

Switch between scoreboard totals and rates per ten minutes. For timed rates, each earlier metric uses its combined available count and time. A game without that metric or duration stays out of its per-minute calculation. Each row shows the sample size. The selected match and newer results stay out of the baseline. The mode and window are saved on this character.

### New in 0.36.0

**/mrf lastmatch** opens the latest saved scoreboard in Battle Reports. Add the Last match shortcut to the compact Field Dock if desired.

In **/mrf kd → Display**, turn on **After-match recap** to keep the finished scoreboard on the PvP HUD for 15 seconds after leaving a match. It follows your Match counters and background preferences. Click the recap for the full match, or right-click for HUD settings. It requires the HUD to be enabled and a readable player scoreboard and winning side before leaving. Personal results and the live scoreboard still use separate counters.

### New in 0.35.0

**/mrf kd → Display → Mode** selects Personal records, Auto switch in matches, or Current match only. Match mode uses your current WoW battleground or arena scoreboard. **Match counters** lets you choose killing blows, scoreboard deaths, K/D, honorable kills, damage and healing independently of your personal counters.

Unknown scoreboard values appear as a question mark. Match values update on scoreboard events and clear when leaving the instance. Personal records still use MRF's attributed PvP results. In match mode K/D uses scoreboard deaths, which can differ from attributed deaths.

### New in 0.34.0

Open **/mrf kd** and toggle PvP HUD. The default is a transparent, one-line overlay for kills, deaths and K/D. In Counters, choose what to show. The overlay grows only when more rows are needed. Dim and Dark backgrounds are available for readability. Shift-drag to move it, or use HUD Editor for scale and visibility. Left-click it for PvP statistics. Right-click for configuration.

All PvP, World, BG / arena and This login scopes apply to the kill, death and ratio counters. Kills are confirmed final blows. Deaths count only when attributed to a player. Streak, best streak, revenge and unattributed deaths are character totals across scopes. K/D shows a dash until there's an attributed death.

In **/mrf itinerary**, the Names tab lets you give each saved list a short name. The trip panel, Progress and optional travel HUD use it. Save a blank name to restore the default. The stops and visit markers stay with the list.

### New in 0.33.0

Open **/mrf itinerary hud** to configure the compact travel overlay. **Active route** displays it during MRF-owned guidance. **Saved trip** also shows the next unvisited stop while planning. The overlay starts off and hides in combat by default. Click it to open Progress, right-click to fold it, or shift-drag to move it. Once enabled, it is also available in HUD Editor.

The full overlay shows visit progress and a Shortest Path estimate when it is available for the active MRF route. It skips estimates when the route is pending, blocked or failed. A route restored from an earlier login can show its current destination without being matched to a saved list. The overlay refreshes once per second while enabled.

### New in 0.32.0

Open **/mrf itinerary progress** or choose Progress in Itinerary. Click a stop to mark it visited, and click it again to undo. Visit markers are saved per character and per itinerary. The map marks visited stops, and Launch skips them. Click the progress summary to return to the first remaining stop. Right-click the summary twice to clear markers for the selected list.

When Shortest Path exposes its owner-scoped arrival observer, MRF records matching arrivals on routes launched during this login. It checks the submitted destination against the callback. An uncertain arrival stays pending. Use manual markers if observation is unavailable or the provider restored a route from an earlier login. Marking a stop does not advance the running route. Relaunch when you want the provider to follow the revised list.

### New in 0.31.0

**/mrf turnins** lists quests with a saved reward plan whose objectives are ready for turn-in. Open it from Quest Desk or add the Turn-ins shortcut to the compact dock. The Planned tab also shows readiness and current quest-log state when visible.

Click a mapped row for directions, right-click to show it on the World Map, or shift-click to add it to the active itinerary. With Guide & Travel enabled, **Queue mapped** appends mapped turn-ins, starting with the current zone. It keeps existing stops, skips duplicates, and respects the 12-stop limit. Inspect the resulting route in **Itinerary** before launching. The panel requires a matching ready-quest map pin. It leaves objective-only waypoints and quest-start pins out of the queue.

### New in 0.30.0

**/mrf rewards** shows the equipped item or items used for each comparison. Hover a reward to see the stat changes. The selected leveling or PvP mode chooses which supported slot to compare. A two-handed reward is compared with both occupied hand slots. Off-hand rewards are left unscored while a two-handed main hand is equipped. Scores cover the existing weighted attributes and leave weapon DPS, effects, and set bonuses to your judgment.

Click a reward to remember one preferred item per quest. The Planned tab keeps up to 30 quests per character and shows quest completion and current carried count separately. Right-click a planned quest to forget it. Right-clicking a reward in Compare still opens the Wishlist workflow.

Settings includes an optional turn-in shortcut. It appears while a quest item reward panel is open, outside combat. Click it to open the comparison. Position it with the HUD editor or shift-drag. Use WoW's quest window to choose and claim the reward.

### New in 0.29.0

* **/mrf rewards** compares item rewards for the selected quest or open turn-in. Switch Leveling or PvP ranking. Supported slots use your current gear priority and cached stats. Choices rank apart from guaranteed items. Right-click an item to save it to Wishlist. Check restrictions, item effects and set bonuses before claiming a reward.
* **/mrf details recap** reads the current and recent segments from the optional Details addon. Select a segment for personal damage, healing and rates per second of segment time. These numbers retain Details' segment boundaries. MRF encounter history is separate.
* **/mrf objectives** shows supported top-center client widgets in battlegrounds and arenas. It updates while visible. Open it from Battle Reports or the compact dock. Capping still supplies standalone match timers.

### New in 0.28.0

Open **/mrf receipt settings** and enable HUD for a compact pickup receipt. Choose tracked pickups or all personal item loot and a 4, 6 or 10 second display. The latest burst shows up to three item rows, with icons, native tooltips, quantities and live Bag Desk progress. Click the header to fold it, right-click for recent loot, and shift-drag or use the HUD Editor to move it. The overlay starts off.

**/mrf receipt** shows up to 40 recent item groups until reload. The Goals tab reads the current shortages and links back to Bag Desk. Only recognized personal item-loot messages count, so other players' loot is excluded. The receipt groups rapid arrivals and guards duplicate chat line IDs when available. Progress uses current bag counts, which can update shortly after the receipt. The receipt works without a running Meter, and it does not add to the Meter's receipt totals.

### New in 0.27.0

**/mrf itinerary** opens three saved travel lists, each with room for 12 stops. Add quest pins, farm locations, merchants and transit stops from Sources. Filter by zone and destination type. Use Add stops to save your current position or copy the active Field Desk circuit. Alt-click a World atlas, Transit Board or Supply Run merchant row to add it directly. Set an Itinerary shortcut in the compact Field Dock if desired.

On Trip, select the stop you want to start from. Shift-click moves a stop earlier and right-click removes it. Show map displays the saved stops. Launch sends the selected suffix to Shortest Path Forever in order. Routing requires a compatible NavigateRoute interface. MRF checks the provider's current owner before launching. Stop route cancels only the MRF itinerary. Edit the list any time and launch again to update a route already submitted to the provider.

### New in 0.26.0

Open **/mrf supplyrun** or click **Supply Run** in Bag Desk. The checklist combines shortages from Fieldbook, shopping and supply targets. Select an item to see suggested sources. Saved bank and same-realm stock are shown with owner and scan date. With Meter enabled, the panel can show Auctionator's cached quote, a saved farm estimate and a link to matching farms.

Use **/mrf merchant** while a shop is open. The panel estimates coin costs for full bundles and applies a conservative limit for finite stock. Special currencies and unavailable offers are shown separately. Refresh after stock changes. **Save shop** stores up to 200 observed rows per merchant and retains up to 24 merchants. The catalog saves usable coin offers and the position on this character. It also adds vendor pins to the World atlas. Click a saved shop for directions or right-click twice to forget it.

Merchant records are historical. Check stock, price, transfer eligibility and saved inventory dates before buying or travelling. The panel provides estimates and directions. All purchases and transfers are manual.

### New in 0.25.0

**/mrf pack** opens Bag Desk, a toggleable module with five tabs using the active MRF appearance. Search carried bags by keyword, category or ID. Use **/mrf pack copper** to start with a search. Item rows use in-game icons, quality colors, native tooltips and hover details for bag and slot locations. Right-click a carried item to toggle Keep. Add Bag Desk or Supplies to the compact Field Dock.

* **Materials** shows Fieldbook, recipe, shopping and supply targets against carried quantities. Right-click a shortage to find matching saved farms with Meter enabled.
* **Vendor** estimates sell value for poor-quality candidates. Kept, tracked, locked and known quest items are excluded. Cached values can be incomplete. Review items one by one.
* **Supplies** shows general bag space, lowest equipped durability and equipped Hunter ammo when available. To set a restock target, enter an item ID and quantity such as `2770 20` and click Target. Use quantity 0 to remove it. Stock, Transfers and Forecast include those targets as minimums.
* **Stacks** shows potential space recovered by combining unlocked partial stacks with matching item links and known matching binding in general bags. Hover to see the relevant slots. Items are moved manually.

### New in 0.24.0

**/mrf provider review** can show Pending, Needs attention, Verified, or checks with a version or load mismatch. The filter changes the rows you see. Export results still includes every eligible check. Companion's Pending and Needs attention batches merge into the current character's checklist, preserving other checks and results. A full All batch continues to replace the list. An entry with changed files starts fresh.

### New in 0.23.0

After checking a provider in **/mrf provider review**, right-click its row to set the result and click **Export results**. Press Ctrl+C in the selected field, then use **Paste in-game results** in Companion. The export includes matching loaded providers and omits character names. Companion retains the most recent imported result for each provider on this computer. Results are matched against the latest completed scan.

### New in 0.22.0

Companion can copy changed provider checks into WoW. Run Update Watch and click **Copy in-game checks**. In **/mrf provider review**, paste into the field and click Import. Left-click an imported row to open the related MRF feature. After testing, right-click to cycle Pending, Verified and Needs attention. Results are saved on the current character. The installed provider version must match the import and the addon must be loaded.

Each import replaces the checklist and retains results for identical entries. A new fingerprint clears a result even when the provider's version string stayed the same. Fingerprints are supplied by Companion and reflect the files it scanned. Reload WoW after updating providers and run a fresh scan before testing.

### New in 0.21.0

Open **/mrf updates → Providers** after updating other addons. The panel shows installed versions, load state and whether selected interfaces used by MRF are visible. Hover each entry for a gameplay check. A visible interface does not validate actual data or actions. The desktop Companion now keeps a review baseline across scans and highlights changed providers.

### New in 0.20.0

* **/mrf home** opens a shared window for Dashboard, Field Desk, Adventure Hub and Operations. Use the top navigation to switch sections and return to the last tab in each. Existing slash commands open their corresponding section.
* **/mrf hud presets** applies Exploration, Battleground or Minimal visibility and sizes to enabled MRF widgets. Undo last preset restores the previous settings. The regular editor still handles placement, per-widget visibility and folding.
* **/mrf wealth** shows aggregate recorded gold across 30 snapshot dates. Each day's latest capture includes the last known balances of other saved characters. Changes to roster coverage can affect the graph. Right-click Clear wealth history twice to remove those totals.
* **/mrf bank** includes bank bags when the client exposes their slot IDs, in addition to the main pane. Scan manually with the bank open. **/mrf forecast** uses carried stock and saved same-realm inventory to estimate remaining shortfalls, then shows the fastest recorded circuit and available Auctionator purchase estimates. Verify current stock, transfer eligibility and market quotes.
* **/mrf battlegrounds** compares win shares by map and shows final blows and deaths per ten observed minutes. Click a map for individual matches. **/mrf combat** graphs retained event positions within a fight and links to the full review. **/mrf recap** also shows attributed kills, deaths and unanswered results for the rival.
* **/mrf performance** reports module initialization timings when the client profiling clock is available. The Dashboard refreshes its live overview only while visible.

### New in 0.19.0

Open **/mrf center** with Dashboard enabled. Use the Operations center sidebar to switch sections. Choose Edit cards and click a shortcut to hide or restore it on Overview. Sidebar entries stay accessible. Center, Recap and Heatmap can also occupy compact dock slots.

* **/mrf bank** scans the main character bank pane only when you open the bank and click Save main bank and character. This also saves your normal character snapshot. Bank bags, shared storage, mail and guild storage are excluded. An unavailable pane leaves the prior bank record intact. Refresh by scanning again after moving items. Use Alts to forget the entire character snapshot.
* **/mrf loadouts** compares equipment by slot from character snapshots saved in this version. Click A or B to cycle. A positive difference means A has higher item level. Blank or uncached slots stay unknown. Click an item row to wishlist A's item with Planner enabled. This view does not equip anything.
* **/mrf transfers** checks direct or base material shortages against your saved main bank, then other same-realm characters' carried items and main banks. Hover for a pick list with dates. The bar shows estimated coverage. Click an uncovered item for farm suggestions. Verify counts, binding, faction and transfer eligibility. Snapshots can count the same stack twice if you moved it between scans. No mail, trade or inventory actions are performed.
* **/mrf recap** selects a rival for targeting counts, repeated first observations and up to eight observed casts per fight. Hover for relative timestamps when available. Enable PvP alerts to sample visible casts. The first observed ability may be mid-fight. Whole-fight control and defensive counts include other opponents. Click a new encounter for full review while its report is among the last 30. Older encounters have no report link.
* **/mrf heat** groups recorded Harvest observations by type in a 50 × 50 grid per map. Map a zone or right-click a cluster to save the latest observed point to your circuit. Click the first row to switch to material estimates. Each direct shortage uses the fastest saved tagged circuit by total receipts divided by total active time, including runs without the item. These are independent estimates. A short lucky run can bias the result.
* **/mrf hunts** groups saved targets by supplied dungeon or zone. Click through to check items off manually. Click the first row for enchant recommendations with confirmed empty enchants first. Check actual gear, skill and cost before choosing materials.

### New in 0.18.0

With Dashboard enabled, open **/mrf hub** from the Field desk or All tools. Hub, Timeline, Wishlist and Harvest are available as compact dock shortcuts. The hub stores its records locally in WoW SavedVariables. No desktop software is required.

* **/mrf alts** saves a character only when you click Save this character or opt in to logout updates with a right-click. Repeat on each alt. The account total sums last recorded gold across realms. Character cards show progress toward the next level and changes since the previous capture. Click a card for bags. Right-click twice to forget its snapshot. If deleting another character, turn off its logout setting on that character to prevent a new snapshot.
* **/mrf inventory**, **/mrf find 2770** and **/mrf trades** show recorded items and profession ranks. Search by ID or cached localized name. Hover for owners and dates. Clear the filter at the top. The scan covers backpack and four equipped bags. Bank, mail, equipment, transfer restrictions and guild storage are outside this view. Unavailable bag scans and missing skill lists retain prior readings with a stale marker. Check after login, opening the skill window if necessary.
* **/mrf timeline** compares the latest 5, 10 or 20 attributed results with the preceding equal window when available. Click the summary for World, BG / arena or All. Right-click for window size. Two deaths to a player in the current window flag a repeat threat. Click a threat or result to filter, right-click a result for a retained profile. The source holds up to 60 recent results.
* **/mrf wishlist** cycles between 40 saved targets, tracked GearQuest hunts and bag upgrades. Click an entry to save its source instructions, including dungeon details when provided. Use **/mrf wish 1234** to add an item ID. Hover for details. Right-click a saved target to remove it. Leveling and PvP deltas use the current stat priority against comparable equipped slots. Item cache, supported slots and visible stats limit comparisons.
* **/mrf harvest** saves manual gathering spots. Optional recording recognizes selected mining and herbalism cast IDs. It stores the player's position and up to 100 recent spots, merging close repeats. These observations cannot confirm a node or its loot. Click a spot to add it to the current circuit. Optional advancement checks map proximity every second for circuits with two or more stops. It changes the stop index only. Close points may need manual advancement. No movement or gathering is automated.
* **/mrf yields** optionally tags new Meter sessions with the active nonempty circuit at session start. Save timed runs to compare net gold and current Auctionator loot estimates per active hour. Routes group by slot, map and ordered coordinates. The tag does not prove you traveled the route. Unpriced quantities are shown separately. Net gold includes purchases and sales, so adding estimated loot to it can double count. Click a row to inspect the latest run.
* **/mrf audit** now compares Altoholic, Overlord and GearQuest with the new tools. Keep DataStore for dependent addons. Shared bounties, guild activity, banks and full gear source catalogs still need their providers.

### New in 0.17.0

Enable Dashboard and use **/mrf today** for the Field desk. Open it from Character or Dashboard → All tools. Add Today, War Room, Circuit and Stock shortcuts in /mrf dock. The active tab follows your Appearance accent throughout the shared panels.

* **Today** combines supply warnings, bag upgrades, leveling, quests, profession goals, revenge targets, your active circuit and crafting. Click a row to inspect it. Right-click to check it off. Hide completed folds finished tasks. The list resets on the next local date when opened or refreshed. Skill gains start at the first visible reading that day. The next five-point milestone is a planning aid.
* **/mrf upgrades** ranks bag candidates using the Planner priority and current talent settings. Switch between leveling and PvP stamina weights. Hover to inspect differences, then check item restrictions and set bonuses. Open the enchant and source tools below the list.
* **/mrf war** sorts rivals by unanswered deaths. Click a rival to fill A and right-click for B. Open either slot for detailed patterns. Local reminders are opt-in and require PvP alerts. They trigger on the first combat sighting of a qualifying rival in each encounter and respect a per-opponent gap of 15, 60 or 120 seconds. Include starred rivals if desired.
* **/mrf circuit** saves three single-zone routes per character, each with up to 40 points. Save your current location or shift-click a location in /mrf world. Click Show circuit to map it. Right-click Show circuit to order stops by proximity from your position with Meter enabled. This ignores terrain and travel barriers. Click Next stop for directions and right-click it to advance manually. The cursor persists and wraps around. Editing stops or changing order resets it. Shift-click a saved stop to move it first. Right-click a saved stop to remove it.
* **/mrf stock** combines ingredients across planned crafts and applies shopping targets as minimums. Direct mode counts intermediate goods in your bags. Base mode chooses buy-or-make paths at market prices before counting final ingredient stock. Unpriced chains may be skipped. Partial totals exclude unknowns. Click a shortage for farm suggestions.
* **/mrf market** ranks changes in crafting margins using the latest capture against the median of at least three complete earlier captures. Filter to positive margins above median or right-click Filter to capture. Select a craft for history. Calculations use current quantities and the Workshop fee. Repeated captures may use identical cached Auctionator quotes. These estimates do not measure completed sales.

### New in 0.16.0

* **/mrf character** opens progress, equipment, talents, visible profession ranks, statistics and the atlas from the Dashboard. Customize lets you move a row up with a click or hide and restore it with a right-click. Sections use the enabled modules and the ranks your client exposes.
* **/mrf world** combines saved farming locations, quest destinations, equipped ammo sellers and transport stops. Choose Layers and Zones, then Show map. Click a pin for directions or right-click to clear the overlay. Up to 40 pins appear at once. Right-click a location in the list to prioritize it. Optional merchant recording keeps up to 80 shop names and player positions per character. Turning recording off stops new entries.
* **Rivals → Patterns** shows observed casts, spacing and recent encounter summaries. Enable PvP alerts, cycle the rival's spell alerts to Selected and click spells to watch. All covers all sampled spells for that rival. The local chat warning gap is shared across watched spells per opponent. Observations are incomplete and spacing is not a cooldown guarantee.
* **/mrf workshop** prices planned crafts from Auctionator. Chain compares buying each input with up to four levels of subrecipes. Prices include whole batches, assume you can make and sell the items and give no credit for leftovers. Check recipe access, cooldowns, binding and fees. Find farms subtracts visible bag stock. History reprices today's plan with individual snapshots. Market moves flags changes of at least 10% against the median of three or more earlier quotes. A missing input leaves the estimate unknown.

### New in 0.15.0

- **/mrf hud compact** opens the compact Field Dock. Auto shows Battle in battlegrounds and arenas, Farming while the meter is running, and Journey otherwise. Choose a page to pin it or Auto to resume. The header folds the dock, Shift-drag moves it and **/mrf hud full** restores the original controls. The expanded dock folds during combat.
- **/mrf dock** configures six shortcuts per page. Click to cycle forward, right-click to go back. Reset page restores just that page. Shortcuts for disabled modules are dimmed. The HUD editor still controls position, scale and visibility.
- **/mrf battle** shows the last 30 verified team results. Right-click to filter by map. Click for stats against earlier matches on that map. Per-minute rates use full match length when reported. Rival map filters the last 60 personal results to marked opponents. In an individual profile choose Map / spells to filter to that opponent. Right-click a cell outside combat for map pins. Pins show your position when the result arrived. Abilities counts up to 120 recent visible successful casts with a reported base cooldown of at least five seconds while PvP sampling is enabled.
- **/mrf shop** combines recipe materials with up to 100 custom bag targets. On Targets enter an item ID and quantity such as 2840 20. Needs use the larger of the manual target and total recipe requirements, less bag stock. Unknown counts stay out of totals and routes. Click a shortage for a 10% price watch. Right-click for per-item farms or choose Find farms for the list. Reopen Shopping to refresh shortages. Estimates require saved sessions of at least one active minute with attributed drops. Use Capture prices after an auction scan.
- **/mrf audit → Compare** reviews seven overlaps. No automatic changes. The desktop Companion supports local run snapshots, an update inbox and optional parking of standalone HunterForever and Fieldbook. See the desktop guide before moving any folder.

### New in 0.14.0

- **/mrf trends** compares personal kill share in successive groups of 10, 20 or 30 results. Choose a mode first. Percentages are kills divided by confirmed kills plus attributed deaths. Differences appear when both samples contain at least three results for that row. Click opponents for profiles. Defensive review uses sampled fights across all modes and current action buttons.
- **/mrf craft** uses Meter, Recipe Planner and cached Auctionator prices. Add a craft in Fieldbook. Margin is output value after the selected fee minus the full market cost of ingredients. Click for shortages and a one-step buy or make comparison. The latter rounds up to whole batches. A missing quote or output ID leaves the margin unknown. Check binding, skill, cooldowns, quantities and actual sales separately.
- Right-click an output for a 10% rise alert or click an ingredient for a 10% drop. In Watches click to move a threshold another 5% or right-click to remove. Up to 40 watches are checked when you click Capture prices. Captures read the auction cache. They do not run an auction scan.
- **/mrf roadmap** shows outstanding talent ranks for your current build and the next five or ten levels or the entire path. Click a rank to open its tree. Compare leveling and PvP equipment, inspect tracked GearQuest sources or refresh at your trainer.
- **/mrf updates** adds required dependency checks and highlights installed versions differing from borrowed originals. The separate MRF Companion combines Update Watch, Discord Desk and the browser music launcher.

### New in 0.13.0

- **/mrf updates** compares visible addon versions with a saved account baseline. Borrowed lists source versions. Overlap identifies loaded candidates to review. Run Check Updates.cmd outside WoW for file changes and optional release checks.
- **/mrf radar** shows visible hostile targets, focus and nameplates while PvP alerts are on. The optional sight alert highlights marked rivals. History retains 30 targeting or marked observations. No hidden players or distance estimates.
- **/mrf profit** compares saved runs of at least one minute by tag or single observed enemy zone. Cycle live Auctionator cache, latest saved quote per item and median across saved samples. Fees cycle 5%, 15% and 0%. The result estimates loot sale value per active hour. Net cash is shown separately to avoid counting the same sale twice. Hover for pricing coverage.
- **/mrf coach** shows the next build gap, training priorities, an activity-specific skill and a bag comparison. Open your trainer and refresh. Suggestions depend on client data, current level, selected path and gear settings.
- **/mrf feats** adds progress bars and a toggle for chat notifications on new milestones.
- **/mrf discord** requires Guild Discord enabled and a reload. Bookmark up to 30 channel, invite, message or event links. The reminder becomes the title. Click a directory row and press Ctrl+C, or right-click to remove and return the values to the form. Copy draft selects text for Ctrl+C. Use Discord Desk outside WoW for optional live actions.

### New in 0.12.0

- **/mrf intel** shows hotspots across your latest 60 PvP results. Click for events or right-click outside combat for up to 40 pins on that map and mode. Click a pin to review the cell. Right-click one to clear. Each cell covers 5% of each map axis. Red indicates more deaths in your sample. These are your positions when results arrived. The map cannot predict danger or track enemy locations. Earlier records lack map IDs.
- **/mrf revenge** lists retained rivals with unanswered deaths and returns since 0.12.0. Your next personal kill of that opponent closes one streak. Mark important rivals to keep their profiles. Matchups ranks opposing classes by deaths minus kills. Kill share includes group fights and excludes assists.
- **/mrf command** now combines sightings, observed casts, control effects and final blows in new encounter reviews. Enable PvP sampling for extra details. The first 60 observations are retained for each of 30 fights.
- **/mrf feats** shows 11 local character milestones. Existing records count when first observed. Dates mark detection. Earned records survive removal of the source run.
- The separate MRF Music player has a compact view. Press M on the browser page to toggle it.

### New in 0.11.0

- **/mrf stats** opens PvP statistics. Cycle All, World, BG / arena and This login (resets on reload). Sort race, class and zone tables by kills or deaths. History keeps 60 personal results. Open any result and click its head-to-head row for the rival profile. Mark a nemesis to protect the record. Unmarked profiles can expire at 100 rivals. Each retained profile keeps 12 recent results. Totals survive profile eviction.
- **/mrf lastkill** shows the latest personal player final blow, with opponent details when known. The event gives no damage or spell. Death attribution requires a recent player final hit in the death recap. Pet kills, assists and honorable kills are excluded. Missing metadata stays unknown. Streaks reset on any death. Historical fights are left unchanged.
- **/mrf music** saves up to 30 YouTube bookmarks per character. Paste a link in the first box and an optional name below. Pick a saved title and press Ctrl+C. Paste into your browser or MRF Music. Right-click to remove and use Save to restore. The optional desktop player runs separately.

### New in 0.10.0

Open **/mrf runs** or choose Saved → Run library in Session Meter. All four tabs use the existing Session Meter switch. Nothing is transmitted.

* **Library** opens a saved session. Right-click to protect or unprotect it. To group several sessions, type the same label for each, press Enter and click the run. A blank tag clears the label. Tags are case-sensitive.
* **Repeat farms** compares XP, net gold, loot units, group kills and reputation per active hour. Untagged runs group by a single observed enemy zone. Add tags for multi-zone runs or routes with no recorded enemies. Runs under 60 active seconds are excluded. Each group uses total gains divided by total active time. Check the number of runs, minutes and lowest to highest individual rate. Three runs and 30 minutes earn a sample-size label, not a statistical guarantee. Click the group to inspect each session.
* **Export** offers a summary of all saved sessions or one session’s receipt, enemy and reputation details. Press Ctrl+C in the selected text box. Paste parts in sequence. The first part includes column names. Currency is in copper and older sessions may lack a save timestamp. Attributed items are a subset of receipts. Adding them to receipts would double count. Review titles, tags and zone names before sharing.
* **Retention** allows 10, 20, 30 or 50 sessions on this character. The default is 20. A lower setting cannot remove sessions. At capacity the oldest unprotected session expires first. When all are protected, a new run stays paused until space is available. Click a removable run twice to delete it. Undo restores the most recent removal during this login if there is space. Increase the limit first if needed. Removing sessions changes drop, price coverage and heatmap evidence derived from those runs.

### New in 0.9.0

Use **/mrf home → All tools** or the commands below. HUD Editor is the 21st module. The other new panels use the existing PvP Watch, Session Meter and Class Planner switches. The audit runs independently.

* **/mrf editor** lists active MRF widgets including Field Dock, coordinates, Hunter Field Bar, meter, supply and PvP warnings and transit. Pick Move, click a widget, then drag the preview to save. Right-click to cancel. Size clicks add 10 percentage points, right-clicks subtract 10. The 70–150% multiplier follows Appearance scaling. Visibility cycles through normal, out of combat, combat, battleground or arena, and hidden. These filters respect the module’s own conditions. Hiding a widget leaves tracking and sound settings alone. Fold applies to the dock and meter. Right-click under Fold / reset to restore default placement, size and filter. Reset the hunter bar here to return to its /hf placement. Edit outside combat.
* **/mrf command** shows live loss of control and cooldown states for recognized direct defensive spell buttons. Enable PvP Watch in Analysis → Audio to record visible hostile player casts, recognized personal defensives and observed control effects during tracked fights. Encounters opens the last 30 fights. Review retains up to 60 detailed events per fight. A nearby cast can target anyone. Missing, restricted or localized data and macros can leave gaps. An available cooldown alone does not guarantee usability.
* **/mrf economy** builds a shopping list from known Fieldbook shortages. Capture prices after an Auctionator scan to sample up to 200 items per snapshot, shortages first, then saved loot. The 20 newest snapshots stay on this character. The timestamp records the capture, not the original scan. Returns adds cash change to current gross auction estimates. Selling loot during a run can double-count value. Prices exclude fees and unpriced items.
* **Heatmap** groups mapped single-source receipts in 5% map cells across saved runs recorded with 0.9.0. Each run stores up to 180 cells. Redder pins indicate higher unit counts. Spots reflect time spent farming and use one representative receipt coordinate. Up to 40 pins appear per map. Click for directions or right-click to clear. Older runs retain their original route stops.
* **/mrf guide** gives class and role priorities based on your selected build preview, level-appropriate potion suggestions, six encounter notes across five dungeons, and hunter or warlock pet status. Click a suggested potion to track at least five in Fieldbook. Existing larger goals remain intact. The guide does not cast spells or change pet behavior.
* **/mrf audit** compares loaded addons with MRF modules. See overlap, provider and complementary tabs. Refresh after loading tools on demand. No addon switches are changed.

### New in 0.8.0

* **/mrf home → Layout** edits one of three character layouts. Cycle Leveling, PvP and Farming at the bottom. Click a widget to move it up one place, or move the first one to the end. Right-click to toggle visibility. Reset restores just the current layout. Favorites remain separate.
* **/mrf builds** cycles role suggestions with the bottom button. Previewing leaves Guide alone. Only confirming a copy replaces Guide. Each path contains 51 steps for levels 10–60, checked against the bundled catalog. These are suggestions for testing, with no automatic spending.
* **/mrf training** opens a five-ability class checklist. At a trainer it lists visible offers, locked levels and known fees. Stars prioritize English class checklist matches. Trainer filters affect coverage. MRF never purchases services or changes filters.
* **/mrf scout** opens PvP analysis. Enable PvP Watch on Audio to observe visible hostile player casts with readable base cooldowns of at least five seconds. Timers can be wrong after modifiers or resets. Up to 40 observations stay in memory until entering the world again. Choose sounds for targeting, marked rivals, harmful effects or casts with a base cooldown of at least a minute. All four start off and share a 5–30 second gap. Right-click Sound to preview. Performance and Battlefields show win rates and averages from the last 30 verified team results. Missing values are excluded metric by metric.
* **/mrf routes** shows material time estimates in each Fieldbook run, based on actual drops per active minute. Auction ranks estimated gross gold per hour using current Auctionator cached prices. Open a run to check coverage and hover for up to 12 priced items. Unpriced items and fees are excluded. Nearest first reorders stops using approximate same-map distances, starting near your position when available. It cannot account for terrain. World map opens the first mapped zone and shows up to 40 numbered stops on the viewed map. Click a pin to request directions through Shortest Path. Right-click a pin or close the map to clear.
* **/mrf gear** keeps your manual priority until you choose Auto. It uses the most invested visible tree for broad stat and enchant suggestions. Ties and missing ranks use class defaults, and partial coverage is flagged. Disable Auto to cycle manual stats. GearQuest scoring stays independent. Enchants checks five equipment slots and links to matching Recipe Planner materials when available. Suggestions require checking cost, level, spec and current enchant. Sources shows tracked GearQuest hunts. Bag upgrade tooltips can show a GearQuest instruction or possible QuestieDB creature source.

| Class | Solo tree | Additional role and primary tree |
|---|---|---|
| Druid | Feral Combat | Healer · Restoration |
| Hunter | Beast Mastery | Damage · Marksmanship |
| Mage | Frost | Damage · Fire |
| Paladin | Retribution | Tank · Protection, Healer · Holy |
| Priest | Shadow | Healer · Holy |
| Rogue | Combat | PvP · Subtlety |
| Shaman | Enhancement | Healer · Restoration |
| Warlock | Affliction | Damage · Destruction |
| Warrior | Arms | Tank · Protection |

### New in 0.7.0

* **/mrf home** or the Dashboard button in /mrf opens an overview that updates every three seconds while visible. Right-click a row in All tools to save a favorite on this character. Dashboard and HUD Alerts have separate switches in Modules.
* **/mrf builds** uses the current class in Class Planner. Hunter starts in Beast Mastery, Warlock in Affliction and Paladin in Retribution. Each solo suggestion covers levels 10–60. Outstanding includes unknown ranks. Copying takes two clicks and replaces only Guide, the fourth editable preset. A known allocation over 51 combined points blocks copying. Review the native book before spending any points.
* **/mrf rival** opens a hostile player target. Right-click any entry in PvP Watch → Nemeses to review its last 12 encounters, frequent zones and targeting history. Press Enter to save a local note. Mark important profiles to protect them when the 100-entry list fills. Counts of fights targeting you require PvP alerts and visible targets. Final blows count your own confirmed kills against this player.
* **/mrf routes** ranks retained Session Meter runs lasting at least one active minute with recorded enemies. Samples under five minutes are flagged. Fieldbook counts personally received single-source units up to the current shortage of each item. Other tabs measure whole-run XP, net money and items per hour. Click a run, then a stop for Shortest Path directions or right-click for drops. Each stop represents the first mapped receipt for a creature type in a zone. Older records may only have zones. These observations cannot establish spawn points or guaranteed yields.
* **/mrf alerts** lets you preview and Shift-drag a supply strip before turning it on. Set thresholds for general slots, durability and hunter ammo. Right-click the strip for ten minutes of quiet. The PvP tab shares the PvP Watch switch and adds a visible opponent threshold, marked rival priority and harmful effect warnings.

### New in 0.6.0

The new screens use the existing Class Planner, PvP Watch and Session Meter switches. Disable their parent module from /mrf to turn them off.

* **/mrf tree** opens a seven-tier talent grid with native class artwork. Select a tree and a Solo, Group, PvP or Guide preset. Hover for rank and prerequisite details. Left-click adds a target rank, right-click removes one, and Undo reverses the latest grid edit during this visit. Green shows current investment, cyan shows planned ranks and orange identifies plans needing prerequisites. Numbers down the left show required points in earlier tiers. List view and the grid share targets. The grid uses reference positions and may omit new or unmatched client talents. Check /mrf talents and /mrf talentcheck when ranks are unknown. The planner never spends points.
* **/mrf gear** checks bag equipment outside combat. Choose Leveling, PvP or GearQuest and cycle the saved stat priority. Hunter and rogue start with Agility, warrior and paladin with Strength, and the other classes with Intellect. Leveling uses the priority stat plus 0.25 times Stamina. PvP adds full Stamina. Choosing Stamina counts it only once. GearQuest uses the installed provider’s active weights. Hover for the equipped item, bag position, item-level change and core stat differences. Comparisons cover populated armor, jewelry, trinket and ranged slots. For dual slots MRF uses the weaker scored item. Empty slots, unavailable data, main-hand and off-hand combinations are skipped. Check restrictions, special effects and set bonuses before equipping anything.
* **/mrf pvp** adds Fights and Matches. Hover a fight for up to 24 timestamped observations. Enable Alerts to include visible targeting peaks and harmful effect samples. A sighting does not identify an attacker. The scoreboard shows your personal final blows, honorable kills, deaths, damage and healing when exposed. Stay through the final scoreboard. Only a known winning side and your own verified side produce a saved result. MRF keeps 30 fights and 30 match results per character. Missing fields are unknown.
* **/mrf drops** opens the current creature or the local history. Click Build index with QuestieDB enabled to check possible drops beyond tracked goals. The optional scan pauses during combat, can be canceled, and stays in memory until you free it or reload. Click an item to add a personal Fieldbook goal without replacing an existing quantity. Quantities and units per recorded group kill describe your loot receipts. They are not drop probabilities. Some items and creature sources may be missing from the database.
* **/mrf meter** now accepts a run name on Totals. Press Enter or Rename and then Save run. Use Saved to compare routes. The current and retained sessions supply Drop Explorer history.

### Talent recovery and branding in 0.5.1

Open /mrf talents. The planner reads active trait nodes, specialization records and legacy ranks. It matches by spell ID and name. Live, Partial and Catalog only identify data coverage. A question mark means the client did not provide that rank. Missing ranks never count as confirmed purchases. A tilde marks an estimated free-point count based on one point per level from 10 through 60, only when the entire reference matches.

Click the named tree button to cycle through the three trees and Planned. Left-click raises a saved target, right-click lowers it. Each mode has a separate plan. Earlier tier and named prerequisite hints use the bundled reference and cannot guarantee a legal build after a game update. The 51-point limit applies to known ranks and targets. Leveling links to the first outstanding known target in tree order. No talent is learned automatically.

Use /mrf talentcheck to print reader counts and visible points. Refresh retries the scan. If only the catalog is available, compare that output with the native talent window before treating a target as an upgrade.

The new logo appears on the addon list, manager, shared panels, Field Dock, Fieldbook and MRF Hunter. Class, ability and item icons keep their original roles. Fully exit and restart WoW when installing new texture files.

### New in 0.5.0

Open **More tools** then **New tools** under /mrf. Four tools also open from the expanded Field Dock. Each has an independent character checkbox. The planner requires Class Companion. Choose /mrf style for the ElvUI palette with optional MerathilisUI stripes or the classic red-and-gold MRF theme. The classic option uses native WoW fonts and custom panels. Class colors come from the client.

| Command | First use |
|---|---|
| /mrf plan | Open Leveling for character-specific checks. Under Talents, cycle Solo, Group and PvP and choose a tree. Click to raise a target or right-click to lower it. Targets stay within learned and maximum ranks. The game still controls prerequisites and spending. |
| /mrf transit | Select All routes, right-click to favorite and click for directions to the dock. Nearby is off initially. It shows up to two departures within roughly one percent of the zone map around a dock, outside combat. Times are estimates, including the displayed uncertainty. |
| /mrf pvp | Watch local combat windows and honorable kill changes. Select an opposing player and click their row to star them. Enable Alerts to show visible players targeting you and a harmful effect. Shift-drag the warning while visible. Review Buffs, Debuffs and Cooldowns for details. |
| /mrf meter | Click Start, then minimize the floating meter with the minus button. Shift-drag its header. Pause excludes time and changes while paused. Save run ends recording. In Saved right-click a reference and left-click another run to compare hourly rates. |

**Class Planner.** Equipment puts tracked GearQuest hunts first and shows a weighted point difference when both links can be scored for a compatible slot. Check GearQuest’s selected spec, unique items, weapon combinations and set bonuses manually. The remaining equipment list prioritizes repairs, empty slots and low item levels. Pet care shows health, level, last happiness, Growl status and compatible food where available. The planner follows the actual character even when previewing another class.

**Transit.** OneForAll’s MapLandmarks dockTimer draws the existing nearby countdown. Its default is on. Shortest Path Forever can issue separate arrival notices. If you prefer MRF nearby times, switch off OneForAll’s dock timer first. No other addon setting changes automatically.

**PvP Watch.** Counts combat windows when a hostile player is your target, or a visible opponent targets you during an enabled alert scan. A sighting does not prove damage. Deaths in those windows are unassigned. Final blows require an explicit player-to-player kill event credited to you. HK deltas use the client counter and may arrive late. Up to 100 rivals are retained locally per character, favoring stars. Cooldowns cover direct spell buttons in the first 120 action slots. Auras and targeting depend on visibility. The module never casts or shares player names.

**Session Meter.** Tracks elapsed time, XP, incoming gold, net gold, personal loot quantities, group creature kills and supported reputation messages. Gold includes purchases, sales, trades and mail. Item resale value is excluded. Rates appear after ten active seconds. The floating bars compare against the reference rate when selected. The character retains 20 sessions by default. See /mrf runs for limits and protection. Reloading pauses an unfinished run. Resume manually.

Items are grouped by item and area. Group kills require visible creature identifiers. Only unambiguous sources matched to a personal loot receipt count as observed drops. Choose Enemies and click a row, or select a creature and open Target for local history across runs and possible drops matching Fieldbook goals through QuestieDB. Unknown sources and unavailable data stay unassigned. Localized chat templates, bonus reputation, group loot and hidden client values need in-game checks. No claim of complete loot tables or exact profit.

### Quest Desk

Right-click the Field Dock, choose **Quest Desk** in Class Companion or type /mrf quests. Search quest titles, IDs and objective text. **In zone** uses the client’s current map ID, so a subzone on a different map may not match. Expand collapsed quest log headers if entries are missing. Hover a row for all objectives and any available coordinates.

* **Pin** shows one quest in the folded strip. Expand the dock for bag space and durability. Your Fieldbook selection stays separate. **Clear pin** restores the usual strip. Turning in the pinned quest clears it automatically.
* **Route** needs Guide & Travel, Shortest Path Forever and a valid client map point. A completed quest favors a destination marker. The client may only supply a waypoint. Check the tooltip first. MRF never accepts or turns in quests.
* Session totals include elapsed time, observed XP gained and quests turned in since login, UI reload or **Reset session**. Hourly rate and time to level are estimates after one minute, including idle time. Hover the dock header to check them without opening a panel.
* Disable Quest Desk independently under **More tools** in /mrf.

### Field Dock and ElvUI layout

* Click the upper-left **MRF +** strip or use `/mrf hud` to expand it. Shift-drag to reposition. Use the hud subcommands **hide**, **show** and **reset** to manage visibility and position. The dock folds in combat and remembers its state per character.
* The strip shows level progress, free general bag slots and lowest equipped durability. Orange means three or fewer free slots or durability at 30% or below. Expand for XP remaining, rested XP and guide progress. Hover for full details. Use **<** and **>** to pin an item or quest. **Auto focus** follows Fieldbook’s first entry. Use **Refresh** after other addons change.
* **RestedXP**, **Questie** and **GearQuest** call the respective addon’s tracker controls. RestedXP toggles all its enabled frames. These buttons are optional. Their settings follow each addon’s own persistence rules.
* Open **Layout** or type /mrf bars outside combat. Check **Preview rows** before **Apply layout**. The preset targets the 1920-wide MerathilisUI arrangement with a single 12-button Bar 5 and a pet row. The outlines omit backdrop padding. The ElvUI profile can be shared across characters. **Restore rows** returns the two anchors and Bar 5 dimensions and spacing to their previous values, including after reload. Restore before resetting MRFAccount or removing MRF.
* **ElvUI movers** opens manual positioning. The preset leaves action assignments, keybinds, paging, visibility, other bars, unit frames and cast bar alone. Neither ElvUI nor MerathilisUI is required for Field Dock. Choose **MRF classic** in /mrf style to stop following ElvUI colors, font and the optional installed MerathilisUI stripe texture.
* Both new modules can be turned off on the second page of /mrf.

### Changes in 0.2.1

* Class Companion shows the active tracking spell and the number of other minimap filters. Hover over Tracking to see the full list. Ammo and guide progress occupy separate areas.
* Open `/mrf recipes` and select **Planned** to see only your Fieldbook crafts. Use **All** to browse or enter a name and press Enter or **Find** to search. The recipe name and **+** add a craft. **−** subtracts one. **Remove** clears that recipe’s entire quantity. **Undo** restores the last removed quantity during this session.
* Material goals update automatically. A material can still appear if another recipe, personal goal or imported list needs it. Hover over the goal to see its sources. Removing a local plan never edits a different addon’s list.

## Start here

Run `/mrf check` after login. The hunter line identifies the active owner of `/hf`. Fieldbook reports available goals, verifies the Copper Bar recipe and counts recorded locations without adding any entries. Zero goals or locations is normal on an empty character.

Open `/mrf` for the module list. The **Companion** button opens class tools. **More tools** and **New tools** cycle through all three pages. Apply and Revert work across pages.

| Tool | What it does |
|---|---|
| `/mrf class` | Follows the logged-in class. Choose another of the nine classes to preview its own preparation lists or **My class** to follow the character again. Select Leveling, Quests, PvP, Dungeons, Raids or Talents. Preparation checkmarks persist separately by class and activity. Refresh updates level, bag space, durability, guide progress and hunter tracking. Only the actual hunter loads MRF Hunter. |
| `/mrf travel` | Opens the OpenXP guide picker and settings and reads saved progress. Route Step requires a version exposing OpenXP.API.GetStep. On 2.0.16 use the OpenXP arrow. Selecting a Fieldbook sighting or hunter vendor requests a Shortest Path Forever route. A busy route from another owner is preserved. Without Shortest Path, existing waypoint fallbacks still apply. |
| `/mrf style` | Reads the current ElvUI font, background and accent when available, including the profile edited by MerathilisUI. Choose a scale or enter a six-digit color such as E4A667. MRF Classic returns to the built-in styling. The settings affect MRF menus and Fieldbook, leaving the upstream hunter window and ElvUI profile intact. |
| `/mrf guild` | Enable Guild Discord first, under More tools. Save a Discord invite, event or channel URL and a short personal reminder per character. Select the link and use Ctrl+C to copy. Optionally load the public widget snapshot described below. |

The nine classes have preparation lists and shared utilities. Only Hunter includes a full class toolkit so far. Gear, instance and party shortcuts use GearQuestForever, OneForAll and LFGForever when installed. Talent targets work independently. Previewing another class does not change the character selected by those addons.

### Optional Discord snapshot

The separate desktop helper `discord_snapshot.py` accepts a numeric Discord server ID and the full installed MRF directory as arguments. Run it manually with Python 3 while the game is closed, only for a server whose public widget is enabled and which you have permission to query. Use an existing public widget configured without an invite channel if you want to avoid invite creation. Discord documents that a widget request can create an invite when an invite channel is configured. See [Discord's Guild Widget documentation](https://docs.discord.com/developers/resources/guild#get-guild-widget).

```powershell
python .\discord_snapshot.py YOUR_NUMERIC_SERVER_ID "C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\MugRootilitiesForever"
```

It writes the server ID, online count, UTC timestamp and up to 50 public channel names, IDs and visible member counts to GuildSnapshot.lua. Voice snapshot lets you select a channel link for copying. Member identities are excluded. The data is static until the next manual refresh. No bot credential, private chat, webhook, background process or message posting is involved. Replacing the addon folder resets the optional snapshot. Local links and notes remain in character settings.

Extract the single `MugRootilitiesForever` folder into the Forever client’s `Interface\AddOns` folder with WoW closed. The file immediately inside should be `MugRootilitiesForever.toc`. Keep a backup of your WTF folder and old addon folders. Restart the client completely after installation.

## First login and migration

* For fresh settings, disable the standalone HunterForever and Fieldbook addons before first login.
* To keep existing settings, enable those standalone addons alongside MRF **on your first login**. The bundled counterparts will pause. MRF copies available HunterForever settings once per account and Fieldbook progress once per character into its own tables. The standalone settings stay unchanged. Loot recording starts off. Log out to save, disable the standalone copies for that character, and log back in. Repeat the Fieldbook step for each character whose progress you want to copy.
* Disable HunterGod and HunterAmmoForever if replacing their displays. Automatic buying, Broker output and precise distance estimates are outside the scope of this bar. To go back, disable MRF and enable your old addons.
* Type `/mrf`, check the desired modules, then choose **Apply & Reload** outside combat. **Revert** discards pending edits. Closing the manager also discards pending edits. Module choices are per character. Hunter Forever’s own settings stay account-wide.
* A paused module requires its parent, a hunter, or a competing standalone addon to be disabled. The manager only switches MRF components. It never toggles other installed addons. All Lua files are parsed in a single addon. Disabled module factories are discarded without starting their event handlers, timers or catalogs.

## Modules and controls

| Module | How to use it |
|---|---|
| MRF Hunter | `/hf` opens hunter tools adapted from Hunter Forever. The class panel also offers a shortcut to the first matching vendor for equipped ammo, sorted by the bundled hunter catalog. |
| Hunter Field Bar | `/hf bar on`, `ammo`, `range` or `off`. Use `/hf move` twice to reposition and lock. Preview shows sample icons for eight seconds. Live icons use equipped textures when available. Matching quivers or pouches share one free-slot count. |
| Fieldbook | `/fieldbook` opens Goals. Try `/fieldbook add 2770 8` for copper ore. `/fieldbook session` resets the net inventory baseline. `/fieldbook imports off` hides optional addon goals. `/fieldbook quests off` hides watched quests. |
| Recipe Planner | `/fieldbook find copper` searches English names. Click a row to add one craft. `/fieldbook recipe 2657 10` sets ten Copper Bar crafts. `/fieldbook unplan 2657` removes that plan. Materials use the highest target across trackers to avoid duplicate shopping lists. |
| Loot Journal | `/fieldbook mark 2770` records your position. `/fieldbook history` opens the list. Click a row for coordinates and a temporary TomTom waypoint if installed. `/fieldbook unpin` removes that pin. |
| Vendor Lens | Off by default. Hover over a sellable item for single and maximum-stack values. Pauses if BetterVendorPrice is loaded. No selling or purchases. |
| Trail Coordinates | Off by default. Shows current zone and coordinates. Shift-drag to move, or use Center in the manager. |

The Recipe Planner and Loot Journal need Fieldbook. The Hunter Field Bar needs Hunter Forever. Use `/mrf status` for effective module states, `/mrf credits` for attribution, and `/hf errors` for hunter diagnostics.

## Local storage

MRFAccount holds Hunter Forever settings and its learned records. MRFCharacter holds module choices, Fieldbook data and display position. The optional journal records one last location and sighting count per item, capped at 200 items per character. A sighting is an item visible in the loot window, which may never reach your bags. A manual mark replaces its location. Use `/fieldbook record off` to stop, `/fieldbook forget 2770` for one record, or `/fieldbook forget all confirm` to clear the journal. No telemetry or uploads.

See [credits and sources](CREDITS.md). Data from ForeverDB.net (https://foreverdb.net).

