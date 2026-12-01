# Three-Zone integration

Integration branch: `codex/three-zone-integration`. Main is not merged or pushed by this work.

| Source | Integrated revision |
| --- | --- |
| Main, including the approved lighting consistency pass | `fda213d` |
| Chaos Island | `8cd369a` |
| Crazy Gadget | `84bbd3b` |
| Crisis City | `ac98db1` |

The original branch histories are merged. All 350 branch-specific asset, code and evidence files were checked against their original Git blobs. Main's 14 atmosphere catalogs and 59 Act resources/sidecars remain unchanged. The roster contains 17 Zones, with Green Hill, Casino Night, Ice Cap, Rooftop Run and Aquarium Park retaining their original default order. The 19 new saved appearances retain their names, enabled flags, weights, palettes, light colors, sun directions and weather. The sixteen alternates remain available through manual selection and excluded from random atmosphere selection.

## Shared-code resolution

- Registry IDs, labels, source games, scenery support and semantic atmosphere fields retain all existing and incoming entries.
- The baker preserves both `preserve_baked_relief` and `preserve_baked_normal` materials. Act and background receipts agree on selected relief.
- Crazy Gadget's loop-strip mapping coexists with main's full-width strip mapping and route-distance UVs. These are presentation changes; authored geometry and collisions are unchanged.
- Crisis City's fire-intensity binding survives StandardMaterial-to-shader conversion, composes with global emission and remains on private material copies. Aquarium's new optional shader controls default to its previous appearance.
- The existing non-primary-display launch arguments remain intact. Canonical capture selection now reads the complete roster and requires an explicit verified display index.
- Review output is excluded from Godot asset import. This preserves the animated WebP evidence without treating it as runtime textures.

## Lighting treatment

Both tone counts are explicitly zero in all 19 new appearances. Only the following seven fields differ from the source branch catalogs: `shadow/levels`, `ssao/levels`, `ssao/strength`, `ssao/radius`, `ssao/contrast`, `sun/shadow_opacity` and `sun/shadow_blur`. Main's approved settings are unchanged.

| Zone | SSAO strength | Radius | Contrast | Cast opacity | Blur |
| --- | ---: | ---: | ---: | ---: | ---: |
| Chaos Island | 8.5 | 0.34 | 1.20 | 0.76 | 3.2 |
| Crazy Gadget | 9.0 | 0.31 | 1.22 | 0.72 | 2.7 |
| Crisis City | 8.75 | 0.34 | 1.20 | 0.76 | 3.1 |

The smaller contact radii and smooth, bounded cast shadows follow the approved lighting pass. Chaos keeps its ash-and-lava palette, Crazy Gadget its green-lit metal and red machinery, and Crisis City its cool roadway and warm firelight. Native SSAO remains renderer-dependent through the existing graphics system.

## Preserved reviews

- [Chaos Island gallery](../chaos-island-review/README.md)
- [Crazy Gadget gallery](../crazy-gadget-review/README.md) and [six appearances](../crazy-gadget-review/atmospheres/README.md)
- [Crisis City overview](../../experiments/crisis_city/README.md) and [seven appearances](../../test-results/crisis-city/atmosphere-expansion/REVIEW.md)

## Integration captures and verification

![Matched gameplay views of the three integrated Zones](matched-gameplay.png)

The six frames use the real, disk-backed Prototype on the unchanged Atmosphere Review Act: seed 18, served Sonic, zero score, locked Goal, Wide Pinball camera and zoom 1.3. The second view moves only the camera target to `(340, 280)`. Each view has identical Ball and camera state across the three Zones. Normal fresh-visit Badnik cosmetics can differ between sessions.

Godot 4.7.2, Forward+/Vulkan, RTX 4060, 1440 × 1000 window, 4× MSAA, 100% render scale and production Retro were used throughout. Retro renders the world at 692 × 480. Godot reported non-primary screen 0 at `(0, 0)` and primary screen 1 at `(1920, 0)`; graphical processes selected screen 0 at launch. Every capture receipt confirms native SSAO enabled and both tone counts zero.

| Zone | Served Ball | Traversal camera |
| --- | --- | --- |
| Chaos Island | [Full frame](serve/chaos_island.png) | [Full frame](traversal/chaos_island.png) |
| Crazy Gadget | [Full frame](serve/crazy_gadget.png) | [Full frame](traversal/crazy_gadget.png) |
| Crisis City | [Full frame](serve/crisis_city.png) | [Full frame](traversal/crisis_city.png) |

[Serve receipts](serve/manifest.json) · [Traversal receipts](traversal/manifest.json) · [Verification matrix](verification.json) · [Source preservation audit](preservation.json)

| Check actually executed | Result |
| --- | --- |
| Clean headless editor import and script scan | Passed, no errors after import exclusions |
| Actual Act editor selection, rendered Lab switching and immutable material sources | 17 Zones, 124 appearances; 29,849 checks, zero failures |
| Atmosphere catalog selection, validation and weighting | 451 checks, zero failures |
| Prototype planning and default selection | 77 checks, zero failures |
| Collision bake round trip and stale-source rejection | 2,842 checks, zero failures |
| Selected normal/relief preservation | 29 checks, zero failures |
| Full versus incremental material attachment, isolation and reset | All 17 Zones; 249 checks, zero failures |
| Fresh offline bakes | 34 Act/Zone recipes and 17 shared backgrounds; review Act plus RampMania in every Zone |
| Real disk-only Prototype authority and freshness | All 17 Zones; 146 checks, zero failures; no source-builder fallback |
| Matched gameplay capture and final receipt recheck | Six frames; 68 receipt checks per view, zero failures |
| Source preservation | 350 original branch-specific files, 14 existing catalogs and 59 Act resources/sidecars retained |

The rendered isolation check excludes only the three instance-owned fog/weather pass shaders, whose uniforms intentionally change during switching. All other collected source materials are compared across every saved appearance. The surface regression now covers the two incoming relief metadata conventions alongside Ice Cap and Aquarium, replacing assertions for retired Sky/Lava tags. [Executed check logs](checks/).

The first native serve-capture process stalled after reporting three successful captures and was terminated. A fresh complete serve run and the traversal run exited normally and passed their independent receipt checks. The published frames and receipts come from those successful runs. The initial import also tried to treat historical animated WebP evidence as textures; the review-directory ignore marker resolves that without changing the files. A fresh Windows worktree required Git's `core.longpaths=true` because of inherited experiment cache paths.

Remaining manual review: moving-Ball readability, flipper timing and normal-speed weather on the target laptop. This pass is not a performance benchmark or an approval of the sixteen alternate atmospheres.

Reproduce the two capture sets after baking the review Act with `--theme=chaos_island`, `--theme=crazy_gadget` and `--theme=crisis_city`:

```powershell
./tools/capture_prototype_appearance.ps1 -ActPath res://data/acts/Experiments/atmosphere_review.tres -Themes chaos_island,crazy_gadget,crisis_city -Retro production -Screen 0 -SkipBake -OutputDirectory <new-serve-directory>
./tools/capture_prototype_appearance.ps1 -ActPath res://data/acts/Experiments/atmosphere_review.tres -Themes chaos_island,crazy_gadget,crisis_city -Retro production -Screen 0 -SkipBake -CameraTarget '340,280' -OutputDirectory <new-traversal-directory>
```

Recheck the Godot screen layout before reusing screen 0 on a changed monitor setup. Bakes are derived local files and are not committed. Main remains untouched for the integration owner.
