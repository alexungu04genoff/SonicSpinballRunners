# Pocket Treasures · Buddy Cards V1

Open [index.html](index.html) directly in a modern desktop browser. The workshop uses local classic scripts and SVG. It needs no server, package installation, network access, Godot process or game profile.

Start with **Chao**, No. 008. Keep the Common tier, select **Holographic** and move slowly across the print. Try the same light on **Moon Archive** with Metallic Merlina. **Open pack** presents five predetermined prints. The last one is a holographic Common. The demonstration awards nothing.

## Working at the desk

- **Studio** starts with 12 featured Buddies at the front of the shelf. Filter by pool, tier or number. Search by name, ID or number. The small diamonds use the Compendium colors. Left and right change Buddy. **F** flips a print.
- **Design** changes family and finish separately. A rarity override changes the printed badge only. Choose a back to turn over the card. Hover or drag to tilt. The circular arrow rotates the print in quarter turns. Adjust the lamp angle and foil intensity separately. Auto tilt pauses under the pointer, off screen, in a hidden tab or under a dialog. Reduced motion keeps direct control of the light and disables automatic movement and perspective changes.
- **Details** separates the catalogue tier, source game, upgrade text and any alternate Pilot rules from the workshop's sample game ability and original flavor line. Empty collector records illustrate possible future fields. The workshop never reads player statistics or writes discoveries.
- **Compare** pairs two families or compares a standard print with the selected premium edition. Selecting Standard uses Holographic as the comparison. Backs shows three universal designs. **Play** in Studio includes width presets. The single card scales down to fit a smaller viewport.
- **Hand** fans five play prints. Hover or focus to raise a card, click to inspect. A wide preset can scroll horizontally. With fewer than five matches the hand uses the full shelf. **Binder** pages the filtered shelf in groups of nine. Use the expand button or open a sleeve for edge-to-edge inspection. Escape returns to the desk.
- **Favorite** marks the current combination. **Notes** stores a revision for that exact combination, including the lamp settings. The heart opens saved designs. The file button imports or exports JSON. Import merges by design and updates identical combinations. Validation happens before merging. Notes are plain text. Browser storage under `buddy-cards.review.v1` depends on local file permissions and location. Export a copy before moving the folder or clearing browser data.

## Art direction

| Family | Distinguishing print details | Suggested use |
| --- | --- | --- |
| Star Circuit | Sloped enamel banners, a gold loop, starbursts and a race flag | Lead collection design. Chao with Starlight foil has the clearest silhouette. |
| Sun Coast | Painted islands, clouds, palms and a round cancellation stamp | Standard Froggy. Save the flower and extra foliage for Full art. |
| Bit Shift | Oversized screen-printed numeral, diagonal inks and a white rule box | Competitive play. Try metallic Dreamcast and the five-card fan. |
| Moon Archive | Gilded arch, crescent, engraved corners and a serif title | Metallic or Secret. Try Merlina at low intensity. |
| Airwave | Translucent lens, punched grille and a frosted blue display | Wide machines and objects. Try Tornado with circular diffraction. |

**Orbit** is the fixed concealed back. **Circuit** and **Sunburst** are inspection studies. A universal back prevents an opponent inferring a collectible finish from a face-down card.

The paper grain comes from one small, deterministic texture. Metallic prints use a directional gradient across selected borders, lettering and accents. Holographic prints combine a broad color response, two masked patterns with independent groove directions and a moving white reflection. The foil sits behind the opaque portrait and the rules. Full art extends the illustration through the frame with family-specific foreground elements. Secret uses an EX prefix on the original number and an engraved Eclipse field. Tilt toward the right under the default lamp to find a reference to the first pack.

These are screen studies. Physical printing would need the chosen printer's bleed, color proof, foil separations and clearance for artwork. A possible future cosmetic progression would award Standard on discovery, Metallic after a win, Holographic after repeat wins and Full art for a Buddy-specific feat. Leave Secret for a special collection memory. There are no unlock rules here.

## Shared renderer

[example.html](example.html) exercises a contract-only record, the original missing-art mark and a concealed back. From a sibling experiment, load the classic scripts before mounting.

```html
<div id="print" style="width:189px"></div>
<script src="../buddy_cards/catalog.js"></script>
<script src="../buddy_cards/kit.js"></script>
<script>
  const buddy = BuddyCatalog.find(card => card.id === "chao")
  const print = BuddyCardsV1.mount(document.querySelector("#print"),
    { ...buddy, finish: "holographic" },
    { view: "play", interactive: false, reducedMotion: false })
  print.setTilt(0.35, -0.1)
  // Call print.destroy() before replacing the print or removing its host.
</script>
```

