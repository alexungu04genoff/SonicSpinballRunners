# Arcade Juice

Open [index.html](index.html) directly in a modern desktop browser. This folder works offline on its own. It needs no server, Godot process, audio, external assets or build step.

Every shot is **staged**. The Ball is an original enamel stand-in. Paths, foreshortening, contact, light and recoil are illustrative. No input, scoring, camera tracking, character animation, hit stop or collision changes reach the game.

## First look

1. Select **Bumper**, then **Compare** and **Rapid ×5**. Follow the Ball through each contact. Try **Build on rapid** for ×1, ×2, ×3, ×4 and one more ×4. The combo progression is a visual study even on events that would not build combo in play.
2. Try **Game scale** on Green Hill, then Casino Night. Click any take's name in Compare to isolate it. The four bottom thumbnails always show the default Arcade poses so you can recognize each take with its layers off.
3. Scrub around the gold contact marks. Check the baseline with **Hide all**. The underlying collision demonstration still moves. Restore one layer at a time to see what carries the hit.
4. Star a candidate to pin its current intensity, displayed tier, build setting, angle, strength and layers. Use the header star to restore or remove a take. To replace a pinned setup, remove its star and star it again. **Export JSON** saves every pinned take, including favorites from other events. The file uses the `arcade-juice/v1` schema. Local storage for files depends on browser and folder, so keep the export.

| Control | Action |
| --- | --- |
| Click a preview or press T | Trigger one shot from its approach |
| F | Fire five hits, 12 frames apart |
| Space / R | Play or pause / replay the last sequence |
| Left / right | Step one frame while paused. A focused slider uses its own arrow keys. |
| A / B / C / D | Switch take at the same frame |
| Esc | Leave expanded view |

Speed choices are 1×, ½×, ¼× and ⅛×. The 60 Hz timeline runs from frame 0 to 71 for one shot, or 119 for five. First contact lands at frame 16. The displayed impact window spans nine frames, with each take's accents releasing at different rates. Direction measures degrees counterclockwise from right. Strength affects reach, release and pose independently of the art preset.

## Art review

| Event | A | B | C | D |
| --- | --- | --- | --- | --- |
| Powerful flipper | Crescent Cut sweeps a curved blade off the tip. | Hot Rod combs a warm fan across the stroke. | Slipstream leaves paddle poses and moving chevrons. | Prism Edge peels three colored facets off the swing. |
| Round bumper | Star Punch opens nested, uneven impact cels. | Echo Circuit sends broken rings through one another. | Thunderclap releases a wheel of hooked bolts. | Candy Pop separates a scalloped collar into falling beads. |
| Spring | Corkscrew unwinds paired ribbons. | Soda Bounce lifts staggered hoops. | Jet Kick fires three narrow exhaust strokes. | Sky Wings fans paired feathers off the cap. |
| Ring | Gold Chime turns a glint inside a fading halo. | Diamond Cut parts four two-tone facets. | Lucky Flip lifts a second spinning impression of the prize. | Sugar Loop draws two opposing curls. |
| Combo | Super Stamp stamps the count on a jagged flash. | Lap Record rolls chevrons through a racing tab. | Star Royal adds one crown star per tier. | Beat Dial clocks the count inside a segmented dial. |

**Shortlist from the motion study**. For a single big hit, Star Punch reads fastest. For repeated hits, Echo Circuit keeps a clear gap around the red rim. Crescent Cut makes the contact end of the flipper obvious. Corkscrew leaves a useful vertical trace. Gold Chime retains the prize color. Lap Record keeps its digits legible on blue tile. These are review suggestions. The lab starts with an empty decision book.

