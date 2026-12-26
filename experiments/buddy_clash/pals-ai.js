// Opponents receive a public view and a private stream of tie breaks.
globalThis.chooseMove = (v, pal, rng) => {
  const { moves, strength, type, pick, power, prizes, place, shot, basket } = Clash
  const options = moves(v)
  const bold = pal === 'poppy'
  const sleepy = pal === 'moss'
  if (sleepy && rng() < .72) return pick(options, rng)

  function best(value) {
    let high = -Infinity, choice
    for (const move of options) {
      const score = value(move) + rng() * .03
      if (score > high) {
        high = score
        choice = move
      }
    }
    return choice
  }

  switch (v.mode) {
    case 'rush': {
      // Poppy likes to lead. Pip saves useful matches for bigger pots.
      if (bold) return rng() < .3 ? pick(options, rng) : best(m => power(v, m.id))
      const weight = prizes[v.n]
      return best(({ id }) => {
        const future = v.favors.slice(v.n + 1).reduce((max, t, i) =>
          t === type(id) ? Math.max(max, prizes[v.n + 1 + i]) : max, 0)
        const cost = v.n >= 3 ? .5 : weight === 1 ? 1.65 : weight === 2 ? .72 : .18
        return power(v, id) - cost * strength(id) - future * .53 + rng() * 1.9
      })
    }
    case 'heist': {
      const quick = v.pot && strength(v.last[v.p]) <= strength(v.last[1 - v.p])
      const top = Math.max(...v.hand.map(strength))
      const chance = bold ? .68 : v.pot < top ? .07 : quick ? .93 : v.pot < 7 ? .55 : .8
      if (v.pot && rng() < chance) return options.at(-1)
      if (bold) return best(m => m.grab ? -1 : strength(m.id))
      return best(({ id }) => {
        if (!id) return -10
        const safe = 10 - v.pot
        const value = strength(id)
        const bait = v.perks && ['orbot', 'cubot'].includes(id) ? 2 : 0
        if (!v.pot) return -value + rng() * 1.4
        if (safe <= 3 && v.perks && ['chip', 'chao'].includes(id)) return 4.5
        return value + bait + (value === safe - 2 ? .6 : 0) + rng() * 1.3
      })
    }
    case 'team':
      return best(m => {
        const gain = place(v, m)
        if (bold) return strength(m.id) + gain * .65 + rng() * 2
        const rival = { ...v, p: 1 - v.p }
        const denial = Math.max(0, ...v.teams[rival.p].map((id, slot) =>
          id ? 0 : place(rival, { id: m.id, slot })))
        return gain + denial * .29 + rng() * 1.3
      })
    case 'panic':
      return best(m => {
        const result = shot(v, m)
        if (bold) return result.value + strength(m.id) * .38 + rng() * 1.6
        // At the last light, sending the next player into a drain is worth a point.
        return result.value + (v.dark.length === 5 && !result.drain ? 1 : 0) + rng() * .9
      })
    case 'picnic': {
      const margin = (id, take) => {
        const ours = basket(v, id, take).value
        const theirs = basket(v, id, take === 'single' ? 'pair' : 'single', 1 - v.p).value
        return ours - (bold ? .15 : 1) * theirs
      }
      if (v.single) return best(m => margin(v.single, m.take) + rng() * (bold ? 2 : .5))
      return best(m => Math.min(margin(m.id, 'single'), margin(m.id, 'pair')) + rng() * (bold ? 3 : 1))
    }
  }
}
