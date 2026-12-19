# Act Geometry Editor

## Optional Launch Tube — 2026-11-18

Gameplay now includes **Launch Tube (optional)**. Click dock/path points and press Enter; use **Edit path points** to drag, Shift-click to insert and right-click to remove. Choose Exposed/Tunnel and tune charge duration, speed range, resistance and rollback speed in Properties. The first point is the dock; keep the final tangent and exit approach clear. The nearest dock to the active Act's Spawn owns launch and retry. Routes carve a ramp-textured lane through terrain and collision. Moving a route updates the derived cut at play or bake. Shared Undo/Redo, scaling, H/V mirrors, clipboard, assemblies and save/reopen apply normally. Start with `data/acts/Experiments/Launch Tube Workshop.tres`; see [the complete workflow and behavior](LAUNCH_TUBE.md).

## Qualification — 2026-11-18

The November 17 controls below have now been exercised in an imported, isolated
current-main snapshot. The qualification report records the original failures,
their classification, fixes, actual test receipts and remaining manual review.
See [Editor qualification](EDITOR_QUALIFICATION_2026-11-18.md).

Four corrections protect existing editing behavior: malformed saved terrain
sources are rejected on load/save; exact Size and Decor scale fields no longer
offset entered values because of their minimum/step alignment; and terrain
mirrors preserve scale and frame precision at Act borders. Border mirrors are
checked against independently reflected vertices and real toolbar input.

Free remains the initial snap mode; new terrain brushes remain half-size. In
Absolute Grid, arrow movement snaps the active anchor to the grid. Relative Grid
preserves its existing fractional offset. Changing a layer clears the current
selection; it does not remove objects. Rings and markers have independent layers.
The current palette tab is named **Markers**.

Reusable qualification commands, run against an imported disposable snapshot:

```powershell
& .\tools\verify_act_editor.ps1 -ProjectRoot <snapshot> -OutputDirectory <new-results>
& .\tools\verify_editor_authority.ps1 -ProjectRoot <snapshot> -OutputDirectory <new-results>
```

The first command exports temporary mixed, linked and smoothed fixtures and tests
format-19 persistence, editing, recovery and fresh-process preferences. The second
uses the normal baker and rendered Prototype for all eight themes, including
separate horizontal and vertical linked-assembly cases. It checks disk recipes,
2D collision, object IDs/banks, collisionless 3D transforms, controls, scoring and
zero fallback builds. Neither command edits the production Act pool.

## Workspace, precision and recovery copies — 2026-11-17

The right sidebar now includes **Workspace → Objects / Precision / Recovery**. These controls extend the earlier editor passes below.

- **Objects:** search object types and group names, edit a group name, double-click to frame, and toggle each object's or group's Show / Lock checkboxes. Groups created from the assembly Library use the assembly name. Hidden objects remain in the Act and gameplay; hiding only affects authoring visibility. A group with any hidden or locked member stays protected as a whole. Show / Lock / rename edits support Undo and persist in the Act. The browser can reveal or unlock items even when they cannot be selected on the canvas.
- **Selection filters:** choose All, Terrain, Hardware, Decor, Rings, Markers, Bumpers or a specific hardware type. Canvas clicks, marquee and Ctrl+A respect the filter; touching a group still selects its complete editable membership. The object browser remains an explicit way to select another type. Marquee modes are Touching, Fully enclosed, and Directional: drag right for enclosure, left for touching. **Ctrl+A** reveals all five layers and selects matching unlocked objects and their groups; individually hidden objects stay hidden. Use **Reveal all hidden objects** to restore them.
- **X / Y during a drag:** toggle movement along one axis. Press the same key again to release it. Shift still snaps and Alt still moves freely; the locked coordinate never snaps accidentally. Supports object/group movement, ring endpoints and lifecycle markers. The lock ends when the gesture ends or is cancelled.
- **Ctrl+M / Precision:** enter X/Y movement, rotation delta and a scale percentage or target width/height. Rotation, proportional scaling and translation use the selected pivot, in that order, as one Undo step. Dimensions are local pixels. Width/height use actual selection bounds, including fixed hardware dimensions; an unreachable target or invalid physical size rejects the whole edit. No automatic snapping or boundary clamping is added.
- **Ctrl+Alt+V:** paste in place. **Ctrl+D** duplicates one grid step diagonally; move that copy to establish a different spacing, then **Ctrl+Shift+D** repeats that offset. Undo/Redo also restores the recorded offset. Precision can create rows or grids with exact X/Y spacing: the original occupies the first cell, with at most 256 total positions and 20,000 new objects per operation. Copies receive fresh identities and isolated internal links. The entire operation rejects if it cannot fit exactly and commits as one Undo step otherwise; enlarge the grid first when necessary. Ordinary Ctrl+V and cursor paste retain their shared boundary adjustment.
- **H / V:** mirror a mixed selection around its chosen pivot. Relative positions, internal bank links and source history remain intact. Flippers swap handedness; triangles reflect their actual collision shape; rails, patrols, teleporter exits and directional forces follow the reflection. Ring ellipses preserve sampled spacing, and Decor mirrors its presentation. Activation remains horizontal and structural connectors remain attached to borders.
- **Recovery:** enabled by default, autosave writes a changed, committed document every 30 seconds to `user://act_editor_recovery`. It keeps one automatic copy per saved source path, or per unsaved editing session. **Ctrl+K** creates a named checkpoint retained separately; **Save recovery copy now** forces a current snapshot. Saves use the Act's validated atomic save path and never overwrite the authored source. Restore opens an unsaved copy and retains the normal unsaved-changes prompt. Before replacing a dirty document during recovery, a separate **Before recovery** checkpoint protects it without overwriting the chosen autosave. Recovery also lists valid backup filenames left by interrupted saves. Copies are local recovery files, not a persistent Undo stack; uncommitted field drafts are not autosaved.
- **Remembered preferences:** `user://act_editor_preferences.cfg` stores snap/grid step, pivot mode, transform handles, guide settings, five layer toggles, selection filter, marquee mode and autosave preference. Camera position, zoom and cursor pivot are stored per Act path. The editor reopens the last saved Act and restores its view. These preferences do not add document Undo steps. An unsaved Act is recovered through Recovery rather than silently reopening it.

Per-object visibility is optional authoring metadata in format 19, alongside groups, locks and source backups. Visibility alone does not change gameplay/bake fingerprints. Mirroring actual geometry does. **0 / Show all layers** affects layer preferences; **Reveal all hidden objects** clears per-object hiding as an undoable document edit.

