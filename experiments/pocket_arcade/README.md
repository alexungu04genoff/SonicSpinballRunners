# Pocket Arcade

Double-click **[Play Pocket Arcade.cmd](Play%20Pocket%20Arcade.cmd)** for the native Godot 4 playtest in this checkout. It opens Felix's sandbox on the second display when present. Use **Exit sandbox** for a separate ordinary collection. For a guest PC, extract the complete Windows ZIP and double-click the same launcher. The ZIP includes the standalone x64 runtime, game data, [Felix's guide](Felix.txt) and engine notices. No editor, account or network is needed.

[Open the HTML prototype](index.html) directly in a modern browser for the original workshop renderers. It uses sibling folders in the checkout. The HTML and native builds have separate versioned JSON backups. They share the catalogue, pack rules and Bank Shot design. They do not share saves. This experiment never loads a pinball save or scans a telemetry directory.

## Fast playtest

- **Open a Pack** in Godot (**Open Test Pack** in HTML) rolls a fresh run. Drag the wrapper or press Space. Use 1–5 to flip or inspect a card, S to skip and N to open another. Right-click a revealed native pull to favorite that instance. Check **Best pulls** for the highest surface grades. Standard and Pilot progress count distinct identities. Duplicate copies still have distinct serials, favorites, acquisition records and deck slots.
- **Cheats** in Godot or **Playtest Lab** in HTML opens the booster sandbox. Stock five sealed boosters at once. Natural uses the standard roster, sampled without replacement with 50 / 30 / 16 / 4 rarity weights. Set the odds of extra upgrades in **Drop rates**. Controlled provides any of the 100 Buddies, rarity filters, duplicate and exceptional packs, independent layouts, surfaces and editions. Explicit overrides take priority. **99 / 100** replaces the sandbox after confirmation and makes a completing pack available.
- **Bank shot demo** (under **How to play** in Godot) starts with Orbot, Cheese and Froggy. Aim Orbot at the top middle pocket through Cheese. The 2 attack, 1 bank, 1 Boost and 1 Relay deal 5 to Rings. Straight shots only reach the facing lane. A shield breaks before damage and a defender absorbs the entire hit. A resting ally can still relay. After 12 rounds, compare remaining Rings.
- **My Decks** offers three immediately playable starter strategies. Drag a card onto a slot to swap. Right-click to inspect. Choose twelve different physical cards or loans. The regular profile has one loan per Clash starter and the sandbox has all 100. Loans never count toward the binder. All 100 identities can play. The 18 Clash starters have individual tuning and the others reuse ability templates. Cosmetics have no effect on combat.
- **My Binder** lets you choose which copy appears in a pocket. Select All copies to see duplicates. The browser embeds Memory Lane's original desk, sleeves, covers, custom order and sticker studio. Native Godot uses its own lighter two-page spread, covers and draggable sticker.
- **Leave feedback** stores Felix's notes locally. Exporting writes a JSON file for voluntary sharing. Nothing is sent.

## Rewards and data

An explicit [Prototype telemetry](../../docs/PROTOTYPE_TELEMETRY.md) JSON import can contain one report, an array or an object with a `runs` array. A completed finite Challenge win with seven Zones and 21 cleared Acts earns a deterministic pack. Only known IDs from `outcome: "picked"` with a confirmed `pick` qualify. This includes replacements and excludes offers. Reports without sufficient evidence stay memories. Older reports and missing contribution data cannot reconstruct unrecorded actions. Missing timestamps fall back to score in the local claim key, so identical old replays can collide. Deduplication is per profile. No authentication or online economy is involved.

Endless is a simulation. In native Natural mode, lift a sealed pack and continue or simulate a loss. In HTML, choose Endless run. The same secured pack upgrades through the following floors. The simulated runner, score and draft histories are fictional.

| Zones | Five-card minimum |
| --- | --- |
| 7 | One Holographic or better |
| 10 | Two Holographic or better |
| 14 | Three Holographic or better |
| 20 | One Full Art plus three other holograms or better |
| 30 | One Rainbow Foil, one separate Full Art and three other holograms or better |

A sealed pack contains five fixed prints. A reveal persists before its animation. Unrevealed cards stay out of the collection view. Both versions use one profile snapshot at a time. Export regularly, particularly before clearing browser data or moving a local HTML file. There is no gameplay limit on packs. Browser storage quotas and free space still apply.

## Implementation and checks

The HTML page loads the existing Buddy Cards V1 catalogue and kit, Memory Lane components and Buddy Clash starter records and seeded random stream. The print adapter preserves the 630 × 880 master and separates layout, face family, surface and game values. Native Godot reads `godot/catalog.json` from `native-catalog.mjs`. Run the latter with `--write` after changing the JS catalogue or table definitions. The native renderer uses the project's original portraits, Runners interface images and short sound effects. Pilot portraits may only exist locally. Missing images receive a placeholder in development. Packaging requires the full art set.

Run from this directory in PowerShell with Node 22+ and Godot 4.7.2.

```powershell
node native-catalog.mjs
node rewards-check.mjs
node study.mjs
$engine = 'C:\Program Files\Godot\Godot.exe'
& $engine --headless --path godot --script res://rewards_check.gd
& $engine --headless --path godot --script res://bank_check.gd
& $engine --headless --path godot --script res://bank_check.gd -- --bank-ui
.\check-native.ps1
.\check-native.ps1 -Visual
.\package.ps1
```

The visual check uses the secondary display and writes captures to the ignored `review` folder. The packaging script accepts `-WindowsTemplate` or reuses the locally archived matching Godot runtime. Output is `test-results/pocket-arcade/Felix - Pocket Arcade.zip` at the repository root. The ZIP includes no player data, production scenes or test harnesses.

The 360-game native sample averaged 16.13 individual turns. The opener earned 49.9% of result points and 67.3% of shots used banks. One game drew, 40 reached turn 24 and all finished. Fort Knox earned 56.3%, Hot Lap 48.5% and Double Loop 45.2%. Random play earned 6.9% in its 72 games against heuristic rivals. Draws count half. The browser's independent seeded sample averaged 15.78 turns with 53.8% opener share. Bot results do not measure human play time or fun. Check hand readability, whether a bank feels predictable and how reveal pacing holds up after repeated packs. Desktop pointer and keyboard are the primary controls. Physical gamepads and touch devices have not been verified.
