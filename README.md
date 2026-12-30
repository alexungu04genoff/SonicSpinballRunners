# Sonic Spinball Runners

Sonic momentum, pinball physics and a configurable roguelite run, built with Godot 4 and GDScript for Windows. An invisible 2D ball owns collisions. The 3D characters, scenery and effects handle presentation.

## Current state

See the [content inventory](docs/CONTENT_INVENTORY.md) for active Zones, Act pools, editor examples and names that survive in older saves.

- **Play the current game** by opening `Play Prototype.cmd` in the shared `main` checkout. Godot F5 opens the same [Run Setup menu](docs/runners-ui/README.md). Choose Challenge or Practice, then select 1–7 Zones or Endless. Each Zone has three Acts. The player rotation includes 30 numbered boards.
- **Themes and variants** are in Settings. The game, Act editor and Atmosphere Lab share [16 active Zones](scripts/themes/theme_roster.gd) and [96 authored appearances](data/atmospheres). Each Zone has one Default and five named alternatives. The selected look lasts all three Acts.
- **Characters and progression** include [21 runners across seven Teams](docs/CHARACTER_TYPES_AND_TEAMS.md). The three Types share their icons between Run Setup and the Special meter. Reach the target and enter the Goal Ring to draft from [52 standard Buddies](scripts/prototype/buddy_catalog.gd) between Acts. Cleared Acts deposit physical Rings into the run's Ring Bank for rerolls. The separate [Buddy Pilot](docs/BUDDY_PILOT.md) tests 100 Buddies.
- **Telemetry.** Prototype archives **v6** run data locally with separate Team and Buddy contributions, including Team charge and combo-window attribution. Results offer **Copy run data**, **Open telemetry folder** and optional **Run feel** notes.
- **Experiments and review.** Editor Play can open the [Loop Workshop](docs/LOOP_WORKSHOP.md) and other experimental Acts. Atmosphere Lab previews unsaved lighting in Prototype. **Play Endless.cmd** runs the separate streaming and graphics stress test.

The [Zone roster](scripts/themes/theme_roster.gd) defines the available environments. Its `IDS` list covers the whole game and `DEFAULT_IDS` selects the five used by the standard graphics test. Sky Sanctuary, Chemical Plant and Lava Reef are retired. Older reports and captures document the builds they reviewed.

## Two workflows

- **Gameplay:** Act Geometry Editor → Play Act → Bake Prototype → Play Prototype.
- **Graphics and performance:** theme/graphics work → Bake Endless → Play Endless.

### Play and author