Historical verification on November 17 was source review and `git diff --check` only, under the concurrent GPU-work restriction. The November 18 qualification above supersedes that pending status; its report separates automated checks, native input evidence and remaining manual feel review.

## Selection, clipboard and recovery — 2026-11-17

Properties now includes **Transform**, **Layers** and **Library** tabs. These controls supersede older snapping and patrol shortcuts below.

- **Hold Ctrl while placing** to snap to the center of the grid square under the pointer. The preview follows the same position for clicks and palette drops. The **Step** selector sets the square size to one, half or quarter cell. Terrain centers its rotated, scaled footprint and stays inside the Act. Release Ctrl to resume the current snap mode, or hold Alt for free placement. In Select / Move, Ctrl-click still toggles selection.

- **S** cycles Free (default), Relative Grid and Absolute Grid. The shared step is one, half or quarter cell. **Shift** temporarily enables Relative Grid in Free mode; **Alt** always moves freely. Relative Grid snaps the movement delta. Absolute Grid snaps the active anchor once. Both preserve every other selected item's relative offset, including objects originally placed with Alt. New placements have no previous anchor, so either grid mode aligns them to the grid. Arrows move one pixel in Free mode and one grid step otherwise.
- **T** toggles transform handles: corners scale uniformly, the round handle rotates. Shift uses 10% / 15° steps. Choose a center, active-item or cursor pivot; **C** fixes the pivot at the cursor. Bracket and rotation shortcuts use this pivot too. Bounds show pixel/cell dimensions; two independent objects or groups also show center distance and X/Y offsets. Align edges/centers or distribute centers in Transform; groups move as units.
- **Ctrl+G / Ctrl+Shift+G** groups / ungroups objects. **Ctrl+L / Ctrl+Shift+L** locks the selection / unlocks all. Groups and locks save with the Act and support Undo. Locked objects stay visible but cannot be selected, moved or deleted, including through Ctrl+A. Clicking a group reveals its member layers to avoid moving only half the group. Groups exclude lifecycle markers.
- **Ctrl+C / Ctrl+X / Ctrl+V** copies / cuts / pastes objects. **Ctrl+Shift+V** centers a paste at the cursor; **Ctrl+D** duplicates through the same clipboard path. Each paste assigns fresh object, ring-pattern, decor and bank IDs. Complete bank objectives reconnect only to copied targets; partial objectives and outside links are omitted. Groups and smoothing history survive; copies start unlocked. One shared boundary adjustment preserves spacing. Cross-cell-size paste preserves cell proportions; invalid dimensions reject the whole paste. Clipboard survives New/Load within the session. Lifecycle markers and connectors are never copied; Cut never removes uncopied markers.
- **1–5** toggle Terrain / Hardware / Decor / Rings / Markers. **Ctrl+1–5** solos a layer; repeating that solo restores previous visibility. **0** shows all. Visibility does not edit the Act or add Undo steps. Ctrl+A reveals all layers and selects unlocked content.
- **Ctrl+E** saves a named assembly in the local Library. Double-click an entry or choose Place, then click to stamp copies; Escape exits. Assemblies preserve transforms, internal banks and source history. Each placed assembly becomes a group. Native Act recipes in `user://act_editor_assemblies` survive restarts.
- **U / Unsmooth** restores sources from a new Merge, Smooth or Merge + Smooth edit. Up to 16 nested source levels survive save/load, copies and assemblies. Recovery follows later movement, uniform scaling, rotation and mirrors, validates atomically and supports Undo. Old composites without backups cannot reconstruct lost geometry; use session Undo if still available. **Ctrl+Z / Ctrl+Shift+Z** retain the existing 100-edit session Undo/Redo history.
- **Ctrl+Shift+drag Buzz** edits an existing patrol, even with its placement brush active. Start from the anchor or the selected patrol line, or add Ctrl+Shift during a move drag from the anchor. A selected endpoint handle also works without modifiers. The anchor stays fixed and releasing the drag commits one Undo step. On empty space, Ctrl+Shift+drag places a new Buzz and draws its patrol. **F1** lists the shortcuts.

Groups, locks and source backups are optional authoring metadata in format 19. They affect editor dirty/save validation, but do not change gameplay/bake fingerprints by themselves.

Historical verification on November 17 was source review and `git diff --check` only. The November 18 qualification above now covers these operations, including transformed source recovery, copied bank isolation, layer restoration and repeated assembly placement.

## Scalable editing controls — 2026-11-17

The Terrain palette starts with filled triangles, then squares and rectangles. **0.5× steps** is on by default beside **Size − / Size +**. Each click adds or subtracts half the object's original size, so a new 0.5× terrain brush grows to 1× and then 1.5×. A group scales proportionally around its pivot, using the active object's size for the step. Rings use half-cell steps for horizontal radius or line spacing, goals use half a cell of diameter, and connectors use whole cells. Uncheck the box for proportional 10% button sizing. The editor remembers your choice.

New terrain brushes, including palette drag-and-drop, start at **0.5×**. Existing placements retain their saved size. Terrain and manual Decor support **0.125–8×**; terrain presets include half, original, double and larger sizes. **[ / ]** and **Shift+wheel** divide/multiply size by 1.1. **Shift+[ / Shift+]** halve/double it. Hardware uses its actual physical dimensions and keeps its validated type-specific limits; flipper length now spans **0.25–4×**. Speeds, strengths, scoring and timers do not scale. Ring patterns scale their spacing with their extent, preserving density relative to the pattern.

**Ctrl+A / Select All** reveals and selects terrain, gameplay, Decor, ring patterns, Spawn, Goal and Activation. **Group drags are free by default**; hold **Shift** to snap the shared offset to the current terrain grid step. Group arrows move one pixel, or one grid step with Shift. The same offset moves every selected item; terrain and lifecycle bounds constrain the whole group together. Box selection and Ctrl-click also support lifecycle markers. Entry/Exit remain structural connectors attached to grid borders.

**R / Shift+R** rotates a mixed selection by ±15°; **Alt+R / Alt+Shift+R** uses ±1°. Rotation and scaling use the selected center, active-item or cursor pivot, in one undo step. Ring lines and ellipses use the common rotation controls, including the exact Angle field. Buzz rotation turns its patrol, swept collision sensor and presentation together. Spawn has no physical size, Goal is rotationally symmetric, and Activation remains a horizontal checkpoint line. Invalid group transforms reject atomically with a reason.

**B / Boundary** enters grid-boundary editing. Drag the right or bottom handle to change one dimension, or the corner to change both, in whole cells. Clicking elsewhere in this mode places the bottom-right corner at that grid intersection. Arrow keys add/remove one row or column; Shift changes five. Esc/right-click exits. Resizing preserves coordinates and rejects invalid shrinking without deleting or moving content; width/height fields remain available. Enlarge the grid first when a selected layout needs more space to move or rotate.

