# Dreamcast art audit

**14 December 2026** · [17 Zone reviews](zones.md) · [9 Prototype Acts and 7 Endless layouts](acts.md) · [Scenery counts by model](assignments.csv)

The [model pass](models.md) lists 63 scenery variants across all 17 Zones and the shared pinball hardware. The [December 18 follow-up](scenery.md) covers the backgrounds, additional models, landmark sizes and motion. The original images and counts below remain the baseline.

**Follow-up** · All five experiments below are implemented. Compare [Egg Fleet and Ice Cap](benchmark.jpg) and [Amber Archive, Emerald Coast and Space Colony ARK](landmarks.jpg). See the [ARK prop sheet](models/orbital-docks.jpg) and [production notes](../THEME_IDENTITY.md#amber-archive-emerald-coast-and-space-colony-ark). The audit, counts and original model sheets retain the pre-polish state for reference.

The [second art pass](../THEME_IDENTITY.md#second-art-pass-across-the-other-twelve-zones) covers the other twelve Zones. The [placement follow-up](acts.md#placement-follow-up) brings the nine Prototype Acts to 214 saved slots and refines the shared ramp supports. These changes and Ice Cap’s new cliff layers await visual review. The suggestions below describe the original audit.

**Start with the back of Egg Fleet’s engines and the snow on Ice Cap.** These are small, testable edits with different payoffs. One restores the identity of a prop when seen from above and behind. The other helps the player see where to go.

Several of the best details already exist. The fans, fossil and arch below are easy to recognise in isolation. From the play camera they turn into red barrels, a gold slab and a grassy block. The insets are the existing front views.

![The Egg Fleet engines, Amber Archive fossil and Emerald Coast sea arch from the game camera with isolated front views inset](angles.jpg)

## First art pass

| Order | Work | Why now | Accept when |
|---|---|---|---|
| 1 | [Egg Fleet](zones.md#egg-fleet) · model | One engine feeds four variants, selected in **38 of 211** slots in this Zone. | The rear collar suggests a turbine from the upper island without extra blades. |
| 2 | [Ice Cap](zones.md#ice-cap) · texture | The broad white streaks run across the cues a player follows. | The ring line and launch lane read first. Snow still reads on the ledge. |
| 3 | [Amber Archive](zones.md#amber-archive) · model and UVs | A doubled display hides the insect when turned sideways. | A split amber silhouette and dark inclusion survive the side view. |
| 4 | [Emerald Coast](zones.md#emerald-coast) · profile and rock tile | The same mottled rock appears on the cliff and the end of the arch. | Daylight and a broken outline separate the arch from the wall. |
| 5 | [Space Colony ARK](zones.md#space-colony-ark) · new scenery | The planet carries the serve. The upper court loses it, and the Zone has **no slot models**. | One open orbital shape identifies the station with the planet out of view. |

The positions above rank the proposed experiments by likely return for the work involved. ARK has the largest gap and the most new work. For a pass confined to the five default Zones, start with **Ice Cap**, then the [Rooftop Run paving](zones.md#rooftop-run) and [Aquarium Park fish](zones.md#aquarium-park).

## What makes the sets feel related

Use [Green Hill](zones.md#green-hill) for silhouette, [Casino Night](zones.md#casino-night) for the separation between ground and route, [Stardust Speedway](zones.md#stardust-speedway) for repeated shapes, and [Prism Foundry](zones.md#prism-foundry) for a shared material palette. Keep the existing Hybrid lighting and faceted geometry. When a base tile needs repainting, check the [offline terrain painter](../../experiments/terrain_detail/generate.gd) and [texture manifest](../../experiments/dreamcast_texture_pass/materials.json) first. Re-running these tools can overwrite a hand-edited output.

- **Design for the top and the turn.** The review Act puts a large model at roughly `(324, 222)` at 135° and a landmark at `(520, 2321)` at 270°. Ten of the 55 large or landmark slots in the nine authored Acts also face more than 90° away from their default front. A radially symmetric prop can handle that. A flat sign needs an edge, roof or back with its own readable shape. Check each local model before changing a shared placement.
- **Give detail a job.** Let the lane carry the sharp arrow, the edge carry the trim and the landmark carry the local symbol. A floor that is already quiet can stay quiet. The swatches below are the active floor albedos at equal preview size. Lighting, relief, world scale and secondary patterns such as Tapestry’s inlays appear in the [paired gameplay shots](zones.md).
- **Repeat a motif with a change of shape.** Stardust turns brass pipes into an organ, horn and skyline. Apply that idea to the two near-identical signs in Crazy Gadget or the two rectangular looms in Tapestry Heights. A changed outline is easier to see at speed than more surface decoration.

![Matched base floor textures for all 17 registered Zones](floors.jpg)

## Where placement matters more

[GateDash, RampMania and DropTarget-SW-SP-DT](acts.md#prototype) have **zero saved scenery slots**. A new prop kit alone will leave them unchanged. Try one off-lane anchor on a spare shelf, or keep the negative space if it helps a mechanic. At the other extreme, Secret Entry and Reverse C Spring contain **108 of 211** slots. Review clusters and gaps there before adding anything. These are composition suggestions. Keep the collision shapes and physics intact.

## Evidence and limits

- Reviewed the [registered roster](../../scripts/themes/theme_roster.gd) at `a8daa33`. The [production capture](../PRODUCTION_APPEARANCE.md) used the same [review Act](../../data/acts/Experiments/atmosphere_review.tres) for all 17 Zones, seed 18, Default atmosphere, zoom 1.3, production Retro, Forward+ Vulkan and 4× MSAA. The 1440 × 1000 frames contain a 692 × 480 game view. The camera targets were the serve and `(340, 280)`. JPEG plates are reduced for review. Enemy appearances and water patterns varied between repeat captures, so compare the terrain, models and framing.
- Checked **50 views** in total. The 34 Zone frames isolate materials and silhouette. The other 16 frame every supported layout individually in Green Hill. The seven Endless files were loaded as single Acts through the same Prototype fixture. This covers the default look and serve composition. Other atmospheres, every Zone–Act pairing, movement and streaming transitions remain outside these stills.
- Each camera set returned **285 source texture matches**, including ten for Emerald Coast. Every linked floor tile matched pixels in the runtime bake. The [capture fixture](../../tests/prototype_appearance_fixture.gd) now checks the active Emerald Coast swatch directory. All other art paths, the renderer and the game are unchanged. The assessment concerns visible repetition, legibility and art direction. It makes no claim about how the assets were produced.
- The [model sheets](zones.md) show **202 distinct Zone and variant pairs** across 16 populated pools, framed independently under each Zone’s environment. They cover slot models only. The [CSV](assignments.csv) counts each saved Prototype slot once per Zone using the Act’s decor seed and [slot resolver](../../scripts/decor/decor_skin.gd). It measures potential reuse before runtime placement checks or camera culling. Empty ARK has a zero row. Slot angles use saved rotation modulo 360°, measured against the model’s reference axis.

## Review the first edit

1. Hold the camera, Default atmosphere and Retro settings fixed. Change only the engine rear or only the floor. Compare at the actual game-view size.
2. Check both angles. Cover the background and see if the Zone still reads. Check the Ball, ring line, ramp entrance and flippers before judging fine detail.
3. After the stills pass, play one fast crossing in Prototype. Re-bake and play Endless for motion, repeats and transitions. Keep any changes within the [theme](../THEME_IDENTITY.md) and [geometry](../GEOMETRIC_DENSITY.md) guidelines.
