# Human Element · first study

[Reproduce the experiments](README.md) · [Assumptions and control model](METHOD.md) · [Exposure definitions](EXPOSURE.md)

**Keep 3,000 / +10% (D) as the first human playtest candidate.** It gave the slower two control models more opening shots than the 1,000-point alternatives. A Beginner completed a seven-Zone Challenge with it. It also missed the original pacing expectation on every imperfect clear of the first screen. The setting deserves a comparison with **2,500 / +10% (E)** for players who spend too long earning the target. Reducing the speed bonus to +5% (F) did not consistently prevent losses.

The 1,000-point curves are useful when the aim is rapid access to the first draft. The 3,000-point curve without a speed bonus (C) also deserves a pacing check. Neither the highest clear rate nor one complete win establishes enjoyment or general accessibility. Keep live defaults unchanged. These generated test Boards control the route and do not support level redesign decisions.

## What the evidence covers

The [offline workshop instructions](README.md) include all launch commands. The first report has 94 validated starts, 479 Act entries, 387 clears, 385 drafts and 4.45 gameplay hours including window tails. The 120 Hz gameplay clock excludes serves, transfers and draft pauses. Each window had a 135-second simulation budget, including serves and transfers. Full attempts allowed 2,700 simulated seconds and at most 240 seconds per Act.

| Sample | Starts | Seeds | Scope and outcomes |
| --- | ---: | --- | --- |
| Opening | 64 | 18, 902 | 40 Zone 1 completions, 7 defeats, 17 unfinished |
| Diagnostics | 18 | 18, 671, 902 | 14 Zone 1 completions, 1 defeat, 3 unfinished |
| 52-Buddy Challenge | 11 | 671 | 1 victory, 9 defeats, 1 Act timeout, no scoreless stall |
| Isolated 100-Buddy pilot | 1 | 671 | 1 victory |

The first two rows analyse only Acts 1–3 even when a window continued. Their full ledgers retain every later event, including one later defeat. The opening, timing, draft and cast comparisons overlap. The original [Felix study](../felix/RESULTS.md) observed 11 victories in 19 full starts, four defeats, three timeouts and one stall. Its routes, seeds, controllers and settings differ. The two victory fractions cannot measure a human skill penalty. Direct comparisons use the same seed, course and settings apart from the factor of interest. Small paired counts and mixed survival lengths are more informative here than a pooled significance test.

Use the workshop fragments `#run/91/18` for Chip in the winning run, `#run/88/10` for Survivor's timeout and `#run/94/21` for the pilot finish. The run numbers refer to this exact report.

## Why clear rate misses the effect of anticipation

We first delayed flipper decisions in isolation, using Bro's original launch, steering and Special policies. The reactive arm waited until a near-contact observation. The predictive arm could plan for a falling Ball. Both used the Regular reaction range and zero timing jitter on seeds 18 and 671, setting D. The controller still adapted to each trajectory after a decision. Only the Butterfly study kept every later input identical.

| Flipper decision | Opening clears | Estimated approaches hit | Successful shots | Drains | Aggregate gameplay |
| --- | ---: | ---: | ---: | ---: | ---: |
| Near contact plus delay | 6/6 | 23/33 | 23 | 3 | 179.3 s |
| Anticipated | 6/6 | 32/34 | 33 | 0 | 203.9 s |

The slower finishes came with more productive returns. A geometric sweep encounter is a proxy for an opportunity. A single encounter can contain several shots. The two trajectories generate different numbers of approaches. These are descriptive totals over two seeds.

### Does a reaction threshold exist?

With the same 50-tick anticipation horizon, no extra jitter, original non-flipper policies and the same two seeds, we varied only the minimum flipper reaction. The requested delay rounds up to whole ticks. On-time means that the controller delivered on its own predicted reach tick. It can still be wrong about the actual trajectory.

