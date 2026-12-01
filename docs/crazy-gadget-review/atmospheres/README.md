# Crazy Gadget atmospheres

The six saved appearances use the same authored Review Act, deck artwork, gravity machinery, block arrangements and orbital station. Only Default participates in random selection. The proposed weights total 100 and apply if all six are approved and enabled.

**Matched contact sheets** · [A · Serve court](A-serve.png) · [B · Traversal court](B-traversal.png) · [C · Orbital environment](C-orbital.png)

| Saved appearance | Principal palette | Weather strength and timing | Proposed weight | Full-resolution captures |
| --- | --- | --- | ---: | --- |
| Default | Green-gray steel, red inserts, green fields | No weather overlay | 40 | [Serve](default/serve.png) · [Traversal](default/traversal.png) · [Orbit](default/orbital.png) |
| Chemical Plant | Cobalt plate, silver ramps, hazard yellow, magenta fields | Bubbles 31% with 66% sparseness, mist 14% at 60% opacity, shafts 18% | 15 | [Serve](chemical_plant/serve.png) · [Traversal](chemical_plant/traversal.png) · [Orbit](chemical_plant/orbital.png) · [Motion](chemical_plant/motion.webp) |
| Wacky Workbench · Good Future | Lavender deck, mint ramps, pink machinery, cream upper plate | Pastel shafts 24%, saturation 0.67×, speed 0.44× | 13 | [Serve](wacky_workbench_good_future/serve.png) · [Traversal](wacky_workbench_good_future/traversal.png) · [Orbit](wacky_workbench_good_future/orbital.png) · [Motion](wacky_workbench_good_future/motion.webp) |
| Techno Base | Navy plate, cobalt ramp, cyan fields, orange hardware | Cyan shafts 18%. A blue-to-cyan pulse travels at 66° over 12 s with approximately 2–6% visible tint | 12 | [Serve](techno_base/serve.png) · [Traversal](techno_base/traversal.png) · [Orbit](techno_base/orbital.png) · [Motion](techno_base/motion.webp) |
| Mad Matrix | Ink-black violet, electric magenta, green, blue | Magenta shafts 21%. A magenta-to-green pulse travels at −30° over 16 s with approximately 6–9% visible tint | 11 | [Serve](mad_matrix/serve.png) · [Traversal](mad_matrix/traversal.png) · [Orbit](mad_matrix/orbital.png) · [Motion](mad_matrix/motion.webp) |
| Overclocked | Charcoal plate, brushed metal ramps, emergency red, hot amber cores | Heat shimmer 12%, grade 6%, embers 22% with 72% sparseness. Amber-to-red pulse travels at −52° over 14 s with approximately 5–14% visible tint | 9 | [Serve](overclocked/serve.png) · [Traversal](overclocked/traversal.png) · [Orbit](overclocked/orbital.png) · [Motion](overclocked/motion.webp) |

## Playback and review

Choose any saved appearance in Atmosphere Lab. From this worktree, the following command launches the same Review Act with a manual override on the reviewed second-monitor layout. Other IDs are the folder names in the table.

```powershell
& '.\Play Act.cmd' -ActPath 'res://data/acts/Experiments/atmosphere_review.tres' -Atmosphere 'crazy_gadget:mad_matrix' -Renderer desktop -RenderingDriver d3d12 -GraphicsProfile low -Screen 0 -Position 40,52
```

The serve and traversal views use the normal follow camera. The orbital view uses the overview camera with the HUD hidden. Each full-resolution frame is 1440 × 1000, rendered by Prototype with the production Retro effects and Low graphics profile. Motion previews hold the ball and camera at traversal and sample the production weather at 24 points through one pulse cycle, or eight seconds for looks without a pulse.

The deck, upper plate, wall panels, inserts, ramp, guards and block enamels have separate palette controls. Field bars and containment cores have independent color and emission controls. Module emission adds light to the existing painted blocks in Mad Matrix. Its dimmer planetary limb keeps the blocks prominent in the orbital view. During review, the ramp values were lifted in Techno Base and Mad Matrix, and Overclocked's floor was cooled to charcoal. Moving-ball timing and target-laptop frame rate still need a hands-on playtest.

## Source frames

The original games supplied the visual references. The individual reference images and sampled footage frames are retained in the local, ignored review directory. [Reference contact sheet](../../../test-results/crazy-gadget/atmospheres/references/original-game-frames.jpg)

- Chemical Plant's patterned steel, blue pipework and yellow hazard stripes informed the ramps and inserts. Pink energy carries the chemical accent onto the existing field machinery. [Zone 0 screenshots](http://soniczone0.com/games/sonic2/chemicalplant/) · [Genesis footage](https://www.youtube.com/watch?v=prlsDXhJauY&t=1390s)
- Good Future places bright blue platforms and pink machinery against violet recesses. The adaptation lifts the deck into lavender and reserves mint and cream for separate height levels. [Zone 0 screenshots](http://www.soniczone0.com/games/soniccd/wackyworkbench/) · [Good Future footage](https://www.youtube.com/watch?v=lDQ9UuvfiTA&t=930s)
- Techno Base alternates dark electronic backplanes with bright platform contours and colorful illuminated cells. The laboratory uses that spacing for its orange inserts and cyan devices. [GBA screenshot](https://en.sonicscanf.org/gallery/techno-base/techno-base/) · [GBA footage](https://www.youtube.com/watch?v=BJNtLM3Ua4k&t=2520s)
- Mad Matrix uses large, independently colored terminal and puzzle surfaces. Its block colors guided the floating assemblies, with the original laboratory hardware providing the silhouettes. [Puzzle screenshot](https://www.kiribbean.com/blog/shadow-ranks-part-2) · [GameCube footage](https://www.youtube.com/watch?v=-wIErPqHDsQ&t=4800s)
- Overclocked is original. The warning light travels across intact machinery. The hottest colors sit in the cartridges, wells and field bars.
