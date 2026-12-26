# The Felix Protocol · first findings

**Rarity first is a viable shortcut.** Sonic with Bro and Felix finished the fixed demo on both stock seeds, spending zero Rings. Random also won twice and split the head-to-head on time. No single winner emerges.

**Test a 3,000-point opening with +10% speed per tier above ×1.** Keep all other sliders at stock. Try 3,000 / 3,150 / 3,350 / 3,500 / 3,650 / 3,850, then the existing 4,000 in Act 7 and +500 thereafter. Keep the current live game and demo geometry intact pending human review.

[Reproduce the study](README.md) · [Draft rules](DRAFTS.md) · [Motion audit](audit/README.md). Local reports under `test-results/felix` use `cup/index.html` for production and `pilot/index.html` for the separate 100-Buddy test. Run numbers below refer to the unfiltered production report. For example, append `#run/3/8` to inspect Sonic on Board 11.

## The sample

We used one continuous seven-Zone Challenge per start, 30 numbered sources, one theme and real scored play. Each victory includes every one of its 20 intervening decisions. The principal comparisons share a seed, route and all settings except the named treatment. The experiment deliberately samples a few contrasts, with many shared early trajectories. Treat counts as descriptions of this sample.

| Cohort | Observations | What it tests |
| --- | ---: | --- |
| Production, seed 18 | 12 | Six draft policies, two additional Types, three additional controllers and one shuffled course |
| Production, seed 1234 | 7 | Opening target × combo speed, Random and Strategist rematches, one shuffled course |
| Separate opening screen | 13 | Seed 18, 150 simulated seconds each, compare the first three Acts |
| Separate verification | 2 | Observers on versus two matching opening controls |
| Assembly check | 2 | Ordinary and accelerated paths for 65 simulated seconds |
| Separate pilot | 1 | Same seed-18 Sonic, Bro, Felix and stock demo, expanded roster |

The 19 primary starts produced **11 victories, four defeats, three Act timeouts and one stall**. That is 11/19 observed victories and 11/15 among natural endings. Censoring is informative here. Neither rate estimates the chance a person will win. Across 4.24 gameplay hours there were 329 Act entries, 321 clears and 310 drafts. Victories took a median 16 min 19 s, spanning 10 min 29 s to 21 min 26 s. Clocks exclude serves, transfers and human draft time.

We re-counted Darwinism I's 720 early default trials. There were 678 clears, median 12.1 s, 271 below 10 s, 137 with no successful shot and 275 with at most one. All 575 clears within 25 s lacked a Special. Those trials started fresh. Here **44 of 75 clears within 25 s used a Special**. Charge survives transfers. Only one of 19 opening Acts showed a ready sample, and none activated a Special. If the demo needs an early taste of Type identity, test the entire first Zone.

## What the speed sliders bought

Seed 18, Sonic, Bro, Felix, Boards 13 → 14 → 1. Times below are sums in seconds. Scoring ends at unlock. Time after unlock includes any further scoring. Each row is a single continuous opening.

| Start | Physics | Total | To unlock | Shots | Specials | Drains |
| ---: | --- | ---: | ---: | ---: | ---: | ---: |
| 1,000 | Stock | 71.7 | 52.6 | 15 | 2 | 1 |
| 1,500 | Stock | 67.5 | 51.1 | 11 | 2 | 0 |
| 2,000 | Stock | 80.4 | 55.8 | 13 | 2 | 0 |
| 2,500 | Stock | 89.7 | 58.7 | 13 | 2 | 0 |
| 3,000 | Stock | 109.0 | 91.2 | 16 | 2 | 1 |
| 1,000 | +5% | 56.8 | 35.6 | 11 | 1 | 0 |
| 1,000 | +10% | 44.6 | 28.3 | 6 | 1 | 0 |
| 1,000 | +15% | 34.2 | 29.7 | 7 | 1 | 0 |
| 1,000 | +20% | 42.3 | 34.6 | 6 | 1 | 0 |
| 1,000 | Fast | 25.9 | 25.1 | 3 | 1 | 1 |
| 1,000 | Flow | 82.3 | 41.0 | 12 | 2 | 0 |
| 2,500 | +10% | 88.8 | 68.3 | 14 | 2 | 0 |
| 3,000 | +10% | 101.4 | 61.7 | 15 | 3 | 0 |

Fast gave Bro just three successful shots for the whole Zone. Flow spent half its opening finding Goals. These [multi-slider presets](README.md) mix roll, fall speed and boosts, with gravity, Loop and combo changes in Flow. No reliable attribution to Felix emerged from 65 local run archives. Neither preset represents his settings.

**Fresh seed 1234** yielded an unusually clean comparison. All three winning rows below shared all 20 card decisions and the same acquired levels entering every Act. The 3,000 / stock run timed out on Board 25 after unlocking it. Keep it in the denominator.