| Delay | Delivered on forecast | Shots | Drains | Clears | Scoring time | Time after unlock |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 120 ms | 25/25 | 23 | 1 | 6/6 | 134.8 s | 7.3 s |
| 180 ms | 30/31 | 29 | 1 | 6/6 | 136.8 s | 28.5 s |
| 240 ms | 28/33 | 29 | 2 | 5/6 | 134.1 s | 47.4 s |
| 300 ms | 21/26 | 24 | 1 | 6/6 | 136.2 s | 61.2 s |
| 360 ms | 9/21 | 14 | 3 | 6/6 | 139.8 s | 7.7 s |

Scoring time includes time at risk before an unreached target. Time after unlock includes any unfinished navigation. The three fastest response settings on seed 18 produced identical first-three-Act flipper schedules. At 300 ms, the first pulse arrived six ticks later. Seed 671 diverged sooner. The abrupt change in forecast adherence near the longest delay warrants a human check. Two seeds cannot locate a universal reaction cliff. The 300 ms sample spent almost a minute more after unlock than the 120 ms sample even though scoring time was similar.

## What went wrong with the perfect opening

The 30-window screen crossed all five controller profiles with all six settings on seed 18. Each start used Sonic, Bro's physical playstyle, rarity-first drafting, a 135-second simulation window and the same demo route. This section excludes activity after the first three Acts. No safety stop counts as a defeat. Each row below pools the four imperfect profiles.

| Setting | Zone clears | Acts cleared | Median clear | Within 25–40 s | Shots | Drains | Specials | Median Act mean speed | Free ticks at ×4 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| A · 1,000 / stock | 4/4 | 12/12 | 16.6 s | 3 | 35 | 8 | 8 | 186.8 px/s | 6.8% |
| B · 1,000 / +10% | 4/4 | 12/12 | 13.2 s | 3 | 21 | 5 | 5 | 178.4 px/s | 11.4% |
| C · 3,000 / stock | 3/4 | 11/12 | 28.2 s | 7 | 40 | 9 | 9 | 171.0 px/s | 9.2% |
| D · 3,000 / +10% | 3/4 | 11/12 | 23.0 s | 0 | 46 | 7 | 8 | 203.9 px/s | 17.5% |
| E · 2,500 / +10% | 4/4 | 12/12 | 21.3 s | 3 | 34 | 7 | 9 | 198.3 px/s | 17.1% |
| F · 3,000 / +5% | 3/4 | 11/12 | 25.2 s | 3 | 45 | 9 | 9 | 175.7 px/s | 19.4% |

In D, original Bro finished in **29.8 / 35.7 / 35.8 seconds**. All three landed in the proposed band. The 11 imperfect clears missed it entirely. Experienced finished in 23.6 / 11.2 / 20.8 seconds. Casual took 23.5 and 66.6 seconds, then the window closed mid-Act. Regular's 45.2-second second Act included 19.6 seconds finding the Goal. Beginner's 59.5-second second Act involved 54.4 seconds earning the target. Duration alone obscures the difference.

Across settings, counting only first-three-Act presses, Original linked 79/79 delivered flipper edges to a shot. Experienced linked 52/55, Regular 70/76, Casual 50/74 and Beginner 49/74. The profiles respectively skipped 0, 1, 5, 12 and 13 planned presses. Planned misses belong in a separate denominator. The natural variation in realized error rates includes repeated random sequences on matched seeds.

### Repeat the openings on a second seed

These are the four shared Sonic windows per setting, Regular and Beginner on **18 and 902**. Seed 18 is reused from the screen above. The denominator for Act clears includes partial entries. A window reaching the end of Zone 1 is complete here even if its continuous game later times out. All six groups produced at least one Special in every opening. Only D, C and F ever did so in Act 1.

