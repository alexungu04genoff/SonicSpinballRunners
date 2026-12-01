# Egg Fleet — selected albedo refinement

Phase 2 was approved. Phase 3 is integrated through the real Egg Fleet theme;
see `../../docs/EGG_FLEET_MATERIALS.md` for active bindings and review status.
Alex subsequently requested more red. `red-structures.json` records the three
structural color variants; their live visual review remains pending.

Selected IDs: `1B 2E 3D 4A 5D 6E 7D 8E 9A 10A 11E 12B 13A 14E 15A`.
The original sketches remain in `../egg_fleet_texture_choices/`. In particular,
4A retains the original armor-cap pattern independently of the selected 3D hull.
The blue original remains here alongside its later red structural color variant.

## Files

- `albedo.gdshader`: editable structural recipes, rebuilt at the final design sizes.
- `materials.json`: selected IDs, roles, output dimensions and intended repeats.
- `bake.gd`: graphical Godot shader-to-PNG authoring script. It evaluates each
  recipe at twice the output resolution and downsamples for consistent edge softness;
  it does not upscale the earlier sketches.
- `<ID>.png`: opaque albedo candidates, with no additional material maps.
- `<ID>-repeat.png`: unmodified tiles repeated in the intended directions.
- `<ID>-review.png` and `review-sheet-1.png` through `review-sheet-5.png`:
  candidates beside their repeated previews. Only the board display of the 7D and
  10A repeats is rotated; their source files retain vertical traversal.
- `compose.py`: review-sheet layout, without repainting the albedos.

## Visual review

All 15 outputs and their repeated previews were inspected on the five review sheets.
No obvious unintended tile joins were visible in the displayed repeat directions.
The hull's steel crown and safety belt deliberately form horizontal bands. Strips
repeat along their length, with their cross-strip coordinate intended to clamp.
Cabin windows, service modules and lamp bezels remain complete. The 14E emblem's
2-by-2 preview is for edge inspection; intended placement is sparse.

The artwork shares restrained joints, broad flat color and consistent soft edges.
It contains no directional lighting, cast shadows, surface noise or painted glow.
Sonic Heroes assets informed the material vocabulary only; none were copied into
these candidates or integrated into the game.

The initial deck/hull bindings were inspected in the real Prototype player.
The latest red structural variants and ramp guard correction still need live review.
Material response belongs to Phase 4. Runtime images are copied into the shared
Egg Fleet asset folder; the game does not load these experiment sheets.
No automated tests, headless checks, builds, benchmarks, commits or pushes were
run for this refinement.

Regenerate the red structural variants with the graphical `bake.gd` authoring
script and `-- --red-structure`, then run `compose.py --red-structure` to rebuild
their review sheet. This preserves the original approved PNGs.
