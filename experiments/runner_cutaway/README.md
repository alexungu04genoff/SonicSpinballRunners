# Runner visibility review

This opt-in experiment stages a paused, single-Act Prototype session with the
normal HUD and disk bakes. It leaves the gameplay scenes and physics unchanged.

Run from the project root with Godot 4 Forward+ and current Prototype bakes.
The example assumes Godot screen 0 is the secondary display. Check the screen
index before launching if the display layout has changed.

```powershell
& 'C:\Program Files\Godot\Godot.exe' --screen 0 --windowed --resolution 1440x1000 --path . --script res://experiments/runner_cutaway/review.gd
```

The default view uses Casino Night on GateDash. Append `-- --palm` for Green Hill
on First Try Smooth Decor. Press **Space** to toggle the effect and **D** to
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
- At full strength the terrain averages 20%, 30%, 50%, 90% and 100% opacity
  at zero through four Ball radii. Each interval is linear. The default blend
  combines 80% of this fade with 20% ordered dithering from an 8×8 Bayer
  matrix. Near the center, the two cell opacities approach 16% and 36%.
- Upper terrain and scenery fade down to the authored wall footprint. The
  playable deck, rings and bumpers remain in the revealed view.

The small inset camera and wall mask redraw once per placement. The review
does not measure frame cost or shimmer at gameplay speed.
