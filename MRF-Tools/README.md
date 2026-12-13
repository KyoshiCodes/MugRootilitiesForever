# MRF Companion · 0.24.0

Choose **All**, **Pending**, or **Needs attention** beside **Copy in-game checks**. These options apply to the changed providers in the latest scan. A stale or missing result counts as Pending. Pending and Needs attention batches require MRF 0.24.0 in WoW and merge into the current checklist. Use All for a full replacement. Exporting results from WoW includes all eligible rows regardless of the in-game filter.

Use **Paste in-game results** after copying an export from /mrf provider review. Results apply only when the provider version and file fingerprint match your latest scan. A changed language or class module can invalidate its parent's result. Update Watch shows matching results on the provider's detail row and summarizes changed providers before accepting the baseline. Companion stores one latest result per provider in companion-local.json. The in-game list still holds separate results per character.

After a local scan, click **Copy in-game checks** in Update Watch. Paste and import the checklist in **/mrf provider review**. It includes changed Auctionator, GearQuest, QuestieDB, OpenXP, ShortestPathForever, Mastercraft and MerathilisUI providers with usable version metadata. OpenXP language and GearQuest class-module updates contribute to their parent's check. Each row opens its MRF feature and stores a manual result on the current character. Copy before accepting the desktop baseline so the changed providers remain in the batch.

Update Watch keeps its comparison baseline across scans. The first scan in this version uses the previous saved inventory if available. **Providers** lists changes to addons that supply MRF features. Select an addon to see its suggested in-game check. The HTML report includes removed folders and the comparison date. Once you have reviewed the changes, **Accept baseline** adopts the last scan. Dependency warnings and embedded-source differences stay visible when applicable. A scan reads addon files without changing them.

**Sessions** shows the change in XP, net gold and item rates for the newest three timed runs compared with the preceding three. Keep the original newest-first export order. Each rate divides total activity by combined active time. Untimed rows are excluded.

Use Ctrl or Shift to select runs, then **Draft Discord summary**. This prepares a local, editable draft with combined totals and rates only. It omits character, location, run and farm labels. Review server, channel and final text before any send. Drafting requires no bot or network. The existing Review and send action requires bot access and confirmation. No desktop data is automatically transmitted to WoW.

**Inbox** can filter unread or acknowledged findings by dependencies, borrowed sources, releases and inventory changes. Restore selected returns an acknowledged item to Unread. Run Update Watch for fresh checks.


**Compare** uses the totals pasted into Sessions. Choose two character labels and an hourly metric. The chart aligns the latest runs on the right and shows gaps for untimed runs. Hover for values. The summary compares time-weighted rates across timed runs in each current import. Snapshots shows up to 24 changed aggregates per character by import time. Existing sessions start with a baseline on first use. Overlapping exports are never summed together.

Enter a profile name and click Save profile to remember the selections. Choose the name and Load to restore them. Forget character removes its snapshots and associated profiles. All of this stays in companion-local.json. Keep that file private and preserve it when updating.

## New pages

**Sessions** imports character totals from the existing run library. Use /mrf runs → Export → Copy all run totals. Paste every part in order, one row per line, into the input box. Enter a unique character and realm label and confirm the row count. Import replaces the local snapshot for this label. It does not append duplicates or edit the game. Detail exports are unsupported. Rates divide totals by active time. Select a run for its own rates or reselect the character for overall rates.

**Inbox** lists findings from the latest Update Watch scan. Acknowledge a row to hide that finding. Changed details or a different source hash produce a new notice. Use Review addon to open the filtered inventory. Session labels, totals and acknowledgment keys are stored locally in companion-local.json. Keep the file private. Forget character removes that snapshot.

**Consolidate** optionally moves a standalone HunterForever or Fieldbook folder to Interface/MRF-Retired. This affects all characters. Use /mrf audit → Compare, verify the MRF replacement on every affected character with the standalone copy disabled and close WoW before proceeding. The Windows helper checks folder names, replacement files, required manifest dependencies and client process state. It cannot verify settings or feature parity. Restore standalone moves it back without overwriting a newer folder. Close WoW first. Check module conflicts after restoring. No saved variables are moved. Other providers and partial overlaps are excluded. A permissions error leaves the operation incomplete.

## Getting started

Extract both **MRF-Tools** and **MRF-Music** into the same parent directory outside WoW. Double-click **MRF-Tools/Start MRF Companion.cmd**. The standalone launchers still work.

