# Memory Lane · Buddy Binder

Open [index.html](index.html) directly in a modern browser. No installation, server, network connection or game process is required. The binder starts closed with 51 of 52 demo cards. Select **The last one!** beside the front cover. After the stamp lands, lift Froggy from pocket 002 and move the light across the print.

Use **Art director → Pages → Replay last trade** to see it again. Choose **Last trade** to return the loose card to the desk, then close the binder and leave Art director. The desk always labels demo and imported progress separately.

## At the desk

| Action | Mouse or touch | Keyboard | Standard gamepad |
| --- | --- | --- | --- |
| Open, inspect or file a demo card | Select cover or pocket | Enter | A |
| Navigate pockets | Point or tap | Arrows | D-pad or left stick |
| Turn pages | Drag, use the arrows or folded corners | Page Up / Down | LB / RB |
| Choose a spread | Side tabs, counter or All pages | G | View |
| Return a card or close | Return or cover button | Escape | B |
| Flip or favorite | Flip or star | X or Y | X or Y |
| Tilt | Hover or drag | Arrows | Right stick |
| Zoom | Wheel or zoom buttons | − / +, 0 to reset | LT / RT |
| Pan when zoomed | Drag | Arrows | Left stick |
| Change finish during inspection | Finish selector | Page Up / Down | LB / RB |
| Switch between collection and play | Play or Collection | V | Left stick click |
| Options | Question mark | ? | Start |
| Full screen | Expand icon | F, Escape to exit | Browser control |

Full screen hides the desk controls until hovered or focused. Press a controller button for browsers that require activation. Only standard mappings are polled. Menus use directional focus, A to select or cycle and B to return. Editing stickers, typing notes and choosing local files work best with a pointer and keyboard.

The page number printed along the sleeve edge opens that page alone. The layout button toggles spread and single. **Auto** adapts to the available space. Pages 1–2 form the first spread. A final unpaired page faces the inside back cover.

**All pages** shows miniature sheets, tier totals, missing numbers and the latest discovery. Choose **Favorites** for a personal showcase. **Custom** lets you drag between assigned pockets on the visible sheet or spread. Use corners to turn while arranging. Each set remembers its own order. Switch to **Number** for the original sequence. Discovery order uses the recorded ID order, which can only approximate chronology in an imported snapshot.

## Art director

- **Cover** compares six illustrated shells. Selecting a shell sets its stock color and a matching ring finish. A spine label, adjustable border, club seal, elastic and four desk surfaces personalize the object.
- **Stickers** contains 16 original editable SVG designs in [stationery.js](stationery.js). Select a sticker, drag, rotate, resize or remove it. Undo keeps up to 40 recent appearance changes in memory. Reset look leaves discoveries, favorite cards, saved combinations and notes intact.
- **Pages** selects the set, five example progress states, unknown-card treatment, sleeve finish, backing, divider, tint, metal, stamps, layout, motion and inspection renderer. The discovery button inserts the next missing card. Clicking an empty assigned pocket files that specific demo card. A snapshot stays read-only while selected.
- **Review** stores up to twelve favorite looks and a revision notebook. A saved look includes the cover, stickers, hardware, sleeves and desk. Export JSON includes these looks plus the current layout, collection, order, favorite IDs, preferred finishes and notes. Importing a valid binder export replaces the workshop state. Export a copy first to keep the previous version.

### Recommended combinations

**Transparent Purple on bedroom oak** is the lead. The page stack, translucent ribs, winged star and frog handheld tell the story before the first turn. Keep soft reflections for the daily collection. Glossy works best with a dark backing.

**Garden Edition on the picnic table** pairs well with brass hardware and a small flower sticker. **Dream White** reads best without the strap, with a warm page tint on the studio surface. **Casino Collector** benefits from brass, dark pockets and a single gem. The strongest comparison for movement is **Classic Blue** on the arcade grid versus **Industrial Black & Red** with gunmetal rings.

### Physical references

