# Operation Pinball Darwinism III · The Human Element

[First study](RESULTS.md) · [Controller and replay design](METHOD.md) · [Combo and survival measurements](EXPOSURE.md) · [Felix Protocol](../felix/README.md)

A standalone timing experiment for the seven-Zone Challenge. This uses the original Bro, existing physical policies, Felix drafter, Challenge assembly, scoring, physics and Motion Audit. The 30 numbered test Boards supply the same fixed 21-Act demo route as Felix. The same geometry is a control for the experiment. No production settings, player files or assets are edited.

The local dashboard is `test-results/human/study/index.html` on the study machine. It opens from disk and includes its data, portraits and synchronized recordings. Use the sample selector to separate timed openings, diagnostic controls, complete Challenge attempts and the expanded pilot. The Run log retains the full available Act ledger even for a window. Only its first three Acts enter opening comparisons.

## A small run

Use an imported Godot 4 project on Windows, Python 3.10+ and an available Godot executable. The launcher also accepts `--godot`. Begin in the project root. Use your own output directory when changing the build.

```powershell
Set-Location experiments/pinball_gauntlet/human
$out = '../../../test-results/human'
python lab.py --out "$out/example" --profiles regular --phase diagnostic --configs D --variant timing --seconds 48
python build.py "$out/example"
python check.py "$out/example"
```

The launcher defaults to one headless worker. Every process gets a private user folder. Continue a batch with the same command after interruption. An unfinished worker restarts at Act 1. Validated outcomes remain in `runs.jsonl`. The script refuses to mix worker versions. Source, engine, controller, audit and checkout identifiers live in `metadata.json`. `events.jsonl` records each worker's terminal status, wall time and sampled memory. Retain the matching `batches` directory for catalogues, job manifests and logs.

Use `--minutes` for a wall budget, `--limit` for the maximum number of new jobs, `--seconds` for the simulation clock, and `--act-seconds` for the per-Act safety limit. The defaults are 10 wall minutes, 24 new jobs, 135 simulated seconds for timed windows, 2,700 for full Challenges and 240 per Act. The inherited 90-second scoreless stall monitor also resets on transfer. The gameplay clock excludes service and transfer. A window that clears three Acts may continue playing until its cap. Later failures do not count as opening defeats.

The launcher samples available system memory and per-process working set every half second. It stops the batch on a breached limit. The defaults are `--reserve-mib 1536` and `--worker-mib 1800`. After inspecting actual peaks and other machine activity, a larger batch can specify `--workers 2` or at most three. The first successful worker in a new directory calibrates the memory budget. Use one launcher at a time. Avoid overlapping browser QA and simulation on a busy machine. A memory stop or infrastructure failure contributes no gameplay outcome.

## Factors

| Setting | Opening | Speed per tier above ×1 |
| --- | ---: | ---: |
| A · Original | 1,000 | 0% |
| B · Speed only | 1,000 | 10% |
| C · Higher target only | 3,000 | 0% |
| D · Felix | 3,000 | 10% |
| E · Compromise | 2,500 | 10% |
| F · Gentler | 3,000 | 5% |

Stock uses 1,000 then +500 per Act. The other curves interpolate to 4,000 at Act 7 with the same 50-point rounding as Felix. Remaining sliders are stock. The game resolves Type, combo and Buddy modifiers. The combo option affects the fall limit, table roll, bumper rebound, flipper launch strength and limit, and Loop speed. Gravity does not scale with combo.

* `--profiles original,experienced,regular,casual,beginner` selects timing models. `--variant normal` includes all imperfections. `timing` and `delay` isolate predicted versus reactive flipper timing, `fixed` accepts `--delays` in milliseconds, and `no_steer` removes steering from the imperfect controller.
* `--tune name=value` may be repeated. `low`, `high` and `jitter` use milliseconds. `visual` and `decision` use ticks, `error` is the percentage of error draws per flipper decision and reversal, `counter` is extra ticks on reversals, `steering` the maximum fractional attenuation, `launch` the launch timing jitter multiplier and `forget` the percentage of skipped eligible Special decisions. Use `--phase diagnostic` for these comparisons.
* `--characters` accepts the roster IDs in `data/characters`. `--personalities` selects Felix, Strategist, Survivor, Random, Combo or Gambler in lowercase. `--styles` selects the legacy physical playstyle, `bro`, `guard`, `chase` or `rush`. `--seeds` accepts positive integers. All lists use commas. The launcher refuses a plan over 96 jobs.
* `--plain` selects the same controller and tier accounting without the Motion Audit. `--full` requests ordinary visual assembly. Keep both out of the study report. `--trace` enables Felix's optional 12 Hz trajectory ledger. The separate Butterfly job always records Act 1 at 120 Hz.
* `--phase pilot` enables the isolated 100-Buddy roster for a complete Challenge. The ordinary roster has 52 cards. Use the matched roster comparison to examine the expanded set separately.

