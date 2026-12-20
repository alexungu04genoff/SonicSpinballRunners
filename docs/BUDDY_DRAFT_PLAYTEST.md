# Buddy draft playtest on the 30-board rotation

## What players can use now

Check the timing line on a draft card before spending Rings. It uses the first scheduled table with the right mechanic. Changing the Lock-On Cartridge source or Death Egg category updates the line immediately. The next-Act check still protects both free and paid hands. **Run details** summarizes each decision and [the local JSON](PROTOTYPE_TELEMETRY.md#buddy-drafts) preserves the cards left behind.

Mini Mother Wisp, Orange Wisp and Tornado 2 now save excess charge from their once-per-Act rewards. Sage with Team Eggman receives 44.4 from the three triggers, including 7.4 from the Team. The [runtime test](../tests/character_team_runtime_regression.gd) checks these meter states.

| Starting charge | Retained immediately | Saved for after the next Special |
|---:|---:|---:|
| 0 | 44.4 | 0 |
| 87 | 13 | 31.4 |
| 95 | 5 | 39.4 |
| 100 | 0 | 44.4 |

Drains and failed activations preserve the saved amount. A successful activation pays Shahra's flat refund first, then releases the saved amounts once in trigger order, subject to meter capacity. Scaling applies only when earned. Removal discards that Buddy's pending charge. Act changes clear all pending charge. Repeated RC Spaceship triggers cannot accumulate a reserve.

## Board sample

One scripted attempt per numbered board used Godot 4.7.2, Green Hill, Sonic, Challenge, seed 18, a 3,500-point target, no Buddies and no Special activations. Each launch used full power. The script held the left flipper for eight out of every 144 free physics ticks at 120 Hz. Each attempt ended on clear, loss, 3,600 free ticks or 6,000 total ticks, whichever came first.

Nine attempts cleared, eight ran out of Balls and thirteen hit the time limit. Together they reached 308 distinct physical Ring locations and generated 770 accepted awards worth 85,200 points before Team or Buddy bonuses. The samples include incomplete attempts so that an unusually successful route has less influence on the comparison.

The [seeded draft simulation](ADVENTURE_BUDDIES_AND_BUZZ.md#run-simulation) treats each board's pickup count as income on a hypothetical clear. Only 40 of 1,000 six-Act courses could fund a 20-Ring reroll after Act 1. Saving through Act 2 brought that to 556. Frequent spending bought an average of 2.11 rerolls in six Acts and 5.16 in twelve. Keep the current prices while collecting more player reports. A single scripted route gives limited evidence about how often people reach a draft with Rings to spare.

## Five reward experiments

These are comparisons against the [original proposals](BUDDY_BALANCE_REVIEW.md). Live rewards remain unchanged. The [experiment](../tests/buddy_reward_experiment.gd) replays the points and counts through the game's rounding and stacking rules. Each pair below gives **extra points** at levels 1 and 2, summed over the matching events.

| Buddy | Events counted | Live | Proposal | Recommendation |
|---|---|---:|---:|---|
| Dark Chaos Chao | 698 awards on the first two Balls | 5,976 / 11,954 | 8,457 / 16,941 | Test doubling the rate on the last Ball in Challenge. Doom's Eye earned 7,687 / 15,046 on the same awards. |
| Orbot | 112 spinner half-turns | 657 / 1,250 | 560 / 1,120 | Keep percentage scaling with a minimum of 5 / 10 points. This earned 753 / 1,490. |
| Pecky | 22 Spinner Goals | 1,606 / 3,212 | 3,212 / 6,424 | Try the 40% / 80% rate on the first goal per Act. Board 29 alone paid nine goals. |
| Egg Golem | Six completed Switch Banks | 761 / 1,521 | 1,064 / 2,129 | Test 35% / 70% independently. Boards 4 and 20 paid five of the six completions. |
| Blue Wisp | One completed Drop Target Bank | 128 / 255 | 230 / 459 | Collect more completions before adopting 45% / 90%. The only sample was Board 18. |

**Ball cost.** Both competing choices remove one Ball. The comparison treats the first recorded Ball as the opening Ball and the second as the last, omitting all third-Ball awards. The last Ball supplied 31,075 of 75,230 normal points. Before rounding, the doubled rate catches Doom's Eye when one quarter of normal points come on the last Ball. This replay holds contacts fixed, so it cannot estimate changes in survival.

**Spinners.** Five boards supported spinners. Half-turns paid 10, 20, 30 or 40 normal points. The flat proposal would sacrifice the advantage of high multipliers on 45 of 112 ticks. Doubling only the first goal on each of the five boards would pay Pecky 1,971 / 3,942. Together with Orbot's minimum, that would give 2,724 / 5,432 across the sample, compared with 2,263 / 4,462 live.

**Five-slot stack.** Equip Magician Chao, Egg Golem, Blue Wisp, Lock-On Cartridge copying Blue Wisp, and Dreamcast. At 510 normal points, the live drop bank paid 605 / 1,212 extra. Raising both specialists at once paid 899 / 1,798 extra. An ordinary bank of the same value paid 318 / 638 live and 382 / 765 proposed. Both Blue Wisp and its copy correctly stayed out of the ordinary award. Check repeated completions before shipping both increases together.

## Proposed Buddy rework for Boards 1–30

Use the [52-Buddy decision audit](BUDDY_DECISIONS.md) to review the choice each change should create, the five-Buddy scoring example and the checks for long runs.

These are ideas for playtesting. The live effects and draft rules above still apply. The counts below use only authored Acts with “Board” in the filename. All 30 have both flipper sides, 4–8 bumpers, 16–24 physical Rings including rail Rings, and 2–3 enemies. All support Ring Links and reaching ×4 according to the draft scanner. The counts measure available mechanics. They do not measure how often a player can trigger a reward.

Keep the existing Buddy IDs, portraits, rarity, level limits and Compendium discoveries. A pair of values gives level one and level two. Flat points pay once without creating extra pickups, hits or charge. Only a successful flipper shot counts. A button press alone cannot arm a reward.

### Shared picks

| Buddy | Boards supporting the current effect | Proposed effect |
|---|---:|---|
| Froggy | 5 | Cast with a flipper shot. Reel in the next Ring for +40 / 80 points. Up to three catches per Act. Big goes fishing in every Act. Playing as Big? Look for Froggy! |
| Cheese | 0 | A bumper primes the next Ring for +30 / 60 points. Pair with Chocola for the reverse sequence. |
| Cubot | 0 | Every fourth combo-building hit in an Act pays 80 points. Count Ring Links and fresh hits at the cap. |
| Picky | 0 | Every eight distinct physical Rings across Acts add 2% to all scoring while equipped, up to 6%. Use the same location identity as Ring Bank deposits. |
| Pink Wisp | 5 | The first flipper shot during each active combo extends its timer by one second. |
| Orange Wisp | 5 | The first shot from the outer third of a flipper per Act grants 12 charge. Keep the existing overflow behavior. |
| Koco | 5 | Every five Rings in one combo pay 60 / 120 points. A broken chain resets the count. |
| Omochao | 5 | Each Act, the first Ring, bumper hit and enemy defeat pay 25 / 50 points apiece. |
| Orbot | 5 | Consecutive shots from opposite sides prime the next bumper for 60 / 120 points. Start another pair after collecting it. |
| Pecky | 5 | Defeat two enemies in one Act for 100 / 200 points, once per Act. Special attacks count. |
| Egg Golem | 10 | Bumper awards paid at ×3 or ×4 earn 20% / 40% more. A repeat paying ×1 cannot trigger it. |
| Egg Carrier | 5 | Load up to five Rings. A successful Special pays 20 / 40 points per loaded Ring and clears the hold. Keep the actual Rings. |

Froggy remains available to every Type. Keep the existing fishing spot and the visitor swap for Big. Froggy, Cheese and Orbot can each hold one pending bonus. Clear pending rewards at an Act change or removal. Keep per-Act limits across Ball retries.

### One exclusive pick per Type

Each of these currently matches five boards. Filter on the runner’s Type before rolling the opening hand or a reroll. Every Type gets one Common exclusive. The offers still depend on the draw. Players can collect all three across different runs.

| Type | Buddy | Proposed effect |
|---|---|---|
| Speed | Yellow Wisp | Target Boost pays 40 / 80 points times the multiplier immediately before impact. A bumper still ends the combo. |
| Flight | Tornado | Pause combo decay during Flight. Hits can still build the combo. Resume the timer when Flight ends. |
| Power | Blue Wisp | Table Smash pays 40 / 80 points per target for its first three targets, including Rings, bumpers and enemies. |

**Optional sixteenth card.** Magician Chao currently matches 18 boards. Keep its existing completion bonuses and add 30 / 60 points per Ring Link to give it a use on the other 12.

For the first balance test, compare repeatable score bonuses with Chao over the same runs, check the Cheese and Chocola interaction, and compare the three Type rewards at equal meter spend. Check the effect of replacing fixed rates on Dreamcast and Lock-On Cartridge choices. Avoid allowing either to copy a conditional reward as an unconditional rate.

## Reproduce the comparisons

Run from the project root after importing resources.

```powershell
godot --headless --path . --script res://tests/buddy_rarity_regression.gd -- --simulate
godot --headless --path . --script res://tests/buddy_reward_experiment.gd
godot --headless --path . --script res://tests/character_team_runtime_regression.gd -- --no-bakes
godot --headless --path . --script res://tests/prototype_run_regression.gd -- --seed=314 --no-bakes
```

The first two commands use recorded pickup counts and award histograms. The third uses live character and meter logic in source-built Acts. The fourth checks five drafts across six Acts, archive contents, replay and restart. In the editor build, `--no-bakes` selects the source builder and the menu validates authored data without requiring cached geometry. Normal play still verifies the selected bakes.
