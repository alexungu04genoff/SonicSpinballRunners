# Egg Fleet — Phase 1 texture vote

Status: Alex selected `1B 2E 3D 4A 5D 6E 7D 8E 9A 10A 11E 12B 13A 14E 15A`.
`selections.json` records the exact vote and preserves the earlier vote as history.
The refined albedos in `../egg_fleet_texture_refined/` were approved and integrated
for Phase 3 Act review. Later red structural variants are recorded there separately.
4A retains the original 3A armor-cap idea even though
the hull selection is now 3D. Original A/B and added D/E artwork remain available
as historical sketches. No current production C material exists.
Nothing in this directory is registered as a theme or loaded by the game.

The original five `vote-sheet-*.png` files show all 15 stable roles, each with A/B/C,
short labels, a suggested future response and its physical reason. Individual
`choices-01.png` through `choices-15.png` provide the same rows separately.
`choices.json` holds the labels and source-family relationships.

The original round has 22 authored albedos across 11 A/B source pairs. Caps (4) reuse hulls
(3); upper decks (5) and ramps (7) reuse the main deck (1); upper borders (6)
reuse primary trim (2). These roles remain independently votable. No separate
texture is required just because a mesh has a different role.

The added D/E round revisits every role: deck checker/plate vocabulary, hull belts
and fin-root panels, shoulder collars, service hatches, ramp V-joints, cabin glazing,
broad bridge structures and original faction stencils. Each of its five sheets
shows the unchanged recorded pick (or the explicit 5/7 rework state) beside the
new options. Material families still share paint colors, joint logic, steel collars,
clamps and broad vent motifs; these sketches do not prescribe 30 production textures.
All 30 D/E candidates were generated with the graphical shader-to-PNG method and
all five comparison sheets were visually reviewed. One corrective pass completed
the 9E shutter bars and normalized triangle edge softness in 13D/14D/14E. Other
D/E candidates had one pass. No selected A/B albedo was regenerated or modified.

C is N/A for every role: inspection of current themes, assets and references in
project source found no Egg Fleet material or placeholder. Rooftop Run is a
technical reference only, never a substitute for C.

## Reference study

Downloaded and locally inspected the [full PC stage](https://models.spriters-resource.com/pc_computer/sonicheroes/asset/309867/),
[big ship](https://models.spriters-resource.com/pc_computer/sonicheroes/asset/284604/),
[small ship](https://models.spriters-resource.com/pc_computer/sonicheroes/asset/284608/)
and [GameCube Stage 13 textures](https://textures.spriters-resource.com/gamecube/sonicheroes/asset/371773/).
Inspected gameplay views from [Sonic Scene](https://sonicscene.net/sonic-heroes-screenshots/)
and [Sonic Stadium](https://www.sonicstadium.org/gallery/image/3891-sonic-heroes-egg-fleet/).

Commercial source files, texture contact sheets and model-assignment views stay
under ignored `test-results/egg-fleet-references/`, outside the production import
path. No downloaded scripts or binaries were executed. Original artwork is not
sampled by the new recipes or copied into these deliverables.

Useful source relationships: `plate`, `path`, `checktile` establish calmer deck
faces; `bluemetal`, `redmetal`, `bluerim` and `redrim` organize the colored hull;
`innermech`, `steeltube` and `thruster` distinguish exposed mechanical structures.
The broad gray walkways, blue hull, red structural bands and sparse yellow/orange
warnings remain readable in the gameplay views. The proposals omit the sources'
rivet density, photographic surface noise and baked illumination.

## Authoring

`patterns.gdshader` is an original deterministic canvas shader. `bake.gd` follows
the Rooftop Run `SubViewport` → PNG method. `compose.py` uses Pillow only to label
and arrange those rendered PNGs; it does not repaint or generate their artwork.
The current production Rooftop `approved/` albedos and `rooftop_material_maps.gd`
were inspected alongside the older technical workflow document.

Generation used Godot 4.7.2 / graphical ANGLE on non-primary screen 0, whose Godot
position is `(0, 0)`. One generation pass per source swatch; a second pass for 1B
only connected its interlocking seam. No automated tests, headless checks, builds,
benchmarks, game captures or response maps were run. All five final boards were
visually inspected. These remain flat sketches, not finished or mapped materials.

Selections authorize only the next agreed phase. No refinement, integration,
scenery, geometry, lighting, gameplay, commit or push is included in Phase 1.
