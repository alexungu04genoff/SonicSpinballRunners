# Zone art review

[Priorities](README.md) · [Act review](acts.md) · [Scenery assignments](assignments.csv)

Each pair shows the same two views of the review Act. The left image holds the Ball at launch. The right moves only the camera to the upper island. Open a model sheet for the front three-quarter views. Models are framed individually, so compare shapes here and scale in the game frames. The floor links point to source files whose pixels matched the loaded bake.

**First** marks the opening art pass. **Refine** identifies a local follow-up. **Keep** marks a reference design with a small optional experiment. All changes below are proposals.

[Green Hill](#green-hill) · [Casino Night](#casino-night) · [Ice Cap](#ice-cap) · [Rooftop Run](#rooftop-run) · [Aquarium Park](#aquarium-park) · [Egg Fleet](#egg-fleet) · [Emerald Coast](#emerald-coast) · [Space Colony ARK](#space-colony-ark) · [Stardust Speedway](#stardust-speedway) · [Meridian Garden](#meridian-garden) · [Prism Foundry](#prism-foundry) · [Amber Archive](#amber-archive) · [Tapestry Heights](#tapestry-heights) · [Cryptic Castle](#cryptic-castle) · [Chaos Island](#chaos-island) · [Crazy Gadget](#crazy-gadget) · [Crisis City](#crisis-city)

## Green Hill

**Keep · Sunflowers and rock silhouettes**

[Model sheet · 13](models/green_hill.jpg) · [Prop code](../../scripts/decor/green_hill_decor.gd) · [Zone code](../../scripts/themes/green_hill_theme.gd) · [Floor · 1A.png](../../assets/textures/dreamcast/green_hill/selected/1A.png)

![Green Hill at launch and at the upper island](zones/green_hill.jpg)

Striped grass and checker cliffs already separate the floor from the drop. The sunflower and loop establish a clear sense of scale. Look at [Secret Entry](acts.md#secret-entry) for the weak angle. Several blooms on the left shelf narrow to sticks. The three rock sizes share the same rounded, grey profile.

Keep the eight petals on the [sunflower](../../scripts/themes/green_hill_theme.gd#L317). Cup them forward, tilt the head up at the stem and vary the lean across `flower_patch`. One broken shoulder on `tall_rock` would separate it from `medium_rock`. Leave the grass tile alone.

**Check** · At the Secret Entry serve, count recognisable flowers on the left without zooming. Keep the centre clear of yellow dots.

## Casino Night

**Keep · Side faces of the reels**

[Model sheet · 13](models/casino_night.jpg) · [Prop code](../../scripts/decor/casino_night_decor.gd) · [Zone code](../../scripts/themes/casino_night_theme.gd) · [Floor · floor.png](../../assets/textures/dreamcast/casino_night/floor.png)

![Casino Night at launch and at the upper island](zones/casino_night.jpg)

The low-contrast club pattern lets the playing cards carry the route. The reels and stars look great from the front. At the serve the palace shows a stack of flat roofs, and in the upper view the pylon shows only two small diamond accents.

Carry the illuminated reel trim around one corner of `jackpot_palace` and `reel_tower`. Give the roof one stepped marquee profile. Keep the brightest white rectangles exclusive to the [card lane](../../assets/textures/dreamcast/casino_night/selected/FourAces.png).

**Check** · Check the palace from the side with bloom on. Its silhouette should say casino before the small symbols resolve.

## Ice Cap

**First · The white streaks across the ice**

[Model sheet · 13](models/ice_cap.jpg) · [Prop code](../../scripts/decor/ice_cap_decor.gd) · [Zone code](../../scripts/themes/ice_cap_theme.gd) · [Floor · 1A.png](../../assets/textures/dreamcast/ice_cap/selected/1A.png)

![Ice Cap at launch and at the upper island](zones/ice_cap.jpg)

At the serve, the biggest white streak leads diagonally across the ring path. The crystal wall underneath repeats bright chips at a much smaller scale. The ribbed ramp, blue bumpers and snow-covered firs already have good silhouettes.

Try a two-value blue floor with one broken white snow bank per repeat. Save the sharp whites for [5A on the high ledges](../../assets/textures/dreamcast/ice_cap/selected/5A.png). Group the bright pieces of [9A on the cliff](../../assets/textures/dreamcast/ice_cap/selected/9A.png) into longer strata. If relief still outlines the old marks, align its maps with the new shapes.

The [terrain painting shader](../../experiments/terrain_detail/paint.gdshader#L34) draws both snowfields. Limit the first trial to `surface == 0`. Its `snowline` sets the boundary between blue and white. Test that boundary independently of the fine ridges. Keep the 1024-pixel source and existing repeat so close views still work.

**Check** · Squint at the left frame. The first diagonal you follow should be the ring run. Compare the same shot with only the floor changed before touching the wall.

## Rooftop Run

**Refine · Paving and tiny street furniture**

[Model sheet · 12](models/rooftop_run.jpg) · [Prop code](../../scripts/decor/rooftop_run_decor.gd) · [Zone code](../../scripts/themes/rooftop_run_theme.gd) · [Floor · 1A.png](../../assets/textures/dreamcast/rooftop_run/approved/1A.png)

![Rooftop Run at launch and at the upper island](zones/rooftop_run.jpg)

The clock, striped awning and terracotta curve sell the town. Every pale street brick has a dark lower edge. At the wide camera those repeated marks compete with the gold rings. The small red pennant looks like a rigid sign.

Try a lighter joint on the [paving guide](../../assets/textures/rooftop_run/approved/1A.png). The [stone pass](../../experiments/dreamcast_texture_pass/albedo.gdshader#L120) is shared, so keep the experiment local to this tile. Cut a swallowtail into `festival_pennant` and reuse a single cream stripe from `cafe_awning`. Let the urn flowers overlap the rim in one hanging clump.

**Check** · Keep the clock face, roof edge and playable lane distinct in the serving corner. Check the pennant at actual play scale.

## Aquarium Park

**Refine · Fish visible through glass**

[Model sheet · 13](models/aquarium_park.jpg) · [Prop code](../../scripts/decor/aquarium_park_decor.gd) · [Zone code](../../scripts/themes/aquarium_park_theme.gd) · [Floor · 1-mixed-floor.png](../../assets/textures/dreamcast/aquarium_park/selected/1-mixed-floor.png)

![Aquarium Park at launch and at the upper island](zones/aquarium_park.jpg)

The crossing blue tiles, red columns and tiered roof make an excellent colour family. Compare the round reef tank in the upper shot with its model plate. The frame and blue glass survive while the fish almost disappear.

Offset two fish in height in `reef_aquarium`. Give one a bent body, forked tail and one vermilion patch. Carry that patch through `koi_display` and the fish beneath `lantern_palace`. Test the patch through glass before adjusting transparency.

**Check** · At the upper angle a player should be able to pick out a fish against the blue water. Preserve the lanterns as the primary light.

## Egg Fleet

**First · The reverse side of the engines**

[Model sheet · 12](models/egg_fleet.jpg) · [Prop code](../../scripts/decor/egg_fleet_decor.gd) · [Zone code](../../scripts/themes/egg_fleet_theme.gd) · [Floor · 1B.png](../../assets/textures/dreamcast/egg_fleet/selected/1B.png)

![Egg Fleet at launch and at the upper island](zones/egg_fleet.jpg)

The upper island has two red barrels. Open the model plate and look at the same `twin_engines` from the front. The six blades are already there. `engine_pod` feeds the single, twin, gantry and ring designs, which together account for 38 of the 211 assignments.

Try one dark recessed rear opening with a pale collar and a short stripe over the top of `engine_pod`. Leave the front fan and the clean blue plating intact. Test the existing 135° placement first. Rotating that shared slot would also turn the other Zones’ props.

**Check** · Look for a pair of engines from both directions without doubling the blade geometry. Recheck the background ships, which reuse the same design.

## Emerald Coast

**First · The arch seen end-on and the rock face**

[Model sheet · 9](models/emerald_coast.jpg) · [Prop code](../../scripts/decor/emerald_coast_decor.gd) · [Zone code](../../scripts/themes/emerald_coast_theme.gd) · [Floor · 1A.png](../../experiments/emerald_coast_texture_choices/swatches/1A.png)

![Emerald Coast at launch and at the upper island](zones/emerald_coast.jpg)

The red flag, timber deck and blue water read immediately. At the serve, the sea arch appears as a solid green-topped block. The repeated dark diagonal marks on both the cliff and the arch make their surfaces merge.

Cut an asymmetric notch into one leg of `sea_arch` and step the grass cap so its profile works from the end. Paint two broad bedding planes and a cool lower band into [rock swatch 3A](../../experiments/emerald_coast_texture_choices/swatches/3A.png). Keep the timber and umbrella colours.

**Check** · Compare the shot with the prop plate. The opening should remain clear from the front, and the side should have an unmistakable sea-worn profile. Check every other use of 3A.

## Space Colony ARK

**First · An orbital landmark kit**

Empty scenery pool · [Zone code](../../scripts/themes/space_colony_ark_theme.gd) · [Floor · 1A.png](../../assets/textures/space_colony_ark/1A.png)

![Space Colony ARK at launch and at the upper island](zones/space_colony_ark.jpg)

[Earth](../../assets/textures/space_colony_ark/11B.png) makes the serve memorable. Move up the table and the island is bare. The Zone implements `create_decor()` with an empty `DecorSkin`. All 211 authored slots resolve to no scenery here. The space in the lane is worth keeping.

Prototype four pieces with the existing alloy and [amber](../../assets/textures/space_colony_ark/6A.png) and [cyan](../../assets/textures/space_colony_ark/8B.png) lenses. Start with a low hatch latch, a hooded beacon, a forked docking arm and a split orbital collar with a large opening. Prove the collar on one island before filling out landmark roles.

**Check** · Hide the planet by moving up the board. The cut-out collar and one amber beacon should be enough to identify the station. Protect the view of Earth at the serve.

## Stardust Speedway

**Keep · Brass pipe silhouettes**

[Model sheet · 13](models/stardust_speedway.jpg) · [Prop code](../../scripts/decor/stardust_speedway_decor.gd) · [Zone code](../../scripts/themes/stardust_speedway_theme.gd) · [Floor · 1A.png](../../assets/textures/stardust_speedway/1A.png)

![Stardust Speedway at launch and at the upper island](zones/stardust_speedway.jpg)

One of the best references for the whole game. A dark floor, narrow brass joints and a teal running surface leave space around the rings. The organ spire and street lamps hold up even from the side. In the upper shot the four pipes read almost as a railing.

Protect the quiet deck. Stagger the tops of `return_manifold` into a rising scale and flare one opening toward the camera. Keep the existing brass so the pipes still belong to `organ_spire` and `bass_horn`.

**Check** · Cover the buildings in the launch shot. The instrument rhythm should survive on the island alone.

## Meridian Garden

**Refine · Pedestals and planting**

[Model sheet · 13](models/meridian_garden.jpg) · [Prop code](../../scripts/decor/meridian_garden_decor.gd) · [Zone code](../../scripts/themes/meridian_garden_theme.gd) · [Floor · 1B.png](../../assets/textures/meridian_garden/1B.png)

![Meridian Garden at launch and at the upper island](zones/meridian_garden.jpg)

The fan paving ties nicely to the clock markings. The serve has a fine silhouette of nested orbits. Compare the bases of `sundial`, `fern_coil`, `hourflower` and `root_pillar`. The repeated pale plinth makes the garden look like a collection of exhibits.

Keep the cut-stone base on the dial. Grow `fern_coil` from a low asymmetric leaf bed and let the root on `root_pillar` split around a chipped corner. Reuse the copper curl as the shape of the new shoots.

**Check** · From above, distinguish the garden pieces from the clock instruments by their footprints alone.

## Prism Foundry

**Keep · Glass in the small workshop props**

[Model sheet · 13](models/prism_foundry.jpg) · [Prop code](../../scripts/decor/prism_foundry_decor.gd) · [Zone code](../../scripts/themes/prism_foundry_theme.gd) · [Floor · 1B.png](../../assets/textures/prism_foundry/1B.png)

![Prism Foundry at launch and at the upper island](zones/prism_foundry.jpg)

The dome, windows and floor diamonds share the same colours. This is a strong example of a set designed together. The upper bridge and the `cooling_basin` on the model sheet look like trays when the glass collapses to a thin stripe. The [ribbon is on a single panel](../../scripts/decor/prism_foundry_decor.gd).

Give `ribbon_bridge` a single broad twist with one bright edge. Repeat that curl as a half-formed piece of glass on `blowing_bench`. Keep the flat blue floor and the glasshouse window pattern.

**Check** · The manufactured glass should be identifiable from above even when the dome is out of frame.

## Amber Archive

**First · The side of the amber and the fallen trunk**

[Model sheet · 13](models/amber_archive.jpg) · [Prop code](../../scripts/decor/amber_archive_decor.gd) · [Zone code](../../scripts/themes/amber_archive_theme.gd) · [Floor · 1A.png](../../assets/textures/amber_archive/1A.png)

![Amber Archive at launch and at the upper island](zones/amber_archive.jpg)

Compare the plate with the serving corner. The insect in the amber disappears into a flat orange edge. `_monolith()` starts with the same `_display()` at double size. The upper island shows a straight brown log. It takes the front view to recognise either specimen.

Keep the small mounted specimen. Split `amber_monolith` into two uneven tilted planes around a dark inclusion, carrying the [amber artwork](../../assets/textures/amber_archive/10A.png) onto the turn. Cut a wedge out of `petrified_trunk` to expose a pale mineral centre with two chunky rings.

**Check** · Check the 270° side and the upper angle. Aim for a readable shard and a petrified cross-section with the sandy floor untouched.

## Tapestry Heights

**Refine · Loom cloth and floor inlays**

[Model sheet · 13](models/tapestry_heights.jpg) · [Prop code](../../scripts/decor/tapestry_heights_decor.gd) · [Zone code](../../scripts/themes/tapestry_heights_theme.gd) · [Floor · 1A.png](../../assets/textures/tapestry_heights/1A.png)

![Tapestry Heights at launch and at the upper island](zones/tapestry_heights.jpg)

Purple diamonds on the ramp, saffron weft and the cream ground make a coherent textile world. Several full-strength flower motifs crowd the bumpers at the serve. On the sheet, the master loom and treadle loom have nearly identical rectangular silhouettes.

Let one corner of the cloth on `master_loom` billow diagonally over the frame. Repeat its hem on the drying rack. Try less contrast on [1A-inlay](../../assets/textures/tapestry_heights/1A-inlay.png) before changing the [layout shader](../../scripts/themes/tapestry_floor.gdshader).

**Check** · Pick out the star bumpers before the embroidered flowers. Keep the strongest diamonds on the raised route.

## Cryptic Castle

**Refine · Tower crowns at play height**

[Model sheet · 13](models/cryptic_castle.jpg) · [Prop code](../../scripts/decor/cryptic_castle_decor.gd) · [Zone code](../../scripts/themes/cryptic_castle_theme.gd) · [Floor · 1A.png](../../assets/textures/cryptic_castle/1A.png)

![Cryptic Castle at launch and at the upper island](zones/cryptic_castle.jpg)

The violet windows and amber pin lights on stone make this distinct from the other masonry stages. At the serve most of the watchfire sits above the frame. The remaining olive cylinder could belong to either tower.

Echo the bent shape of `thorn_lantern` lower on `watchfire_belfry` with one hanging cage and a narrow pointed opening. Leave `lantern_keep` broad and square at the shoulder. Keep [the luminous trim](../../assets/textures/cryptic_castle/6B-emission.png) thin.

**Check** · Crop the towers at the same height as the serve. Their lower halves should still tell them apart.

## Chaos Island

**Refine · The vault’s edge and the spiral**

[Model sheet · 13](models/chaos_island.jpg) · [Prop code](../../scripts/decor/chaos_island_decor.gd) · [Zone code](../../scripts/themes/chaos_island_theme.gd) · [Floor · rope_basalt.png](../../assets/textures/chaos_island/rope_basalt.png)

![Chaos Island at launch and at the upper island](zones/chaos_island.jpg)

The warm rings are clear on cool basalt. Most of the red eye disappears from the side at launch. In the upper view `corkscrew_platform` and the nearby circular opening project as two similar dark rings.

Extend the coloured recess on `red_eye_vault` around one broken cheek so a thin red crescent survives at the side. Emphasise the climb of the spiral with a pale leading edge and one chipped terminal. Keep the cyan route stripe exclusive to the ramp in this view.

**Check** · Check the silhouette beside the circular opening at `(340, 280)`. One should rise visibly while the other stays flat.

## Crazy Gadget

**Refine · Directional signs and loose blocks**

[Model sheet · 13](models/crazy_gadget.jpg) · [Prop code](../../scripts/decor/crazy_gadget_decor.gd) · [Zone code](../../scripts/themes/crazy_gadget_theme.gd) · [Floor · deck.png](../../assets/textures/crazy_gadget/deck.png)

![Crazy Gadget at launch and at the upper island](zones/crazy_gadget.jpg)

The red, yellow and green blocks read instantly on the pale deck. The little illuminated arrow beside the launch lane looks actionable. On the plate, `vector_switch` and `axis_indicator` share nearly the same sign. The smaller variant alone occupies 40 of 211 slots.

Keep a single arrow on the taller instrument. Recess the small one into a sideways pivot with a split-circle dial. Give the outside elbow of `elbow_stack` one dark corner socket so the stack looks connected.

**Check** · Run GateDash and Secret Entry back to back in this Zone. Check whether a player can distinguish the working boost arrows from scenery during a pass. This is a readability risk to test.

## Crisis City

**Refine · The storefront’s back and the taxi**

[Model sheet · 13](models/crisis_city.jpg) · [Prop code](../../scripts/decor/crisis_city_decor.gd) · [Zone code](../../scripts/themes/crisis_city_theme.gd) · [Floor · avenue.png](../../assets/textures/crisis_city/avenue.png)

![Crisis City at launch and at the upper island](zones/crisis_city.jpg)

The tower’s orange window cuts and the quiet cracked road sell the heat. In the upper view the collapsed shop becomes a dark ladder. The cab is a much stronger local cue than the tiny roadside signs. The `detour_sign` alone occupies 45 slots.

Wrap a broken cream fascia and a hanging panel around `collapsed_storefront`. Give `abandoned_taxi` a bigger yellow roof light and a single dark door stripe. Retain the restrained [road cracks](../../assets/textures/crisis_city/avenue.png) and the broken skyline.

**Check** · Check that the shop still reads from its rear quarter. Keep the sharpest orange shapes in the burning windows, away from moving targets.
