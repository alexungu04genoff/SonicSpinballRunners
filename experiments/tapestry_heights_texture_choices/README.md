# Tapestry Heights material vote

## Current in-game review

The approved selections are 1A, 2A, 3A, 4B, 5A, 6B, 7A, 8A, 9A, 10B, 11A, 12B, 13A and 14A. Tapestry Heights is selectable under Original Zone for Play Act. The current lower-floor flower spans about 90% of a panel, with room for one flower in each clear two-by-two group of panels. Placement takes the floor contour, raised terrain, hardware and Rings into account. Raised terraces use the later full-color version of 5A. The boards below record the original vote.

[Gameplay camera](../tapestry_heights_texture_refined/phase-3-gameplay.png) · [Ramp detail](../tapestry_heights_texture_refined/phase-3-ramp.png) · [Valley view](../tapestry_heights_texture_refined/phase-3-valley.png)

Phase 1 design study for the fourth Original Zone. Wind-driven timber looms draw thread from creels and feed finished cloth over mountain terraces. Cream weave unifies the playable courts. Madder, turquoise, indigo and golden yarn distinguish edges, runners and workshop cloth.

## Material boards

- [01–04 · Courts and supports](01-courts-and-supports.png)
- [05–08 · Terraces and runners](02-terraces-and-runners.png)
- [09–12 · Weaving workshop](03-weaving-workshop.png)
- [13–14 · Mountain ledges and valley section](04-mountain-ledges-and-valley.png)

Each row offers an A and a B in the same role. C is N/A throughout because Tapestry Heights has no current game material. Row 14 is optional. The boards show albedo studies. Captions describe the proposed relief at production scale.

**Lower floor.** 1A sets an eight-petal loom flower in pale basketweave. 1B sets a stepped shuttle diamond in oatmeal twill. Each has a plain tile and a matching accent tile. Use the plain tile across the court. Reserve a single complete motif for a generous flipper apron or a broad landing, with clear cloth on all sides. Keep it away from Ring paths and state markings. An Act with little open floor can use just the plain weave. Choosing where an inlay appears is independent of the weave repeat and texture resolution.

**Shared materials.** The same timber can carry ledges, frames, looms and spool ends. The same rope can wrap a cap or follow a rail. A banner motif can recur at a larger scale on a sail. Keep cloth ground, motif accents, wood, rope, sailcloth, rock, planting and distant values separately adjustable through existing material and atmosphere bindings where supported. Use opaque sails and panels, a painted warp comb and broad bands of wound yarn. Cosmetic hardware candidates are a wood-and-weave flipper face and dyed spool colors on existing bumper housings. Preserve state cues and silhouettes at play distance.

## Proposed authored decor kit

Amber Archive, Prism Foundry and Meridian Garden each use the same thirteen slots. The measurements below are observed ranges across those three kits, in model units before cell and authored slot scaling. Footprint is the larger horizontal dimension at neutral rotation. Triangles count the actual mesh surfaces per model.

| Class | Proposed slot contents | Footprint | Height | Observed triangles |
| --- | --- | ---: | ---: | ---: |
| Small × 3 | Flanged dye bobbin, boat shuttle with a visible yarn core, handled yarn basket | 0.14–0.64 | 0.21–0.63 | 98–712 |
| Medium × 4 | Twin-spindle creel, upright cloth-roll rack, kite-making bench, rope cleat post with a hanging coil | 0.45–0.97 | 0.15–0.84 | 62–640 |
| Big × 3 | Treadle loom, crank-driven three-drum winder, canopied cloth-drying rack | 0.85–1.49 | 0.71–1.66 | 108–822 |
| Landmark × 3 | Cloth-sail mill tower (upright), double-post tapestry gate with a high crosspiece and open center (span), master loom with a hanging flower textile (fixed) | 1.44–2.91 | 1.09–2.50 | 150–2,176 |

Use the existing slot types, authored scale, yaw, mirror and placement hints. Give the winder distinct drum ends and a side crank so it reads when rotated. The mill reads by its sail wheel, the gate by its open span, and the master loom by its broad cloth face and comb. Reserve the mountain-scale machinery for the dedicated background.

## Valley composition

| Depth | Composition |
| --- | --- |
| Near | Timber bents visibly seat the court on a rock shelf. Cloth extensions pass over their beams, ending below the playable lip. Leave open air between support groups. |
| Middle | Put the mill and working loom on the windward terrace. Show the sail axle entering the loom bay and a cloth apron descending the cliff. Across the valley, a kite loft and drying court give the other landing a different silhouette. Bridges join timber heads on facing shelves, with a clear span between them. |
| Far | Two mill towers share a monumental loom beam on a high saddle. Layer blue-grey snow ridges behind it, cloud banks below the inhabited terraces, and a few bright kites in open sky. The valley cut between shelves makes the height legible. |

The valley section on board 4 shows the relationship between the layers. During implementation, the shared Zone background would own distant ridge and settlement silhouettes. Act-local edge groups would use the existing deterministic scenery layout, footprint checks and static batching for nearby supports. The design reads with the sails and kites at rest.
