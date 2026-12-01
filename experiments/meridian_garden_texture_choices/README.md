# Meridian Garden

**Original Zone era · Phase 1 material vote**

Meridian Garden is a botanical observatory. A bronze leaf casts the hour on a stone dial, toothed petals advance a mechanism, and water passing between seedpod bowls marks elapsed time. The same forms can recur on a curb, a small instrument or a distant pavilion.

The three boards show 24 original albedo sketches. Read each pair at the same scale. C means the actual current Meridian Garden material. The local theme roster and asset tree contain no previous set, so all twelve C entries are N/A.

1. [Ground, water and masonry](01-ground-and-masonry.png) covers the lower floor, curb, wall face and transition cap.
2. [Terraces, ramps and rails](02-terraces-and-ramps.png) covers the upper floor and its horizontal border, ramp deck and guard.
3. [Observatory, roots and flowers](03-observatory-and-garden.png) covers the architectural bays, instruments, bark and planting.

## Material selections

| Surface group | Selected concepts |
|---|---|
| Ground and masonry | 1B fan-cut limestone paving · 2B glazed irrigation curb · 3A hour stones IX–XII · 4A copper drip lip with patina |
| Terraces and ramps | 5A sage terrace with leaf inlays · 6A linked bronze leaf hands · 7A celadon track with copper runners · 8B folded verdigris with copper straps |
| Observatory and planting | 9A armillary arcade · 10A calibrated leaf-hand dial · 11B russet bark with branch eyes · 12B amber spires over fern fans |

All twelve Phase 1 selections are confirmed. The refined single tiles and repeat previews appear on the [ground and masonry](../meridian_garden_texture_refined/01-ground-and-masonry.png), [terraces and ramps](../meridian_garden_texture_refined/02-terraces-and-ramps.png), and [observatory and garden](../meridian_garden_texture_refined/03-observatory-and-garden.png) sheets. The [Phase 2 albedos](../meridian_garden_texture_refined/swatches/) were approved for in-game review.

## In-game albedo review

In the Act Geometry Editor, select **Meridian Garden** in the decor theme picker and choose **Play Act**. The source-built Prototype scene uses the twelve [approved albedos](../../assets/textures/meridian_garden/) with the authored Default atmosphere. Meridian Garden belongs to the Original Zone era and is opt-in. The normal rotation uses the existing base themes.

The [gameplay view](../meridian_garden_texture_refined/phase-3-gameplay.png) shows the adjusted paving and observatory footprint in **First Try Smooth Decor**. The [ramp detail](../meridian_garden_texture_refined/phase-3-close-up.png) shows the celadon deck, copper runners, strapped guards and irrigation channel in **RampMania**. Both use the Real Pinball camera and the current Retro presentation. The close-up moves the camera to the elevated rail. Both captures use albedo only.

## Proposed scenery kit

| Placement | Modules and silhouette |
|---|---|
| Small | A low sundial with a leaf-shaped gnomon, a leaf-pointer plaque, and a tuft of flowers beside a bronze fern coil. |
| Medium | A single seedpod measuring cup with a marked spill lip, or a six-petal mechanical flower mounted beside a graduated stem. |
| Big | A wedge planter divided like a dial, a compact two-cup water clock, or a pillar wrapped by one thick plum root. |
| Landmark | An open armillary pavilion with a segmented green dome, a flowering escapement, a three-tier seedpod water clock, or a root arch carrying the observatory’s sighting ring. Pick one family for a given group. |
| Background | Repeat a small number of terrace and aqueduct silhouettes. Offset the occasional dome or root arch between layers so their open shapes remain recognizable. |

Use the existing decor footprints and authored surface or edge transforms. Reserve the tall arch and pavilion for appropriate landmark envelopes. The local scenery planner can fit larger groups beyond the real floor outline and keep them clear on short or winding Acts. The floor only needs an occasional inlay. A short piece of marked edging and one mechanical plant should identify the Zone even in a close shot.

## Material continuation

The wall cap belongs on the upright or beveled transition. The upper border occupies the horizontal top. Ramp motifs run along travel and span the deck width. Keep structural bronze, patinated metal, pale stone, foliage, flowers, roots, water and amber instrument centers separable for later palette and lighting work. The painted waterline in 2B and 3B indicates where a separate turquoise water surface would meet the ceramic or stone. The swatches show pigment only.

`patterns.gdshader` holds the editable sketches. `bake.gd` renders them through a graphical Godot SubViewport into `swatches/`. `compose.py` lays out matching A/B repeats with their vote IDs. For Phase 2, the same baker accepts `-- --refine` and optional vote IDs. It reads the refined folder’s shader and material list, then writes the selected PNGs there. Its `compose.py` creates the three review sheets. Both folders are excluded from Godot asset import during review.