On a smaller PC, open **Play Prototype.cmd → Settings → Options → Graphics profile → Low power · 75%**. To try it for one session from PowerShell, run `& ".\Play Prototype.cmd" -GraphicsProfile low`. For an older graphics driver, add `-Renderer compatibility`. The same switches work with **Play Act.cmd** and **Play Endless.cmd**. Under **Settings → Options**, you can also adjust 3D render scale, anti-aliasing, shadow resolution and shadow cascades individually. [Graphics profiles and benchmark](docs/DEVICE_SHADOW_QUALITY.md#graphics-profiles)

For scored Endless with Buddy drafts, open **[Play Main Game.cmd](Play%20Main%20Game.cmd)**, select **Endless** in Run Setup and press **Play**. The launcher calls **Play Prototype.cmd**. **Play Act.cmd** without arguments and Godot F5 open the same menu. The source launcher prepares missing bakes as needed. If Run Setup reports missing data, run **Bake Prototype.cmd** and select **Recheck Act data**.

**Act Geometry Editor.cmd** edits terrain, gameplay objects, decor, Ring trails, Spawn, Goal and connectors. **Verify** checks the shared runtime geometry rules. Use playtesting to check reachability. The editor's **Play** button opens the saved Act in a separate Prototype test that defaults to Practice with a 1,000-point target. It builds the Act and theme from source and keeps records and preferences separate from normal runs. Save edits, then pause and choose **Restart run** to reload. From PowerShell, `& ".\Play Act.cmd" -ActPath "data/acts/Experiments/Lockbox.tres"` opens a saved Act directly.

**Watch Bro** in the Act Geometry Editor lets an AI play the saved Act using the regular controls. **Playtest Bro.cmd** opens an Act picker. It can also test a whole folder and write a report for each run. See [Playtest Bro](docs/PLAYTEST_BRO.md).

### Authored Act inventory

Standard Prototype [discovers](scripts/prototype/run_plan.gd) all **39 Acts** in [data/acts/Authored](data/acts/Authored). **Bake Prototype.cmd** prepares all 39 across 16 Zones for 624 Act/Zone combinations. Changing a lighting variant reuses the same bake.

**Play Endless Rotation.cmd** uses [Board 1 through Board 30](scripts/endless/endless_plan.gd) in the scored player profile. The nine additional Acts available in standard Prototype are listed below.

- [Clover Scoop](data/acts/Authored/Clover%20Scoop.tres) — Easy. Shoot the yellow spring for the 1,000-point Loop and finish at the Goal Ring on the high right bank.
- [DropTarget-SW-SP-DT](data/acts/Authored/DropTarget-SW-SP-DT.tres)
- [First Try Smooth Decor](data/acts/Authored/First%20Try%20Smooth%20Decor.tres)
- [GateDash](data/acts/Authored/GateDash.tres)
- [RampMania](data/acts/Authored/RampMania.tres)
- [Reverse C Spring](data/acts/Authored/Reverse%20C%20Spring.tres)
- [Secret Entry](data/acts/Authored/Secret%20Entry.tres)
- [SpringUp](data/acts/Authored/SpringUp.tres)
- [Sunbell Cove](data/acts/Authored/Sunbell%20Cove.tres) — Easy. Plunge from the right, follow the rings up the cove and shoot the Goal Ring at the top. The left shooter gives a returning Ball another launch.

### Graphics and diagnostics

**[Animation Viewer.cmd](Animation%20Viewer.cmd)** opens the [gameplay animation viewer](experiments/animation_viewer/README.md) in fullscreen. Compare all 21 runners on the same action, inspect every action for one character, or double-click a model to isolate it. Drag to orbit and scroll to zoom all cameras together. Hold Shift to change just one. **Game size** restores the selected Prototype camera at 1:1.

**Bake Endless.cmd** prepares the separate seven-Act stress pool in `data/endless` across the five default Zones (35 Act/Zone recipes). **Play Endless.cmd** streams three shuffled Acts per Zone with unlimited checkpoint retries and no score gates. The pool retains Second Simple and Third Complex for streaming diagnostics. [Endless](docs/ENDLESS_MODE.md)

**Atmosphere Lab.cmd** and **Lighting Lab.cmd** open the same current lighting/atmosphere editor. Its **Play Prototype** button tests the loaded Act with the current theme and lighting, including unsaved drafts, without publishing variants. See [Atmosphere Lab](docs/LIGHTING_LAB.md).

**Authored Act Playtest.cmd** opens the diagnostic 2D/3D player. **Play Green Hill.cmd**, **Play Crisis City.cmd**, **Shadow Review.cmd** and the other Labs are specialist review launchers.

### Rendering on Windows

The project defaults to **Forward+ / Vulkan**. To select OpenGL Compatibility and Low power from PowerShell, run `& ".\Play Prototype.cmd" -Renderer compatibility -GraphicsProfile low`. The same switches apply to **Play Act.cmd** and **Play Endless.cmd**. Compatibility has a dedicated lighting and color response for comparable court readability. Native lighting and post-processing can still differ by renderer. [Backend comparison and measurements](docs/backend-lighting-20261201/README.md)

## Controls

Open **Controls** in Run Setup or Pause to choose Classic or Split keyboard. Select an action and press a key to customize it. A conflict names the action using that key. Press Esc to cancel. The table shows Classic defaults.

Use the **Xbox** column to assign a button, trigger, or stick direction to each action. Choose **Unassigned** to free an input for another action. **Xbox scheme** restores Classic or switches the flippers to LT and RT. Gameplay bindings are separate from menu navigation.

| Action | Keyboard | Controller |
| --- | --- | --- |
| Left / right flipper | Z / C | LB / RB |
| Steer | Arrow keys | Left stick |
| Launch | X | X |
| Special | Space | A |
| Retry | R | Back / View |
| Pause / resume | Enter or Escape | Menu / Start |
| Camera preset | V / Shift+V to cycle, or choose by name in Pause | Pause → Camera |
| Fullscreen | F11 | — |

Prototype and its Act tests remember keyboard and Xbox changes. Endless uses the default bindings. In the Endless graphics tour, **T** toggles the tour, **N** jumps to the next ready Act and **F3** shows streaming statistics. **F4 / Shift+F4** control post-processing.

## Build and checks

The [21 playable characters](docs/CHARACTER_TYPES_AND_TEAMS.md) form seven teams. Each team has one Speed, one Fly and one Power runner. Character, Badnik and wildlife rigs live under [assets/models](assets/models). Chaos 0 uses procedural water geometry. A fresh checkout and the Windows package include the required animations, textures and shaders. The [model sources and refresh instructions](experiments/visual_lab/ASSETS.md) describe the art workflow.

Use Godot **4.7.2**. Windows launchers, the Godot project and new exports default to Forward+ / Vulkan. Keep authored sources and current art in Git; `.bake` sidecars and `test-results/` are ignored. Re-bake after source, art or pipeline changes. Normal streaming validates existing bakes instead of silently rebuilding them during play.

`tools/export_prototype.ps1 -WindowsTemplate <matching-local-Windows-release-template>` snapshots the source, imports and bakes it, verifies the packaged resources, and creates a Windows ZIP under `test-results/prototype-build/`. Extract the ZIP and open **Sonic Spinball Runners.exe**. **Play Compatibility.cmd** starts the same game with OpenGL and Low power. Keep the executable and its companion PCK together.

Run focused checks with `godot --headless --path . --script res://tests/<test>.gd` after importing the project. Relevant entry points include `scorecraft_regression`, `buddy_scoring_regression`, `character_team_regression`, `geometry_bake_regression` and `atmosphere_variants_regression`. Use `-- --no-bakes` with `character_team_runtime_regression.gd` for its generated three-Act fixtures. Disk-only tests need current bakes. See the rendering and performance references below for graphical checks.

## Documentation index

| Area | Start here |
| --- | --- |
| Project context | [Shared project brain](docs/PROJECT_BRAIN.md) for decisions and development history. [Living game design](docs/GAME_DESIGN.md) for confirmed direction and open questions. |
| Gameplay | [Prototype workflow](docs/PLAYABLE_PROTOTYPE.md), [Act scoring](docs/ACT_SCORING.md) and [telemetry v6 schema](docs/PROTOTYPE_TELEMETRY.md). |
| Authoring | [Act Geometry Editor](docs/ACT_GEOMETRY_EDITOR.md), [playfield sources and runtime](docs/PLAYFIELD_SOURCES.md) and [atmosphere authoring](docs/ATMOSPHERE_AUTHORING.md). |
| Rendering | [Production appearance workflow](docs/PRODUCTION_APPEARANCE.md), [active Zone roster](scripts/themes/theme_roster.gd) and [Compatibility correction](docs/backend-lighting-20261201/README.md). Judge production visuals in Prototype. The [December 1 integration report](docs/environment-integration-20261201/README.md) documents a previous roster. |
| Characters | [Implemented Types and Teams](docs/CHARACTER_TYPES_AND_TEAMS.md) and [Special actions](docs/TYPE_ACTIONS.md). |
| Buddies | [Live catalog](scripts/prototype/buddy_catalog.gd), [draft rules](docs/ADVENTURE_BUDDIES_AND_BUZZ.md) and [runtime logic](scripts/prototype/buddies.gd). The [earlier research](docs/BUDDY_CATALOG.md) and [candidate inventory](docs/buddy_candidates.json) record the roster's development. |
| Performance | [Graphics profiles](docs/DEVICE_SHADOW_QUALITY.md#graphics-profiles), [Endless stress test](docs/ENDLESS_MODE.md) and [profiling notes](docs/PERFORMANCE.md). |
