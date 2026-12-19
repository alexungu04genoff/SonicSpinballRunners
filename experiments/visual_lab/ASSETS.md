# Gameplay models and historical source records

The current gameplay files live in [assets/models](../../assets/models). Sixteen playable characters, including Metal Sonic, use animated Runners rigs, baked roll and trick meshes, and a directional spin texture. The three Badniks use their full-detail rigs. The seven animals use their original textured idle animations. These models come from *Sonic Runners* by SEGA / Sonic Team. [Asset bundle source at the reviewed revision](https://github.com/itsmattkc/RunnersAssetBundleDecomp/tree/1ddd372be38dbba7e17f7a53c055a51264693782)

Marine and Emerl use the custom rigs and animations from their studies. Chaos 0 uses the procedural water study. The [portrait bake](../../docs/runners-ui/README.md#artwork) poses the rigs independently of gameplay.

Sage comes from *Sonic Frontiers* by SEGA / Sonic Team. HiGuys920 extracted the model and A b i l ported it to Source Filmmaker. The game uses the flight study's reduced mesh and seven authored animations. [Workshop source](https://steamcommunity.com/sharedfiles/filedetails/?id=2887936823)

The `guests` folder contains the *Sonic Runners* Eggmobile, its bomb and the Metal Sonic preview rig, poses and spin texture used by the laptop kit. The character reel recorder accepts `eggman` for the Eggmobile preview.

Godot reads these GLBs as raw bytes to retain animation data and custom pose metadata. The Windows exporter includes the GLBs and spin textures in the PCK. After editing the local extraction or Blender bake outputs, run `python tools/sync_runtime_models.py` from the repository root to refresh the tracked files. The sync selects current reduced meshes for playable Runners characters and full meshes for enemies. Playing or exporting a checkout requires no extraction tools.

## Historical local studies

The entries below describe earlier local experiments and their source archives. Original art belongs to the credited owners. This project has no documented redistribution license for that art.

The local Amy, Rouge and Blaze scenes supply 16, 17 and 16 controller clips respectively. Cream and Big each supply 17 clips, including their three tricks and their respective Flight and Power attacks. The converter reads the skinned body, original inverse bind matrices, diffuse textures and joint curves from the existing Runners asset bundle checkout. Generated models, Blender scenes and screenshots stay local. [Conversion and bake](../../docs/combo-celebration/README.md)

**Original Knuckles animations, 2026-11-22.** The local `CharacterModelKnuckles.unity` rig supplies 16 clips, including a curl, three held tricks, spring and boost. Its Power glide enters the controller's `SecondJump` state and plays `kn_jump_bunk_loop`, a ten-frame two-fist spin at 60 Hz. Table Smash rotates that forward attack toward the table. The extracted rig, baked meshes and recordings stay local. [Shared type actions](../../docs/TYPE_ACTIONS.md)

**Original Shadow animations, 2026-11-22.** The local `CharacterModelShadow.unity` rig supplies 15 clips. Prototype uses his curl, three held tricks, ring dash and Boost through the same presentation rules as the other characters. Target Boost remains the shared Speed action. The extracted rig, baked meshes, textures and captures stay local. [Shared type actions](../../docs/TYPE_ACTIONS.md)

**Original Sonic Runners animations, 2026-11-22.** The local model comes from `CharacterModelSonic.unity`. Its renderer references `Mesh_Body_d31`. Its animator references 15 distinct clips, including the curl and three held jump tricks. The local animated GLB and Blender scene preserve those actions. Prototype uses static samples from four clips and a directional color map baked from the curled model. The two upstream checkouts, extracted files, textures, generated meshes and captures stay in the ignored local folders. The earlier hand-posed SA1 study remains an optional fallback. [Client decompilation](https://github.com/itsmattkc/RunnersDecomp/tree/aab6c1e6558d07a014a9d3cf5ca4c99ff9217587) · [Asset bundle decompilation](https://github.com/itsmattkc/RunnersAssetBundleDecomp/tree/1ddd372be38dbba7e17f7a53c055a51264693782) · [Pose recipe and review](../../docs/combo-celebration/README.md)

**Original Tails animations, 2026-11-22.** The same local asset bundle checkout contains `CharacterModelTails.unity`. Its skinned renderer uses `Tails_Body`. Its controller references 17 distinct clips. The runtime curl uses `tl_jump_ball_loop`. Its two tail chains form separate mesh islands. The baker separates those original faces and UVs and samples the eight distinct deformed shapes from the original roll. This retains the motion of all eight tail joints in the heading frame. The three milestones use the `tl_jump_trick` poses. The controller's SecondJump state supplies `tl_jump_bunk_loop`, the half-second twin-tail flight loop. The ignored animated GLB provides the original skeleton, weights, materials and clips for Flight and the preview. [Asset bundle decompilation](https://github.com/itsmattkc/RunnersAssetBundleDecomp/tree/1ddd372be38dbba7e17f7a53c055a51264693782)

**Archived during repository cleanup, 2026-10-30.** The records below describe the earlier imported Sonic/Tails model experiment and its original preparation workflow.

This is a local visual experiment using fan-uploaded commercial game models. A fan upload is not an open license. The public branch contains integration code, original procedural scenery code, this provenance record, and preparation instructions; it does not contain third-party archives, models, textures, derived GLBs/Blender files, or renders containing them.

## Sources inspected on 2026-10-22 and 2026-10-23

| Source | Credit recorded | Use in this experiment |
| --- | --- | --- |
| [Sonic Runners collection](https://models.spriters-resource.com/mobile/sonicrunners/) | SEGA / Sonic Team game content; individual uploaders vary | Collection inspected for context |
| [Sonic Runners — Sonic](https://models.spriters-resource.com/mobile/sonicrunners/asset/293026/) | Page uploader **Kawasuzu**; page contributor **Howall**; archive DAE author field **Hallow**. These are recorded separately because they differ. Original character/game assets: **SEGA / Sonic Team** | ZIP downloaded; SMD geometry, rig, skin weights, and diffuse textures used locally |
| [Sonic Runners — Miles “Tails” Prower](https://models.spriters-resource.com/mobile/sonicrunners/asset/295033/) | Page uploader **Hallow**; original character/game assets **SEGA / Sonic Team** | ZIP downloaded with explicit user approval on 2026-10-23; SMD geometry, rig, skin weights and diffuse textures used locally |
| [Green Hill palm tree — Sonic Adventure 2: Battle](https://models.spriters-resource.com/gamecube/sonicadventure2battle/asset/349881/) | Page uploader **lemurboy12**; original game assets **SEGA / Sonic Team** | ZIP downloaded for reference only; its model and textures are not used by the runtime scene |
| [Green Hill Zone Act 1 — Sonic Generations](https://models.spriters-resource.com/pc_computer/sonicgenerations/asset/296339/) | Page uploader **DatHax**; original game assets **SEGA / Sonic Team** | Source page inspected only; full stage not downloaded or used |

The scenery, checkerboard surfaces, grass, palms, flowers, distant rocks, spin-ball, contact marker, and styling are generated by repository-authored code. They reference the requested visual theme without embedding data from the palm or Generations archives. The sandbox's existing layout, ring and flipper systems remain the source of gameplay placements.

## Terms inspected

The site's [Help page](https://models.spriters-resource.com/page/help/) and [Terms of Use](https://models.spriters-resource.com/page/tou/) were inspected. They identify original rights holders as the owners of uploaded game content and do not grant the site authority to license those copyrights. Noncommercial-use guidance is not redistribution permission. The site disallows commercial use / asset-marketplace redistribution of its content.

**Redistribution permission for these Sonic and Tails archives and derived assets has not been established.** Credit is not permission. Keep the files local and ignored until the relevant rights are reviewed. Do not publish the GLB, Blender file, original textures, archives, or rendered captures as part of this public repository. No claim of an open-source art license is made here. No public deployment or release is part of this experiment.

## Exact inspected archives

| Local file | SHA-256 |
| --- | --- |
| `local/sonic.zip` | `4DE42CC9627DAEA795F6E4EDCB77A2BB5E44A11AED10C8968B977BB18E9DB2E8` |
| `local/tails.zip` | `D81CA4D80D6B9D9C109933F578DEF4E59E9C2BE9EEED95A9969C22F422055F43` |
| `local/palm.zip` | `95AC908609F771CA660A85787A6388AA3303E7F838221E91CFD61F09B8F86EC9` |

If the source archive changes, inspect the replacement and update its provenance before trusting the preparation results. The data reader is deliberately narrow, written for the inspected Sonic and Tails SMDs; it is not a general model converter. No asset-bundled scripts were executed.

## Files that remain local

All paths below are relative to `experiments/visual_lab/` and excluded by its `.gitignore`:

- `local/sonic.zip`, `local/tails.zip`, `local/palm.zip`, and all extracted files under `local/source/`.
- Original `.smd`, `.dae`, `.fbx`, and `.png` assets, including unused texture variants.
- `local/runtime/sonic.glb` and `local/runtime/tails.glb`, with embedded textures, original weighted geometry, and experimental pose clips.
- `local/sonic_prepared.blend`, `local/tails_prepared.blend`, diagnostic reports, logs, backups and Blender preview images.
- `captures/`, including gameplay, character, and animation-sequence captures.
- Blender backups (`*.blend1`) and Python bytecode caches.

The tracked preparation script contains only importer/conversion logic and newly authored pose parameters. It does not encode third-party geometry, textures, or archive payloads. See [README.md](README.md) for local preparation and [asset_manifest.json](asset_manifest.json) for machine-readable provenance.

## Character rig and preparation findings — 2026-10-23

Both archives provide a bind-pose SMD with only frame `0`; no source animation clips were found. The shared `tools/prepare_character.py` reads those files as data and preserves their original hierarchy and skin weights. `tools/prepare_sonic.py` remains a compatibility entry point. The public preparation logic includes newly authored pose parameters, but no third-party geometry, textures or binary animation payloads.

Sonic retains 54 bones, 2,211 unique vertices and 3,318 triangles. Tails retains 61 bones, 2,605 unique vertices and 3,782 triangles. Both have five material assignments, zero unweighted vertices and weight sums within approximately 0.000001 of one. Tails has two separate four-bone tail chains, each weighting 131 vertices without body-bone blends. Flight rotates each complete original tail from its first joint; the remaining three joints retain their local rest rotations. Diffuse textures are opaque; the `_a` grayscale variants are auxiliary maps, not transparency masks.

The local GLBs contain newly authored Sonic `idle`, `jump`, `trick`, `homing`, `impact` clips and Tails `idle`, `jump`, `trick`, `fly` clips. These clips are prototype presentation work, not recovered Sonic Runners animations. Reports and renders stay local alongside the prepared assets. New asset downloads still require user approval.
