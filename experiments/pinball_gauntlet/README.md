# Operation Pinball Darwinism

A bounded, offline Playtest Bro laboratory for the 30 numbered Boards. [Read the first study and 21-Act proposal](RESULTS.md). The experiments measure controller performance under selected conditions. Human play is still needed for readability, timing, recovery and feel.

## First run

Use an imported project, Godot 4 with the project’s 120 Hz physics clock and Python 3.10+ with Git available. Tested on Windows with Godot 4.7.2. No packages or server required. Start in the repository root in PowerShell.

```powershell
Set-Location experiments/pinball_gauntlet
$out = '../../test-results/pinball_gauntlet'
python run.py parity --out "$out/check" --minutes 3
python run.py pilot --out "$out/smoke" --minutes 3
python report.py "$out/smoke"
```

Open `$out/smoke/index.html` locally. The eight pilot trials exercise all four control policies and conditions. Check that both parity pairs pass before scaling. Parity compares all measured fields on Boards 1 and 10 using ordinary Prototype assembly and the faster headless fixture. It covers two cases, so repeat it after game changes. Use `--godot <path>` if the executable is outside PATH and the usual Windows installation directory.

* `--seconds` caps each trial at 5–120 simulated seconds, default 60. `--minutes` limits each invocation to 1–60 wall minutes, default 10. The launcher stops its workers at the deadline, keeps verified complete rows and exits with code 3 if unfinished. Repeat the command to resume. Ctrl+C also stops the workers. Uncollected batches may be rerun.
* One worker by default, three maximum. Each runs headlessly at below-normal priority on Windows, with isolated user directories under the output. The worker refuses to play outside isolation. Runs share the checkout. Use one launcher per output directory. Never point `--out` at game data.
* Keep results under the ignored `test-results/` directory. Each output stores source and engine hashes, manifests, per-batch logs and `trials.jsonl`. The launcher checks IDs, outcomes, counters and score totals and rejects source changes during collection. Use fresh output after changes to the engine, measured sources, trial cap or capture mode.
* `report.py` works after the first complete batch and rebuilds `index.html` on demand. Open a matrix cell, inspect its distribution, then open a trial number for raw counters. Matched tests use shared conditions only. Untested cells remain empty. Export returns the tournament rows. Each HTML file embeds its data and viewer for offline use.

## Tournament recipe

Run smaller selections first. Each launcher appends only missing combinations to its output directory. The report merges the final early combo comparison with the main tournament using `--include`, rejecting overlap. The default seeds are 18 and 1234. On Board 1 these gave distinct Bro opening charges of 40% and 82%. A seed controls exploration, but does not guarantee identical physics across batches.

```powershell
python run.py matrix --slots 1 --out "$out/cup" --workers 3 --minutes 20
python report.py "$out/cup"
python run.py matrix --slots 21 --styles bro --out "$out/cup" --workers 3 --minutes 10
python run.py contrasts --boards 4,8,14,16,23,28,6,9,11,13,25,29 --out "$out/cup" --workers 2 --minutes 12
python run.py contrasts --slots 1 --modes combo --boards 4,8,14,16,23,28,6,9,11,13,25,29 --out "$out/earlycombo" --minutes 3
python report.py "$out/cup" --include "$out/earlycombo"
```

`matrix` defaults to all Boards, all styles, all three runners, slots 1 and 21 and stock settings. `contrasts` defaults to Bro, slot 21 and the three alternatives. Restrict either plan with comma-separated `--boards`, `--styles`, `--characters`, `--slots`, `--modes` or `--seeds` (up to 16). Plan the same seeds and conditions for both halves of any comparison. A batch contains at most 16 jobs. Changing order or resuming partway can change which jobs share a process.

| Policy | Input choices |
| --- | --- |
| `bro` | Original Playtest Bro, exploration attempt 3, including forecast, launch and charged actions |
| `guard` | Softer launch, earlier stroke nearer the pivot, aim falling returns at catches, reserve Specials for falls |
| `chase` | Stronger launch, tip-biased strokes, steer toward reachable Rings and pursue an active combo for up to five seconds after unlock |
| `rush` | Firmer launch, quicker Goal retargeting, aim at switches screening the Goal and save Specials for the finish. Bro has no post-unlock Smash, so Knuckles cannot use it here |

