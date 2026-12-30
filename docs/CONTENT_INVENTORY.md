# Game content and historical files

## What the game can select

Use the [Zone roster](../scripts/themes/theme_roster.gd) for theme IDs, display names and the five default selections. The [theme registry](../scripts/themes/theme_registry.gd) builds those environments. The Act editor, Atmosphere Lab and player all use this roster. A screenshot or a file in a local bake folder only proves that a build once used that content.

| Content | Where to check |
| --- | --- |
| 16 active Zones | Green Hill, Casino Night, Ice Cap, Rooftop Run, Aquarium Park, Egg Fleet, Emerald Coast, Stardust Speedway, Meridian Garden, Prism Foundry, Amber Archive, Tapestry Heights, Cryptic Castle, Chaos Island, Crazy Gadget and Crisis City |
| 96 saved appearances | [Atmosphere files](../data/atmospheres) contain one Default and five named alternatives per Zone. The player chooses an appearance for the whole Zone. |
| 39 Prototype Acts | [Run Setup](../scripts/prototype/run_plan.gd) discovers saved Acts under [Authored](../data/acts/Authored). |
| 30 numbered boards | The [player rotation](../scripts/endless/endless_plan.gd) uses a subset of those same Acts. |
| Seven graphics test Acts | [Endless snapshots](../data/endless) have a separate path list. Second Simple and Third Complex still run here. |
| Editor and review levels | [Candidates](../data/acts/Candidates), [experiments](../data/acts/Experiments) and [other source Acts](../data/acts) cover playtests, examples and regression checks. The [portable tools](../scripts/portable_workspace.gd) copy these files too. |

## Names that survive retirement

Sky Sanctuary, Chemical Plant, Lava Reef and Space Colony ARK are retired as standalone Zones. A variant ID has meaning within its owning Zone. Keep the following saved appearances and their menu swatches.

| Owning Zone | Saved variant ID |
| --- | --- |
| [Meridian Garden](../data/atmospheres/meridian_garden.cfg) | `sky_sanctuary` |
| [Crazy Gadget](../data/atmospheres/crazy_gadget.cfg) | `chemical_plant` |
| [Chaos Island](../data/atmospheres/chaos_island.cfg) | `lava_reef_2` |

The [configuration regression](../tests/playtest_configuration_regression.gd) uses retired names to check older saves. The [previous board names](../scripts/prototype/run_configuration.gd) also restore saved selections. Keep both even when their old level files are gone.

## December 30 cleanup

Removed the former routing playtests **Dashline Ascent** and **Switchback Junction** from the editor source folder, along with a byte-identical duplicate of [Second Simple](../data/endless/second_simple.tres). The original routing playtests remain available in Git history at `d59fa4b1`. The current [routing sandbox](../data/acts/routing_mechanics_sandbox.tres) and [Switchback Climb](<../data/acts/Candidates/Switchback Climb.tres>) remain available.

Removed orphaned Godot import and UID files, old shader caches and logs from retired texture studies. Local bake cleanup covered obsolete Act paths and retired theme IDs. The [baker](../scripts/endless/bake_assets.gd) shares geometry, shaders and textures across boards. Before pruning that bank, follow the [exporter's dependency lookup](../tools/prototype_export/plugin.gd) from every retained recipe, including editor tests, graphics tests and shared backgrounds.

### Kept after checking references

- All 51 source GLBs have consumers. [Runner assets](../experiments/visual_lab/runners_sonic_assets.gd) construct paths from IDs. Studio and reduced meshes support different views. The [runtime model checks](../tests/runtime_models_regression.gd) also exercise enemies and wildlife. The [fishing visitor](../scripts/decor/fishing_visitor.gd) loads Froggy separately.
- The [runner picker](../scripts/prototype/runner_preview.gd) loads its idle resources by ID. The [geometry guide](GEOMETRY_STYLE.md) covers model comparisons and retained variants.
- The unique editor draft `phys test Untitled Act.tres` has no dedicated launcher. It remains editable. The portable tools can still open it.
- The [geometry](../tools/export_geometry_comparisons.ps1), [identity](../tools/export_theme_identity_comparisons.ps1), [coverage](../tools/export_theme_coverage.ps1), [atmosphere](../tools/export_atmosphere_signatures.ps1) and [signature](../tools/export_theme_signature_comparisons.ps1) exporters contain historical theme lists or crop coordinates. They describe old studies. Use the [Prototype capture workflow](PRODUCTION_APPEARANCE.md) for a new comparison.
