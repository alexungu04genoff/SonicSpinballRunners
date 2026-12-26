# Buddy Clash

Open [index.html](index.html) directly in a modern desktop browser from this checkout. Pick a poster, choose a garden opponent and press **Learn to play** for a guided match. The tips respond to your hand and choices. **Play match** starts the same game without coaching. You can switch tips in **Rules**.

Everything runs offline. No install, server, Godot process, player profile or pinball rewards. All 18 starters are available immediately. The times on the posters are design targets. There is no clock.

## Five tables

| Game | What you decide | How it ends | What to watch for |
| --- | --- | --- | --- |
| Ring Rush | Commit one of five cards in secret. Match the posted Type for +2. | Five duels pay 1, 2, 3, 2 and 1 Rings. A tie pays both players. | Spending a 5 for one Ring can lose the middle prize. The last card is forced. |
| The Great Ring Heist | Secretly add strength to a vault or grab its contents. | Most banked Rings after nine turns. A perfect 10 splits evenly. Going over trips the alarm. | The bigger safe contribution pays 1, but a smaller contribution protects you on a double grab. Some pots make grabbing too safe. |
| Team Battle | Draft a shared card and choose an open seat. | Two trios each. Score strength, +2 per matching seat, +2 per identical neighboring Type and +4 for all three Types. | Taking away a rival’s ideal card can be worth a poor fit. Partners depend on both cards reaching the market. |
| Pinball Panic | Aim a shared Ball left or right by the card’s strength. | Eight flips per Ball, two Balls. Earn the lit value and +2 on a Type match. Draining gives the rival 3 and relights the loop. | A short shot can leave no safe return. A 3 reaches the same spot both ways. |
| Picnic Split | One player puts a +3 tart with a solo card, the other picks that dish or the pair. | Swap roles for six trays. Count strength and 5 berries for every three cards of a Type. | The best offer depends on both players’ partial sets. Exact payout previews can make the guest’s turn obvious. |

Ties at match end are draws. Turn-based tables randomize the opener and swap roles at the next team, Ball or tray. In Heist, a lone grab takes the old pot and the sneaker pockets their card’s strength. On two grabs the smaller previous card saves 3, or neither scores if those cards tied. Split any pot left at closing, rounding down. The in-game rules and card text cover the exceptions.

**My first production candidate is Pinball Panic.** Try seed `tilt` against Poppy with abilities on. In my first Ball, steering strength-1 Chip onto a one-point bumper forced Poppy to drain. The next flip started with the whole loop lit. That little reversal made the shared Ball feel like pinball. The six-stop loop also guarantees at least one drain in eight flips. When a hand only contains dead routes the player has little agency. Next I would try one optional nudge per Ball and compare the number of forced drains, how long decisions take and whether players still set traps.

**Picnic Split** would be my second playtest for a quieter garden game. Try seed `berries` against Pip. I took a lower immediate payout to build two sets. The last serving turned a two-berry deficit into a two-berry win. I would test it with the immediate berry value visible and set bonuses indicated by stamps, to see whether guests think further ahead. These are design opinions. The journal starts blank.

## At the table

- Click a card or move with the arrow keys and press Enter. Tab and Shift+Tab traverse controls. Keys 1–5 select visible cards in order. **I** inspects the focused card. The eye button does the same. Esc cancels an aim or closes a panel before offering to leave a match.
- A standard browser gamepad uses D-pad, A to choose, B to back out and Y to inspect. Press a button to connect. Availability depends on browser and device permissions.
- **Card binder** shows the full starter pool. Switch between play and collection prints. From the workshop, **Change game** cycles through the experimental abilities. A match with abilities off suppresses them for both seats.
- **Settings** switches between instant, normal and fast animations and between the workshop and artist prints. Reduced motion is respected. Settings apply to this page session.
- Leave the seed blank for a fresh deal or type up to 24 letters, numbers, underscores or hyphens. **Restart** and **Same deal** reuse it. **Rematch** gives a new deal. **Match log** shows revealed actions and payouts. **Journal** keeps the last 100 completed matches and lets you replay any deal. Repeating the same choices with the same version, opponent and rules reproduces the match.
- **Rate game** saves the latest eight ratings and notes per game, plus one optional overall favorite. Scores run from 1 to 5. A higher frustration score means more frustration. Duration measures how well the length fits. Click a selected number again to clear it.
- **Journal** compares the five games and exports or imports the complete version-1 JSON journal. Import validates the file and asks before replacing anything. Local storage uses only `buddy-clash.journal.v1`. Browser behavior for local files varies. Export before moving this folder, changing browsers or clearing data. If storage is unavailable, export before closing the page.

## Cards and compatibility

[The starter manifest](cards.js) is keyed by the standard Buddy catalogue ID. Its explicit numbers, tiers, names, portrait URLs and level-one pinball descriptions agree with the artist’s [catalogue](../buddy_cards/catalog.js) by ID. Gaps in numbers are intentional. Existing portraits stay at `../../assets/ui/buddies/rumble_party/`. No copies, pinball save reads or pilot-only assets are needed.

