# Emerl Visual Lab

Run **Emerl Lab.cmd** from the project root. Emerl is a Speed character study. The studio is collisionless and has no roster or team dependency.

- **Battle** includes the idle, run, strikes, three-point landing and Skill Link. Choose **Compare** and **Cycle three** to see Emerl copy Tails, Knuckles and Sonic in bonus slots 1, 2 and 3.
- **Speed** opens on Boost Run. Press **T** for Target Boost. **vs Sonic** aligns the reference clip to Emerl's playhead, including during scrubbing. Run and Landing also support this comparison on the Battle page.
- Drag to orbit, right-drag to pan and scroll to zoom. **R** resets the view. **Space** pauses, the arrow keys step by 1/60 s, **Tab** hides the controls and **F11** toggles fullscreen.

## Updating the model

The lab reads `assets/models/emerl/motion.glb` directly. It contains one skinned body, a small embedded color atlas and 21 animation clips. The source scripts build the panels and rigid joints offline. The supplied illustrations and Sonic Battle sprites informed the silhouettes, timing and poses. No sprite textures are needed at runtime.

The three bonus poses use joint directions from the corresponding Runners trick clips, adjusted for Emerl's proportions. In the studio, both characters follow the game's victory turn. Boost Run uses the shared boost cadence. The other actions have their own motion curves.

From the project root, run the first command to rebuild the GLB and the second to check playback.

```powershell
godot --headless --path . --script res://experiments/visual_lab/emerl/source/bake.gd
godot --headless --path . --script res://tests/emerl_lab_review.gd
```
