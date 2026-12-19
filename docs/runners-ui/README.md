# Spinball Runners interface

The [Godot theme](../../assets/ui/runners/runners_theme.tres) supplies flat buttons, input fields, dropdown lists and focus outlines throughout the game and tools. The [screen drawing code](../../scripts/prototype/menu_style.gd) draws the pinball track, loading animation, pause symbol and Type icons. The player interface uses the project logo and character portraits, with no imported button skins.

## Run setup

Select a portrait with the pointer or move focus with the arrow keys or D-pad and confirm. A white border tracks focus. Cyan marks the selected runner, game mode and Zone count. Gold marks Play. The selected runner's Type, Special and Team bonus appear under the portrait. On narrow screens the portrait moves above the roster. Playtest builds show only their enabled runners.

Choose **Challenge** or **Practice**, then pick 1–7 Zones or **Endless**. The Act total updates above the numbered buttons. The Act data check uses the space reserved for Play. During a load, the moving ball indicates activity while the text reports progress.

**Settings** fills the game window. In **Themes**, check the themes to include and select a name to edit its variants. The 16 player themes are grouped into Classic, Adventure, Modern and Originals. Space Colony ARK remains available to the authoring tools.

The picker lists only saved variants marked as authored. **Random** uses the weights of enabled authored entries. Select one variant to keep it fixed, or select several to give each an equal chance per Zone. **All variants** includes every authored choice, even those outside the weighted rotation. Deselecting the last choice restores Random. Changing a theme's checkbox preserves its variant choices.

**Acts** controls which tables enter the rotation. **Options** contains scoring sounds and the graphics profile. Changes save automatically. Choose **Done** or press Escape to return to the menu.

## In play

The bottom-left action bar repeats the Type silhouette from setup. Speed uses a blue shoe, Fly an amber wing and Power a red spiked glove. The bar shows the equipped Special and its charge percentage. When the runner can spend the charge, the icon turns white, the bar turns gold and the percentage changes to **READY**. Spending the charge restores the Type color.

![Type silhouettes and the charging and ready states of all three actions](type-badges.png)

The top-left target strip turns gold when the Goal Ring opens. The Act name and Ring counter share the same translucent background. The player menu and HUD omit the trailing “· Authored” marker from atmosphere names. Saved names and atmosphere IDs stay intact.

| Setup | Gameplay | Between Acts |
| --- | --- | --- |
| [Choose a runner](run-setup.jpg) | [Action bar](gameplay.jpg) | [Buddy draft](buddies.jpg) |
| [Themes and variants](settings.jpg) | [Pause](pause.jpg) | [Results](results.jpg) |
| [Loading](loading.jpg) | [Camera picker](camera.jpg) | |

The captures show Sage in Godot 4.7.2 with Forward+ and Vulkan. A scripted Green Hill Challenge awards the target score and enters the Goal in each of three disk-baked Acts. The elapsed time reflects the scripted test. The [earlier overview](overview.jpg), [Act Geometry Editor](act-editor.jpg), [Atmosphere Lab](atmosphere-lab.jpg) and [Endless tour](endless.jpg) captures document the previous theme.

## Artwork

The [three SVG silhouettes](../../assets/ui/runners/types) use white shapes with transparent gaps for the shoe strap, feathers and glove spikes. Godot imports each at 128 pixels and uses filtered mipmaps for the 32-pixel icons. The menu and HUD share the same textures and apply the Type color at runtime.

The title combines the English Sonic and Runners marks and star trail from SEGA's `ui_title_Atlas` with the project's Spinball lettering. The first nine faces come from the local `ui_result_Atlas`. Each face occupies a 96-pixel cell. The shared portrait helper pads each silhouette according to its visible area so wider ears and taller hair fit alongside compact faces.

The full-body artwork comes from `RunnersAssetBundleDecomp/Texture2D/ui_tex_player_*` in the local asset bundle at revision `1ddd372b`. The two rows of the lineup atlas contain Sonic, Tails, Knuckles, Amy, Shadow, then Blaze, Rouge, Big, Cream and Sage. Each cell is 288 pixels square.

Sage's full portrait and face crop share one transparent Godot render of the local flight study. The portrait uses an orthographic front view of Hover at 0.39 seconds with the head turned toward the camera. Broader shading and a dark silhouette outline match the rest of the lineup. These pose and material changes apply only to the roster artwork. The source is the Sonic Team / SEGA model from *Sonic Frontiers*, extracted by HiGuys920 and ported by A b i l. [Flight study source](https://steamcommunity.com/sharedfiles/filedetails/?id=2887936823)

The draft places the [Adventure Buddy portraits](../../assets/ui/buddies/sra/sources.json) on flat, light blue backgrounds. The [interface assets](../../assets/ui/runners) directory retains the earlier artwork for reference.