| Setting | Zone clears / defeats / unfinished | Cleared / entered | Median clear | Earning | Goal lit | Shots | Clears with no shot | Drains | Specials |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| A | 4 / 0 / 0 | 12 / 12 | 16.6 s | 147.8 s | 58.0 s | 23 | 3 | 8 | 8 |
| B | 4 / 0 / 0 | 12 / 12 | 18.1 s | 142.8 s | 68.3 s | 22 | 5 | 5 | 6 |
| C | 2 / 0 / 2 | 10 / 12 | 29.2 s | 318.6 s | 76.7 s | 47 | 1 | 9 | 10 |
| D | 3 / 0 / 1 | 11 / 12 | 28.0 s | 308.1 s | 77.6 s | 50 | 1 | 10 | 10 |
| E | 3 / 1 / 0 | 11 / 12 | 29.2 s | 266.5 s | 106.1 s | 44 | 1 | 12 | 10 |
| F | 2 / 1 / 1 | 8 / 10 | 25.8 s | 241.2 s | 81.2 s | 50 | 1 | 11 | 8 |

**B was the easiest opening by clears and physical drains.** Five of its twelve clears required no assisted shot. D more than doubled its shots and gave more time to use the controls. On seed 902 Regular landed all three D clears within 25–40 seconds. Beginner ended the window in Act 3. Across both seeds E saved 41.6 seconds of earning compared with D, then spent an extra 28.5 seconds after unlock. Lower targets alone cannot guarantee a brisk finish.

The second seed exposed a particularly harsh sequence. Every Beginner in the D roster comparison missed commitments 1, 2, 7, 9, 11 and 12. Matched random draws made the comparison repeatable, and greatly reduced its independence. The 25% profile parameter governs all discrete flipper errors, with a 40% chance of a skipped press given an error. Six skips in twelve is an observed cluster. The full Beginner D win on seed 671 skipped 20 of 159 commitments.

## One press, seven outcomes

Open `#butterfly`. The original controller for this clip is **Regular**, seed 18, Sonic, Felix, D. Its first left pulse began on tick 2,008 and lasted seven ticks. Six offsets and a zero-offset replay started from Act 1. Every branch matched all recorded state digests through its first different command. The zero-offset branch also matched the entire original Act and all frames. All later controls were fixed to the recorded tape. Each displayed clip stops at the Goal or the end of 22 simulated seconds including service.

| Shift | Score at clip end | Outcome |
| ---: | ---: | --- |
| −100 ms | 2,631 | Still earning |
| −50 ms | 2,615 | Still earning |
| −25 ms | 3,345 | Goal at tick 2,179 |
| 0 ms | 3,345 | Physical drain at tick 2,229 |
| +25 ms | 4,017 | Physical drain at tick 2,550 |
| +50 ms | 3,114 | Goal at tick 2,137 |
| +100 ms | 2,489 | Still earning |

All seven registered **three** successful flipper shots. The highest-scoring branch drained. Three ticks earlier kept the same total score and turned a drain into a clear. Six ticks later produced the earliest Goal. This is a causal comparison of this pulse under open-loop continuation. It does not imply a globally optimal offset. A drain in this clip consumes one Ball and leaves a live Challenge.

## Can an imperfect player finish?

Fresh seed 671, full Challenge budget, Sonic, Felix. Each row starts empty on the same seven-Zone course. The stock three-Ball allocation resets at each Act, subject to Buddy effects. A time cap is distinct from exhausting that supply.

| Profile | Setting | Result | Gameplay | Shots | Physical drains | Cleared on last Ball | Rescues |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| Regular | F · +5% | Defeat in 12 | 481.7 s | 73 | 10 | 2 | 0 |
| Regular | D · +10% | Defeat in 14 | 547.6 s | 75 | 10 | 3 | 0 |
| Beginner | F · +5% | Defeat in 3 | 146.1 s | 16 | 5 | 1 | 0 |
| Beginner | D · +10% | Victory | 805.7 s | 110 | 23 | 7 | 1 |

All three defeats occurred with the Goal already lit, with zero manual retries. Beginner was still alive after 23 drains because they were spread over 21 Acts and protection covered a critical loss. Regular lost both runs despite fewer total drains. Open the Survival view to see the clusters.

The winning Beginner run missed 20 planned presses outright. It spent zero Rings on rerolls, made 20 decisions and finished with 294 banked Rings, 173,672 points and one Ball left. Its build contributed 47,624 points, of which 37,420 arrived by unlock. Felix picked Chip at draft 15. It was eligible once, spent its rescue in Act 18 and remained on the team through Act 21. Counting all six equipped Acts as activation opportunities would understate the value of that rescue.

