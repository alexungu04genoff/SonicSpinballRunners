# Buddy effect review

**Design proposals for the 44 Buddies at [46a42137](https://github.com/alexungu04genoff/SonicSpinballRunners/tree/46a42137) · 19 December 2026.** The [live catalog](../scripts/prototype/buddy_catalog.gd) remains the source of current values. All changes below are candidates for playtesting.

**Start with the draft.** In 1,000 seeded first hands, 647 offered at least one table specialist whose feature was missing from the next Act. Of 975 specialist cards drawn in total, only 152 matched the next Act and 407 matched any of the next three. An extra 20% pays nothing if the player never sees the target.

| First pass | Reason | Suggested change |
| --- | --- | --- |
| Make a usable hand | Nine Challenge hands had three specialists with no next-Act target. In Practice, 185 hands included Chip or RC Fighter Jet despite unlimited retries. | Reserve at least one immediately useful option when possible. Check the game mode and the next table first. Prefer specialists with a match soon and show the next known match. Preserve seeded choices and the existing free-slot rules. |
| Give the Ring counter a purpose | Twenty physical Rings with Flicky I and RC Spaceship I produced nine extra virtual Rings and zero extra points or charge. | Give Flicky points and RC Spaceship charge. Keep virtual Rings separate from physical pickups, combo progress and further rewards. |
| Protect costs and rewards | A copied Doom’s Eye II keeps +20% after removing its Ball cost. All three one-use charge bonuses can fire into a full meter. | Exclude Ball-cost rates from copies. Hold unused one-time charge for the next Special in that Act, then expire it. Never trigger a second use. |
| Make choices distinct | Both Legendary Chaos Chao lose to their mutually exclusive alternatives at equal levels. Shahra duplicates RC Fighter Jet. Master King Koco never catches Knuckles Omochao I. | Reward a clean Ball, last-Ball risk, a Special refund and long-term growth, respectively. Test the changes separately. |

## How to read the review

The five persistent slots make opportunity cost important. A reliable Chao I is the reference for a scoring slot. A specialist should earn more on a matching table. Survival, control and Special access have value beyond their direct points. Rarity is a label in the current draft. It does not change draw weights.

**15 Buff** proposals raise a payoff or speed up progression. **9 Rework** proposals change a trigger or reward. **6 Fix** proposals cover eligibility, lost benefits and risky interactions. **11 Keep** recommendations retain the core effect. **3 Test** recommendations need human play before changing numbers. Rates separated by a slash are levels one and two. A single value is a one-level effect.

The ten-table rotation and the 19-table authored pool have different coverage. A table count shows whether a mechanic exists. It says nothing about a particular player's chance of reaching it.

## Score and combinations

| Buddy | Verdict | Current effect | Why | Proposed action |
| --- | --- | --- | --- | --- |
| **Hero Chaos Chao** · Legendary | Buff | All score +2% / +4%. | Rare Chao always matches or beats it at the same level. Equipping either blocks the other. | Keep the base. Add +4% / +8% until the first drain of each Act. A clean Ball earns +6% / +12% total. |
| **Dark Chaos Chao** · Legendary | Buff | All score +8% / +16%. Lose one starting Ball each Act in Challenge. | Doom’s Eye pays more at the same cost. Practice waives the cost entirely. | On the last Ball, double its rate to +16% / +32%. Keep the existing base and Ball cost. Offer in Challenge only. |
| **Lock-On Cartridge** · Epic | Fix | Snapshot one owned fixed score rate at its current level. The copy survives removal of the source. | A copy of Doom’s Eye II pays +20% even after dropping the original restores full stock. Both together pay +40% for one Ball. | Exclude rates with a Ball cost from copy options. Keep snapshots for ordinary rates and explain that later upgrades do not transfer. |
| **Master King Koco** · Legendary | Buff | Start at 0% Bumper score. Add 2 percentage points per clear, up to 12%. | Even the cap trails Knuckles Omochao I at +25%. Taking it after Act 1 in a six-Act run gives 0%, 2%, 4%, 6%, 8%. | Start at +10%. Add 5 percentage points per clear, up to +35%. It ties today’s Knuckles I after three clears and beats it after four. |
| **Knuckles Omochao** · Epic | Test | Bumper score +25% / +50%, including combo and Special points. | Bumpers supplied 39.7% of sampled score. Level one adds 5,900 points, or 9.9%, with no Ball cost. | Compare +15% / +30% against current rates in human runs. Level one would still add 5.95% here. Check repeated Bumper hits before cutting it. |
| **Chao** · Rare | Keep | All score +3% / +6%. | Level one adds 1,687 points, or 2.84% after rounding. It has no trigger requirement. | Use this as the benchmark for one reliable slot. Keep the low-risk option available. |
| **Doom's Eye** · Epic | Keep | All score +10% / +20%. Lose one starting Ball each Act. | Level one adds 6,113 points, or 10.3%. Losing one of three Balls makes a meaningful wager in Challenge. | Keep the trade. Prevent a copy from bypassing the cost and compare survival against Dark Chaos Chao. |
| **Dreamcast** · Legendary | Keep | Increase owned fixed score rates by 25% before rounding. Copies, growth and flat payouts are excluded. | On 100 points, Chao I gains just 1 extra point. Knuckles Omochao I gains 6 and II gains 13. Its value depends on the roster. | Keep the multiplier. Show total gain from the equipped rates on a matching example. Avoid implying +25% to all score. |
| **Death Egg** · Epic | Fix | Choose Rings, Bumpers, enemies or gimmicks. Gain 35% there and lose 10% elsewhere. | Break-even is 22.2% of normal points before rounding. The sample gained 4,507 on Bumpers and lost 2,451 on Rings. | Keep the wager. Disable absent categories and show the net change each choice would have made on the last Act, clearly labeled as history. |
| **Dark Chao** · Rare | Keep | Enemy score +25% / +50% and 1 / 2 virtual Rings per defeat. | Enemies appear on all ten tables. Level one adds 2,750 points, or 4.62%, before any value from the Ring counter. | Keep the rate. Require a remaining enemy on custom courses. Label the extra Rings as counter-only. |
| **Mini ARK** · Legendary | Keep | First enemy scored at ×4 each Act pays +300. | Three of 20 attempts qualified. An enemy that raises the combo to ×4 can still receive a lower multiplier on a Special. | Keep +300. Say “first enemy scored at ×4” and show the multiplier on the payout. Check normal hits, Homing and Table Smash separately. |
| **Orca** · Rare | Buff | On the last Ball, new Bumpers in each combo pay +25%. | Knuckles Omochao I pays the same on every Bumper. Only 18 qualifying hits across seven attempts would pay Orca. | Test +50% on fresh last-Ball hits. That pays 2,300 across this sample and keeps repeated contacts ineligible. |
| **Clucky** · Rare | Buff | Every three distinct Bumpers in an Act pay +50. | Fifteen payouts across 20 attempts add just 750 points. A table with five Bumpers can pay only once. | Try +100 per set of three. The sample would gain 1,500 points. A deliberate route can beat Chao I on a six-Bumper table. |

## Rings, charge and Specials

| Buddy | Verdict | Current effect | Why | Proposed action |
| --- | --- | --- | --- | --- |
| **Flicky** · Rare | Rework | Every five physical Rings add 1 / 2 virtual Rings. Progress carries between Acts. | Virtual Rings change the display only. They give no score, charge, combo progress or survival benefit. | Keep the counter reward and add 25 / 50 points per group of five. Twenty pickups pay 100 / 200 points. Never emit a second pickup. |
| **RC Spaceship** · Epic | Rework | Every four physical Rings add 1 / 2 virtual Rings. Progress carries between Acts. | Its faster counter has the same limitation as Flicky. Equipping both also costs two of five slots. | Keep the counter reward and give 4 / 8 base Special charge per group of four. Twenty pickups yield 20 / 40 charge before modifiers and clipping. |
| **Hero Koco** · Epic | Buff | Every two Specials add 5 percentage points to physical Ring score, up to +20%. | The first Special gives nothing. Eight uses reach the cap. Even at cap, the sampled Ring share implies about +2.7% total score. | Give +10 percentage points per Special, up to +40% after four. Preserve progress between Acts. Test with the new RC Spaceship. |
| **Ricky** · Rare | Keep | The first Ring Link each Act pays +90. | Thirteen attempts linked. That pays 1,170 points. Its share of the target falls from 6% in Act 2 to 0.82% in Act 21. | Keep +90 early. Track whether players drop it in long runs before adding late scaling. |
| **Mini Mother Wisp** · Epic | Buff | First Ring Link each Act grants 10 base Special charge. | A Link occurred in 13 attempts. Ten charge is only two ordinary Rings before modifiers and can disappear at full meter. | Test 20 charge on the first Link. Save any overflow until the next Special in that Act. |
| **Orange Wisp** · Rare | Buff | First true Spring use each Act grants 12 base Special charge. | Three of ten tables have Springs. Just three attempts triggered one. Slingshots do not count. | Try 25 charge on the first Spring. Preserve overflow for the next Special that Act. Offer near a Spring table. |
| **Tornado 2** · Epic | Fix | First advance to ×4 each Act gives 15 base Special charge. | Nine attempts reached ×4. One first trigger already had a full meter. The opportunity can be spent for zero gain. | Keep 15. Hold unused charge until the next Special this Act. Apply the same rule to the two other once-per-Act charge rewards. |
| **Caliburn** · Legendary | Keep | First Homing or Table Smash impact on a Bumper or enemy each Act pays +150. | Both successful impacts in the Special-enabled trials qualified. Fly has no eligible impact and is already filtered out. | Keep +150. Name the two eligible attacks. Test Power and Speed with manual targeting before raising the payout. |

## Balls and survival

| Buddy | Verdict | Current effect | Why | Proposed action |
| --- | --- | --- | --- | --- |
| **Chip** · Epic | Fix | Once per run, restore one Ball when the final Ball is lost. | It can save a run even after the goal opens. Practice has unlimited retries, yet Chip appeared in 100 of 1,000 first hands. | Keep the rescue. Hide Chip in Practice and retain the spent indicator until players can remove it at the next draft. |
| **RC Fighter Jet** · Rare | Fix | One extra starting Ball for the next Act only. Uses no slot. | Exactly matches Shahra in Challenge. It still appeared in 92 of 1,000 Practice hands with unlimited retries. | Keep this as the simple one-shot Ball reward. Make it Challenge-only. |
| **Shahra** · Epic | Rework | One extra starting Ball for the next Act only. Uses no slot. | The Epic and Rare versions currently have identical value and exclude each other. | Give a one-shot wish that refunds 50 charge after the first Special next Act. Keep it slot-free. Allow it alongside RC Fighter Jet and in Practice. |
| **Hero Chao** · Rare | Buff | Once per run, clear an Act without losing a Ball to add one starting Ball next Act. | Requires a clean clear and ties up a slot for a delayed reward the Jet gives immediately. Even a refunded drain breaks the streak. | Allow one clean-clear reward per Zone while equipped. Keep the next-Act timing and the clean condition. Show when it rearms. |
| **Jade Wisp** · Rare | Keep | Refund the first Ball lost before reaching the score target, once per run. | Protects early mistakes. It resolves before Chip and cannot cover a drain after the goal opens. | Keep the timing and one-use limit. Keep the visible spent state and the clean-Act rule. |

## Table features and completions

| Buddy | Verdict | Current effect | Why | Proposed action |
| --- | --- | --- | --- | --- |
| **Magician Chao** · Epic | Fix | Bonus Rack, Switch Bank, Spinner Goal and Lane Set score +25% / +50%. | Five of ten tables qualify. It matches or beats five narrower alternatives and can appear with no remaining completion. | Keep +25% / +50% as the broad option. Require at least one paying completion. Pay specialists more for committing to one type. |
| **Orbot** · Epic | Rework | Spinner half-turn score +25% / +50%. | A base tick is 5 points. Level one adds just 1. Across 51 sampled ticks the bonus totaled 71 points. | Try +5 / +10 flat points per paid half-turn. At those same counts level one pays 255. Keep it separate from Pecky’s goal reward. |
| **Pecky** · Rare | Buff | Spinner Goal score +20% / +40%. | On a 300-point goal Pecky I earns 60 and Magician Chao I earns 75. Two tables have goals. | Try +40% / +80%, paying 120 / 240 on a 300-point goal. Check repeated completions with Orbot. |
| **Cheese** · Rare | Rework | Bonus Rack completion score +20% / +40%. | Zero of ten rotation tables have Bonus Racks. Six of 19 authored tables have them. Magician Chao also pays more on racks. | Keep the rack rate. Add 100 / 200 points for the first complete trail of at least three physical Rings each Act, including ordinary trails. Update eligibility. |
| **Picky** · Rare | Rework | Complete three distinct Bonus Racks to unlock +2% all score for the rest of the run. | No qualifying racks in rotation. Even after the work, Chao I pays more from the start. | For the first Ring Link or Bonus Rack each Act, add 2 percentage points to all subsequent score. Cap at +6% after three Acts. Qualify on either event. |
| **Egg Golem** · Rare | Buff | All Switch Bank completions, including drop banks, pay +25% / +50%. | Same rate as Magician Chao across a smaller set. Two tables qualify. Latchkey Rise can pay repeatedly. | Try +35% / +70%. A 500-point bank would add 175 / 350. Check repeated clears with Magician Chao. |
| **Blue Wisp** · Rare | Buff | Drop Target Bank completions pay +25% / +50%. | Only Picket Pass qualifies. Both Egg Golem and Magician Chao already match the rate. Neither scripted attempt completed a bank. | Try +45% / +90% for the narrowest bank specialist. Test the 520-point bank with both broader bonuses equipped. |
| **Omochao** · Rare | Buff | Individual floor and wall switch score +15% / +30%. | Only Latchkey Rise qualifies. Level one earns 15 on a base 100-point switch. Drop targets do not count. | Try +30% / +60% on genuine switches. Keep the reward on individual hits to distinguish it from bank bonuses. |
| **Cubot** · Epic | Rework | Every four distinct scoring floor or wall switches per Act pay +80. | The rotation tops out at two eligible switches per table. Five of 19 authored tables have four or more. | Count distinct drop targets too. Pay +120 per four unique switches or targets per Act. Update the course check and deduplicate by target. |
| **Froggy** · Epic | Keep | Individual scoring lanes pay +20% / +40%. | Windmill Weave is the only matching table. Its two trials produced 15 lane awards and +572 at level one. | Keep the rate. Offer near lane tables and check repeat routes before increasing it. |
| **Koco** · Rare | Buff | Lane Set completions pay +25% / +50%. | Magician Chao matches it. Only Windmill Weave qualifies, and just one sampled set completed for +103. | Test +40% / +80%. The same 410-point completion would pay +164 at level one. Keep Froggy focused on individual lanes. |
| **Yellow Wisp** · Rare | Keep | Completed Loop score +25% / +50%. | Two tables pay 650 or 715 per Loop. Eight completions would add 1,352 at level one. | Keep the rate. Offer near a Loop and watch repeated completions before increasing its value. |
| **Egg Carrier** · Epic | Rework | Score Chute awards +20% / +40%. | A full three-tick pass pays 75 normally and adds just 15 at level one. Only Bell Tower Drop qualifies. | Use +15 / +30 flat points per paid tick. One full pass would add 45 / 90. Verify repeated passes on both chutes. |
| **Pink Wisp** · Rare | Rework | First rail finish with an active combo each Act extends that combo by one second. | Only Ribbon Viaduct has a rail. All four sampled finishes had no active combo, so the extension never paid. | On the first rail finish, give +2 seconds to the current combo or to the next combo started on that Ball. Show when the extension is ready. |
| **Tornado** · Epic | Buff | A rail finish arms +100 for the next combo builder, once per Act. Draining disarms it. | Only one table supports the two-step play. Ricky gives +90 for a much more common event. | Test +200 on the next builder. Retain the drain reset and one payout per Act. Highlight the armed state. |

## Movement and collection

| Buddy | Verdict | Current effect | Why | Proposed action |
| --- | --- | --- | --- | --- |
| **Yacker** · Rare | Keep | Ring magnet radius +25% / +50%. | Level one collected 190 physical Rings versus 178 in the matched baseline. Seven of ten attempts collected more and none collected fewer. | Keep both levels. Verify that stronger attraction still leaves intentional Ring routes on tight tables. |
| **Sonic Omochao** · Epic | Test | Rolling acceleration +10% / +20%, assist cutoff +8% / +16% and downward speed limit +2% / +4%. | Level one scored higher on three of ten matched inputs. Faster approaches change the right time to flip. The cutoff controls assistance. | Keep the numbers pending manual tests. Describe faster rolling and slightly faster falls. Test aim and recovery with and without steering. |
| **Tails Omochao** · Epic | Test | Gravity −8% / −16% and downward speed limit −6% / −12%. Mass stays unchanged. | Level one scored higher on four of ten matched inputs. The same timing collected 142 Rings versus 178. A different arc demands different inputs. | Keep the numbers pending manual tests. Check return timing and whether both levels can finish the same ramps, rails and Loops. |

## Evidence and limits

### Draft and course audit

The [player session](../scripts/prototype/session.gd) uses the [ten-table rotation](../scripts/endless/endless_plan.gd) in the player build. The [Prototype plan](../scripts/prototype/run_plan.gd) can use all 19 authored tables or a subset. The [course filter](../scripts/prototype/buddy_course.gd) checks the selected pool in scored Endless and the remaining Acts in a finite run. A valid long-term pick can therefore sit idle for several Acts.

| Feature | Rotation | Authored pool | Rotation tables |
| --- | ---: | ---: | --- |
| Bumpers and physical Rings | 10/10 | 19/19 | All |
| Enemies | 10/10 | 18/19 | All |
| Spring | 3/10 | 11/19 | Kitefall Bend, Ribbon Viaduct, Picket Pass |
| Loop | 2/10 | 3/19 | Corkscrew Quay, Switchyard Spiral |
| Spinner ticks and goals | 2/10 | 8/19 | Kitefall Bend, Parallax Pier |
| Switch Bank including drop banks | 2/10 | 7/19 | Latchkey Rise, Picket Pass |
| Scoring floor or wall switches | 1/10 | 7/19 | Latchkey Rise |
| Four distinct scoring switches | 0/10 | 5/19 | None |
| Drop Target Bank | 1/10 | 2/19 | Picket Pass |
| Lanes and Lane Sets | 1/10 | 1/19 | Windmill Weave |
| Elevated rail | 1/10 | 4/19 | Ribbon Viaduct |
| Score Chute | 1/10 | 2/19 | Bell Tower Drop |
| Bonus Rack | 0/10 | 6/19 | None |

For the first-hand audit, use run seeds 0 through 999, an empty roster, the full rotation, all themes, Speed, three Rings per Link and scored Endless. Generate the opening two Zones with Act rotation enabled. Compare the three cards after Act 1 with the features on Act 2 and on Acts 2–4. A match means the table has the feature, even if the player misses it. The 13 specialists counted were Magician Chao, Froggy, Omochao, Orbot, Yellow Wisp, Pink Wisp, Blue Wisp, Orange Wisp, Pecky, Koco, Tornado, Egg Golem and Egg Carrier.

| Challenge opening hand | Hands out of 1,000 |
| --- | ---: |
| No specialist waiting for its feature | 353 |
| One waiting | 480 |
| Two waiting | 158 |
| All three waiting | 9 |

Repeat the draw in Practice. Chip appeared 100 times and RC Fighter Jet 92 times, including seven hands with both. Cubot, Cheese and Picky were correctly filtered out of the rotation in both modes. Keep the current filters until the replacement triggers work. Lock-On Cartridge and Dreamcast need a compatible owned rate, so an empty roster cannot draw them.

### Score and movement checks

Use Godot 4.7.2 with baked single-Act tests at 120 Hz, seed 18, Sonic, Team Sonic, Challenge stock of three Balls and a 3,500-point target. The [target curve](../scripts/prototype/run_plan.gd) starts at 1,000 and adds 500 per Act. Setting all tests to the Act 6 target makes tables easier to compare. The goal can open without ending a run until the Ball crosses it.

- **20 baseline attempts.** Two input patterns per rotation table. Stop at exit, stock depletion, 3,600 free-play ticks or 6,000 total ticks. Use a full launch except Latchkey Rise at 88%, Ribbon Viaduct at 82% and Bell Tower Drop at 76%. Hold a flipper for eight ticks out of 144. Use left except right on Corkscrew Quay and Moonpool Orbit. The first pattern avoids Specials. The second swaps sides and tries a charged Special every 30 free-play ticks. Neither uses steering.
- **30 movement attempts.** Repeat the first pattern once per table with each of Yacker I, Sonic Omochao I and Tails Omochao I alone. Compare each to that table’s first baseline. All 50 scores reconciled with their award records. The headless renderer reported resource and cleanup errors. These checks cover gameplay data only.
- **Scoring comparison.** The baseline generated 608 positive awards worth 59,485 normal points plus 3,028 Team points. Apply each fixed rate separately to the same awards using [Scorecraft](../scripts/scorecraft.gd) rounding, the recorded source type and [Buddy rules](../scripts/prototype/buddies.gd). Treat the estimates as gross points on those events. A real pick can change survival, exit timing, later inputs and future choices. No result here estimates a player win rate.

| Normal award category | Points | Share | Death Egg net if selected |
| --- | ---: | ---: | ---: |
| Bumpers | 23,600 | 39.7% | +4,507 |
| Gimmicks | 16,980 | 28.5% | +1,580 |
| Enemies | 11,000 | 18.5% | −1,163 |
| Physical Rings | 7,905 | 13.3% | −2,451 |

A category share of 10 / (35 + 10), about 22.2%, breaks even for Death Egg before per-award rounding. The [run controller](../scripts/prototype/zone_run.gd) applies Buddy bonuses to normal awards independently from Team points. Virtual Rings only increment the [Ring counter](../scripts/game.gd). Special grants use [character and Team charge rules](../scripts/character_specials.gd) and stop at meter capacity.

### Playtest order

1. **Check eligibility and timing.** Compare first hands on the same seeds. Keep a useful choice at full capacity where possible. Test a one-table specialist immediately after its only matching table and again before it. Test charge at 0, 95 and 100 with one and multiple Buddies.
2. **Measure actual choices.** Track offers, picks, removals, Acts equipped, qualifying events, retained charge, extra score and Balls saved. Split by mode, Act range and runner type. Compare early and late drafts before changing fixed payouts across the board.
3. **Test stacks before raising multiple rates together.** On a 520-point drop bank, Magician Chao, Egg Golem and Blue Wisp at the proposed first levels would add 546 points together. Check repeated clears, maximum levels, Lock-On Cartridge and Dreamcast. If completion stacking overwhelms the table, keep the strongest specialist premium on the first completion only.
4. **Play movement and survival by hand.** Compare level one and two on the same ramps, returns and drains. Try deliberate steering and Special use with Speed, Fly and Power. The scripted sample used one runner and produced only two actual Specials. It cannot settle feel, Special frequency or the value of surviving another Ball.
