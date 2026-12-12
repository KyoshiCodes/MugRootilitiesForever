# Development and recovery

Use Python 3 with lupa’s Lua 5.1 backend. Run from the repository root.

```powershell
python -m pip install lupa
python -B _Reserve/build_mrf.py
python -B _Reserve/test_release.py
python -B _Reserve/test_fieldbar.py
python -B _Reserve/test_fieldbook.py
git status --short
```

The release suite imports test_mrf.py and compiles the live manifest. It simulates the UI and event bus. The fieldbook suite additionally checks the 2,191 source recipes if the original OneForAll/Data tree is present locally. Do not commit that tree. Full visual, protected-frame, localization and event behavior require in-game checks.

Edit normal MRF modules in MugRootilitiesForever. Edit HunterForever and Fieldbook under _Reserve/Parked, then regenerate. The builder adapts the source with checked replacements and rewrites the .toc and wrapped modules. Do not edit generated copies alone. Update the version in the builder, Windows.lua, release notes and credits together. The owner-supplied logo is a 256-square uncompressed 24-bit TGA. Preserve the Media folder in every release. The checked-in class talent reference is maintained separately from the builder. The checked-in timetable is a separate adaptation of attributed source data. Retain the notices and verify every route against M.times.at when refreshing it.

## Release checklist

1. Run all checks on the working copy and in a fresh checkout. Review the diff. Confirm GuildSnapshot.lua contains only the nil template. Preserve licensing files. Keep real widget outputs outside the checkout.
2. Archive only the directory MugRootilitiesForever with its folder name intact. Validate every .toc path and compare uncompressed bytes. Exclude _Reserve and development docs from the game installation.
3. Confirm the game has closed. Check paths and verify the previous install against its archive. Back up the addon folder before replacing changed files. Preserve any personal GuildSnapshot.lua and leave WTF alone. Copy the manifest last. Compare hashes and log the version.
4. Follow [the in-game checklist](../TESTING.md). To roll back, close the game, preserve current files and replace only MRF with the verified prior backup. Do not restore saved variables blindly. Restore ElvUI rows through /mrf bars before removing the module if the preset was applied.
5. Record the tested commit, known issues and the next step in the vault. Never publish the vault, private data, local backups or an entire AddOns tree as part of the project.
