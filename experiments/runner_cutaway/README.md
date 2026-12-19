# Runner visibility review

Play Act, Prototype and Endless share the Forward+ camera effect in
[`runner_cutaway.gd`](../../scripts/rendering/runner_cutaway.gd). This review
stages a paused, single-Act Prototype session with that same effect, the
normal HUD and disk bakes. Its comparison controls apply only to the review.

Run from the project root with Godot 4 Forward+ and current Prototype bakes.
The example assumes Godot screen 0 is the secondary display. Check the screen
index before launching if the display layout has changed.

```powershell
& 'C:\Program Files\Godot\Godot.exe' --screen 0 --windowed --resolution 1440x1000 --path . --script res://experiments/runner_cutaway/review.gd
```

The default view uses Casino Night on GateDash. Append `-- --palm` for Green Hill
on First Try Smooth Decor, `-- --ramp` for Ribbon Viaduct or `-- --loop` for
Corkscrew Quay. Press **Space** to toggle the effect and **D** to
switch between dither and smooth blending. Use **−** and **+** to adjust the
square dither cells from 1×1 to 3×3 render pixels. The default is 2×2.
Press **1**, **2** or **3** for the trick, rolling Ball or clear lane.
**Up** and **Down** move the Ball by one Act unit. **Esc** exits.

Append `-- --capture` or `-- --palm --capture` to save all five views under
`test-results/runner-cutaway/` and exit. The review checks that clear views
match the original, obstructed views change, and gameplay and camera state
stay fixed. An optional `--theme=<id>` selects another baked theme for visual
inspection. The activation checks apply to the two reference setups.

## What to look for

- The same 32 depth samples cover the projected Ball for every pose. The reveal
  starts above 50% obstruction and reaches full strength at 80%.
- The 2×2 cells stay the same size across the opening. The seven weights
  1, 1, 1, 2, 3, 5 and 10 correspond to zero through six Ball radii.
  Each interval is linear. Density and opacity have separate starting values.
- At full reveal, about 20% of cells retain terrain at 45% opacity across the
  inner two radii. Both values reach 100% at the rim. The runner, rings and
  playable floor keep their own materials.
- The wall fade ends at the authored footprint. Raised props fade all the way
  to their bases. Check that grass stays visible under the Green Hill palm.
  The playable deck, rings and bumpers remain in the revealed view.

The play camera checks cached bounds for each resident Act and skips the inset
when the sightline is clear. Near raised decor, a second inset supplies the
upper floor underneath the props. The depth test decides whether to show the
blend. The paused review refreshes once per placement. Use live play to assess
motion.
