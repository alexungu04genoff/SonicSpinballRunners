# Buddy decisions

**Design note · 20 December 2026 · Boards 1–30**

> Every Buddy should either create, reward, or meaningfully improve a gameplay decision.

**What does the player do differently after drafting this Buddy?** Ask for a concrete alternative. “I leave the last Badnik alive until ×4” is a better answer than “I earn more points.” A player can also choose to trade a Ball for score, use a slot to support a partner, or buy insurance for a risky route.

This is a review of the live roster and a plan for testing [proposed effects](BUDDY_DRAFT_PLAYTEST.md). The review leaves all live effects, draft restrictions, HUD behavior and forecasts unchanged.

## Four useful roles

- **Foundations** strengthen a build with little extra attention. Keep a few, such as Chao. Compare complicated alternatives with this baseline.
- **Specialists** reward aiming at a target or preserving a particular opportunity. A rare feature needs either a related second use or a known opportunity the player can weigh. Avoid giving everyone the same fallback.
- **Partners** reward an order of events. Cheese and Chocola should make alternating between bumpers and physical Rings feel different from farming either one.
- **Rule changes** affect what the player can do. A different arc, a longer combo window or an extra slot can matter more than another payout.

Roles can overlap. A useful test is to offer two plausible shots or picks and ask when the player would choose the other one.

## What the Boards support

The [live catalog](../scripts/prototype/buddy_catalog.gd) has 52 entries. The [course scanner](../scripts/prototype/buddy_course.gd) was checked against authored files containing “Board” in the name, exactly Board 1 through Board 30. Each has both flipper sides, 4–8 bumpers, 16–24 physical Rings including rail Rings, and 2–3 enemies. All support Ring Links and ×4 under the normal three-Ring setting.

- **3 have no qualifying Board.** Cheese and Picky need Bonus Racks. Cubot needs four different scoring switches in one Act. A fallback tied to another kind of rack or switch would still miss these Boards.
- **13 depend on the layout.** Eleven match five Boards each. Egg Golem matches ten and Magician Chao matches eighteen.
- **36 have no intrinsic layout gap.** Some still require a Type, mode, another Buddy, remaining drafts or skillful play. These figures measure structural opportunity, never actual activation or player intent.

## The 52 decisions

**Boards** counts live layout matches out of 30 in a compatible setup. A 30 includes rewards whose conditions concern only the run or loadout. Copy effects and chosen categories inherit their target’s limits. **Test** describes a player’s choice to observe, using the proposed rule where present. A dash keeps the live rule for this test. All example values use level one. “Ring” means a physical pickup unless explicitly marked virtual.

### Aim and route

| Buddy | Boards | Live rule | Proposal | Test |
|---|---:|---|---|---|
| Dark Chao | 30 | Enemy defeats give 25% more score and a virtual Ring. | — | Detour to defeat a Badnik before taking the exit. |
| Knuckles Omochao | 30 | Bumpers score 25% more, including Special hits. | — | Pick a bumper over an equally reachable enemy. |
| Yacker | 30 | Ring magnet reaches 25% farther. | — | Aim wide of a trail to catch Rings while lining up a bumper. |
| Magician Chao | 18 | Finishing a rack, bank, Spinner Goal or Lane Set pays 25% more. | Optionally add 30 points per Ring Link. | Finish a set when possible. On a bare Board, build a Link instead. |
| Omochao | 5 | Scoring switches pay 15% more. | First Ring, bumper and enemy each pay 25 per Act. | Seek the missing third target before leaving. Check how often all three pay incidentally. |
| Orange Wisp | 5 | First spring per Act grants 12 charge with overflow. | Move the same reward to the first shot from the outer third of a flipper. | Let the Ball roll toward the tip for charge despite the extra drain risk. |
| Blue Wisp | 5 | Completing a Drop Target Bank scores 25% more. | Power only. Table Smash pays 40 per target up to three. | Save the smash for a cluster where it can reach three targets. |
| Flicky | 30 | Every five Rings give one virtual Ring and 25 points. | — | At four, decide whether to chase the fifth before moving on. |
| Clucky | 30 | Each set of three distinct bumpers pays 50 per Act. | — | Leave the familiar pair to tag an untouched third bumper. |
| Pecky | 5 | Spinner Goals score 20% more. | Two enemy defeats pay 100 once per Act, including Special kills. | Spend a Special to reach the second Badnik or save it and aim manually. |
| Red Wisp | 30 | Enemy defeats grant six charge. | — | Route through an enemy when one hit would fund a Special. |
| Light Chaos Chao | 30 | A Ring, bumper and enemy in any order pay 200 per set within the Act. | — | Prioritize the missing piece of the trio before repeating another hit. |