`kit.js` does not depend on the catalogue, workshop CSS or other experiments. Preserve its adjacent `backs/` folder. Back URLs resolve from the script. Supply a browser-resolvable `art` URL or `null`. Relative portrait URLs resolve against the consuming page. `catalog.js` resolves its own artwork to absolute URLs when loaded. Never store those local paths in shared decisions.

The host sets the width. The complete portrait print, including the border, scales at 63:88. Its 630 × 880 coordinate space represents 63 × 88 mm with a 30-unit corner radius and 30-unit content margin. SVG definitions and styling live inside an individual shadow root. `destroy()` removes only the mounted element and releases listeners, frame callbacks and observers.

- `view` accepts `collection` (default), `play` or `back`. The play index always uses `game.strength` and `game.type`, with the supplied `game.abilityText` on the rule panel. The runtime can replace the entire `game` object on a copy. For a concealed print pass `null` as the card with `{view:"back"}`. The renderer never reads any card field in that view.
- `interactive` and `reducedMotion` default to false. The operating system's reduced-motion preference also takes precedence. `setTilt(x,y)` clamps each axis to −1 through 1.
- Optional workshop controls include `family`, `pattern`, `light` (degrees), `intensity` (0–1), `rotation` (pointer orientation), `thumbnail` and `autoTilt`. See `BuddyCardsV1.families`, `.patterns`, `.finishes` and `.tiers` for identifiers. `setLighting(degrees,intensity)` updates a mounted print in place. `pause(true)` suspends automatic inspection. `previewBack(host, design, options)` is reserved for comparing back designs outside gameplay.

### Catalogue

The explicit manifest in [catalog.js](catalog.js) preserves the standard Compendium's 001–052, then assigns 053–100 to the 48 Pilot additions. Always join on the existing catalogue `id`. Add a new ID with a fresh number for each future entry, including any expansion through 151. Never renumber when filtering, reordering or changing tiers. The full Pilot roster includes the original 52. Its Cheese, Cubot and Picky overrides appear separately in Details.

Each record carries `schemaVersion: 1`, `id`, `number`, `name`, `rarity`, `finish`, `art`, `level`, `pinballText`, `flavorText` and `game`. Rarity uses Common, Rare, Epic or Legendary. Finish accepts `standard`, `metallic`, `holographic`, `full_art` or `secret`. The experimental `game` contains integer `strength` 1–5, `type` Speed, Fly or Power, nullable `abilityId` and `abilityText`. Sample values were authored independently of rarity, finish and pinball behavior. Buddy Clash can supply its own tuning.

Extra inspection fields are `pool`, `origin`, `maxLevel`, `upgrade`, `pilotText` and `pilotUpgrade`. Optional `accent` and `crop` help fit the supplied artwork. Crop stores the visible rectangle's x, y, width, height followed by original image width and height. The renderer leaves source pixels intact. The Pilot portraits stay local under the existing [Pilot agreement](../../docs/BUDDY_PILOT.md#local-portraits). Missing or failed artwork gets the same clearly labeled **Art pending** seal. No portrait files are distributed by this experiment.

### Verification

Run `node experiments/buddy_cards/check_catalog.mjs` from the repository root. It compares all 100 records against the GDScript dictionaries, Pilot data and available source hashes. Open [check.html](check.html) for the lightweight browser checks of text margins, aspect ratio, hidden identities, foil responses, fallback, reduced motion and teardown. Text metrics target the Windows font stack. Recheck typography on a different platform.

For a quick visual review, inspect Echidna Tribe Knuckles Chao for name length, Tornado 2 for pinball text, RC Spaceship for width and Basket Chao for height. Check both ends of a drag and the 126 px hand.

### Design references

The upper-left play index and the stress cases follow [Matt Paquette's card framework guidance](https://www.mattpaquette.com/design-blog/2018/7/9/tabletop-graphic-design-card-framworks-101). Grouping, scale and contrast draw on [Nielsen Norman Group's visual hierarchy guide](https://www.nngroup.com/articles/visual-hierarchy-ux-definition/). Broad borders and separate finishing treatments reflect [The Game Crafter's trim guidance](https://help.thegamecrafter.com/article/39-templates) and [MakePlayingCards' spot foil options](https://www.makeplayingcards.com/design/custom-tcg-cards.html). The changing color response is a stylized approximation inspired by [Edmund Optics' explanation of diffraction gratings](https://www.edmundoptics.com/knowledge-center/application-notes/optics/all-about-diffraction-gratings/).
