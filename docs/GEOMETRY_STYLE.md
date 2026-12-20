# Geometry for the play camera

[Camera studies](geometry-study/index.html) · [16 Zones](geometry-study/index.html#zones) · [Prop library](geometry-study/index.html#library) · [Motion](geometry-study/index.html#motion)

Open the archived HTML with its media directory alongside it. That study covers 19 authored layouts from `fba5e6fa`. The current limits below cover all 39 Prototype Acts and all seven Endless layouts.

## Shared low-poly limits

| Unit | Triangle ceiling | How to count |
|---|---:|---|
| One Act in one Zone | 100,000 | Add the full static Act recipe, including local scenery and static hardware, and the shared Zone backdrop once. Multiply each mesh by its instance count. Include off-camera geometry. |
| One playable character | 2,500 | Take the heaviest supported pose with accessories and any overlapping shell. Count the extra tails on the curl, Eggman's bomb, both sides of Sage's dissolve and every Chaos bubble and spray drop. |
| One Badnik | 1,000 | Measure the visible model after its gameplay animation starts. |
| One small animal | 220 | Count the complete bound model, including its wings or ears. |

These are authoring limits. Leave the unused allowance empty. The Act count excludes shadow-only proxies, separately spawned Rings, dynamic actors, effects and extra passes. The character count excludes independent trails, targeting indicators and extra shader passes. Frame statistics depend on visibility, lighting and motion.

The first low-poly pass brought all 736 combinations under budget. The surface pass below preserves those limits. Peak totals include repeated objects across each entire Act. The busiest playable model is now Sage at 2,448 triangles. Marine uses 2,407 with articulated gloves and Emerl uses 2,431 with both shutters intact. The seven animals span 116–198 triangles and the three Badniks span 850–896.

| Zone | Peak triangles before → after | Material and modelling direction |
|---|---:|---|
| Green Hill | 69,260 → 69,260 | Broad lawn stripes, small checker crowns, deeper green |
| Emerald Coast | 70,003 → 70,003 | Warm sand elongated along the coast, cool grass and surf |
| Casino Night | 70,258 → 70,258 | Soft felt, bright enamel and grouped inlays |
| Ice Cap | 51,053 → 51,053 | Wide snow fields, soft relief and blue reflections |
| Rooftop Run | 96,434 → 96,922 | Red tiles, repeating arches, paved quays and open launcher bays |
| Aquarium Park | 98,205 → 93,073 | Broad courtyard tiles, narrow vermilion trim and simpler lamp ribs |
| Egg Fleet | 91,794 → 91,794 | Four-unit steel deck, two-unit red enamel and both distant ranks |
| Stardust Speedway | 75,357 → 74,125 | Blue enamel, gold edges and recessed organ bells |
| Meridian Garden | 93,769 → 92,801 | Spacious mint fans, patina trim and lighter fern beds |
| Prism Foundry | 93,447 → 91,943 | Cool violet glass, teal edges and simpler blowing tools |
| Amber Archive | 74,635 → 74,635 | Warm limestone, finer lacquered caps |
| Tapestry Heights | 66,029 → 66,029 | Pale flax, restrained rosettes at their authored positions |
| Cryptic Castle | 83,059 → 83,059 | Plum shadows, warm parapets |
| Chaos Island | 75,033 → 72,345 | Broad basalt joints and square corkscrew supports |
| Crazy Gadget | 59,918 → 59,522 | Mint hardware, blue panels and flat crate markings |
| Crisis City | 74,430 → 74,430 | Cool asphalt beneath warm copper tops |

Spend first on the outer profile, the face, the curled pose and the moving joints. Check eyes, mouth changes and gloved fingers at play size. Keep separate facial expressions weighted to their original bones. Use connected color bands when overlapping surfaces cut through one another. Keep the high-detail studio masters available for future changes.

After rebuilding the affected Prototype and Endless caches, run the inventory at the project root. Add `-- --characters-only` for a quick roster check. The export script passes `-- --prototype-only` to check the staged boards, selected themes and cast before packaging.

```sh
godot --headless --path . --script res://tests/geometry_budget_regression.gd
```

To regenerate the three reduced gameplay GLBs, use the project's Godot version and the existing Python meshoptimizer toolchain. The intermediate Marine rig omits studio-only props and uses the field face. The second command reads Emerl and Sage from their tracked masters and protects Marine's nine expression joints and Emerl's two lens shutters.

```sh
godot --headless --path . --script res://experiments/visual_lab/marine/source/bake.gd -- --field-source=res://.godot/marine-field.glb
python tools/optimize_runners_models.py --playable .godot/marine-field.glb
```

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

These are review prompts for complete models. The 48 small designs had a median of 206 triangles before the two garden experiments. A generous silhouette can justify a higher cost. Compare long rails and loops by curvature. Leave physics contours alone.

Use the existing material families. Repeat paving and trim at a scale that survives camera motion. Paint seams, small fasteners and planting texture onto an existing surface. Keep raised rims and real openings when they cast useful shadows. For characters, check the idle, roll and special poses at Ball scale over light, dark and saturated terrain. Prioritize head, shoe and glove outlines and preserve loops needed by bending joints.

## Surface and placement checks

Start with two or three motifs. Give the floor the broadest repeat, use a smaller one on the rim, then keep one strong accent for the route or landmark. Preserve material differences in roughness and highlights. Test authored relief in direct and grazing light. Judge contrast with the Ball, Rings and launcher hardware present.

Use the slope of a pitched roof for its tile coordinates. Repeat deep wall textures and all their detail maps together. Inspect the base of the wall from the side. Give a house a visible patch of ground and check the waterline in a wide Act and a joined run. Cut grass from the entire curved launcher footprint including its rear plunger bay. Keep those cuts on the visual layer.

The Rooftop Run street uses the combined terrain bounds of the Acts in one Zone. The 600-pixel reference court keeps its original framing. The two canal edges leave 3.10 world units on each side for the near houses. Across 46 individual layouts the 193 measured foundations extended at most 2.50 units beyond the terrain. The remaining 0.60 units keep them clear of the water. Check both the full and half-size terraces if those dimensions change.

For comparison, a Rooftop Run flat triangle bumper uses 53 triangles, a spring uses 911 and a standard covered launcher uses 3,350. Compare complete routes of similar length and curvature. Preserve the movement envelope, collision samples, moving surfaces and contact cues. An ornament at the same distance rarely needs that complexity.

## The three original trials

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
