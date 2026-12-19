# Character Types and Teams

Updated 2026-12-19. The roster follows the seven confirmed team assignments and their current bonuses.

![All 21 full portraits, face icons, Type actions and Team bonuses](runners-ui/core-roster.png)

## Ownership and roster

`CharacterDefinition` owns name, colors and references to shared `TypeAction` and `TeamDefinition` resources. Each existing Type resource in `data/types/` now owns movement, Special tuning, meter capacity/cost and Ring/bumper charge. Read-only character accessors preserve existing consumers without per-character gameplay overrides.

| Type | Shared movement | Special | Existing characters |
| --- | --- | --- | --- |
| Speed | `data/balanced.tres` (Sonic) | Target Boost | Sonic, Shadow, Amy, Espio, Metal Sonic, Marine, Emerl |
| Flight | `data/tails.tres` | Flight | Tails, Rouge, Cream, Charmy, Sage, Silver, Tikal |
| Power | `data/knuckles.tres` | Table Smash | Knuckles, Omega, Big, Vector, Eggman, Blaze, Chaos 0 |

`PhysicsTuning` still resolves profile, session overrides and centralized temporary/Buddy modifiers with existing clamps. Floaty and historical experimental profile files remain available. Playable definitions no longer use individual Shadow/Amy/Rouge/Cream/Sage/Big/Blaze profiles. Character changes use the existing profile reset; same-character replay preserves session tuning. Presentation identity stays individual.

Each resource in `data/teams/` is the authoritative configurable passive. Selection copy derives from its values. The player-facing names Sol and Flight keep the internal IDs `sol_future` and `fly`.

| Team | Speed | Flight | Power | Passive |
| --- | --- | --- | --- | --- |
| Sonic | Sonic | Tails | Knuckles | +5% all scoring |
| Dark | Shadow | Rouge | Omega | +15% enemy score |
| Rose | Amy | Cream | Big | +15% gimmick score |
| Chaotix | Espio | Charmy | Vector | +30% physical Ring score |
| Eggman | Metal Sonic | Sage | Eggman | +20% Special charge gained |
| Sol | Marine | Silver | Blaze | +20% combo duration |
| Ancients | Emerl | Tikal | Chaos 0 | +25% bumper score |

The [runner picker](runners-ui/README.md) shows one column per Team. The three rows select Speed, Flight and Power. All 21 characters use the authoritative 2D Ball. Marine, Emerl, Sage and Chaos 0 reuse their Visual Lab studies. Eggman rides the Eggmobile and drops a cosmetic bomb during his dive. Silver uses his airborne dash loop to present the shared Flight action.

## Categories and award order

`Scorecraft.SCORE_CATEGORIES` explicitly maps event kinds. The additional receipt `category` does not replace `kind`, identities, combo flags or Buddy matching.

| Category | Award kinds |
| --- | --- |
| `physical_ring` | `ring`: real RingField claims, including magnet collection, eligible rail pickups and Table Smash |
| `bumper` | `bumper`: existing bumper hardware, including moving bumpers |
| `enemy` | `enemy`: accepted destruction, contact or Special |
| `gimmick` | `switch`, `switch_bank`, `spinner_tick`, `spinner_goal`, `lane`, `lane_set`, `ring_rack`, `score_chute`, `loop` |
| `other` | Unknown future kinds; explicitly classify them before Rose applies |

Wall Switches and Drop Targets use `switch`; Drop Bank completion uses `switch_bank`. Legacy aliases normalize first. Rack completion is gimmick score; individual claimed Rings are physical Ring score. Loop completion is gimmick score; its virtual Rings remain counter-only. Springs, Dash Panels, Slingshots, rails, teleporters and gates gain no new award.

```text
normal_total = base × applicable combo/area multiplier + existing Special bonus
team_bonus = round(normal_total × matching Team rate)
buddy_bonus[id] = existing independent Buddy calculation(normal_total)
total = normal_total + team_bonus + sum(buddy_bonus)
```

Each contribution uses Godot `roundi` independently: positive halves round up, with no fractional carry. A 300-point bumper with Team Sonic, Hero Chaos Lv.1 and Knuckles Omochao Lv.1 pays `300 + 15 + 6 + 75 = 396`. A 15-point Ring with Chaotix and Hero Chaos pays `15 + 5 + 0 = 20`. Nonpositive normal awards produce no points or receipt.

Target Boost uses the pre-hit combo. Its +400 belongs to the normal award and receives the target category. Bumper hits end the chain. Every enemy defeated by Target Boost or Table Smash builds the combo once. Table Smash pays fixed base awards without charging Special. Team and Buddy additions apply afterward. Fixed completions never inherit combo multiplication. Virtual Rings never call Scorecraft or charge Special. Buddy draft rules, slots, upgrades, virtual Ring cadence, rescues and one-shot lifecycle stay unchanged. Draft examples include the same Team addition on both sides.

## Charge, combo and resets

