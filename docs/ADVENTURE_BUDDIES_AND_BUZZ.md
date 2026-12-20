# Adventure Buddies, ring pacing and Buzz Bomber

## Buddy Compendium

Open **Buddies** in Run Setup or **Buddy Compendium** from Pause or Results. Select a portrait with the pointer or move focus with the keyboard or controller. The filters show progress by gameplay rarity. An undiscovered slot shows a silhouette and explains draft eligibility. A collected entry shows the name, effects and highest level reached. The screen opens on the latest discovery or upgrade.

**NEW** on a draft card means the player can discover that Buddy by picking it. Only a successful pick counts. Seeing a card, rerolling or keeping the current roster leaves the collection alone. One-shots and slot unlocks count once, like any other Buddy. Upgrades and repeat picks never increase the number collected.

Offers stay random. The course check decides which effects can work on the remaining Acts, or anywhere in the selected Endless pool. The draft then uses the existing rarity weights, roster rules and next-Act checks. For example, an Act with physical Rings makes Ring specialists eligible. Collecting Rings cannot guarantee a particular Buddy. The full 39-board Endless Challenge pool supports all 52 entries with a Speed or Power runner. The 30-board rotation lacks the requirements for Cubot, Cheese and Picky. GateDash in the full pool supports all three in Endless.

Local play saves the highest picked level by catalog ID in `user://buddy_compendium.json`. Both player menus share that file. A successful update keeps the preceding version as `.bak`. The Compendium starts fresh and never reads old telemetry. Unknown IDs remain in the file but do not count toward current completion. The viewer and single-Act tests cannot earn discoveries.

## Expanded roster

