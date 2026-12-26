# Pocket Arcade

## Bumper Shot for Windows

Run **Bumper Shot.exe** on a Windows x64 PC. The single file includes the Godot runtime, 100 portraits, 16 live boards and the card game. It runs offline and saves under its own Bumper Shot user directory. The first visit to a zone can take a little longer while the graphics driver prepares shaders. A loading screen covers the board until the CRT has rendered.

The game is silent. Follow the ball along the aim line. A gold pulse marks a bank off a teammate. A blue shield means the hit was blocked. A defeated Buddy slides out of its lane, and a direct hit scatters one gold Ring for each Ring lost.

**Start tutorial** suggests a route through all 12 abilities in eight rounds. Gold marks the next card, lane, target or **End turn**. Any legal move works. If you choose a different move, the tips adapt to the board and the usual 12-round limit applies. Emerl plays automatically. **Keywords** in the top bar pauses his turn. **Save & exit** remembers both players’ moves.

Win once to unlock ten premade decks, custom deck building, normal matches and ten prize packs. After a loss or draw, **Retry** starts a fresh lesson. Replays are optional and never award a second set of prizes. **Coach** toggles guidance during regular matches.

The first ten packs give two of each level. Levels 1–3 guarantee at least one, two or three holographic cards or better. Level 4 adds Full Art and level 5 adds Rainbow. Packs stay unlimited after the ten prizes. **Build my deck** uses 12 collected copies. **Unlock all cards** fills missing identities with standard prints and preserves existing pulls. See the [quick guide](Playtest.txt).

Emerl is the sole practice rival in the tutorial and regular matches. His existing portrait comes from the project’s guest artwork. The workshop’s Casual, Aggressive, Defensive and Trickster options are play styles for the same opponent. Saved style selections remain compatible.

