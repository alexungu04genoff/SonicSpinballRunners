# Animation Viewer

Open **Animation Viewer.cmd** in the project root. It opens fullscreen on the secondary display. Use `& ".\Animation Viewer.cmd" -Windowed` for a window or `& ".\Animation Viewer.cmd" -MenuIdle` to open the animated menu portraits. The viewer reads the local game assets and runs independently of a saved run or baked Act.

## Review a Zone

1. Change **Runners** to **Full level** and open **Review**. Select a Zone from the toolbar, then click one of its six authored appearances. **All Zones** shows the 16 × 6 overview for the current pass. Hover over a cell to read notes or select it to jump there.
2. Use **Four courts** to inspect Traversal, Routing, Scoring and Launch separately. **Full level** joins the four courts using the [existing Atmosphere Lab showcase](../atmosphere_showcase/README.md). It includes all 22 mechanic types, rings and the selected Zone's prop library. The viewer fills missing decor choices by reassigning duplicate slots in memory. The launch lanes remove support under two of the 116 slots, leaving 114 visible props.
3. Use **Backgrounds** to see the full backdrop, near scenery, distant scenery or sky. Try **Front** to look toward the horizon. Some Zones combine all their scenery in the distant layer.
4. Choose **Decor**, **Geometry**, **Mechanics**, **Effects** or **Act terrain** from the group menu for individual models, editor shapes, moving hardware, event effects or the saved board silhouettes. **Variants** compares the current selection under all six appearances. Use **Fit** for individual framing, **Game size** to compare physical scale. In Fit mode the zoom percentage is relative to each tile's fitted view. Grid lines hide when a Ball would span fewer than eight display pixels.
5. In **Review**, switch between **1 · Major issues** for clipping, broken visuals, readability, scale and lighting, and **2 · Polish** for artistic adjustments. **+ Selection** inserts the model or action name in the current notes. Click **Notes** to collapse or reopen the editor. Press Esc to leave text entry.

Each pass stores one status and one notebook per Zone appearance. **Not Reviewed** is the initial state. **Needs Fixes** and **Approved** both count toward the reviewed total. Only an explicit status change counts. Approval requires confirmation for the whole appearance, including scenery, terrain, mechanics and effects. Viewing a tile, typing notes or switching passes never approves anything.

The local file `user://animation_viewer/visual_reviews.json` uses Zone and appearance IDs. Hover over the save message to see its full path. The viewer saves changes automatically and keeps the previous file as a `.bak`. Leave Review open when quitting to resume the same pass, group, selection, framing and notes layout. The menu-idle shortcut still opens portraits. These files are separate from run saves, player preferences and project assets.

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
| Left / Right | Previous or next action or level appearance |
| [ / ] | Previous or next Zone appearance, including while reviewing character lighting |
| Page Up / Page Down | Previous or next model page |
| V | Show or hide visual review |
| Space | Pause or resume all tiles |
| Drag the timeline | Pause and seek all tiles within the current interval |
| Comma / Period | Step backward or forward by 1/60 second |
| Home | Restart the preview |
| F | Fit level pieces or reverse Flight steering for runners |
| F11 | Switch between fullscreen and windowed mode |
| Esc | Leave notes, cancel approval, dismiss the overview, leave Single view or close the viewer |

## What the viewer samples

The viewer supplies repeatable inputs to the real runner presentation, launcher, checkpoint transfer, Badnik and visitor code. The inspection camera can orbit independently of the gameplay camera used for camera-facing poses. Opening Review applies the selected Zone light to characters. Closing it restores the portrait light.

Level tiles use the game's terrain builder, skin pools, mechanic models, atmosphere palettes, lights and animation controllers. The viewer keeps compiled physics bodies outside the scene tree and drives the visuals with a repeatable demonstration cycle. Full level, the courts and backgrounds include fog and weather with random lightning and thunder disabled. Shader effects that use engine time can continue independently of the timeline. The viewer does not simulate collisions, camera travel or the final CRT pass. The first build of a big board can take a few seconds. Cycling appearances reuses the loaded geometry and keeps the camera and playhead in place.

All tiles share one elapsed time. The slider repeats to give you a short interval to scrub. Breathing, blinks, rolling and other continuous motions keep going across that boundary. For example, Sage’s fragments orbit continuously and Chaos’s water repeats every 3.6 seconds. Events such as launches and victory poses replay at their own durations. **Restart** or **Home** returns every tile to time zero.

**Playfield idle** shows the waiting Ball or the character's dock stance. Most runners wait curled up.

**Menu idle** uses the full-detail 3D portraits and motion from Run Setup and results, including blinks, gestures and hovering. The viewer uses each runner’s gameplay scale for comparison. The menu itself frames each portrait to fill its card.

**Playfield idle** and **Launcher** show the docked Ball. Marine and Emerl roll inside the same translucent shell as Sonic. Sage and Chaos steer with the Ball and animate the circuitry and water faster as speed rises. Eggman stays in his cockpit. Use **Spring** and step through frames 0, 5, 10, 15 and 20 to compare the four sides of a complete turn.

Boost run and Loop share a source motion for most runners. Special selects Target Boost, Flight or Table Smash by Type. During Target Boost, the runner takes double-speed strides for the 0.5-second wind-up, then returns to the normal Boost cadence as the dash begins. Eggman has a fourth victory pose. The empty tiles on Pose 4 identify the rest of the roster.

For a shot on a real table with its lighting and post-processing, use [Prototype](../../docs/PRODUCTION_APPEARANCE.md). The separate F8 spin preview retains its source-clip and tuning controls.

After importing the project, run `godot --headless --path . --script res://tests/animation_viewer_regression.gd` for the actor grid and `godot --headless --path . --script res://tests/level_viewer_regression.gd` for level coverage and review persistence.
