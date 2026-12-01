# Lighting consistency review

43 appearances across 13 Zones. The pass covers the canonical Default in each Zone and its approved named atmospheres. 10 records used quantized cast shadows. Both stored tone counts now equal zero throughout the review. The previous native contact treatment was already smooth across these records.

## Reading the comparisons

Each sheet pairs the original on the left with the selected lighting on the right. The upper image shows the classic court and the served Sonic. The lower strip shows a native-pixel crop of the scoring court, centered on the target bank, raised lane and ramp. Open a Zone sheet at full size to inspect the strips.

Cells show previous → final, or one value when equal. A superscript ᶦ marks a previous value inherited from the theme or engine defaults. Elevation is positive above the horizon. The registry stores its negative as `sun_pitch`. Azimuth retains the signed `sun_yaw` convention. [Machine-readable settings](settings.csv).

## Review conditions

Each appearance ran in the baked Prototype on the existing four-court Atmosphere Review Act. The two fixed Wide Pinball views use a 1440 × 1000 window, the production Retro effects, a served Sonic, and weather sampled at four seconds. The isolated desktop profile used its default “Use atmosphere” treatment.

Four captures per view track the original, the two tone fields set to zero with every other value held, the selected settings loaded from the registry, and the same selected frame with native SSAO disabled. The last pair isolates the contribution of contact shading. Directional shadows remain active.

The Space Colony ARK Zone and unapproved drafts are outside the pass. The separately approved Orbital Fleet appearance belongs to Egg Fleet. Stardust Speedway’s five unmarked era studies have no recorded final approval. The review includes its Default.

## Verification and readability

The live Godot registry loaded all 43 selected records. A comparison of the source catalogs preserved all 62 other records byte for byte, including the Space Colony ARK Zone. Every reviewed record retained its name, enabled flag, weight and unrelated appearance values.

In the SSAO-off comparisons, the bank and ramp lose a little depth, while cast shadows and the existing trim continue to describe the lanes. The bright surfaces needed a second look. Lower keys were selected for Casinopolis VIP, Ice Cap, Press Garden in Bloom and Apotos after inspecting higher-angle trials.

Four appearances also ran through the actual OpenGL Compatibility renderer using its automatically selected isolated low-power profile. Ice Cap snow and the VIP gold floor have brighter highlights on this backend, including under their original lighting. The final sun angles reduce the washout seen in the higher-angle trials. Ring tracking on bright floors is the remaining moving-play check. Godot reported its usual screen-space AA availability warning on OpenGL. [Backend comparison](backend-check.jpg).

## Zone sheets

- [Green Hill](green_hill.jpg)
- [Casino Night](casino_night.jpg)
- [Ice Cap](ice_cap.jpg)
- [Rooftop Run](rooftop_run.jpg)
- [Aquarium Park](aquarium_park.jpg)
- [Egg Fleet](egg_fleet.jpg)
- [Emerald Coast](emerald_coast.jpg)
- [Stardust Speedway](stardust_speedway.jpg)
- [Meridian Garden](meridian_garden.jpg)
- [Prism Foundry](prism_foundry.jpg)
- [Amber Archive](amber_archive.jpg)
- [Tapestry Heights](tapestry_heights.jpg)
- [Cryptic Castle](cryptic_castle.jpg)

## Green Hill

![Green Hill original and revised lighting](green_hill.jpg)

| Appearance | Strength × | Radius | Contrast | Cast tones | Contact tones | Opacity | Blur | Elevation ° | Azimuth ° |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Default | 13 → 8.5 | 0.42 → 0.34 | 1.8 → 1.22 | 8 → 0 | 0ᶦ | 0.86 → 0.78 | 3.5 → 2.4 | 48 → 64 | -57 |
| Snow Hill | 13.75 → 7 | 0.48 → 0.34 | 1.75 → 1.13 | 0 | 0 | 0.84 → 0.53 | 6.5 → 5 | 54 → 59 | -38 |
| Sunset Hill | 8ᶦ | 0.42ᶦ → 0.33 | 1.08ᶦ → 1.2 | 0ᶦ | 0ᶦ | 1 → 0.87 | 1.2 → 2.65 | 12 → 23 | -155 → -148 |
| Palmtree Panic · Bad Future | 8ᶦ → 8.75 | 0.42ᶦ → 0.38 | 1.08ᶦ → 1.2 | 5 → 0 | 0ᶦ | 0.82 → 0.48 | 3.5 → 5.1 | 38 → 48 | 66 |
| Moonlit Hill | 8ᶦ → 9 | 0.42ᶦ → 0.3 | 1.08ᶦ → 1.2 | 0ᶦ | 0ᶦ | 0.88 → 0.74 | 3 → 3.3 | 18 → 36 | -155 → -144 |
| Hill Top | 8ᶦ | 0.42ᶦ → 0.34 | 1.08ᶦ → 1.18 | 0ᶦ | 0ᶦ | 0.84 → 0.81 | 2.5 → 2.65 | 42 → 29 | -38 |

