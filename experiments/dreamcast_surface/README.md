# Dreamcast Surface

Open [index.html](index.html) directly in a modern desktop browser. All four models, 16 paint sheets and 32 Godot images are local. No server, network or installation is required.

- **Studio** compares four Godot renders under one camera and light rig per model. Factory uses the sampled enamel colors with the same lighting shader as the repaints. Its shading differs from the original Factory viewer.
- **Play scale** shows an isolated model on the Green Hill floor with the Prototype follow framing at 1.3×, 50° elevation and 52° vertical field of view. These are staged Godot shots. The pixel sizes below describe the source frames before the browser fits them into cards.
- **Orbit 3D** uses WebGL 2 with the same geometry and paint layout. Drag any model, adjust the light or rotate all four in sync. The live highlights and projected shadow approximate the studio. The other modes work without WebGL.
- **Textures** shows the actual 256 × 256 PNGs. Scroll to zoom, drag a magnified image to pan, and click the percentage or double-click the image to reset. Enlarge a tile and use the arrow keys to step through finishes.
- **Favorites** stores one choice per model in the current browser when local storage is available. Export JSON before moving the folder or switching browsers. To try the art picks below, import [recommendations.json](recommendations.json). The workshop starts with no selections.

## Art picks

| Model | Finish and studio render | Triangles | At 960 × 720 | What survived the play camera |
| --- | --- | ---: | ---: | --- |
| Sunburst round bumper | [High Tide](renders/sunburst-lagoon.webp) | 520 | [108 × 94](renders/sunburst-lagoon-play.webp) | The white star rim keeps the gold center distinct from the blue dial. |
| Jump Jet spring | [Pit Lane](renders/jump-rally.webp) | 536 | [110 × 107](renders/jump-rally-play.webp) | The checkered edge separates the red launch pad from the coil. It also distinguishes the spring from the bumper at a glance. |
| Jet Relay left flipper | [High Tide](renders/relay-lagoon.webp) | 508 | [141 × 54](renders/relay-lagoon-play.webp) | The uninterrupted red bolt points to the toe. The bearing and mint marks give the pivot just enough weight. |
| Ticker Tape Score Chute | [Crown Club](renders/ticker-royal.webp) | 1,984 | [192 × 121](renders/ticker-royal-play.webp) | The jewel bearings frame the numbered reels. Dark lacquer keeps the cream digits clear. [High Tide](renders/ticker-lagoon-play.webp) is the simpler choice for busy tables. |

**High Tide** uses hard white reflections, red enamel, cobalt dials and cool rubber. **Pit Lane** adds a smoked instrument face, signal orange, checks and lime indicators. **Crown Club** treats the same castings as decorative hardware with jade inserts, brass, pearl and claret lacquer.

Four render passes informed the final paint. The first gold reflections smeared across the bumper fins, so each fin now repeats a local brush stroke. The spring needed a broader checker repeat, stronger separation between coil and shaft, and a lit foot. Removing detail from the flipper's long edge restored its direction. On the chute the early pattern competed with the numerals, so the final pass moved ornament toward the collars and darkened the number plates.

## Period references and budget

- [AM3's account of bringing Sega Rally to Saturn](https://www.sega-16.com/2022/03/classic-interview-tetsuya-mitsuguchi-sega-am3-producer/) describes adapting texture work to the target hardware. [The Rockin'‑B's Saturn tutorial](https://segaxtreme.net/content/satdev/tutorial/SaturnGameTutorial.htm) explains hand-authored and calculated Gouraud colors. Here, broad light and shadow shapes are drawn into the map, including the recesses under raised badges and the alternating bands on chrome.
- [Dreamcast texture formats](https://www.dreamcast.wiki/Texture_Formats) informed the power-of-two sheets and mipmaps. Each model uses one sheet per finish. A 256² RGB565 base level would occupy 128 KiB. The actual Godot study uses RGBA8, 256 KiB at level zero and 349,524 bytes including mipmaps.
- [Dreamcastify's analysis of Sonic Adventure lighting](https://dreamcastify.unreliable.network/index.php/lighting-downgrades/) describes separate diffuse and specular contributions. Here a small moving highlight sits over the painted reflections, with the response controlled per vertex. The shader uses modern hardware and makes no claim to emulate either console.

[Godot measurements](renders/measurements.json) record two visible draws per isolated frame, including the floor, and one shadow draw. Each model is one opaque mesh surface. These figures apply to the study only. Multiple active devices and camera motion still need a separate gameplay evaluation.

## Rebuild or verify

Use PowerShell in this directory. The authoring tools use Node 22+ and local Chrome (override with `$env:CHROME`). The capture script uses an imported project, Godot 4.7.2 Forward+ with Vulkan, and the secondary display. Use `-Godot` to override the executable path.

```powershell
# Optional when changing the painted paths in paint.js
node browser.mjs atlas.html atlas 1060 1060 print.mjs

# Parse the studio script, then capture both views of all 16 finishes
.\godot\render.ps1 -Check
.\godot\render.ps1

# Test the offline gallery using a temporary browser profile
node browser.mjs index.html verified 1440 1000 verify.mjs
```

For a single revision, use `.\godot\render.ps1 -Id jump -Style rally`. A full capture refreshes the measurement report. Godot renders a 1920 × 1440 viewport at 4× MSAA and downsamples to 960 × 720 WebP.

The geometry is frozen from the shared Factory checkout at the start of this study. Each binary stores nine little-endian floats per vertex in triangle order, comprising XYZ, UV, a face normal and coat response. The inline copy in `assets/geometry.js` supports offline access. All treatments share the same positions and triangle order.

`node unwrap.mjs` optionally compares the snapshot with the adjacent Factory's neutral poses, including exact position checks. This can report differences as Factory evolves. Only use `node unwrap.mjs --refresh` to deliberately replace the four snapshots. Normal paint revisions and browser tests use the frozen data. The sampler reads Factory files and writes solely to this experiment. The studio creates a private world and leaves production scenes and physics alone.
