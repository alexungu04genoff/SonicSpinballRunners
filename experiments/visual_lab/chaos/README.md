# Chaos 0 Visual Lab

Run **Chaos Lab.cmd** from the project root on Windows with Godot 4.7.2 and a secondary display. Use `-Fullscreen` for the whole display. The lab uses the Sage studio and the Emerl playback layout. All motion is collisionless. There is no roster, Team, Power action or physics change.

## Motions

| Key | Study | What to look for |
| --- | --- | --- |
| 1 | Idle | Watch the gaze lead the flexible crest and the two trailing fins. |
| 2 | Tidal glide | Try the side camera to see the alternating stride and hand sweep. |
| 3 | Stretch strike | The torso winds up, the arm extends and water flicks from the fingers. |
| 4 | Gather into ball | The limbs fold in as the sphere forms. The second half reverses the transformation. |
| 5 | Water sphere | Click the sphere to compress it along the contact normal and send a wave across it. A tap resumes playback. |
| 6 | Impact test | A repeating drop compresses the ball and sends spray and a ring across the floor. |
| 7 | Melt & reform | The pool spreads, the body sinks and the crest breaks the surface first. |
| 8 | Dash Ring | Chaos looks up and lowers both arms for a full turn every 20 frames at 60 Hz. |

In **Water sphere** and **Impact test**, toggle **40 px pass** to move a ball with a nominal 40-pixel diameter across the studio. This is a readability test at a fixed display size. The Prototype camera and collision radius remain independent.

Drag to orbit, right-drag to pan and scroll to zoom. **Close-up** tracks the head or ball. **R** resets the camera. **Space** pauses. Scrub or use the arrow keys to step by 1/60 s. **Tab** hides the controls, **F11** toggles fullscreen and **Esc** exits.

## Water comparison

Pause on a pose and switch to **Checks**. Lower **Density** to see how each finish handles the pattern through the hands and torso. **Ripples** controls surface displacement and distortion. The sphere's internal swirl keeps moving independently.

- **Refract** samples an offset copy of the opaque scene. The closest water surface writes depth, so overlapping limbs avoid multiple layers of tint. The brain, eyes and air pockets render before the shell. Other transparent objects, including the floor markings, do not appear in that screen copy.
- **Dreamcast** uses faceted normals, stepped light and a stronger blue tint with no screen displacement.
- **Alpha** blends against the scene with normal alpha. Depth writes can make overlaps look different from different angles. This option exposes that trade-off.

The pose curves, mesh sweeps and materials are built in GDScript and Godot shaders. The supplied *Sonic Runners* Chaos illustration (`ui_tex_chao_2014`) and `cho_chaos` rig informed the silhouette, proportions and placement of the bubbles. See the [local source record](../ASSETS.md) for SEGA / Sonic Team credits. The lab does not load the source archive or require a model bake.

## Review

Run this from the repository root after import.

```powershell
godot --headless --path . --script res://tests/chaos_lab_review.gd
```

For visual review, launch the same script with Forward+ and Vulkan on the secondary screen using its Godot screen index and virtual desktop position. Omit `--headless` and append `-- --capture` to save frames under `test-results/chaos/`.
