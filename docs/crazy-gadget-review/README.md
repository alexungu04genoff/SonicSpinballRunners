# Crazy Gadget

Crazy Gadget is a selectable *Sonic Adventure 2* laboratory skin for authored Acts. The floor, switches, Rings, flippers, ramps and collision come from the chosen Act. The five base-game Zones retain their default rotation.

## Play

From this worktree on the reviewed two-monitor setup:

```powershell
& '.\Play Act.cmd' -ActPath 'res://data/acts/Experiments/atmosphere_review.tres' -Theme crazy_gadget -Renderer desktop -RenderingDriver d3d12 -GraphicsProfile low -Screen 0 -Position 40,52
```

For the ordinary Act, pass `res://data/acts/Authored/First Try Smooth Decor.tres`. Godot reported screen 0 at virtual origin (0, 0), with the primary display on screen 1. Recheck the layout if the displays move. The Act editor's theme picker also exposes Crazy Gadget. Atmosphere Lab opens the same Review Act and offers six saved appearances. Default is the sole enabled appearance for random selection. [Atmosphere comparison and manual selection](atmospheres/README.md)

## Review frames

| View | What to inspect |
| --- | --- |
| [Classic court](01-classic-court.png) | Serve chute, field emitter and the visible depth of the lower laboratory hull |
| [Routing court](02-routing-court.png) | Switch hardware and a stack of enamel modules beside the left lane |
| [Traversal court](03-traversal-court.png) | Rings crossing the ramps and loop, with route-aligned decks and guards |
| [Material detail](04-deck-and-guard.png) | Milled deck plates, recessed indicators and the transition from deck to guard |
| [Orbital range](05-orbital-range.png) | Service bays, suspended test blocks, pressure labs, accelerator ring and planetary limb |
| [First Try Smooth Decor](06-ordinary-act.png) | The ordinary Act at serve with its original slot positions |
| [Complete decor catalog](07-decor-catalog.png) | All 13 entries in editor order, with footprints, heights and triangle counts |
| [Gravity yoke](08-gravity-yoke.png) | Red yoke uprights on the outer edge, beside the red-braced bulkhead |
| [Barrier bay](09-barrier-bay.png) | The service lane beside the red-capped green field gate |
| [Interior comparison](10-interior-comparison.jpg) | The previous and revised serve and traversal courts at matching camera positions |

Gameplay frames use the real Prototype renderer, normal follow camera, production Retro effects and the Low power profile. The detail frame uses inspection zoom. The orbital view uses the overview camera with the HUD hidden. Review positions are held samples. Each capture session loaded one Act recipe and one shared Zone recipe from disk.

## Material and model choices

The lower floor uses jade-gray access plates with offset seams, stamped dog-leg marks and small perforated service covers. Upper walkways use a lighter silver-green enamel. The ramp and loop carry a silver tread between two recessed red-orange strips and green guards. A louvered bulkhead with red-orange glazing appears on the raised walls and exterior hull at different repeat sizes. One neutral block tile supplies five independently tinted enamel finishes.

Eight original tile families each have albedo, structural normal and packed response maps. Red stores roughness, green stores exposed-metal response and blue stores indicator emission. The generator paints registration marks independently from stamp depth. The material shader uses mipmaps and leaves parallax disabled. Emitters, barrier bars and the warp aperture use separate low-emission finishes.

In the first gameplay pass, the broad floor joints competed with small hardware. The final deck uses closer panel spacing, shallower visual contrast at the gasket and finer stamped markings. The exterior field started as individual meshes. Short sectors now instance repeated pieces, with the CPU transform buffers required by the offline baker.

| Slot | Crazy Gadget | Ice Cap | Aquarium Park | Crazy Gadget triangles per entry |
| --- | ---: | ---: | ---: | ---: |
| Small | 3 | 3 | 3 | 60–192 |
| Medium | 4 | 4 | 4 | 72–288 |
| Big | 3 | 3 | 3 | 84–272 |
| Landmark | 3 | 3 | 3 | 168–464 |

The catalog measures the same fixed-index models the authored-slot resolver places. Big props stand 1.20–1.42 cells high. The upright gravity spindle and transfer span fill the first two shared landmark roles. The circular containment well occupies the third, explicitly selectable slot. All 13 models passed a collision-node check.

The near bays follow the Act contour and use the existing scenery density and seed. Bent pressure frames flank red inspection windows and warp sockets. Green barriers sit between red housings on adjacent service platforms. The middle layer repeats four polycube constructions along both sides of the course. The sequence favors red and green and includes a single purple assembly in each nine. Spoke tunnels and faceted accelerator halls connect the far colony against the starfield and planetary limb.

Atmosphere Lab exposes each deck, sill, ledge, ramp guard and structural insert, the five block enamels, machinery, field and core colors, station hull and orbital sky. The shared hardware palette controls the bumper faces, trim, flipper faces and dash indicators.

## Reference basis

The Dreamcast sheet shows silver stamped access plates, honeycomb vents, strip lamps, red inserts and green indicator art. In the warp-tube room, a green arrow sits in a red housing above silver decking with paired red inserts. Red-orange panels sit behind dark diagonal braces. Beyond that room, green light picks out the ceiling rails and pressure walls. Those views guided the interior palette. Purple comes from the suspended test blocks outside. The accelerator halls and planetary limb are original scenery. [Dreamcast stage sheet](https://textures.spriters-resource.com/dreamcast/sonicadventure2/asset/366215/) · [Gravity switch and floor](https://chao-island.com/assets/images/guides/chao-containers/crazy-gadget-2b.jpg) · [Braced wall panels](https://chao-island.com/assets/images/guides/chao-containers/crazy-gadget-2d.jpg) · [Green-lit ceiling and lab](https://chao-island.com/assets/images/guides/chao-containers/crazy-gadget-3a.jpg) · [Exterior block sequence](https://chao-island.com/guides/sonic-adventure-2/lost-chao/sonic/crazy-gadget.html)

Repeatable material, catalog and capture sources live in [the Crazy Gadget experiment](../../experiments/crazy_gadget). The remaining playtest is moving-ball readability on the target laptop. No performance benchmark was run.
