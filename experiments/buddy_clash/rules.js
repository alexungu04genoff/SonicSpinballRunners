// All deals, legal moves and scoring live here. UI and simulations share this script.
globalThis.Clash = (() => {
  'use strict'
  const cards = globalThis.ClashCards
  const ids = Object.keys(cards)
  const types = ['Speed', 'Fly', 'Power']
  const strength = id => cards[id].game.strength
  const type = id => cards[id].game.type
  const name = id => cards[id].name
  const rounds = { rush: 5, heist: 9, team: 12, panic: 16, picnic: 12 }
  const prizes = [1, 2, 3, 2, 1]
  const skills = {
    rush: {
      chao: '+3 in the first round.',
      master_king_koco: '+3 in rounds 4 and 5.',
      dreamcast: '+1 more on a Type match.',
      froggy: 'Win tied clashes.',
      chip: 'Keep 1 Ring on a loss.',
      hero_chaos: '+1 when trailing.'
    },
    heist: {
      orbot: '+2 if your rival grabs.',
      cubot: '+2 if your rival grabs.',
      chip: 'Keep 2 if the vault overflows.',
      chao: 'Keep 2 if the vault overflows.'
    },
    team: {
      cheese: '+3 beside Chocola.',
      orbot: '+3 beside Cubot.',
      chao: '+2 in the middle.',
      master_king_koco: '+2 on either end.',
      chip: '+2 for a three-Type team.'
    },
    panic: {
      chao: '+2 on a 1-point bumper.',
      chip: 'Give up 1 less on a drain.',
      master_king_koco: '+2 on a 1-point bumper.',
      dreamcast: '+1 more on a Type match.',
      dark_chaos: '+1 on any lit bumper.'
    },
    picnic: {
      chao: '+2 in the pair.',
      chip: '+2 in the pair.',
      master_king_koco: '+2 in the pair.',
      cheese: '+2 when alone.',
      cubot: '+2 when alone.',
      orbot: '+2 when alone.'
    }
  }

  function card(id, mode, perks) {
    const data = cards[id]
    const abilityText = (perks && skills[mode]?.[id]) || ''
    return { ...data, game: { ...data.game, abilityText, abilityId: abilityText ? mode + '_' + id : null } }
  }

  // Keep the deal independent of AI tie breaks, reactions, animation and human input.
  function random(seed) {
    let x = 2166136261
    for (const c of String(seed)) x = Math.imul(x ^ c.charCodeAt(0), 16777619)
    return () => {
      x ^= x << 13
      x ^= x >>> 17
      x ^= x << 5
      return (x >>> 0) / 4294967296
    }
  }
  const pick = (list, rng) => list[Math.floor(rng() * list.length)]
  function shuffle(list, rng) {
    const a = [...list]
    for (let i = a.length - 1; i > 0; i--) {
      const j = Math.floor(rng() * (i + 1))
      ;[a[i], a[j]] = [a[j], a[i]]
    }
    return a
  }
  function balanced(values, rng) {
    // Include all Types without repeatedly rejecting random hands.
    const order = shuffle(values, rng)
    const colors = shuffle(types, rng)
    const hand = []
    for (const value of order) {
      const options = ids.filter(id => strength(id) === value && !hand.includes(id))
      const required = colors.pop()
      hand.push(pick(required ? options.filter(id => type(id) === required) : options, rng))
    }
    return hand
  }
  function create(mode, seed, perks = true) {
    const rng = random(mode + '/' + seed)
    const first = rng() < .5 ? 0 : 1
    const s = {
      mode, seed, perks, first, n: 0, turn: first, scores: [0, 0],
      log: [], hands: [[], []], draw: [[], []], done: false
    }
    switch (mode) {
      case 'rush':
        s.favors = shuffle([...types, ...shuffle(types, rng).slice(0, 2)], rng)
        s.hands = [0, 1].map(() => balanced([1, 2, 3, 4, 5], rng))
        s.turn = null
        break
      case 'heist':
        s.pot = 0
        s.last = []
        s.turn = null
        s.draw = [0, 1].map(() => balanced([1, 1, 2, 2, 3, 3, 4, 4, 5], rng))
        s.hands = s.draw.map(deck => deck.splice(0, 4))
        break
      case 'team':
        s.deck = shuffle(ids, rng)
        s.seats = [shuffle(types, rng), shuffle(types, rng)]
        dealTeam(s)
        break
      case 'panic':
        s.balls = [0, 1].map(() => ({
          points: shuffle([1, 1, 2, 2, 3, 3], rng),
          colors: shuffle([...types, ...types], rng),
          decks: [0, 1].map(() => balanced([1, 2, 3, 3, 4, 5], rng))
        }))
        serve(s)
        break
      case 'picnic':
        s.deck = shuffle(ids, rng)
        s.meals = [[], []]
        s.tray = s.deck.splice(0, 3)
        s.single = null
        break
      default: throw Error('Unknown table')
    }
    return s
  }

  function dealTeam(s) {
    s.turn = s.n ? 1 - s.first : s.first
    s.row = s.seats[s.n ? 1 : 0]
    s.teams = [[null, null, null], [null, null, null]]
    s.market = s.deck.splice(0, 3)
  }
  function serve(s) {
    const b = s.balls[s.n ? 1 : 0]
    s.turn = s.n ? 1 - s.first : s.first
    s.points = b.points
    s.colors = b.colors
    s.dark = []
    s.ball = 0
    s.draw = b.decks
    s.hands = s.draw.map(deck => deck.splice(0, 3))
  }

  // A seat sees only its own cards and open information. Never pass state to a bot.
  function view(s, p) {
    const { mode, n, perks, scores, favors, pot, last, row, teams, market, ball, colors,
      points, dark, tray, meals, single, done } = s
    return { mode, n, p, perks, scores, favors, pot, last, row, teams, market, ball, colors,
      points, dark, tray, meals, single, hand: s.hands[p], active: !done && (s.turn === null || p === s.turn) }
  }
  function moves(v) {
    if (!v.active) return []
    switch (v.mode) {
      case 'rush': return v.hand.map(id => ({ id }))
      case 'heist': return v.hand.map(id => ({ id })).concat(v.pot ? [{ grab: true }] : [])
      case 'team': return v.market.flatMap(id => v.teams[v.p].flatMap((c, slot) => c ? [] : [{ id, slot }]))
      case 'panic': return v.hand.flatMap(id => [-1, 1].map(dir => ({ id, dir })))
      case 'picnic': return v.single ? [{ take: 'single' }, { take: 'pair' }] : v.tray.map(id => ({ id }))
    }
  }
  function power(v, id) {
    const match = type(id) === v.favors[v.n]
    let value = strength(id) + (match ? 2 : 0)
    if (v.perks) {
      if (id === 'chao' && !v.n) value += 3
      if (id === 'master_king_koco' && v.n >= 3) value += 3
      if (id === 'dreamcast' && match) value++
      if (id === 'hero_chaos' && v.scores[v.p] < v.scores[1 - v.p]) value++
    }
    return value
  }
  function formation(v, team) {
    const trio = new Set(team.filter(Boolean).map(type)).size === 3
    let value = trio ? 4 : 0
    team.forEach((id, i) => {
      if (!id) return
      value += strength(id) + (type(id) === v.row[i] ? 2 : 0)
      if (team[i - 1] && type(team[i - 1]) === type(id)) value += 2
      if (!v.perks) return
      const near = other => [team[i - 1], team[i + 1]].includes(other)
      if (id === 'cheese' && near('chocola')) value += 3
      if (id === 'orbot' && near('cubot')) value += 3
      if (id === 'chao' && i === 1) value += 2
      if (id === 'master_king_koco' && i !== 1) value += 2
      if (id === 'chip' && trio) value += 2
    })
    return value
  }
  function place(v, { id, slot }) {
    const team = [...v.teams[v.p]]
    team[slot] = id
    return formation(v, team) - formation(v, v.teams[v.p])
  }
  function shot(v, { id, dir }) {
    const target = (v.ball + dir * strength(id) + 6) % 6
    const drain = v.dark.includes(target)
    const match = type(id) === v.colors[target]
    let value = v.points[target] + (match ? 2 : 0)
    if (v.perks) {
      if (['chao', 'master_king_koco'].includes(id) && v.points[target] === 1) value += 2
      if ((id === 'dreamcast' && match) || id === 'dark_chaos') value++
    }
    return { target, drain, value: drain ? (v.perks && id === 'chip' ? -2 : -3) : value }
  }
  function basket(v, single, take, p = v.p) {
    const solo = take === 'single'
    const food = v.tray.filter(id => (id === single) === solo)
    const count = t => v.meals[p].filter(id => type(id) === t).length
    let value = solo ? 3 : 0
    for (const id of food) {
      value += strength(id)
      if (v.perks && (solo ? ['cheese', 'cubot', 'orbot'] : ['chao', 'chip', 'master_king_koco']).includes(id)) value += 2
    }
    let bonus = 0
    for (const t of types) {
      if (count(t) % 3 + food.filter(id => type(id) === t).length >= 3) bonus += 5
    }
    return { food, value: value + bonus, bonus }
  }

  function spend(s, p, id) {
    s.hands[p].splice(s.hands[p].indexOf(id), 1)
    if (s.draw[p].length) s.hands[p].push(s.draw[p].shift())
  }
  function rush(s, e, plays) {
    const [a, b] = plays.map(m => m.id)
    const totals = plays.map((m, p) => power(view(s, p), m.id))
    const tieBreak = id => Number(s.perks && id === 'froggy')
    const diff = (totals[0] - totals[1]) || (tieBreak(a) - tieBreak(b))
    e.totals = totals
    e.ids = [a, b]
    e.title = 'Round ' + (s.n + 1) + ' · ' + s.favors[s.n]
    const prize = prizes[s.n]
    if (!diff) {
      e.delta = [prize, prize]
      e.text = 'Tie! Both take ' + prize + '.'
    } else {
      const win = diff > 0 ? 0 : 1
      e.delta[win] = prize
      e.text = (totals[0] === totals[1] ? 'Froggy breaks the tie! ' : '') + '@' + win + ' +' + prize + '.'
      if (s.perks && e.ids[1 - win] === 'chip') {
        e.delta[1 - win]++
        e.text += ' Chip saves 1.'
      }
    }
    plays.forEach((m, p) => spend(s, p, m.id))
  }
  function heist(s, e, plays) {
    const grab = plays.findIndex(m => m.grab)
    e.ids = plays.map(m => m.id || null)
    e.title = 'Heist ' + (s.n + 1) + ' · Vault ' + s.pot
    if (plays.every(m => m.grab)) {
      e.text = 'Two grabs! The alarm takes the pot.'
      const gap = strength(s.last[0]) - strength(s.last[1])
      if (gap) {
        const quick = gap < 0 ? 0 : 1
        e.delta[quick] = Math.min(3, s.pot)
        e.text = 'Two grabs! Smaller last card wins. @' + quick + ' +' + e.delta[quick] + '.'
      }
      s.pot = 0
    } else if (grab !== -1) {
      const id = plays[1 - grab].id
      e.delta[grab] = s.pot
      e.delta[1 - grab] = strength(id) + (s.perks && ['orbot', 'cubot'].includes(id) ? 2 : 0)
      e.text = (grab ? '@1 grabs ' : 'You grab ') + s.pot + '. ' + name(id) + ' pockets ' + e.delta[1 - grab] + '.'
      s.pot = 0
    } else {
      const sum = s.pot + strength(e.ids[0]) + strength(e.ids[1])
      s.last = e.ids
      s.pot = sum
      e.text = 'Both sneak. ' + sum + ' in the vault.'
      if (sum > 10) {
        e.delta = e.ids.map(id => s.perks && ['chao', 'chip'].includes(id) ? 2 : 0)
        e.text = sum + '! Alarm! The vault empties.' + (e.delta.some(Boolean) ? ' Rescue +2.' : '')
        s.pot = 0
      } else if (sum === 10 || s.n === rounds.heist - 1) {
        e.delta = [Math.floor(sum / 2), Math.floor(sum / 2)]
        e.text = (sum === 10 ? 'Perfect 10!' : 'Closing time!') + ' Split ' + sum + ' for ' + e.delta[0] + ' each.'
        s.pot = 0
      }
      if (sum <= 10 && strength(e.ids[0]) !== strength(e.ids[1])) {
        const big = strength(e.ids[0]) > strength(e.ids[1]) ? 0 : 1
        e.delta[big]++
        e.text += ' Bigger card earns 1 for ' + (big ? '@1' : 'you') + '.'
      }
    }
    plays.forEach((m, p) => { if (m.id) spend(s, p, m.id) })
  }
  function step(s, move, reply) {
    if (s.done) throw Error('Game over')
    const p = s.turn
    const e = { delta: [0, 0], p, ids: [], title: '', text: '' }
    const v = view(s, p ?? 0)
    const { id, slot, take } = move
    switch (s.mode) {
      case 'rush': rush(s, e, [move, reply]); break
      case 'heist': heist(s, e, [move, reply]); break
      case 'team':
        e.delta[p] = place(v, move)
        s.teams[p][slot] = id
        e.ids = [id]
        e.title = 'Team ' + (1 + Math.floor(s.n / 6))
        e.text = (p ? '@1 seats ' : 'You seat ') + name(id) + ' on ' + s.row[slot] + ' for +' + e.delta[p] + '.'
        s.market.splice(s.market.indexOf(id), 1)
        if (s.n % 6 < 5) s.market.push(s.deck.shift())
        s.turn = 1 - p
        if (s.n === 5) {
          e.teams = s.teams
          dealTeam(s)
        }
        break
      case 'panic': {
        const { target, drain, value } = shot(v, move)
        e.delta[drain ? 1 - p : p] = Math.abs(value)
        e.ids = [id]
        e.title = 'Ball ' + (1 + Math.floor(s.n / 8))
        e.path = Array.from({ length: strength(id) + 1 }, (_, i) => (s.ball + move.dir * i + 6) % 6)
        e.drain = drain
        e.text = (p ? '@1 flips ' : 'You flip ') + name(id) + (move.dir === 1 ? ' right' : ' left') +
          (drain ? '. Drain! @' + (1 - p) + ' +' + -value + '. Relit!' : ' for +' + value + '.')
        s.ball = target
        if (drain) s.dark = []
        else s.dark.push(target)
        spend(s, p, id)
        s.turn = 1 - p
        if (s.n === 7) serve(s)
        break
      }
      case 'picnic':
        e.title = 'Picnic ' + (1 + Math.floor(s.n / 2))
        if (!s.single) {
          s.single = id
          e.text = (p ? '@1 puts ' : 'You put ') + name(id) + ' with the tart.'
          s.turn = 1 - p
        } else {
          const choice = basket(v, s.single, take)
          const rest = basket(v, s.single, take === 'pair' ? 'single' : 'pair', 1 - p)
          e.delta[p] = choice.value
          e.delta[1 - p] = rest.value
          s.meals[p].push(...choice.food)
          s.meals[1 - p].push(...rest.food)
          e.ids = [s.single, ...s.tray.filter(c => c !== s.single)]
          e.text = (p ? '@1 takes the ' : 'You take the ') + (take === 'pair' ? 'pair' : 'tart') + '. @0 +' + e.delta[0] + ' · @1 +' + e.delta[1] + '.'
          s.single = null
          if (s.deck.length) s.tray = s.deck.splice(0, 3)
          // Whoever chose this time splits the next tray.
        }
        break
    }
    s.scores = s.scores.map((value, i) => value + e.delta[i])
    s.log.push(e)
    s.done = ++s.n === rounds[s.mode]
    return e
  }

  return { ids, types, type, strength, name, skills, card, rounds, prizes, random, pick,
    create, view, moves, power, formation, place, shot, basket, step }
})()
