// Run with node check.mjs. No browser, saves, rendering or network required.
import assert from 'node:assert/strict'
import { existsSync } from 'node:fs'
import './cards.js'
import './rules.js'
import './pals-ai.js'
import './guide.js'
import './journal.js'

const { ids, card, types, type, strength, create, view, moves, step, random, pick, rounds,
  formation, shot, basket, power, place } = Clash
const modes = Object.keys(rounds)
const seeds = 256

// Check the starter pool and every strength / Type combination the dealer needs.
assert.equal(new Set(ids.map(id => ClashCards[id].number)).size, ids.length)
for (const id of ids) {
  const c = ClashCards[id]
  assert.equal(id, c.id)
  assert(existsSync(new URL(c.art, import.meta.url)), 'Missing portrait ' + id)
  assert.equal(c.schemaVersion, 1)
  assert(['Common', 'Rare', 'Epic', 'Legendary'].includes(c.rarity))
}
for (const t of types) {
  assert.deepEqual(ids.filter(id => type(id) === t).map(strength).sort(), [1, 2, 3, 3, 4, 5])
}
const exported = structuredClone(Journal.data)
exported.favorite = 'panic'
exported.reviews.panic.notes = 'One more round?'
exported.reviews.panic.ratings[0] = 4
exported.history.push({ mode: 'rush', pal: 'pip', perks: false, seed: 'garden', scores: [1, 2], date: 1 })
assert.deepEqual(Journal.parse(JSON.stringify(exported)), exported)
exported.reviews.panic.ratings[0] = 6
assert.throws(() => Journal.parse(JSON.stringify(exported)))
assert.equal(Journal.data.favorite, null)
for (const mode of modes) {
  for (const id of Object.keys(Clash.skills[mode])) {
    assert(card(id, mode, true).game.abilityText)
    assert.equal(card(id, mode, false).game.abilityId, null)
  }
  // Neither hidden cards nor upcoming draws may affect the bot's input or choice.
  const s = create(mode, 'privacy')
  const p = s.turn ?? 1
  const shown = structuredClone(view(s, p))
  s.hands[1 - p] = ['secret']
  s.draw = s.deck = s.balls = s.seats = ['secret']
  const after = view(s, p)
  assert.deepEqual(after, shown)
  for (const key of ['hands', 'draw', 'deck', 'balls', 'seats', 'seed']) assert(!(key in after))
  for (const pal of ['moss', 'poppy', 'pip']) {
    assert.deepEqual(chooseMove(after, pal, random(1)), chooseMove(shown, pal, random(1)))
  }
  assert.deepEqual(after, view(create(mode, 'privacy'), p))
}

function duel(mode, a, b, opts = {}) {
  const s = Object.assign(create(mode, 'example'), { hands: [[a], [b]], favors: ['Speed'] }, opts)
  return step(s, { id: a }, b ? { id: b } : { grab: true }).delta
}
// A 1-strength Common can beat a Legendary. Froggy can also break a 5:5 tie.
assert.deepEqual(duel('rush', 'chao', 'master_king_koco'), [1, 0])
assert.deepEqual(duel('rush', 'froggy', 'koco'), [1, 0])
assert.deepEqual(duel('rush', 'froggy', 'koco', { perks: false }), [1, 1])
assert.deepEqual(duel('rush', 'chip', 'ricky', { n: 2 }), [1, 3])
assert.equal(power({ n: 4, favors: [], perks: true }, 'master_king_koco'), 4)
assert(!moves(view(create('heist', 1), 0)).some(m => m.grab))
assert.deepEqual(duel('heist', 'orbot', null, { pot: 6 }), [4, 6])
assert.deepEqual(duel('heist', 'chip', 'flicky', { pot: 8 }), [2, 0])
assert.deepEqual(duel('heist', 'koco', 'flicky'), [5, 5])
assert.deepEqual(duel('heist', 'koco', 'chao'), [1, 0])
const vault = create('heist', 7)
vault.hands = [['chao'], ['cyan_wisp']]
step(vault, { id: 'chao' }, { id: 'cyan_wisp' })
assert.deepEqual(view(vault, 1).last, ['chao', 'cyan_wisp'])
assert.deepEqual(step(vault, { grab: true }, { grab: true }).delta, [3, 0])
assert.equal(vault.pot, 0)

const row = { row: types, perks: true }
assert.equal(formation(row, ['orbot', 'cheese', 'chocola']), 7 + 6 + 4 + 3)
assert.equal(formation(row, ['orbot', 'chao', 'froggy']), 6 + 2 + 4 + 2)
assert.equal(formation(row, ['orbot', 'chip', 'cubot']), 5 + 6 + 4 + 2)
const lane = { ball: 0, dark: [5], points: [1, 1, 2, 2, 3, 3], colors: types, perks: true }
assert.deepEqual(shot(lane, { id: 'chip', dir: -1 }), { target: 5, drain: true, value: -2 })
assert.equal(shot(lane, { id: 'chao', dir: 1 }).value, 3)
const tray = { tray: ['orbot', 'chao', 'chip'], p: 0, perks: true,
  meals: [['dreamcast', 'ricky', 'cheese', 'flicky'], []] }