**F** frames the selection, **Shift+F** fits the grid, **Ctrl+D** duplicates mixed object selections with fresh identities, and **F1 / Shortcuts** opens the controls reference. Copy/duplicate keeps the existing object clipboard contract; singleton lifecycle markers are not duplicated. Text fields retain their usual editing shortcuts.

Launch previews start **enabled**, with flippers using **Launch strength / typical catch**, independent of a placed Spawn. Drop from spawn remains an optional guide mode. **P / Guides** toggles the overlays. Guides remain examples, not collision-aware reachability guarantees.

Historical validation on November 17 was source review only while other collaborators worked on GPU changes. The November 18 qualification above includes runtime checks and rendered collision/presentation comparisons. Boundary-handle ergonomics and preferred camera/guide readability remain manual feel questions.

This section supersedes the narrower controls and defaults below.

## Current interaction controls — 2026-11-08

**Shift + wheel** resizes every Gameplay type, both the placement brush and selected objects. It changes the dimensions used by collision and presentation, preserves anchors/IDs/angles, and never zooms. Bumpers, switches and Buzz change size; paddles change length; Gates, Springs, Slingshots, Spinners and Dash Panels change width; fields and Teleporters change radius; Drop Banks change target spacing; rails scale their control points and width; Lane Barriers scale their post positions and radius. Buzz patrol length uses **Ctrl+Shift+drag** or endpoint handles. Inspector limits and geometry validation still apply.

The same gesture changes terrain between its supported **0.5× / 1×** sizes, Decor scale within **0.85–1.15×**, a ring pattern's extent around its center, Goal diameter, and a selected connector's whole-cell width. A line-ring brush or a one-ring pattern changes spacing; ring collection size remains fixed. Mixed selections resize around each object's existing anchor in one undo step. Spawn and Activation are position metadata, not scalable physical objects. Entry/Exit remain whole-cell structural connectors; Alt does not make them fractional.

**Alt** frees terrain, Gameplay, Decor, ring endpoints, lifecycle positions, rail/post control points, Teleporter OUT and Buzz patrol handles. Pressing Alt after a drag starts also works. Releasing it without moving the pointer preserves the free position through mouse-up. Alt-click cycles overlapping items; Ctrl+Alt-click includes covered items in a selection.

**Ctrl+C / Ctrl+V**, or **Copy / Paste** in Properties, copy a single object or a mixed/box selection of terrain, Gameplay, Decor and ring patterns. Each paste is one undo step, selects the new objects, and offsets the saved snapshot by another snap step diagonally. Terrain bounds clamp the entire group together. New object, ring, Decor and bank IDs prevent shared progress. Fully copied Switch Banks retain links among copied objects; links to uncopied originals are omitted. The clipboard survives New/Load in the same editor session. Singleton Act lifecycle markers are not part of this object clipboard. Text fields retain ordinary text copy/paste.

Selected objects and placement ghosts show directional trajectory guides with a readable legend. Springs and active Slingshots use their authored launch speed; Dash Panels, magnetic fields and enemy contacts use shared runtime response helpers. Rails integrate slope, height and drag, including rollback. Teleporters show the outgoing arc, passive hardware shows representative rebounds, and sensors explicitly show pass-through. Terrain samples up to three exposed edges. Flippers retain production contact probes and their spawn/typical-catch controls. The Gameplay inspector offers Balanced/Floaty for all guides. Incoming-speed examples use 300 px/s (rail entry honors any higher minimum), not a guaranteed player shot. Later obstacles, steering and live session modifiers are excluded; these guides do not prove reachability.

Checks: `editor_interaction_regression.gd` exercises the complete palette, late-Alt gestures, save/load, mixed clipboard identity/link handling and guide math, with optional rendered captures. Existing gameplay, pinball, bank, enemy, box-selection, composite and flipper-probe regressions cover their respective paths. Manual review should focus on guide readability at the preferred zoom and flipper timing in Play Act.

The current controls above supersede narrower controls described in the historical format milestones below.

**Act scoring (format 15):** Act Markers now exposes an optional Score Target. Rings supports independent timed respawns and opt-in Bonus Racks; Spinner Goals and repeatable Switch Banks use the shared score pipeline. See [Act scoring, settings, examples and migration](ACT_SCORING.md).

**Current authored gimmicks (format 13):** Gameplay now includes one-way gates, colored switches/banks, instant springs and scalable bumpers. The separate **Rings** tab offers line and circle/ellipse drawing with optional fill. **Pinball Example** opens the switch/gate/spring objective as an editable copy. See [controls, lifecycle, format and verification](AUTHORED_GIMMICKS.md); historical format notes below describe earlier milestones.

This standalone scene edits **one Act**, initially **12 columns × 12 rows**, with terrain, gameplay objects and optional Act markers. A system-owned red gutter appears below the terrain; it adds no terrain row. Authoring Resources remain independent of the existing generator, playable layouts and physics.

## Launch

Double-click **Act Geometry Editor.cmd**, or open `scenes/act_geometry_editor.tscn` in Godot and press **F6**. F5 opens Prototype; editor Play launches the current Act through Prototype.

```powershell
& 'C:\Program Files\Godot\Godot.exe' --path 'E:\Sonic Spinball Runners' --rendering-method forward_plus --rendering-driver d3d12 res://scenes/act_geometry_editor.tscn
```

The Windows launcher opens the authoring canvas with Forward+ on Direct3D 12. **Play Act** opens the game with Forward+ on Vulkan. Pass `-RenderingDriver vulkan` to the editor launcher for a Vulkan session. To select another Godot installation, pass `-GodotPath 'D:\Tools\Godot.exe'`.

## Build an Act

1. Choose **Terrain**, **Gameplay**, **Act Markers**, **Decor** or **Rings**. Click a tool; terrain and gameplay-object palette items can also be dragged onto the canvas. **Rings** draws trails and ellipses directly on the canvas. Terrain supports search by name/size and family filtering.
2. Terrain and gameplay stamps show a cursor preview; click to place and keep clicking to repeat. Act markers select themselves after placement; choose the tool again to replace a marker.
3. Press **Esc**, right-click, or choose **Select / Move**. Click terrain, gameplay or a marker, then drag to move it. Hold **Alt** for free movement, including terrain.
4. Rotate terrain/gameplay, flip terrain, or delete any selection. With a terrain/gameplay stamp active, transforms change the next stamp instead. Markers have no rotation or flip controls.
5. Save, close, return later and Load the saved file to continue editing.