### Timing and sequencing

| Buddy | Boards | Live rule | Proposal | Test |
|---|---:|---|---|---|
| RC Spaceship | 30 | Every four Rings give one virtual Ring and four charge. | — | Route through the fourth pickup to fund a Special in time. |
| Froggy | 5 | Lanes pay 20% more. Big goes fishing. | A real flipper shot primes the next Ring for 40 points, up to three catches per Act. | Cast toward a trail instead of taking the nearest bumper. Keep Big fishing and show Froggy when playing as Big. |
| Shahra | 30 | First successful Special next Act refunds 50 charge. | — | Spend early enough to use the refund on another Special. |
| Caliburn | 30 | First Special impact per Act pays 150 for Speed or Power. | — | Aim the first offensive Special at an actual enemy or bumper. |
| Mini Mother Wisp | 30 | First Ring Link per Act grants ten charge and stores overflow. | — | Complete a Link before spending to carry spare charge into the next Special. |
| Orbot | 5 | Spinner half-turns pay 25% more. | Consecutive opposite-side shots prime the next bumper for 60. Start a new pair after payout. | Pass to the other flipper before attacking a bumper. |
| Cubot | 0 | Four distinct scoring switches in one Act pay 80 per set. | Every fourth accepted combo builder in an Act pays 80, including Links and fresh hits at the cap. | At 3/4, seek a fresh builder over a repeat. Test whether a visible count changes aim. |
| Cheese | 0 | Clearing a Bonus Rack pays 20% more. | A bumper primes the next Ring for 30. | Leave a Ring in reach until after hitting a bumper. |
| Yellow Wisp | 5 | Completing a loop pays 25% more. | Speed only. Target Boost pays 40 times the pre-hit tier. | Build the multiplier before cashing out on a bumper. |
| Pink Wisp | 5 | First rail finish with a combo each Act adds one second. | First real flipper shot in each active combo adds one second. | Recover the Ball to a flipper in time to keep a difficult chain alive. |
| Ricky | 30 | First Ring Link per Act pays 90. | — | Start a combo before sweeping a trail to complete a Link. |
| Koco | 5 | Lane Set completions pay 25% more. | Every five Rings in one combo pay 60. A broken chain resets progress. | At four Rings, weigh a risky fifth against refreshing the chain. |
| Tornado | 5 | First builder after completing a rail pays 100 once per Act. | Flight only. Pause decay while flying and resume on landing. | Use Flight to cross a gap with little time left on the combo. |
| Tornado 2 | 30 | First ×4 per Act grants 15 charge and stores overflow. | — | Choose a fresh builder at ×3 to charge the next Special. |
| Egg Golem | 10 | Completed Switch Banks and Drop Target Banks pay 25% more. | Bumpers actually paid at ×3 or ×4 earn 20% more. | Save a fresh bumper for a high tier. A repeat paying ×1 misses. |
| Mini ARK | 30 | First enemy defeat paid at ×4 per Act earns 300. | — | Keep one enemy alive until it can pay at ×4. |
| Egg Carrier | 5 | Each Score Chute bar pays 20% more. | Load up to five Rings. A successful Special pays 20 per loaded Ring and empties the hold without spending Rings. | Decide whether to fill the hold or fire early for a high-value hit. |
| Chocola | 30 | A Ring primes the next bumper for 30. Hold one bonus. | — | Take one Ring before a bumper and save the rest for later hits. |
| Cyan Wisp | 30 | Each Ring Link adds one second to the current combo window. | — | Choose a trail before a long transfer to gain time for the next hit. |
| Pixel Chao | 30 | First builders at ×2, ×3 and ×4 each Act pay 40, 60 and 80. | — | Pursue the next unpaid tier instead of restarting at ×1. |
| Game Gear | 30 | Each Special powers three Rings worth 50 extra each this Act. | — | Use a Special before entering a fresh Ring trail. |

