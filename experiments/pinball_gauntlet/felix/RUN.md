# Running the Felix Protocol

Use the imported Godot project, Python 3.10+ and Git on Windows. The launcher uses the standard library only. Run these PowerShell commands from the repository root. Add `--godot 'C:\path\to\Godot.exe'` if needed.

```powershell
Set-Location experiments/pinball_gauntlet/felix
$out = '../../../test-results/felix'
python run.py --out "$out/probe3" --seconds 65
python run.py --out "$out/probe3" --seconds 65 --full
python run.py --out "$out/probe3" --check-parity
```

This short probe deliberately stops after 65 simulated seconds across the entire run. On the first study's build it crossed two drafts in 7,800 ticks. The comparison reads both records and checks every field except the assembly flag and node count. It rejects missing accelerated matches for ordinary runs, duplicate rows, empty comparisons and any measurement difference. It never starts Godot. A matching prefix provides a narrow check of assembly equivalence. Retest after gameplay or engine changes.

## Start a real Challenge

```powershell
python run.py --out "$out/example" --minutes 10
Get-Content "$out/example/events.jsonl" -Tail 1
```

The default job is seed 18, Sonic, Playtest Bro, Felix, the demo order, production score targets and stock physics. Each job gets a new headless Godot instance and one uninterrupted scored Challenge, starting with an empty inventory. The 21 Acts share the production run, draft history and Ring Bank. No state crosses between jobs.

Each comma-separated option adds a dimension. The launcher takes the product of those selections. Keep plans small and vary one condition at a time. For example, the following commands extend the same output with an opening target comparison and a six-personality comparison. The shared baseline is reused.

```powershell
python run.py --out "$out/example" --curves stock,open1500,open2000,open2500,open3000 --minutes 20
python run.py --out "$out/example" --personalities felix,strategist,survivor,combo,gambler,random --minutes 20
```

| Option | Selection |
| --- | --- |
| `--seeds` | Positive integers through 2,147,483,647 |
| `--characters` | `sonic`, `tails`, `knuckles` |
| `--styles` | `bro`, `guard`, `chase`, `rush` from [Darwinism I](../README.md) |
| `--personalities` | `felix`, `strategist`, `survivor`, `combo`, `gambler`, `random`. See [draft rules](DRAFTS.md). |
| `--courses` | `demo` uses the original study's order. `shuffle` uses the production planner with Boards 1–30. |
| `--curves` | `stock` or `open1500`, `open2000`, `open2500`, `open3000`. Experimental curves interpolate to 4,000 at Act 7 in 50-point increments. Later targets use RunPlan. |
| `--modes` | `stock`, `c5`, `c10`, `c15`, `c20`, `fast`, `flow` |
| `--trace` | Include sampled motion in each Act. Use small dedicated selections because recordings can be large. |
| `--full` | Ordinary runtime assembly. Both paths use the authored source and the 120 Hz physics clock. |
| `--pilot` | Opt into the isolated 100-Buddy pilot. The launcher strips inherited pilot settings and enables this flag only in the worker's own user directory. The ordinary roster has 52 Buddies. |
| `--audit` | Use the separate physics audit worker. Supply a dedicated output directory. Its script hash is checked independently. |

The `c` modes enable the specified percentage of combo scaling per visible tier above ×1. `fast` sets fall speed to 115%, roll to 120% and bumper and flipper boosts to +10%. `flow` sets fall speed to 110%, roll to 115%, gravity to 90%, bumper and flipper boosts to +5%, Loop boost to +80% and combo scaling to 10%. These are experimental presets. Neither claims to reproduce Felix's settings.

## Limits and recovery

| Limit | Default | Range |
| --- | ---: | ---: |
| `--workers` | 1 | 1–3 concurrent Godot processes |
| `--minutes` | 10 | 1–90 wall minutes per invocation |
| `--limit` | 24 | 1–96 new runs per invocation, maximum 96 jobs in a selected plan |
| `--seconds` | 2,700 | 5–7,200 simulated seconds per run |
| `--act-seconds` | 240 | 5–1,800 simulated seconds per Act |
| `--reserve-mib` | 1,536 | 1,024–65,536 MiB minimum available system RAM |
| `--worker-mib` | 2,048 | 256–8,192 MiB maximum sampled working set per worker |

Inspect memory and completion before increasing the worker limit. Even with a larger ceiling, the launcher first measures a successful worker process in the same output directory and assembly mode. Before opening an additional worker it budgets for each active worker growing to the observed peak plus 25%, and another worker at the same allowance. It polls memory roughly twice per second. Samples can miss short spikes. Windows processes run below normal priority. Keep one launcher active on the PC to stay within the global resource budget.

- The simulated clock counts serves and transfers. Gameplay time is recorded separately. A simulated limit produces `timeout`. Ninety seconds without points or a transfer produces `stall`. Both are censored observations. A genuine `defeat` requires exhausting the Ball supply. A `victory` requires 21 clears and 20 completed drafts.
- The wall deadline stops unfinished workers and exits with code 3 when jobs remain. The same code indicates that the workload limit was reached. Ctrl+C also stops the launcher's live workers. Repeat the command to run missing jobs from Act 1. Verified outcomes, including simulated timeouts and stalls, remain recorded. A higher simulation limit creates a distinct condition.
- Loading and infrastructure errors, a breached memory guard or a script error stop the invocation. Review the worker log and event before retrying. Failed processes never enter gameplay rates. An interrupted run cannot contribute Acts to a later run.
- Each output directory has a single-writer lock. Keep outputs below the ignored `test-results` folder. Choose a new directory after changing the Godot binary or measured gameplay sources. Use separate directories for audit runs, pilot comparisons and replay experiments to avoid accidental pooling.

## Files to inspect

- `metadata.json` records the base Git revision, source digest, engine digest and clock. The source digest includes local gameplay changes, measured Boards, demo order, Buddy rules and Felix GDScript. Python reporting and unrelated menu edits do not affect it.
- `runs.jsonl` contains one verified row per job. Validation checks the job identity, course, Act order, score and tick totals, Ball budgets, accepted Goals, per-Act controls, draft count, final offers, reroll payments, roster continuity and Ring balances. A row is flushed to disk when its worker finishes. Partial datasets with at least one valid row are usable.
- `events.jsonl` tracks batch IDs, terminal status, wall time and memory samples. Each `batches/<id>/` contains a job manifest, worker log and isolated user directory. Godot also writes its roster and result there when available. Keep all of these files local.