assert.equal(basket(tray, 'orbot', 'single').value, 2 + 3 + 2 + 5)
assert.equal(basket(tray, 'orbot', 'pair').value, 2 + 4 + 10)

// Greedy spends the highest printed strength. Break ties by best seat or shot.
// In Picnic it separates or takes the strongest card. In Heist it always grabs.
function greedy(v, options, rng) {
  if (v.mode === 'heist' && v.pot) return { grab: true }
  if (v.single) {
    const high = Math.max(...v.tray.map(strength))
    return { take: strength(v.single) === high ? 'single' : 'pair' }
  }
  const score = m => strength(m.id) * 100 + (v.mode === 'team' ? place(v, m)
    : v.mode === 'panic' ? shot(v, m).value : 0)
  const max = Math.max(...options.map(score))
  return pick(options.filter(m => score(m) === max), rng)
}

// Probe the incentive to load the vault with a tiny card and then grab.
function bait(v) {
  const hand = [...v.hand].sort((a, b) => strength(a) - strength(b))
  if (!v.pot) return { id: hand[0] }
  return v.pot >= strength(hand.at(-1)) ? { grab: true } : { id: hand.at(-1) }
}

function match(mode, seed, pal, perks = true) {
  const state = create(mode, seed, perks)
  const rng = [random('left/' + seed), random('right/' + seed)]
  function choose(p) {
    const v = view(state, p)
    const options = moves(v)
    assert(options.length && options.every(m => m.grab || m.take || ClashCards[m.id]))
    const bot = p ? 'pip' : pal
    const move = bot === 'bait' ? bait(v) :
      bot === 'greedy' ? greedy(v, options, rng[p]) : chooseMove(v, bot, rng[p])
    assert(options.some(m => m.id === move.id && m.slot === move.slot && m.dir === move.dir &&
      m.take === move.take && m.grab === move.grab))
    return move
  }
  while (!state.done) {
    assert(state.n < rounds[mode])
    if (state.turn === null) {
      const sealed = choose(1)
      step(state, choose(0), sealed)
    } else {
      assert.equal(moves(view(state, 1 - state.turn)).length, 0)
      step(state, choose(state.turn))
    }
    assert(state.scores.every(n => Number.isSafeInteger(n) && n >= 0))
  }
  assert.equal(state.n, rounds[mode])
  for (const p of [0, 1]) assert.equal(moves(view(state, p)).length, 0)
  if (mode === 'picnic') assert.equal(new Set(state.meals.flat()).size, 18)
  if (mode === 'team') assert(state.teams.flat().every(Boolean))
  if (mode === 'rush') assert.equal(state.hands.flat().length, 0)
  return state
}

const rate = x => (x * 100 / seeds).toFixed(1) + '%'
const result = s => Math.sign(s.scores[0] - s.scores[1])
const standard = match('rush', 23, 'pip')
for (const id of ids) ClashCards[id].finish = 'holographic'
assert.deepEqual(match('rush', 23, 'pip'), standard)
for (const id of ids) ClashCards[id].finish = 'standard'
console.log(`${seeds} deals per matchup. Win shares count draws as half. All columns face Pip.`)
console.log('First = opening player in Pip mirrors. Draws and turns also use Pip mirrors.')
console.log('Changed = outcome changed when only player 1 switched from Pip to greedy.')
const report = {}
for (const mode of modes) {
  assert.deepEqual(match(mode, 42, 'pip').log, match(mode, 42, 'pip').log)
  const run = (bot, perks = true) => Array.from({ length: seeds }, (_, i) => match(mode, i, bot, perks))
  const mirror = run('pip')
  const simple = run('greedy')
  if (mode === 'rush') {
    const duels = mirror.flatMap(s => s.log)
    const upsets = duels.filter(e => (strength(e.ids[0]) - strength(e.ids[1])) *
      (e.delta[0] - e.delta[1]) < 0)
    assert(upsets.length > 0)
    console.log('Rush duels paying more to the weaker printed card:', upsets.length, '/', duels.length)
  }
  if (mode === 'panic') {
    const drains = mirror.flatMap(s => s.log).filter(e => e.drain)
    assert(drains.length > 0)
    console.log('Drains per Panic match:', (drains.length / seeds).toFixed(2))
  }
  for (const sign of [-1, 1]) assert(mirror.some(s => result(s) === sign))
  const share = games => rate(games.reduce((sum, s) => sum + (result(s) + 1) / 2, 0))
  if (mode === 'heist') console.log('Heist, lowest on empty then grab at own maximum:', share(run('bait')))
  report[mode] = {
    Turns: mirror.reduce((n, s) => n + s.n, 0) / seeds,
    First: mirror[0].turn === null ? '—' :
      rate(mirror.reduce((n, s) => n + (1 + result(s) * (s.first ? -1 : 1)) / 2, 0)),
    Draws: rate(mirror.filter(s => !result(s)).length),
    Moss: share(run('moss')), Poppy: share(run('poppy')), Pip: share(mirror),
    Greedy: share(simple), 'Greedy (no perks)': share(run('greedy', false)),
    Changed: rate(mirror.filter((s, i) => result(s) !== result(simple[i])).length)
  }
}
console.table(report)
