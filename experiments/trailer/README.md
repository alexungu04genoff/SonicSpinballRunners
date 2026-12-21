# Sonic Spinball Runners | Endless reveal

This is an offline edit. Nothing from this folder is loaded by the game. Keep takes, the isolated profile, music and encodes in a separate directory. The eight Zones and eight revealed characters are trailer choices only. The full cut runs 89.1 seconds, including a two-second static photosensitivity warning.

## Rebuild on Windows

Use an imported checkout with the production Board bakes available, Godot 4.7.2 with Vulkan, Python 3.10 or later, NumPy, Pillow, resvg-py and FFmpeg with libx264 and AAC on PATH. The edit uses the Windows Segoe UI Black Italic font. Set GODOT to the executable if it is outside Program Files. Select the non-primary Godot display index for this workstation. The example uses index 0.

Use a local copy of the creator's [Green Hill Zone (Indie-Rock Remix)](https://www.youtube.com/watch?v=_EAVEbmW6rY). The timing assumes the 176.65-second video mix including its opening lead-in. The recording is excluded from Git. A different master needs its in point checked.

```powershell
$work = 'E:\SSR-trailer-work'
$song = 'E:\SSR-trailer-work\green-hill-source.webm'
python -B experiments/trailer/build.py $work "$work\reveal.mp4" --song $song --screen 0
python -B experiments/trailer/build.py $work "$work\reveal.mp4" --check --song $song
python -B experiments/trailer/review.py "$work\reveal.mp4"
```

- Use `--edit-only` to skip recording and reuse existing takes. Add `--reuse-display` if the source images, camera framing and source mapping are unchanged. When upgrading from the first Endless cut, capture `ice_loop` and `froggy_run` separately from the sparse group and rebuild the display pass.
- Use `--edit-only --preview` for a 540p15 workprint without the display pass. The final master is 1080p30.
- The process writes a temporary player profile under the capture directory. Use a fresh folder for a new shoot. The recorder refuses output under the checkout.
- For a pickup, save one batch array from `shots.json` to a separate file and pass it to `record.py <folder> <batch.json> --screen 0`. Add `--sparse` for batches from the sparse group. Use `--scout` for a separate event-only playfield test. Do not scout over an existing production take.

## Optional Big cameo sound

The base movie has the uninterrupted music master. For the gag, supply the English call from a local Sonic Adventure DX installation. The [SA Docs voice index](https://sadocs.unreliable.network/wiki/Sonic_Adventure/Voice_List) identifies the clip. Keep the source audio outside the checkout.

```powershell
$voice = Join-Path $sadx 'SoundData\VOICE_US\WMA\1322.adx'
python -B experiments/trailer/big.py "$work\reveal.mp4" "$work\mix.wav" $song $voice "$work\endless.mp4"
python -B experiments/trailer/review.py "$work\endless.mp4"
```

Set `$sadx` to the game installation folder first. Run this step after a full build. The helper checks the clean movie and lossless mix against the song. The call starts four frames before the 17-frame zoom. A small pitch drop and saturation give the voice its character. Both syllables fit into 21 frames (0.7 seconds). The edit returns to the wide shot as the call ends. A 95 ms attack and 65 ms release soften the voice and the brief dip in the music. The backing retains at least 70% of its amplitude. The helper encodes audio from the WAV, checks the final mix in 100 ms windows and verifies the video stream by SHA-256. Use `build.py --check` with the song-only movie.

## Captures and edit

- `record.gd` runs the game's virtual controller and records events and trajectories. The opening starts in Green Hill. A wipe at the top of the Loop switches to an Ice Cap take recorded with identical controls, Ball positions, camera and geometry. The first shot and the closing rally use open-exit Endless captures. The steering indicator follows recorded input. The loops, flipper strikes, bumpers and speed pad are recorded play. The edit retimes the picture by sampling captured frames.
- Green Hill uses a scored run with the normal HUD. Seed 93 connects Boards 4 and 9. The Common draft, Froggy selection, Act transfer, fishing visitor and two lane bonuses all come from this run. The six-beat draft uses the three actual cards, a shortened scoring line and the offer's fishing hint. The recorded lane awards stay in the normal score without a separate tally. The recorder hides the striped exit mesh and floating hints on this take only. Collisions remain active. The edit cuts away from both backstop contacts and preserves the Goal Ring handoff. The shot checks compare the visible Ball positions with the closest approach to each backstop.
- Eight Zone takes use seed 197, Board 1 and the approach to Board 2. Capture them in separate processes as specified in `shots.json`. The held image uses tick 616 with the motion ribbon hidden. The opening Green Hill joke returns as a subtitle across the wipes. The answer enters one beat after the hold starts. A camera move over three connected Acts begins from the same Tapestry Heights framing. A small Romanian flag and caption occupy the upper right for exactly 30 frames on that flight.
- The two Ice Cap Act 3 crossings are separate seeded runs of the Endless planner with the same eight-Zone pool and sorted Board list. Seed 86431 leads to Stardust Speedway and seed 4507 to Casino Night. The first run stays at the bottom of the frame. The second appears above it so the two recorded outcomes can be compared.
- The 24 moving atmosphere takes cover all six looks in each of Green Hill, Rooftop Run, Egg Fleet and Tapestry Heights. Their names come from the project atmosphere files. Each side of a wipe uses the same gameplay tick. The display pass applies the game's RetroFilter before the trailer graphics. Selected highlights and shadows are adjusted to reduce sudden brightness changes.
- Sonic, Tails, Knuckles and Silver use real Special activations. Homing Attack, Fly and Smash are captions. The Sage shot cues the actor's Hover and Cyber Ball animation and effects in inspection mode, then launches on the same table. The camera and cue are staged. The grid masks 13 slots and four team names in the isolated picker. A separate guest card below the grid carries the Barrel of Doom joke and its fictional team. For a different joke, change the name and badge passed to `guest_card` in `cut.py`. The joke never occupies a character slot.
- `edit.py` maps delivery frames to the takes. `cut.py` draws titles and graphics, including the vector trace of the game logo. `remix.py` uses one continuous excerpt from 86.92 to 174.02 seconds with constant gain and 10 ms fades at its two outer edges. The music starts after the silent warning. At 160 BPM each beat spans 11.25 frames. Absolute cue times are rounded once. The first flipper strike lands at 5.1 seconds and the last logo at 77.1 seconds.

The checks in `build.py` cover source events, the route crossings, timing, matched trajectories, the camera curve, Sage and roster masking. Check the picture again whenever the game or camera changes. The review script samples every frame on a reduced grid and flags luminance and saturated red changes for inspection. Fast motion and CRT patterns can affect the measurements. The finished cut contains rapid changes and has no photosensitivity safety certification.
