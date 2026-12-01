# Buddy draft and inventory foundation

Prototype keeps the eleven existing Sonic Runners Adventure Buddies, their local portraits, and their established effects. The [Rumble Party catalog](BUDDY_CATALOG.md) remains research for a later deck migration.

## Player flow

After each nonfinal Act clear, the run pauses and displays up to three distinct offers in the existing blue draft panel. Cards show their provisional rarity, next level, effect, and whether they are new, upgrades, or one-shot rewards. **Your Buddies** shows slots 1–5 in order, including empty slots, with move controls and a separate list of acquired consumables. It is also available in the pause menu.

Selecting a card previews the resulting build. A full build asks which equipped Buddy to replace. The replacement occupies that slot. **Confirm** applies the pick and starts the protected transfer. **Back to offers** restores the selected card without changing the build. **Skip draft** continues without a reward. Arrow keys or the D-pad move focus, and Enter or controller A activates the focused control. The cards reflow by available width and the scroll follows focus.

New persistent Buddies fill the first empty slot. Duplicates upgrade in their existing slot up to the card's cap. Moving a Buddy swaps it with the neighboring slot, including an empty one. The normal UI removes an equipped Buddy through replacement. Internal `remove(id)` can clear a slot and publishes the same build change as replacement.

## Authority and lifetimes

| State | Owner and behavior |
| --- | --- |
| Persistent inventory | `buddies.gd` owns the five ordered slots. `inventory()` returns a snapshot. The legacy `levels` map is a derived receipt view. |
| Pending draft | The first draw freezes the offer identities. Inspecting, moving, backing out, and re-opening the inventory keep those identities. Confirming or skipping closes one draft and advances the index once. |
| One-shot rewards | RC Tornado claims a run-local acquisition and queues one extra Ball for the next Act, outside the slots. Starting that Act consumes the queue. It cannot be acquired again during the same run. |
| Active effects | Live scoring and the single Buddy physics modifier are rebuilt from equipped slots whenever the build changes. Removing the last physics effect clears that modifier key. Starting-Ball effects resolve on Act entry. |
| Per-Act and run-local state | Act counters and contributions reset on activation. Cadence progress and spent rescues belong to the run and stay keyed to each Buddy across moves, retries, replacement, and reacquisition. Effects cannot fire while unequipped. A fresh run builds independent state. |
| Historical score | Removing a Buddy preserves its earned points. Telemetry v6 adds `buddy_state.slots`, `consumables`, and `draft_index`, plus `buddy_score_contributions` at run level. The existing `buddies` field still describes equipped and acquired rewards. |

Team and Buddy bonuses remain independently rounded from the normal award. Buddy Ring callbacks still consume accepted physical pickups and enemy events. Their virtual Rings cannot trigger scoring or charge again.

## Draft policy

The Prototype session exposes `buddy_rarity_weights`. Each eligible card's probability weight is its tier weight multiplied by its optional catalog `draft_weight`. Entries can opt out with `draft_enabled: false`. Missing, nonpositive, or nonfinite weights exclude a card from the draw. Maxed owned Buddies and previously claimed consumables are ineligible. A full inventory still admits new persistent candidates with an explicit replacement target. When the pool contains fewer than three eligible cards, it displays the remaining cards.

All tier weights initially equal 1 and the provisional labels on the Adventure deck do not change its effects. Draws use a local RNG seeded by run seed and draft index, drawing without replacement from stable sorted IDs. The same seed, build and weight configuration reproduce the draw. Course and atmosphere RNG are independent. Changing eligibility or weights affects later drafts.

## Follow-up design

The next deck can build on ordered slot snapshots, pick previews, accepted score events, and separate Act and run state. Conditional eligibility, scaling laws, adjacent copying, amplification, cosmetics, and final rarity odds each still need design and balance review. The foundation contains no effects or artwork from the research shortlist.

## Verification commands

- `godot --headless --path . --script res://tests/buddy_scoring_regression.gd`
- `godot --headless --path . --script res://tests/character_team_runtime_regression.gd -- --no-bakes`
- Launch `res://tests/buddy_draft_ui_regression.gd` with a real renderer, the non-primary display selected at launch, and `-- --no-bakes`. It drives a normal Prototype draft and transfer from isolated copies of an existing Act. Screenshots are written under `test-results/buddy-inventory/`.

Godot 4.7.2 verification passed 94 Buddy checks, 273 Type/Team checks, 57 Prototype Team lifecycle checks, 45 telemetry checks, 29 Scorecraft checks, and 44 economy checks. The rendered Forward+ regression passed 34 checks at 1280×900 and 640×480 on the secondary display. It injects D-pad and A button events through the viewport and uses Enter for Skip. Both screenshots were inspected. The legacy six-Act and variable-length disk-backed suites were parse-checked; their full scenarios require a current bake library.
