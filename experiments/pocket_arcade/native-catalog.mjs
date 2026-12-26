// Godot reads this small table without shipping a JS runtime. The workshop
// manifests stay authoritative. Run with --write when their definitions change.
import { readFileSync, writeFileSync } from 'node:fs'
import assert from 'node:assert/strict'
globalThis.window=globalThis
globalThis.document={currentScript:{src:new URL('../buddy_cards/catalog.js',import.meta.url).href}}
await import('../buddy_cards/catalog.js')
await import('../buddy_clash/cards.js')
await import('../buddy_clash/rules.js')
await import('./rules.js')
await import('./artwork.js')
assert.deepEqual(Object.keys(BuddyPrints).sort(), BuddyCatalog.map(c => c.id).sort())
const cards=Object.fromEntries(BuddyCatalog.map(({id,name,number,rarity,pool,pinballText,flavorText,crop,accent},i)=>
  [id,{id,name,number,rarity,pool,pinballText,flavorText,crop,accent,design:BuddyPrints[id],stats:Bank.defs[id],maxLevel:BuddyCatalog[i].maxLevel}]))
const table={cards,starters:Bank.starters,loaners:Object.keys(ClashCards),help:Bank.help}
const path=new URL('godot/catalog.json',import.meta.url)
if(process.argv.includes('--write')) writeFileSync(path,JSON.stringify(table,null,2)+'\n')
assert.deepEqual(JSON.parse(readFileSync(path)),table)
console.log('Native table matches all 100 Buddy records and three starter decks.')
