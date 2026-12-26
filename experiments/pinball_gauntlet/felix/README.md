# Operation Pinball Darwinism II · The Felix Protocol

This is a continuous run study of the scored Prototype. [Darwinism I](../README.md) remains independently runnable. [First results](RESULTS.md) · [Run options and memory guards](RUN.md) · [Draft decisions](DRAFTS.md) · [Motion audit](audit/README.md).

The generated report lives under `test-results/felix/cup/index.html` on the study machine. Open it directly in a modern browser. All portraits, data, charts and sampled replays are embedded. The ten views include the opening windows and motion audit when supplied. No server, network or package install is required. Partial reports can be rebuilt after any verified run.

## Start small

Use PowerShell at the repository root with the imported Godot project. Run one command at a time. Use a fresh output directory for a new build. The launcher defaults to a single below-normal-priority worker on Windows. The commands in this guide are deliberately serial. Resume incomplete batches with the same arguments. Check the memory and cleanup evidence in `events.jsonl` before considering additional workers.

```powershell
Set-Location experiments/pinball_gauntlet/felix
$out = '../../../test-results/felix'
python run.py --out "$out/probe3" --seconds 65
python run.py --out "$out/probe3" --seconds 65 --full
python run.py --out "$out/probe3" --check-parity
python run.py --out "$out/cup" --trace --minutes 15
python report.py "$out/cup"
```

Inspect the probe before scaling. The first pair matched all counters and both intervening drafts through 7,800 ticks. The full path uses the ordinary Prototype authoring builder. Both paths use the same source documents, 120 Hz clock and stock gameplay. The accelerated path in `course.gd` compiles the authored physics, registers real streamed Acts, bumpers, Rings, moving hardware and scoring, retains camera-driven retirement and omits visual assembly. Parity on a prefix does not prove equivalence of every late trajectory. The exact timing of loading and moving objects may differ. The report excludes assembly checks.

## Reproduce the study

Every primary job starts in Act 1 with a 21-Act plan. Defaults are Bro, Sonic, Felix, demo order, production curve, default physics, seed 18 and production roster. `--trace` enables original motion recording. The end of a run is determined by the game or a safety stop. No individual Act results are reused. The first primary job above supplies the shared baseline.

```powershell
python run.py --out "$out/cup" --trace --minutes 15 --personalities strategist,survivor,combo,gambler,random
python run.py --out "$out/actors" --trace --minutes 15 --characters tails,knuckles
python run.py --out "$out/controls" --trace --minutes 15 --styles guard,chase,rush
python run.py --out "$out/shuffle" --trace --minutes 15 --courses shuffle --seeds 18,1234
```

The opening study uses a **150-second window across the entire continuous run** with no per-Act cutoff inside that window. These jobs retain the normal 21-Act lifecycle, including all real draft decisions. Analyze the opening three Acts separately. The windows are excluded from primary survival, Hall and Buddy totals.

```powershell
python run.py --out "$out/screen" --seconds 150 --minutes 5 --trace --curves stock,open1500,open2000,open2500,open3000
python run.py --out "$out/screen" --seconds 150 --minutes 6 --trace --modes c5,c10,c15,c20,fast,flow
python run.py --out "$out/verification" --seconds 150 --minutes 3 --audit --trace --modes stock,c10
python run.py --out "$out/screen" --seconds 150 --minutes 3 --trace --curves open2500,open3000 --modes c10
```

After screening, a second seed tests both promoted factors independently and together. The closest seed-18 draft rival and the Strategist get another comparison against Felix. The isolated 100-Buddy pilot has its own output, definitions and report.

```powershell
python run.py --out "$out/fresh" --trace --minutes 15 --seeds 1234 --curves stock,open3000 --modes stock,c10
python run.py --out "$out/rival" --trace --minutes 15 --seeds 1234 --personalities random,strategist
python run.py --out "$out/pilot" --trace --minutes 15 --pilot
python report.py "$out/pilot"
python report.py "$out/cup" --include "$out/actors" "$out/controls" "$out/shuffle" "$out/fresh" "$out/rival" --screen "$out/screen" --audit "$out/verification" "$out/screen"
```

