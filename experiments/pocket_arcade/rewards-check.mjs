// Use the browser catalogue and rules with synthetic telemetry. No game files or storage.
import assert from 'node:assert/strict'
globalThis.window = globalThis
globalThis.document = { currentScript: { src: new URL('../buddy_cards/catalog.js', import.meta.url).href } }
await import('../buddy_cards/catalog.js')
await import('../buddy_clash/cards.js')
await import('../buddy_clash/rules.js')
await import('./artwork.js')
await import('./rewards.js')

const { parse, pack, simulate, milestone } = Rewards
const roster = ['cheese', 'cubot', 'chip', 'orange_wisp', 'steampunk_chao']
const ids = prints => prints.map(p => p.id)
const unique = prints => new Set(ids(prints))
const sample = {
  telemetry_format_version: 6, run_seed: 1234, total_score: 88102,
  ended_at_local: '2026-12-03T12:33:19', character: 'cream', team: { name: 'Rose' },
  mode: 'challenge', won: true, completed: true, termination_reason: 'completed',
  run_configuration: { zone_count: 7, acts_per_zone: 3 },
  acts: Array.from({ length: 21 }, (_, i) => ({
    run_act: i + 1, zone: 1 + Math.floor(i / 3), act: i % 3 + 1, cleared: true
  })),
  buddy_drafts: [
    ...roster.map((id, i) => ({ after_act: i + 1, outcome: 'picked',
      hands: [{ offers: [{ id: 'froggy' }] }, { offers: [{ id }, { id: 'chao' }] }],
      pick: { id, level: 1 } })),
    { after_act: 6, outcome: 'picked', pick: { id: 'cheese', level: 2 } },
    { after_act: 7, outcome: 'kept', hands: [{ offers: [{ id: 'chao' }], removed: [{ id: 'cheese', level: 2 }] }] },
    { after_act: 8, outcome: 'picked', pick: { id: 'cheese', level: 1 } }
  ],
  buddies: { cheese: { level: 1, score_contribution: 320 }, cubot: { level: 1, score_contribution: 0, removed: true } }
}
const original = structuredClone(sample)
const [run] = parse(sample)
assert.deepEqual(sample, original)
assert.equal(run.eligible, true)
assert.equal(run.runner, 'Cream')
assert.equal(run.team, 'Rose')
assert.equal(run.zones, 7)
assert.equal(run.acts, 21)
assert.deepEqual(ids(run.picks), roster)
assert.deepEqual(run.picks[0], { id: 'cheese', act: 1, level: 2, removed: false, score: 320 })
assert.equal(run.picks[1].removed, true)
assert.equal(run.picks[1].score, 0)
assert.equal(run.picks[2].score, null)
assert.deepEqual(unique(pack({ run })), new Set(roster))
assert.deepEqual(pack({ run }), pack({ run, key: 'other', roster: ['chao'], duplicate: true, exceptional: true }))
assert.equal(parse({ ...sample, run_feel: 'Changed feedback' })[0].key, run.key)
assert.notEqual(parse({ ...sample, ended_at_local: '2026-12-03T12:40:00' })[0].key, run.key)
const failed = { ...sample, won: false, completed: false, termination_reason: 'out_of_balls',
  acts: sample.acts.slice(0, 9), buddy_drafts: [...sample.buddy_drafts,
    { after_act: 9, outcome: 'open', hands: [{ offers: [{ id: 'yacker' }] }] }] }
assert.deepEqual(ids(parse(failed)[0].picks), roster)
assert.deepEqual(parse([sample, failed]), parse({ runs: [sample, failed] }))

// Exercise all 20 between-Act choices, including the last pick before Act 21.
// The Pilot exports the same schema with additional identity keys.
assert.equal(BuddyCatalog.length, 100)
assert.equal(new Set(Object.values(BuddyPrints).map(p=>p.setting+'/'+p.motif)).size,100)
for(const {id} of BuddyCatalog) {
  const design=BuddyPrints[id]
  assert.match(design.sky+design.horizon,/^[a-f0-9]{12}$/)
  for(const key of ['first','second']) {
    assert(pack({key,roster:[id]}).every(p=>p.family===design.family),id)
  }
}
for (let start = 0; start < 100; start += 20) {
  const recruits = BuddyCatalog.slice(start, start + 20)
  const buddy_drafts = recruits.map(({ id, rarity }, i) => ({
    after_act: i + 1, outcome: 'picked', hands: [{ offers: [{ id, rarity, level: 1 }] }],
    pick: { id, rarity, level: 1, selection: '', useful_next: null }
  }))
  const [pilot] = parse({ ...sample, character: 'silver', team: { id: 'sol_future', name: 'Sol' },
    run_seed: 4294967295, buddies: {}, buddy_drafts })
  assert(pilot.eligible)
  assert.equal(pilot.picks.at(-1).act, 20)
  assert.deepEqual(ids(pilot.picks), ids(recruits))
  assert.equal(pilot.team, 'Sol')
  assert.equal(pilot.seed, 4294967295)
}
assert.equal(parse({ ...sample, character: 'chaos' })[0].runner, 'Chaos 0')
assert.equal(parse({ ...sample, character: 'metal_sonic' })[0].runner, 'Metal Sonic')