- **Update Watch** shows the last saved scan. Use Local scan for an offline refresh or Online scan for supported release feeds. Select a row for details, filter by Review, Dependencies or Borrowed, or open Report for all entries including removed folders. Folder names cannot establish enable state. Blizzard dependencies appear separately for client verification. Review includes tracked source changes, version mismatches and feed changes since the last successful check. Check manually when a source has no feed. Allow a scan to complete before closing.
- **Discord Desk** embeds the existing opt-in bot controls. No account connection starts automatically.
- **Music** opens the browser player through the same loopback address and browser library. Paste an HTTPS video or playlist link to prefill it. Confirm Load & save, then press play. Close any standalone player server before using the companion. Keep the companion running to reload the player.


Keep this folder outside WoW. Use Python 3.12 or newer with Tk on Windows. These helpers are optional. Close the game before updating addon files. Reading manifests and using Discord Desk work while playing.

## Update Watch

Double-click **Check Updates.cmd**. Choose N for local-only or Y for release lookups. The first scan can take several minutes. Open **Update Watch.html** afterward. For another installation use `python -B updates.py "D:\Games\WoW\_forever_\Interface\AddOns" --online`. Omit --online to stay offline.

- Each folder with a TOC gets a row. Selection favors interface 16001 and Forever filenames. Check multiple client variants yourself. Comparing hashes detects edits in Lua, TOC and XML even without version changes. The previous successful scan is stored in inventory.json. Keep the HTML and inventory private.
- sources.json holds checksums for 27 Hunter inputs and 13 OneForAll inputs. Differences include comments, locale edits and missing files. Modified MRF-specific FieldBar.lua is excluded. Inspect changes and rerun the recipe, talent and transit tests before updating the adapted copies. A standalone update never overwrites them.
- The seven configured public [GitHub feeds](https://docs.github.com/en/rest/releases/releases) return latest releases. Confirm the flavor and dependencies. [Hunter Forever](https://www.curseforge.com/wow/addons/hunter-forever) and [OneForAll](https://www.curseforge.com/wow/addons/oneforall-forever) have dated reference versions from December 12, 2026. These dates do not refresh without a feed.
- For optional [CurseForge API](https://docs.curseforge.com/rest-api/) checks, configure your own MRF_CURSEFORGE_KEY in the local process environment. Online mode sends eligible project IDs to CurseForge and checks stable files tagged 1.60.1. With a key, that lookup takes priority over GitHub for mapped CurseForge IDs. Ambiguous filenames, missing releases and unsupported providers need manual review. Check your addon manager for other projects and compare ElvUI and MerathilisUI together. Never put keys in Lua, saved variables or commits.
- In 0.13.0 use /mrf updates to save an independent account-wide version baseline. Use Changes after restarting the game following updates. Update Watch never installs, enables or disables addons.

## Discord Desk

Double-click **Discord Desk.cmd**. Paste a Discord channel or message link from /mrf discord using **Paste link**, then choose **Open channel / voice**. An event link opens the event. Voice audio and channel joining stay in Discord. Invites can be pasted directly into Discord.

For optional live actions, use a guild-approved Discord application bot on a trusted computer. A bot token grants access wherever that bot is installed. Use a dedicated, least-privilege bot limited to the intended server and channels. Do not distribute its token to guild members. Never supply a personal user token. Enter the bot secret locally in the masked field. Close the desk to end the session. The helper does not save credentials or Discord content. Clipboard history is managed by your OS.

1. Enable Developer Mode in Discord to copy numeric server, member and message IDs. Enter the server ID or paste a channel link. Choose Channels or Events and double-click a row. Member and Voice use a specific member ID. Voice requires access to connect to that room. Voice lookup returns the room if available.
2. For text channels, Read requests the last 25 messages. The bot needs View Channel and Read Message History. Text visibility can require Message Content access. Double-click a result to select its message ID. Use the horizontal scrollbar to inspect longer text.
3. Choose a reaction or type a draft. Review the server ID, channel ID and exact action before confirming. Messages are sent as the bot with mention parsing disabled. Reactions may require Add Reactions and sending requires Send Messages. No automatic relay, background polling or retry. Check Discord after an ambiguous network failure before repeating an action.

See [Discord messages](https://docs.discord.com/developers/resources/message), [voice states](https://docs.discord.com/developers/resources/voice), [permissions](https://docs.discord.com/developers/topics/permissions) and [gateway intents](https://docs.discord.com/developers/events/gateway#gateway-intents). Run `python -B test_tools.py` for offline checks.