Each of Speed, Fly and Power has strengths 1, 2, 3, 3, 4 and 5 in the pool. Rush gives both players one of every strength, Heist uses the same nine-value budget on both sides, and Panic deals from equal six-card budgets per Ball. Team and Picnic use a shared shuffle. The three 5s are Common. Legendary Master King Koco has strength 1. Its abilities reward timing, placement or distance. [Rules and ability text](rules.js) are local experiments. Level, rarity, finish and pinball effects never enter scoring.

The page tries the optional classic `../buddy_cards/kit.js` and its catalogue. Artist crop and ink metadata are preserved when present. The workshop supplies its own `game` values by ID. Missing artist files use [the local fallback](fallback.js). Both render into a host with a complete portrait ratio of 63:88, corresponding to 63 × 88 mm and a 630 × 880 master with a 30-unit corner radius and safe margin. Collection emphasizes art and pinball text. Play emphasizes strength, Type and ability. A back receives no identity.

The V1 record contains `schemaVersion: 1`, `id`, `number`, `name`, `rarity`, `finish`, `art` (a browser URL or null), `level`, `pinballText`, `flavorText` and `game` with integer `strength` from 1 to 5, `type`, nullable `abilityId` and `abilityText`. Rarities are Common, Rare, Epic and Legendary. Finish IDs are `standard`, `metallic`, `holographic`, `full_art` and `secret`. The fallback uses one standard surface for every finish.

With `cards.js`, `rules.js`, `fallback.js` and optionally the artist kit loaded, this mounts a Rush print and then replaces it with a universal back.

```js
const host = document.createElement('div')
host.style.cssText = 'width:189px; aspect-ratio:63/88'
document.body.append(host)
const kit = window.BuddyCardsV1 || window.ClashFallback
const options = { view: 'play', interactive: false, reducedMotion: false }
const front = kit.mount(host, Clash.card('chao', 'rush', true), options)
front.setTilt(0.25, -0.1) // Both axes accept −1 through 1.
front.destroy()
const back = kit.mount(host, null, { ...options, view: 'back' })
// Call back.destroy() before removing or replacing the host.
```

## Reproducible checks

Run `node experiments/buddy_clash/check.mjs` from the repository root with a recent Node version. The script uses built-ins and the browser’s actual rules and opponent functions. It checks starter coverage, assets, representative abilities, score bounds, legal moves, finite matches, reset deals, hidden information, finish independence and journal validation.

The deal and each opponent use separate seeded streams. Bots receive their own hand and open information only, with no seed, future draws or hidden opposing hand. Simultaneous decisions are committed before human input is enabled. Moss often chooses randomly, Poppy favors immediate gains, and Pip budgets cards, considers the rival’s options and compares payouts. No opponent gets a scoring adjustment.

The sample below uses 256 fixed seeds per matchup, with 6,656 simulated matches across the five tables and the extra Heist strategy. Each win share counts a draw as half a win. The opener and draw columns use Pip against Pip. The three strategy columns play against Pip. A turn is one simultaneous reveal or a single player action. Match lengths are fixed, so the average equals the limit.

| Game | Turns | Opener share | Draws | Moss | Poppy | Greedy | Changed result |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Ring Rush | 5 | simultaneous | 10.9% | 18.9% | 30.3% | 10.0% | 50.4% |
| Ring Heist | 9 | simultaneous | 25.8% | 18.0% | 8.6% | 7.4% | 64.1% |
| Team Battle | 12 | 52.3% | 7.0% | 5.3% | 40.0% | 34.0% | 33.2% |
| Pinball Panic | 16 | 56.1% | 5.1% | 4.3% | 46.5% | 2.1% | 52.0% |
| Picnic Split | 12 | 53.3% | 12.1% | 16.2% | 34.4% | 45.1% | 48.0% |

Greedy spends the largest printed strength, always grabs a nonempty vault, and separates or takes the strongest picnic card. **Changed result** counts deals whose win/draw/loss result changed when one Pip switched to greedy on the same seed. This tests sensitivity to choices. It cannot separate every source of luck, prove optimal play or establish enjoyment.

- The weaker printed card earned more in 116 of 1,280 Rush duels. The tests include a Common beating a Legendary.
- Heist’s low opener, then grabbing at the strongest remaining value, scored 58.4% against Pip after tuning. Its draw rate and that exploit deserve another pass.
- Panic had 2.00 drains per match in the mirror sample. A separate 1,000-seed mirror check with the browser’s rival stream and an independent home stream gave the opener 52.45%. First-seat bias remains worth monitoring.
- With abilities off, greedy reached 49.8% in Picnic. Try both settings before deciding how much the little card abilities add.

For a short human check, play each table once, then rematch the closest one with abilities switched off via the workshop. Check whether the loss was understandable, whether the same opponent stays interesting and whether the match earned another round.

## Possible integration, pending a choice

Keep the garden and binder optional. A later Compendium link could map discovered IDs to sleeves and alternate cards in an always-free starter pool. Preserve fixed strength and Type budgets. A discovery could replace a card in the same slot or enter a shared draft for both sides. Let players borrow any missing role. Matchmaking and full completion are unnecessary even if the collection reaches 100 or 151.

Keep pinball level and rarity cosmetic at the table. Offer foils, alternate backs, binder covers, stickers, garden decorations, trophies or new garden visitors for side goals. Keep starter play available without wins. Nothing here changes pinball power, scoring, drafts, progression or saves.
