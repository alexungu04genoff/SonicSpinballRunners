# Pinball Darwinism · first tournament

**Start human testing on Board 13. Keep 27 in the review queue. Leave the physics defaults alone.** Board 13 cleared 24/24 early attempts with zero drains or retries and 23 runs with at least one successful flipper shot. Board 8 also cleared 24/24, but 14 of its clears had no successful flipper shot at all.

[Run the lab or rebuild the offline dashboard](README.md). Local report from the project root → `test-results/pinball_gauntlet/cup/index.html`. The dashboard includes trial counters, paired comparisons, 10 recorded motion reruns and separate follow-up evidence. Raw rows and HTML stay local.

## Proposed playtest order

All 21 Boards are distinct and cover the 12 featured mechanics. The order alternates new demands with opportunities to recover. The live pool still shuffles. The checks below use Bro, default physics, seed 42, each runner once per proposed slot, 60 seconds per attempt. Each Act starts fresh with three Balls. These counts cannot predict survival through a continuous run with Buddy drafts.

| Zone | Boards in order | Targets | Clears | Reason to play |
| --- | --- | ---: | ---: | --- |
| 1 | **13 · 14 · 1** | 1,000–2,000 | 9/9 | Learn a return, follow a Loop, then choose a spring or a dash. No lost Balls here. |
| 2 | **24 · 5 · 18** | 2,500–3,500 | 7/9 | Introduce magnetism and a suspended rail before aiming short flippers at a bank. |
| 3 | **28 · 11 · 15** | 4,000–5,000 | 9/9 | Steer out of dashes, weigh a gated reward against a direct climb, try paired controls. |
| 4 | **20 · 25 · 17** | 5,500–6,500 | 7/9 | Choose an alcove, a target bank around the Loop or the switch gallery. |
| 5 | **10 · 3 · 26** | 7,000–8,000 | 6/9 | Time a moving bumper, read a downward chute and climb past moving hardware. Four drains here. |
| 6 | **29 · 9 · 6** | 8,500–9,500 | 5/9 | Give a spinner scoring break before timing lanes and carrying speed past a magnet. |
| 7 | **22 · 12 · 4** | 10,000–11,000 | 5/9 | Build a fast chain, recover over a repelling field and open the summit gate. |

**48/63 cleared and 56/63 lit the Goal.** Eight physical drains, zero retries. The first proposed order had Board 21 at Act 12 and cleared 46/63. The recommendation changed after testing both candidates at 6,500 points with three further seeds (106, 409 and 808) for each runner. Board 17 lit 9/9 and cleared 8/9. Board 21 lit 2/9 and cleared 1/9. These extra trials informed selection, so the new order needs independent human review.

**The time limit nearly rejected two viable late candidates.** Boards 6 and 12 each cleared 0/3 on seed 42. On the three additional seeds they each cleared 3/9 at their proposed targets in 60 seconds. With identical settings and a 90-second cap each cleared **8/9**. Ten late finishes fell beyond tick 7,200, two by just 19 ticks (0.16 s). These are separate runs. Watch the pace of scoring on 6 and how much time remains to reach the Goal on 12. Neither result justifies editing geometry.

## Where the bottleneck moved

The tournament contains **1,188 trials** and 10.53 hours of simulated time at 120 Hz. The early default matrix covers all 30 Boards × four styles × three Types × two seeds (18 and 1234). The far target repeats Bro only on all 30 Boards. Three alternatives add 216 late trials on a balanced panel of 12 Boards. Combo scaling adds 72 early trials on that same panel. Each attempt uses a single Green Hill Challenge, no Buddies, three Balls and a 60-second trial clock including serves and transfers. Target and Goal times below are gameplay seconds, conditional on reaching the relevant event.

| Controller and target | Lit | Cleared | Median to target | Median lit to Goal | Physical drains | Retries | Shots | Reached ×4 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Bro · 1,000 | 180/180 | 169/180 | 6.9 | 3.7 | 7 | 10 | 622 | 110 |
| Cautious · 1,000 | 179/180 | 169/180 | 7.5 | 3.0 | 8 | 2 | 850 | 101 |
| Aggressive · 1,000 | 180/180 | 173/180 | 5.8 | 4.3 | 9 | 11 | 483 | 109 |
| Speedrun · 1,000 | 178/180 | 167/180 | 6.3 | 2.7 | 2 | 28 | 493 | 99 |
| Bro · 11,000 | 39/180 | 28/180 | 45.4 | 1.9 | 20 | 29 | 1,708 | 164 |

