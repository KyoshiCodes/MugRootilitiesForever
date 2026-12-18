# MRF 4.1 trade consolidation

The Mug Trade Desk uses a category sidebar with short item rows and on-hover details. It brings together MRF’s Bag Desk, keep lists, Workshop, Recipe Planner, material projects, price estimates, and farming reports. The ledger tracks manually entered sales, purchases, and fees. It uses copper totals and stores the latest 250 entries per character.

The installed manifests reviewed were TradeSkillMaster v4.15.14, OneForAll 6.17.0, and Mastercraft 2.4.5. In Feature Overlap, look up **Item disposition advice** to compare Mastercraft’s Loot advice setting with Trade Desk’s Bag tips.

Use **Providers** in the Trade Desk to reach those add-ons during migration. The shortcuts open the original provider's window as long as its slash command is registered.

| Capability | MRF 4.1 coverage | Standalone decision |
|---|---|---|
| Mastercraft bag recommendations | Per-item Keep, Auction, Vendor, or Review, using current bag binding, quest status, MRF keep lists and tracked materials. The hover detail gives the reason and estimated auction proceeds after 5%, excluding deposits. A separate bag tooltip line is optional. | Trial the overlapping recommendation overlay on one character. Keep Mastercraft for live profession skill-up guidance, remote crafter discovery, and specialized pricing until those workflows have replacements. |
| Mastercraft crafting and stock planning | Workshop covers modeled inputs, live profession reconciliation, project shortages, goals, and direct-versus-craft-chain estimates. The Trade Desk points to these existing views. | Compare one material project and recipe end to end before removing either provider's display. |
| TSM prices, shopping and operations | Price Desk and the optional Auctionator query cover saved estimates and exact item searches. The Trade Desk ledger is manual. TSM groups, rules, operation execution, automatic accounting, posting, and cancel scans remain separate. | Keep TSM for any of those workflows. Test the specific price line or search UI in isolation before switching it off. |
| OneForAll recipe catalog, stocked materials and utilities | Existing MRF recipes, projects, travel and utility modules cover individual tasks. The Trade Desk routes crafting workflows from a sidebar. | Leave the rest of OneForAll available, including map, profession and other character tools that passed no replacement trial. |
| Duplicate repair or auto-junk | Use MRF Feature Overlap to identify the active owners. Current Trade Desk recommendations are advisory. | Use one provider per automation. Verify keep rules and a real repair or junk sale before changing ownership. |

TSM and Mastercraft source and data were used for feature comparison. Each publishes an all-rights-reserved notice. Trade Desk logic, layouts, and artwork are MRF implementations. Current MRF uses the existing attributed OneForAll recipe catalog and Auctionator’s published search interface.

## First cutover trial

1. Set Bag tips to Off in Mug Trade Desk, then compare a protected item, an unbound auctionable stack, a soulbound item, and a stack with no quote. Confirm the row reasons and right-click keep behavior.
2. Enable only the Mug Trade Desk bag recommendation and turn off the matching standalone advisory line for the same character where the standalone offers a local toggle. Keep auction pricing providers enabled while comparing quotes.
3. Repeat the same bag hover and auction workload for each baseline sample. Compare symptom and resource data in `/mrf consolidate overlap`. Verify the same price type, same quantity, and same bag item remain visible.
4. Record the chosen owner after the trial. Keep all standalone modules available until their remaining features have been checked.
