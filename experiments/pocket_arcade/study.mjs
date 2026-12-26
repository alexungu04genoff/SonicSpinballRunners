// Run with Node. The inputs are local workshop scripts and fixed seeds only.
import assert from 'node:assert/strict'
globalThis.window = globalThis
globalThis.document = { currentScript: { src: new URL('../buddy_cards/catalog.js', import.meta.url).href } }
await import('../buddy_cards/catalog.js')
await import('../buddy_clash/cards.js')
await import('../buddy_clash/rules.js')
await import('./rules.js')

const { defs, starters, create, preview, apply, moves, view, bot } = Bank
const decks = starters.map(d => d.ids)
const styles = ['casual', 'aggressive', 'defensive', 'trickster']
const play = (hand, lane) => ({ kind: 'play', hand, lane })
const shot = (from, lane) => ({ kind: 'shot', from, lane })
const end = { kind: 'end' }
const setup = scenario => create(decks[0], decks[1], 'lab', scenario)

assert.equal(Object.keys(defs).length, 100)
assert.equal(new Set(decks.flat()).size, Object.keys(ClashCards).length)
for (const ids of decks) {
  assert.equal(new Set(ids).size, 12)
  assert(ids.every(id => ClashCards[id]))
}
for (const { id } of BuddyCatalog) {
  const d = defs[id]
  assert(d.ability && d.text && d.atk > 0 && d.hp > 0 && d.cost >= 1 && d.cost <= 5)
  const s = setup('try:' + id)
  const [p] = s.players
  assert(apply(s, play(0, 1)))
  assert.equal(p.energy, 5 - d.cost)
  assert.equal(p.board[1].id, id)
  assert.equal(p.board[1].ready, d.ability === 'Haste')
  if (d.ability === 'Rescue') assert.equal(p.rings, 11)
  if (d.ability === 'Cover') assert(p.board[0].shield)
  if (d.ability === 'Scout') assert.equal(p.hand.length, 4)
  if (d.ability === 'Center') assert.equal(p.board[1].hp, d.hp + 1)
}
assert.throws(() => create([], decks[1], 0))
assert.throws(() => create(Array(12).fill('unknown'), decks[1], 0))
const s = setup('banks')
const before = structuredClone(s)
for (const invalid of [null, {}, play(0, 1), play(1, -1), play(2, 3), shot(0, 2),
  shot(0, '0'), shot(-1, 0), shot(1.5, 1), shot(0, NaN), { kind: 'skip' }]) {
  assert.equal(preview(s, invalid), null)
  assert.equal(apply(s, invalid), null)
}
assert.deepEqual(s, before)
assert.equal(apply(s, shot(0, 1)).damage, 5) // Orbot banks through Cheese.
assert.equal(s.players[1].rings, 7)
assert.equal(apply(s, shot(0, 0)), null)
assert.equal(apply(s, shot(1, 0)).damage, 0) // Spent Orbot is still a relay.
assert.equal(s.players[1].board[0].shield, false)
const opening = setup()
assert.deepEqual(opening, setup())
assert(opening.players.every(p => p.hand.length === 4 && p.hand.some(id => defs[id].cost === 1)))
opening.players[0].hand = ['koco', 'chao']
assert.equal(apply(opening, play(0, 0)), null)
assert.equal(apply(opening, play(-1, 1)), null)
assert(apply(opening, play(1, 1)))
assert.equal(apply(opening, shot(1, 1)), null)
apply(opening, end)
assert.equal(opening.players[1].energy, 2)
apply(opening, end)
assert.equal(opening.players[0].hand.length, 2)
assert.equal(apply(opening, shot(1, 0)), null)
assert(apply(opening, shot(1, 1)))
const privacy = view(opening)
opening.players[1].hand.fill('unknown')
for (const p of opening.players) p.deck.fill('unknown')
assert.deepEqual(privacy, view(opening))
assert(!JSON.stringify(privacy).includes('unknown'))
for (const p of privacy.players) assert(!('deck' in p))
assert.deepEqual(privacy.players[1].hand, [])
const tied = setup()
for (let i = 0; i < 24; i++) assert(apply(tied, end))
assert.equal(tied.winner, -1)
assert.equal(apply(tied, end), null)
assert.deepEqual(moves(tied), [])

