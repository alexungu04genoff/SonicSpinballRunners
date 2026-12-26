# Felix Protocol draft policies

These six simplified policies choose cards independently of the physical controller. Their weights express preferences only. The game calculates all rewards. Felix models a rarity-first decision, with no claim that he reconstructs a particular human draft or build.

## What a player can see

`draft.gd` runs only after a real `ZoneRun` draft opens. It reads the offered cards, equipped Buddies, displayed usage, Ring Bank, reroll availability and price. The policy recognizes mechanics from the visible effects of each Buddy and uses the same `offer_timing` label shown on the card. Only the exact label “Next Act” earns the readiness bonus. An indication of compatibility does not guarantee activation. The policy never reads the course, future hands, hidden draws, trajectories or later results.

The only actions are `ZoneRun.reroll_buddies`, `remove_buddy` and `choose_buddy`. The latter also handles the legal empty choice. The game owns eligibility, upgrade levels, slot grants, temporary effects, exclusivity, consumption and prices. Rejected decisions return an error to the worker. Draft actions run synchronously in the paused game, so these experiments measure gameplay time and decision counts without estimating human deliberation time.

## Ranking and spending

For each visible hand, consider the immediate options and potential replacements. Choose the highest rank unless the policy rerolls or legally keeps the existing team. Deterministic ties favor the first card shown. Rerolls require both availability and a sufficient Ring Bank. No policy borrows Rings. Reroll limits reset after each draft.

| Policy ID | Card preferences | Paid rerolls |
| --- | --- | --- |
| `felix` | Common 0, Rare 1, Epic 2, Legendary 3. Rarity alone decides. | Never |
| `strategist` | Shared weights below. Add 3 for steady scoring or protection, once even if both apply. Add 6 for the first compatible partner already held. | Once if best rank is below 8 |
| `survivor` | Shared weights. Add 12 for protection, otherwise 5 for steady scoring. Ball and category risks incur the larger penalty below. | Once if best rank is below 7 |
| `combo` | Shared weights. Add 9 for momentum, otherwise 6 for charge. | Once if best rank is below 7 |
| `gambler` | Rarity rank × 10. Add 12 for a Ball cost, category bet, Dreamcast or Lock-On. Add 3 for an upgrade. | Up to three while best rank is below 20 |
| `random` | Uniform card draw, including keep when legal. Random eligible replacement and random selector option. | One 25% chance on the initial hand |

The shared weights for Strategist, Survivor and Combo start at 2. Add 2 for “Next Act”, 3 for an upgrade, and 5 plus the number of slots granted for expansion. Subtract 3 for a reduction in starting Balls or a category bet. Survivor subtracts 12 instead. The random stream is private to the policy, seeded from the Godot string hash of `felix-policy:` followed by the decimal run seed. It never advances the game's draw sequence. Random candidate and replacement draws precede the reroll decision, so discarded hands can advance the policy stream.

* **Steady scoring** includes an all-score percentage or a recurring physical Ring cadence reward.
* **Protection** includes rescues, refunds, extra Balls, reduced gravity or a lower fall speed limit.
* **Momentum** includes combo extension, tier rewards, first ×4 enemy, every fourth builder, rail-to-builder rewards and rolling speed or acceleration. Charge includes link, tier, spring, enemy, recurring Ring charge or a Special refund.
* **Partners** include a fixed rate with Dreamcast, a new Lock-On with its selected source, charge with a Special-triggered scoring effect, magnet reach with a Ring-dependent reward, or longer combo time with a tier reward. A copy snapshots a rate. Upgrading its source later does not increase the snapshot. Pairing is evaluated against the current roster before removal. A policy can break a pairing by replacing a partner. This is a local decision rule with no search over future drafts.

## Full teams and selectors

Only persistent occupants are removal candidates. Deterministic policies remove the lowest-ranked eligible occupant, breaking ties in inventory order. Retention uses the same weights for the existing level, without a timing bonus. Strategist, Survivor, Combo and Gambler reduce spent rescue, Jade Wisp and Hero Chao retention to −100. Felix ignores usage. Random ignores rank. A pending Lock-On source or Dreamcast example source is protected during that replacement.

When every card needs a slot, keeping the team is legal. Deterministic policies keep it unless a replacement strictly outranks its proposed outgoing occupant. The keep rank is −1 for reroll decisions. If any card is immediately usable, the game disallows keeping the team. In that case the policies may take an upgrade, a slot-free reward or a replacement, even if a trade loses value. Selectors use the first option presented by the game except for Random. Each removal refreshes the available cards and selectors before committing. Temporary rewards and expansions can remain in the game's acquired-level dictionary without occupying persistent slots.

## Evidence

Each decision copies the production history entry after the game accepts it. This includes the preceding Act, deposit, each hand's price and balance, offers, removed levels, final outcome and optional pick with selection. The lab records each hand's reason, next price, reroll availability before the affordability check, visible timing, options and preference rank. It snapshots the acquired levels, occupied slots, capacity and bank before drafting and after starting the next Act. The initial balance already includes the cleared Act's deposit. A hand's price bought that hand. Its cost field quotes the next reroll. Compare hand ranks only within a policy. Examine actual gameplay counters to verify any claimed benefit.
