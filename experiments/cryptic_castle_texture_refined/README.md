# Cryptic Castle art review

## Full mechanics Act

Cryptic Castle is selectable under *Shadow the Hedgehog* in Play Act. The [full Act overview](gameplay-overview.png) shows all four connected courts of `data/acts/Experiments/atmosphere_review.tres`. The [launch court](gameplay-launch.png) and [loop court](gameplay-loop.png) use normal Prototype zoom and the play HUD. The [lower court wide view](gameplay-lower-wide.png) uses the gameplay camera at 0.78 zoom. These Forward+ captures use the baked Act and the shared Zone backdrop.

[Pumpkin bridge approach](pumpkin-bridge.png) · [Outer court from above](outer-court.png) · [Thirteen authored decor models](decor-by-size.png)

The selected set is **1A, 2A, 3A, 4B, 5A, 6B, 7B, 8A, 9B, 10B, 11A, 12A, 13A**. Each pattern is rendered directly at its target resolution. The upper parapet has a separate emission mask for the two orange openings in each slot. The iron divider and rim stay dark. The last row of the first sheet shows the actual material under courtyard lighting.

[Causeway and upper court materials](materials-01-courts.png) · [Drawbridge and keep materials](materials-02-keep.png)

## Decor at authored scale

The slot factory supplies the shared surface, edge and either placement hints. The upright belfry and spanning pumpkin gate occupy the first two Landmark indices. The round keep is the third fixed choice. The sheet labels each mesh with its measured width, height and depth at scale 1. The ranges below use the longest of those three dimensions, measured from the actual Godot slot models.

| Slot tier | Count | Cryptic Castle | Tapestry Heights |
|---|---:|---:|---:|
| Small | 3 | 0.35–0.42 | 0.35–0.55 |
| Medium | 4 | 0.63–0.81 | 0.60–0.88 |
| Big | 3 | 1.12–1.36 | 1.23–1.34 |
| Landmark | 3 | 2.44–2.50 | 2.42–2.50 |

## Courtyard

A timber drawbridge links the pale flagstone approach to the giant pumpkin. Its eyes are recessed and its toothed mouth opens through the shell. A lower graveyard, violet-windowed chapel and elevated lantern keep flank the crossing. An arcaded gallery follows the far ridge above drifting cinder mist. The crescent appears once around the sky. Background placements scale the same models independently of the authored slot catalog.

The isolated bridge and outer-court previews above were rendered in Godot Forward+ during the art review. The [original material vote and game references](../cryptic_castle_texture_choices/README.md) document the reference stage.
