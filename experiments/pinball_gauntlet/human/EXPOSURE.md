# What happened at high combo?

The [Act observer](exposure.gd) listens to the existing Scorecraft and flipper signals and samples the actual Ball before each controller update. It has no controller reference. The controller receives none of these measurements. Per Act, the observer retains four small sets of counters, a list of Ball losses and a summary of available Ball protection. It disconnects at the end of the Act.

## Time at risk

Each Act has four `exposure` entries in order from ×1 to ×4. Accumulate counts and denominators before dividing across Acts. A zero denominator means no estimate.

| Quantity | Definition and denominator |
| --- | --- |
| `ticks` | Eligible samples at 120 Hz, identical to the Felix tier clock. Excludes blocked input, serves, frozen motion, ramps and Loops. |
| `speed_sum` | Sum of observed Ball speed magnitudes in px/s over those ticks. Divide by ticks for the time-weighted mean. |
| `steered` | Eligible ticks showing a nonzero steering impulse. Divide by ticks. This measures actual steering activity. Dependence requires a separate control comparison. |
| `shots` | All assisted `shot_fired` receipts at the tier visible when fired, including contacts outside a descending approach. |
| `points` | All accepted score receipts, including fixed awards and Buddy effects, assigned to the visible combo at the award. A builder can raise the tier before paying. This can differ from the award's numerical multiplier. |
| `drops` | Tier decay and natural combo expiration. A ×1 combo can expire even though the display stays at ×1. Drain, retry, end-of-Act and Homing finish resets are excluded. |
| `cashouts` | Scorecraft's Homing finish resets. |
| `drains`, `retries` | Ball losses, separated by the game's accepted-retry counter, attributed to the last eligible sample before the reset. A refunded loss still counts. |

Multiply an event count by 7,200 and divide by eligible ticks for a rate per minute of free motion. Score and contact receipts can occur between samples or outside free motion. In particular, a traversal can earn points while the free clock is stopped. Treat score per eligible second as **yield per unit of free play**. The Felix Act clock remains the better measure of elapsed gameplay duration.

## Encounter denominators

The observer uses an approximate contact region derived from each enabled paddle's geometry. It samples five angles spaced evenly from rest to full stroke. A descending Ball enters an encounter when its center is above the resting face and within the contact radius of any sampled segment. The radius combines paddle and Ball radii with the game's size-scaled allowance. The test uses neither the commanded button nor the current swing angle.

* **opps** counts encounters, once per approach across all overlapping paddles. The entire encounter belongs to the entry tier. Close repeated strokes on a trapped Ball can belong to one encounter.
* **hits** counts encounters with at least one actual assisted shot. Multiple shots still count once. Compare hits / opps. A missing assist can reflect a passive return, a held paddle, a poor angle or a deliberate decision to steer away. It does not by itself prove a timing error.
* **escaped** counts encounters followed by a Goal or a return more than two Ball radii above entry height after at least three consecutive ticks outside the region. This is a local recovery measure. Steering, passive collisions and Specials can all contribute.
* **lost** counts encounters interrupted by a physical drain before the above return or any censoring event. A Ball can miss the paddles entirely. Those drains remain in the physical drain count.
* **open** counts encounters without a resolved local outcome. A transfer, blocked input, frozen motion, traversal, serve, manual retry, one full second outside the region without a high return, or a safety cutoff can close the observation.

The three outcomes partition all encounters. A hit can precede any outcome. Keep open encounters visible. A late shot, a shot on a rising Ball or contact between samples can contribute to shots without creating an encounter. This geometric proxy does not guarantee a legal strike from every observed position.

## Rescue opportunities

`losses` records each accepted Ball expenditure at the next observation or Act close. It includes the Act-relative tick, preceding tier, manual retry flag, last-Ball status before spending, Goal state, Jade Wisp refund flag and rescuing Buddy ID if any.

`safety` contains equipped refund and rescue Buddies. `ready` means unspent at entry. `opps` counts eligible events while still available and `used` counts actual changes in production counters. Jade Wisp can refund a pre-target loss. A rescue such as Chip only has an opportunity on a last-Ball loss after the refund check. The game applies this order on accepted retries as well as physical drains. A spent card can remain in inventory across many later Acts.

For comparison, inspect available Acts, eligible events, actual saves, and whether that Act subsequently cleared. These are separate questions. Neither observed retention nor higher win rates among equipped survivors establishes a causal effect. Dark Chaos Chao's one-Ball cost, score bonus, Tails Omochao's gravity and fall-limit effects, other Buddies, Type, slot and route can all change the available opportunities.

## Comparison limits

Start with matched jobs sharing the route, seed, character, controller and draft policy. Compare the same target with scaling off, +5% and +10% where available. Check both raw denominators and rates. Faster play can shorten exposure at a tier or alter the number of approaches. Reaching ×4 already selects for productive sequences. Drafters see different opportunities as trajectories diverge. Repeated samples within one run share the same history. A high-tier rate difference warrants a targeted comparison before attributing the outcome to the tier.