## Characters and the cost of a shiny card

The same Beginner controller, D, Felix and seed 671 reached Act 10 with Tails and Act 11 with Knuckles. Tails succeeded on all 11 Special activations and Knuckles on all nine. Sonic succeeded on 17 of 22 over the full victory. Shot counts and drain totals depend on survival time. These three walks through the course cannot establish a beginner Type ranking or a skill ceiling.

Tails chose Dark Chaos Chao at draft seven. The active score bonus cost one starting Ball in Acts 8–10. Across those Acts it paid 1,245 points. In Act 10 Chip saved the second drain, then the third ended the run before unlock. The reduced stock made that second loss rescue-eligible. Removing the card would also change scoring and subsequent decisions. The data cannot tell us whether Tails would have survived without it.

**Isolated pilot.** Regular, Sonic and Felix on D lost in Act 14 with 52 Buddies and won in 1,060.6 s with the expanded 100. The pilot had 17 physical drains, 177 successful shots and 33 successful Special uses out of 33 activations. It acquired Tails Chao after Act 4 and upgraded it after Act 6. Its gravity and magnet benefits have no direct point receipt. Many other cards and the subsequent trajectories changed. This is one lead for a matched ability study. It cannot establish a benefit from roster size.

## Does speed punish a good combo?

Across nine production D Challenges on seed 671, 122 Acts contributed time at risk. These are repeated pathways with different draft policies, Types and survival windows. Each row pools counts before division. Free seconds exclude serve, transfer, frozen motion, ramps and Loops. Points include all awards credited at a visible tier, including those outside free motion. The rate measures yield per free second. A drop counts expiry or a tier decrease. Special cashouts and drains are counted separately.

| Tier | Free s | Points/s | Speed px/s | Physical drains / min | Flipper hits / approaches | Escaped / approaches | Combo drops / min | Steering share |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| ×1 | 2,942.8 | 102 | 171 | 60 / 1.22 | 413/525 | 411/525 | 5.30 | 71.3% |
| ×2 | 842.9 | 179 | 189 | 17 / 1.21 | 163/201 | 155/201 | 12.67 | 76.6% |
| ×3 | 679.5 | 226 | 188 | 11 / 0.97 | 101/132 | 101/132 | 10.86 | 72.9% |
| ×4 | 621.5 | 443 | 192 | 9 / 0.87 | 89/135 | 109/135 | 12.65 | 77.0% |

The drain column shows the count followed by the rate per minute. **×4 was less precise but still recoverable in these trajectories.** Hit share fell from 78.7% at ×1 to 65.9% at ×4. Escapes including passive bounces and Goals rose from 78.3% to 80.7%. A hit and an escape need not coincide. The drop rate is higher than ×1, where a new chain must first start before it can expire. Controller inputs, available shots, rich scoring sequences and survival all select which samples ever reach ×4. This comparison alone cannot isolate the speed slider.

The closest comparison comes from the two paired D/F starts. Compare only the 12 Acts reached by both Regular jobs and three reached by both Beginner jobs. All 15 pairs entered with identical acquired Buddy levels. D cleared 15/15 with nine physical drains, 77 shots and 540.5 s of play. F cleared 13/15 with 15 drains, 89 shots and 627.8 s. The extra shots at +5% came with more time on the table. At ×4, D hit 10/14 approaches, F 7/10. That difference is too small to separate with these samples.

## Drafting under pressure

The six matched Regular Sonic starts used setting D, seed 671. Total receipts and spending reflect different run lengths.

| Policy | Result | Gameplay | Drains | Retries | Ring spend | Buddy points | Special activations |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Felix | Defeat in 14 | 547.6 s | 10 | 0 | 0 | 16,725 | 15 |
| Strategist | Defeat in 8 | 322.2 s | 6 | 0 | 60 | 750 | 9 |
| Survivor | Timeout in 10 | 616.6 s | 2 | 0 | 60 | 7,440 | 25 |
| Random | Defeat in 17 | 816.7 s | 13 | 1 | 20 | 11,043 | 21 |
| Combo | Defeat in 19 | 938.2 s | 13 | 0 | 140 | 9,885 | 32 |
| Gambler | Defeat in 12 | 524.6 s | 8 | 0 | 140 | 16,586 | 12 |