for (const changes of [
  failed, { mode: 'practice' }, { completed: false }, { termination_reason: 'out_of_balls' },
  { run_configuration: { endless: true } }, { run_configuration: { zone_count: 6 } },
  { acts: sample.acts.slice(0, 20) }, { acts: sample.acts.with(19, { cleared: false }) },
  { acts: sample.acts.with(17, sample.acts[3]) }, { buddy_drafts: null },
  { buddy_drafts: [{ outcome: 'picked', pick: { id: 'retired' } }] },
  { buddy_drafts: [{ outcome: 'kept', hands: [{ offers: [{ id: 'orbot' }], removed: [{ id: 'cubot' }] }] }] }
]) {
  const [memory] = parse({ ...sample, ...changes })
  assert(!memory.eligible && memory.reason)
  assert.throws(() => pack({ run: memory }))
}
for (const bad of [null, [], {}, { ...sample, run_seed: '1234' }, { ...sample, acts: [null] },
  { ...sample, buddy_drafts: [{ after_act: 21, outcome: 'picked', pick: { id: 'cheese' } }] }])
  assert.throws(() => parse(bad))

const off = { upgrade: 0, fullChance: 0, rainbowChance: 0, secretChance: 0 }
const guarantees = [[0, 0], [7, 1], [10, 2], [14, 3], [20, 3], [30, 3]]
for (const [zones, count] of guarantees) {
  assert.equal(milestone(zones), zones)
  assert.equal(milestone(zones + 2), zones)
  const base = pack({ key: 'floor', zones, ...off })
  assert.equal(base.filter(p => p.finish === 'holographic').length, count)
  assert.equal(base.filter(p => p.finish === 'rainbow').length, Number(zones >= 30))
  assert.equal(base.filter(p => p.layout === 'full_art').length, Number(zones >= 20))
  for (let seed = 0; seed < 40; seed++) {
    const options = { key: 'trial-' + seed, zones, roster: roster.slice(0, seed % 5 + 1) }
    const prints = pack(options)
    assert.equal(prints.length, 5)
    assert.equal(unique(prints).size, options.roster.length)
    assert.deepEqual(prints, pack(options))
    if (zones >= 30) assert.equal(prints[4].finish, 'rainbow')
    if (zones >= 20) assert.equal(prints[3].layout, 'full_art')
    assert(prints.slice(0, count).every(p => ['holographic', 'rainbow', 'secret'].includes(p.finish)))
  }
}
assert.equal(unique(pack({ key: 'dupes', duplicate: true })).size, 1)
assert(pack({ key: 'gold', exceptional: true }).every(p => p.layout === 'full_art' && ['rainbow', 'secret'].includes(p.finish)))
assert(pack({ key: 'press', zones: 30, finish: 'metallic', layout: 'regular', family: 'lunar' })
  .every(p => p.finish === 'metallic' && p.layout === 'regular' && p.family === 'lunar'))
assert(pack({ ...off, fullChance: 100, rainbowChance: 100 }).every(p => p.layout === 'full_art' && p.finish === 'rainbow'))
assert(pack({ ...off, secretChance: 100 }).every(p => p.finish === 'secret'))
assert(pack({ ...off, upgrade: 100 }).every(p => p.finish !== 'standard'))
assert.throws(() => pack({ roster: ['not_a_buddy'] }))

const natural = simulate({ key: 'lab', zones: 7, runner: 'Cream' })
assert.deepEqual(natural, simulate({ key: 'lab', zones: 7, runner: 'Cream' }))
assert.equal(natural.team, 'Rose')
assert(natural.picks.length >= 5 && unique(natural.picks).size === natural.picks.length)
assert(natural.picks.every(p => p.act > 0 && p.act < 21 && BuddyCatalog.find(c => c.id === p.id).pool === 'standard'))
assert.throws(() => pack({ run: natural }))
const controlled = simulate({ key: 'lab', zones: 7, runner: 'Metal Sonic', roster })
assert.deepEqual(unique(controlled.picks), new Set(roster))
assert.equal(controlled.team, 'Eggman')
console.log('PASS · Run evidence, deterministic claims, simulated rosters, five milestone floors and 240 seeded packs')