`stock` uses normal Type settings. `combo` enables the shared 10% extra speed per visible tier above ×1. `gravity` uses 90% gravity. `coast` removes only the virtual steering axis. Each variant keeps feedback active, so later controls can change with the trajectory. The characters are Sonic (Speed), Tails (Fly) and Knuckles (Power). Type comparisons include their entire kits.

## Follow-ups

These use separate directories and stay outside the tournament. The [steering probe](rescue/README.md) requires fresh output and exact reproduction of each eligible control. `route` reads the candidate order from `study.json` and plays each slot from a fresh start with all three runners on seed 42. The extra checks use three further seeds.

```powershell
python rescue/check.py "$out/cup" --out "$out/rescue" --minutes 5
python run.py route --out "$out/final-route" --minutes 6 --workers 2
python run.py matrix --slots 12 --styles bro --boards 21,17 --seeds 106,409,808 --out "$out/slot12" --minutes 3
python run.py matrix --slots 18 --styles bro --boards 6 --seeds 106,409,808 --out "$out/latecheck" --minutes 2
python run.py matrix --slots 20 --styles bro --boards 12 --seeds 106,409,808 --out "$out/latecheck" --minutes 2
python run.py matrix --slots 18 --styles bro --boards 6 --seeds 106,409,808 --seconds 90 --out "$out/longcheck" --minutes 3
python run.py matrix --slots 20 --styles bro --boards 12 --seeds 106,409,808 --seconds 90 --out "$out/longcheck" --minutes 3
```

`--trace` records up to 24 separate trials per invocation at 12 samples per second. The viewer overlays measured positions, inputs and flipper tips on simplified geometry. The replay room flags differences against the original counters. Only matching recordings get links in tournament rows.

```powershell
python run.py matrix --trace --characters sonic,tails --slots 1 --styles bro --boards 8,10,16 --seeds 18 --out "$out/shots1"
python run.py matrix --trace --characters tails --slots 1 --styles bro,rush --boards 27 --seeds 1234 --out "$out/shots2"
python run.py matrix --trace --characters knuckles --slots 21 --styles bro --boards 4,29 --seeds 18 --out "$out/shots3"
python report.py "$out/cup" --include "$out/earlycombo" --clips "$out/shots1" "$out/shots2" "$out/shots3"
```

For the original complete evidence only, include the study notes and follow-ups. This option checks the sorted tournament digest to prevent stale conclusions attaching to new measurements. For a different run, omit the study options. Individual check folders can also be inspected with `python report.py "$out/latecheck"`.

```powershell
python report.py "$out/cup" --include "$out/earlycombo" --study --route "$out/final-route" --checks "$out/slot12" "$out/latecheck" --extended "$out/longcheck" --rescue "$out/rescue" --clips "$out/shots1" "$out/shots2" "$out/shots3"
```

The report accepts direct links such as `index.html#demo`, `index.html#film` and `index.html#replay/27/tails/rush/1/stock/1234`. For the last one, use **First stall** to inspect what happened before the controller spent a Ball.

## What runs and what counts

* `trials.gd` follows the Playtest Bro runner pattern and creates a fresh single-Act `ZoneRun` Challenge. Green Hill, three Balls, shared Team Sonic passive, no Buddies or draft. `table.gd` chooses the slot target via `RunPlan.target`. Its headless path uses the normal authored compiler, streamed collision bodies, mechanics, bumper hit registry, scoring hardware and transfers while omitting scenery and visual work. The original controller or `policies.gd` drives virtual inputs. The game owns every shot, drain, score and Goal contact.
* `run_summary` and Prototype telemetry provide outcomes, category points, character actions, combo and speed. Act Review supplies authored Ring counts. `boards.json` adds hand-reviewed mechanic labels and human prompts for the numbered Boards. Revisit those labels when geometry changes.
* The cap includes serves and protected transfers. Target and Goal times use the gameplay clock. Time to target includes only lit trials. Goal delay includes only accepted clears. A capped run still counts in the denominator. Drains exclude accepted controller retries. Both spend Balls.
* Shots count `shot_fired` events. Upper shots originate over one Ball radius above the lowest pivot. Steering counts nonzero applied impulses over on-table samples, excluding blocked, frozen, serve, ramp and Loop states. Guided Specials can count. Tier counts use the same samples. A stall flag needs four seconds within 1.5 Ball radii of an anchor without scoring. The detector misses moving cycles and can flag recoverable rests.