| Action | Shortcut |
| --- | --- |
| Select / cancel current gesture | Esc or right-click |
| Rotate terrain 90° / gameplay object 15° clockwise | R |
| Rotate gameplay object 15° counterclockwise | Shift+R |
| Set exact terrain, gameplay or decor angle | Angle field, then Enter |
| Rotate by one degree | −1° / +1° buttons, or Alt+Shift+R / Alt+R |
| Flip terrain along screen horizontal / vertical axis | H / V |
| Delete selected terrain, object or Act marker | Delete or Backspace |
| Move terrain by the chosen snap step; other selections by one cell | Arrow keys |
| Move terrain, gameplay object or lifecycle marker one local pixel | Alt+Arrow keys |
| Free terrain / gameplay / lifecycle-marker position while placing / dragging | Hold Alt |
| Cycle terrain, gameplay objects and lifecycle markers under the cursor | Alt-click without dragging |
| Toggle terrain in a multi-selection / reach covered terrain | Ctrl-click / Ctrl+Alt-click |
| Duplicate a single terrain piece, gameplay object or ring trail | Ctrl+D or Duplicate |
| Copy / paste selected objects, including mixed selections | Ctrl+C / Ctrl+V or Copy / Paste |
| Resize the brush or selected objects within supported limits | Shift+mouse wheel |
| Undo / redo | Ctrl+Z / Ctrl+Y or Ctrl+Shift+Z |
| Zoom / pan / restore overview | Mouse wheel / middle-drag / Fit Grid |
| New / Load / Save / Save As | Ctrl+N / Ctrl+O / Ctrl+S / Ctrl+Shift+S |

Text fields retain normal text-editing shortcuts. Undo/redo covers terrain, connectors, lifecycle markers, gameplay objects, ring trails, names and cell size, retaining up to 100 edits per session. Each completed pointer drag adds at most one edit. Activation moves vertically only; Entry/Exit move horizontally only.

The default grid has 144 **cells**, with 13 major boundary intersections along each axis. **Snap: ½ cell** adds a visible half-cell subgrid and snaps terrain stamping, dragging and arrow nudges to half cells. **Snap: 1 cell** restores the original spacing. Alt temporarily bypasses either grid; Alt+Arrow moves terrain by one local authoring pixel. Releasing Alt without moving the pointer retains the exact free position. Alt-click without dragging still cycles overlapping pieces.

**Size: 0.5×** uniformly halves the active terrain brush or one selected piece; **Size: 1×** restores its original size. Filled stamps, open walls and composites share this control. A half-size 1×3 stamp occupies 0.5×1.5 cells, or 1.5×0.5 after a quarter-turn. Scaling keeps the transformed frame's top-left position where possible. The full scaled frame must fit inside the Act; rotation or restoring size near a border can move it inward. The grid and size controls do not change gameplay-object dimensions or connector widths.

**Overlaps are allowed.** Frames reserve no cells. Selection tests actual scaled polygons or proximity to open wall segments. Gameplay objects appear above terrain; the last-placed item in each of those layers wins. Lifecycle markers appear above both. Alt-click cycles overlapping terrain, gameplay objects and lifecycle markers, including covered pieces. Dashed frames are guides, not terrain. Terrain rotation remains in quarter-turns.

Cell size specifies saved local authoring pixels per cell. It does not change terrain grid anchors or footprints, or rescale existing object positions. Gameplay-object preview dimensions follow cell size around their unchanged authored origins. The fitted view scales the Act to the window; zoom controls on-screen size. Grid dimensions are stored in the Resource; this MVP creates 12×12 Acts without a grid-resize tool.

## Composite terrain: Merge and Smooth

1. Enter **Select / Move**, then **Ctrl-click** the filled terrain pieces you want to combine. Every selected piece highlights. Ctrl-click again removes a piece; Ctrl+Alt-click reaches covered terrain. An ordinary click selects one piece; empty space clears selection.
2. Choose **Merge** for an exact geometric union, or **Merge + Smooth** to round the resulting contour conservatively. **Smooth** operates on one selected filled stamp or existing composite.
3. Inspect the **gold preview outline**: this is the proposed collision silhouette. Strength runs from **0% to 500%**, in 25% steps. Enable **Only smooth joins** with Merge + Smooth to round connections while keeping original corners and triangle tips exact. Enable **Preserve angle** and enter **1–179°** (default 90°) to protect matching corners within 1°. Each change starts from the original preview geometry, so adjusting these controls does not accumulate smoothing or history entries. Merge ignores smoothing controls.
4. To protect individual points, click the hollow **corner dots** in a Smooth or Merge + Smooth preview. A **pink filled dot** means that corner will not smooth. Click it again to release it, or use **Clear pins** to release all manual protection. Leave Only smooth joins and Preserve angle off when you want to round everything except your chosen points.
5. Choose **Apply** to replace the selected sources with one editable **CompositeTerrain**. **Cancel**, Esc or right-click discards the preview. Zoom, pan and Fit Grid remain available while other edits are paused.
6. **Ctrl+Z** restores all original pieces, their transforms, order and selection in one step. Redo recreates the exact composite. Later, select that composite with another primitive or composite and merge again.

The operation uses the actual transformed filled polygons, never their rectangular frames. Overlap and shared edges are supported. V1 requires one simple connected solid: disconnected islands, point-only connections and holes are rejected with a message. Add a bridging or hole-filling stamp, then try again. Filled U stamps have two lobes meeting at their bottom midpoint; a bridge is required to turn both lobes into a single valid solid. No source geometry changes after a failed operation.

Only closed terrain participates: triangles, curved slopes, rectangles, circles, ovals, capsules, bumps, filled U/S and existing composites. Open walls, diagonal rails, L/J curves and open U/S disable these operations with an explanation. Gameplay objects, rings and connectors never participate.

Smoothing rounds local corners using bounded quadratic segments. At 75%, each corner setback remains at most **0.15 canonical cell** and **18.75% of either adjacent edge**. At 200%, those limits grow to **0.4 canonical cell** and **45% of either edge**. At 500%, the distance reaches **1 canonical cell**, still capped at **45% of either edge**, keeping adjacent rounded corners separated. A half-size terrain piece scales those distances too. Stronger curves receive more samples; gentle existing curve samples remain intact.

