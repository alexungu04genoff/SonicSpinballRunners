# Scenery from the play camera

**18 December 2026** · [Original audit](README.md) · [Earlier model pass](models.md) · [Capture workflow](../PRODUCTION_APPEARANCE.md)

The two views use **First Try Smooth Decor**, seed 18, Default atmosphere and production Retro. The game holds the same served Ball, locked Goal, score and HUD. The first view uses zoom 1.3. The second looks towards the right edge at Act coordinates (590, 480) and zoom 0.6. Both use the normal Prototype disk loader, camera and compositor.

## At the serve

![Served Ball and table in the first nine Zones](serve-01-09.jpg)

![Served Ball and table in the other eight Zones](serve-10-17.jpg)

## Beyond the rails

![First nine Zone backgrounds from the wider camera](scenery-01-09.jpg)

![Other eight Zone backgrounds from the wider camera](scenery-10-17.jpg)

| Zone | What to look for |
| --- | --- |
| Green Hill | Paired sea stacks, a turned upper tier on the checker pedestal and fronds moving together at the crown. |
| Casino Night | Stepped hotel crowns, little feet under the neon stars and a blue inset on each face of the diamond. |
| Ice Cap | Broken ridgelines, low drifting groups of ice, stacked cairns and diagonal braces on the fences. |
| Rooftop Run | Occasional belfries rise above the tiled roofs. The two colours of each pennant turn together at the pole. |
| Aquarium Park | Staggered gates and pavilions, raised planter trim and framed tank ends. |
| Egg Fleet | Openings between squadrons and banked escorts. On the table the blades turn inside fixed collars. Distant engines stay batched. |
| Emerald Coast | A hut on the shoals, palms at the arch, board fins, mooring posts and fabric turning around a fixed pole. |
| Space Colony ARK | Paired solar panels frame a pale survey module. Only the nearer satellites rock. The docking fork and beacon flank different decks. |
| Stardust Speedway | Taller pipe banks alternate with low workshops. Each flue has a mouth, and the keyboard has a pair of brass pedals. |
| Meridian Garden | Recessed courts and uneven herb borders. The hourflower has a second leaf, and a copper float sits beside the cup gauge. |
| Prism Foundry | Offset kilns, a dial on the upward branch of the pipe junction, strapped glass bins and axles on the standing crucibles. |
| Amber Archive | Shorter ribs at the bridge, paired cycads, two supports on the ammonite and clusters of blue crystals beside the monolith. |
| Tapestry Heights | A high pair of kites, an uneven row of cloth rolls, thread guides and a tail on the bench kite. |
| Cryptic Castle | A small lantern at the near edge leaves room for the pumpkin gate farther back. Unequal belfries, a second yew, stone sills and claw-like tips on the fire bowls frame the court. |
| Chaos Island | Eroded shelves of different widths, bent sulfur chimneys with dark vents and a stepped collar under each pillar cap. |
| Crazy Gadget | Staggered suspended blocks and tilted rings. The console has a lever, the cartridge has contacts and the yoke has axle caps. |
| Crisis City | Leaning ruins, broken billboard frames, a hanging cable on the folded streetlight and red hydrant caps. |

## Landmarks and motion

[All 51 landmarks at the same scale](landmark-roles.png) show the three fixed choices per Zone. The first two occupy roughly three cells by one. The third fits a circular footprint about 1.6 cells across. The eleven newer sets use [shared mounting code](../../scripts/decor/landmark_setting.gd) and each Zone’s own finishes and companion props. Only placed landmarks receive these adjustments. Districts can reuse the original full-size models.

The [motion controller](../../scripts/theme_motion/controller.gd) drives the local pivots. It derives poses from elapsed time and the rest transform so repeated seeks land on the same frame. The Static setting holds the zero-time pose. The five original comparison themes keep their candidate choices. Egg Fleet, Emerald Coast and Space Colony ARK use the same controller for native movement.

## Review notes

The review build covered nine Prototype Acts and seven Endless layouts across 17 Zones. The [disk audit](../../tests/endless_bake_audit.gd) passed for 153 Prototype and 119 Endless variants. The [editor footprint comparison](../../tests/decor_footprint_regression.gd) matched 215 variants. The [Endless crossfade test](../../tests/theme_motion_endless.gd) loaded six Acts in two Zones without fallback builds. It released both controllers and produced the [known exit warning](../ENDLESS_MODE.md) for two native objects.

The wide camera caught a second full-size pumpkin gate covering the bridge and chapel in Cryptic Castle. The smaller edge lantern now leaves both visible. The open water between Emerald Coast’s islands and the empty space around the ARK satellites keep those two backgrounds especially easy to separate from the table. On pale sand the ring shadows carry much of the contrast. Egg Fleet has the busiest right edge, where the red hulls echo the rail.

These views cover two positions in one Act. For a playtest, follow a fast shot across the sand, skim the outside rail on Egg Fleet and watch one Zone transition. The fixed views do not measure performance or flipper timing.