- **Default** — The higher coastal sun shortens palm shadows. Smaller contacts separate the red bumper bases from the checker turf.
- **Snow Hill** — Softer light crosses the snow. Reducing the contact radius clears the grey skirts around the icy rocks.
- **Sunset Hill** — The sun still rakes across the orange court. Raising it from 12° keeps the palms’ shadows off more of the Ring lane.
- **Palmtree Panic · Bad Future** — The ash-filled sky casts a softer shadow across the rust floor. Bumper feet carry the strongest local contrast.
- **Moonlit Hill** — A higher moon separates the rock and palms from the dark green lane while the fireflies remain visible.
- **Hill Top** — Low warm light crosses the bright lime terraces. A compact contact at each bumper keeps the blue trim distinct.

## Casino Night

![Casino Night original and revised lighting](casino_night.jpg)

| Appearance | Strength × | Radius | Contrast | Cast tones | Contact tones | Opacity | Blur | Elevation ° | Azimuth ° |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Default | 12.5 → 10 | 0.37 → 0.32 | 2 → 1.26 | 4 → 0 | 0ᶦ | 0.84 → 0.68 | 3 → 2.7 | 53 | 42 |
| Casino Forest | 14 → 9 | 0.45 → 0.3 | 1.9 → 1.16 | 8 → 0 | 0ᶦ | 0.92 → 0.68 | 2.5 → 3.8 | 32 → 42 | 67 → 58 |
| Casinopolis VIP | 12.5 → 11.5 | 0.34 → 0.32 | 1.75 → 1.24 | 4 → 0 | 0ᶦ | 0.84 → 0.66 | 3.5 → 2.5 | 47 → 54 | -39 → -43 |
| Bingo Highway | 8ᶦ → 10.5 | 0.42ᶦ → 0.34 | 1.08ᶦ → 1.23 | 0ᶦ | 0ᶦ | 0.82 → 0.57 | 3.5 → 2.8 | 48 → 70 | -36 |
| Studiopolis Premiere | 8ᶦ → 9 | 0.42ᶦ → 0.31 | 1.08ᶦ → 1.26 | 0ᶦ | 0ᶦ | 0.9 → 0.76 | 1.8 → 2.25 | 38 → 44 | -35 |
| Casino Park | 8ᶦ → 10 | 0.42ᶦ → 0.32 | 1.08ᶦ → 1.2 | 0ᶦ | 0ᶦ | 0.82 → 0.61 | 3.5 → 2.65 | 52 → 71 | -28 |

- **Default** — Compact contact shading grounds the red cabinet feet on the cobalt deck. The marquee still lights the lane from the same side.
- **Casino Forest** — The forest canopy already darkens the green floor. Shorter, softer shadows leave the gold Ring line visible between the posts.
- **Casinopolis VIP** — An oblique overhead key casts a small side shadow beneath the gold Rings. Lowering it from the first trial preserves more gold floor detail on OpenGL.
- **Bingo Highway** — Overhead arcade lighting gives the tower and bright cyan deck a distinct junction. Softer feet suit the magenta rails.
- **Studiopolis Premiere** — A side key keeps the studio tower silhouette on the dark blue stage. Narrow contacts leave room around the pink bumpers.
- **Casino Park** — A high warm key puts short shadows under the posts and preserves the blue bumper faces against the red deck.

## Ice Cap

![Ice Cap original and revised lighting](ice_cap.jpg)

| Appearance | Strength × | Radius | Contrast | Cast tones | Contact tones | Opacity | Blur | Elevation ° | Azimuth ° |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Default | 14.5 → 8.5 | 0.52 → 0.34 | 2.1 → 1.22 | 0 | 0ᶦ | 0.88 → 0.82 | 2.8 → 2.65 | 34 → 37 | -61 |
| Twinkle Snow | 10 → 9 | 0.42 → 0.34 | 1.9 → 1.2 | 0 | 0 | 0.88 → 0.73 | 3.2 → 3.55 | 27 → 36 | 39 |
| White Acropolis | 14 → 8.75 | 0.45 → 0.34 | 1.9 → 1.22 | 0 | 0 | 0.92 → 0.61 | 3 → 4.35 | 37 → 52 | -49 |
| Press Garden in Bloom | 12.75 → 8 | 0.4 → 0.31 | 1.75 → 1.18 | 0 | 0 | 0.84 → 0.76 | 3.5 → 3.05 | 34 → 43 | -59 |
| Cool Edge · Night | 4 → 8.25 | 0.24 → 0.29 | 1.15 → 1.13 | 0 | 0 | 0.86 → 0.68 | 2.8 → 3.15 | 25 → 38 | -40 |

