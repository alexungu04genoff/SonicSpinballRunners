# Animation Viewer

Open **Animation Viewer.cmd** in the project root. It opens fullscreen on the secondary display. Use `& ".\Animation Viewer.cmd" -Windowed` for a window or `& ".\Animation Viewer.cmd" -MenuIdle` to open the animated menu portraits. The viewer reads the local game assets and runs independently of a saved run or baked Act.

## Compare models

- **All models** shows one action across the selected group. The runner rows follow the Speed, Flight and Power order from Run Setup. Each column represents one team.
- **All actions** shows the selected character's gameplay states and menu idle together. Badniks also have an action sheet. Each animal visitor has one idle.
- **Single** isolates the selection. Double-click a tile to enter or leave this view. Click a tile to see the current source clip in the status line.
- **Game size** restores 100% zoom and the selected Prototype camera. The viewer starts in Dramatic Pinball. Wide Pinball, Real Pinball and Top-down are also available.

At 100% each tile is a crop of the full-window play camera. A grid square spans one Ball diameter at the standard follow depth. The default 50-pixel Act cell gives a 14-pixel Ball diameter in simulation coordinates. Perspective changes the apparent size of a lifted model. The same projection and model transforms apply across layouts. A large silhouette or trail can extend outside a tile. Open Single or zoom out to see the edges.

## Controls

| Input | Effect |
| --- | --- |
| Left drag, right drag, wheel | Orbit, pan or zoom all visible cameras |
| Hold Shift during a drag or scroll | Change only the tile under the pointer |
| R | Restore the selected game camera and 1:1 framing |
| Up / Down | Previous or next model |
| Left / Right | Previous or next action |
| Space | Pause or resume all tiles |
| Drag the timeline | Pause and seek all tiles within the current interval |
| Comma / Period | Step backward or forward by 1/60 second |
| Home | Restart the preview |
| F | Reverse Flight steering |
| F11 | Switch between fullscreen and windowed mode |
| Esc | Leave Single view or close the viewer |

## What the viewer samples

The viewer supplies repeatable inputs to the real runner presentation, launcher, checkpoint transfer, Badnik and visitor code. The inspection camera can orbit independently of the gameplay camera used for camera-facing poses. Only the presentation runs. There is no live collision simulation, terrain, follow-camera travel or CRT pass.

All tiles share one elapsed time. The slider repeats to give you a short interval to scrub. Breathing, blinks, rolling and other continuous motions keep going across that boundary. For example, Sage’s fragments orbit continuously and Chaos’s water repeats every 3.6 seconds. Events such as launches and victory poses replay at their own durations. **Restart** or **Home** returns every tile to time zero.

**Playfield idle** shows the waiting Ball or the character's dock stance. Most runners wait curled up.

**Menu idle** uses the full-detail 3D portraits and motion from Run Setup and results, including blinks, gestures and hovering. The viewer uses each runner’s gameplay scale for comparison. The menu itself frames each portrait to fill its card.

**Playfield idle** and **Launcher** show the docked Ball. Marine and Emerl roll inside the same translucent shell as Sonic. Sage and Chaos steer with the Ball and animate the circuitry and water faster as speed rises. Eggman stays in his cockpit. Use **Spring** and step through frames 0, 5, 10, 15 and 20 to compare the four sides of a complete turn.

Boost run and Loop share a source motion for most runners. Special selects Target Boost, Flight or Table Smash by Type. During Target Boost, the runner takes double-speed strides for the 0.5-second wind-up, then returns to the normal Boost cadence as the dash begins. Eggman has a fourth victory pose. The empty tiles on Pose 4 identify the rest of the roster.

For a shot on a real table with its lighting and post-processing, use [Prototype](../../docs/PRODUCTION_APPEARANCE.md). The separate F8 spin preview retains its source-clip and tuning controls.

Run the regression after importing the project with `godot --headless --path . --script res://tests/animation_viewer_regression.gd`.