Eggman multiplies eligible charge by `1 + special_charge_bonus_percent`, after the resolved charge multiplier and before capacity clipping. Capacity, cost and sources stay unchanged. The replenishment signal reports total actual gain once. Team attribution is the difference from capped ordinary gain: at 97/100, a normal 5-point charge leaves no retained Team contribution.

Sol multiplies the configured combo window after its existing 0.5-second minimum. The initial 3.0-second window becomes 3.6 seconds for builders, accepted extenders, Ring Links, cap refreshes and tiered decay. Eligibility, tier cap, source deduplication and rail protection stay unchanged. The countdown reads the effective window. Pause and drafts freeze existing gameplay clocks.

Team effects are references, never accumulating temporary modifiers. Combo/Special resets clear transient state and retain Team. Drain/retry preserves score, contributions, Buddies and unused meter. Act changes retain passive and run ledger, but clear Act contributions. Character changes replace Team/profile and clear combo/meter/action state, preserving unrelated modifier slots. Fresh Prototype runs/replays create fresh recorders and Buddy builds.

## Telemetry and verification

Telemetry v6 separates normal, Team and Buddy score at Act/run/target boundaries and snapshots Team identity and rates. `team_contributions` records score, score by explicit category, retained additional Special charge, extra seconds assigned to combo windows and their count. Assigned seconds are **not** measured extra survival time: later refreshes can overwrite them. Normal category and combo buckets exclude passive additions. [Field definitions](PROTOTYPE_TELEMETRY.md).

Focused deterministic coverage: `tests/character_team_regression.gd`. Real Prototype selection, score wiring, retry, pause, archive and fresh-run coverage: `tests/character_team_runtime_regression.gd`. Existing scoring, Buddy, character, physics and telemetry suites retain their contracts with Team-inclusive totals. No authored Acts, imported artwork, renderer settings or Buddy draft rules change.

Run the headless runtime suite with `-- --no-bakes`: its generated three-Act fixtures intentionally use authoring construction. The production menu still validates its own disk bakes. [Main integration verification](type-team-integration-20261201/README.md) records the focused rerun and compares outstanding failures against the main parent.

Verified locally with Godot 4.7.2 on 2026-12-01:

| Headless regression | Checks | Result |
| --- | ---: | --- |
| Character Types and Teams | 273 | Passed |
| Character Team runtime, including three-Act drafts/transfers | 57 | Passed |
| Adventure Buddies | 73 | Passed |
| Run telemetry | 14 | Passed |
| Telemetry evidence | 31 | Passed |
| Physics | 24 | Passed |
| Shared character types | 55 | Passed |
| Character Lab | 91 | Passed |
| Scorecraft | 29 | Passed |
| Economy V1 integration | 44 | Passed |
| Enemy streaming | 33 | Passed |
| Authored main game | 71 | Passed |
| Rings | 11 | Passed |
| Ring racks | 25 | Passed |
| Scoring flow | 32 | Passed |
| Prototype sound integration | 5 | Passed |

These sixteen suites passed 868 checks. A rendered Prototype run on the non-primary monitor also passed 33 selection/scoring/retry/archive/charge/combo checks. The final selection-only pass passed ten checks and its capture was inspected. Local logs and capture use `test-results/types-teams-*` (ignored).

Broader checks remain limited: `enemy_regression` passed 87 of 88 checks, failing the existing editor gesture assertion for pressing Ctrl+Shift after mouse-down. The original HEAD test prefix reproduces that failure without running character gameplay. The legacy six-Act `prototype_run_regression -- --no-bakes` never started from its menu and was stopped; a separate menu probe reports outdated/missing Green Hill data for `Clover Scoop.tres`. The disk-only Loop Workshop regression also stops at two Green Hill bake-startup checks. Production bakes were not rewritten. The new source-built three-Act test independently verifies mandatory drafts, Act-ledger reset and run-ledger/Buddy persistence. The telemetry evidence fixture was corrected to advance the existing two-second Smash before inspecting impact counters. Budget, score-feedback and Loop capture expectations were migrated to Team-inclusive totals; their bake-dependent full scenarios were not revalidated.

## Remaining balance questions

- Compare the actual Act mix: Rose has many eligible mechanisms; Dark and Ancients depend on enemy/bumper density.
- Should Team bonuses keep including the whole Target Boost finisher? This implementation uses the agreed common normal-award basis, including +400.
- Rounding turns Chaotix's +30% on 15 points into 5 (33.3% effective), and Rose's +15% on a 5-point tick into 1 (20%). Tune using actual distributions.
- Eggman's nominal +20% may be lost at capacity. Sol may benefit more from repeated tiered-decay windows than its headline percentage suggests.
- Same-Type characters intentionally converge on Sonic, Tails or Knuckles movement. Review that change on the same Act before tuning.

Manual review: compare same-Type movement, read Team copy in selection, then compare Sage charge cadence and Blaze combo recovery. Human feel and passive balance remain unverified by automated checks.
