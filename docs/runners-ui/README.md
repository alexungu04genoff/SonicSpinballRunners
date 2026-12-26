# Spinball Runners interface

The [Godot theme](../../assets/ui/runners/runners_theme.tres) supplies flat buttons, input fields, dropdown lists and focus outlines throughout the game and tools. The [screen drawing code](../../scripts/prototype/menu_style.gd) draws the pinball track, loading animation, pause symbol and Type icons. The player interface uses the project logo and character portraits, with no imported button skins.

## Run setup

[View all character portraits and Team bonuses](core-roster.png)

The [21 runners](../CHARACTER_TYPES_AND_TEAMS.md) appear in seven Team columns and three Type rows. Each Team has its own color on the heading, bonus panel and runner card. Hover over a Team name or focus its info icon to see the bonus. The icons beside the roster identify Speed, Flight and Power. Hover over a Type or focus it to see its Special. Click or confirm to pin an explanation. Select the same heading again or press Escape or **B** to close it. Reading an explanation leaves the current runner selected.

Select a face with the pointer or move focus with the arrow keys or D-pad and confirm. A white border tracks focus. Cyan marks the selected runner, game mode and Zone count. Gold marks Play. The selected runner's Type, Special and Team bonus appear under the portrait. On narrow screens the portrait moves above the roster. Playtest builds show only their enabled runners.

Choose **Challenge** or **Practice**, then pick 1–7 Zones or **Endless**. The Act total updates above the numbered buttons. The Act data check uses the space reserved for Play. During a load, the moving ball indicates activity while the text reports progress.

**Settings** fills the game window. In **Themes**, check the themes to include and select a name to edit its variants. The 16 player themes are grouped into Classic, Adventure, Modern and Originals. The editor and Atmosphere Lab use the same list.

The picker starts with **All variants** selected for each available theme. Only saved variants marked as authored appear. The number beside each name is its weight. The selected total is 100 with every variant on. If you select two variants with weights of 40 and 10, their chances become 80% and 20%. Select one to keep it fixed. The game draws once per Zone. Deselecting the last choice restores **Random**, which uses the entries enabled for rotation in the Lab. Changing a theme's checkbox preserves its variant choices.

Three slanted swatches show colors from the playfield, trim and scenery. The symbol beside them indicates dawn, morning, day, sunset, night or an indoor setting. A rising chevron marks dawn and a falling chevron marks sunset.

In **Acts**, hover over a board or move focus to it to see its layout, difficulty and playing notes. The list sorts board numbers in order. Browsing leaves the selection and seeded course order unchanged. Select at least three Acts.

**Options** contains scoring sounds and video settings. **Physics** adjusts the fall limit, gravity, table roll, bumper and flipper boosts, and Loop speed. Turn on **Scale speed with combo** to choose an extra percentage for each tier above ×1. **Pause → Physics** changes the current run too. **Reset physics** restores just these controls.

In **Controls**, select the keyboard or Xbox binding beside an action. Press the new key or controller button, pull a trigger, or move a stick. If another action uses that input, the prompt names it and waits for another choice. Changes save automatically and apply during the current run.

Press **Esc** to cancel either prompt. The controller’s **B** button also cancels a keyboard prompt. For Xbox bindings, hold **B** to cancel or hold **X** to clear the binding. Tapping either button assigns it. **Delete** also clears an Xbox binding.

Outside a prompt, use the bumpers to change tabs. Choose **Done**, press **Esc** or press **B** to return to the shortcut that opened Settings.

## Buddy navigation

Use the D-pad, left stick or arrow keys. Left and Right move through available offers in order and skip locked cards. On a card with a copy target or bonus category, press Down to reach the selector and Up to return to the card. Confirm a card with **A** or **Enter**.

The **Buddy Compendium** opens on the selected portrait. Left and Right continue across rows. Move up from the top row to filter by rarity, then press Down to return to the selected Buddy.

## Keywords

Hover over a Buddy card or move focus to it with the keyboard or controller. The panel explains the bold cyan terms, including any terms used in the explanations. For example, RC Spaceship mentions **physical Rings**. The same panel explains how collecting three of them during a **combo** can earn a **Ring Link**.

Open **Keywords** from setup, pause or a Buddy draft for examples and shared rules. **Specials** explains how to fill the meter and when to spend it. Back returns you to the same menu without spending a pick or resuming play.

## In play

The bottom-left action bar repeats the Type silhouette from setup. Speed uses a blue shoe, Flight an amber wing and Power a red spiked glove. The bar shows the equipped Special and its charge percentage. When the runner can spend the charge, the icon turns white, the bar turns gold and the percentage changes to **READY**. Spending the charge restores the Type color.

![Type silhouettes and the charging and ready states of all three actions](type-badges.png)

