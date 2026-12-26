# Mac and Cheese

These are two independent offline Mac playtests. Give Felix only the two verified ZIPs. Each contains one app and a short Romanian README. Extract each in its own folder and launch the app from Finder. Keep the ZIPs intact when sharing so the Unix permissions survive.

## Rebuild on Windows

Run **Build Mac and Cheese.cmd** at the repository root on the shared `main` checkout. It snapshots local source, including edits. Use `--game SpinballRunners` or `--game BumperShot` for one game. The two builds run independently so a failure in one still allows the other to finish.

Use 64-bit Windows, Python 3.10 or later with pip, Windows PowerShell, robocopy, curl and the official Godot `4.7.2.stable.official.ed1daf0bf` editor. Use `--godot` to override the editor path. The first run downloads the matching official template archive and Zig 0.14.1 for the launcher. Both downloads have pinned SHA-256 digests. The tools stay in the ignored build area. The Mac needs neither tool.

Both games require the existing private Buddy art. If missing, use `tools\import_buddy_pilot.ps1 -Archive <local-portrait-zip>` as described in the [Buddy Pilot notes](BUDDY_PILOT.md). Keep the original archive and local portrait files out of Git.

The final archives live under `test-results/mac-and-cheese/`. Check for a fresh `Verified` line and size for each. A failed build leaves an earlier verified ZIP intact. Each build has separate project, profile, bake and verification directories. Logs and resource inventories are for developers only.

- **Sonic Spinball Runners - Felix Edition - macOS.zip** uses the Prototype run, the 21-character roster, seven Teams, three Types, Challenge, Practice and scored Endless. The export stages Boards 1–30 and the 16 themes with all 96 authored appearances. Each cached theme must pass the bake and collision checks for all 30 Boards. Missing or stale themes are baked in the snapshot. Source textures, including the hardware SVGs, must match the bake fingerprints after export.
- **Bumper Shot - Felix Debug Edition - macOS.zip** opens the native Pocket Arcade workshop directly in Sandbox. It includes the optional workshop lesson, Emerl, decks, binder, unlimited packs, pack controls, battle cheats and its own Skyline bake. The longer progression tutorial belongs to the separate Windows playtest. Both Mac games use release players.

## Felix settings

The regular [Pilot](BUDDY_PILOT.md) requires an editor build and an opt-in. The staged game alone enables the full catalogue in a release player. It includes the 48 extra portraits, verifies their hashes and decodes the original PNG bytes from the pack. Current Chao, drafts, upgrades and the Compendium work through the existing Buddy system. The standard roster stays at 52. Existing character visuals and special forms follow the game. There is no separate costume picker.

Spinball opens with a two-Zone Challenge. The first Act needs 1,000 points and later targets rise by 500 per Act. Fresh preferences use 100% fall speed limit, 120% gravity, 100% table roll, +50% bumper and flipper boosts, 100% loop boost and combo speed scaling at +10% per tier. Settings remain adjustable. Changing settings uses only the playtest profile.

Both games request Forward+ with Metal and high-resolution windows. Apple M GPUs start at Desktop quality, avoiding the generic integrated GPU reduction. The launcher and engine both contain arm64 and x86_64 slices. Actual performance, shader compilation, controller behavior and Intel GPU compatibility depend on the Mac.

## Storage and signing

Godot [derives its macOS data path from HOME](https://github.com/godotengine/godot/blob/4.7.2-stable/platform/macos/os_macos.mm) before the first scene runs. Finder starts a small native launcher. It gets Darwin's per-user temporary directory, validates each private directory, sets the process home, working directory and temporary folder, then replaces itself with the official player. The player finds its same-named PCK in `Contents/Resources` through [normal release discovery](https://github.com/godotengine/godot/blob/4.7.2-stable/core/config/project_settings.cpp). Path override switches are unavailable in release players.

The private homes are `$TMPDIR/MacAndCheese/SpinballRunners/` and `$TMPDIR/MacAndCheese/BumperShot/` using the system temporary root before launch. Each game's `user://` is `Library/Application Support/Playtest` **inside its temporary home**. The app checks this location on macOS. Engine file logging and disk shader and pipeline caches are disabled. The apps have no uploader, updater, installer or background service. macOS can keep its own Finder history, window state, Gatekeeper decisions, diagnostic logs, crash reports and Metal driver caches. These belong to the system and the games never try to clear them.

Use **Data** in Run Setup or **Playtest Data** in the workshop. **Control+D** also opens the menu. Finish a run or return to the menu before exporting. A game can reopen its data until macOS cleans up temporary files.

- **Open Playtest Data Folder** opens the game's own directory in Finder.
- **Export Playtest Data** writes and reveals a temporary ZIP of saved run reports with notes, or workshop profiles with cards, decks, packs and feedback. It skips unrelated files, symlinks, previous ZIPs and system data. Copy or share the ZIP manually before clearing.
- **Clear Playtest Data** asks for confirmation, removes this game's recognized records, preferences and local export ZIPs, then quits. Empty directories can remain. Copies saved elsewhere and the other game are untouched.

Godot's [macOS ZIP exporter](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_macos.html) signs the nested official player and launcher ad hoc. No Apple account or notarization is involved. If the developer cannot be verified, use Apple's [per-app Open Anyway instructions](https://support.apple.com/en-us/102445) only for a trusted copy. Stop if macOS reports damage or malware. Leave system security enabled.

## Verification

Before publishing either local ZIP the build checks both Mach-O architectures, Unix permissions, embedded signature pages, entitlements, the nested player seal, resource hashes and PCK inventory. It exercises the extracted pack in an isolated matching Windows release player and runs external headless checks against that same pack. Those checks cover the data menu and selective export and deletion, Board fingerprints, all Buddy portraits and ranks, character selection, physics and telemetry, workshop cheats, decks, matches, all 96 Skyline appearances and simulated pointer input at four sizes. They cannot exercise Finder, Gatekeeper or Apple hardware.

### First test on Felix's M4 Pro

1. Extract both ZIPs separately and launch each app from Finder. Check that the windows fit and the text stays crisp.
2. Launch a Ball, use both flippers and try a controller. Check reflections, shadows and first-use stalls across a Zone change. Pick a Buddy and reopen the Compendium.
3. Use the trackpad to open a pack, inspect a card, build a deck and play against Emerl. Check click placement, drag and secondary click.
4. Quit and reopen both games. Check progress, open each temporary folder and export both ZIPs. Save copies first. Clear one game's data and check that the other keeps its progress.
