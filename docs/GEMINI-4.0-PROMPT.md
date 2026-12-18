# Gemini prompt for MRF 4.0.0

Act as the visual designer for Mug Rootilities Forever (MRF), a modular Lua addon for the WoW Forever client. Design an original visual system for release 4.0.0. Start with the HUD, Field Dock and Launcher, then show how the same system scales to the Dashboard, alerts and dense utility windows. I want the legibility and restraint of my current ElvUI and MerathilisUI setup combined with our own Mug identity.

## Reference images and what to take from them

Some references may be omitted. Use the written descriptions and the layout diagram for anything missing.

| Attachment | What to study |
|---|---|
| **01-MRF-Layout-Map.png** | Clean reference for where the information sits and how the right side becomes crowded when inventory opens. |
| **02-Mug-Brand-Art.jpg** | The Mug identity. Use the frosted tankard silhouette, amber root beer, cool blue edges, warm metal trim and a little tavern humor. Use the composition for the large emblem and design a simpler matching mark for tiny controls. |
| **03-MerathilisUI-Menu.png** | Inspiration for dark panel surfaces, thin borders, readable labels, compact buttons, quiet texture and restrained emphasis. The large character and decorative game menu are useful examples of where heavy artwork fits. |
| **04-MerathilisUI-World-HUD.png** | Original gameplay layout, including the crowded right side, center-bottom action rows, map and utility icons. Use the spacing and contrast as a reference for coexistence with other addons. |
| **05-MRF-World-HUD.jpg** | Later live layout. MRF’s compact Field Dock is at upper left, Hunter ammo and quiver information sit near the player frames, and route cues and tracking blocks compete around the top and right. |
| **06-MRF-Inventory-Overlap.jpg** | The open inventory encroaches on parts of Questie, GearQuest and Journey. Show how MRF can keep those views useful with a narrow right-hand lane, a compact summary and details on demand. |

Create an original MRF treatment. Use MerathilisUI as a reference for readability and integration. Draw original borders, controls and seasonal art with the proportions of a fantasy utility UI. Derive new motifs from the Mug brand. Use generic fantasy materials and original icon shapes for the mockups. Treat any player names, chat, guild details and account data in references as private. Use fictional labels and inventory values in every output.

## Visual system

- **Signature MRF** uses charcoal inside panels, smoked brass or wood at their edges, amber and cream for Mug warmth, and frosted teal for secondary accents. Use the full emblem for the Launcher header or Appearance preview. Use a simple tankard or crest silhouette for small HUD buttons. Leave open world and combat space clear.
- **Classic** uses warm stone, leather and brass for a Warcraft-style UI. **Profile match** follows the installed ElvUI palette, typography and scale when available. Show how the original MRF skin remains coherent by itself.
- **Class, race and faction** are independent customization layers. Keep class colors stable. Put class motifs in small slots, with examples for Hunter bow, arrows and pet, plus Warlock and Paladin. Use optional portrait or faction treatment on the Field Dock and Launcher. Show one example of seasonal visuals layered over class artwork.
- Use separate text, shape and color for danger, warning, selected, disabled and success states. Class and seasonal colors are decorative accents. Keep labels readable on bright outdoor scenes, in a dark dungeon and when a translucent panel overlaps a busy tracker.

## Seasonal Mug packs

Each pack should reuse the same frame and icon grid. Give it a small emblem, an accent palette, a compact icon subset and one larger illustration for the Launcher, a preview or the Dashboard. Use recognizable holiday shapes with original fantasy craftsmanship.

| Pack | Art direction | Motifs to explore |
|---|---|---|
| **Halloween** | Candle amber, plum, soot and green flame | A jack-o’-lantern tankard or pumpkin lantern, wax seals, carved bat silhouettes and tavern lantern trim. |
| **Christmas / Winter Veil** | Frosted teal, pine, berry red and warm gold | A snow-capped tankard, evergreen sprigs, rune-wrapped gifts and a forge-warm lantern. |
| **Easter / Spring** | Cream, leaf green, sky blue and a small lavender accent | A painted egg with Mug crest, a sprout, woven basket trim and a rabbit silhouette paired with a mug handle or tankard. |
| **Extensible seasonal slot** | Same layout with interchangeable art tokens | Sketch one small example for a summer bonfire or harvest festival. Show which palette and motif tokens change. |