// Count plays that used a skill at least once, and actual Ring damage per play.
// Neither statistic isolates causation or accounts for support and interception.
const records = Object.fromEntries(Object.keys(ClashCards).map(id => [id, { plays: 0, used: 0, hits: 0 }]))
const used = new WeakSet(), entered = new WeakMap()
function credit(b) {
  if (used.has(b)) return
  used.add(b)
  records[b.id].used++
}
function act(state, move) {
  const { active, turn, players } = state
  const { kind, lane, from } = move
  const p = players[active], q = players[1 - active]
  const target = q.board[lane]
  const rings = p.rings, rivalRings = q.rings, inDeck = p.deck.length
  const shields = p.board.filter(b => b?.shield).length
  const outcome = preview(state, move)
  assert(outcome)
  assert.deepEqual(apply(state, move), outcome)
  if (kind === 'play') {
    const b = p.board[lane], d = defs[b.id]
    records[b.id].plays++
    entered.set(b, turn)
    if (p.rings > rings || inDeck > p.deck.length || b.hp > d.hp ||
        (d.ability === 'Cover' && p.board.filter(x => x?.shield).length > shields)) credit(b)
  }
  if (kind === 'shot') {
    const b = p.board[from], d = defs[b.id]
    if (entered.get(b) === turn) credit(b)
    if (!outcome.damage && defs[target.id].ability === 'Shield') credit(target)
    const relay = outcome.bank && defs[p.board[lane].id].ability === 'Bounce Assist'
    if (relay && outcome.damage) credit(p.board[lane])
    if (outcome.damage > d.atk + Number(outcome.bank) + Number(relay)) credit(b)
    if (outcome.direct) records[b.id].hits += rivalRings - q.rings
  }
  return outcome
}

let games = 0, draws = 0, turns = 0, caps = 0, first = 0, shots = 0, banks = 0
const stats = () => ({ games: 0, wins: 0 })
const byDeck = decks.map(stats)
const byStyle = Object.fromEntries([...styles, 'random'].map(key => [key, stats()]))
function run(a, b, seed, left, right) {
  const state = create(decks[a], decks[b], seed)
  const rivals = [left, right]
  const rng = ['left', 'right'].map(side => Clash.random(side + '/' + seed))
  // At most three placements, three shots and one end action per turn.
  for (let i = 0; i < 24 * 7 && state.winner === null; i++) {
    const seat = state.active
    const m = bot(view(state), rivals[seat], rng[seat])
    const outcome = act(state, m)
    if (m.kind === 'shot') { shots++; banks += Number(outcome.bank) }
  }
  const { turn, winner } = state
  assert([-1, 0, 1].includes(winner), 'Unfinished match')
  games++
  turns += turn
  caps += Number(turn === 24)
  draws += Number(winner === -1)
  const score = seat => winner === -1 ? .5 : Number(winner === seat)
  first += score(0)
  for (const seat of [0, 1]) {
    const deck = byDeck[seat ? b : a]
    deck.games++
    deck.wins += score(seat)
    if (left !== right) {
      const style = byStyle[rivals[seat]]
      style.games++
      style.wins += score(seat)
    }
  }
}
// All ordered starter pairs. Rotate both seats through every matchup.
for (const a of decks.keys()) for (const b of decks.keys()) {
  for (let i = 0; i < 8; i++) {
    const seed = 'garden/' + a + '/' + b + '/' + i
    for (const style of styles) run(a, b, seed, style, style)
    const rival = styles[i % styles.length]
    if (i < 4) run(a, b, seed, rival, 'random')
    else run(a, b, seed, 'random', rival)
  }
}
const percent = (n, d) => (100 * n / d).toFixed(1) + '%'
const result = x => percent(x.wins, x.games)
console.log('Bumper Shot checks passed.', games, 'games,', (turns / games).toFixed(2), 'turns per game.')
console.log('Opener', percent(first, games), '· banks', percent(banks, shots), '· draws', draws, '· reached turn 24', caps)
console.log('Deck shares', starters.map((d, i) => [d.name, result(byDeck[i])]))
console.log('Cross-style shares (each rival vs random)', Object.entries(byStyle).map(([k, v]) => [k, result(v)]))
console.table(Object.entries(records).sort(([, a], [, b]) => b.hits / b.plays - a.hits / a.plays)
  .map(([id, r]) => ({ id, plays: r.plays, 'Rings per play': (r.hits / r.plays).toFixed(2),
    skill: defs[id].ability, 'used per play': percent(r.used, r.plays) })))
