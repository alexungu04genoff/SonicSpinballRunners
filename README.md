# Sonic Spinball Runners

Sonic momentum, pinball physics and a configurable roguelite run, built with Godot 4 / GDScript for Windows. An invisible 2D ball owns collisions; collisionless 3D scenery, characters and effects follow it.

Green Hill represents Sonic 1, Casino Night represents Sonic 2, Ice Cap represents Sonic 3, Rooftop Run represents Unleashed and Aquarium Park represents Colors. Try the [Loop Workshop](docs/LOOP_WORKSHOP.md) for terrain ramps and upright, scoreable Loops.

## Two workflows

- **Gameplay:** Act Geometry Editor → Play Act → Bake Prototype → Play Prototype.
- **Graphics and performance:** theme/graphics work → Bake Endless → Play Endless.

On a smaller PC, open **Play Prototype.cmd → Settings → Options → Graphics profile → Low power · 75%**. To try it for one session from PowerShell, run `& ".\Play Prototype.cmd" -GraphicsProfile low`. For an older graphics driver, add `-Renderer compatibility`. The same switches work with **Play Act.cmd** and **Play Endless.cmd**. Under **Settings → Options**, you can also adjust 3D render scale, anti-aliasing, shadow resolution and shadow cascades individually. [Graphics profiles and benchmark](docs/DEVICE_SHADOW_QUALITY.md#graphics-profiles)

**Play Prototype.cmd** opens the main game: choose from ten playable characters, Challenge or Practice, 1–7 Zones, and the Act/theme pools. Each Zone has three distinct authored Acts. A seed reproduces the course. Reach each score target, touch its Goal Ring, choose an SRA Buddy and continue. Challenge has finite Balls; Practice has unlimited retries. Soft retries preserve Act objectives and earned score. Results automatically archive telemetry v2 and optional Run feel notes locally, with Copy run data and Open telemetry folder controls. See [Prototype](docs/PLAYABLE_PROTOTYPE.md).

**Act Geometry Editor.cmd** authors terrain, gameplay objects, decor, ring trails, Spawn, Goal and connectors with undo/redo. Save, load and Verify share the runtime geometry rules; Verify does not guarantee reachability. The editor's **Play** button opens that saved Act in **Prototype**, defaulting to single-Act Practice: earn 1,000 points, then touch the Goal Ring to finish. Save edits, then pause and **Restart run** to reload. This authoring preview builds the selected Act and theme without production bakes. Its records and preferences do not overwrite normal runs. **Play Act.cmd** and Godot F5 open the normal Prototype menu; `Play Act.cmd -ActPath "data/acts/Experiments/Lockbox.tres"` directly tests a saved Act.

**Watch Bro** in the Act Geometry Editor lets an AI play the saved Act using the regular controls. **Playtest Bro.cmd** opens an Act picker. It can also test a whole folder and write a report for each run. See [Playtest Bro](docs/PLAYTEST_BRO.md).

**Bake Prototype.cmd** prepares the production Acts for the selected themes. Run setup discovers the committed `.tres` files in `data/acts/Authored`.

- [Clover Scoop](data/acts/Authored/Clover%20Scoop.tres) — Easy. Shoot the yellow spring to ride the loop into the Goal Ring.
- DropTarget-SW-SP-DT
- First Try Smooth Decor
- GateDash
- RampMania
- Reverse C Spring
- Secret Entry
- SpringUp
- [Sunbell Cove](data/acts/Authored/Sunbell%20Cove.tres) — Easy. Plunge from the right, follow the rings up the cove and shoot the Goal Ring at the top. The left shooter gives a returning Ball another launch.

**Bake Endless.cmd** prepares the separate seven-Act stress pool in `data/endless` across all five themes (35 variants). **Play Endless.cmd** streams three shuffled Acts per Zone with no score gates and unlimited checkpoint retries. It keeps the historical Second Simple and Third Complex snapshots as useful streaming fixtures. Its tour, warm-up, caches and profiler support graphics work. See [Endless](docs/ENDLESS_MODE.md).

Two specialist launchers remain deliberately: **Authored Act Playtest.cmd** exposes the diagnostic 2D/3D player used by editor tests; **Play Green Hill.cmd** is retained for ongoing local art-review work. Use the six workflow launchers above for ordinary development.

**Atmosphere Lab.cmd** and **Lighting Lab.cmd** open the same current lighting/atmosphere editor. Its **Play Prototype** button tests the loaded Act with the current theme and lighting, including unsaved drafts, without publishing variants. See [Atmosphere Lab](docs/LIGHTING_LAB.md).

## Controls

Open **Controls** in Run Setup or Pause to choose Classic or Split keyboard. Select an action and press a key to customize it. A conflict names the action using that key. Press Esc to cancel. The table shows Classic defaults.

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

Prototype and its Act tests remember keyboard changes. Endless uses the default bindings. In the Endless graphics tour, **T** toggles the tour, **N** jumps to the next ready Act and **F3** shows streaming statistics. **F4 / Shift+F4** control post-processing.

## Shared systems

Characters, Adventure Buddies and temporary abilities use shared physics profiles and centralized modifiers. The old Ice/Spring/Magnet/Practice Chao Lab is retired; the eleven current SRA Buddies and their portraits remain. The procedural alpha, generated Free Play, Score Attack and old score-gated Green Hill progression are also retired. Historical documentation records those experiments.

Eight production themes share authored geometry: Green Hill, Chemical Plant, Rooftop Run, Casino Night, Sky Sanctuary, Ice Cap, Lava Reef and Aquarium Park. Ball forms, motion trails, Specials, cameras and theme switching require no imported character model. Art changes never own collision.

## Build and checks

The ten playable characters, three Badniks and seven wildlife species load their models from [assets/models](assets/models). A fresh checkout and the Windows package include their animations and textures. The [model sources and refresh instructions](experiments/visual_lab/ASSETS.md) describe the art workflow.

Use Godot **4.7.2**. Windows launchers, the Godot project and new exports default to Forward+ / Vulkan. Keep authored sources and current art in Git; `.bake` sidecars and `test-results/` are ignored. Re-bake after source, art or pipeline changes. Normal streaming validates existing bakes instead of silently rebuilding them during play.

`tools/export_prototype.ps1 -WindowsTemplate <matching-local-Windows-release-template>` snapshots the source, imports and bakes it, verifies the packaged resources, and creates a Windows ZIP under `test-results/prototype-build/`. Extract the ZIP and open **Sonic Spinball Runners.exe**. **Play Compatibility.cmd** starts the same game with OpenGL and Low power. Keep the executable and its companion PCK together.

Run focused checks with `godot --headless --path . --script res://tests/<test>.gd` after importing the project. Useful checks include profiles/physics, `scorecraft_regression`, `buddy_scoring_regression`, `enemy_regression`, `authored_main_game_regression`, `geometry_bake_regression`, `prototype_plan_regression`, `prototype_setup_regression`, `prototype_archive_regression` and `endless_regression`. Rendered `endless_scene_smoke.gd -- --require-bakes` and `endless_stream_profile.gd` exercise actual graphics and transitions; use the default Forward+ / Vulkan without `--headless`.

[Shared project brain](docs/PROJECT_BRAIN.md) · [Living design](docs/GAME_DESIGN.md) · [Act editor](docs/ACT_GEOMETRY_EDITOR.md) · [Authored runtime](docs/PLAYFIELD_SOURCES.md) · [Scoring](docs/ACT_SCORING.md)

Production appearance is authoritative in Prototype. Use [the canonical eight-theme capture and graphical-path audit](docs/PRODUCTION_APPEARANCE.md) when reviewing the current game; Lab previews and historical texture sheets are source studies.
