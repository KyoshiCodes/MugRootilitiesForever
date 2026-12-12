# MRF Tools · 0.13.0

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
