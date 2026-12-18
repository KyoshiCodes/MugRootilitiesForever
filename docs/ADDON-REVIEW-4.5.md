# Mug Trade Desk and recruiting · 4.5.0

Guild Recruiting no longer asks for a pasted `/targetexact` command. Clicking a listed guildless player selects that player in MRF, highlights the row, and names them on the status line. Outside combat the same click is a `SecureActionButtonTemplate` macro, `/targetexact First Surname`. The click never sends an invite.

**Invite Name** is a separate secure button. It rechecks that the selection is still the same nearby guildless player, that you can invite, and that 30 seconds have passed since the last request for that player. It then calls `C_GuildInfo.Invite` or `GuildInvite`. If neither function exists, the button runs `/ginvite` instead. Forever names that arrive as `First, Surname` are stored with a space. Control characters and macro punctuation are rejected.

Disenchant estimates are the next Trade Desk slice. **Craft & Trade → Disenchant estimates** lists carried uncommon, rare and epic armor and weapons and shows the expected dust, essence or shard value with native coin icons. Listing Quote repeats that total for the quoted stack. The brackets are the public classic ranges through item level 65 for rares and 88 for epics. Expected quantity is an even split of each published range. Shields and off-hands use the weapon table. Quest items are excluded. Nothing is disenchanted, vendored or posted from this view.

Material prices use the existing MRF path: Auctionator cache, a manual estimate, then a saved snapshot. `TSM_API.GetCustomPriceValue("DBMarket", ...)` is read only for a material MRF cannot price. Trade Desk still does not require TSM, Mastercraft or OneForAll to open.

| Tool | 4.5.0 consolidation | Still owned by the standalone |
| --- | --- | --- |
| Mastercraft | Classic disenchant expected value beside vendor and auction figures | Profession leveling and crafter search. Repair and junk automation stay with the provider you already chose |
| TSM | Optional market value for a disenchant material when MRF has no quote | Price database, groups, operations, bulk posting, cancel scans and automatic accounting |
| OneForAll | No new collection or map surface in this slice | Collection, map and the rest of its utilities |
| Scrap / repair overlap | Unchanged. MRF does not auto-repair or auto-sell | Keep one automation owner until a one-character trial |

## CurseForge and WoWUp

MRF can be packed as the single `MugRootilitiesForever` folder for a future public listing. The folder is GPL-3.0-only, targets interface 16001, and does not bundle TradeSkillMaster, Mastercraft, OneForAll, Scrap or Auctionator. Those addons stay optional readers when the player already has them. A public package should not include `_Reserve`, desktop tools, SavedVariables, guild snapshots or account paths.

Do not disable a standalone addon only because this version covers one of its features. Recruiting, coin display, the sell queue and disenchant estimates are usable with those addons turned off. Posting, groups, profession skill-ups, crafter search, collection tools and repair or junk automation are not replaced yet.

## Kyoshi Ghosts

1. Install only while the client is fully closed. Keep the 4.4.0 backup. Confirm `/mrf check` reports 4.5.0.
2. Click a nameplate candidate in `/mrf recruit`. Confirm the highlight, the status line, the new target, and that chat shows no invite until **Invite Name**.
3. With a willing guildless player, send one invite and confirm the 30-second guard. Step into combat and confirm the recruiting actions hide.
4. Open Disenchant estimates for a carried green. Confirm coin icons and that the footer in Listing Quote matches. Post nothing and do not click Disenchant in the profession window unless you mean to.
5. Restore any Mastercraft, TSM, Auctionator or ElvUI setting the trial changed.