### Risk and control

| Buddy | Boards | Live rule | Proposal | Test |
|---|---:|---|---|---|
| Chip | 30 | Rescues the last Ball once per run. | — | Attempt a dangerous recovery while the rescue is still available. |
| Dark Chaos Chao | 30 | Gain 8% score. In Challenge, lose one starting Ball per Act. | — | Accept fewer retries for score. Test its overlap with Doom's Eye in Challenge. |
| Hero Chaos Chao | 30 | Gain 6% score until the first lost Ball each Act, then 2%. | — | Favor a safer route while the clean bonus is intact. |
| RC Fighter Jet | 30 | Gives one extra Ball next Act without taking a slot. | — | Trade a lasting pick for immediate protection on a difficult Act. |
| Sonic Omochao | 30 | Increases acceleration and rolling and falling speed limits. | — | Take a steeper climb and start braking earlier on the return. |
| Tails Omochao | 30 | Reduces gravity and the fall speed limit. | — | Try a longer airborne transfer and delay the catch. |
| Doom's Eye | 30 | In Challenge, gain 10% score for one fewer starting Ball per Act. | — | Choose score over survival when confident. Compare directly with Dark Chaos Chao. |
| Orca | 30 | On the last Ball, fresh combo bumpers pay 25% more. | — | Aim at an unused bumper on the last Ball despite the risk of a drain. |
| Hero Chao | 30 | First clean clear grants one extra Ball next Act, once per run. | — | Stop chasing risky points to secure a clean exit and bank the Ball. |
| Jade Wisp | 30 | Refunds one pre-target Ball loss per run. | — | Take a risk before reaching the target while the refund remains. |

### Build and investment

| Buddy | Boards | Live rule | Proposal | Test |
|---|---:|---|---|---|
| Lock-On Cartridge | 30 | Snapshots a fixed rate at its current level. Ball costs are excluded. | — | Choose whether to copy now, wait for an upgrade or free the source slot later. |
| Dreamcast | 30 | Strengthens equipped fixed rates by 25%, excluding copies. | — | Prefer another qualifying rate over a flat event payout when drafting. |
| Master King Koco | 30 | Bumpers start at +10%. Each equipped clear adds five percentage points up to 35%. | — | Invest early in a bumper build or take a stronger immediate reward. |
| Picky | 0 | Three distinct Bonus Racks unlock +2% score. | Every eight distinct Ring locations across Acts add two percentage points while equipped, capped at 6%. | Seek uncollected locations early. Stop detouring once the cap is reached. |
| Hero Koco | 30 | Every two Specials add five percentage points to Ring score up to 20%. | — | Spend meter more often early to grow the value of later trails. |
| Death Egg | 30 | Pick a scoring category for +35% and lose 10% in the others. | — | Specialize in a category the current roster can target consistently. |
| Magic Lamp | 30 | Adds one run slot without using one. | — | Give up today's reward to fit one more partner in a future draft. |
| Merlina | 30 | Adds two run slots without using one. | — | Estimate whether enough picks remain to use both. Compare with Magic Lamp late in a run. |

### Foundation

| Buddy | Boards | Live rule | Proposal | Test |
|---|---:|---|---|---|
| Chao | 30 | Adds 3% to all scoring. | — | Keep the current route and spend a slot on reliable value. Use it as the baseline for a harder-to-trigger pick. |

