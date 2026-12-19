# Adventure Buddies, ring pacing and Buzz Bomber

## Expanded roster

As of 2026-12-19, Prototype and scored Endless use **44 distinct Buddies**. The [Sonic Rumble Party proposal](https://github.com/alexungu04genoff/SonicSpinballRunners/blob/main/docs/BUDDY_CATALOG.md) covers 36 of them. Chip, Dark Chao and Yacker keep their Adventure entries. Dark Chao retains its original 25% and 50% rates. The [live catalog](../scripts/prototype/buddy_catalog.gd) defines every effect and level.

- Clearing a nonfinal Act offers up to three seeded choices. Five persistent slots remain available. Upgrades and one-shot Ball rewards consume no additional slots. The proposed rarity tiers do not change the odds.
- Each run can take one from each overlapping pair. The pairs are Chao and Hero Chaos, Doom's Eye and Dark Chaos, and Shahra and RC Tornado. Picking one removes its counterpart from later offers.
- The [course check](../scripts/prototype/buddy_course.gd) examines the unplayed tables, or the selected pool in scored Endless. Caliburn needs Speed or Power. Cubot needs four different scoring switches on one table. Cheese needs a Bonus Rack and Picky needs three rack clears. Those last three Buddies are available in the larger Prototype pool. The current ten-table rotation lacks their targets.
- Lock-On Cartridge copies a selected fixed score percentage at its current level. Upgrading the source later leaves the copy unchanged. Dreamcast increases eligible fixed rates by 25% before rounding. It cannot amplify a copy. Death Egg adds 35% to the chosen category and deducts 10% from the other three. Each effect appears separately in the same score award. Team bonuses still use the normal award.
- Jade Wisp refunds one pre-target loss before Chip checks for a final Ball. That loss still breaks a clean Act for Hero Chao. Each accepted rail finish can arm Tornado until the next builder, drain or Act boundary, with one payout per Act. Pink Wisp adds a second to one active combo after a successful rail finish. Normal refresh and decay rules resume afterward.
- The first Ring Link, first Spring and first advance to ×4 can grant charge through Mini Mother Wisp, Orange Wisp and Tornado 2 respectively. The roster displays actual retained charge. Virtual Rings remain counter-only. Upgradable additions double their fixed rates or virtual Ring reward at level two. Event rewards have a single level. All new values are provisional.

### Artwork

The eleven [Adventure portraits](../assets/ui/buddies/sra/sources.json) stay in place. The [additional artwork manifest](../assets/ui/buddies/runners/sources.json) records fourteen project-supplied Sonic Runners portraits and five renders of the project's wildlife models. Mini Mother Wisp uses the Mother Wisp image, Yellow Wisp uses Baby Yellow and Clucky uses the chicken model named `cookie`.

Fourteen cards use initials on the existing Runners medal while awaiting portraits. These are Froggy, Dreamcast, Master King Koco, Doom's Eye, Cheese, Pink Wisp, Blue Wisp, Orange Wisp, Jade Wisp, Koco, Hero Koco, Egg Golem, Mini ARK and Egg Carrier. A supplied portrait at `assets/ui/buddies/runners/<id>.png` takes priority over the medal. Record its origin and checksum in the manifest. The game makes no network requests for artwork.

Run `tests/buddy_scoring_regression.gd` for the Adventure rules and artwork, and `tests/buddy_expansion_regression.gd` for course eligibility, score combinations, Ball budgets and event effects.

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

## Buddy effects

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

## Draft and art

Every nonfinal Goal Ring opens three uniformly sampled valid offers, derived from the run seed and draft number. Re-reading the offer preserves it. No duplicates; maxed Buddies and acquired RC Tornado are excluded. The cap is **five unique persistent Buddies**; upgrades consume no new slot. If fewer than three entries remain, show them all; an exhausted build can continue. Rarity metadata is explicitly `prototype_rarity = unweighted`; no canonical rarity or weighted odds are asserted.

Cards show local aspect-preserved portraits, names, next levels, adapted numbers and acquire/upgrade state. All eleven verified **SRA** PNGs were downloaded; no placeholder was needed. Sources and checksums live in [TEMP_ASSET_SOURCES.md](TEMP_ASSET_SOURCES.md) and `assets/ui/buddies/sra/sources.json`. Artwork is temporary fangame/prototype material. No runtime downloads occur.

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

Runtime loads each species from `assets/models/<species>/idle.glb`. Baked Palm Island scenery stores the perches and binds the shipped Flicky rig when the Act becomes live. [Runners asset bundle](https://github.com/itsmattkc/RunnersAssetBundleDecomp)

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
