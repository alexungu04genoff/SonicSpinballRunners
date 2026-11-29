# Authored atmosphere review

This review uses four connected copies of **First Try Smooth Decor**, retaining
its curved terrain, familiar flipper courts and scenery locations. The lower
court keeps the original gameplay objects. The upper courts add scoring,
routing and traversal mechanics. It is a visual coverage Act, not a balanced
production level, and is not added to Prototype or Endless rotation.

The original court has two straight plunger lanes: a closed tunnel on the left
and an exposed lane on the right. The traversal court has a raised rail to the
left of the loop, with no upper launcher. The scoring court has a terrain ramp,
so both ramp presentations can be reviewed. Each Ball starts at the right
classic plunger; hold and release **X** in Prototype.

The builder validates all 22 editor mechanic types, a linked switch bank, and
all 13 decor variants in each of Green Hill and Casino Night, including the
hint-specific left palm and Casino's fourth medium prop. It reuses existing
models, textures and authored geometry. The saved Act is
`data/acts/Experiments/atmosphere_review.tres` and is the Atmosphere Lab default.
Review receipts and screenshots live in ignored `test-results/atmosphere-showcase/`;
ordinary bake sidecars live beside the Act. The original Act remains untouched.

From the project root, run in PowerShell:

```powershell
./experiments/atmosphere_showcase/run.ps1 -Build
./experiments/atmosphere_showcase/run.ps1 -Variant default -Bake
./experiments/atmosphere_showcase/run.ps1 -Variant casino-forest -Bake
./experiments/atmosphere_showcase/run.ps1 -Variant casino-forest -Capture
./experiments/atmosphere_showcase/run.ps1 -Variant casino-forest
```

The final command opens the actual Prototype in camera-tour mode. Use the
game's **T** control to return to pinball. An ordinary run builds from source;
capture explicitly requires a fresh validated disk bake.

Variants: `default`, `snow`, `sunset`, `bad-future`, `moonlit`, `hill-top`,
`studiopolis`, `casino-forest`. Their saved picker titles carry **· Authored**;
stable IDs and rotation settings are unchanged. Default keeps its protected
identity, with the authored display marker as its sole permitted suffix.

The launcher uses the verified secondary display (Godot screen 0) at native
1920 × 1200 fullscreen. Recheck the monitor mapping before use on another
machine. Each capture saves four full-resolution court views and a top-down
whole-Act overview. HUD is hidden; production rendering and atmosphere are
active. Weather is frozen at the same time for comparison. Camera framing is
the normal Wide Pinball angle fitted to one court.

Review the court views for material tint, lights, shadows, weather, mechanics
and decor readability. The overview establishes placement coverage; it cannot
prove every mechanic's activation behavior or that a route is fun to play.
