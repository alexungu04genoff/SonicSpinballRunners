# Read-only motion audit

Opt in with `run.py --audit`. The audit extends the continuous worker and runs in a separate process and output directory. It subscribes to runtime signals and reads physics state. It never writes to the Ball, flippers, tube, control router or game. Normal runs do not load this script. The audit adds at most 150 launch requests, 500 shot contacts and 2,000 forecast comparisons per run.

## Reproduce the two pairs

From `experiments/pinball_gauntlet/felix` with a primary run already in `cup`, reuse the opening controls or collect them first.

```powershell
$out = '../../../test-results/felix'
python run.py --out "$out/screen" --seconds 150 --minutes 3 --trace --modes stock,c10
python run.py --out "$out/verification" --seconds 150 --minutes 3 --trace --modes stock,c10 --audit
python report.py "$out/cup" --screen "$out/screen" --audit "$out/verification" "$out/screen"
```

The last command rebuilds a report with these inputs only. [Full study command](../README.md) includes the remaining folders. The report verifies the same source, engine, seed, policy, roster, settings, tick caps and capture mode. All ordinary result fields, including full 12 Hz motion traces when enabled, must match exactly. Only the diagnostic payload and node count are excluded. Mismatches stop the build. The two sides of each pair never count as additional tournament entries.

## Signal boundaries

All event ticks are relative to the beginning of the run. Positions use world physics pixels with +y down. Velocities are px/s. Angles start at screen right, increasing clockwise, in degrees. Rates are degrees/s. The replay viewer separately removes Act offsets.

* **Launch request.** `intent` is Bro’s fraction after the policy modifies the plunge. `controller_charge` is the sample when he releases the button. `charge` and `release_speed` are read on transition to outbound motion. The authored resistance continues to act in the tube. `exited` supplies the exit position and velocity assigned by the tube to the physics state. `next_velocity` is the next independent Ball observation. `expected` is the normalized final tangent transformed by the tube, and `error_deg` is the signed direction difference. The authored tangent and game implementation share the same path helper, so this is an alignment check, not an independent proof of spline math.
* **Rollback.** A returning tube short of its endpoint is a weak launch. A return from its endpoint is a blocked exit. The record includes the return-to-dock tick where observed. Re-entering a tube after a successful exit is a separate launch. A pending launch at a time limit has no inferred exit.
* **Shots.** `shot_fired` supplies contact, normalized pivot-to-tip fraction and actual assist impulse. The flipper angle at the signal and change from the preceding sample give angular velocity. `prior` is the measured pre-step Ball velocity. `assisted` is the direct body state in the synchronous callback. `incoming` is inferred immediately before the assist by subtracting impulse divided by mass. The native contact solver can already have changed the velocity. `result` is the next observed Ball velocity after any remaining physics, fields, upward cap or guidance. Do not equate the assist with the full collision impulse.
* **Forecast.** On a Bro aim refresh, repeat just the selected first 90 ms sweep from `_flight_cost` using the production steering helper, gravity and live body-test query. This measures the forecast's first endpoint, not the complete eight-step path. Compare against interpolation at 90 ms between the Ball positions observed at 10 and 11 ticks. Discard changed steering and unfinished windows. A forecast collision is distinct from an observed physical impact, flipper, traversal, transfer serial change or Special. Unflagged samples can still include contacts or field effects. Interpolation can miss a brief bounce.

Each shot includes the current multiplier, radius and resolved upward speed setting. The reference limit uses the same radius adjustment as `PlaygroundBall._integrate_forces`. A match at the limit is evidence consistent with limiting. The measured result always comes directly from the Ball. Each forecast includes a list of observed events, which may overlap. Transfer serial changes cover discontinuous motion including tube exits.

The reported samples are correlated and drawn from two starts on one seed. They are useful for catching instrumentation errors and locating high-error situations. They are insufficient to estimate accuracy on every Board or to prescribe a change in launch power.