## First questions for playtesting

1. **Can the player steer the sequence?** Start with Cheese and Chocola. Compare alternating shots with taking an entire trail before hitting a bumper. Then add Cubot, Egg Golem and Pink Wisp. Can the player name the next valuable target without looking away from the Ball?
2. **Does a counter change a decision?** At 3/4 with proposed Cubot, offer a repeated bumper and a fresh builder. With proposed Omochao, see whether anyone pursues the last missing target. Frequent automatic payouts can hide a passive bonus.
3. **Which picks are interchangeable?** In Challenge, Dark Chaos Chao and Doom's Eye are mutually exclusive. Both cost one starting Ball per Act for 8% versus 10% at level one. Test whether the player can give distinct reasons for taking each. Compare Magic Lamp and Merlina with just one useful future pick left.
4. **Will partners lose their options?** The [live source filter](../scripts/prototype/buddies.gd) accepts 16 distinct sources for Dreamcast and 14 for Lock-On Cartridge across the combined Board pool. Nine are candidates for replacement with event rewards. If those leave the fixed-rate list and Magician Chao retains its rate, the counts fall to **7 and 5**. These are possible sources across builds, never simultaneous slots or offer odds. Measure hands with a viable source before tuning their strength.

The nine shared sources at risk are Froggy, Omochao, Orbot, Yellow Wisp, Blue Wisp, Pecky, Koco, Egg Golem and Egg Carrier. Keep a copied bonus subject to its original conditions or exclude it. Never convert a conditional percentage into a permanent global rate. Dreamcast must never amplify a copy of itself or a Lock-On bonus.

## Worked example for five Buddies

This is a proposed test case. Use level one, no Team bonus, an empty chain, four distinct bumpers, one physical Ring, three Rings per Link and a ×4 cap. Keep the chain alive throughout. A single Ring gives no Link here.

| Genuine event | Normal points | Extra points | Result |
|---|---:|---:|---|
| Bumper A at ×1 | 100 | 0 | Cheese primes. Cubot reaches 1/4. |
| One Ring at ×1 | 15 | 30 | Cheese pays. The physical Ring primes Chocola. |
| Bumper B at ×2 | 200 | 30 | Chocola pays. Cheese primes again. Cubot reaches 2/4. Egg Golem waits. |
| Flipper connects during the combo | 0 | 0 | Pink Wisp adds one second to this window. A second shot in the chain adds nothing. |
| Bumper C at ×3 | 300 | 60 | Egg Golem pays. Cubot reaches 3/4. Cheese still holds one charge. |
| Bumper D at ×4 | 400 | 160 | Egg Golem pays 80 and Cubot pays 80. Cheese still holds one charge. |
| **Total** | **1,015** | **280** | **1,295 points** |

Scorecraft and live Chocola produce **1,045** for those scoring events. The other **250** points are proposed arithmetic. A repeat of A in that chain pays ×1 even with ×4 on screen. It gives neither proposed Egg Golem points nor another Cubot hit. Pink Wisp earns time, so judge it by the follow-up shot it saved.

### Move only the Ring

Keep the four fresh bumpers in order and end the comparison immediately after the fifth scoring event. Assume all five routes are reachable with the chain intact. Godot supplied the normal score and live Chocola bonus for each order. The last two columns apply the proposed rules by hand. Egg Golem and Cubot contribute the same 220 combined in every row.

| Ring collected | Normal score | Live Chocola | Proposed Cheese | Proposed build total |
|---|---:|---:|---:|---:|
| Before A | 1,015 | +30 | 0 | 1,265 |
| After A | 1,015 | +30 | +30 | 1,295 |
| After B | 1,030 | +30 | +30 | 1,310 |
| After C | 1,045 | +30 | +30 | **1,325** |
| After D | **1,060** | 0 | +30 | 1,310 |