- **Default** — Low polar sunlight keeps fluted snow visible on both renderers. The narrower contact patch lifts the dark blue rim around the arch feet.
- **Twinkle Snow** — The violet night key still comes from the right. Softer crystal shadows leave the middle of the snowfield open.
- **White Acropolis** — Diffuse moonlight gives the snowy base a broad fill. Searchlights remain the strongest moving light on the playfield.
- **Press Garden in Bloom** — Oblique daylight preserves the relief of the white path among the pink trees. The compact contact keeps the bank edges distinct.
- **Cool Edge · Night** — A narrow contact patch grounds the ice blocks on the pale cyan court. The moon shadow ends before the opposite lane.

## Rooftop Run

![Rooftop Run original and revised lighting](rooftop_run.jpg)

| Appearance | Strength × | Radius | Contrast | Cast tones | Contact tones | Opacity | Blur | Elevation ° | Azimuth ° |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Default | 12 → 8.75 | 0.45 → 0.34 | 1.75 → 1.22 | 5 → 0 | 0ᶦ | 0.86 → 0.78 | 3 → 2.7 | 44 → 58 | 54 |
| Apotos · Windmill Isle | 4 → 8 | 0.24 → 0.31 | 1.15 → 1.19 | 5 → 0 | 0 | 0.95 → 0.8 | 1.8 → 2.4 | 36 → 50 | -55 |
| Slatefall | 13.75 → 7.75 | 0.5 → 0.39 | 1.75 → 1.13 | 0 | 0 | 0.35 → 0.3 | 8 → 6.6 | 54 → 62 | -38 |
| Spagonia · Rooftop Run Night | 4 → 8.5 | 0.24 → 0.3 | 1.15 → 1.16 | 5 → 0 | 0 | 0.88 → 0.71 | 2 → 3.55 | 30 → 39 | -55 → -51 |
| Speed Highway | 2 → 8 | 0.24 → 0.28 | 1.15 → 1.13 | 5 → 0 | 0ᶦ | 0.88 → 0.68 | 2 → 3 | 30 → 44 | -55 → -46 |

- **Default** — Afternoon light shows the terracotta roof shapes. Shorter arch shadows leave the cream paving open around the Rings.
- **Apotos · Windmill Isle** — A 50° island sun keeps visible joints in the white stone. Tighter contacts separate the blue gate and the Rings from the paving.
- **Slatefall** — Under the rain, the broad cast stays faint. A smaller contact patch keeps grey stones legible beside the orange verges.
- **Spagonia · Rooftop Run Night** — Shallow contacts pick out the feet of the arch on the blue-grey road. The moon still models the terracotta roofs.
- **Speed Highway** — Compact contacts anchor the gantries between searchlight pools. Lifting the key leaves the cyan edge and the Ball readable.

## Aquarium Park

![Aquarium Park original and revised lighting](aquarium_park.jpg)

| Appearance | Strength × | Radius | Contrast | Cast tones | Contact tones | Opacity | Blur | Elevation ° | Azimuth ° |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Default | 4 | 0.24 → 0.23 | 1.15 → 1.1 | 0 | 0ᶦ | 0.84 → 0.47 | 4 → 4.35 | 44 → 54 | -40 |
| Hydrocity | 4 → 5.25 | 0.24 → 0.25 | 1.15 | 0 | 0ᶦ | 0.84 → 0.54 | 3 → 3.8 | 43 → 49 | -48 |
| Toxic Caves | 4 → 8.25 | 0.24 → 0.28 | 1.15 → 1.19 | 0 | 0ᶦ | 0.9 → 0.66 | 2 → 3.4 | 37 → 52 | 55 |
| Coral Cave | 4 → 4.5 | 0.24 → 0.22 | 1.15 → 1.09 | 0 | 0 | 0.9 → 0.42 | 2.4 → 4.55 | 40 → 52 | -52 |
| Dragon Road · Night | 4 → 8.5 | 0.24 → 0.3 | 1.15 → 1.18 | 0 | 0ᶦ | 0.9 → 0.72 | 2.4 → 3.45 | 34 → 39 | -48 |

