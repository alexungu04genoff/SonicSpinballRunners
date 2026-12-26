# Can a steering change free the Ball?

Run this follow-up from the project root after collecting the early stock Bro trials. Use a fresh output directory.

```powershell
python -B experiments/pinball_gauntlet/rescue/check.py test-results/pinball_gauntlet/cup --out test-results/pinball_gauntlet/rescue --minutes 5
```

The probe selects the first four-second stall in each eligible trial with 1.5 seconds left on the trial clock. It takes up to 20 trials in sorted job order, runs one worker and saves verified pairs in `rescue.json`. Exit 3 means the time budget expired. Raw reruns stay separate from the tournament.

Each pair repeats the original seed, launch and feedback controller. The control must reproduce the entire original row. Both reruns must reproduce the first flag's tick and rounded anchor, with identical Ball number, position, velocity, radius, score and intended steering at that point.

For the intervention, a controller observer requests full left for 72 ticks, then full right for 72 ticks. It runs after Bro chooses inputs and before the normal input router reads them. It leaves guided tracks and blocked input alone. The following tick confirms the router received each command. `changed` counts commands that differed from Bro's intended direction on that run. Other controls continue responding to the live game.

An escape requires movement beyond three Ball radii from the actual flag-time position within 180 ticks (1.5 seconds at 120 Hz), without losing the Ball or returning to serve in that window. `crossed_at` is the first threshold crossing in ticks after the flag. `max_px` is the largest displacement in physics pixels. A clear can end observation early.

Compare control-only and intervention-only escapes. A positive result identifies a recoverable position for that launch. A negative result leaves other steering patterns, flipper timing and Specials untested. This selected sample cannot establish trap prevalence or prove a geometry defect.
