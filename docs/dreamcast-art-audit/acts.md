# Act composition review

[Priorities](README.md) · [Zone art](zones.md) · [Assignments by model](assignments.csv)

Green Hill is held constant to show how the layout changes the shot. Each image shows the serve, with published default lighting and production Retro. The notes describe potential art edits. Leave traversal, physics and gameplay placement intact.

## Placement follow-up

The current nine Acts have **214 scenery slots**, including **70 fixed choices**. The images, table and [model assignments](assignments.csv) below record the original 211-slot audit.

| Layout | Scenery changes |
|---|---|
| GateDash and DropTarget-SW-SP-DT | One low accent on the right step of GateDash and a pair on the outer bank of DropTarget. The three new slots use fixed small variants. |
| First Try Smooth Decor and Secret Entry | In both source sets, the two close accents below the loop leave a gap before the pebble. The left shelf in Secret Entry now has two groups with a longer break between them. |
| Third Complex | Two pairs of stones on the far edge of the Endless layout frame the gap at the bridge. |
| RampMania | Paired posts have broader caps that follow the pitch of the deck. Both layouts keep the space below the bend clear of scenery slots. |
| Reverse C Spring and Clover Scoop | Green Hill’s rocks shade into a cooler foot and its sunflowers face up. Both use the existing placements. |

SpringUp keeps its original tuft size and clearance. Sunbell Cove keeps all 23 fixed choices. Second Simple remains open. The follow-up changes only presentation and has no new gameplay captures.

## Prototype

At the time of the audit, the nine [authored Acts](../../data/acts/Authored) had **211** saved scenery slots. Three had none, and two accounted for just over half of the total. These counts describe authored placement opportunities. A slot can be outside the camera, be skipped or resolve differently by Zone.