| Run | Start / speed | Zone 1 total / scoring | Zone 1 shots | Whole run | Median Act mean speed | ×4 tick share | Drains |
| --- | --- | ---: | ---: | --- | ---: | ---: | ---: |
| #016 | 1,000 / stock | 29.5 / 23.3 s | 8 | Won in 1,004.1 s | 157.7 px/s | 13.7% | 1 |
| #015 | 1,000 / +10% | 44.4 / 28.3 s | 6 | Won in 801.8 s | 165.4 px/s | 17.2% | 2 |
| #014 | 3,000 / stock | 158.1 / 106.8 s | 29 | Censored at Act 11 | — | — | 1 so far |
| #013 | 3,000 / +10% | 118.5 / 100.2 s | 32 | Won in 830.6 s | 174.9 px/s | 17.1% | 1 |

The proposed pair lasted 29.8 / 35.7 / 35.8 s on seed 18 but 17.4 / 63.6 / 37.5 s on seed 1234. It gave more flipper play than +10% alone on both seeds with no opening drains. Only one seed took that pair through all seven Zones. Its full run was **173.5 s shorter than stock despite spending 89 s longer in Zone 1**. Whole-run navigation fell from 261.4 to 109.2 s. Faster recovery, sustained momentum and a predictable duration remain hypotheses.

## Where the minutes went

| Slots | Cleared / entered | Median clear | Median to unlock | Median after unlock | In proposed band | Time at ×4 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1–6 | 112/113 | 25.8 s | 20.3 s | 2.3 s | 31 in 25–40 s | 8.6% |
| 7–15 | 141/147 | 49.4 s | 35.6 s | 6.5 s | 52 in 40–60 s | 11.2% |
| 16–21 | 68/69 | 41.6 s | 35.5 s | 5.6 s | 12 in 60–90 s | 21.6% |

Medians are separate distributions of clears. Tier shares use all eligible on-table ticks. 248 Acts reached ×4, yet just 13.0% of eligible ticks held it. Ten clears had no successful shot. Ready samples occurred in 287 Acts. The game accepted 369 of 369 Special requests and counted 339 successful uses. Bro checks readiness before requesting. There were 53 physical drains, 18 accepted manual retries, six Jade Wisp refunds and three rescues.

**Finishing is a separate skill.** In 38 clears the lit Goal took longer than scoring. In the stock seed-18 demo, Sonic took 987.6 s, Tails 640.3 s and Knuckles 628.9 s. After unlock they spent 349.3, 58.6 and 126.6 s respectively. About 84% of Tails' time advantage came after unlock. On Board 11 alone, Sonic spent 142.2 s lit, Tails 2.9 and Knuckles 8.0. All three entered that Act with the same build. Sonic and Knuckles had identical picks throughout. Tails' first choice differed. Repeat before inferring a Type advantage.

**Keep the proposed demo** in Zones of three, 13–14–1 / 24–5–18 / 28–11–15 / 20–25–17 / 10–3–26 / 29–9–6 / 22–12–4. Preserve early recovery and the late breather while checking these cases.

* **Boards 25 and 26** cleared 13/16 and 12/14. Together they consumed 1,176 seconds after unlock including incomplete attempts. All three primary timeouts happened here. Gambler lost on 25 with 10,988/6,000. Chase lost on 26 with 26,513/8,000. Watch the final approach and gate state before raising targets.
* **Board 27** landed in slot 12 in both shuffled starts. Bro spent two Balls on retries with zero physical drains both times. Chip rescued #004, which later fell 14 points short on Board 1. Run #017 ended on 27. See `#film/1` and `#run/17/12`. This exposes a controller risk and a source of bias in rescue value.
* **Board 5** stalled Guard at 2,431/3,000 after 35 successful shots and a final 90 s without points. Inspect `#film/17`. Motion can continue during a scoring stall. Board 29 cleared 13/13 with median 21.6 s to unlock and 0.5 s to finish. Median target divided by time to unlock was 356 points/s there versus 93 on Board 5. Swap their slots in a future controlled diagnostic before setting Board-specific targets. Route position, mature builds and survival confound this comparison.

## The shiny build and its price

On seed 18, Felix reached all targets 32.6 s sooner in aggregate than Random, then spent 53.6 s more finding Goals. Random won the race by 20.9 s. On 1234 Felix won by 40.0 s. Random spent 60 Rings per run. Strategist took eight Commons and won in 1,285.5 s on the first seed, then timed out in Act 11 on the second. Combo used 39 Specials and spent 220 Rings but took 1,144.2 s. Gambler spent 110 and lost in Act 11. These comparisons cannot establish the optimal rarity mix.

**Run #003.** Felix acquired Hero Chaos, Dark Chaos and Master King Koco by draft seven. Together they paid 41,918 of 47,601 Buddy points in a 174,824-point victory. Across the build, 35,298 Buddy points arrived by unlock and 12,303 later. Dark Chaos earned 1,417 over 263.3 s at level one and 14,288 over 551.6 s at level two. Higher targets and partners changed at the same time. Match upgrade opportunities and pre-unlock exposure before tuning.

