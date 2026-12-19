# Sonic Spinball Runners

Sonic momentum, pinball physics and a configurable roguelite run, built with Godot 4 and GDScript for Windows. An invisible 2D ball owns collisions. The 3D characters, scenery and effects handle presentation.

## Current state

- **Implemented.** Prototype is the main game. Choose Challenge or Practice, an Act and Zone pool, and a course length of 1–7 Zones with three distinct Acts per Zone. A seed reproduces the course. Reach the score target, touch the Goal Ring, then draft a Buddy between Acts. Challenge limits Balls and Practice allows unlimited retries. Soft retries preserve earned score and Act objectives.
- **Zones and appearances.** The registry contains **17 Zones and 149 saved atmosphere appearances**, including each Zone's Default. Green Hill, Casino Night, Ice Cap, Rooftop Run and Aquarium Park form the default rotation. Egg Fleet, Emerald Coast, Space Colony ARK, Stardust Speedway, Meridian Garden, Prism Foundry, Amber Archive, Tapestry Heights, Cryptic Castle, Chaos Island, Crazy Gadget and Crisis City are opt-in. Saved appearances include manually selectable drafts with random rotation disabled. [Environment integration and catalog audit](docs/environment-integration-20261201/README.md)
- **Characters and progression.** Ten playable runners share three Types that own movement, Special and meter tuning. **Speed** gives Sonic, Shadow and Amy Target Boost. **Fly** gives Tails, Rouge, Cream and Sage Flight. **Power** gives Knuckles, Big and Blaze Table Smash. The seven configurable Team passives are Sonic, Dark, Rose, Chaotix, Eggman, Sol/Future and Ancients. Chaotix and Ancients have no playable members yet. Team percentages remain provisional. Prototype drafts from the eleven existing Sonic Runners Adventure Buddies.
- **Telemetry.** Prototype archives **v6** run data locally with separate Team and Buddy contributions, including Team charge and combo-window attribution. Results offer **Copy run data**, **Open telemetry folder** and optional **Run feel** notes.
- **Experiments and review.** Editor Play can open the [Loop Workshop](docs/LOOP_WORKSHOP.md) and other experimental Acts. Atmosphere Lab previews unsaved lighting, and Endless serves as a separate streaming and graphics stress test. Opt-in Zone content and manually selected atmosphere drafts can be reviewed through Prototype.
- **Planned.** The Buddy overhaul is at the research stage. The candidate catalog contains proposals for effects, rarity and artwork review for a future sprint.

## Two workflows

- **Gameplay:** Act Geometry Editor → Play Act → Bake Prototype → Play Prototype.
- **Graphics and performance:** theme/graphics work → Bake Endless → Play Endless.

### Play and author

**Play Prototype.cmd** opens the main game. **Play Act.cmd** without arguments and Godot F5 open the same Prototype menu. The source launcher prepares missing default bakes as needed. If run setup reports stale data, run **Bake Prototype.cmd** and select **Recheck Act data**.

**Act Geometry Editor.cmd** edits terrain, gameplay objects, decor, Ring trails, Spawn, Goal and connectors. **Verify** checks the shared runtime geometry rules. Use playtesting to check reachability. The editor's **Play** button opens the saved Act in a separate Prototype test that defaults to Practice with a 1,000-point target. It builds the Act and theme from source and keeps records and preferences separate from normal runs. Save edits, then pause and choose **Restart run** to reload. From PowerShell, `& ".\Play Act.cmd" -ActPath "data/acts/Experiments/Lockbox.tres"` opens a saved Act directly.

**Watch Bro** in the Act Geometry Editor lets an AI play the saved Act using the regular controls. **Playtest Bro.cmd** opens an Act picker. It can also test a whole folder and write a report for each run. See [Playtest Bro](docs/PLAYTEST_BRO.md).

### Authored Act inventory

Run setup discovers the **nine production Acts** in [data/acts/Authored](data/acts/Authored). Entries below use source filenames. **Bake Prototype.cmd** builds their recipes for the five default Zones. For an opt-in Zone, use the same [Act baker](scenes/act_baker.tscn) with `-- --prototype --theme=<zone_id>` to prepare that Zone's recipes for the production pool.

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

**Bake Endless.cmd** prepares the separate seven-Act stress pool in `data/endless` across the five default Zones (35 Act/Zone recipes). **Play Endless.cmd** streams three shuffled Acts per Zone with unlimited checkpoint retries and no score gates. The pool retains Second Simple and Third Complex for streaming diagnostics. [Endless](docs/ENDLESS_MODE.md)

**Atmosphere Lab.cmd** and **Lighting Lab.cmd** open the same current lighting/atmosphere editor. Its **Play Prototype** button tests the loaded Act with the current theme and lighting, including unsaved drafts, without publishing variants. See [Atmosphere Lab](docs/LIGHTING_LAB.md).

**Authored Act Playtest.cmd** opens the diagnostic 2D/3D player. **Play Green Hill.cmd**, **Play Crisis City.cmd**, **Shadow Review.cmd** and the other Labs are specialist review launchers.

### Rendering on Windows

The project defaults to **Forward+ / Vulkan**. For a smaller PC, use **Play Prototype.cmd → Customize → Graphics profile → Low power · 75%**. To select OpenGL Compatibility and Low power from PowerShell, run `& ".\Play Prototype.cmd" -Renderer compatibility -GraphicsProfile low`. The same switches apply to **Play Act.cmd** and **Play Endless.cmd**. Compatibility has a dedicated lighting and color response for comparable court readability. Native lighting and post-processing can still differ by renderer. [Backend comparison and measurements](docs/backend-lighting-20261201/README.md)

## Controls

| Action | Prototype keyboard | Controller |
| --- | --- | --- |
| Flippers | Q / E | LB / RB |
| Steer | Arrow keys | Left stick |
| Launch | X | X |
| Special | Space | A |
| Retry | R | Back / View |
| Pause / resume | Enter or Escape | Menu / Start |
| Camera preset | C / Shift+C to cycle, or choose by name in Pause | Pause → Camera |
| Fullscreen | F11 | — |

Editor Act tests use the Prototype controls above, including **X** to launch and **Enter / Escape** to pause. Endless retains **Enter** to launch, **Escape** to pause, **T** for its camera tour, **N** for a diagnostic boundary jump and **F3** for streaming statistics. **F4 / Shift+F4** control post-processing.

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
| Rendering | [Production appearance workflow](docs/PRODUCTION_APPEARANCE.md), [current Zone and appearance audit](docs/environment-integration-20261201/README.md) and [Compatibility correction](docs/backend-lighting-20261201/README.md). Judge production visuals in Prototype. Older captures describe their recorded snapshots. |
| Characters | [Implemented Types and Teams](docs/CHARACTER_TYPES_AND_TEAMS.md) and [Special actions](docs/TYPE_ACTIONS.md). |
| Buddies | [Live catalog](scripts/prototype/buddy_catalog.gd) and [draft/runtime logic](scripts/prototype/buddies.gd). [Overhaul research](docs/BUDDY_CATALOG.md) and [candidate inventory](docs/buddy_candidates.json) describe future options. |
| Performance | [Graphics profiles](docs/DEVICE_SHADOW_QUALITY.md#graphics-profiles), [Endless stress test](docs/ENDLESS_MODE.md) and [profiling notes](docs/PERFORMANCE.md). |