Include per-character **Off**, **Manual** and **Auto** modes. Manual should allow a preview at any time. Auto should show the active season and allow a manual override, with Signature or the selected base skin as fallback. Keep the event-date source configurable as an implementation decision for WoW Forever. Show **Subtle** and **Full** art levels, with combat hiding decorative flourishes. Use static art as the default. If proposing motion, show it as an optional, low-cost accent with a reduced-motion setting.

## Layouts to design

1. **Gameplay HUD.** Show single-line, expanded and hidden states for the Field Dock. Keep XP, bags and gear glanceable and make the Launcher discoverable. Keep Hunter ammo near the existing player and pet frames. Reserve the center-bottom for action bars, the upper right for the minimap, the lower left for chat, and the right side for one primary tracker lane.
2. **Travel and inventory.** Show one primary route cue with a way to open secondary destinations. Design the inventory-open state with a visible quest summary and a way to expand reward details. Show a compact item-price tooltip with vendor, stack and auction information plus optional details.
3. **Launcher and Dashboard.** Use the existing customizable shortcuts and saved layouts as the model. Show idle and active shortcuts, a selected slot, a locked or unavailable slot, tooltip placement and the signal for an automatic layout hold. Give the Dashboard a task-oriented hierarchy for leveling, travel, inventory or PvP.
4. **Alerts and dense panels.** Show an urgent compact alert, a cooldown or clear state, and a dense search-and-results view using the same tokens. Use the overlap review comparison as an example. Use labels and icons that still work with sound Off.

MRF already registers an optional **MRF Launcher** slot in ElvUI DataTexts. Show that compact native entry point next to neighboring MerathilisUI-styled slots and show the standalone MRF launcher opened from the Field Dock. The DataText should inherit its host panel’s presentation. MRF owns the window that opens, its shortcuts and its seasonal accents. Keep the ElvUI profile and protected action bars outside the visual migration.

## Deliverables

- Propose **three distinct directions** and recommend one. For that direction, show annotated screen compositions at 1920×1080 for regular play, bags open and combat. Include a 1280×720 or reduced-scale readability check and one example of each seasonal skin applied to the same Launcher or Dock.
- Supply a **design-token table** for backgrounds, text, borders, focus and selected states, class or faction accent, warning severity, spacing, opacity and typography. Include component dimensions or proportions and rules for truncation, minimum hit area and long translations.
- Provide an **original icon sheet** with silhouettes for quests, loot, bags, travel, gear, combat, PvP, economy, alerts, settings and the seasonal motifs. Show 16-, 24- and 32-pixel readability. If producing assets, supply transparent source imagery and a manifest of filenames, size, purpose and origin.
- Propose **three optional audio cues** for opening the Launcher, completing a goal and an urgent warning. Specify duration, character, visual counterpart, controls for preview and mute, and rate-limit priorities. Prefer restrained tavern sounds for routine actions and a distinct signal for urgency.
- End with a **Lua implementation handoff**. Describe which work belongs in shared window chrome, Appearance, HUD Identity, the Field Dock, the Launcher and Alerts. Preserve saved layout anchors, keybinds and module enablement through the visual migration. Include test states for Classic, Profile match and each holiday, plus no ElvUI, sound Off, inventory open, combat, varied class colors and a smaller UI scale. Propose an asset budget and verify client formats during implementation. Keep CPU, texture memory and readable combat information in the acceptance checklist.

I’ll pick a visual direction before implementation. Make the recommendation detailed enough that an addon developer can implement the chosen components without guessing the layout or states.