| Buddy | Hands offered / 342 | Final hands / 310 | Picks incl. upgrades | Acts held | Acts with a measured benefit | Receipt |
| --- | ---: | ---: | ---: | ---: | ---: | --- |
| Hero Chaos | 40 | 37 | 31 | 165 | 165 | 86,415 points |
| Dark Chaos | 35 | 32 | 23 | 121 | 121 | 124,027 points |
| Master King Koco | 20 | 18 | 11 | 117 | 117 | 108,860 points |
| Chip | 32 | 30 | 11 | 129 | 3 | Three rescues |
| Blue Wisp | 17 | 13 | 2 | 10 | 1 | 510 points |
| Egg Carrier | 23 | 20 | 1 | 10 | 1 | 60 points |

Acquisition can outlast a one-shot benefit. Held Acts count recorded build membership. A payout requires an opportunity and a measured receipt. Passive effects may lack receipts. Late joiners face survivor bias. Review Blue Wisp and Egg Carrier with opportunity-specific counters before assigning blame. Chip's infrequent rescues mattered.

The game counted 5,704 physical pickups (median 16 per Act) and 4,230 deposited Rings. Seventeen runs could afford a reroll at draft two and two at draft three. Of 32 paid rerolls, 10 raised the best rarity, 12 held and 10 lowered it. Thirty-one cost 20 and only one cost 30. The sample says little about higher prices. Across 310 decisions there were 61 upgrades, 35 keeps and 64 removals. Eighteen runs filled their slots, 15 by draft five. Twelve expanded capacity. Test whether a larger inventory preserves a valued pairing through the next two drafts.

**Isolated 100-Buddy pilot.** One stock seed-18 Felix win took 878.1 s with eight keeps, 26 Specials, six drains and 28,628 Buddy points. It spent 679.7 s reaching targets versus 638.4 in production. Its shorter overall time came from finishing. Different offers and trajectories preclude attributing the result to catalogue size.

## Instrument check

The ordinary and accelerated workers matched across 7,800 ticks and two drafts. This verifies a prefix only. The optional observers matched their controls on both stock and +10% over 18,000 ticks each, including all ordinary counters, choices and sampled motion. The recorded worker peak across retained jobs was 337 MiB, with at least 1,908 MiB available at sample times. These are sampled values.

* All 14 launches exited. Actual release exceeded intent by 0.005–0.683 percentage points. The emitted exit and next measured Ball vectors agreed exactly. Maximum directional difference from the shared authored tangent was below 0.000002°. Weak and blocked rollbacks were absent, leaving those logging paths unconfirmed by this sample.
* In **10 of 40 shots**, the assisted velocity exceeded the radius-adjusted upward limit. All ten next readings matched that limit within 0.001 px/s and retained horizontal velocity. The largest change was −473.02 to −367.70 px/s vertically at ×4 with +10%. In the other 30 the two vectors agreed. An assist impulse alone can overstate exit speed. Pre-step velocity is observed, immediate pre-assist velocity inferred.
* The first 90 ms of Bro's forecast yielded 1,706 unchanged-steering comparisons. Median endpoint error was 0.75 px on 1,474 unflagged sweeps and 7.91 px on 161 predicted contacts with observed mechanics. The remaining 65 mechanic-only and six forecast-only samples had medians of 2.48 and 0.92 px. Flipper events overlapped 25 windows, with 11.27 px median error and 15 at least 10 px off. The largest miss, 64.11 px, was unflagged. Recheck Board 24 at tick 10,759 before assuming event coverage is complete. These correlated samples assess one forecast step.

## Next human session

1. Counterbalance stock and 3,000 / +10% on the same first Zone. Record deliberate shots, saves, the first usable Special, and whether players recognized it. Ask which moments felt fast or idle.
2. Compare Sonic and Tails on 11, 25 and 26. Count attempts after unlock. Ask players to point out the route and explain misses. Try 27 without prompting a retry.
3. At the first full inventory, ask which Buddy the player would keep, replace or reroll and why. Time draft deliberation separately.
4. Repeat the two-factor comparison on fresh shuffled seeds and other Types. Test retry behavior independently. Match early and late Board slots before pursuing per-Board tuning. No balance or geometry change follows automatically from automated play.

The shared checkout was based on `bf96d72c`, with the lab scripts and a concurrent, unused export-path constant in the run configuration. Source SHA-256 was `5a09f8fc582c8018bdf5ddc03b3691c1d0283363951206908b6f055bfcfc34bf`. Use a fresh folder if the checkout differs. Study fingerprint for primary and opening records, SHA-256 `7d3188b02627fae4597837fe86781827d283b47cb482ce9f2d3499cd08f179d8`. The dashboard binds its editorial verdict to this sample. Generated data, browser checks and recordings stay local.