Add `--study` to the last command to attach the written verdict only when the exact original evidence digest matches. Omit it for new measurements. The reporter expects separate output folders under `test-results/felix` and rejects incompatible sources, duplicate jobs, mixed rosters and audit recordings without a matching control. Adjust `--clips` from 0 to 32 to change the number of embedded recordings without altering counts. Links such as `index.html#run/1/3`, `#buddy/jade_wisp`, `#screen`, `#audit` and `#film/1` open the corresponding evidence in the assembled file. Run numbers refer to the current sorted sample.

## Design

* **Course.** `RunPlan.build` receives the 30 numbered sources, a single Green Hill theme to hold presentation constant and seven Zones. Shuffle uses its output as-is. Demo reads Darwinism I’s 21 proposed IDs and recomputes offsets with the production connector alignment. The laboratory override changes the requested target before scoring starts. It keeps both the course snapshot and active target consistent. No assets, saved preferences, Buddy tuning or production functions are edited.
* **Curves.** Stock calls `RunPlan.target`. Open 1,500, 2,000, 2,500 and 3,000 interpolate from that opening target to 4,000 at Act 7, rounded to the closest 50. Open 2,500 exactly follows 2,500 / 2,750 / 3,000 / 3,250 / 3,500 / 3,750. Act 7 onward always uses production targets.
* **Physics.** `c5`, `c10`, `c15` and `c20` set extra speed per visible tier above ×1. `fast` changes fall limit to 115%, roll to 120%, flipper and bumper boosts to +10%. `flow` changes fall limit to 110%, roll to 115%, gravity to 90%, flipper and bumper boosts to +5%, Loop boost to +80% (stock +100%) and combo scaling to 10%. These are experimental combinations. The production resolver applies Type and Buddy effects. A preset comparison cannot identify the effect of one slider.
* **Controller.** The original Bro and [three existing policies](../policies.gd) use attempt index 3, one controller and one private launch stream per run. The controller's dry and lit-Goal clocks restart with each Act. Normal transfer blocking resets its approach. No retries are added beyond the existing policy. Speedrun inherits Bro's lack of a post-unlock Table Smash. A policy’s blind spot can affect several strategies.
* **Lifecycle.** Only game-produced results close an Act. The worker listens for real shots, Specials and actual draft states, then calls the public Buddy APIs. The same game instance continues through the normal transfer. Inventory, Special meter, earned Rings, rescue limits, cooldowns and progression follow production code. The run has no menu, human deliberation or save writes to a player profile.
* **Safety.** The default simulation caps are 2,700 seconds overall and 240 per Act. A 90-second stretch without points or a transfer is a controller stall even if the Ball keeps moving. Neither cap nor stall is a gameplay loss. Gameplay clocks exclude serves and transfers. Tick budgets include them. Separate wall, memory, process and loading guards bound infrastructure failures. Only fully checked records enter the dashboard. Interrupted jobs restart at Act 1.

## Measurement boundaries

The primary result is a trajectory for a specified seed, course and pair of policies. Matched comparisons share conditions and compare only jointly observed events. A cleared-Act median excludes censored and failed attempts. Different builds can change later offers, eligibility and time at risk. Several policies can share an identical early trajectory, so raw pooled counts are descriptive.

The game distinguishes physical pickups, virtual bonuses and distinct physical sources deposited on a clear. Only deposited Rings pay for rerolls. A successful flipper shot means a `shot_fired` event. Ready ticks use `ready_to_use` on eligible on-table samples, excluding blocked, serve, frozen, ramp and Loop states. Requests, committed activations and game-reported successful uses are different quantities. Free-motion Ball speed comes from Prototype telemetry. Tier shares use eligible ticks. A multiplier peak can last a single tick.

Buddy measurements use the actual award ledger and [observed benefit counters](effects.py). Some effects lack activation receipts. Zero measured payouts can mean no opportunity, a passive modifier, or an unobserved benefit. The time split at unlock is available for the whole build. Per-Buddy contribution covers the whole Act. Expansions, charge and saves have no invented point equivalent.

Replays use 12 Hz samples and static Board outlines with Act offsets removed. Rapid input taps, moving obstacles, Rings and collisions can fall between samples. These are original controller recordings from the measured runs. Inspect the Act ledger for exact counters. The separate audit uses physical signals and 120 Hz observations.
