# Amber Archive

## Approved crystal palette

**A · Sapphire** is the exposed mineral. Give outcrops deep blue shadow faces, cornflower-blue middle faces and a few pale tips. Use the same family for small clusters and occasional spires visible across the canyon.

**Honey amber** encloses preserved specimens. A dark ammonite, leaf or insect silhouette should be legible through a broad face of golden resin. Keep specimen silhouettes clear of facet seams. The left panel of the [crystal palette study](crystal-palette.png) is the selected reference.

## Phase 1 material vote

Each numbered row shows two original albedo sketches at matching scale. **C** is marked **N/A** because Amber Archive had no in-game material set at the time of the vote. Rows 10 and 15 explore specimen and outcrop shapes within the approved colors.

| Board | Vote IDs |
|---|---|
| [Quarry floor and cliff](01-quarry-floor-and-cliff.png) | 1 lower floor, 2 lower border, 3 canyon wall, 4 transition cap |
| [Terraces and ramps](02-terraces-and-ramps.png) | 5 upper floor, 6 upper border, 7 ramp deck, 8 railguard |
| [Archive and specimens](03-archive-and-specimens.png) | 9 archive facade, 10 fossil-bearing amber, 11 fossil ivory, 12 timber |
| [Banners, scrub and sapphire](04-banners-scrub-and-sapphire.png) | 13 archive banner, 14 dry vegetation, 15 exposed sapphire |

The amber swatch previews a single inclusion for a specimen display. The sapphire and scrub rows show silhouettes against canyon rock or soil for scale. Place these as discrete groups when building scenery. The repeated strips on the boards help compare spacing.

The [Godot shader](patterns.gdshader) holds the editable patterns. The [baker](bake.gd) renders A/B pairs into [swatches](swatches/), and [compose.py](compose.py) lays out the voting boards.

## Selected materials and refined albedos

| Review board | Selected concepts |
|---|---|
| [Quarry floor and cliff](../amber_archive_texture_refined/01-quarry-floor-and-cliff.png) | 1A offset sandstone flags, 2B oxide lozenge curb, 3B folded sediment bands, 4B pale keys in red coping |
| [Terraces and ramps](../amber_archive_texture_refined/02-terraces-and-ramps.png) | 5B clipped flags with clay corners, 6B oxide band with ivory ties, 7B sandstone with russet runners, 8A bound timber with pale pegs |
| [Archive and specimens](../amber_archive_texture_refined/03-archive-and-specimens.png) | 9A recessed archive arcade, 10A dragonfly in honey amber, 11B cut fossil ivory, 12A sawn survey beams |
| [Banners, scrub and sapphire](../amber_archive_texture_refined/04-banners-scrub-and-sapphire.png) | 13A ivory ammonite on madder cloth, 14A low cycad fans, 15A tall split sapphire prisms |

The dragonfly is the primary specimen. The [10B fern](../amber_archive_texture_refined/swatches/10B.png) is available as an optional leaf inclusion using the same resin colors and flow. It can occupy the same amber display footprint.

The review boards pair each [refined tile](../amber_archive_texture_refined/swatches/) with a repeated preview. The ramp repeats along travel, the arcade joins at its piers, and the specimen panels display one inclusion per face. Godot rendered the sixteen approved albedos from the [selected shader](../amber_archive_texture_refined/selected.gdshader) using the existing baker with `-- --refine`.

## In-game albedo review

The in-game color and texture mapping are approved. The two gameplay captures below are the visual reference for any later material-depth work.

Select **Amber Archive** in the Act Geometry Editor's decor theme picker and choose **Play Act**. The Original Zone also appears in Prototype run setup. The sixteen [runtime albedos](../../assets/textures/amber_archive/) use flat materials for this review. The [gameplay view](../amber_archive_texture_refined/phase-3-gameplay.png) shows the fossil court and its quarry in First Try Smooth Decor. The [ramp detail](../amber_archive_texture_refined/phase-3-close-up.png) shows the timber guard and two russet runners on RampMania.

## Scenery kit

Use broad sandstone flags on the lower floor, clipped limestone flags on raised courts, folded iron-red strata on canyon walls and red coping with pale keys on ledges. The ammonite emblem marks the archive banners. Russet runners follow the sandstone ramp decks, with pegged timber railguards beside them. Sawn timber and canvas mark the excavations.

| Authored slot | Models |
|---|---|
| Small · 3 | Sapphire shard cluster, ammonite marker stone, field lantern |
| Medium · 4 | Dragonfly-in-amber display, open specimen crate with a fern inclusion, survey tripod, dry cycad bed |
| Big · 3 | Skull display on a plinth, split petrified trunk, scaffold hoist |
| Landmark · 3 | Amber specimen monolith (upright), fossil rib corridor (span), archive hall cut into the cliff |

This matches the thirteen-model tier split in Prism Foundry and Meridian Garden. The amber monolith fills the shared upright Landmark role. The rib corridor fills the span role. The hall is available as a fixed Landmark and also appears on the outer terraces.

Near the course, specimens and digging equipment stand on banded sandstone foundations. Below the course, benches step down into a winding quarry. Timber bridges land on opposing ledges. A pale archive arcade and rib corridor face across the dig, while sapphire outcrops and stepped mesas mark the outer shelves.
