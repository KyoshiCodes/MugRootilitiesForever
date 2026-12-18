# MRF visual polish brief

Mug Rootilities Forever is a modular Lua addon for WoW Forever. Prepare a coherent, original visual system for the Field Dock, Launcher, Dashboard, Alerts, and dense tool panels. Match the dark, high-contrast feel of the active ElvUI profile. Retain a classic Warcraft option and make artwork, audio, and theming optional by character.

## What the live HUD showed

| Surface | Current use | Design objective |
|---|---|---|
| Upper-left Field Dock | XP, free bags, gear, launcher access | A small readable strip with a collapse action and consistent icons. |
| Navigation | Several arrows and a separate journey detail panel | One primary direction cue, with secondary destinations on demand. |
| Right-side tracker lane | Quest progress, gear rewards, inventory overlays | Reserve room for the current tracker. Preview the state with inventory and tooltips open. |
| Lower-center combat lane | Player and pet frames, ammo, action bars | Keep combat information close to the character. Put optional decoration at the edges. |
| Item tooltip | In-game sell price, repeated market values, MRF stack value | One compact headline per price type and an optional detail state. |
| Full-size MRF window | Tabs, action rows, search and footer controls | Shared hierarchy, focused keyboard state, clear selected and disabled styles, and room for localized text. |

## Gemini handoff prompt

> Design an original, cohesive UI for Mug Rootilities Forever, a modular WoW Forever addon. Use dark charcoal surfaces, subtle warm or faction-aware accents and restrained Warcraft-inspired forms. Keep the classic theme readable. Treat player class color as identity and use separate semantic states for danger, success and selected controls.
>
> Produce three visual directions and a recommended direction with annotated wireframes. Include the collapsed and expanded dock, a launcher grid with selected and disabled slots, the alert queue, the dashboard, and a dense search-and-results panel. Show standard gameplay, bags-open, and combat-safe layouts at 1920×1080, with a smaller-screen crop for legibility review. Use fictional text and test data in the mockups.
>
> Return a design-token table for color roles, type sizes, spacing, borders, opacity, and icon dimensions. Specify display order, truncation rules, hit areas, and loading, disabled and empty states. Suggest a compact icon set for class identity and utility categories. List up to three optional cues for opening a menu, completing a goal and receiving an urgent warning. Pair each cue with a visual state and a mute control. Provide mockups and a checklist for validation in the game client.

## Asset and integration plan

- Retain the owner's MRF mark and its existing Media/MRF.tga source. Review legibility at launcher and addon-list sizes. Class motifs use client textures and character portraits today.
- Start the icon family with travel, gear, loot, quests, PvP, bags, economy, alerts and settings. Design each icon to read in monochrome at 16–24 pixels. Review color variants after the silhouette works.
- Author only original or approved textures and sounds. Track filenames, source, author and reuse terms alongside assets. Use small native textures and native sound kits for the first playable prototype. Verify custom texture and sound formats in the Forever client before choosing export presets.
- Keep the theming boundary in Windows.lua, Appearance.lua and HudIdentity.lua. Keep controls, saved layouts and action logic in their existing modules. Prototype the dock and launcher first, then apply the approved tokens to dense windows. Audit texture file count and memory during the rollout.
- Test both themes at the existing scale presets, with class and faction accents, long translated labels, bags open and multiple alert states. Exercise low-detail artwork, text-only status cues and sound Off.

The brief is ready to use in Gemini. Use the written HUD observations and fictional data for the initial pass. If images would help later, create a redacted reference sheet that excludes chat, account identifiers, and player or guild details before sharing it with an external service.
