// Pocket Arcade reads only the JSON handed to it. Never touch the pinball profile.
globalThis.Rewards = (() => {
  'use strict'
  const catalogue = new Set(BuddyCatalog.map(c => c.id))
  const families = ['circuit', 'coast', 'shift', 'lunar', 'wave']
  const finishes = ['standard', 'metallic', 'holographic', 'rainbow', 'secret']
  const milestone = zones => [30, 20, 14, 10, 7].find(n => zones >= n) || 0
  const title = id => id === 'chaos' ? 'Chaos 0' : id.replaceAll('_', ' ').replace(/\b[a-z]/g, c => c.toUpperCase())

  function readRun(data) {
    const version = data?.telemetry_format_version
    if (!Number.isInteger(version) || version < 1 || version > 6)
      throw Error('Choose a Prototype run export (telemetry versions 1–6).')
    const { character, run_seed: seed, acts: rows, buddy_drafts: drafts, won } = data
    if (!Number.isSafeInteger(seed) || typeof character !== 'string' || !/^[a-z0-9_]{1,48}$/i.test(character)
      || !['challenge', 'practice'].includes(data.mode) || typeof won !== 'boolean'
      || !Array.isArray(rows) || rows.some(row => typeof row?.cleared !== 'boolean')
      || (drafts != null && !Array.isArray(drafts)))
      throw Error('Malformed run. Check the seed, runner, mode, result, Acts and Buddy drafts.')

    const config = data.run_configuration || {}
    const mode = config.endless ? 'endless' : data.mode
    const acts = rows.filter(row => row.cleared).length
    const zones = Math.floor(acts / 3)
    const fullCourse = rows.length === 21 && acts === 21 && !config.single_act_test
      && (config.zone_count ?? 7) === 7 && (config.acts_per_zone ?? 3) === 3
      && rows.every((row, i) => (row.run_act == null || row.run_act === i + 1)
        && (row.zone == null || row.zone === Math.floor(i / 3) + 1)
        && (row.act == null || row.act === i % 3 + 1))

    // V6 records the confirmed choice on the draft. Rerolled hands, removal
    // lists, offers and the final scoreboard are never sources of identities.
    const recruits = new Map()
    for (const draft of drafts || []) {
      if (draft?.outcome !== 'picked') continue
      const { id, level } = draft.pick || {}
      if (!catalogue.has(id)) continue
      const act = draft.after_act
      if (act != null && (!Number.isInteger(act) || act < 1 || act > acts || (won && act === acts)))
        throw Error('Recruitment Act falls outside this run’s between-Act drafts.')
      const report = data.buddies?.[id]
      const previous = recruits.get(id)
      const highest = Math.max(...[level, previous?.level, report?.level].filter(Number.isSafeInteger), 0)
      const first = Math.min(previous?.act ?? Infinity, act ?? Infinity)
      recruits.set(id, {
        id, act: Number.isFinite(first) ? first : null,
        level: highest || null, removed: report?.removed === true,
        score: Number.isSafeInteger(report?.score_contribution) ? report.score_contribution : null
      })
    }

    let reason = ''
    if (mode !== 'challenge') reason = 'Only finite Challenge runs earn packs.'
    else if (!won || data.started === false || data.completed === false ||
      (data.termination_reason != null && data.termination_reason !== 'completed'))
      reason = 'Challenge unfinished. Recruits remain in Run Memories.'
    else if (!fullCourse) reason = 'A full course needs seven Zones with 21 cleared Acts in order.'
    else if (!drafts?.length) reason = 'No draft history. This report cannot confirm Buddy picks.'
    else if (!recruits.size) reason = 'No confirmed picks from the 100-Buddy catalogue.'

    const score = Number.isSafeInteger(data.total_score) ? data.total_score : null
    const ended = typeof data.ended_at_local === 'string' && /^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d$/.test(data.ended_at_local)
      ? data.ended_at_local : ''
    // Results can rewrite run_feel after archival. The claim stays the same.
    const key = [mode, character, seed, ended.replace(/[-:]/g, '') || 'score-' + score].join('-')
    const team = typeof data.team?.name === 'string' ? data.team.name.slice(0, 60) : ''
    return { key, runner: title(character), team, zones, acts, score, seed, ended,
      mode, won, eligible: !reason, reason, picks: [...recruits.values()] }
  }

  function parse(json) {
    const runs = Array.isArray(json) ? json : Array.isArray(json?.runs) ? json.runs : [json]
    if (!runs.length) throw Error('This archive contains no runs.')
    return runs.map(readRun)
  }

  // The Lab samples a fictional roster, not the live draft or score simulation.
  // Match the catalogue's 50/30/16/4 weights while a tier has recruits left.
  const teams = {
    Sonic: ['Sonic', 'Tails', 'Knuckles'], Dark: ['Shadow', 'Rouge', 'Omega'],
    Rose: ['Amy', 'Cream', 'Big'], Chaotix: ['Espio', 'Charmy', 'Vector'],
    Eggman: ['Metal Sonic', 'Sage', 'Eggman'], Sol: ['Marine', 'Silver', 'Blaze'],
    Ancients: ['Emerl', 'Tikal', 'Chaos 0']
  }
  function simulate({ key, runner = 'Cream', zones = 7, roster }) {
    const rng = Clash.random('pocket-lab-v1/' + key)
    const acts = 3 * zones
    const seed = Math.floor(rng() * 4294967296)
    const score = Math.round(acts * (1800 + 5000 * rng()))
    const team = Object.keys(teams).find(t => teams[t].includes(title(runner))) || ''
    const custom = roster?.length ? new Set(roster) : null
    const pool = BuddyCatalog.filter(c => custom ? custom.has(c.id) : c.pool === 'standard')
    const count = custom ? pool.length : Math.min(pool.length, acts - 1, 6 + Math.floor(zones / 2 + rng() * 5))
    const weights = { Common: 50, Rare: 30, Epic: 16, Legendary: 4 }
    const picks = []
    while (picks.length < count) {
      const tiers = [...new Set(pool.map(c => c.rarity))]
      let roll = rng() * tiers.reduce((sum, t) => sum + weights[t], 0)
      const tier = tiers.find(t => (roll -= weights[t]) < 0)
      const card = Clash.pick(pool.filter(c => c.rarity === tier), rng)
      pool.splice(pool.indexOf(card), 1)
      const act = picks.length < acts - 1 ? 1 + Math.floor(picks.length * Math.max(1, (acts - 1) / count)) : null
      picks.push({ id: card.id, act, level: rng() < .35 ? card.maxLevel : 1,
        score: Math.round(score * rng() * .28 / count), removed: picks.length < count - 5 })
    }
    return { key, runner: title(runner), team, zones, acts, score, seed,
      mode: 'simulation', won: false, ended: '', eligible: false, reason: 'Playtest Lab only.', picks }
  }

  function pack(options) {
    const { run } = options
    if (run && !run.eligible) throw Error('This run does not qualify for a booster.')
    // A real Challenge claim is independent of sandbox settings and local serials.
    const { key, roster = [...catalogue], zones = 0, upgrade = 18, exceptional, duplicate,
      rainbowChance = 2, fullChance = 5, secretChance = .5,
      layout = 'auto', finish = 'auto', family = 'auto' } = run
      ? { key: run.key, roster: run.picks.map(p => p.id) } : options
    const pool = [...new Set(roster)].filter(id => catalogue.has(id))
    if (!pool.length) throw Error('Select at least one Buddy in the catalogue.')
    const deal = Clash.random('pocket-deal-v1/' + key)
    const ink = Clash.random('pocket-print-v1/' + key)
    const tier = milestone(zones)
    const holos = tier >= 14 ? 3 : tier >= 10 ? 2 : tier >= 7 ? 1 : 0
    const bag = []
    const prints = []
    for (let i = 0; i < 5; i++) {
      if (!bag.length) bag.push(...pool)
      const id = duplicate && i ? prints[0].id : bag.splice(Math.floor(deal() * bag.length), 1)[0]
      // Slots 1–3, 4 and 5 are disjoint guarantees. Upgrades never spend
      // the Full Art slot on a hologram required elsewhere in the pack.
      // Draw every roll even on guaranteed slots, so changing one probability
      // doesn't reshuffle the other layers of the same simulated pack.
      const extra = ink() * 100 < upgrade
      const shiny = ink() < .5 ? 2 : 1
      const rainbow = ink() * 100 < rainbowChance
      const secret = ink() * 100 < secretChance
      let full = ink() * 100 < fullChance || (i === 3 && tier >= 20)
      let grade = secret ? 4 : rainbow ? 3 : i < holos ? 2 : extra ? shiny : 0
      if (i === 4 && tier >= 30) grade = 3
      if (exceptional) {
        grade = i === 4 ? 4 : 3
        full = true
      }
      ink() // Consume the retired edition roll to preserve subsequent v1 upgrades.
      prints.push({ id, finish: finishes.includes(finish) ? finish : finishes[grade],
        layout: ['regular', 'full_art'].includes(layout) ? layout : full ? 'full_art' : 'regular',
        family: families.includes(family) ? family : BuddyPrints[id].family })
    }
    return prints
  }
  return Object.freeze({ parse, simulate, pack, milestone })
})()
