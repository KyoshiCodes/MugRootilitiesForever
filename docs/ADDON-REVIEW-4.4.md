# Mug Trade Desk consolidation · 4.4.0

Trade Desk now displays native coin icons in the item list, bag tooltips, Listing Quote and ledger. The same formatter is used in Price Desk, Workshop, Craft & Trade and Economy. For example, 15997 copper displays as 1 gold, 59 silver and 97 copper. Values are still stored in copper.

Use Ctrl-click in Items or **Queue item** in Listing Quote to mark an item. **Auction → Sell queue** rechecks carried counts and disposition advice. It also retains the names of queued items that leave the bags. Ctrl-click removes an entry. The queue is advisory. Saved items still go through the same Keep checks and only an eligible stack gets a listing forecast.

| Tool | 4.4.0 consolidation | Remaining coverage |
| --- | --- | --- |
| TSM | A saved list for revisiting sell candidates with MRF and TSM price comparisons | Price data, bulk posting operations, groups, and automatic accounting |
| OneForAll | One sidebar entry for the listing workflow and its saved item list | Collection and map tools pending individual coverage checks |
| Mastercraft | Native coin display in the MRF advice and listing workflow | Disenchant estimates, profession leveling, and crafter search |

## Thunder Bluff client check

With 4.3.0 installed, the auctioneer displayed the native auction house window and reported that the auction house was closed. Its Sell pane locally calculated a 24 silver deposit for 20 Heavy Mageweave Bandages at eight hours. The preview locked the bag stack, and Listing Quote correctly withheld a price for that stack. The server disconnected before the native and MRF deposits could be compared with the bag stack unlocked. No auction was posted.

In 4.4.0, Listing Quote can use a second tradable stack of the same item while the first is locked in the native sell slot. When there is only one stack, get the MRF quote first or clear the native preview before quoting it.