The bold outlined titles and wraparound cover graphics draw on [a documented 1999 three-ring collector album](https://www.ebay.com/itm/205858237296). The older [Ultra PRO hobby catalogue](https://www.laplaceduhobby.com/Surplus/UPHobby.pdf#page=5) shows the transparent nine-pocket page and reinforced three-hole strip. The [manufacturer’s Platinum page description](https://ultrapro.com/products/platinum-series-pocket-pages-100ct-for-cards-and-photos) describes clear polypropylene and solid bar seals. [Published pocket dimensions](https://dotpattern.com/supplies/9page.html) informed the clearance. The workshop uses original graphics and procedural materials.

The 250 × 320 mm shell surrounds a roughly 230 × 301 mm sheet. Its 205 × 283 mm pocket area has 67 × 93 mm pockets and 2 mm weld spacing. Each 63 × 88 mm portrait includes its entire border. The 630 × 880 master has 30-unit corners and at least 30 units of content clearance. CSS sizes cards independently of the perspective applied to the book. Hinges, bending, highlights and shadows are visual approximations.

## Collection and compatibility

| Set | Pages | Contents |
| --- | ---: | --- |
| Standard | 6 | 52 existing IDs, two unassigned pockets |
| Pilot | 12 | 52 standard and 48 additional existing IDs, eight unassigned pockets |
| Concept | 17 | 100 existing IDs plus 51 fictional Saturday postcards, two commemorative inserts |

The 51 captions form a short story in number order. The postcards use reserved demo IDs from `demo_101` through `demo_151`. The two noninteractive inserts on page 17 never count as discoveries. These are design studies. No production Buddies or gameplay effects are added.

The [local manifest](catalog.js) preserves catalogue IDs, explicit numbers, pinball descriptions, upgrades and the three alternate Pilot triggers. Standard art comes from the existing Rumble Party folder. The 48 additional images follow the [local Pilot agreement](../../docs/BUDDY_PILOT.md#local-portraits) and may be absent on another machine. Missing portraits receive placeholders. No source artwork is copied or downloaded.

The binder reads the optional [artist catalogue](../buddy_cards/catalog.js) by permanent ID before building its own catalogue. It accepts a conflict-free numbering map and uses the artist's trial game values, flavor text and crop metadata. A missing sibling script can produce a local file warning in developer tools. Browsing and inspection still work. The separate [Buddy Clash](../buddy_clash/index.html) tables tune their own game properties. Their starter identities and printed numbers agree. The binder never transfers progression or launches a match automatically.

### Buddy Cards V1

A shared record contains `schemaVersion: 1`, `id`, `number`, `name`, `rarity`, `finish`, `art`, `level`, `pinballText`, `flavorText` and `game`. Art is a browser-resolvable URL or null. Use Common, Rare, Epic or Legendary and one of `standard`, `metallic`, `holographic`, `full_art`, `secret`. The game fields are integer strength 1–5, type Speed, Fly or Power, nullable abilityId and abilityText. Game values are independent of rarity, finish and pinball effects.

Only the inspected Buddy mounts the full [artist kit](../buddy_cards/kit.js). The binder supplies tilt so mouse, touch and gamepad share the same light. A single lightweight print substitutes for missing kit files, deliberate fallback previews and fictional postcards. Sleeve reflections remain a separate layer.

This example runs in the binder page with its classic scripts and styles loaded. The caller owns the host.

```js
const host = document.createElement('div')
host.style.width = '252px'
document.body.append(host)
const renderer = window.BuddyCardsV1 || window.BinderFallback
const card = BinderCatalog.cards.find(c => c.id === 'froggy')
const view = renderer.mount(host, { ...card, finish: 'holographic' }, {
  view: 'collection', interactive: false, reducedMotion: false
})
view.setTilt(0.35, -0.2)
// Release the old view before switching to 'play' or a universal 'back'.
view.destroy()
const back = renderer.mount(host, null, { view: 'back', interactive: false })
back.destroy()
host.remove()
```

Discovery levels, placements, favorites and preferred finishes live outside the shared record. The binder uses the browser key `spinball.buddyBinder.v1`. File storage availability varies with browser and path. Export before moving the folder or clearing browser data.

**Import JSON** accepts an explicit local copy of a version 1 Compendium snapshot, for example `{"version":1,"levels":{"chao":2,"froggy":1},"latest":"froggy"}`. Known IDs are retained and levels are capped to the catalogue maximum. A Pilot-only ID selects the Pilot pool. For an early Pilot snapshot with only standard IDs, select 100 before importing. The binder ignores retired IDs, rejects invalid levels and refuses a nonempty snapshot containing no known IDs. It never searches for or writes game files.

## Verification and performance

Run from the repository root with Node 22+ and local Chrome. Set `CHROME` to an alternate Chromium executable if needed.

```powershell
node experiments/buddy_binder/check_catalog.mjs
node experiments/buddy_binder/check.mjs
node experiments/buddy_binder/check.mjs --preview
```

The catalogue check compares IDs, rarity, first-level text, upgrades and Pilot rules against project data, then checks available sibling manifests. The browser check uses a disposable profile and one headless tab. It exercises navigation, partial pages, the last trade, inspection, favorite persistence, custom swaps, sticker changes, saved looks, JSON round trips, malformed input, snapshot isolation, responsive sizing, simulated shoulder-button debounce and fallback with both artist scripts blocked. The optional preview writes four local captures to the ignored `review/` folder.

In a local 1366 × 850 headless Chrome run, a settled full spread had 18 static prints, 291 descendants of the book and zero full renderer instances. Constructing the nine spreads of the 151-slot set in sequence took about 15–17 ms of synchronous JavaScript in reduced mode. This measures DOM construction only. Painting, image decoding, GPU cost and frame timing need separate measurement. The active turn briefly retains the outgoing sheets. The overview creates static thumbnails only while open. A connected controller activates polling, which stops when the document is hidden. There is no ambient animation loop.

For hands-on review, check physical controller mapping and repeat feel, the last few degrees of the page turn, and foil legibility on the target display. Recheck the sibling contracts when either workshop changes its catalogue or renderer. The headless tests do not establish controller hardware compatibility or visual timing on every device.
