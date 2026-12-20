# Green Hill reveal experiment

This is an offline edit. Nothing from this folder is loaded by the game. Keep takes, the isolated profile, music and encodes in a separate directory. The working nine-Zone list and the eight revealed characters are trailer choices only.

## Rebuild on Windows

Use an imported checkout with the production Board bakes available, Godot 4.7.2 with Vulkan, Python 3.10 or later, NumPy, Pillow, resvg-py and FFmpeg with libx264 and AAC on PATH. The edit uses the Windows Segoe UI Black Italic font. Set GODOT to the executable if it is outside Program Files. Select the non-primary Godot display index for this workstation. The example uses index 0.

Use a local copy of the creator's [Green Hill Zone (Indie-Rock Remix)](https://www.youtube.com/watch?v=_EAVEbmW6rY). The timing assumes the 176.65-second video mix including its opening lead-in. The recording is excluded from Git. A different master needs its in point checked.

```powershell
$work = 'E:\SSR-trailer-work'
$song = 'E:\SSR-trailer-work\green-hill-source.webm'
python -B experiments/trailer/build.py $work "$work\reveal.mp4" --song $song --screen 0
python -B experiments/trailer/build.py $work --check
```

- Use `--edit-only` to skip recording and reuse existing takes. Add `--reuse-display` if the camera framing and source mapping are unchanged.
- Use `--edit-only --preview` for a 540p15 workprint without the display pass. The final master is 1080p30.
- The process writes a temporary player profile under the capture directory. Use a fresh folder for a new shoot. The recorder refuses output under the checkout.
- For a pickup, save one batch array from `shots.json` to a separate file and pass it to `record.py <folder> <batch.json> --screen 0`. Add `--sparse` for batches from the sparse group. Use `--scout` for a separate event-only playfield test. Do not scout over an existing production take.

## How it works

The Godot recorder drives the ordinary virtual controller, samples real scoring events and renders the game's camera. The two hold sequences compare physical and camera coordinates. The character-select mask exists only in the isolated picker. The Sage shot uses the gameplay actor's own Hover and Cyber Ball clips, transition and shaders in inspection mode, then resumes play on that same table. The animation cue and camera move were staged for the trailer.

`edit.py` maps delivery frames to the recorded scenes. `cut.py` draws titles and editorial graphics, including the vector trace of the in-game title. `remix.py` cuts the music without changing pitch or tempo. The normal display pass uses the project's RetroFilter and its default settings. It processes the reframed world before adding trailer captions. The new soundtrack contains no added effects.

The cut is timed to the captured game revision. If gameplay, scoring, camera settings or assets change, the checks can flag departures from the recorded shots. Review those takes and update their frame ranges before reusing the cut. In particular, check the two freeze plates, flipper contact, steering, the zone crossing, the Buddy payout, each Special, Sage's assembly and all masked slots.
