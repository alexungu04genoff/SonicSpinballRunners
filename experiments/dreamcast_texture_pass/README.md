# Dreamcast texture artwork

Alex requested a broad texture-art revision based on how Sonic R, Sonic Adventure
and Sonic Adventure 2 felt in play. Resolution is secondary to the period look.
CRT, atmosphere, camera, geometry, physics and the approved theme motifs stay intact.

The review set contains 66 theme albedos and six neutral material textures for
props and pinball hardware. Green Hill uses the two 512 × 512 quiet turf tiles
in play. Its other eight entries retain their original finishes.
Most tiles are 256 pixels on the long side, strips
are typically 256 × 64, and shared surfaces are 128 × 128. Casino's large floor
pattern and four-card strip retain a 512-pixel long side for legibility. Linear
filtering and mipmaps remain enabled; no artificial pixelation was introduced.

## Art references

- [Sonic R, Saturn gameplay](https://www.mobygames.com/game/2899/sonic-r/screenshots/):
  saturated vegetation, coarse stone grain and warm wooden tracks.
- [Sonic Adventure, original Dreamcast Emerald Coast](https://dreamcastify.unreliable.network/index.php/emerald-coast-downgrades/):
  dense surface texture inside simple geometry, clear colour differences between materials.
- [Sonic Adventure, original Dreamcast Ice Cap](https://dreamcastify.unreliable.network/index.php/ice-cap-downgrades/):
  blue-violet frozen ground, pale crests and striated ice.
- [Sonic Adventure 2, Metal Harbor gameplay](https://medium.com/@boocanan/sonic-adventure-boo-democrazy-1937809da03e):
  stamped deck treads, panel borders and dark machinery recesses. The available
  screenshot is a high-resolution capture; it is used for surface design, not
  as proof of native Dreamcast output resolution.

The Sonic R and SA2 texture archives were located, but their bitmap host blocked
automated retrieval. The gameplay images above were actually inspected. Local
reference downloads remain under ignored `test-results/dreamcast-texture-review/references`.
No commercial reference pixels are used in production assets.

## Material treatments

| Material | Artwork |
| --- | --- |
| Grass | Green Hill's original mowing stripes and upper checker turf have a few low-contrast, folded grass tips. The open ground carries the pattern. |
| Checker earth and rock | Coarse mineral variation and restrained fissures within the original pattern |
| Wood | Long fibres and irregular growth bands within the existing boards and carved frames |
| Stone and terracotta | Surface variation, stronger joints and painted edge highlights |
| Snow and ice | Ice Cap's snowfields reveal cyan ice through white drifts. Two long blue layers cross the columns of cliff tile 9A below its pale lip. The lake retains its own striations. |
| Painted metal | Rolled colour bands, stamped edges, shallow treads on decks, saturated red/blue paint |
| Cards and paper | Restrained colour adjustment; preserve symbols, frames and readability |

## Authoring and integration

`materials.json` maps each original input to its output size and material family.
`albedo.gdshader` authors the colour artwork. `generate.gd` renders the shader at
twice the target size and downsamples to a PNG. It requires a graphical renderer;
it does not bake Acts, generate normal maps or run an automated test/capture suite.
`compose.py` assembles image contact sheets for visual review using Pillow.

Generated files mirror the original paths beneath `assets/textures/dreamcast/`.
`scripts/themes/dreamcast_textures.gd` selects those albedos and otherwise retains
the original resource, including all existing normal/response maps. Original
selected/approved PNGs are unchanged, so the source comparison remains repeatable.

For local image authoring, launch Godot with `--screen` and `--position` appropriate
to the current non-primary monitor, then `--script res://experiments/dreamcast_texture_pass/generate.gd`.
The optional user argument `--only=green_hill,ice_cap` limits authoring to named themes.
Use `--only=rooftop_run/approved/1A.png` for the street paving or
`--only=ice_cap/selected/9A.png` for the glacier cliff alone.

The live review uses the actual Prototype Act player with `First Try Smooth Decor`.
Existing baked resources embed their previous images until deliberately rebaked.
The visual workflow does not authorize an automatic production bake, commit or push.

## Visual review

All six themes were opened individually in the graphical Prototype Act player on
the non-primary monitor, with the same Act, existing Real Pinball camera and CRT.
The grass strokes and snow grain were refined after inspecting their first live
appearance. The final six runs reached `ENDLESS_READY` with no script errors in
their logs. No automated tests, headless checks, production bakes or benchmarks
were run for this pass. Motion and subjective resemblance remain for Alex to judge.
The gameplay and source-art contact sheets are under the ignored
`test-results/dreamcast-texture-review/` directory.

The complete local gallery is `all-pairs/index.html` under that directory.
It shows the original and current colour textures on the same Act view in each
zone. Green Hill shows the earlier meadow, original stripes and quiet turf. Ice Cap
shows its original, first pass and current snowfields. The six shared detail maps use one example
tint per pair so their effect on a formerly solid material is visible.
With the captured frames and intermediate PNGs present, run
`python experiments/dreamcast_texture_pass/all_pairs.py` with Pillow to rebuild
the gallery and its per-zone texture sheets.

The gallery lists each colour texture's dimensions and the projected lower and
upper floor texel sizes near screen centre in the six Act views. The optional
authoring argument `--size-study` renders the other five zones' smaller maps at
their source dimensions and shared 128-pixel maps at 256. It writes the trial
images under the local gallery. The UV layout, painted motif size and material
parameters match the live art. Matched frames with the CRT enabled and with
display effects off show how much of the apparent softness comes from sampling.