With no Buddies, the ×4 Ring wins. With both partners, the ×3 Ring leaves one more bumper for Chocola. Trading 15 Ring points for a 30-point payout puts that route 15 ahead. Chocola alone already creates this late decision. Cheese breaks the tie between taking the Ring before A and just after A. If another bumper is in reach after D, revisit the result. A charge still waiting at the end of this example could pay later.

For a playtest, offer a safe Ring after A and a harder route to the same Ring after C. Ask whether the extra 30 points justify risking the chain. Record the route and the player’s reason separately.

## Rules to protect

### Events and limits

- Resolve each real interaction once. A Ring can both consume Cheese and prime Chocola. Calculate each contribution from the original eligible award and attach it to the same receipt. A bonus cannot invent a hit, Ring, Link, Special, charge event or Ring Bank deposit. Virtual Rings never count as physical pickups.
- For flipper rewards, use the [Ball’s resolved strike](../scripts/ball.gd) and the [flipper’s shot signal](../scripts/flipper.gd). Empty presses, holding a button in empty space and repeated contact notifications grant nothing. The proposed Pink Wisp needs a live combo and pays once per chain, even after a refresh or tier decay. A broken chain must be rebuilt first.
- Resolve Cubot from accepted builders, including a Ring Link or a fresh hit at the cap. A repeated contact and an ordinary Ring add nothing. Use the actual paid multiplier for Egg Golem. Read [Scorecraft receipts](../scripts/scorecraft.gd) before any Buddy additions.
- Hold one pending reward each for Cheese, Chocola, Froggy and Orbot. Clear pending rewards on removal or Act change. Preserve per-Act limits across Ball retries. Specify what a lost Ball does to every pending effect before shipping. Keep once-per-run rescues spent. A new pickup at an already credited location cannot grow proposed Picky twice in that Act.
- Allow strong repeatable rewards for repeated skillful actions. Bound the reward per accepted event, the number of stacked charges and any permanent growth. Check the first step, cap and next step after the cap. Never feed an increased total back into its own calculation.

### Feedback and forecasts

- **Primed** means the next specific event will pay. Use a still cyan portrait outline plus a small shape cue. Reserve a tiny count such as 3/4 for an actionable threshold. Keep idle passives quiet.
- **Activated** names the source and amount, such as “Cheese +30” or “Pink Wisp +1 s”. Use a short restrained pulse, then settle into the correct ready state. Group simultaneous contributions in one score receipt. Keep the Ball readable under CRT effects and make the receipt useful without color or flashing.
- Show “Compatible with 2 of the next 3 Acts” only with three already scheduled Acts and two actual matches. With one known Act, describe only that Act. With none, state the trigger and leave timing unknown. In Endless, never generate or reshuffle future Acts for a tooltip. A pool count is no prediction. Any future estimate needs its assumptions and an explicit estimate label.

### Evidence to collect

Use the workshop for rule clarity, [local draft records](PROTOTYPE_TELEMETRY.md#buddy-drafts) and contribution totals for outcomes, and playtests for intent. The current records cannot tell us why a player chose a shot. The checks below are a plan for a future build.

- Replay the same seeds and loadouts with Chao, each partner alone and the full chain. Keep Type, Team, levels and selected Boards constant. Compare scores on identical inputs first, then let players deliberately change routes.
- Compare Acts 1–30, 31–60, 61–90 and a late window such as 271–300. Track eligible opportunities, primes, activations, expiries, points per opportunity, share of normal score and useful time, charge or Balls. Mark zero opportunities separately from missed opportunities. Watch for growth at equal opportunity counts after caps.
- Try empty flipper presses, duplicate contacts, virtual Rings, a full meter, Ball retries, removal and reacquisition, a fresh Act and a new run. Check the counter, portrait and receipt together. Verify the fishing cameo for both Big and another runner.
- Ask what the player would have done with that slot empty. If the answer never changes, decide whether the Buddy deserves a Foundation slot, needs clearer feedback, or needs another trigger.