* **Early misses mostly happened after unlock.** 678/720 cleared. Of 42 misses, 39 spent at least ten gameplay seconds with a lit Goal. Aggressive found more Rings (median 12 vs Bro’s 9). Speedrun finished quickest after unlock among clears but spent 28 Balls on retries. Cautious tied Bro with eight fewer retries and one more physical drain. Shots are counts, so longer attempts have more opportunities.
* **At 11,000, reaching ×4 was insufficient.** Bro peaked at ×4 in 164 attempts, including **125 that never lit** the Goal. Nine of the 11 lit misses had under ten gameplay seconds after unlock. There were 148 timeouts and four runs out of Balls. Knuckles cleared 15/60, Tails 8/60 and Sonic 5/60.
* **Tails on Board 16 warrants a side-by-side human test.** Both Sonic and Tails lit 8/8 early attempts. Tails cleared 8/8 with a median 2.6 s after unlock, Sonic 5/8 with 22.4 s among clears. Neither used a Special. The difference could reflect the Type profile interacting with Bro's aim. Across the early matrix Tails and Knuckles each cleared 236/240, Sonic 206/240.
* **Board 29 offers a late scoring break.** Spinner ticks and completions accounted for 36,572 of 70,097 points across six default late clears. Board 4 cleared 5/6 and its switches and bank paid 29,085 of 71,988 points. Its separate summit gate was already open on 20/24 first eligible early samples after unlock. Check if players can distinguish lighting the Goal from opening the gate.

## What steering, gravity and speed changed

Matched Bro trials at 11,000 on Boards 4, 6, 8, 9, 11, 13, 14, 16, 23, 25, 28 and 29. Each featured mechanic occurs twice in this panel. The same 72 default attempts are reused in every comparison. The two exclusive columns count cases that cleared in only one condition.

| Condition | Lit | Cleared | Variant only | Default only | Drains | Retries | Stalled runs | Reached ×4 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Default | 21 | 16 | — | — | 7 | 9 | 8 | 71 |
| Combo +10% per tier | 24 | 20 | 7 | 3 | 11 | 5 | 7 | 70 |
| Gravity 90% | 20 | 16 | 5 | 5 | 13 | 8 | 6 | 70 |
| Steering off | 12 | 11 | 0 | 5 | 103 | 0 | 0 | 56 |

**Steering protected Balls even on tied Boards.** Turning it off cost 14 drains against zero on Board 28, despite 0/6 clears both ways. Board 29 cleared 6/6 both ways with five extra drains without steering. Sixteen attempts ran out of Balls without steering, zero with it. In the full early matrix the stick applied an impulse on 993,021 of 1,479,834 on-table ticks (67.1%). Of those impulses, 484,246 were countersteering.

**Combo scaling deserves a human comparison.** The median paired increase in per-run average speed was 15.0 px/s. In the 16 pairs that both lit, the median paired time to target fell 2.4 s. Four extra clears came with four additional drains and four fewer retries. Board 4 improved 5/6 → 6/6 but drains rose from one to five. Board 6 slipped 2/6 → 1/6. Lower gravity also traded winners, including Board 11 (0/6 → 3/6) and Board 9 (2/6 → 0/6). Two seeds per runner cannot settle either tuning choice.

**At 1,000 points all three extra clears went to Sonic.** Bro went from 69/72 to 72/72 with combo speed, gaining Boards 4, 16 and 25. Median paired time to target barely moved (0.0 s to one decimal). Physical drains rose from one to three, clears with zero successful flipper shots rose from 18 to 23, and ×4 runs fell from 46 to 40. Faster clears can shorten the opportunity to build a combo. Check whether players still get to practice their returns.

## The trap test

Board 27 cleared **16/24** early, lowest in the matrix. It had 14 retries and two physical drains. Both early runs that exhausted all Balls were Speedrun attempts here, each using three retries. All six late default Bro attempts stalled and none reached the target.

A four-second stationary flag occurred in 30/120 early trials on lane-barrier Boards 7, 9, 15, 23 and 27, against 14/600 elsewhere. That association suggested a controller test. The [first-stall probe](rescue/README.md) reproduced ten eligible early Bro attempts exactly and then changed only the steering request at the flag. On the nine lane-Board cases, unchanged Bro escaped **0/9** and a 0.6 s left then 0.6 s right input escaped **9/9**. On Board 2 both escaped. Across ten pairs, retries fell from ten to four but clears fell from eight to seven. Recovery and finding a winning line are different problems.

## Human review and limits

1. Ask a new player to make a deliberate return on 13, then compare 8. Watch recovery from the rail on 5 and shared flipper controls on 15.
2. Repeat a lane stall on 27 and test a stick reversal. Compare Sonic and Tails on 16. Check lane readability on 9 and the gallery choice on 17.
3. Time the moving hazards on 10 and 26, check chute direction on 3, then compare 29, 6, 12 and 4 with a real Buddy draft. Try default and combo speed on the summit.

The policies share perception and a forecast. The samples are small, selected and correlated. Timeouts are censored observations. No trial rates measure subjective fun. The two full-assembly parity pairs matched on Boards 1 and 10. Five of ten recorded motion reruns matched every tournament measurement. Of the five that differed, only Board 10 with Sonic changed clear status. A six-trial repeat in the recording batch order with capture disabled reproduced all six corresponding recorded rows. Seeds alone cannot guarantee identical paths across batches. The dashboard keeps reruns separate.

Baseline checkout `1276801eb1`, Godot 4.7.2. The local manifests include source, working-diff and engine hashes. Sorted tournament SHA-256 `f938fb78777dd5bcbd21e14ce8b101c62b678e9824e471150daaa8a0b0db5d66`.