The largest direct Buddy payout in this six-way test belonged to Felix. Combo went deepest. None of the six won. Survivor's Act 10 lit at 19.4 s, earned 80,919 additional points, activated 15 Specials, drained zero times and timed out with 86,517 against a 5,500 target. This is a controller navigation case. Removing that Act lowers the D ×1 scoring yield from 102 to 80 points per free second. The direction of the ×4 comparison holds.

Across all 11 production Challenges, Chip appeared in six hands, was picked four times and was present in 29 Acts, with an unspent rescue entering 25 of them. Three eligible losses triggered three saves. Two of those Acts cleared. All three triggering losses were physical drains. In the previous Felix study Chip saved three times in 129 equipped Acts, including a retry case. The new sample makes protection worth investigating. The old and new exposure mixes differ substantially.

Dark Chaos Chao appeared in four hands and was picked three times including upgrades. Its 10 equipped Acts paid 4,309 points and eight cleared. Tails Omochao appeared in four hands, was selected once and accompanied four Acts, three cleared. There is too little opportunity-matched evidence for an accessibility recommendation based on gravity or fall modifiers. Jade Wisp was equipped for four Acts with no eligible loss in this full-run sample. This says nothing against its ability to refund an eligible loss.

## Recovery and completion favour different Types

Open `#access/cast`. Each of the 21 characters made one D start with Beginner, seed 902 and Felix. Count Acts 1–3 only. Each Type gets seven starts. The median time from unlock to Goal uses clears. The other clocks include unfinished attempts. A successful Special is the game's Type-specific counter.

| Type | Zone clears / defeats / unfinished | Cleared / lit / entered | Drains / gameplay min | Hits / approaches | Escapes | Specials successful / used | Earning | Goal lit | Median to Goal |
| --- | --- | --- | --- | --- | ---: | --- | ---: | ---: | ---: |
| Speed | 0 / 2 / 5 | 10 / 13 / 17 | 30 / 2.78 | 85/152 | 109 | 13/17 | 489.6 s | 157.0 s | 12.1 s |
| Fly | 1 / 1 / 5 | 15 / 15 / 21 | 12 / 0.86 | 80/136 | 105 | 21/21 | 831.8 s | 6.1 s | 0.1 s |
| Power | 5 / 1 / 1 | 19 / 20 / 21 | 25 / 2.25 | 85/146 | 99 | 13/13 | 557.0 s | 109.8 s | 0.6 s |

**Fly finished every lit Act, yet only Tikal finished the Zone.** She cleared with 14 shots and no drains. Fly spent over 99% of gameplay earning points. Power had about 2.6 times the drain rate and completed five Zones. Chaos finished in 94.0 s with one drain. Try Tikal and Chaos alongside the original trio when testing the difference between recovery and pace.

On this seed Tails, Rouge, Charmy and Cream shared the same first three Act times and drain counts. All seven members of each Type also share their controller random streams. Team score bonuses can vary even at the same Type. Repeated paths are a reason to avoid treating these as independent tests of abilities. Speed's difficulty on this window coexists with Sonic's complete win on seed 671.

Tails took one drain under both D and F on seed 902. He cleared two Acts in D, still earning when the window closed, and all three in F. Sonic and Knuckles both lost in Act 1 on F, reaching Act 3 in D. Knuckles had already lit its Goal before the D cutoff. These reversals make a universal slower preset premature.

### Would steering help a controller that already makes mistakes?

In four D starts with Sonic, Regular and Beginner on seeds 18 and 902, disabling steering reduced opening completions from 3/4 to 1/4. The steered group cleared 11/12 entered Acts with 50 shots. Without steering it cleared 7/10 with 37 shots. Both groups incurred **ten physical drains**. With steering off, Bro spent three additional Balls on retries, two in the same losing Act. The steered runs spent zero. Free time at ×4 fell from 14.1% to 4.7% without steering. This isolates the input channel, while leaving later decisions adaptive. The trajectories, time spent and exposure all changed. It cannot identify a causal benefit for a specific ×4 approach.

