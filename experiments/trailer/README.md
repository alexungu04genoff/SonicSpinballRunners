# Sonic Spinball Runners | Endless reveal

This is an offline edit. Nothing from this folder is loaded by the game. Keep takes, the isolated profile, music and encodes in a separate directory. The eight Zones and eight revealed characters are trailer choices only.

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

- Use `--edit-only` to skip recording and reuse existing takes. Add `--reuse-display` if the camera framing and source mapping are unchanged.
- Use `--edit-only --preview` for a 540p15 workprint without the display pass. The final master is 1080p30.
- The process writes a temporary player profile under the capture directory. Use a fresh folder for a new shoot. The recorder refuses output under the checkout.
- For a pickup, save one batch array from `shots.json` to a separate file and pass it to `record.py <folder> <batch.json> --screen 0`. Add `--sparse` for batches from the sparse group. Use `--scout` for a separate event-only playfield test. Do not scout over an existing production take.

## How it works

The Godot recorder drives the ordinary virtual controller, samples real scoring events and renders the game's camera. Seed 197 connects Board 1 to Board 2. Run the eight opening environments in separate processes as specified in the manifest. Reusing the same physics world between them can introduce subpixel differences at a bumper that compound into a different shot. The checks compare the recorded trajectories, steering and camera coordinates. The 21 atmospheric takes use the same second hold on Board 1. Only the motion ribbon is hidden on held frames.

Seed 1589 supplies the camera tour and the continuous Ice Cap Act 3 to Stardust Speedway Act 1 crossing. The scored Ice Cap run uses seed 93, Boards 4 and 9 and a hand of three Common Buddies. The camera keeps the normal HUD and point popups while suppressing floating table hints.

The draft focuses on Chocola. The caption quotes the first sentence of the actual offer. The tally adds only the three captured Chocola bonuses. The later Green Hill shot is a separate run with Froggy equipped. The recorder observes Big appearing in the scenery. There is no cut to a close-up and no fishing overlay.

When updating an earlier edit, capture `ice_draft` and `hill_return` from the sparse group, then rebuild the display pass. The music and shot timing after the first draft have changed.

The character-select mask exists only in the isolated picker. The Green Hill gag uses a crop from the opening take below the grid. The Sage shot uses the gameplay actor's own Hover and Cyber Ball clips, transition and shaders in inspection mode, then resumes play on that same table. The animation cue and camera move were staged for the trailer.

`edit.py` maps delivery frames to the recorded scenes. `cut.py` draws titles and editorial graphics, including the vector trace of the in-game title. `remix.py` uses one stereo excerpt from 86.92 to 174.02 seconds with constant gain and 10 ms fades at its two outer edges. There are no internal music edits, loops or tempo changes. The normal display pass uses the project's RetroFilter and its default settings. It processes the reframed world before adding trailer captions. The new soundtrack contains no added effects.

The static warning and matching silence are prepended to the timeline. Add four seconds to edit cues for playback time. At 160 BPM each beat spans 11.25 video frames. The first two calls bring in the logo. The count over Green Hill ends with the strike on beat zero, 7.1 seconds into playback. Beat 15 shows the recorded ×2 Ring combo.

The editor rounds absolute cues, including half-beat pickups. The first freeze accelerates from two beats per Zone to one. The second freeze uses a short sweep for similar palettes and more time for large exposure changes. Variant labels come from the project atmosphere files, in playback order. The third Chocola award lands on beat 100. The Sage title clears for the dissolve before the roster appears. The eight calls on beats 144 to 158 reveal the portraits. Beat 168 returns to one wide shot of Green Hill for the closing riff. Beat 192 lands the logo on the last chord, which decays naturally through beat 224.

The full encode compares every tenth of a second of decoded audio against the same position in the original recording. Run the check command above to repeat that comparison, or omit the MP4 and song to verify only the takes.

The cut is timed to the captured game revision. If the game changes, check the held frames, flipper contact, steering, Zone crossing, draft, payout, Specials, Sage and masked slots before updating cues. Check the final encode as well. The optional review script samples every frame on a reduced grid and flags changes for visual review. Motion, fine patterns and display settings can affect the measurements. It cannot certify photosensitivity safety.
