# Geometry for the play camera

[Camera studies](geometry-study/index.html) · [17 Zones](geometry-study/index.html#zones) · [Prop library](geometry-study/index.html#library) · [Motion](geometry-study/index.html#motion)

Open the local HTML in a browser with its media directory alongside it. The December 19, 2026 study covers the 17 themes and 19 authored layouts available at `fba5e6fa`. It includes Space Colony ARK as it appeared then. Character and gameplay work can continue independently of this snapshot.

## What earns geometry

Pick one landmark, one repeating shape and a route color. In Rooftop Run the clock carries the skyline, the roof pitch repeats and a green curb marks the stone court. Give the Ball, Rings and live hardware the clearest separation. Keep modern lighting, materials and fog where they explain height or distance.

| Visual role | Starting range in triangles | Where to spend it |
|---|---:|---|
| Tiny filler | 20–120 | A recognizable wedge, leaf fan or 4–6 sided silhouette |
| Ordinary prop | 120–450 | 6–10 sides, distinct profile and one accent |
| Large scenery | 300–900 | Two strong masses that frame a turn or opening |
| Landmark | 700–2,000+ | A dial, roof, arch or defining curve with 16–24 samples if needed |
| Simple interactive unit | 150–800 | 12–16 sides, clear movement, readable approach and emblem |
| Distant fixture | 30–150 | A lit shape and one support |

These are review prompts for complete models. The 51 small designs had a median of 200 triangles before the two garden experiments. A generous silhouette can justify a higher cost. Compare long rails and loops by curvature. Leave physics contours alone.

Use the existing material families. Repeat paving and trim at a scale that survives camera motion. Paint seams, small fasteners and planting texture onto an existing surface. Keep raised rims and real openings when they cast useful shadows. For characters, check the idle, roll and special poses at Ball scale over light, dark and saturated terrain. Prioritize head, shoe and glove outlines and preserve loops needed by bending joints.

## The three trials

| Shared scenery | Before → after, triangles | Before → after, vertex entries | Decision |
|---|---:|---:|---|
| Rooftop Run | 11,940 → 9,156 | 24,079 → 18,647 | Separate groups of far houses. Tilt all four clock faces toward play. |
| Aquarium Park | 109,106 → 64,298 | 143,503 → 83,169 | Keep all 22 bridges. Use six continuous sloped spans and retain the rounded lamp and cap. |
| Meridian Garden | 93,944 → 78,392 | 185,758 → 139,102 | Keep 36 twin groves and all frond tips. Retain the original clustered flowers. |

The foreground Rooftop reference board went from 55,866 to 38,642 triangles. Three grass shells account for 16,688 of the 17,224 saved triangles. The remainder comes from two clocks. Aquarium Park’s 60-triangle lamp was more angular than the 112-triangle version. The latter preserves the round paper outline, although the full serve frame rose from 495 to 516 draw calls. Meridian Garden's 470-triangle herb border lost its flower clusters. The original 954-triangle version remains.

## Before accepting a change

1. Compare one complete prop with its placement count and its most crowded Act. For a backdrop, separate the first use of each mesh resource from the cost of repeats. Count triangle and vertex entries with instance multiplicity. A combined mesh can contain internal repetition.
2. Bake Prototype. Compare First Try Smooth Decor, seed 18, Default, at serve and at the edge. Check 1440 × 1000, native 640 × 480 and a 160 × 120 thumbnail. Use the same lighting, camera, HUD and enemy presentation order. Check motion where a seam, moving part or cutout could flicker.
3. Keep the 2D collision pieces, Ring transforms, gameplay placements and atmosphere definitions unchanged. Check the [production capture workflow](PRODUCTION_APPEARANCE.md) and run the relevant decoration and coverage regressions.
4. Compare submitted primitives, draw calls and timing together. Short GPU samples in the study are descriptive. No sustained frame-rate improvement is established.
