// Run with Node. Reads only repository data, never a player file.
import assert from "node:assert/strict";
import { existsSync, readFileSync } from "node:fs";
import { runInNewContext } from "node:vm";

const root = new URL("../../", import.meta.url);
const read = path => readFileSync(new URL(path, root), "utf8");
const json = path => JSON.parse(read(path));
function load(path, buddyCards) {
  const src = new URL(path, import.meta.url).href;
  const window = { BuddyCatalog: buddyCards };
  runInNewContext(read(src), { window, URL, document: { currentScript: { src } } });
  return structuredClone(window.BinderCatalog ?? window.BuddyCatalog);
}

// Only parse the literal dictionaries used by this catalogue.
function dictionary(text, key) {
  const lines = text.split("const " + key + " := ")[1].split(/\r?\n/);
  const end = lines[0].endsWith("}") ? 0 : lines.indexOf("}");
  return JSON.parse(lines.slice(0, end + 1).join("\n").replace(/^\s*#.*$/gm, "").replace(/,\s*\}/g, "}"));
}
const source = read("scripts/prototype/buddy_catalog.gd");
const base = dictionary(source, "BASE_ENTRIES");
const rarity = { ...dictionary(source, "SOURCE_RARITIES"), ...dictionary(source, "GAMEPLAY_OVERRIDES") };
const rules = dictionary(read("scripts/prototype/buddy_pilot.gd"), "BOARD_RULES");
const pilot = json("assets/ui/buddies/pilot/sources.json");
const { cards, standard } = load("catalog.js");
assert.deepEqual(standard.slice().sort(), Object.keys(base).sort());
assert.equal(standard.length, 52);
assert.equal(new Set(cards.map(card => card.id)).size, 151);
assert.deepEqual(cards.map(card => card.number), Array.from({ length: 151 }, (_, i) => i + 1));
const tiers = Object.keys(dictionary(source, "DRAW_WEIGHTS"));
const numbers = tiers.flatMap(tier => Object.keys(base).filter(id => rarity[id] === tier));
assert.deepEqual(standard, numbers, "Original Compendium numbering changed");
for (const row of json("docs/buddy_100_candidates.json").candidates) {
  const id = row.id === "christmas_yeti" ? "holiday_omochao" : row.id;
  base[id] = { name: pilot[id].buddy, max_level: row.max_level, descriptions: [row.level_1, row.level_2] };
  rarity[id] = row.gameplay_rarity;
}
assert.deepEqual(cards.slice(0, 100).map(card => card.id).sort(), Object.keys(base).sort());
let portraits = 0;
for (const card of cards) {
  const { id, number, game, pool } = card;
  assert.equal(card.schemaVersion, 1, id);
  assert.ok(tiers.includes(card.rarity), id);
  assert.ok(["Speed", "Power", "Fly"].includes(game.type), id);
  assert.ok(Number.isInteger(game.strength) && game.strength >= 1 && game.strength <= 5, id);
  if (number > 100) {
    assert.equal(id, "demo_" + number);
    assert.equal(pool, "demo");
    assert.equal(card.art, null);
    continue;
  }
  const entry = base[id];
  assert.equal(card.name, entry.name, id);
  assert.equal(card.rarity, rarity[id], id);
  assert.equal(card.maxLevel, entry.max_level, id);
  assert.equal(card.pinballText, entry.descriptions[0], id);
  assert.equal(card.upgrade, entry.max_level === 2 ? entry.descriptions[1] : null, id);
  assert.equal(card.pilotText, rules[id]?.descriptions[0] ?? null, id);
  assert.equal(card.pilotUpgrade, rules[id]?.descriptions[1] ?? null, id);
  const folder = standard.includes(id) ? "rumble_party" : "pilot";
  assert.equal(card.art, new URL("assets/ui/buddies/" + folder + "/" + id + ".png", root).href);
  if (existsSync(new URL(card.art))) portraits++;
  else assert.equal(pool, "pilot", "Missing portrait for " + id);
}

// A reordering must preserve identity. A conflicting partial update cannot
// take two IDs to the same pocket number.
const [one, two] = cards;
const swapped = load("catalog.js", [{ ...one, number: 2 }, { ...two, number: 1 }]);
assert.deepEqual(swapped.cards.slice(0, 2).map(c => c.id), [two.id, one.id]);
assert.deepEqual(load("catalog.js", [{ ...one, number: 2 }]).cards, cards);
const artistPath = "../buddy_cards/catalog.js";
if (existsSync(new URL(artistPath, import.meta.url))) {
  const artist = load(artistPath);
  const joined = load("catalog.js", artist.slice().reverse());
  for (const card of artist) {
    const local = joined.cards.find(c => c.id === card.id);
    if (!local) continue;
    assert.equal(local.number, card.number, card.id);
    assert.deepEqual(local.game, card.game, card.id);
  }
  console.log("Artist manifest matched by ID.");
}
console.log("52 standard, 48 Pilot, 51 demo postcards. Local portraits:", portraits);

const clash = "../buddy_clash/cards.js";
if (existsSync(new URL(clash, import.meta.url))) {
  const context = { URL, document: { currentScript: {src: new URL(clash, import.meta.url).href} } };
  runInNewContext(read(context.document.currentScript.src), context);
  const starters = Object.values(context.ClashCards);
  for (const starter of starters) {
    const local = cards.find(c => c.id === starter.id);
    for (const field of ["number", "name", "rarity", "art", "pinballText"]) {
      assert.equal(local[field], starter[field], starter.id + " " + field);
    }
  }
  console.log("Buddy Clash starters matched by ID:", starters.length);
}