## Reproduce the study

The commands below are deliberately serial. On a new machine use fresh subdirectory names if necessary. Repeat a command to resume jobs beyond its wall budget. Run the opening screen before choosing the full jobs.

```powershell
python lab.py --out "$out/study" --profiles original,regular,beginner,experienced,casual --configs D,A,C,F,E,B --limit 30 --minutes 30
python lab.py --out "$out/plain" --profiles regular --configs D --plain
python check.py "$out/study" --plain "$out/plain"
python butterfly.py --out "$out/pulse" --side left --pulse 1
python build.py "$out/study" --wings "$out/pulse"
```

If the earlier Felix screen is available with the same source and engine, add `--felix "$out/../felix/screen"` to the check command. This compares the common fields of all mutually cleared opening Acts. The audit comparison requires every ordinary field and scheduled command to agree, excluding only the audit payload, audit flag, derived job ID and node count.

The synchronized replay defaults to a 22-second recording of Regular, Sonic, Felix, D, seed 18. Pulse numbers count rising edges on the named side. Each offset receives identical subsequent controls. The launcher reuses its recorded tape within the folder. Use a new folder for a different source run.

```powershell
python lab.py --out "$out/study" --phase challenge --profiles regular,beginner --configs D,F --seeds 671 --minutes 22
python lab.py --out "$out/study" --phase challenge --profiles regular --personalities strategist,survivor,random,combo,gambler --configs D --seeds 671 --minutes 25
python lab.py --out "$out/study" --phase challenge --profiles beginner --characters tails,knuckles --configs D --seeds 671 --minutes 15
python lab.py --out "$out/study" --phase pilot --profiles regular --configs D --seeds 671
```

The matched timing ablation gives both controllers the same visual and decision intervals, a 180–250 ms reaction and zero timing jitter.

```powershell
python lab.py --out "$out/study" --phase diagnostic --variant timing --tune jitter=0 --configs D --seeds 18,671
python lab.py --out "$out/study" --phase diagnostic --variant delay --tune jitter=0 --configs D --seeds 18,671
```

For sensitivity checks, sweep reaction while keeping the anticipation horizon constant. The steering ablation compares against the normal model on the same settings. Keep the two interventions in separate jobs.

```powershell
python lab.py --out "$out/study" --phase diagnostic --variant fixed --delays 120,180,240,300,360 --configs D --seeds 18,671
python lab.py --out "$out/study" --phase diagnostic --variant no_steer --profiles regular,beginner --configs D --seeds 18,902
```

The second opening seed repeats the six settings on Regular and Beginner, then tests the three representative characters on D and F. The remaining cast uses D only. The roster command below uses the character IDs from the recorded study.

```powershell
python lab.py --out "$out/study" --profiles beginner,regular --configs A,B,C,D,E,F --seeds 902
python lab.py --out "$out/study" --profiles beginner --characters tails,knuckles --configs D,F --seeds 902
python lab.py --out "$out/study" --profiles beginner --seeds 902 --configs D --characters blaze,silver,eggman,shadow,amy,vector,tikal,emerl,rouge,big,chaos,charmy,cream,espio,marine,metal_sonic,omega,sage
python check.py "$out/study" --plain "$out/plain"
python build.py "$out/study" --wings "$out/pulse"
```

Open `index.html` in the study directory. Append `#butterfly` for the seven synchronized replays, `#access/cast` for the single-seed cast comparison or `#run/1/1` for the first Act ledger. To attach the original findings, rerun the last command with `--study`. This intentionally fails if the evidence differs. The raw runs and recordings stay local.

## Evidence checks

`check.py` verifies the existing Felix ledgers, all Act transitions, score totals, Ball budgets, tier exposure, Motion Audit vectors, scheduled delivery deadlines, pulse lengths and shot links. It reports unassigned physical shots separately. `build.py` validates data on read, rejects duplicates, mismatched versions and calibration rows, and accepts partial evidence. Add `--include` with compatible folders and `--wings` with replay folders. Use `--study` only with the exact published evidence digest. A new measurement gets a fresh dashboard without the previous recommendations.

The only shared launcher changes are optional support for distinct job identifiers, source metadata, a worker script and extra validation before checkpointing. The Felix CLI and original controller retain their defaults. All generated evidence stays under the ignored `test-results` tree.
