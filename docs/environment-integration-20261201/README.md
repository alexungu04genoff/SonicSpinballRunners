# Historical environment integration — December 1

This report predates roster and variant retirements. See the [active roster](../../scripts/themes/theme_roster.gd) and [saved appearances](../ATMOSPHERE_VARIANTS.md#saved-appearances) for current counts.

This consolidation merges `codex/three-zone-integration` at `606e0f5` and `codex/castle-original-era-atmospheres` at `c031422`, starting from main's approved lighting baseline `fda213d`.

## Preserved state

- 17 registered physical Zones and 149 saved appearances, including Defaults.
- The unchanged default order: Green Hill, Casino Night, Ice Cap, Rooftop Run, Aquarium Park.
- Exact source-branch atmosphere catalogs, including names, weights, enabled flags, palettes, weather and standardized lighting.
- All sixteen Three-Zone alternates and 25 Castle/Original Era drafts remain disabled for random selection and available manually.
- All 59 tracked Act resources and sidecars are unchanged. Fresh verification bakes are derived local files in the isolated integration checkout.
- Compatibility rendering remains a separate workstream. No renderer settings or Compatibility implementation were edited here.

The only source conflict was `scripts/themes/theme_atmosphere.gd`. Its `FIELDS` and `SHADERS` dictionaries now contain both branches' complete entries. All methods remain unchanged. The Three-Zone emission conversion and the Original Era decor hue-group handling coexist unchanged from their source branches.

The [preservation receipt](preservation.json) records every catalog's hash and selection metadata. It also checks the unchanged branch-specific files, Act sources and semantic dictionary union.

## Existing appearance evidence

No images were recaptured. The merge combines disjoint Zone palette definitions without changing their values or rendering implementation. Existing source images, media and receipts are retained:

- [Three-Zone integration](../zone-integration-20261201/README.md): all 17 Zones, 34 Act/Zone recipes, 17 backgrounds, six matched Prototype frames, source-material isolation and original Zone galleries.
- [Castle and Original Era review](../atmosphere-review-original-era/README.md): 30 full-resolution appearances, extra court views, motion, Forward+ Low power and Mobile checks.
- [Approved standardized lighting](../lighting-consistency-20261201/README.md).

Their recorded limitations still apply: draft approval, fast-ball/Ring contrast, weather in motion, target-laptop performance and the previously recorded fullscreen Mobile shutdown issue are not resolved by merging.

## Combined regressions

Verification uses Godot 4.7.2 and isolated user preferences. The rendered check uses Forward+/D3D12 on the RTX 4060. DisplayServer confirmed non-primary screen 0 at `(0, 0)`, primary screen 1 at `(1920, 0)`; graphical checks selected screen 0 at launch.

| Check | Result |
| --- | --- |
| Rendered editor selection, 149 appearances, palette coverage and source isolation | 35,413 checks, zero failures |
| Catalog validation, manual selection and weighting | 451 checks, zero failures |
| Color ranges | 24 checks, zero failures |
| Seeded Prototype planning and default selection | 77 checks, zero failures |
| Collision bake round trip and stale-source rejection | 2,842 checks, zero failures |
| Selected normal and relief preservation | 29 checks, zero failures |
| Full/incremental material attachment, isolation and reset | 94 checks, zero failures |
| Real disk-only Prototype authority, freshness and stale-input rejection | 50 checks, zero failures |

Five fresh RampMania Act/Zone recipes and their shared backgrounds cover Green Hill as a control, Crazy Gadget's custom materials, Crisis City's emission conversion, Cryptic Castle's palette/sky, and Prism Foundry's decor hue groups. No source-builder fallback occurred during the Prototype checks. The larger previous bake matrix is retained as supporting evidence.

The existing Zone integration regression is extended to require 149 appearances, loaded bindings for saved palette roles, smooth lighting and disabled draft selection for all eight incoming/expanded families. The material regression accepts an explicit registered theme subset; its default still checks the full roster. Final rendered results and execution receipts are recorded in [verification.json](verification.json).

The first Vulkan attempt failed with a driver device-loss crash during initial scene construction, before catalog switching. The successful rendering path uses D3D12; no engine or renderer workaround was added. An initial version of the new palette assertion stripped the `palette/` prefix from lookup keys; the assertion was corrected before the final run.

## Reproduction

Run the seven headless suites with `--headless --path <checkout> --script res://tests/<suite>_regression.gd`: `atmosphere_variants`, `atmosphere_color_ranges`, `prototype_plan`, `geometry_bake`, `flat_surfaces`, `stream_material`, and `prototype_appearance`.

Before the last two suites, bake RampMania for `green_hill`, `crisis_city`, `crazy_gadget`, `cryptic_castle` and `prism_foundry` through `res://scenes/act_baker.tscn -- --act=res://data/acts/Authored/RampMania.tres --theme=<theme>`. Pass `-- --themes=green_hill,crisis_city,crazy_gadget,cryptic_castle,prism_foundry` to both suites, and also `--act=res://data/acts/Authored/RampMania.tres` to `prototype_appearance`.

Run `res://tests/zone_integration_regression.gd` with a real Forward+ renderer. Recheck the display layout before choosing `--screen` and `--position`; all visible verification belongs on the non-primary monitor. This test switches appearances and inspects live material state without capturing new images.
