# Production references and field checks

The [workshop](../index.html) opens directly from disk. The checked-in `meshes.js` snapshot contains positions, indices, normals, paint, motion groups and ten 128² route texture layers. [The December review](../../../docs/art-review-20261219/index.html) supplies the actual game photographs. Its older mechanism photographs predate the current spring coil, bumper keys and chute sockets.

## Rebuild

Use the imported Godot project. From the repository root, run the following command in PowerShell.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File experiments/dreamcast_mechanics/originals/rebuild.ps1
```

Add `-Godot "path\to\Godot.exe"` to override the local executable. Add `-Audit` to check existing Prototype bakes and run the Chrome field study with Node 22+. The optional audit needs the full local Act and theme bakes. It reads them without baking, runs Godot headless with separate user data and writes disposable reports to [review](../review/). Set `CHROME` to override the Chrome path. For a smaller browser pass after a full run, use the following commands in the workshop directory.

```powershell
$env:AUDIT_ZONES = 'green_hill,casino_night,ice_cap'
node capture.mjs 'proof.html?ids=none' audit 576 400 originals/audit.mjs
Remove-Item Env:AUDIT_ZONES
```

## What matches

- [The extractor](extract.gd) calls the repository’s mesh builders with the Prototype detail caps, excluding shadow-only proxies. Springs, switches, banks, bumpers, routing assemblies and tubes keep their separate moving groups. The wall switch faces the approaching Ball at 180°. Each physical Ring has a radius of 4.5 px. Ring Link and Bonus Rack share a three-Ring fixture. Lane posts and lights share one four-post machine. The current hit effect contains all 17 production cels, with no enemy character.
- Fixtures use a 50 px cell, a 7 px Ball radius, 48.75 px and 32.5 px paddle spans, a 58 px chute with three bars spaced 17.4 px apart and a straight 160 px launch path. The default ramp bends through three control points and peaks at 40 px. The Loop faces right with the original 54 px lane shift.
- [Playback](replay.js) stages contacts in sync with the new designs. It reproduces part transforms, lamp states and timing around the same demonstration Ball. A chute scores at entry, ⅙ s and ⅓ s, then releases at ½ s. No simulation, input or save runs in this page.
- Green Hill, Casino Night and Ice Cap use their own extracted hardware, including the project’s [Dreamcast texture artwork](../../dreamcast_texture_pass/README.md). Studio and other Zones use Green Hill as the reference. Browser lighting, flat facets, opacity, material detail, glow and animation cues approximate the engine. Magnetic outlines are opaque. The stage omits the billboard lane text, HUD and character-specific effects.

## Measurement limits

[The field study](audit.mjs) renders one ready pose per candidate with Zone enamel and neutral lighting at 576 × 400. Enemy bursts use 0.47 s. The [Prototype camera](../../../scripts/presentation.gd) uses 50° elevation, 52° vertical FOV and [1.3× follow zoom](../../../scripts/prototype/zone_run.gd). At 1.44 aspect, the eye distance is 276.19 playfield pixels. The Loop uses its 24° ride framing and 79 px focus height. The stage fixes the camera over each device.

`appearance.csv` compares the luminance of opaque silhouette pixels to eight 32 × 32 open-floor patch medians from each matched 1440 × 1000 First Try Smooth Decor frame. A pixel counts when the brighter luminance plus 0.05 is at least twice the darker luminance plus 0.05. The reported percentage averages those eight comparisons. The 2× threshold is a screening heuristic. Hue, moving highlights, VFX, overlapping objects, atmosphere transfer to the hardware and real player recognition need a second check in motion.

`budget.csv` uses [the production counter](../../../tests/geometry_budget_regression.gd) for the actual baked baseline. The three estimates replace each authored device by the difference in staged triangle peaks between its proposed and existing fixture. First uses the first proposal per device. Economy and heaviest use the minimum and maximum among redesigns. Extra lane indicators share the barrier’s footprint and are counted once. Variable paths, bank widths, hidden parts and future batching can change the true cost. Dynamic objectives, Rings, enemy bursts and extra render passes stay outside these placement estimates. Recheck a real bake after selection.