Enable **Whole contour** for broader rounding, especially when a previously smoothed outline contains many short segments. It samples the perimeter evenly and relaxes neighboring points, while keeping pinned and angle-protected corners exact. Strength controls how far the curve relaxes. This mode stops before exceeding the current area-change budget and reports that limit beside the controls. Use **Allow reshaping** for the larger 25% budget. **Only smooth joins** is unavailable in this mode because relaxation spans the outline. Whole-contour smoothing is optional; ordinary local corner smoothing remains the default.

**Apply disabled?** The reason appears beside the controls and in Apply's tooltip. By default, smoothing rejects more than **5% net area change**. Small triangles can reach this limit at high strength. Reduce strength, pin corners, or enable **Allow reshaping** to explicitly permit up to **25%** area change. Microscopic edges, self-intersections and failed triangulation or solid decomposition always reject. These limits are authoring tuning, not automatic cleanup or a promise that every contour works at every strength. Inspect the gold collision outline before applying.

**Preserve angle** is a preview option, initially off. It measures the smaller angle between neighboring edges for both convex corners and concave notches, independent of rotation, mirroring or outline winding. For example, 45° protects the acute tips of a right isosceles triangle; 90° protects square corners. It cannot reconstruct corners already rounded by a previously applied operation; undo that operation first if needed.

**Only smooth joins** is initially off and works during **Merge + Smooth**. It identifies exposed boundary transitions between the currently selected source pieces and protects vertices whose neighboring edges already belong to one source outline. Contained pieces introduce no exposed joins. A composite can participate in a new merge, but previously merged source seams are not stored, so this option disables single-piece Smooth. Undo a previous merge to recover its original pieces when needed. Angle protection can further restrict which new joins round.

**Corner pins** target the original outline's existing corners, including triangle tips, square corners and fractional-coordinate joins. Dots stay at those source points while the gold preview rounds around them. Gentle curve samples already bypass smoothing and do not need dots. Pins remain set while adjusting strength, angle protection or join-only mode. They also remain available when an invalid preview hides the gold outline, allowing you to protect corners and retry. Empty-space clicks do not add points or reshape terrain. Zoom in to distinguish nearby dots.

The final protected outline is saved exactly, with no runtime smoothing or additional stored geometry. Existing format-6 composites continue loading unchanged; new strengths up to 500% use the same format. Join detection, angle protection and manual pins are preview settings, not persistent recipes. Apply or Cancel clears pins; a later smoothing operation starts with no pinned points. Previously rounded corners cannot be reconstructed by placing a pin.

A composite supports snapped or Alt-free movement, half size, arrow nudges, deletion, duplication, quarter-turns and horizontal/vertical mirrors. Internal outline vertices retain their fractional coordinates; moving or saving never snaps them. Ctrl+D offsets a single terrain copy by the chosen snap step diagonally, clamped to the Act bounds. Multi-selection supports merging and deletion; select one piece before moving, scaling, rotating or duplicating it.

The saved final contour is the sole geometry source for editor drawing, hit testing, runtime 2D solid collision and Green Hill extrusion. Runtime does not re-run composite union or smoothing. Removed sources produce no internal walls or seams. Separate unmerged terrain still keeps its own collision and presentation behavior.

## Gameplay objects

The **Gameplay** tab contains **Round Bumper**, **Triangle Bumper / Sling**, **Left Flipper**, **Right Flipper**, **One-Way Gate**, **Switch Target**, **Spring**, **Spinner**, **Magnetic Field** and **Elevated Ramp / Rail**. Ring drawing has its own **Rings** tab. Cyan bumpers, yellow flippers and tiny gold rings are distinct from terrain geometry. These are collisionless authoring previews: they do not fire, swing, collect, collide or create physics bodies.

- **Anchors:** a round bumper uses its center; a flipper uses its pivot. A triangle bumper retains the same origin relative to its uniformly scaled silhouette. The small crosshair marks this point. Preview sizing never shifts the authored position.
- **Position:** normal placement and dragging snap the anchor to the nearest grid intersection. Hold **Alt** to use continuous local-pixel coordinates, including while a drag is already in progress. The canvas reports **SNAP ON** or **FREE MOVE**. Releasing Alt without moving the pointer does not round a freely placed position; later pointer movement resumes snapping. Arrow nudges preserve the existing fractional offset.
- **Rotation:** **R / Shift+R** changes gameplay orientation by **+15° / −15°**. The **−1° / +1°** buttons and **Alt+Shift+R / Alt+R** provide one-degree adjustments for terrain, gameplay objects and decor. Enter decimal degrees in **Angle** for finer control. Gameplay angles remain actual resting orientations, clockwise in the canvas's down-positive Y coordinates, without rounding or wrapping. Terrain retains its coarse 90° Rotate action and gains an additional precise rotation after its quarter-turn, mirrors and scale. Fine terrain rotation preserves the frame center when space allows; near the Act border, its bounding frame moves inward to fit. A rotation whose frame cannot fit is rejected. Filled terrain, open walls, composites and the active terrain brush all support fine rotation.
- **Flippers:** the paddle, pivot, handedness label and curved swing arrow show future motion direction. Left and right defaults match the runtime resting orientations, about 18.33° and 161.67°. Changing the handedness selector changes swing direction while retaining the exact authored pivot and angle.
- **Duplication:** Ctrl+D copies the selected gameplay object and offsets it by one cell in both axes. Its fractional position and angle remain intact; the copy is selected. Undo treats duplication as one edit.

The standard round bumper has **diameter `0.5 × cell_size`** and **radius `0.25 × cell_size`**, centered on its authored position. At the default 50 px cell size, that is a 25 px diameter and 12.5 px radius. Drawing, placement previews and selection resolve the same size from the Act's cell size; changing cell size preserves its center and updates its diameter. No per-placement radius or file conversion is needed.

The sling's dominant dimension is **0.6 cell** (about 0.567 cell wide). Each flipper has a **0.65-cell pivot-to-tip centerline**, a 0.05-cell cap radius and a thin 0.1-cell body: **0.75 cell overall length**. At the default 50 px cell size, the sling is about 28.33×30 px and the flipper body is 37.5×5 px before rotation. Both hands retain their resting angles and swing direction; swing guides use the same reduced centerline length.

Tune shared authored gameplay dimensions in `scripts/act_dimensions.gd`; both the editor and authored runtime consume them. `scripts/act_editor/preview_dimensions.gd` keeps compact Spawn rings (0.24-cell diameter), pivot crosshairs, guide arrows, connector handles and outline widths. Small annotation units clamp at extreme zoom levels for readability; object silhouettes retain their exact cell-relative proportions. Connector span lengths and the full-width Activation line remain unchanged. Palette icons fit their thumbnail boxes independently of canvas scale. Generated tables retain their existing physics dimensions.

