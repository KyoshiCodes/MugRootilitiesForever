# Discord feasibility · 2026-12-12

The standard WoW addon sandbox provides game events, UI controls and managed saved variables. No supported general-purpose Discord network client was identified in this Forever installation. Treat saved data as a logout or reload boundary, not a live stream. See [WoW addon loading](https://wowpedia.fandom.com/wiki/AddOn_loading_process).

| Capability | Current support | Practical next step |
|---|---|---|
| Channel or event link | Per-character saved URL and Ctrl+C selection | Paste into Discord or a browser |
| Online and voice counts | Optional dated public widget snapshot, up to 50 channels | Update manually with the client closed |
| Member list | No roster stored | A separately authorized app could expose permitted members with consent and the required intents |
| Messages and reactions | No live connection from Lua | Explicit user actions in a separate companion using a guild-approved bot and channel permissions |
| Voice | Copy a visible channel link | Join through Discord. Live audio and signaling stay outside the addon |

The optional [_Reserve helper](../_Reserve/discord_snapshot.py) requests the [public guild widget](https://docs.discord.com/developers/resources/guild#get-guild-widget). Run it only for a permitted server. A configured invite channel can cause Discord to create an invite. Prefer a widget without that configuration. Counts can be incomplete. Member names and IDs are discarded. Never run the helper against a development checkout or publish its output. No server was queried during the release tests.

A future companion should use the [Discord developer platform](https://docs.discord.com/developers/quick-start/getting-started), respect [permissions](https://docs.discord.com/developers/topics/permissions), and keep bot credentials outside the addon and its saved data. Use a separate desktop UI for [messages and reactions](https://docs.discord.com/developers/resources/message) with a visible destination and explicit send action. [Voice connections](https://docs.discord.com/developers/topics/voice-connections) require networking and media handling. The existing Discord client is the practical voice surface. Do not automate a personal account or relay guild chat automatically.
