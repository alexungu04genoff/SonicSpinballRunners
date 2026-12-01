# Chaos Island

Choose **Chaos Island** in the Act editor or Atmosphere Lab. Use **Play Act** for a single layout or select the theme in Prototype run setup. The Default atmosphere combines cool ash haze, warm side lighting and sparse embers. Its basalt, ancient masonry, sulfur deposits, spring water, vault light and lava have independent palette controls.

The thirteen user-supplied Frontiers screenshots informed the red-eye vault, broken stone gateways, spiral rail supports, smoking caldera and mineral pools. The original reference images live in the worktree’s local `test-results/chaos-island/references/` directory. All production textures and meshes are generated from project source.

## Playfield and scenery

The lower court uses fractured basalt. Flat faces carry small mineral patches, with relief concentrated along the contraction joints. Upper terraces use offset clipped slabs with carved keyways. The lower binding and raised coping follow the existing contour bands. The masonry wraps the wall perimeter. Columnar basalt covers the exterior faces. Violet ceramic and recessed cyan contacts follow the ramp decks and guards. Eight albedos have aligned structural normals. Two rail finishes also use packed roughness, metallic and emission. Weathering on the scenery uses a ninth albedo.

Near shelves follow the actual Act contour and use its saved scenery seed and density. The shared Zone backdrop contains a lava gully, two broken shores, geothermal terraces, a suspended viaduct, distant ridges and a plumed volcano. It uses static, opaque meshes grouped by finish. The archipelago, cloud sea and atmosphere share the existing Zone lifetime.

| Authored slot | Chaos Island | Ice Cap | Chaos Island height at scale 1 |
| --- | ---: | ---: | ---: |
| Small | 3 | 3 | 0.20–0.32 cells |
| Medium | 4 | 4 | 0.35–0.76 cells |
| Big | 3 | 3 | 1.13–1.33 cells |
| Landmark | 3 | 3 | 0.85–2.08 cells |

At scale 1 the Red Eye Vault occupies 3.00 × 0.96 cells. The Fractured Gateway spans 2.98 × 0.96 cells and stands 1.47 cells high. The Hot Spring Terrace occupies a 1.60-cell diameter circle. All placement hints share the standard fixed indices and seeded automatic choices.

## Reproducing the review

1. Import the project with Godot 4.7.2. The checked-in PNGs are ready for import. To repaint them, run `experiments/chaos_island/bake_materials.gd` with graphical Compatibility and import again.
2. Run `scenes/act_baker.tscn` headlessly with the user argument `--theme=chaos_island`. Pass both `--act=res://data/acts/Experiments/atmosphere_review.tres` and `--act=res://data/acts/Authored/First Try Smooth Decor.tres`. Quote the complete second argument in a shell.
3. Run `experiments/chaos_island/review.gd` with Forward+/Vulkan on the secondary display. It uses the canonical Prototype fixture, Default atmosphere and production Retro stack. Three views use the normal camera. One zooms in on the materials and one surveys the environment. The ordinary Act uses its served-ball view. The camera and HUD changes are local to the review session.
4. Run `experiments/chaos_island/decor_catalog.gd` graphically. It renders all fixed slot models at a common orthographic scale per tier. Run `python experiments/chaos_island/contact_sheets.py` with Pillow to assemble both sheets.
5. The local package is under `test-results/chaos-island/review/`. The six PNGs preserve the original 1440 × 1000 captures. The catalog records each model’s measured bounds. The capture receipt identifies the actual disk recipes and Retro settings.

For integration, append Chaos Island to the destination roster while retaining its current order and theme selection defaults. The worktree starts at `8c51358`.

## Atmosphere and ground review

The Atmosphere Lab picker includes Red Mountain (15), Lava Reef · Act 2 (14), Flame Core (12), Sulfur Veil (10) and Obsidian Eclipse (9). Default (40) is the only record enabled for random rotation. The alternate records can be previewed individually in the Lab or requested by their saved IDs in Prototype. See [visual references](atmosphere_references.md).

Run `atmosphere_review.gd` from this directory using the same graphical setup as the Prototype review. It captures three matched views of each record plus a six-second sample of its live weather controllers. For Default it also renders the lower court with Retro off and with the normal strength temporarily set to zero.

For a material comparison, capture the old maps with the appearance recipes already in place. Pass `--study-ground --before-ground` to the Compatibility material painter and `--before-ground` to the review. After painting the revised maps with `--ground-only`, import them, rebake the Act, and repeat the study and review without `--before-ground`. Run `atmosphere_sheets.py` with Pillow and FFmpeg for the labeled sheets and weather reel. The images and the per-camera receipts are under `test-results/chaos-island/atmospheres/`.
