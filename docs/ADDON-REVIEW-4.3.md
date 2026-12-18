# Mug Trade Desk consolidation · 4.3.0

Listing quote puts Mastercraft-style deposit and break-even information beside TSM prices in the MRF sidebar. Shift-click an Items row or open `/mrf trade quote` and enter a carried item ID or link. Click the stack row to cycle through multiple tradable stacks. Click a price source to recalculate the forecast. TSM minimum buyout and market value use the installed TSM public Lua API. MRF prices use the existing Auctionator, manual estimate and snapshot logic. The source label distinguishes historical values from current estimates.

At the auction house, the game quotes the deposit for the selected stack and duration. The first-sale estimate uses 95% of the gross price. The one-expiry scenario deducts one forfeited deposit from that estimate. The break-even price is the smallest whole per-item price that covers the vendor payout and one expired listing under that assumption. Missing quotes and deposits remain unknown. [Client deposit API](https://github.com/Atraeau/WoW-Addons/blob/main/docs/api/Auction-Mail-Trade/C_AuctionHouse.md) · [Auction deposit rules](https://us.media.blizzard.com/manuals/wow/wow-classic-manual-enUS.pdf#page=118)

| Provider | 4.3.0 consolidation | Work still covered by the provider |
| --- | --- | --- |
| Mastercraft | One-stack deposit, expiry cost and vendor break-even in Listing quote | Disenchant estimates, profession leveling, crafter search, and market context outside the Trade Desk |
| TSM | Side-by-side minimum buyout and market value through its Lua API | Price data, automatic accounting, posting groups and operations |
| OneForAll | Listing quote is available beside the existing utilities and crafting shortcuts in the Trade Desk sidebar | Collection and map tools pending individual coverage checks |

The Lua tests simulate native deposits for both auction item types, a closed auction house, choosing a different stack, and changing the source used for the sale scenario. The 4.3.0 package still needs a live check against the sell pane.
