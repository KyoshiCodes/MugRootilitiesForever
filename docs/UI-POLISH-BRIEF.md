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

## Gemini handoff

Use the [paste-ready 4.0.0 Gemini prompt](GEMINI-4.0-PROMPT.md). The local reference pack is in D:/AddOns/_Reserve/Gemini-4.0. Start with Prompt.md, the clean layout map and the Mug artwork. The four optional captures show the earlier MerathilisUI setup and the 3.7.0 HUD and inventory overlap. Review the gameplay captures for private details before using them outside the project.

The first design review covers original Mug styling, seasonal art for Halloween, Christmas / Winter Veil and Easter / Spring, the existing ElvUI DataText entry, responsive HUD states, small icons, and optional audio. Use the selected concept to scope implementation.

## Asset and integration plan

- Retain the owner's MRF mark and its existing Media/MRF.tga source. Review legibility at launcher and addon-list sizes. Class motifs use client textures and character portraits today.
- Start the icon family with travel, gear, loot, quests, PvP, bags, economy, alerts and settings. Design each icon to read in monochrome at 16–24 pixels. Review color variants after the silhouette works.
- Author only original or approved textures and sounds. Track filenames, source, author and reuse terms alongside assets. Use small native textures and native sound kits for the first playable prototype. Verify custom texture and sound formats in the Forever client before choosing export presets.
- Keep the theming boundary in Windows.lua, Appearance.lua and HudIdentity.lua. Keep controls, saved layouts and action logic in their existing modules. Prototype the dock and launcher first, then apply the approved tokens to dense windows. Audit texture file count and memory during the rollout.
- Test both themes at the existing scale presets, with class and faction accents, long translated labels, bags open and multiple alert states. Exercise low-detail artwork, text-only status cues and sound Off.