- **Default** — The shafts and water caustics carry the light. A faint shadow anchors the red gate without drawing across both colors of paving.
- **Hydrocity** — A slightly stronger contact at the gold columns marks the raised blue causeway under the underwater wash.
- **Toxic Caves** — The green floor already has heavy contrast. A compact cave contact grounds the hardware while the purple perimeter stays legible.
- **Coral Cave** — The softest underwater key suits the violet coral and pale stone. Small fittings retain a narrow contact edge.
- **Dragon Road · Night** — A restrained moon shadow separates gate feet from the slate lane and leaves the warm lanterns prominent.

## Egg Fleet

![Egg Fleet original and revised lighting](egg_fleet.jpg)

| Appearance | Strength × | Radius | Contrast | Cast tones | Contact tones | Opacity | Blur | Elevation ° | Azimuth ° |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Default | 8ᶦ → 9 | 0.42ᶦ → 0.35 | 1.08ᶦ → 1.24 | 0ᶦ | 0ᶦ | 0.8ᶦ → 0.79 | 10ᶦ → 2.6 | 50ᶦ → 62 | -30ᶦ |
| Space Colony ARK · Orbital Fleet | 3 → 9.5 | 0.42ᶦ → 0.3 | 1.08ᶦ → 1.22 | 0ᶦ | 0ᶦ | 0.78 → 0.75 | 2 → 2.4 | 40 → 44 | 35 |
| Flying Battery | 4 → 9 | 0.24 → 0.36 | 1.15 → 1.23 | 0 | 0 | 0.88 → 0.43 | 2 → 4.75 | 38 → 58 | 40 → 42 |
| Final Fortress | 4 → 7.75 | 0.24 → 0.39 | 1.15 → 1.12 | 5 → 0 | 0 | 0.72 → 0.28 | 4 → 6.15 | 34 → 65 | 70 → 65 |
| Wing Fortress | 4 → 9.25 | 0.24 → 0.33 | 1.15 → 1.25 | 0 | 0ᶦ | 0.84 → 0.8 | 2.5 → 2.75 | 37 → 59 | 45 |

- **Default** — The red structures cast short, defined shadows onto the silver tread plate. Their bases read separately from the stamped tread.
- **Space Colony ARK · Orbital Fleet** — A side key separates the blue gun housings and deck from the black sky. Narrower contacts sit under the cylinders.
- **Flying Battery** — Rain softens the cannon shadows on the mauve deck. Contact remains strong enough to show the machinery mounting points.
- **Final Fortress** — Heavy cloud and mist leave a faint cast across the deck. Close contact under the red housings carries their weight.
- **Wing Fortress** — A higher sun shortens the broad dark stripes on the silver deck while leaving a readable side on each brass engine.

## Emerald Coast

![Emerald Coast original and revised lighting](emerald_coast.jpg)

| Appearance | Strength × | Radius | Contrast | Cast tones | Contact tones | Opacity | Blur | Elevation ° | Azimuth ° |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Default | 8ᶦ → 8.25 | 0.42ᶦ → 0.32 | 1.08ᶦ → 1.18 | 0ᶦ | 0ᶦ | 0.8ᶦ → 0.78 | 10ᶦ → 2.7 | 55ᶦ → 57 | -38ᶦ → -35 |
| Kronos · Misty Coast | 8ᶦ → 7.75 | 0.42ᶦ → 0.39 | 1.08ᶦ → 1.16 | 0ᶦ | 0ᶦ | 0.55 → 0.33 | 8 → 5.75 | 38 → 58 | -48 |
| Dusty Desert · Quicksand Ruins | 8ᶦ → 8.75 | 0.42ᶦ → 0.33 | 1.08ᶦ → 1.24 | 0ᶦ | 0ᶦ | 0.78 → 0.81 | 3 → 2.65 | 42 → 55 | -36 → -43 |
| Misty Lake · Morning Ruins | 8ᶦ → 7 | 0.42ᶦ → 0.34 | 1.08ᶦ → 1.13 | 0ᶦ | 0ᶦ | 0.45 → 0.37 | 7 → 5.65 | 25 → 28 | 38 |
| Burning Angel Island | 8ᶦ | 0.42ᶦ → 0.34 | 1.08ᶦ → 1.2 | 0ᶦ | 0ᶦ | 0.78 → 0.72 | 3.5 → 3.8 | 24 → 27 | -55 → -60 |