Saved object records still contain only type, exact local position and angle. Preview size is derived separately and is never baked into position, stored as a new transform or used to rescale saved coordinates. Spawn position is likewise independent of its indicator size. Terrain definitions keep their exact cell footprints.

The Act's top-left is local `(0, 0)`, with X right and Y down. Gameplay placements store exact `Vector2` local pixels independently of cells. Existing objects can move beyond the grid boundary; their values are preserved, with no collision, occupancy or reachability restriction. Palette placement starts inside the visible Act. For example, `(438.5, 271.25)` remains fractional after save/restart/load.

## Decor slots

The **Decor** palette offers Small, Medium, Large and Landmark slots. Place them on raised terrain. The canvas shows each prop’s footprint at gameplay scale in the selected preview theme. Free placement is the default, with optional grid snapping and Alt override. Select to drag, edit type/hint, exact X/Y and any **Angle °**, or adjust scale from 0.125 to 8. **R / Shift+R**, **Ctrl+D**, **Delete**, undo/redo and overlap cycling work with decor. **Show decor slots** hides only the markers and their hit targets.

**Big the Cat** has one required spot of his own. In Decor, click the Big the Cat tool and place the purple **BIG** marker on a quiet bank. Click again to move it, or use **Find a spot** for a suggestion. Scatter leaves room for it. **Clear** removes the marker and blocks Save and Save As until you place it again inside the Act. You can undo placement, relocation and clearing. Older Acts get a suggested position on load. Save to keep it.

The footprint previews a Medium prop from the selected theme. Equipping Froggy replaces that prop with Big fishing in every active Act. When Big is the runner, look for Froggy instead. Changing the spot alone requires no terrain rebake.

Slots store generic types, surface/edge/either hints and stable IDs, never Green Hill mesh names. The inspector reports unsupported anchors; those remain saveable but do not spawn over the playable floor. Green Hill currently supplies palms, flowers, rock clusters, shrubs, checker pedestals and a decorative loop. See [Decor Slots](DECOR_SLOTS.md) for three example Acts, captures, deterministic resolution and the future-skin contract.

## Ring trails

