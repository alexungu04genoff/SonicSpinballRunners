# Sonic Runners gameplay audio

Prototype and editor **Play Act** share the original Sonic Runners cues through `scripts/prototype/score_sounds.gd`. **Sound effects** starts off. Enable it under **Settings → Options** for scoring, status cues and thunder. Existing profiles keep their saved choice. Lightning remains visible with sound effects off. Standalone Endless is a separate presentation stress test and does not instantiate the Prototype audio controller.

## Sources and mapping

The ten short clips are SEGA / Sonic Team audio from Sonic Runners (2015), version 2.0.3. The source is the Android `se_runners.acb` bank inside the [2.0.3 archive](https://github.com/F121Live/SonicRunners-Archive/releases/tag/2.0.3), member `assets/2.0.3_049/sound/Android/se_runners.acb`. They are original game assets, not newly authored project sounds. Alex approved this source on 2026-11-28.

| Event | Original cue | Bank stream |
| --- | --- | --- |
| Ring pickup, alternating variants | `obj_ring` | 90, 91 |
| Enemy destruction | `enm_dead` | 127 |
| Bumper impact | `enm_metal_hit` | 129 |
| Spinner ticks, switches, lanes, scoring ramps and other awards | `sys_result_count` | 23 |
| Ring rack, switch bank, spinner goal, lane set and Loop completion | `sys_result_decide` | 24 |
| Score target reached / Goal ready | `obj_superring` | 93 |
| Ball spent / out of Balls | `sys_retry` (also named `boss_failed`) | 32 |
| Entry into the next Act | `obj_checkpoint` | 94 |
| Run victory | `sys_clear` (also named `sys_dailychallenge`) | 26 |

The bank checksum, exact archive URL, cue names and individual WAV checksums live in [sources.json](../assets/audio/runners/sources.json). Decode uses [vgmstream r2168](https://github.com/vgmstream/vgmstream/releases/tag/r2168), preserving the original 32 kHz mono PCM. The counting loop becomes one 127 ms one-shot with 4 ms edge fades. No music, voice lines or whole sound bank are included.

To reproduce from the recorded bank and a local decoder:

```powershell
python tools/extract_runners_sounds.py PATH_TO_SE_RUNNERS_ACB PATH_TO_VGMSTREAM_CLI
```

The extractor verifies the bank SHA-256 before writing files. WAVs and Godot import settings are tracked, so normal checkouts and exports need no decoder or source archive.

## Playback behavior

Eight reusable voices share scoring feedback. A ninth voice preserves Goal, retry, Act and result cues during dense Ring pickups. Ring and bumper sounds are limited to one per 65 ms, enemies to 80 ms, counting ticks to 100 ms and feature completions to 120 ms. Limits are independent: collecting a Ring cannot suppress an enemy hit. The two original Ring variants alternate without using gameplay RNG.

Runtime levels range from -25 dB for counting ticks to -14 dB for enemies. Source peaks and timbres are preserved; mixing is provisional. Muting stops active voices. Gameplay voices pause with the tree, and new awards are ignored during pause, drafts, transfers, shutdown and completed runs. Results cues can finish while the tree is paused. Completion suppresses any duplicate drain cue. Freeing the run releases its players and signal connections.

## Verification and listening

`tests/prototype_sounds_regression.gd` covers imported one-shots, real Scorecraft awards, independent cooldowns, bounded voices, mute, pause, drafts, retries, Act transitions, completion and teardown. Run it with Godot `--headless --path . --script res://tests/prototype_sounds_regression.gd`.

`tests/prototype_sounds_playtest.gd` starts a real single-Act Prototype session, exercises Ring, enemy, bumper and feature awards, reaches the Goal and opens Results. It isolates preferences and validation telemetry. A visible run writes a master-bus recording and gameplay screenshot under `test-results/runners-sfx-*`. Launch on the non-primary screen, using positions reported by `DisplayServer`; the test also supports headless integration checks.

Listening checklist: Ring chains should stay readable, enemy impacts should stand out, scoring ticks should stay quiet, and the victory cue should finish on Results. Judge these levels during normal play with the project's atmosphere audio enabled.

Verified on 2026-11-28 with Godot 4.7.2: 25 headless audio checks and six real Play Act checks passed. The visible Forward+/D3D12 run used the non-primary monitor and produced a 10.02-second stereo master recording with no clipped samples. Final test stderr was empty. Human listening and mix preference remain open.
