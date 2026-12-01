# Egg Fleet material review

Phase 3 uses the real theme registry, Prototype scene and ordinary Act-play builder.
The original 15 refined albedos were approved. Alex then requested more red after
reviewing Sonic Heroes gameplay references. No maps or canonical promotion yet.

## Active materials

Assets live in `assets/textures/egg_fleet/selected/`. The shared factory is
`scripts/themes/egg_fleet_selected_materials.gd`; the theme owns their placement.

| Surface | Artwork |
| --- | --- |
| Main deck / border | 1B / 2E |
| Lower hull | Blue 3D, red 4A cap |
| Raised walls / caps | Red variants of 3D / 4A |
| Upper surfaces / borders | Gray 5D hatches in red surrounds / 6E |
| Terrain ramps / guards | 7D / 8E |
| Elevated catwalks / guards | 10A / 8E |
| Loop running surface / shoulders | 7D / red 4A |

9A, 11E, 12B, 13A, 14E and 15A now supply cabin, machinery, thruster, warning,
emblem and lamp modules in `scripts/decor/egg_fleet_decor.gd`. Alex approved the
prop concept sheet and requested the kit in-game. Its stable small, medium,
large and landmark pools use existing authored slots. Original albedos remain intact.

Hull UVs follow contour distance, including consolidated exterior triangles.
Route decks use surface distance over slopes; guard artwork follows its route.
Original Act data and collision stay intact; the added ship parts are collisionless.

## Ship scenery

The approved kit includes red engine pods, cannon mounts, windowed bridge towers,
fins, antenna masts, vents, signal panels and fleet emblems. Two outboard groups
use the existing contour-clearance placement system. Fish-shaped carriers and
escorts share the same cached low-poly meshes and approved material modules.

After the first live review, Alex requested more ships visible beside the table.
Escorts now follow both sides of each Act, with one larger carrier farther out
on each side. Ship counts and scale fit the Act length. Full rotated footprints,
including fins and engines, clear the outer deck contour. Alex then requested
more background ships: the shared formation now has 30 ships, up from six.
Twenty-four supporting ships form staggered rows on both sides at two depths,
with varied scale and occasional carriers. The rows extend through the backdrop's
entrance offset so the fleet also fills the air behind the active Act.
The local fleet avoids relying on the shared backdrop's
streaming offset for visibility beside the active table. Lighting, camera defaults,
gameplay and the other themes remain unchanged.

Egg Fleet’s source-built backdrop now uses the Sky Sanctuary cloud sea and its
60 banks of three rounded lobes. The lobes share one MultiMesh below the lowest
ships. Both the billows and the sea receive the scene’s sun, ambient fill and
fog, so changing the light direction moves the highlight across each bank.
The warm and cool WIP views were checked in the Atmosphere Lab.

## Open the review

Run from the project directory:

```powershell
./scripts/prototype/launch.ps1 -ActPath 'data/acts/Authored/First Try Smooth Decor.tres' -Theme egg_fleet -Screen 0 -Position '80,80' -RenderingDriver d3d12
```

This opens `scenes/prototype_run.tscn`. C/Shift+C cycle cameras; F8 opens the
existing inspection controls; X serves. Egg Fleet is selectable but excluded
from the five canonical default pools. Disk bakes and promotion remain pending.

The first albedo pass ran in First Try Smooth Decor and Loop Workshop on
Forward+/D3D12 with production Retro. Close and wide deck/hull views were inspected.
Vulkan crashed in the native driver; D3D12 completed both starts without script errors.
An empty-background typed-array initialization was fixed in the shared loader.

The red palette was inspected live in Loop Workshop, and the prop kit was viewed
in First Try Smooth Decor through the same player. The first prop launch exposed
a reserved-word parse error, which was fixed; the subsequent graphical launch
completed without script errors. The expanded fleet was then inspected in the
live Wide Pinball view and at 0.5x inspection zoom; ships now enter the space
beside the deck. The source-built player reached ENDLESS_READY without script
errors. Development image-loading warnings remain; exported assets and disk
bakes are outside this phase. Final density and moving-camera readability still
need Alex's judgment. The three red albedos and repeats were also inspected in
`experiments/egg_fleet_texture_refined/red-structure-review.png`.
No automated tests, headless checks, builds, capture suite, commit or push were run
by this workflow. Concurrent atmosphere and gameplay edits were preserved.