For the character reference, [Sega’s Sonic Battle page](https://sonic.sega.jp/SonicChannel/gametitle/SonicBattle.html) describes Emerl learning other fighters’ techniques. Gemerl is a different robot: [Sega’s Sonic Advance 3 page](https://sonic.sega.jp/advance3/) identifies him as Eggman’s creation based on Emerl’s data. Bumper Shot uses Emerl’s identity; it does not simulate skill capture or claim these card-game play styles are canonical.

## Local workshop

Double-click **[Play Pocket Arcade.cmd](Play%20Pocket%20Arcade.cmd)** in this checkout to open the Godot workshop on the second display when present. Its guest sandbox, short practice exercise, binder and controls remain separate from the standalone game. Choose **More** and **Exit sandbox** for a personal collection.

[Open the HTML prototype](index.html) directly in a modern browser for the original workshop renderers. It uses sibling folders in the checkout. The HTML and native builds have separate versioned JSON backups. They share the catalogue, pack rules and Bumper Shot design. They do not share saves. This experiment never loads a pinball save or scans a telemetry directory.

## Skyline Cruiser

Bumper Shot runs a live 3D board behind the cards. The first tutorial opens at Sunset Hill. Each new match or rematch chooses a different zone from the previous one and one of its authored atmospheres. The scene stays through every turn. The opening roster determines whether Big goes fishing, including Froggy in the lesson. For a fixed view, choose **More → Options & saves → Motion → Reduced** before starting a match.

The checkout launcher bakes the 16 zones on first use. Run `./bake-skyline.ps1` after changing the Act, themes, lighting or cruiser code. The workshop loads `Skyline.pck` locally. The Windows export embeds the same scenery directly using the bake manifest.

The bake captures the approved Demo Skyline scenery through the existing visual builder. It saves one scene per zone with its six lighting recipes, instance transforms and animation markers. The card project streams the selected scene into a private viewport. The camera, rings, wildlife and weather animate there. The 480p CRT pass stays under the UI, and thunder and lightning are disabled during matches. No pinball simulation runs.

### Standalone preview

Double-click **[Watch Skyline.cmd](Watch%20Skyline.cmd)** in the checkout to preview the Green Hill board with the selected guest sandbox deck. Press **F8** in Pocket Arcade to use the current profile's selected deck instead. This separate preview window leaves the match and collection unchanged. The standalone preview controls are available only in the checkout.

The camera crosses Demo Skyline and returns in 2 minutes and 30 seconds. On the first pass, it moves in for ten seconds at the fishing ledge. A deck containing Froggy brings Big to the ledge. Otherwise a local prop takes his place and the camera looks up toward the sunset.

**J** jumps to the approach. **F** toggles the two views for this preview only. **Space** pauses camera travel, **← / →** seek five seconds, **Home** restarts the loop and **Esc** closes the preview.

Use **Page Up / Page Down** to change zones and **1–6** to switch between that zone's authored atmospheres. The window title shows the current selection. Pause before switching to compare the same angle. Changing zones loads the new models once and keeps the camera time, pause state and Froggy selection. Changing the lighting reuses the loaded board.

The cruiser stages distant scenery from each zone's existing assets and lights a private copy of the selected atmosphere. It never writes to the Atmosphere Lab, Act data, Prototype or Endless bakes. Green Hill opens at Sunset Hill and Rooftop Run opens at Copper Quarter. The remaining zones open at their authored default.

## Workshop practice match

Choose **Play Bumper Shot** on the native Home screen. Your first game opens a playable Tutorial Act. Choose **Skip tutorial** to jump into a match. To return to the lesson, open **How to play** on Home and choose **Play tutorial** or **Replay tutorial**. The lesson stays out of match statistics.

1. Drag Orbot from your hand to the bottom left. Fire Froggy from the bottom right into the top right for 2 Rings.
2. Choose **End turn**. Your rival blocks the left lane.
3. Place Cheese in the bottom middle. Aim Orbot at the top middle. The Ball bounces off Cheese past the blocker. Orbot's 2 attack, the Bumper bonus, Bounce Boost and Bounce Assist add up to 5 Rings and the win.

Choose **Match setup** to try another starter or change Emerl’s play style. In a regular match, each side starts with 12 Rings. Drag a lit card to a **+** in your row, or click the card and then the **+**. Pick a READY Buddy and aim at **crossed swords** for a clear shot at Rings. Hover over a target to preview the shot before firing.

The blue crystal shows energy cost, the spin symbol shows attack and the red heart shows health. Most Buddies fire starting next turn. A resting neighbor can still help a bounce. A defender takes the entire shot and a shield stops one hit. At the end of round 12, more Rings wins and equal totals draw.

Hover over a card in your hand or on the table to see its finish and stats. In Godot, starter decks show your binder display copy when available, then a collected foil, then the loan. Custom decks use the exact prints you chose. Reduced motion keeps the foil still.

Open **Keywords** during the lesson, in a match or on an inspected card. **At the table** explains the basic terms, including a Bumper shot. **Buddy abilities** explains each special effect. Close the guide to continue aiming.

Use **1–9** for your hand, **A / S / D** for your lanes, **Q / W / E** for targets and **Space** to pass. Press **I** to inspect a Buddy.

## Shiny cardboard

Choose **Open a Pack** in the native sandbox or **Open Test Pack** in HTML. Click the foil or drag across the seal. Use **1–5** to flip or inspect, **Space** to advance, **S** to reveal all and **N** for another. Right-click a revealed native pull to favorite that instance. **Resume pack** returns to an unfinished opening.

Move the pointer across an inspected native card to see brushed Metallic, faceted Holographic, Rainbow Foil bands or the engraved gold eclipse on a Secret. Full Art is a separate layout. The reflective rim and field leave the supplied portrait intact. Use **More** and **Options & saves** for reduced motion.

Each Buddy has a setting, motif, palette and default edition in [artwork.js](artwork.js). Godot draws the same scene in packs, the binder, inspection and matches. Existing copies keep their saved edition ink, layout and surface. For example, Merlina always gets a moonlit castle, even on a Standard copy with the old Star Circuit edition. The HTML workshop keeps its five original frame designs and uses the same default editions.

Mint, blue, violet and gold frames carry one to four diamonds. Epic and Legendary prints have embellished corners, a halo and their own reveal spotlight even on Standard copies. Legendary titles use a gold plate. Full Art enlarges the illustration, and reflective finishes light the field and rim independently. Card backs hide these cues until the reveal. Reduced motion keeps the artwork still.

- **My cards** opens the native binder. Choose **All copies** to compare duplicates and pick a display copy. Standard and Pilot progress count distinct identities. Each print has its own serial, favorite, history and deck membership. The native binder has six cover colors and a draggable sticker. The HTML **My Binder** embeds Memory Lane's original desk, sleeves, covers, custom order and sticker studio.
- **More** includes **Pack history**, **Best pulls**, **Build a deck** and **Leave feedback**. Notes stay local. **Export notes** creates a JSON file for voluntary sharing.
- **Build a deck** or **My Decks** in HTML offers three starters. Drag a card onto a slot to swap. Right-click to inspect. Choose twelve distinct physical cards or loans. The personal profile has one loan per Clash starter and the sandbox has all 100. Loans never count toward the binder. The 18 starters have individual tuning and the other 82 use ability templates. Cosmetics never change combat.

## Sandbox shortcuts

Choose **Cheats** in Godot for a one-off **5 Holographics** or **Jackpot Pack**. The jackpot contains four Rainbows and one Secret. Neither shortcut changes your usual odds.

Open **All cheats & pack settings** for the full sandbox, or **Playtest Lab** in HTML. **Natural** samples the standard roster without replacement with 50 / 30 / 16 / 4 rarity weights. Stock five sealed boosters or adjust extra upgrades in **Drop rates**. **Controlled** offers any of the 100 Buddies, rarity filters, duplicate and exceptional packs, independent layouts, surfaces and editions. Explicit overrides take priority. **99 / 100** replaces the sandbox after confirmation and makes a completing pack available. Export a backup first.

In the native settings, **Battle cheats** includes **Bounce off Cheese** for the original demo, **Shield challenge** and **Try ability** for an individual Buddy.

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

The HTML page loads the existing Buddy Cards V1 catalogue and kit, Memory Lane components and Buddy Clash starter records and seeded random stream. The print adapter preserves the 630 × 880 master and separates layout, face family, surface and game values. Run `node native-catalog.mjs --write` after changing the JS catalogue, artwork or table definitions. This refreshes `godot/catalog.json` for both Godot builds. The pack generator still consumes the original edition roll so later upgrades in a seeded pack stay unchanged.

The Godot build shares the current main menu’s self-contained theme, including its RaceHeading and SetupPlay type styles, Segoe UI body text and system font fallbacks. The playtest draws its own backgrounds, icons, frames and foil in Godot and synthesizes short effects locally. The only packaged images are the 100 supplied Buddy portraits. Pilot portraits may only exist locally. Missing images receive a placeholder in development. Packaging requires the full art set.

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

The visual check uses the secondary display and writes captures to the ignored `review` folder. The packaging script accepts `-WindowsTemplate` or reuses the locally archived matching Godot runtime. It rebuilds the scenery unless `-ReuseSkyline` is set and a bake exists. The output is `test-results/pocket-arcade/Bumper Shot/Bumper Shot.exe` at the repository root. The build launches the release template and checks the embedded content from a clean profile. Use `./check-native.ps1 -Visual -Pack "../../test-results/pocket-arcade/Bumper Shot/Bumper Shot.exe"` from this folder to check input, shaders, deck pairings, rewards and persistence against the standalone game.

The 360-game native sample averaged 16.13 individual turns. The opener earned 49.9% of result points and 67.3% of shots used Bumper shots. One game drew, 40 reached turn 24 and all finished. Fort Knox earned 56.3%, Hot Lap 48.5% and Double Loop 45.2%. Random play earned 6.9% in its 72 games against heuristic rivals. Draws count half. The browser's independent seeded sample averaged 15.78 turns with 53.8% opener share. Bot results do not measure human play time or fun. Check hand readability, whether a Bumper shot feels predictable and how reveal pacing holds up after repeated packs. Desktop pointer and keyboard are the primary controls. Physical gamepads and touch devices have not been verified.
