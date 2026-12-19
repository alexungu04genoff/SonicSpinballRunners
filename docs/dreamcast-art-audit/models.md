# Scenery models and pinball hardware

[Original audit](README.md) · [Earlier model sheets](zones.md) · [Act composition](acts.md) · [Geometry budgets](../GEOMETRIC_DENSITY.md)

The December model pass covers all 17 Zone sets. The table names 63 scenery variants that use changed geometry. A shared part counts once per named variant that uses it. For example, the new antenna appears on its own, on the bridge tower and on the command platform. A repeated prop on the same board counts only once. The count excludes background assemblies and pinball hardware.

The original model sheets predate this work. This is a source inventory. The [next pass](scenery.md) includes gameplay views and further work on the models and their surroundings.

## Scenery

| Zone and source | Affected variants | What to look for |
|---|---|---|
| [Green Hill](../../scripts/decor/green_hill_decor.gd) | Palm, left palm, palm island, shrub, rope bridge | [Palm fronds](../../scripts/themes/green_hill_theme.gd) have alternating V-cuts and two droop angles. Folded tips break the shrub outline. Shorter planks interrupt the bridge edge, with lashings where the ropes meet. |
| [Casino Night](../../scripts/decor/casino_night_decor.gd) | Chip stack, card fan | The top chip slips sideways and the edge marks rotate between layers. The fanned cards carry a gold diamond on the back. |
| [Ice Cap](../../scripts/decor/ice_cap_decor.gd) | Crystal shards, frost grass, ice fan, frozen spring, icicle grotto, glacier sail, glacier crown, frozen bridge, aurora basin | Sloping fracture planes, bent blades and an uneven snow mantle. The flat bridge span and its hanging icicles distinguish it from the arched grotto. |
| [Rooftop Run](../../scripts/decor/rooftop_run_decor.gd) | Chimney pots, café awning, clock tower | Unequal pots with raised clay lips, braced canopies and a sill below the clock. |
| [Aquarium Park](../../scripts/decor/aquarium_park_decor.gd) | Paper lantern, lotus bowl, lantern trio, tide basin, waterside pavilion, moon gate, lantern palace, moon bridge | Twin tassels hang from a gold knot. The lotus has cupped outer petals, a pale inner whorl and a gold centre. |
| [Egg Fleet](../../scripts/decor/egg_fleet_decor.gd) | Vent box, signal panel, antenna mast, bridge tower, command platform, engine gantry | Vent slats turn onto the roof. A hub and two splayed receivers distinguish the mast. Steel end castings and yellow tabs frame the platforms. |
| [Emerald Coast](../../scripts/decor/emerald_coast_decor.gd) | Beach flag, mooring post, jetty, beach hut | The folded pennant has a pale hem. Rope winds around bevelled posts. The hut gains a serving window, counter and ridge cap. |
| [Space Colony ARK](../../scripts/decor/space_colony_ark_decor.gd) | Guide skid, hooded beacon, coolant stack | Recessed runner, sloping visor and an exposed return line on the fin stack. |
| [Stardust Speedway](../../scripts/decor/stardust_speedway_decor.gd) | Speaker beacon, valve wheel | A short flare on the speaker back repeats the brass horn motif. A hand crank breaks the wheel outline. |
| [Meridian Garden](../../scripts/decor/meridian_garden_decor.gd) | Sundial, dial bed, reading bench | A raised copper pointer casts a recognizable profile. A little open book rests on one end of the bench. |
| [Prism Foundry](../../scripts/decor/prism_foundry_decor.gd) | Lens, cooling basin, ribbon bridge | The painted optic wraps over two convex faces inside a brass rim. A copper spout and two glass blanks sit in the cooling bath. |
| [Amber Archive](../../scripts/decor/amber_archive_decor.gd) | Field lantern, specimen crate, survey tripod | A triangular carrying loop, metal crate straps and tripod braces link the survey gear. |
| [Tapestry Heights](../../scripts/decor/tapestry_heights_decor.gd) | Boat shuttle, yarn basket, drum winder | A strand trails over the basket rim. Thread runs from the shuttle and down to a guide on the winder. |
| [Cryptic Castle](../../scripts/decor/cryptic_castle_decor.gd) | Votive cluster, winged headstone | Wax runs down the candles. Raised stone wings carry the tablet design onto the sides. |
| [Chaos Island](../../scripts/decor/chaos_island_decor.gd) | Fumarole bud, cipher shard | A sulphur lip breaks the vent outline. The circuit turns the corner of the fractured tablet. |
| [Crazy Gadget](../../scripts/decor/crazy_gadget_decor.gd) | Field emitter, cross crate | Three clamps divide the emitter collar. A recessed grip makes the crate readable from above. |
| [Crisis City](../../scripts/decor/crisis_city_decor.gd) | Detour sign, barrier end, signal mast | A bent post, rear mounting rail, chipped barrier and projecting signal visors carry detail around the sides. |

## Shared hardware

- [Flippers and bumpers](../../scripts/pinball_models.gd) retain the outer rubber profiles. Tapered enamel follows the paddle from pivot to toe. The star bumper and goal share four rim marks. The triangular bumper has clipped corners on the inset only.
- [Gates, moving bumpers, drops, dash panels and springs](../../scripts/authored_act/gimmick_models.gd) keep the existing moving parents. The drop diamonds retract with their pads. The dash rollers frame the three live chevrons. The spring and [launch tube](../../scripts/authored_act/launch_tube_visual.gd) use the same helical mesh builder.
- [Ramp entrances](../../scripts/authored_act/mechanics_presentation.gd) use a forked inlay that follows the ascent. Tall posts have flared feet. The sampled route and physical widths stay unchanged.
- The [checkpoint seat](../../scripts/endless/endless_presentation.gd) uses four pairs of short marks around the waiting Ball in Prototype and Endless. It hides during a camera tour, in launch tubes and after launch. The [Prototype goal](../../scripts/prototype/goal_ring.gd) switches its clasps from charcoal to cream when the existing hoop unlocks.

No Act records, theme pools, collision shapes or timing values changed. Each checkout needs its own Prototype and Endless bakes. For a future gameplay review, start with the side view of the Prism Foundry lens, the underside of Ice Cap’s bridge and a serve beside a ramp in GateDash or RampMania.
