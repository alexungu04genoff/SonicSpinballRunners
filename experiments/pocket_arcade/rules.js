// The table, lab and study share the same legal moves and shot predictions.
globalThis.Bank = (() => {
  'use strict'
  const lanes = [0, 1, 2]
  const cards = new Map(BuddyCatalog.map(c => [c.id, c]))
  const name = id => cards.get(id).name
  const help = [
    'Drop a Buddy in an empty lane. Pay its energy cost. Each side starts with 12 Rings and four cards, including a 1-cost Buddy if possible.',
    'After the opening round, draw one if available. Energy refills from 1 to 5 as rounds advance. Going second gives +1 energy in rounds 1 and 2.',
    'Each Buddy can fire once per turn, starting next turn. Haste fires right away.',
    'Shoot straight across or bounce off a neighboring ally for +1 damage into their lane. Even a resting ally can help the bounce.',
    'A defender takes the entire hit. A shield stops one shot. At zero health, the Buddy leaves. Nobody fires back.',
    'Clear a lane, then fire through it to hit Rings. Reach zero Rings and you lose. After 12 rounds, most Rings wins. Equal scores draw.'
  ]
  const abilities = {
    Center: 'Play in the middle for +1 health.',
    Side: 'On either side, deal +1 damage.',
    'Bounce Assist': 'Shots that bounce off me get +1 more.',
    'Bounce Boost': 'My Bumper shots get +1 more.',
    Shield: 'Block the first incoming shot.',
    Cover: 'On play, shield adjacent allies.',
    Rescue: 'On play, restore 2 Rings, up to 12.',
    Scout: 'On play, draw one more card.',
    Haste: 'Can fire the turn I arrive.',
    Smash: 'Deal +1 damage to a defending Buddy. No bonus against Rings.',
    Face: 'Deal +1 against Rings.',
    Comeback: 'Deal +1 while behind on Rings.'
  }
  // Cost, attack, health and skill are table values. No rarity or cosmetics.
  const roster = {
    chao: [1, 1, 2, 'Center'],
    cheese: [1, 1, 2, 'Bounce Assist'],
    cubot: [1, 1, 1, 'Shield'],
    chip: [1, 1, 2, 'Rescue'],
    froggy: [2, 1, 4, 'Side'],
    orbot: [2, 2, 3, 'Bounce Boost'],
    chocola: [2, 2, 3, 'Bounce Assist'],
    dreamcast: [2, 2, 3, 'Scout'],
    master_king_koco: [2, 1, 4, 'Smash'],
    hero_chaos: [3, 2, 3, 'Cover'],
    wizard_chao: [3, 2, 4, 'Comeback'],
    blue_wisp: [3, 2, 3, 'Shield'],
    cyan_wisp: [3, 2, 2, 'Haste'],
    orange_wisp: [3, 2, 4, 'Bounce Boost'],
    dark_chaos: [4, 3, 4, 'Smash'],
    ricky: [4, 3, 4, 'Face'],
    flicky: [4, 3, 3, 'Haste'],
    koco: [5, 3, 5, 'Shield']
  }
  // Map the remaining V1 sample skills onto the same playable templates.
  const templates = {
    upset: 'chao', starlight: 'chip', scout: 'dreamcast', rush: 'cheese',
    mirror: 'chocola', slipstream: 'orange_wisp', pounce: 'cyan_wisp',
    draft: 'hero_chaos', rival: 'wizard_chao', charge: 'ricky', anchor: 'blue_wisp',
    heavy: 'koco', flare: 'dark_chaos', snooze: 'flicky'
  }
  const defs = Object.create(null)
  for (const { id, game } of cards.values()) {
    const [cost, atk, hp, ability] = roster[id] || roster[templates[game.abilityId]]
    const type = ClashCards[id]?.game.type || game.type
    defs[id] = { cost, atk, hp, type, ability, text: abilities[ability] }
  }
  const starters = [
    {
      name: 'Hot Lap', description: 'Fire on arrival. Race for the open lanes.',
      ids: ['chao', 'cheese', 'cubot', 'froggy', 'dreamcast', 'orbot',
        'hero_chaos', 'cyan_wisp', 'wizard_chao', 'ricky', 'flicky', 'dark_chaos']
    },
    {
      name: 'Fort Knox', description: 'Block with shields. Win the long game.',
      ids: ['chao', 'cubot', 'chip', 'froggy', 'master_king_koco', 'dreamcast',
        'hero_chaos', 'blue_wisp', 'wizard_chao', 'cyan_wisp', 'dark_chaos', 'koco']
    },
    {
      name: 'Double Loop', description: 'Bounce off Cheese or Chocola for extra punch.',
      ids: ['cheese', 'cubot', 'chip', 'orbot', 'chocola', 'dreamcast',
        'orange_wisp', 'hero_chaos', 'blue_wisp', 'cyan_wisp', 'flicky', 'ricky']
    }
  ]
  function unit(id, ready = true) {
    const { hp, ability } = defs[id]
    return { id, hp, shield: ability === 'Shield', ready }
  }
  function deal(ids, rng) {
    if (!Array.isArray(ids) || ids.length !== 12 || ![...ids].every(id => typeof id === 'string' && defs[id])) {
      throw Error('Choose exactly twelve playable Buddies.')
    }
    const deck = [...ids]
    for (let i = deck.length - 1; i > 0; i--) {
      const j = Math.floor(rng() * (i + 1))
      ;[deck[i], deck[j]] = [deck[j], deck[i]]
    }
    const cheap = deck.findIndex(id => defs[id].cost === 1)
    if (cheap >= 4) [deck[0], deck[cheap]] = [deck[cheap], deck[0]]
    return { rings: 12, energy: 1, deck, hand: deck.splice(0, 4), board: [null, null, null] }
  }
  function create(ids0, ids1, seed, scenario = '') {
    const rng = Clash.random('bank/' + seed)
    const players = [deal(ids0, rng), deal(ids1, rng)]
    const s = { turn: 1, active: 0, winner: null, players }
    if (!scenario) return s
    const [home, away] = players
    s.turn = 9
    home.energy = 5
    if (scenario === 'banks') {
      home.board = [unit('orbot'), unit('cheese'), unit('froggy')]
      away.board = [unit('cubot'), null, unit('koco')]
    } else if (scenario === 'shield') {
      home.board = [unit('froggy'), unit('chao'), null]
      home.hand[0] = 'hero_chaos'
      away.board = [null, unit('blue_wisp'), unit('dark_chaos')]
    } else if (scenario.startsWith('try:') && defs[scenario.slice(4)]) {
      home.rings = 9
      home.board = [unit('orbot'), null, null]
      home.hand[0] = scenario.slice(4)
      away.board = [null, unit('froggy'), null]
    } else throw Error('Unknown practice setup.')
    return s
  }

  // Only public counts leave the table for unknown hands and draw piles.
  function view(s) {
    const { turn, active, winner } = s
    const players = s.players.map(({ rings, energy, board, hand, deck }, i) => ({
      rings, energy, board: board.map(b => b && { ...b }),
      hand: i === active ? [...hand] : [], handCount: hand.length, deckCount: deck.length
    }))
    return { turn, active, winner, players }
  }
  function preview(s, move) {
    if (s.winner !== null || !move) return null
    const { kind, lane, hand, from } = move
    const p = s.players[s.active], q = s.players[1 - s.active]
    const result = { damage: 0, direct: false, bank: false }
    if (kind === 'end') return { ...result, text: 'End turn' }
    if (!lanes.includes(lane)) return null
    if (kind === 'play') {
      if (p.board[lane] || !Number.isInteger(hand) || hand < 0 || hand >= p.hand.length) return null
      const id = p.hand[hand]
      const d = defs[id]
      if (d.cost > p.energy) return null
      return { ...result, text: name(id) + ' · ' + d.text }
    }
    if (kind !== 'shot' || !lanes.includes(from) || !p.board[from]?.ready) return null
    const bank = from !== lane
    if (bank && (Math.abs(lane - from) !== 1 || !p.board[lane])) return null
    const { atk, ability } = defs[p.board[from].id]
    const target = q.board[lane]
    const bonus = (ability === 'Side' && from !== 1) || (ability === 'Bounce Boost' && bank) ||
      (ability === 'Smash' && !!target) || (ability === 'Face' && !target) ||
      (ability === 'Comeback' && p.rings < q.rings)
    const relay = bank && defs[p.board[lane].id].ability === 'Bounce Assist'
    const damage = target?.shield ? 0 : atk + Number(bank) + Number(bonus) + Number(relay)
    const ko = damage >= (target ? target.hp : q.rings)
    const effect = target?.shield ? 'Break shield' : target
      ? damage + ' to ' + name(target.id) + (ko ? ' · KO' : '')
      : damage + ' to Rings' + (ko ? ' · WIN' : '')
    return { damage, direct: !target, bank, ko, text: (bank ? 'Bumper' : 'Straight') + ' · ' + effect }
  }
  function moves(s) {
    if (s.winner !== null) return []
    const p = s.players[s.active]
    const options = []
    function offer(m) { if (preview(s, m)) options.push(m) }
    for (const lane of lanes) {
      if (!p.board[lane]) p.hand.forEach((id, hand) => offer({ kind: 'play', hand, lane }))
      for (const from of lanes) offer({ kind: 'shot', from, lane })
    }
    return [...options, { kind: 'end' }]
  }
  function draw(p) {
    if (p.deck.length) p.hand.push(p.deck.shift())
  }
  function capacity(turn) {
    const bonus = turn === 2 || turn === 4 ? 1 : 0
    return Math.min(5, Math.ceil(turn / 2) + bonus)
  }
  function apply(s, move) {
    const outcome = preview(s, move)
    if (!outcome) return null
    const p = s.players[s.active], q = s.players[1 - s.active]
    const { kind, lane, hand, from } = move
    if (kind === 'play') {
      const [id] = p.hand.splice(hand, 1)
      const { cost, ability } = defs[id]
      p.energy -= cost
      p.board[lane] = unit(id, ability === 'Haste')
      if (ability === 'Center' && lane === 1) p.board[lane].hp++
      if (ability === 'Rescue') p.rings = Math.min(12, p.rings + 2)
      if (ability === 'Scout') draw(p)
      if (ability === 'Cover') {
        for (const i of [lane - 1, lane + 1]) if (p.board[i]) p.board[i].shield = true
      }
    } else if (kind === 'shot') {
      p.board[from].ready = false
      if (outcome.direct) {
        q.rings = Math.max(0, q.rings - outcome.damage)
        if (!q.rings) s.winner = s.active
      } else {
        const target = q.board[lane]
        target.shield = false
        target.hp -= outcome.damage
        if (target.hp <= 0) q.board[lane] = null
      }
    } else if (s.turn >= 24) {
      const [a, b] = s.players
      s.winner = a.rings === b.rings ? -1 : a.rings > b.rings ? 0 : 1
    } else {
      s.active = 1 - s.active
      s.turn++
      q.energy = capacity(s.turn)
      for (const b of q.board) if (b) b.ready = true
      if (s.turn > 2) draw(q)
    }
    return outcome
  }

  function bot(v, style, rng) {
    const legal = moves(v)
    if (legal.length < 2) return legal[0]
    // Even the random baseline spends its available moves before passing.
    legal.pop()
    if (style === 'random' || (style === 'casual' && rng() < .4)) return Clash.pick(legal, rng)
    const p = v.players[v.active], q = v.players[1 - v.active]
    const attack = style === 'aggressive', guard = style === 'defensive', trick = style === 'trickster'
    function value(m) {
      const { lane } = m
      const target = q.board[lane]
      if (m.kind === 'shot') {
        const { direct, bank, damage, ko } = preview(v, m)
        if (direct && ko) return 100
        const combo = trick && bank ? 2 : 0
        if (direct) return combo + damage * (attack ? 4 : guard ? 1 : 2)
        const hit = target.shield ? 1 : Math.min(damage, target.hp)
        return combo + (guard ? 3 : 1.6) * hit + (ko ? 3 + defs[target.id].atk : 0)
      }
      const d = defs[p.hand[m.hand]]
      const allies = [p.board[lane - 1], p.board[lane + 1]].filter(Boolean)
      let n = d.atk + d.hp * .55 + d.cost * .5
      n += allies.length * (trick ? 2 : .8) + (lane === 1 ? .5 : 0)
      if (target) n += guard ? 3 : attack ? 0 : 1
      if (d.ability === 'Cover') n += allies.filter(a => !a.shield).length * 3
      if (d.ability === 'Side' && lane !== 1 || d.ability === 'Center' && lane === 1) n += 1
      if (d.ability === 'Rescue') n += Math.min(12 - p.rings, 2)
      if (d.ability === 'Haste') n += 2
      if (d.ability === 'Bounce Assist' || d.ability === 'Bounce Boost') n += trick ? 2 : .5
      return n + allies.filter(a => a.ready).length * 2
    }
    let best, high = -Infinity
    for (const m of legal) {
      const n = value(m) + rng() * .25
      if (n > high) { best = m; high = n }
    }
    return best
  }
  return { defs, starters, create, moves, preview, apply, view, bot, help, capacity }
})()
