// Verify the offline snapshot against the project data without running Godot.
import assert from "node:assert/strict";
import { createHash } from "node:crypto";
import { existsSync, readFileSync } from "node:fs";
import { runInNewContext } from "node:vm";

const root = new URL("../../", import.meta.url);
const read = path => readFileSync(new URL(path, root), "utf8");
const json = path => JSON.parse(read(path));
const script = new URL("./catalog.js", import.meta.url);
const window = {};
runInNewContext(readFileSync(script, "utf8"), {
  window, URL, document: { currentScript: { src: script.href } }
});
const cards = structuredClone(window.BuddyCatalog);

// These specific GDScript dictionaries contain JSON literals with comments
// and trailing commas. Fail on syntax changes instead of executing GDScript.
function dictionary(source, name) {
  const start = "const " + name + " := ";
  const block = source.split(start)[1].split(/^\}/m)[0] + "}";
  return JSON.parse(block.replace(/^\s*#.*$/gm, "").replace(/,\s*}/g, "}"));
}

const source = read("scripts/prototype/buddy_catalog.gd");
const overrides = dictionary(read("scripts/prototype/buddy_pilot.gd"), "BOARD_RULES");
const entries = dictionary(source, "BASE_ENTRIES");
const rarity = { ...dictionary(source, "SOURCE_RARITIES"), ...dictionary(source, "GAMEPLAY_OVERRIDES") };
// Standard numbers follow the original Compendium. Report drift for a human
// decision if a future balance change reorders tiers. Never renumber on load.
const compendium = ["Common", "Rare", "Epic", "Legendary"].flatMap(tier =>
  Object.keys(entries).filter(id => rarity[id] === tier));
for (const [index, id] of compendium.entries()) {
  assert.equal(cards.find(card => card.id === id)?.number, index + 1, id);
}
const pilot = json("assets/ui/buddies/pilot/sources.json");
const standard = json("assets/ui/buddies/rumble_party/sources.json");
for (const row of json("docs/buddy_100_candidates.json").candidates) {
  const id = row.id === "christmas_yeti" ? "holiday_omochao" : row.id;
  assert.ok(!entries[id] && pilot[id], id);
  entries[id] = { name: pilot[id].buddy, max_level: row.max_level, descriptions: [row.level_1, row.level_2] };
  rarity[id] = row.gameplay_rarity;
}

assert.deepEqual(cards.map(c => c.id).sort(), Object.keys(entries).sort());
assert.equal(new Set(cards.map(c => c.number)).size, cards.length);
let local = 0;
for (const card of cards) {
  const { id, number, game, art, crop } = card;
  const item = entries[id];
  const isPilot = Object.hasOwn(pilot, id);
  assert.equal(card.schemaVersion, 1, id);
  assert.ok(Number.isInteger(number) && number > 0, id);
  assert.equal(card.name, item.name, id);
  assert.equal(card.pool, isPilot ? "pilot" : "standard", id);
  assert.equal(card.rarity, rarity[id], id);
  assert.equal(card.finish, "standard", id);
  assert.equal(card.level, 1, id);
  assert.equal(card.maxLevel, item.max_level, id);
  assert.equal(card.pinballText, item.descriptions[0], id);
  assert.equal(card.upgrade, item.max_level === 2 ? item.descriptions[1] : null, id);
  assert.equal(card.pilotText, overrides[id]?.descriptions[0] ?? null, id);
  assert.equal(card.pilotUpgrade, overrides[id]?.descriptions[1] ?? null, id);
  assert.ok(["Speed", "Fly", "Power"].includes(game.type), id);
  assert.ok(Number.isInteger(game.strength) && game.strength >= 1 && game.strength <= 5, id);
  assert.ok(game.abilityId && game.abilityText && card.flavorText, id);
  assert.match(card.accent, /^#[0-9a-f]{6}$/i, id);
  const [x, y, w, h, iw, ih] = crop;
  assert.ok(x >= 0 && y >= 0 && w > 0 && h > 0 && x + w <= iw && y + h <= ih, id);
  const folder = isPilot ? "pilot" : "rumble_party";
  const path = new URL(`assets/ui/buddies/${folder}/${id}.png`, root);
  assert.equal(art, path.href, id);
  if (isPilot && !existsSync(path)) continue; // Optional local archive.
  const png = readFileSync(path);
  assert.equal(png.readUInt32BE(16), iw, id);
  assert.equal(png.readUInt32BE(20), ih, id);
  const metadata = isPilot ? pilot[id] : standard[id];
  assert.equal(createHash("sha256").update(png).digest("hex"), metadata.sha256, id);
  local++;
}
console.log(`${cards.length} cards match the project. Verified ${local} portraits. ${cards.length - local} Pilot portraits absent.`);
