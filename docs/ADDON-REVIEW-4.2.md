# Mug Trade Desk consolidation · 4.2.0

## Live 4.1.0 comparison

On Kyoshi Ghosts in Thunder Bluff, Mastercraft and MRF both recommended Auction for a stack of 20 Heavy Mageweave Bandages. Vendor payout was 1g 20s. MRF estimated 1g 42s 12c after a 5% auction cut, before deposits. Both also recommended Auction for Elixir of Greater Intellect. The Trade Desk marked a Coated Cerulean Vial Keep with a quest reason.

During an isolated tooltip trial, MRF kept showing its Auction verdict after Mastercraft's verdict was switched off. Mastercraft's distinct craft cost and deposit information still appeared. The temporary verdict switch used an in-game timer to restore the previous setting. No trade or permanent provider cutover was made during this trial.

## Choosing the loot advice provider

Open `/mrf trade rules`. Compare shows both verdicts for testing. Once you are satisfied with MRF's results, use Mastercraft's own settings to switch off its loot recommendation and choose Fallback in MRF. Fallback checks the actual Mastercraft setting on each bag hover. It yields if that setting is on or unknown. The preference is per character and can be reviewed under Feature Overlap.

The Trade Desk keeps quest items and equipped ammunition ahead of sale advice. It distinguishes Auctionator cache, user-entered estimates and historical MRF snapshots. Old snapshots trigger Review. Sale estimates account for the standard cut, and the rules let you require extra margin in copper and as a percentage of vendor payout to cover costs and your time.

## Standalone features still in use

| Tool | Available in MRF | Coverage to verify before standalone removal |
| --- | --- | --- |
| Mastercraft | Carried-item verdicts, quest and material protection, recipe planning, buy vs. craft comparison | Deposits and break-even display, disenchant estimates, profession leveling and crafter search |
| TSM | Trade Desk ledger, market estimates, auction search and workshop handoffs | Automatic accounting, groups and operations, and bulk posting workflows |
| OneForAll | Sidebar access to MRF quest, transit, dungeon, class planning, and material tools | Collection and map utilities not yet represented in the Trade Desk |