## Physical verification and limits

The [Motion Audit](../felix/audit/README.md) recorded **896 releases**, 895 measured exits, no recorded rollback and one unresolved tube at a window boundary (Experienced, B, seed 18, Act 7). The largest measured angular difference from the authored tangent was below 0.000003°. Across first-three-Act launches in the seed 18 screen, median absolute intended versus released charge error was 0.5 percentage points for Original, 0.6 for Experienced, 1.7 for Regular, 3.7 for Casual and 5.6 for Beginner. The launch timing errors reached the actual game.

All **2,156** assisted shots linked to a delivered flipper command. On 566 shots the immediate upward velocity after assistance exceeded the resolved limit by over 0.001 px/s. Every one reached that limit within 0.001 px/s at the next observation. This is consistent with the production speed cap. The pre-assist velocity is inferred from the measured immediate state, mass and applied impulse. The next Ball velocity is a separate measurement. The assist is only one part of the contact response.

The schedule check covered 37,032 recorded plans across channels. The largest Act logged 1,159 of the 1,400 allowed. One matched 135-second D Regular start agreed with its Motion Audit disabled for all ordinary fields, including commands. The 15 mutually cleared original Act ledgers agreed with the earlier Felix screen. A separate earlier assembly control still matched over 7,800 ticks. These checks cover measured states and outcomes. They cannot rule out every possible observer effect.

### Accounting and reproduction

* The main study ran at most two headless workers, normally one during memory pressure. The launcher sampled memory twice per second. The peak observed working set of a study worker was 227 MiB. We reduced concurrency and used a 1,280 MiB system reserve with a 320 MiB worker cap for the last batches. Fourteen interrupted worker attempts remained in the event log as system memory stops. Every affected job subsequently completed from the beginning. No interrupted worker supplied a gameplay result.
* The on/off control, input tape and seven replays are separate from the 94 starts. All starts use real game controls. No score, trajectory, geometry, Buddy balance or live defaults were changed. Precise sampled positions and knowledge of tuning still favour the agent. Its misses and decisions are synthetic. Human enjoyment, manual draft time, visibility and real motor skill remain unmeasured.
* The local study manifest records checkout `a76f1cc553d4a159b997eb67a444a3f4485abe36` when collection started. The shared checkout included an export path constant in the run configuration from parallel work. The lab records source bytes independently of Git. The gameplay source digest was `5a09f8fc582c8018bdf5ddc03b3691c1d0283363951206908b6f055bfcfc34bf`. The worker digest was `119b116f2401f1bb3171712db406c2b146a4073c0456cb89c4126095f483aa98`. Metadata also records the engine and audit digests.
* The workshop accepts these findings only for evidence SHA-256 `aa30c3144bedece74b9cddcedfd6582bbfc1ac2e8d44c7650a287272609b3989`. The [reproduction commands](README.md) also build independent reports for other versions. Retain the raw ledgers locally for full audit vectors and replay verification.

## A short human playtest

1. Alternate D and E across players on the same first three Acts. Record seconds to unlock, seconds to Goal, shots, physical drains and deliberate retries. Ask when they first understood the objective.
2. Repeat a familiar return and then an unexpected rebound. Ask when they meant to press. Check anticipation, visual readability and actual controller lag before assigning a reaction threshold.
3. Try Tails and Knuckles beside Sonic, then Tikal or Chaos. Ask when steering and the first Special helped. Check whether the player earned enough points and had time to notice their first Buddy choice.
4. Compare a fast ×4 return on D with F. Record a hit, passive escape, drain or unresolved approach. Ask separately whether the added speed felt rewarding and whether recovery felt possible.
5. On a longer run, record total session time including drafts. Watch last-Ball choices, whether Chip’s rescue and Dark Chaos Chao’s cost were understood, and whether an already lit Goal was easy to locate.