- **Default** — A defined coastal sun grounds the awnings on the sand. The shadow falls beside the sunlit Ring route.
- **Kronos · Misty Coast** — A diffuse cast under the low cloud keeps the ruins soft. Local contact separates the grey footings from the olive turf.
- **Dusty Desert · Quicksand Ruins** — A compact, firm shadow gives the sandy columns depth against the sand-colored floor and surrounding quicksand.
- **Misty Lake · Morning Ruins** — Low morning light survives the mist as a pale directional shape. Narrow contacts keep the bank feet visible through the haze.
- **Burning Angel Island** — Low red light still cuts across the charred palms. Slightly softer cast edges suit the veiling ash over the court.

## Stardust Speedway

![Stardust Speedway original and revised lighting](stardust_speedway.jpg)

| Appearance | Strength × | Radius | Contrast | Cast tones | Contact tones | Opacity | Blur | Elevation ° | Azimuth ° |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Default | 8ᶦ → 10 | 0.42ᶦ → 0.32 | 1.08ᶦ → 1.24 | 0ᶦ | 0ᶦ | 0.8ᶦ → 0.75 | 10ᶦ → 2.95 | 50ᶦ → 43 | -30ᶦ → -34 |

- **Default** — A side key separates the organ pipes from the indigo paving. Firmer shadows at the posts leave the amber lamps and searchlights prominent.

## Meridian Garden

![Meridian Garden original and revised lighting](meridian_garden.jpg)

| Appearance | Strength × | Radius | Contrast | Cast tones | Contact tones | Opacity | Blur | Elevation ° | Azimuth ° |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Default | 8ᶦ | 0.42ᶦ → 0.33 | 1.08ᶦ → 1.18 | 0ᶦ | 0ᶦ | 0.8ᶦ → 0.74 | 10ᶦ → 2.85 | 50ᶦ → 56 | -30ᶦ → -39 |

- **Default** — The observatory instruments cast short diagonal shadows. Restrained contact preserves the fan-cut pattern in the pale limestone.

## Prism Foundry

![Prism Foundry original and revised lighting](prism_foundry.jpg)

| Appearance | Strength × | Radius | Contrast | Cast tones | Contact tones | Opacity | Blur | Elevation ° | Azimuth ° |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Default | 8ᶦ → 12 | 0.42ᶦ → 0.36 | 1.08ᶦ → 1.27 | 0ᶦ | 0ᶦ | 0.8ᶦ → 0.59 | 10ᶦ → 3.2 | 50ᶦ → 72 | -30ᶦ → -36 |

- **Default** — A high works light puts contact depth beneath the kiln housings and glass supports. Short cast shadows keep the octagonal floor pattern visible.

## Amber Archive

![Amber Archive original and revised lighting](amber_archive.jpg)

| Appearance | Strength × | Radius | Contrast | Cast tones | Contact tones | Opacity | Blur | Elevation ° | Azimuth ° |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Default | 8ᶦ → 9 | 0.42ᶦ → 0.34 | 1.08ᶦ → 1.21 | 0ᶦ | 0ᶦ | 0.8ᶦ → 0.77 | 10ᶦ → 2.65 | 50ᶦ → 53 | -30ᶦ → -43 |

- **Default** — Side light gives the excavation ledges and specimen plinths depth. The angle keeps the pale paving and gold Ring trail distinct.

## Tapestry Heights

![Tapestry Heights original and revised lighting](tapestry_heights.jpg)

| Appearance | Strength × | Radius | Contrast | Cast tones | Contact tones | Opacity | Blur | Elevation ° | Azimuth ° |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Default | 8ᶦ → 8.5 | 0.42ᶦ → 0.3 | 1.08ᶦ → 1.22 | 0ᶦ | 0ᶦ | 0.8ᶦ → 0.78 | 10ᶦ → 2.95 | 50ᶦ → 44 | -30ᶦ → -46 |

- **Default** — Slanting mountain light preserves the cream weave around the flower panels. Small contacts anchor the loom and posts beside the patterned banks.

## Cryptic Castle

![Cryptic Castle original and revised lighting](cryptic_castle.jpg)

| Appearance | Strength × | Radius | Contrast | Cast tones | Contact tones | Opacity | Blur | Elevation ° | Azimuth ° |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Default | 8ᶦ → 10.5 | 0.42ᶦ → 0.35 | 1.08ᶦ → 1.27 | 0ᶦ | 0ᶦ | 0.8ᶦ → 0.77 | 10ᶦ → 3.35 | 50ᶦ → 39 | -30ᶦ → -41 |

- **Default** — The lower key gives the parapets and gate a diagonal silhouette. Compact shade at their bases preserves the pale courtyard flags and Ring line.