As of 2026-12-19, Prototype and scored Endless use **52 distinct Buddies**. The [Sonic Rumble Party proposal](https://github.com/alexungu04genoff/SonicSpinballRunners/blob/main/docs/BUDDY_CATALOG.md) covers 36 of them. Chip, Dark Chao and Yacker keep their Adventure entries. Dark Chao retains its original 25% and 50% rates. The [live catalog](../scripts/prototype/buddy_catalog.gd) defines every effect and level.

The [Buddy effect review](BUDDY_BALANCE_REVIEW.md) covers the earlier 44-Buddy roster. The eight additions below use the same event, scoring and draft systems.

- The draft and pause screens show five slots initially and up to eight with both unlocks. Pause is read-only. Only **Choose a Buddy** offers a minus button to free a slot. Ongoing effects stop immediately. Points, awarded Balls, run counters and spent rescues stay recorded. A later acquisition starts at level one. **Details** shows effects, contributions and spent one-shots.
- Each nonfinal Act offers up to three seeded choices. A full roster always sees an eligible upgrade if one exists, even after a reroll. The draft keeps room for a possible replacement. Upgrades, one-shots and capacity unlocks fit without removal. If every choice needs space, the player may keep the full roster and continue. Removing a Buddy rechecks the same cards and drops any choice that loses its last valid target. A removed upgrade becomes a level-one offer.
- Chao excludes Hero Chaos Chao and vice versa. The same applies to Doom's Eye and Dark Chaos Chao. Shahra and RC Fighter Jet have separate effects and can coexist.
- The [course check](../scripts/prototype/buddy_course.gd) examines the unplayed tables, or the selected pool in scored Endless. Caliburn needs Speed or Power. Cubot needs four different scoring switches on one table. Cheese needs a Bonus Rack and Picky needs three rack clears. Those last three Buddies are available in the larger Prototype pool. The current 30-board rotation lacks their targets.
- Lock-On Cartridge snapshots a fixed score rate at its current level. A later upgrade or removal of the source leaves that copy unchanged. Rates with a starting Ball cost, including Doom’s Eye and Dark Chaos Chao, cannot be copied. Dreamcast increases equipped fixed rates by 25% before rounding, including paid rates while equipped. It cannot amplify a copy. Death Egg adds 35% to the chosen category and deducts 10% from the other three. Each effect appears separately in the same score award. Team bonuses still use the normal award.
- Jade Wisp refunds one pre-target loss before Chip checks for a final Ball. That loss still breaks a clean Act for Hero Chao. Each accepted rail finish can arm Tornado until the next builder, drain or Act boundary, with one payout per Act. Pink Wisp adds a second to one active combo after a successful rail finish. Normal refresh and decay rules resume afterward.
- Mini Mother Wisp, Orange Wisp and Tornado 2 grant charge on the first Ring Link, first Spring and first advance to ×4 respectively. The meter accepts what fits and saves any excess until the next successful Special in this Act. The roster displays both retained and saved charge. The [playtest notes](BUDDY_DRAFT_PLAYTEST.md) cover stacking, expiry and Team bonuses.

### Eight new Buddies

| Buddy | Gameplay tier | Effect |
|---|---|---|
| Chocola | Common | A physical Ring primes the next Bumper for 30 extra points, or 60 at level two. Repeated pickups hold one bonus. |
| Red Wisp | Common | Each defeated enemy grants 6 or 12 base Special charge. Team bonuses apply up to the meter cap. |
| Cyan Wisp | Common | A Ring Link adds one second to the refreshed combo window. The next normal refresh uses its usual duration. |
| Pixel Chao | Common | The first scoring builder at each of ×2, ×3 and ×4 pays 40, 60 and 80 points respectively each Act. |
| Magic Lamp | Rare | One wish opens one extra Buddy slot for this run. |
| Game Gear | Rare | Each successful Special powers three physical Ring pickups this Act. Each powered pickup pays 50 extra points. Another Special adds three more pickups. |
| Light Chaos Chao | Epic | Collect a physical Ring, hit a Bumper and defeat an enemy in any order for 200 points. The final hit receives the bonus and starts a fresh set. |
| Merlina | Legendary | Her summoning spell opens two extra Buddy slots for this run. |

The two slot rewards take one draft pick each and occupy no slot. They stack, stay for the run and cannot be removed or upgraded. After taking an unlock, the number of later picks must exceed the number of empty slots for at least one new slot to matter. This keeps both unlocks out of an ordinary six-Act run with only five picks. Longer courses and scored Endless can use them. The timing hint reads **Future drafts**.

The Storybook pair draws on Sonic using the [lamp to bring Shahra back](https://en.wikipedia.org/wiki/Sonic_and_the_Secret_Rings) and [Merlina summoning Sonic](https://sonic.sega.jp/SonicChannel/gametitle/SonicAndTheBlackknight.html). The slot effects are specific to Spinball Runners.

Chocola, Game Gear, Pixel Chao and Light Chaos Chao keep their Act progress across Ball losses. The next Act resets it. Unequipping a Buddy clears unspent bonuses. Virtual Rings never prime, spend or finish a pickup effect. Chocola and Light Chaos Chao need all their targets on the same board.

Froggy adds 20% or 40% to individual lane awards. While equipped, Froggy reveals a fishing cameo from the start of every Act, including Acts without lanes. Big sits by his rod unless the player is Big, in which case Froggy waits there instead. With Froggy unequipped, the same spot holds a Medium decoration from the current theme. All three are purely visual.

The fishing pose uses the existing Big runner rig. Froggy's [crouched mesh](../assets/models/froggy/fishing.glb) was posed from the supplied `froggy.zip` (`frogge.obj` and `Rig1_diff.png`). Its two blend shapes animate breathing and blinking while the feet stay on the ground.

### Next-Act draft checks

The game first deals the same seeded hand from the remaining course. For scored Endless, it uses the entire selected pool for eligibility and the actual incoming table for the immediate check. The first entry in the library can be a different table. A specialist needs a matching feature somewhere in the course. Magician Chao needs at least one scoring completion. Pink Wisp and Tornado need a rail and a combo builder on the same table.

The draft checks the upcoming Act first. If a hand lacks a useful choice, a seeded correction can swap in a matching upgrade, one-shot or replacement. At capacity, a second check protects an upgrade to an equipped Buddy without displacing the only next-Act match. It prefers a fresh upgrade and can repeat one from the last hand if necessary. At max level or without a matching mechanic on the remaining course, a Buddy has no eligible upgrade. Opening Details, changing a selector or removing a Buddy never reruns these checks.

A match means the upcoming Act can support the effect. The player still has to trigger it. Hero Chao, Hero Koco and Picky can appear as future investments. Master King Koco already helps on a Bumper table. Flicky and RC Spaceship qualify on Ring tables. Lock-On Cartridge and Dreamcast need a matching equipped rate to count. The selector and preview prefer that rate while leaving other eligible sources available.

Cards show **Next Act** or **In N Acts** for the first scheduled match. **Later in rotation** means the Endless pool supports the effect beyond the known schedule. **Builds over time** marks rewards that still need progress. Reacquiring Hero Koco or Picky takes already earned rates into account. Lock-On Cartridge and Death Egg update as the player changes the selected rate or category. **No match on course** warns when the selected bonus has no target. Reading a card never advances the planner or rolls a new hand.

Run details recap picks, removals and paid rerolls under each cleared Act. The [local run report](PROTOTYPE_TELEMETRY.md#buddy-drafts) preserves each hand, including the ones the player passed over.

Practice excludes Chip, RC Fighter Jet, Jade Wisp, Hero Chao, Orca and Doom’s Eye. Dark Chaos Chao retains its score benefit and its existing Practice exemption from the Ball cost. Shahra is available in both modes.

#### Seeded comparison before Ring Banking and effect changes

Compared with [the reviewed build](https://github.com/alexungu04genoff/SonicSpinballRunners/tree/e106474b) on the same ten tables. Each row uses seeds 0 through 999, all themes, scored Endless, Speed and three Rings per Link. For each seed, check the hand after Act 1 against Act 2. A full roster counts a replacement only if it can be taken after freeing one slot.

| Starting roster | Hands with a next-Act option before | After |
| --- | ---: | ---: |
| Challenge, empty | 952 | 1,000 |
| Practice, empty | 893 | 1,000 |
| Challenge, all five slots filled and no upgrades available | 969 | 1,000 |
| Challenge, five slots filled with only counter upgrades available | 668 | 1,000 |

Both full builds equipped RC Spaceship, Flicky, Pink Wisp, Hero Chao and Master King Koco. Each had already taken RC Fighter Jet. The first full build also maxed RC Spaceship and Flicky. These are deliberately constrained fixtures.

All 952 matching Challenge opening hands kept their original cards and order. The other 48 changed one card each. Of 1,000 new Challenge hands, 642 still contained at least one specialist waiting for its feature, compared with 647 previously. Practice hands containing Chip or RC Fighter Jet fell from 185 to zero. The [regression checks](../tests/buddy_expansion_regression.gd) also exercise a sparse table, seeded choices, copy restrictions and full rosters.

### Ring Bank and paid rerolls

Each cleared Act deposits one Ring for each distinct physical Ring location collected during that visit. The [pickup field](../scripts/ring_field.gd) supplies the same identity for contact, magnets, rails and Specials. A drain or manual retry preserves progress. Respawns can still score and advance Buddy counters. Virtual Rings never enter the bank. Challenge and Practice use the same rule. A failed or abandoned Act contributes nothing, and a new run starts at zero.

The first reroll costs 20 banked Rings, then 30, 40 and another 10 for each subsequent purchase. There is no purchase limit. Only the price resets at the next draft. A reroll leaves score, pickups, the roster and previously earned rewards alone. Each paid hand uses its own seed derived from the run, draft and purchase index. It keeps the course and upcoming Act checks. Old cards can fill a shortage or preserve the only available upgrade or next-Act match. The game rejects an unchanged set without charging. Removing a Buddy preserves the current hand and price.

For the initial pricing experiment, 100 seeds used five pickup patterns across the ten-table rotation. The patterns came from the distinct physical Ring IDs in 50 scripted attempts from the [effect review](BUDDY_BALANCE_REVIEW.md). The simulation assumed the player cleared each table with that income. Of 500 simulated paths, 51 could afford a reroll at the first draft and 432 by the second. Spending whenever possible bought 1,507 rerolls across the first five drafts and 3,608 across eleven drafts. No paid hand repeated a card from the immediately preceding hand in that sample. These figures estimate affordability conditional on clears. Survival and player preferences require playtesting.

### Five effect changes

The [score tests](../tests/buddy_expansion_regression.gd) use identical awards and pickup sequences at both levels. The [runtime checks](../tests/character_team_runtime_regression.gd) exercise real Special activations and score receipts. Run the latter with `-- --no-bakes` because its three temporary Acts are built from source.

| Buddy | Previous effect | Current result |
|---|---|---|
| Hero Chaos Chao | A 100-point play became 102 or 104 | It becomes 106 or 112 until the first lost Ball each Act, then 102 or 104. A rescue, refund or Practice retry ends the clean rate. Lock-On Cartridge and Dreamcast use only the fixed portion. |
| Master King Koco | +0% to +12% Bumper score | +10% immediately, then +5 percentage points per equipped clear until +35%. A late pick starts at +10%. Removal pauses growth. Reacquisition resumes at the earned rate. |
| Shahra | One extra Ball | First successful Special in the next Act refunds 50 charge, capped at meter capacity. Sage and Blaze each retained 50 after spending 100. A failed use keeps the wish, a drain cannot rearm it, and an unused wish expires on clear. RC Fighter Jet still grants the extra Ball. |
| Flicky | Four or eight virtual Rings per 20 physical pickups | Keeps the virtual Rings and adds 25 or 50 points to each fifth pickup receipt, totaling 100 or 200 points. Combo and Special multipliers do not multiply that flat payout. |
| RC Spaceship | Five or ten virtual Rings per 20 physical pickups | Keeps the virtual Rings and grants 4 or 8 base charge every fourth pickup, totaling 20 or 40 before modifiers and capacity. Team Eggman retains 24 from 20 base with space on the meter. |

Both Ring effects can trigger on the same pickup. The counters advance only while equipped. Twenty distinct sources together pay nine virtual Rings at level one or eighteen at level two. Either way, they bank exactly twenty on clear.

### Gameplay rarity and weighted draws

The [catalog](../scripts/prototype/buddy_catalog.gd) keeps the original Rumble Party tier in `source_rarity`. The Spinball Runners tier in `rarity` drives the draw, card label, frame, tooltip and roster. RC Fighter Jet has a blank source tier and retains its provisional Rare gameplay tier.

The 52 gameplay tiers follow the slot weights rounded to whole Buddies. The original 12 / 13 / 19 / 8 mix becomes 26 / 16 / 8 / 2. Common picks cover core play and individual table features. Rares include extra Balls, handling changes and Special combinations. Epics include copying and score tradeoffs. The two Legendaries build Bumper score over time or open two extra slots. The tier changes preserve every effect and upgrade.

- **Common (26)** — Blue Wisp, Chao, Cheese, Chocola, Clucky, Cubot, Cyan Wisp, Egg Carrier, Egg Golem, Flicky, Froggy, Koco, Mini Mother Wisp, Omochao, Orange Wisp, Orbot, Orca, Pecky, Pink Wisp, Pixel Chao, Red Wisp, Ricky, Tornado, Tornado 2, Yacker, Yellow Wisp.
- **Rare (16)** — Caliburn, Dark Chao, Game Gear, Hero Chao, Hero Koco, Jade Wisp, Knuckles Omochao, Magic Lamp, Magician Chao, Mini ARK, Picky, RC Fighter Jet, RC Spaceship, Shahra, Sonic Omochao, Tails Omochao.
- **Epic (8)** — Chip, Dark Chaos Chao, Death Egg, Doom's Eye, Dreamcast, Hero Chaos Chao, Light Chaos Chao, Lock-On Cartridge.
- **Legendary (2)** — Master King Koco, Merlina.

Each slot draws a tier from those present in its eligible pool, then a Buddy uniformly within that tier. Drawing a card removes it and its incompatible counterpart from contention. Empty tiers drop out automatically. With only Common and Epic available, the Common chance becomes 50/66. Upgrades, one-shots, replacements and any correction for the next Act use the same rule within their respective pools. When a full roster can expand, the draft reserves an immediately usable pick if available and rolls slot unlocks against the wider pool. A paid reroll uses the same weights. Neither spending nor missing a Legendary increases the weight of the next Legendary.

| Gameplay tier | Frame | Buddies | Slot weight | Initial slots | Paid slots |
|---|---|---:|---:|---:|---:|
| Common | Mint | 26 | 50% | 50.40% | 49.75% |
| Rare | Cyan | 16 | 30% | 29.96% | 30.46% |
| Epic | Violet | 8 | 16% | 15.67% | 15.66% |
| Legendary | Gold | 2 | 4% | 3.97% | 4.13% |

These are 10,000 seeded first hands and one paid reroll each, or 30,000 slots per column. Both had an empty roster and no table restrictions. A newly dealt Legendary receives a brief gold glow. Freeing a slot preserves the hand without replaying the glow.

#### Run simulation

Run `godot --headless --path . --script res://tests/buddy_rarity_regression.gd -- --simulate` to reproduce both samples. Each course type uses seeds 0 through 999 with two matched spending policies. Both use the 30 numbered boards, Speed in Challenge, three Rings per Link and the [measured pickup count per board](BUDDY_DRAFT_PLAYTEST.md#board-sample). Each simulates all clears. The six-Act course uses the finite planner and remaining tables. The twelve-Act sample uses four Zones of scored Endless. The final Act has no draft in either sample.

One player saves all Rings. The other rerolls as often as the bank allows, even if a Legendary is already visible. Both take the first unlocked card, keeping their roster when every offer needs a slot. The averages count **cards shown**, including upgrades, replacements and discarded hands. The last column counts runs with at least one Legendary offer.

| Acts | Spending | Rerolls | Common | Rare | Epic | Legendary | Saw a Legendary |
|---|---|---:|---:|---:|---:|---:|---:|
| 6 | Save | 0 | 7.56 | 4.46 | 2.45 | 0.53 | 46.3% |
| 6 | Spend | 2.11 | 10.80 | 6.40 | 3.40 | 0.74 | 58.9% |
| 12 | Save | 0 | 16.00 | 10.82 | 5.08 | 1.10 | 68.6% |
| 12 | Spend | 5.16 | 23.65 | 15.94 | 7.29 | 1.61 | 82.2% |

All 39,274 simulated course hands offered three distinct, compatible cards and an option for the next Act. Of those, 12,602 had a full roster. All 6,293 full hands with an eligible upgrade offered one. Players saw 4,171 hands after opening at least one extra slot.

On six-Act runs, only Master King Koco can appear at Legendary because Merlina's extra space cannot be used. Once Koco is taken, the remaining tiers share the weight. Across both policies, 887 of 10,000 finite drafts opened with no eligible Legendary. In scored Endless, that happened in 346 of 22,000 drafts. Before reclassifying the roster, the [same simulation](https://github.com/alexungu04genoff/SonicSpinballRunners/blob/eb84b2fa/docs/ADVENTURE_BUDDIES_AND_BUZZ.md#run-simulation) produced Legendary sightings in 46.3% and 59.0% of six-Act runs and 68.8% and 81.7% of twelve-Act samples.

### Artwork

All 52 portraits come from the supplied **Sonic Rumble Party Buddy Portraits.zip**. The [manifest](../assets/ui/buddies/rumble_party/sources.json) records each original file page, asset URL and SHA-256 checksum. The [Rumble Party table](https://sonic.fandom.com/wiki/Buddy#Sonic_Rumble_Party) provides the source rarity metadata. Godot fits each visible portrait on a light blue mat, or pale gold for a Legendary. The draft uses the shared menu theme over the paused level. The gameplay HUD returns after the player makes a choice. No artwork is fetched at runtime.

The original effect IDs stay stable for telemetry. The display names for `hero_chaos` and `dark_chaos` now include “Chao”. RC Fighter Jet (`rc_tornado`), RC Spaceship (`rc_ufo`) and Magician Chao (`wizard_chao`) keep the original Ball, Ring and completion bonuses.

Run `tests/buddy_scoring_regression.gd` for scoring and artwork, `tests/buddy_expansion_regression.gd` for effects and slot rules, and `tests/buddy_roster_regression.gd` for the draft controls.

## Original Adventure milestone

Implemented milestone, 2026-10-30. The finite run uses the eleven **Sonic Runners Adventure** Buddy identities. Effects below are adaptations for this pinball game, not claims about the mobile game's mechanics or rarity. The unrelated Ice/Spring/Magnet Chao Lab was retired during repository cleanup; these Buddies and the generic physics modifier foundation remain supported. Authoritative 2D physics, collisionless 3D presentation, Scorecraft, physical Goal Ring progression and existing standalone/Endless rules remain intact.

## Ring pacing and migration

| Pattern | First-pickup timeout | Full-clear delay | Completion bonus |
|---|---:|---:|---:|
| Ordinary (`bonus_rack = false`) | 25 s | 18 s | None |
| Bonus Rack (`bonus_rack = true`) | 12 s | 11 s | 500 by default |

These are provisional defaults, editable per pattern. Later pickups do not extend the first-pickup timer. A timeout discards partial progress without awarding completion; a successful Bonus Rack awards exactly once before its independent respawn delay. These patterns still share RingField's rack state; they are not Switch Banks.

Act format **17** migrates the legacy format-15/16 signature `respawn_delay = 1.0`, `timeout = 12.0` (or missing), `completion_bonus = 500` (or missing) to the new pattern-specific defaults. A nondefault timeout or reward is evidence of bespoke author timing: that explicit recipe is preserved. New format-17 values, including an intentional one-second delay, are preserved. Missing fields inherit current defaults. Loading never rewrites the source file; Save writes format 17 through the existing exact numeric serialization. The six generated scoring/prototype fixtures have their known defaults updated explicitly. Other authored Acts inherit/migrate on load. Geometry and Ring positions are unchanged.

Expired patterns enter a noncollectible **ready** state. Their world-space pattern bounds expand by **128 px plus Ball and Ring radii**. Both the current Ball position and its last sweep must clear that region. Rings then fade over **0.35 s**, still noncollectible. Returning during the fade cancels it. Activation happens only after a complete safe fade. This also applies to failed partial attempts. Inactive streamed owners, paused games and protected transfers cannot advance these states.

All virtual rewards use `game.award_virtual_rings(amount)`: Ring counter only. No physical claim, scoring, rack progression, Special charge, pickup signal or Buddy recursion. Lane rewards use this same path.

## Original Adventure effects before the expansion

All values are provisional gameplay tuning. Percentage contributions independently round to the nearest integer point, after the normal Scorecraft base/combo/Special/fixed-feature award. Contributions add; Buddies never multiply one another. A 300-point award with Hero Chaos Lv1, Dark Chaos Lv1 and Knuckles Omochao Lv1 becomes **300 + 6 + 24 + 75 = 405**. Zero-point events remain zero.

| Buddy | Lv1 | Lv2 |
|---|---|---|
| Hero Chaos | +2% all score | +4% all score |
| Dark Chao | +25% enemy score; +1 virtual Ring per destroyed enemy | +50%; +2 virtual Rings |
| Dark Chaos | +8% all score; −1 starting Ball per Act | +16%; still only −1 Ball |
| Knuckles Omochao | +25% Bumper score | +50% Bumper score |
| Sonic Omochao | Rolling acceleration ×1.10, rolling cap ×1.08, downward cap ×1.02 | ×1.20, ×1.16, ×1.04 respectively |
| Tails Omochao | Gravity ×0.92; downward cap ×0.94 | Gravity ×0.84; downward cap ×0.88 |
| Wizard Chao | +25% `ring_rack`, `switch_bank`, `spinner_goal`, `lane_set` completion score | +50% for those completions |
| Yacker | Ring magnet radius ×1.25 | ×1.50 |
| RC UFO | Each 4 physical Ring claims: +1 virtual Ring | +2 virtual Rings per 4 claims |
| RC Tornado | Acquisition grants +1 starting Ball for the upcoming Act only; no persistent slot | No upgrade; offered only once per run |
| Chip | Once per run, replace a final lost Ball with one emergency Ball in the same Act | No upgrade |

Dark Chaos cannot reduce starting stock below one; Practice ignores its penalty. RC Tornado adds its extra Ball after the minimum-stock rule. Chip's consumed/available status appears in the build summary and results. It does not restore enemies, score or collected Rings. Physics Buddies use a single keyed `PhysicsModifier` contribution alongside existing profile/session/ability modifiers; upgrades replace prior values. They never change Ball mass or multiply arbitrary live velocity.

RC UFO counts physical claims **since acquisition**, including a physical Ring claimed remotely by an ability. Its modulo-four progress persists across Acts, Zones, drains and upgrades for that run. Virtual Rings never enter that hook. The Buddy runtime owns run/Zone/Act counters, levels, acquisition effects, score attribution, rescue usage and draft state. Fresh runs create fresh state.

## Buzz Bomber

`scripts/enemies/enemy_runtime.gd` is the reusable sensor/destruction runtime. Each enemy has a stable ID, type, alive state, score, contact shape, patrol state and owning Act. `enemy_destroyed(enemy_type, object_id, base_points, source)` is consumed by the game/Scorecraft and generic Buddy hooks. Destruction marks the enemy dead before dispatch, preventing reentrant or repeated rewards.

Buzz Bomber uses a horizontal capsule sensor: **6 px half-segment plus 6 px radius** (24 × 12 px overall), scaled by its authored size. Relative swept motion includes both Ball travel and enemy patrol. Contact classification uses the entry normal, previous/current positions and incoming velocity:

- Descending top contact: preserve X; set Y to `-clamp(incoming_y × 0.85, 420, 850)` px/s.
- Rising bottom contact: preserve X; keep **80%** of upward Y speed.
- Side/grazing contact: preserve velocity, without a bumper impulse.

These are named constants in the enemy runtime and are provisional. A redirect stops at the first contact along the sweep, so targets beyond the bounce cannot be destroyed by discarded travel. See the [classic mechanical reference](https://github.com/sonicretro/s1disasm/blob/AS/_incObj/Sonic%20ReactToItem.asm#L247); no Genesis constants or assembly were copied.

Enemy destruction builds the combo and awards **200 base points** through the enemy scoring path. Buddy percentages apply afterward. No damage, projectile or freed Animal in v1. Defeated enemies remain dead through Ball/checkpoint retries; a fresh Act instance restores them. Inactive neighbors cannot destroy or score, and their patrol state stays frozen. Retirement removes their mechanics and bound visual references with the existing Act cleanup.

Sonic Homing Attack can acquire unobstructed active enemy sensors and destroy them on real contact. Knuckles Shockwave uses its existing region/line-of-sight rule; Shadow Chaos Blast uses its existing radius. Both call the same generic destruction method. These abilities use the same enemy base award and Buddy hooks. Tails remains movement-focused.

The revised original primitive-mesh model follows the user-provided classic references: cyan head, paired white eyes, gold antennae, dark thorax, tapered blue abdomen with cobalt bands, silver cylindrical arms, narrow pale wings and a silver stinger. The current patrol presentation turns the wasp toward the camera at rest and toward travel when moving. The smaller redesign was then reduced another 25% at the user’s request: visual scale 0.39, hover height 10.5 px, and the sensor/selection footprint reduced to match. Authored scale still multiplies model and sensor together. Hover bob, wing motion and destruction pop remain. Meshes never own collision or scoring. Streaming recipes bind each model to its own live enemy state; no Sega mesh or texture was downloaded.

## Runners Badniks

Place **Enemy** and draw one patrol. The live Act draws Buzz Bomber (Runners Beeton), Ganigani and Egg Pawn from a shuffled pool, using all three before repeating. Revisiting the same Act in one session changes its first enemy. Ball retries and respawns keep the lineup. Existing placements retain their serialized `buzz_bomber` key, IDs, scale and route. All three use the shared swept sensor and award 200 base points through the current combo system.

Beeton faces the camera during either idle and banks into its direction of travel. Ganigani sidesteps and Egg Pawn runs. Each rig plays its original pair of idle loops and pair of movement loops. With the local Runners checkout present, run the following from the repository root.

```sh
python tools/extract_runners_character.py beeton
python tools/extract_runners_character.py ganigani
python tools/extract_runners_character.py eggpawn
```

Godot binds one rig to each live enemy when opening an Act or attaching a baked Act. Fresh checkouts and Windows builds include all three rigs. The procedural versions appear if a model cannot be loaded. After regenerating the local models, run `python tools/sync_runtime_models.py` to refresh the tracked gameplay files.

## Runners animal art

Run `python tools/extract_runners_character.py animals` with the local Runners checkout to export all seven wildlife rigs. Individual names such as `flicky` or `rocky` also work. Each export keeps the original rigid parts, UVs and `ani_cmn_idle_loop`. The importer removes the inverted outline shell around each part. The Flicky material binds `_DifTex` and the other six bind `_MainTex`. Both slots reference the same 256 by 256 diffuse atlas, `ani_all_body_dif.png`. Flicky also uses the original gold reflection map, `enm_cmn_gold_e1.png`, masked by the diffuse atlas's alpha channel. The six standard animals use the original unlit texture shader.

Runtime loads each species from `assets/models/<species>/idle.glb`. Flicky's Body and Wing share a per-bird material. The shader uses the original shading for the beak, eyes and belly, and leaves the Foot mesh on the original gold material. The beak and pupil masks depend on the 256 × 256 atlas layout. Recheck them if the UVs change.

The Act stores [Flicky's plumage](GAME_DESIGN.md#runners-animal-visitors) with the visitor's perch. Baked Palm Island scenery stores only perches, so every live island can draw a new trio. [Runners asset bundle](https://github.com/itsmattkc/RunnersAssetBundleDecomp)

## Authoring and fixture

Choose **Gameplay → Enemy**. Click for the default ±60 px patrol, or **Ctrl+Shift-drag** to place and extend a horizontal route from the anchor. Ctrl+Shift-drag an existing enemy or its selected patrol line to resize either side, even while the Enemy placement brush is active. The patrol modifier may also be pressed after beginning a drag. Existing enemies take priority over stamping a new one; the anchor remains fixed. Selected endpoint handles also work without Shift. Alt enables precise unsnapped coordinates. The inspector exposes scale, speed and starting direction; **Stationary** collapses the route to zero. No numeric-distance guessing or spline authoring is required. Each gesture is one Undo/Redo action. Move/duplicate/Save/Load retain the same authored-data conventions, with a new ID on duplication.

Patrol defaults: **65 px/s**, **0.65 s** initial/end-point hover, then horizontal travel and reversal. Route offsets remain horizontal and independent of visual scale.

**Shift + mouse wheel** changes enemy size by 0.1× per notch on a selected enemy or the active placement brush, within 0.35–2.5×. Sensor and model scale together. Patrol endpoints and canvas zoom remain unchanged. Each selected-object notch is one Undo/Redo step. Patrol length uses Ctrl+Shift-drag or endpoint handles, with endpoint limits of ±2,000 px. This unified sizing gesture supersedes the older Shift-wheel patrol shortcut; see [current editor controls](ACT_GEOMETRY_EDITOR.md#current-interaction-controls--2026-11-08).

`data/acts/buzz_bomber_test.tres` contains four targets: an easy descending target under spawn, a side target, an underside target above a launch spring, and a patrol target. Open it in the Act Editor or launch standalone with `-- --act res://data/acts/buzz_bomber_test.tres`. It is outside the production `Authored/` pool. No enemies were mass-placed in production Acts.

## Focused verification

Regression entry points: `buddy_scoring_regression.gd`, `ring_rack_regression.gd`, `scoring_authoring_regression.gd`, `enemy_regression.gd`, `enemy_stream_regression.gd`, plus existing Goal Ring, Scorecraft, physics, character and prototype run/budget/feedback checks. The enemy checks exercise actual editor pointer gestures, exact persistence, real Ball contacts (including an isolated 12,000 px/s shot), checkpoint death persistence and the run's generic Buddy event adapter.

Verified with Godot 4.7.2: Buddy logic/art (70 checks), ring pacing/safety (25), scoring authoring/migration (46), enemy editor/contact/abilities (37), Scorecraft (29), physics (23), four characters (43), Goal Rings (23) and existing Endless scoring/retirement (30) pass. After integration with the concurrent glow/telemetry milestone, rendered six-Act session (135), budget/failure/Practice (57), feedback/glow (25) and telemetry (12) checks pass. The actual ANGLE renderer was used for enemy contacts, streamed enemy bindings, drafts and results; portraits, patrol handles and the model were visually inspected. These are scripted real-game checks, not a claim of human playtest balance. Results and copied telemetry retain Buddy counters and Chip rescue state.

The enemy fixture was baked for Green Hill and Chemical Plant. Its rendered, disk-loaded streaming test passed 16 checks with zero runtime geometry construction, including live model bindings, inactive ownership, consumed-rescue telemetry and cleanup.

Run `Bake Prototype.cmd` after source changes; prior derived bakes are invalidated by format/pipeline fingerprints. Bakes remain generated local data, not authored source.

Human playtest checklist: judge top-bounce height and bottom damping; judge patrol readability/wing motion at follow-camera distance; judge ring downtime and Buddy draft/card readability. Automated checks do not establish feel or balance.