The top-left target strip turns gold when the Goal Ring opens. The Act name and Ring counter share the same translucent background. The player menu and HUD omit the trailing “· Authored” marker from atmosphere names. Saved names and atmosphere IDs stay intact.

Pause shows the current board, score and Buddy slots. Open **Controls** to edit bindings without resuming play. The Buddy draft separates the score for the completed Act from the target for the next one.

Results summarize the score, Acts cleared, time and balls lost. Open **Run details** for individual Act times, picks and Buddy contributions. Move down through the cards to see the run seed. Playtest builds also include feedback and telemetry tools here.

| Setup | Gameplay | Between Acts |
| --- | --- | --- |
| [Choose a runner](run-setup.jpg) | [Action bar](gameplay.jpg) | [Buddy draft](buddies.jpg) |
| [Themes and variants](settings.jpg) | [Pause](pause.jpg) | [Results](results.jpg) |
| [Loading](loading.jpg) | [Camera picker](camera.jpg) | |

The captures document the runner grid and a Sage playthrough in Godot 4.7.2 with Forward+ and Vulkan. A scripted Green Hill Challenge awards the target score and enters the Goal in each of three disk-baked Acts. The elapsed time reflects the scripted test. The [earlier overview](overview.jpg), [Act Geometry Editor](act-editor.jpg), [Atmosphere Lab](atmosphere-lab.jpg) and [Endless tour](endless.jpg) captures document the previous theme.

## Artwork

The [three SVG silhouettes](../../assets/ui/runners/types) use white shapes with transparent gaps to suggest the shoe cuff and strap, feathers and glove spikes. Godot imports each at 128 pixels and uses filtered mipmaps for the 32-pixel icons. The menu and HUD share the same textures and apply the Type color at runtime. The action icon and charge label line up with the two ends of the meter.

The title combines the English Sonic and Runners marks and star trail from SEGA's `ui_title_Atlas` with the project's Spinball lettering. Sixteen faces come from the local `ui_result_Atlas`. The [portrait renderer](../../tools/bake_runner_portraits.gd) uses the project models for Marine, Emerl, Sage, Eggman and Chaos 0. Each face occupies a 96-pixel cell. Wide silhouettes get extra room to keep the faces readable at HUD scale.

The 384-pixel full-body cells use an orthographic front view, shared lighting and a dark outline. The renderer poses each [full-detail rig](../../experiments/visual_lab/ASSETS.md) once. For example, Sonic’s portrait uses the 3,318-triangle original, which keeps his belly round. Both sheets follow the full `CharacterSpecials.CHARACTERS` order, even when a playtest build enables fewer characters.

Run setup and Results show the still portrait while the selected runner loads. The [live preview](../../scripts/prototype/runner_preview.gd) then animates that same pose with [individual gestures](../../scripts/prototype/runner_idle.gd), blinks and weight shifts. Only the visible card animates. The roster grid keeps its face icons and the game uses lighter models on the table.

To rebuild the menu models, run Godot on the secondary screen with `--path . --script res://tools/bake_runner_idles.gd -- --preview`. Inspect the 21 packed scenes in `test-results/roster-art/idle`. Omit `--preview` to replace the models in `assets/ui/runners/idle`. Each scene keeps the framed pose and camera settings. The baker removes the gameplay animation player before saving.

The 15 standard rigs live under `experiments/visual_lab/local/runners-decomp/<runner>`. Run `python tools/extract_runners_character.py <runner>` to prepare a missing rig from the local asset bundle. The renderer reads Metal Sonic and the Eggmobile from `EGGMOBILE_ART` or `test-results/team-eggman-source-review`. Check the bake log for warnings when a missing original forces a fallback to a gameplay mesh. Marine, Emerl and Sage use their studio models. Chaos 0 uses the procedural water study.

To preview the sheets, run Godot 4.7.2 on the secondary screen with `--path . --script res://tools/bake_runner_portraits.gd -- --preview`. The default icon source is `experiments/visual_lab/local/runners-decomp/RunnersDecomp/Assets`. For another icon source, use `-- "path/to/RunnersDecomp/Assets" --preview`. Inspect the sheets in `test-results/roster-art`. Omit `--preview` to update the game files, then reimport them.

Sage's flight study uses the Sonic Team / SEGA model from *Sonic Frontiers*, extracted by HiGuys920 and ported by A b i l. [Flight study source](https://steamcommunity.com/sharedfiles/filedetails/?id=2887936823)

The [Buddy draft](buddies.jpg) appears over the dimmed current level with the gameplay HUD hidden. Both rows show the supplied [Rumble Party portraits](../../assets/ui/buddies/rumble_party/sources.json) and mark rarity in words and by outline color. The white focus ring sits outside the rarity border. Only the draft shows minus buttons. Pause keeps the five slots visible for inspection. **Details** shows effects and score contributions.