| Act | Small | Medium | Big | Landmark | Total | Fixed |
|---|---:|---:|---:|---:|---:|---:|
| [Clover Scoop](#clover-scoop) | 3 | 2 | 2 | 0 | 7 | 2 |
| [DropTarget-SW-SP-DT](#droptarget-sw-sp-dt) | 0 | 0 | 0 | 0 | 0 | 0 |
| [First Try Smooth Decor](#first-try-smooth-decor) | 17 | 4 | 5 | 3 | 29 | 5 |
| [GateDash](#gatedash) | 0 | 0 | 0 | 0 | 0 | 0 |
| [RampMania](#rampmania) | 0 | 0 | 0 | 0 | 0 | 0 |
| [Reverse C Spring](#reverse-c-spring) | 25 | 5 | 14 | 4 | 48 | 19 |
| [Secret Entry](#secret-entry) | 36 | 11 | 10 | 3 | 60 | 13 |
| [SpringUp](#springup) | 27 | 9 | 6 | 2 | 44 | 5 |
| [Sunbell Cove](#sunbell-cove) | 7 | 10 | 5 | 1 | 23 | 23 |
| **All** | **115** | **41** | **42** | **13** | **211** | **67** |

The fixed column is part of the total. A fixed slot chooses an index within a size and placement pool. It can pick different props in different Zones. The [resolver](../../scripts/decor/decor_skin.gd) reserves the third, circular landmark for fixed choices. The [Sunbell Cove sidecar](../../data/acts/Authored/Sunbell%20Cove.scenery.cfg) also has Green Hill settings. The counts here use the saved slots, before any runtime scenery settings.

### Clover Scoop

Keep the checker-sided loop framing the top. The lone flower on the right shelf draws the eye across this tiny court. Improve that one flower’s tilt and leave the centre open.

[![Clover Scoop in Green Hill](acts/clover-scoop.jpg)](acts/clover-scoop.jpg)

### DropTarget-SW-SP-DT

The rings, kickers and flippers fill the middle. If the empty right bank needs a local cue, try one low cluster on its **outside** bend. This Act is also a useful test of whether the terrain can identify a Zone on its own.

[![DropTarget-SW-SP-DT in Green Hill](acts/droptarget-sw-sp-dt.jpg)](acts/droptarget-sw-sp-dt.jpg)

### First Try Smooth Decor

The loop anchors the right edge, but the flower, tuft and pebble are evenly spaced along the ledge. Group two at the foot of the loop and leave a gap before the next accent. Check how a bulky model would sit in that same space.

[![First Try Smooth Decor in Green Hill](acts/first-try-smooth-decor.jpg)](acts/first-try-smooth-decor.jpg)

### GateDash

Keep the approach to both boost pads open. Try one low silhouette on a right-hand step near the outer edge. Use a shape without a bright chevron, especially in Crazy Gadget.

[![GateDash in Green Hill](acts/gatedash.jpg)](acts/gatedash.jpg)

### RampMania

The elevated bend and its thin posts carry the composition. Try a stronger joint between the post and deck on the outside of the bend. Leave the space under the ramp clear so the player can follow both heights.

[![RampMania in Green Hill](acts/rampmania.jpg)](acts/rampmania.jpg)

### Reverse C Spring

The left boulder group already balances the curved lane. Vary one shoulder and darken the foot of the cluster. With 18 big or landmark slots, this is a good test of how often the same large outline returns.

[![Reverse C Spring in Green Hill](acts/reverse-c-spring.jpg)](acts/reverse-c-spring.jpg)

### Secret Entry

The densest Act has 36 small slots. In Green Hill, 14 single flowers plus seven patches make the left shelf an immediate test for edge-on petals. Compose a tight group and a gap where the flowers currently trace the edge. Keep the bumper grid clean.

[![Secret Entry in Green Hill](acts/secret-entry.jpg)](acts/secret-entry.jpg)

### SpringUp

The two palms and small figures make the right shelf feel inhabited. The nearest tuft sits very close to the Ball in projection. Check clearance in the lower camera before increasing foliage size.

[![SpringUp in Green Hill](acts/springup.jpg)](acts/springup.jpg)

### Sunbell Cove

The foreground palm, smaller background trees and low flowers are a good example of intentional scale. Keep that rhythm. All 23 choices are fixed. Spot-check a second Zone here, since the seven flower patches translate into seven antenna masts in Egg Fleet.

[![Sunbell Cove in Green Hill](acts/sunbell-cove.jpg)](acts/sunbell-cove.jpg)

## Endless

All seven [Endless sources](../../scripts/endless/endless_plan.gd) were baked and framed individually through the same Prototype camera to isolate the layouts. The five matching names have separate source files. These stills do not evaluate streaming transitions, shuffle order or camera motion.

| Layout | Saved slots | Composition note |
|---|---:|---|
| [Second Simple](acts/endless-second-simple.jpg) | 0 | Open field with no authored props. Use the exposed checker wall and the meeting of the two turf heights to judge whether edge trim carries the scene. |
| [Third Complex](acts/endless-third-complex.jpg) | 57 | The bridge cuts across the foreground. Of the 57 slots, 42 are small and 18 resolve to the same small rock here. Break the row of stones on the far edge into two groups with a gap at the ramp exit. |
| [First Try Smooth Decor](acts/endless-first-try-smooth-decor.jpg) | 29 | The launch circle and the loop frame the same patch of turf. Keep the thin, quiet gap between those two circles when regrouping the flowers. |
| [RampMania](acts/endless-ramp-mania.jpg) | 0 | The ramp posts are easy to see behind the gate. Try one broader support cap before introducing roadside props. |
| [Reverse C Spring](acts/endless-reverse-c-spring.jpg) | 48 | The launch circle tightens the space beside the left triangles. Keep the rocks on their shelf and judge any wider silhouette against the gate. |
| [Secret Entry](acts/endless-secret-entry.jpg) | 60 | Thin flowers are visible edge-on again. The same sunflower adjustment should improve both layouts without a second asset. |
| [SpringUp](acts/endless-spring-up.jpg) | 44 | The launch circle comes close to a grass tuft on the right. Check its overlap before enlarging the tuft or moving it toward the lane. |

![Seven Endless layouts in stream plan order](endless.jpg)
