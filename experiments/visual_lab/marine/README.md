# Marine Visual Lab

Run **Marine Lab.cmd** from the project root. Marine is a collisionless character study with no gameplay, team or character type assignment.

**Idle** opens on the neutral stance used for selection and serve. **Captain** includes the spyglass, wheel, ghost scare, wave, run, landing and three airborne bonus poses. **Combos** loops New Heading, Cheeky Wink and Sea Star using the shared victory turn. **Actions** has ten movement and reaction previews. **Cycle page** loops the current set.

Select **Live** for the clip's facial animation or choose a fixed expression to inspect the rig. The Studio finish uses the embedded atlas, Sun uses a warm two-tone shader and Ink adds a silhouette pass.

Drag to orbit, right-drag to pan and scroll to zoom. **R** resets the camera, **Space** pauses, arrows step by 1/60 s, **Tab** hides the controls and **F11** toggles fullscreen. Number keys select the ten clips on the current page.

## Authoring

The lab reads `assets/models/marine/motion.glb` directly. Its single skinned body includes a six-joint tail, articulated hands, facial features, helm and spyglass. The offline source uses the existing Emerl mesh helpers. Marine's proportions and markings were drawn from the supplied artwork and Blender reference and visually checked against the [Sonic Rush Adventure DS model preview](https://models.spriters-resource.com/ds_dsi/sonicrushadventure/asset/298009/). The [Sonic Channel character profile](https://sonic.sega.jp/SonicChannelOld/chara/marine/index.html) inspired the Ghost Ship reaction.

The offline bake fits the gloves and cuffs from `assets/ui/runners/idle/cream.res` to Marine's wrists, preserving the original skin weights, finger joints and glove texture. The rest of the painted atlas comes from `source/paint.gd`. Both playable and studio models embed the result. Regenerate the reduced model using [Geometry style](../../../docs/GEOMETRY_STYLE.md) after changing the master.

Run from the repository root to rebake the model and check the saved clips.

```powershell
godot --headless --path . --script res://experiments/visual_lab/marine/source/bake.gd
godot --headless --path . --script res://tests/marine_lab_review.gd
```
