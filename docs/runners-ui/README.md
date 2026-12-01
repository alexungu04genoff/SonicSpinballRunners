# Sonic Runners interface

Prototype uses the original Sonic Runners title illustration, character-select renders, glossy controls, score digits and Special gauge. The title combines the two English word marks with lettering for Spinball. The shared Godot theme also styles Endless, the Act Geometry Editor and the in-game labs.

Select a portrait with the pointer or move focus with the arrow keys or D-pad and confirm. A green check marks the equipped runner. The card shows the runner's type and Special, and the same type badge sits beside the in-game gauge. The gauge fills in cyan. When the runner has enough charge for a Special, the fill turns gold and the light at the end comes on. Playtest builds show only their enabled runners. Results pairs the selected runner with the final score and elapsed time.

| Play | Between Acts | Tools |
| --- | --- | --- |
| [Run setup](run-setup.jpg) | [Buddy draft](buddies.jpg) | [Act Geometry Editor](act-editor.jpg) |
| [Prototype HUD](gameplay.jpg) | [Run results](results.jpg) | [Atmosphere Lab](atmosphere-lab.jpg) |
| [Pause](pause.jpg) | | [Endless](endless.jpg) |

The [Prototype screen overview](overview.jpg) and full-size captures come from scripted Green Hill Challenges in Godot 4.7.2 with Forward+ and D3D12. Each review selects Tails, charges Flight, awards the targets for three disk-baked Acts in one Zone and enters each Goal. Results shows the score and time recorded by the game.

## Artwork

The Sonic Runners sprites are SEGA artwork from the project's local reference set. The texture and prefab pairs under `RunnersDecomp/Assets/Texture2D` and `PrefabInstance` provide the original sprite rectangles, font metrics and button borders.

| Original atlas | Sprites used |
| --- | --- |
| `ui_title_Atlas` | `ui_cmn_bg_sky4`, the English Sonic and Runners marks, and the title star trail |
| `ui_cmn_btn_bg_Atlas` | Blue, green and orange small buttons, including their hover, pressed and disabled artwork |
| `ui_mainmenu_Atlas` | Sky, corner decoration, challenge flag, gift, trophy, settings gear and Play triangle |
| `ui_gameplay_Atlas` | Ring, stopwatch, three pause-button states and the normal gauge |
| `ui_result_Atlas` | Results pattern, nine Runners faces, the `ui_result_special_bg_0` star medallion and the `ui_cmn_toggle_check` selection mark |
| `ui_chao_set_Atlas` | The three `ui_chao_set_type_icon_*` badges and the `ui_chao_set_dec_1` Chao motif behind the Adventure Buddy portraits |
| `ui_font_sonic_num_48` | The ten decimal glyphs and their original bounds and offsets, with a 34-pixel advance at the native 44-pixel size |

The full-body artwork comes from `RunnersAssetBundleDecomp/Texture2D/ui_tex_player_*` in the local asset bundle at revision `1ddd372b`. The two rows of the lineup atlas contain Sonic, Tails, Knuckles, Amy, Shadow, then Blaze, Rouge, Big, Cream and Sage. Each cell is 288 pixels square.

Sage's full portrait and face crop come from a transparent Godot render of the local flight study in its Hover pose. The source is the Sonic Team / SEGA model from *Sonic Frontiers*, extracted by HiGuys920 and ported by A b i l. [Flight study source](https://steamcommunity.com/sharedfiles/filedetails/?id=2887936823)

The Buddy draft backdrop is drawn in Godot with a gold Ring, a royal blue racing stripe and a checkerboard on light blue. A matching blue ink treatment keeps the original Chao pattern and gold trim behind the eleven Sonic Runners Adventure portraits. [Backdrop drawing](../../scripts/prototype/menu_style.gd) · [Buddy portrait sources](../../assets/ui/buddies/sra/sources.json) · [Interface assets](../../assets/ui/runners)