Classic uses a short, compact release. Arcade gives the second accent time to read. Overdrive extends travel and decay while capping the reach of bumper graphics. Tier colors follow [Prototype's score overlay](../../scripts/prototype/score_overlay.gd). Green adds a side streak, gold pairs it, and red adds a white edge. More fragments turn into stars. The multiplier treatment stays beside the flight path. Only the newest contact owns a count and every draw ends with the Ball.

### Sources and application

- In [4Gamer's interview with the Jet Set Radio team](https://www.4gamer.net/games/999/G999903/20240307087/), the artists recall finding their outline technique in a designer's effect. They discuss jagged afterimages when describing the sequel. Here, dark outlines separate hot shapes from turf, and Prism Edge uses discrete angular echoes.
- [Rez director Jun Kobayashi](https://shmuplations.com/rez/) describes wireframe arcade influences and synchronized feedback. Echo Circuit and Beat Dial explore a silent version of that cadence, opening a second accent after the first beat.
- [SNK's Real Bout team](https://shmuplations.com/realboutfatalfury/) describes using dark stages to make hit marks stand out. The studio gives the artwork that advantage. The two floor tests deliberately take it away.
- [KallistiOS PowerVR primitive documentation](https://kos-docs.dreamcast.wiki/group__pvr__primitives__headers.html) covers sprite and polygon headers, strips and blending. This lab uses paired ribbon edges, an eight-cel strip and small local gradients. The browser renderer makes no claim to emulate Dreamcast hardware.

## Assets and scale

- [meshes.js](meshes.js) contains the four Green Hill fixture meshes from the [Gimmick Factory snapshot](../dreamcast_mechanics/originals/meshes.js) at `a76f1cc5`. It retains the triangle indices, paint and vertex positions in thousandths of a playfield pixel. [hardware.js](hardware.js) projects these in software at 50° elevation, caches the faceted pieces and articulates the spring cap and coil independently. The launch marker stays off. The Ring has 24 cached spin angles.
- [stage.js](stage.js) owns the staged 60 Hz poses and [effects.js](effects.js) contains all 20 contact treatments. They sample absolute frames. To reuse a shot, load the four scripts in the order shown in [index.html](index.html). Translate a 2D context to the desired origin and scale it in playfield pixels. Then call the painter directly.

```js
Stage.paint(ctx, {
  event: 'bumper', variant: 1, level: 1, combo: 4, angle: 34, strength: 85,
  rapid: false, build: false, layers: Stage.all
}, 23)
```

- The [shared dimensions](../../scripts/act_dimensions.gd) give a 7 px Ball, 4.5 px Ring and default 12.5 px bumper radius in a 50 px cell. The 20 px Factory study is scaled by 0.625. The paddle uses the Factory's 1.5-length example, a 48.75 px arm. The [live presentation](../../scripts/presentation.gd) uses a 0.12 s bumper response and 0.20 s Ring pickup. This lab exaggerates the spring stroke and gives the flipper about six frames to swing. At contact, squash changes only the rendered silhouette.
- **Game scale** uses a fixed center crop. The Dramatic camera's 50° elevation, 52° vertical FOV, 1.3× follow zoom and raised playfield envelope give a 276.19 px eye distance. At Ball height 8, the unsquashed diameter is 53.14 CSS pixels in the 1440 × 1000 reference. Panes under 370 px on either axis use the [692 × 480 Retro frame](../../docs/dreamcast-art-audit/README.md) at 25.51 CSS pixels. The stage shows which reference is active. Use 100% browser zoom. Perspective changes across the field, occlusion, live character tricks, HUD and postprocessing still need an in-game review if a take advances.
- [turf.png](turf.png) and [tile.png](tile.png) are local copies of [Green Hill 1A](../../assets/textures/dreamcast/green_hill/selected/1A.png) and [Casino Night floor](../../assets/textures/dreamcast/casino_night/floor.png). Hardware keeps the same paint between floors to isolate contrast.
- The page runs one clock and one or four panes, with a combined 1.7 million pixel target for live canvases. Static thumbnails and backgrounds are cached. At most two older accents survive alongside a fresh contact. Each emits at most 11 sparks. Hidden tabs pause and paused playback schedules no animation frames. A stalled frame advances by at most 50 ms.

## Recheck

From this directory, use Node 22+ with local Chrome. Set `CHROME` to override the Windows executable path. The headless helper uses a private profile, software rendering and an ignored `review/` folder. No installations or network access are needed.

```powershell
node inspect.mjs check
node inspect.mjs motion 1280 960
```

The check compares 20 poses across rewind, intensity and tier, samples 660 rapid frames, exercises playback, persistence and JSON download, and captures desktop, laptop and narrow layouts. Motion review samples all four simultaneous takes from actual browser playback at 1× and ¼×. The sheets label observed frames so a missed cue remains visible. Rows are A through D.

In review, check the last frame before contact, the silhouette around frames 17–24 and what remains at frame 39. The pass shortened the central bumper glint, reduced the lamp wash, separated pad recoil from outgoing Ball motion and moved comparison controls out of the flight path. A final judgment on feel needs a human pass on the target display.