Choose **Rings → Trail / Line Draw**, then click once for one ring, or drag in any direction for an evenly spaced trail. Release to commit the whole trail as **one undo step**. The tool stays active for repeated trails. Esc or right-click cancels an unfinished gesture and returns to selection mode. For circles, ellipses and filled pools, see [the Circle / Ellipse Draw workflow](AUTHORED_GIMMICKS.md#rings--circle--ellipse-draw).

Endpoints snap to grid intersections normally; hold **Alt** for exact local-pixel endpoints. Intermediate rings are linearly interpolated and never individually grid-snapped, so diagonal trails stay smooth. Releasing Alt without moving does not re-snap the current preview. Ring placement can overlap filled terrain and other objects; no occupancy, collision or reachability correction occurs.

The compact **Spacing** field defaults to **0.4 cells between centers**. Both endpoints are included: the tool fits equal intervals no wider than the chosen spacing, so actual spacing may be slightly smaller. Coincident endpoints produce one ring. Spacing edits affect the selected trail or the next trail when none is selected. Each record stores its endpoints and spacing in local pixels, so later cell-size or preview changes do not reposition existing rings.

In **Select / Move**, click any ring to select the whole trail. Drag its body to move both endpoints together; once selected, drag either small endpoint handle to reshape the trail. A single ring moves as one point. Normal group movement snaps the start while preserving the trail's relative shape. Alt enables free movement; arrows move one cell and Alt+arrows move one pixel. Delete removes the whole trail, and Ctrl+D duplicates it one cell diagonally. Creation, movement, endpoint edits, spacing changes, duplication and deletion use the shared undo/redo history. Alt-click includes ring trails when cycling overlapping items.

Rings have a **0.18-cell diameter**, centralized as `RING_RADIUS_CELLS` in `scripts/act_dimensions.gd`. Selection adds only a faint endpoint line and small handles. `ring_trails.gd` owns deterministic generation and default spacing; it has no runtime dependencies. The main Green Hill app uses this function to populate its existing `RingField`, scoring, special meter, Scorecraft and pickup presentation. A trail is limited to 4,096 rings to reject unbounded resource input without freezing the editor.

The editor remains **authoring and persistence only**. Load its saved file through the main Green Hill app's **Level source / Load Act…** controls to play the exact trails using normal ring collection and character systems. See [playfield sources](PLAYFIELD_SOURCES.md).

## Entry and Exit

Each Act can have one **Entry on the bottom border** and one **Exit on the top border**. Both are green spans covering contiguous cells. Drafts may leave either unset.

The **Act Markers** category includes these tools alongside **Activation Trigger** and **Spawn Point**. Entry/Exit also retain their quick-access buttons above the canvas.

- Choose **Entry (bottom)** or **Exit (top)**, then click or drag along the corresponding border. A click makes a one-cell span. Dragging in either direction includes the first and last cells; it replaces that connector if one already exists. Starting or releasing on the wrong border/interior does not create a connector.
- After placement, the connector is selected. Drag its middle to move while keeping its width; drag either endpoint handle to resize. Left/right arrows nudge it by one cell. Spans stay inside their boundary and at least one cell wide.
- **Delete** removes the selected connector. **Undo / Redo** handles each completed gesture as one edit. **Esc** or right-click cancels an unfinished gesture.
- In Select mode, clicking green spans selects connectors. **Alt-click** reaches terrain or gameplay objects beneath them. Connectors do not occupy cells, cut terrain or compile collision geometry.

The metadata row reports, for example, `Entry: width 2 · cells 7–8`. Cell indices start at zero. A span starting at X=7 with width=2 runs from grid boundary X=7 to X=9.

**Compatibility uses width only.** An Exit at X=1, width=3 is compatible with an Entry at X=8, width=3. `ActGeometry.compatible(previous_exit, next_entry)` compares positive integer widths and ignores horizontal positions; unset connectors are not compatible. Actual horizontal alignment of whole Acts belongs to a future runtime assembler.

## Activation, Spawn and the red gutter

Choose **Act Markers → Activation Trigger**, then click inside the terrain grid. The cyan dashed horizontal guide spans the full Act width. Drag it vertically or use Up/Down arrows. Position snaps to the grid by default; Alt allows a fine local Y. The upward arrow records its intended future meaning: crossing upward activates this Act as the checkpoint. Entering through the green Entry connector alone will not activate it.

Choose **Spawn Point**, then click inside the grid. Drag its marked anchor to move it. Default movement snaps to grid intersections; hold Alt for continuous exact local X/Y. A freely placed point stays fractional after releasing Alt, saving and reloading. For Act 1 this point will be the initial launch position; for an active Act it will be the future respawn location. No launch direction is authored in this milestone.

Each marker is optional and unique. Choosing its tool again replaces it. Click a marker to select it; Delete removes it. Alt-click cycles markers, gameplay objects and terrain at shared positions; Alt-drag retains the selected target. Each completed drag, replacement or deletion is one undo step. Esc cancels an unfinished edit.

Activation Y must be finite and satisfy `0 <= Y < Act height`. Spawn coordinates must be finite with `0 <= X < Act width` and `0 <= Y < Act height`. These are local-pixel bounds: the bottom and right boundaries are excluded. Invalid moves or placements report the problem and preserve the previous marker; they never clamp it to another location. A cell-size edit that would place a marker outside these bounds is rejected with a message. Unset markers remain valid, saveable drafts.

The translucent **red gutter** begins at the true bottom terrain boundary and spans one cell-height below it, using shared `ActGeometry.RED_GUTTER_CELLS`. It has no grid lines, terrain row index, editable marker or placement tool. Terrain clicks and palette drops cannot place anything there. Its height is derived from cell size and is not copied into each Act file; `terrain_bounds()` and `red_gutter_bounds()` expose the two distinct local rectangles.

The concepts remain separate: Entry is the physical connection, Activation is the upward checkpoint crossing, the red gutter provides recovery space below the active Act, and Spawn is its restart location. **No gameplay physics run in this editor.** The [main Green Hill app](PLAYFIELD_SOURCES.md) detects upward Activation/Exit crossings as debug events and uses the gutter's bottom for normal drain/reset to Spawn. Checkpoint transfers between multiple Acts remain future work.

## File workflow

**Save** creates or updates a `.tres` file; **Save As** chooses another destination. The dialog starts in persistent `user://acts`, outside the checkout, and allows other locations. The header shows the open file path and unsaved marker.

After restarting, choose **Load** and select your file. Geometry, order, title, grid/cell sizes, transforms, connector starts/widths, gameplay-object types, exact local positions and angles, Activation Y and Spawn position return exactly. History, palette selection and view position are session-only.

New, Load, Example, Close and the operating-system close button offer **Save / Discard / Cancel** when edits exist. Canceling Save As or a failed save keeps edits open. Saving validates a temporary sibling Resource by reloading and comparing its content, then replaces the destination with recovery handling for the old file. Forced termination before saving can still lose unsaved edits.

**Example** opens `data/acts/curve_garden.tres` as a new editable copy. Its 18 terrain placements include solid/open U and S curves, broad bumps, large triangles/diagonals, mirrors and deliberate overlaps. Four gameplay objects add a round bumper at `(438.5, 271.25)`, a triangle bumper rotated 32°, and both flipper hands with fractional pivot Y positions. Entry covers cells 7–9; Exit covers cells 1–3. Both have width 3 despite different positions. Activation is at local Y `450`; Spawn is at `(300.5, 555.25)`. The grid remains 12×12 with the red gutter derived beneath it. The example was authored through the editor's placement/connector/marker/save workflow. Save chooses a separate destination for the copy.

## Shapes and format

The palette contains **77 stamps**. Useful solid/wall pairs appear together, with **SOLID TERRAIN** or **WALL ONLY** labels and previews. Search and family filtering remain available.

| Family | Canonical footprints | Geometry |
| --- | --- | --- |
| Straight walls | 1×1, 1×2, 1×3 | Open straight segment |
| L corners | 1×1, 1×2, 1×3, 2×2, 2×3, 3×3 | Two open perpendicular segments |
| Triangles | 1×1, 1×2, 1×3, 2×2, 3×2, 3×3 | Closed right triangle |
| Curved slopes | 1×1, 1×2, 1×3, 2×2, 2×3, 3×3 | Concave quarter-ellipse with closing edges |
| J curves | Same six slope sizes | Curved edge only |
| Squares / rectangles | 1×1, 2×2, 3×3, 1×2, 1×3 | Closed solid |
| Circles | 1×1, 2×2, 3×3 | Closed solid |
| Ovals | 1×2, 1×3, 2×3 | Closed ellipse |
| Bumps | All nine width × height combinations from 1×1 through 3×3 | Half-ellipse with flat base, including broad/flat 2×1 and 3×1 |
| Diagonal rails | Same six triangle sizes | Diagonal edge only |
| Capsules | 1×2, 1×3, 2×3 | Rounded ends and straight sides |
| Outer corners | 1×1, 2×2, 3×3 | Convex quarter-disk with closing edges |
| U-curves | 2×2, 2×3, 3×3 | Half-ellipse wall, no closing segment |
| Filled U | Same three U sizes | Solid area below the U curve, closed along the frame bottom |
| S-curves | 1×2, 1×3, 2×2, 2×3, 3×2, 3×3 | Smooth open wall with one inflection |
| Filled S | Same six S sizes | Solid area below the S curve, closed along the frame bottom |

`scripts/act_editor/terrain_shapes.gd` defines deterministic sampled curves with exact endpoints/extents. Open walls never close implicitly. A straight wall has zero geometric width but a one-cell logical frame. Redundant square ovals/capsules are absent; circles cover those cases. Filled U/S stamps fill all space beneath their matching open curve down to the canonical frame's bottom edge. Rotation and mirroring transform this entire solid.

Filled U uses the exact half-ellipse wall as its upper surface and closes through both bottom corners. Its two solid sides meet where the curve touches the frame bottom; the bowl above stays empty. The S wall runs from `(0,0)` to `(width,height)` using `x = width*(3t²−2t³), y = height*t`, with vertical endpoint tangents and one inflection. Filled S closes from its bottom-right endpoint through the bottom-left corner, leaving only the area above the curve empty. The existing `u_band_*` and `s_band_*` placement IDs now resolve to these corrected filled shapes; no file conversion is needed. The standalone runtime compiler consumes these same authoritative silhouettes.

`scripts/act_editor/act_geometry.gd` stores:

- Explicit `format_version` and `library_version`, plus `title`, `grid_size` and `cell_size`.
- Ordered placements containing `shape_id`, `base_size`, `anchor`, `quarter_turns`, `flip_h` and `flip_v`. Optional `offset: Vector2` stores the fractional-cell remainder of the top-left position (each component in [0, 1)); optional `terrain_scale` is 0.5 or 1.0. Defaults retain the original integer position and full size. A `shape_id = "composite"` record additionally stores `composite_version = 1`, `outline: PackedVector2Array` in local cell coordinates and `smoothing_strength`. Its canonical integer frame bounds the outline without quantizing its vertices; the scale applies after rotation/mirroring.
- `entry_start_x`, `entry_width`, `exit_start_x` and `exit_width`. Width 0 with start 0 means unset; otherwise the integer span must fit the Act's boundary.
- A separate ordered `gameplay_objects` array. Each dictionary contains `type`, `position: Vector2` in local pixels and `rotation_degrees`. The four type IDs are `round_bumper`, `triangle_bumper`, `left_flipper` and `right_flipper`; the two flipper IDs encode handedness.
- Separate lifecycle fields: `activation_y` (a local-pixel number or `null`) and `spawn_position` (a local-pixel `Vector2` or `null`). `null` means unset. Neither field changes terrain grid dimensions or connector metadata.
- A separate ordered `ring_trails` array. Each dictionary contains `start: Vector2`, `end: Vector2` and `spacing` in local pixels. Individual centers are reproduced deterministically from this record without snapping.

The current schema uses **format version 10 / terrain library version 2**. Format 10 adds fixed decor variants through a generic zero-based `variant_index`; Auto remains the default. Format 9 adds optional `fine_rotation_degrees`, applied after quarter-turns, mirrors and scale, about the scaled frame center. The resulting bounding frame defines the placement's top-left position. Format 8 introduced fractional terrain offsets and half-size transforms. Existing format-2–9 Acts retain their authored geometry; format-7 decor also survives unchanged. Format 7 introduced `decor_seed` and an ordered `decor_slots` array; each slot has a stable `slot_id`, generic `slot_type`, `placement_hint`, exact `position`, `rotation_degrees`, optional `variant_mode = "auto"` and optional `scale = 1.0`. Older versions gain empty collections or unset markers as needed. Loading never rewrites the source file; the next explicit save writes version 10. Formats below 6 cannot contain composite fields, below 7 cannot contain decor, below 8 cannot contain fractional terrain transforms, below 9 cannot contain fine terrain rotation, and below 10 cannot contain fixed decor variants. The terrain library still has no version-1 migration path.

Use `ActGeometry.load_document()` and `save_document()` for persistence. In memory, `rotation_degrees`, a set `activation_y` and ring `spacing` are numbers. In the saved `.tres`, each uses one native `PackedByteArray` numeric payload, decoded on load. Godot 4.7.2's decimal text parser can change some float64 numbers by one binary unit; this narrow encoding preserves every bit without a second competing value. Local object/Spawn positions and ring endpoints remain native `Vector2` values. Plain numeric scalar fields are also accepted on input. No transform is rounded or snapped while saving or loading.

Composite outlines, smoothing metadata, fractional terrain offsets and fine terrain angles use one checked native byte payload per field in the saved Resource. Loading accepts only the expected bounded packed-vector, numeric or Vector2 layout before validating geometry and bounds. This preserves exact geometry through save/restart/load. In-memory offsets remain Vector2 values, angles remain numbers and outlines remain packed vectors; no source stamps, alternative contours or runtime recipes are retained.

Transforms apply clockwise quarter-turns, then mirrors along the final screen axes. Rotate composes another clockwise turn with existing mirrors. Primitive saves reference shape IDs; composites store their final points. Normal field/shape validation and the existing unsaved-change workflow remain in place.

The canvas emits edit requests; the editor owns mutations and history. Boolean union and smoothing are explicit editor-time operations in `composite_terrain.gd`; no automatic terrain cleanup, grid-occupancy masks or procedural-chunk assumptions are added. Save a file with Spawn, then load it through **Play Green Hill.cmd → Level source / Load Act…** to play its exact geometry in the existing game. See [the shared engine contract](PLAYFIELD_SOURCES.md). Runtime compilation remains separate from authoring. Boost pads, hazards, difficulty/reachability checks, horizontal Act alignment and Zone assembly remain deferred.

## Verification

Use the existing isolated import helper to prevent editor indentation conversion:

```powershell
& '.\experiments\visual_lab\launch.ps1' -GodotPath 'C:\Program Files\Godot\Godot.exe' -ImportOnly
& 'C:\Program Files\Godot\Godot.exe' --headless --path . --script res://tests/act_geometry_regression.gd
& 'C:\Program Files\Godot\Godot.exe' --headless --path . --script res://tests/act_connector_regression.gd
& 'C:\Program Files\Godot\Godot.exe' --headless --path . --script res://tests/act_gameplay_regression.gd
& 'C:\Program Files\Godot\Godot.exe' --headless --path . --script res://tests/act_lifecycle_regression.gd
& 'C:\Program Files\Godot\Godot.exe' --headless --path . --script res://tests/act_ring_regression.gd
& 'C:\Program Files\Godot\Godot.exe' --headless --path . --script res://tests/act_ring_editor_smoke.gd
& 'C:\Program Files\Godot\Godot.exe' --headless --path . --script res://tests/act_editor_smoke.gd
& 'C:\Program Files\Godot\Godot.exe' --headless --path . --script res://tests/act_gameplay_editor_smoke.gd
& 'C:\Program Files\Godot\Godot.exe' --headless --path . --script res://tests/act_lifecycle_editor_smoke.gd
& 'C:\Program Files\Godot\Godot.exe' --headless --path . --script res://tests/composite_terrain_regression.gd
& 'C:\Program Files\Godot\Godot.exe' --headless --path . --script res://tests/composite_editor_smoke.gd
```

The geometry regression checks all shapes against independent transform calculations, curved fill coverage and triangulation, overlap persistence and a fresh-process reload/edit/re-save. Connector regression checks width-only compatibility, spans, drafts and restart persistence. Gameplay and lifecycle regressions check independent records, validation, exact fractional persistence and previous-format loading. Scene smoke scripts exercise actual pointer/keyboard gestures, both snapping modes, numeric angles, overlap selection, history, marker bounds, gutter rejection and file workflow. Run them graphically with the launcher's ANGLE backend for rendered captures.

Human review remains useful for palette comfort, drag precision, curve silhouettes and editing feel. Normal gameplay testing uses the main Green Hill application. The [standalone authored scene](AUTHORED_ACT_PLAYTEST.md) remains a low-level diagnostic; the editor remains focused on authoring.

## Spinner, magnetic field and elevated rail

Gameplay includes three additional authored mechanics and an exact property inspector. Rail placement is a sequence of clicks finished with Enter; selected paths expose move/add/insert/remove control-point gestures. All use normal save/load and history. See [Authored pinball mechanics](PINBALL_MECHANICS.md) for properties, the format-11 contract, runtime clearance rules, and the mechanics sandbox.
