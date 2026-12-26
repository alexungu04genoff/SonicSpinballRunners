(() => {
  'use strict'
  const $ = sel => document.querySelector(sel)
  const app = $('#app'), panel = $('#panel')
  const { data, metrics } = Journal
  const C = Clash
  const modes = Object.keys(Tables)
  const esc = text => String(text).replaceAll('&', '&amp;').replaceAll('<', '&lt;').replaceAll('"', '&quot;')
  const icons = {
    book: '<path d="M12 6Q7 2 2 5v15q5-3 10 0 5-3 10 0V5q-5-3-10 1v14"/>',
    cards: '<rect x="7" y="3" width="13" height="17" rx="2" transform="rotate(10 13 12)"/><path d="m6 5-4 1 2 16 8-1m1-13 3 4-4 3-2-4z"/>',
    back: '<path d="m10 5-7 7 7 7M3 12h18"/>',
    next: '<path d="m9 5 7 7-7 7"/>',
    previous: '<path d="m15 5-7 7 7 7"/>',
    close: '<path d="m6 6 12 12M6 18 18 6"/>',
    play: '<path d="M6 4v16l14-8z" fill="currentColor"/>',
    replay: '<path d="M4 11a8 8 0 1 1 2 7M4 5v7h7"/>',
    star: '<path d="m12 2 3 6 7 1-5 5 1 7-6-3-6 3 1-7-5-5 7-1z" fill="currentColor"/>',
    clock: '<circle cx="12" cy="12" r="9"/><path d="M12 6v6l4 2"/>',
    die: '<g transform="rotate(-13 12 12)"><rect x="3" y="3" width="18" height="18" rx="4"/><path stroke-width="3.6" d="M8 8h0m8 0h0m-4 4h0m-4 4h0m8 0h0"/></g>',
    gear: '<path d="m10 2 4 .1.6 2.6 2 .9 2.4-1.3 2 3-1.5 2 .6 2.1 2 1.1-.8 3.6-2.6.1-1.4 1.7.3 2.6-3.5 1.4-1.5-2h-2.1l-1.8 2-3.3-2 .5-2.4-1.2-1.7-2.5-.5-.4-3.8 2.1-1 .6-2L3.4 6l2.7-2.1 2.3 1L10 4Z"/><circle cx="12" cy="12" r="3"/>',
    eye: '<path d="M2 12Q12 -2 22 12 12 26 2 12Z"/><circle cx="12" cy="12" r="3"/>',
    history: '<path d="M4 11a8 8 0 1 1 2 7M3 5v7h6M12 8v5l3 2"/>',
    learn: '<path d="m2 9 10-5 10 5-10 5zM6 12v5q6 5 12 0v-5m4-3v7"/>'
  }
  const icon = key => `<svg class="icon" aria-hidden="true" viewBox="0 0 24 24">${icons[key]}</svg>`
  const btn = (act, text, cls = '', other = '') => `<button type="button" class="${cls}" data-act="${act}" ${other}>${text}</button>`
  const iconBtn = (act, key, title) => btn(act, icon(key), 'round', `aria-label="${title}" title="${title}"`)
  const palArt = (id, mood) => `<span class="pal">${gardenPal(id, mood)}</span>`
  const dots = (t, text = t) => `<b class="type ${t}">${text}</b>`
  const modeTitle = m => `<img class="stamp" src="covers/${m}.svg" alt="">${Tables[m].title}`
  const seed = () => String(Math.floor(Math.random() * 900000 + 100000))
  const reduced = matchMedia('(prefers-reduced-motion: reduce)')
  let speed = reduced.matches ? 0 : 1, useKit = true
  let mode = 'rush', pal = 'poppy', perks = true, guide = false
  let game, bot, sealed, selected, reveal, thinking, timer, toastTimer
  let tab = 'compare', reviewMode = mode, binderMode = mode, inspected, pendingImport
  let panelBack, previousFocus, paused = false
  const prints = new Map()
  const kitReady = () => typeof window.BuddyCardsV1?.mount === 'function'
  const motionOff = () => !speed || reduced.matches
  const t = () => Tables[mode]
  const rival = () => Pals[pal].name
  const decode = text => text.replaceAll('@0', 'You').replaceAll('@1', rival())
  const view = () => C.view(game, 0)
  const outcome = scores => scores[0] > scores[1] ? 'You win!' : scores[0] < scores[1] ? rival() + ' wins!' : 'A draw!'
  function notify(message) {
    clearTimeout(toastTimer)
    const toast = $('#toast')
    if (toast.matches(':popover-open')) toast.hidePopover()
    toast.textContent = message
    toast.showPopover()
    toastTimer = setTimeout(() => toast.hidePopover(), 3200)
  }
  function save() {
    if (!Journal.save()) {
      if ($('#save-state')) $('#save-state').textContent = 'Session only. Export to keep changes.'
      notify('Session only. Export your journal to keep it.')
    }
  }

  // Local classic scripts also work under file://. Optional art can arrive independently.
  for (const file of ['catalog', 'kit']) {
    const script = document.createElement('script')
    script.src = '../buddy_cards/' + file + '.js'
    script.async = false
    document.head.append(script)
  }
  const print = (id = '', kind = 'play') => `<span class="print" data-print="${id}" data-kind="${kind}"></span>`
  function clear(root) {
    for (const [host, mount] of prints) if (root.contains(host)) {
      mount.destroy()
      prints.delete(host)
    }
  }
  function show(root, html, tableMode = mode) {
    clear(root)
    root.innerHTML = html
    for (const host of root.querySelectorAll('[data-print]')) {
      const { print: id, kind } = host.dataset
      const artist = window.BuddyCatalog?.find(c => c.id === id)
      const card = id ? { ...artist, ...C.card(id, tableMode, game ? game.perks : true) } : null
      const options = { view: kind, interactive: false, reducedMotion: motionOff() }
      let mount
      if (useKit && kitReady()) {
        try { mount = BuddyCardsV1.mount(host, card, options) }
        catch { host.replaceChildren() }
      }
      if (!mount?.destroy) mount = ClashFallback.mount(host, card, options)
      prints.set(host, mount)
    }
  }
  function home() {
    dismiss()
    clearTimeout(timer)
    game = null
    selected = null
    thinking = false
    document.body.className = 'home'
    show(app, `<div class="workshop">
      <nav class="corners">
        ${btn('binder', icon('cards') + ' Card binder')}
        <div>${btn('journal', icon('book') + ' Journal')}${iconBtn('settings', 'gear', 'Settings')}</div>
      </nav>
      <h1><img src="logo.svg" alt="Buddy Clash · Card Game Workshop"></h1>
      <section class="posters" aria-label="Choose a game">
        ${modes.map((m, i) => `<button data-act="setup:${m}" class="poster" style="--s:${i-2};--h:${Math.abs(i-2)};--color:${Tables[m].color}">
          <span class="cover"><img src="covers/${m}.svg" alt="">${data.favorite === m ? `<span class="fav">${icon('star')}</span>` : ''}</span>
          <span class="time">${icon('clock')}${Tables[m].time} min</span>
          <strong>${Tables[m].title}</strong><span class="blurb">${Tables[m].short}</span>
        </button>`).join('')}
      </section>
      <footer>${btn('surprise', icon('die') + ' Surprise me!', 'gold lucky')}</footer>
      <div class="prop deck" aria-hidden="true">${print('', 'back')}</div>
      <div class="prop rings" aria-hidden="true"><i></i><i></i><i></i></div>
    </div>`)
  }

  function modal(title, body, cls = '', back = null) {
    if (!panel.open) {
      previousFocus = document.activeElement
      clearTimeout(timer)
      paused = true
    }
    panelBack = back
    panel.className = cls
    show(panel, `<header><h2 id="heading">${title}</h2>${iconBtn('close', 'close', 'Close')}</header>${body}`, cls === 'inspect' ? binderMode : mode)
    if (!panel.open) panel.showModal()
    panel.scrollTop = 0
    const focus = panel.querySelector('[data-focus]') || panel.querySelector('button')
    focus.focus({ preventScroll: true })
  }
  function dismiss() {
    if (!panel.open) return
    clear(panel)
    panel.close()
    panel.innerHTML = ''
    paused = false
    const target = previousFocus?.isConnected ? previousFocus :
      app.querySelector('[data-act="' + previousFocus?.dataset?.act + '"]') || app.querySelector('.option:enabled')
    target?.focus({ preventScroll: true })
    if (game && thinking && !game.done) queueBot()
  }
  function setup(m, keepSeed = '') {
    mode = m
    modal(modeTitle(m), `<p class="pitch">${t().pitch} Most ${t().unit} wins.</p><h3>Choose your opponent</h3>
      <div class="rivals">${Object.entries(Pals).map(([id, info]) =>
        btn('pal:' + id, `${palArt(id)}<strong>${info.name}</strong><b>${info.trait}</b><span>${info.style}</span>`,
          '', `aria-pressed="${pal === id}"`)).join('')}</div>
      <div class="settings-line"><label><input id="perks" type="checkbox" ${perks ? 'checked' : ''}> Buddy abilities</label>
        <label>Seed <input type="text" id="seed" placeholder="Random" maxlength="24" value="${esc(keepSeed)}"></label></div>
      <div class="actions">${btn('rules', icon('book') + ' Rules')}${btn('learn', icon('learn') + ' Learn to play')}
        ${btn('play', icon('play') + ' Play match', 'gold', 'data-focus')}</div>`, 'setup')
    panel.style.setProperty('--color', t().color)
  }
  function settings() {
    modal('Settings', `<h3>Animation speed</h3>
      <div class="actions">${['Instant', 'Normal', 'Fast'].map((label, i) =>
        btn('speed:' + i, label, '', `aria-pressed="${speed === i}"`)).join('')}</div>
      <h3>Card design</h3><div class="actions">${btn('kit:0', 'Workshop', '', `aria-pressed="${!useKit || !kitReady()}"`)}
      ${btn('kit:1', 'Buddy Cards V1', '', kitReady() ? `aria-pressed="${useKit}"` : 'disabled')}</div>
      <p>${kitReady() ? 'Both card designs use the same rules.' : 'The optional artist kit is unavailable. Workshop cards are ready.'}</p>
      <h3>Controls</h3><p>Click a card or use the arrow keys and Enter. Press Esc to go back. In a match, use 1–5 to select cards and I to inspect.</p>
      <p>Gamepad · D-pad to move, A to choose, B to go back and Y to inspect. Press a button to connect.</p>`, 'small')
  }
  function rules() {
    const from = panel.className === 'setup' && panel.open
    const saved = $('#seed')?.value || ''
    const back = from ? () => setup(mode, saved) : null
    modal(modeTitle(mode), `<p class="pitch">Most ${t().unit} wins. Equal scores draw.</p>
      <ol>${t().rules.map(rule => `<li>${rule}</li>`).join('')}</ol>
      <p>${perks ? 'Card abilities are on. Each card shows its own bonus.' : 'Simple rules. All Buddy abilities are off.'}</p>
      <div class="actions">${game && !game.done ? btn('guide', guide ? 'Hide tips' : 'Show tips') : ''}
      ${btn('close', from ? 'Choose opponent' : 'Back to table', 'gold', 'data-focus')}</div>`, 'small', back)
  }
  function binder() {
    binderMode = game ? mode : binderMode
    modal('Card binder', `<p class="pitch">All 18 starters are free. Choose a Buddy to see both sides of its story.</p>
      <div class="binder">${[...C.ids].sort((a,b) => ClashCards[a].number - ClashCards[b].number).map(id => {
        const c = ClashCards[id]
        return btn('inspect:' + id, `<img src="${c.art}" alt=""><span>${c.name}</span>${dots(c.game.type, c.game.type + ' · ' + c.game.strength)}`)
      }).join('')}</div>`, 'large')
  }
  function inspect(id, fromBinder = false, collection = false) {
    inspected = id
    const c = ClashCards[id]
    const pv = game ? game.perks : true
    const ability = C.card(id, binderMode, pv).game.abilityText
    modal(c.name, `<div class="detail"><div>${print(id, collection ? 'collection' : 'play')}</div>
      <section><h3>No. ${c.number} · ${c.rarity}</h3>
      ${dots(C.type(id), C.type(id) + ' · ' + C.strength(id))}
      <p><b>${Tables[binderMode].title}</b><br>${ability || (pv ? 'No special ability.' : 'Abilities are off.')}</p>
      ${game ? '' : `<div class="actions">${btn('cycle-mode', 'Change game ' + icon('next'))}</div>`}
      <p><b>Pinball · Level 1</b><br>${c.pinballText}</p><p><i>${c.flavorText}</i></p>
      ${btn('flip:' + (collection ? 'play' : 'collection'), collection ? 'Play view' : 'Collection view', 'gold', 'data-focus')}</section></div>`, 'inspect', fromBinder ? binder : null)
  }

  function journal(next = 'compare', m = mode) {
    tab = next
    reviewMode = m
    const row = data.reviews[m]
    const tabs = `<div class="tabs">${['compare', 'review', 'history'].map((key,i) =>
      btn('tab:' + key, ['Compare', 'Rate a game', 'Match history'][i], '', `aria-pressed="${key === tab}"`)).join('')}</div>`
    let body
    if (tab === 'compare') {
      body = `<div class="scroll"><table><thead><tr><th>Rating / 5</th>${modes.map(k =>
        `<th>${btn('review:' + k, `<img src="covers/${k}.svg" alt="">${Tables[k].title}${data.favorite === k ? ' ★' : ''}`)}</th>`).join('')}</tr></thead>
        <tbody>${metrics.map((metric, i) => `<tr><th>${metric}</th>${modes.map(k => `<td>${data.reviews[k].ratings[i] || '–'}</td>`).join('')}</tr>`).join('')}</tbody></table></div>
        <p>Click a game to rate it. Higher frustration means more frustration. Rate duration by how well it fits.</p>
        ${modes.filter(k => data.reviews[k].notes).map(k => `<p class="notes"><b>${Tables[k].title}</b> · ${esc(data.reviews[k].notes)}</p>`).join('')}`
    } else if (tab === 'history') {
      body = `<p>Last 100 completed matches. Replay a deal with the same opponent and rules.</p>
        <div class="history">${data.history.map((h, i) => `<div>${modeTitle(h.mode)} <span>${h.scores.join(' – ')} vs ${Pals[h.pal].name}
          <small>${new Date(h.date).toLocaleDateString()} · ${h.perks ? 'Abilities' : 'Simple'} · Seed ${h.seed}</small></span>
          ${btn('replay:' + i, 'Replay')}</div>`).join('') || '<p>No matches yet.</p>'}</div>`
    } else {
      body = `<div class="tabs">${modes.map(k => btn('review:' + k, Tables[k].title, '', `aria-pressed="${k === m}"`)).join('')}</div>
        <div class="rating">${metrics.map((metric, i) => `<div><span>${metric}</span>${[1,2,3,4,5].map(n =>
          btn('rate:' + i + ':' + n, n, '', `aria-pressed="${row.ratings[i] === n}" aria-label="${metric} ${n} of 5"`)).join('')}</div>`).join('')}</div>
        <p>1 low · 5 high. Rate duration by fit and frustration by intensity. Select again to clear.</p>
        <label>Notes<textarea maxlength="3000" id="notes" rows="3" placeholder="What made you want one more round?">${esc(row.notes)}</textarea></label>
        <div class="actions">${btn('favorite', icon('star') + (data.favorite === m ? ' Your favorite' : ' Make favorite'), '', `aria-pressed="${data.favorite === m}"`)}
        ${btn('close', 'Done', 'gold')}</div>`
    }
    modal('Play journal', tabs + body + `<div class="file">
      ${btn('export', 'Export JSON')}${btn('import', 'Import JSON')}<input type="file" id="load" accept="application/json,.json" hidden>
      <small id="save-state">${Journal.available ? 'Changes save in this browser.' : 'Session only. Export to keep changes.'}</small></div>`, 'large')
  }
  async function loadJournal(file) {
    try {
      if (file.size > 200000) throw Error()
      pendingImport = Journal.parse(await file.text())
      modal('Replace your journal?', `<p>This file contains ${pendingImport.history.length} matches. Importing replaces all current ratings, notes, favorite and history.</p>
        <div class="actions">${btn('close', 'Cancel')}${btn('replace', 'Import journal', 'gold')}</div>`, 'small', () => journal(tab, reviewMode))
    } catch { notify('Invalid journal. Your notes are unchanged.') }
  }

  function start(nextSeed, learn = false) {
    dismiss()
    clearTimeout(timer)
    game = C.create(mode, nextSeed || seed(), perks)
    bot = C.random(mode + '/' + game.seed + '/rival')
    guide = learn
    selected = null
    reveal = false
    document.body.className = 'playing ' + mode
    document.body.style.setProperty('--felt', t().felt)
    document.body.style.setProperty('--color', t().color)
    advance()
  }
  function advance() {
    thinking = !game.done && game.turn === 1
    // Commit before enabling the player's controls, including when learning or replaying.
    sealed = !game.done && game.turn === null ? chooseMove(C.view(game, 1), pal, bot) : null
    render()
    if (thinking) queueBot()
  }
  function queueBot() {
    clearTimeout(timer)
    timer = setTimeout(() => {
      if (!paused && thinking) play(chooseMove(C.view(game, 1), pal, bot))
    }, speed === 1 ? 1150 : speed === 2 ? 520 : 30)
  }
  function play(move) {
    const v = C.view(game, game.turn ?? 0)
    if (!C.moves(v).some(m => Object.keys(m).every(k => m[k] === move[k]))) return
    const simultaneous = game.turn === null
    C.step(game, move, sealed)
    selected = null
    thinking = false
    if (game.done) {
      data.history.unshift({ mode, seed: game.seed, pal, perks, scores: game.scores, date: Date.now() })
      data.history.length = Math.min(data.history.length, 100)
      save()
    }
    reveal = simultaneous || (['team', 'panic'].includes(mode) && game.n === C.rounds[mode] / 2)
    if (reveal) render()
    else advance()
  }

  function tip() {
    const n = game.n
    // The lesson follows the live preview, so every example uses this deal.
    if (selected) {
      const v = view()
      if (mode === 'team') {
        const options = C.moves(v).filter(m => m.id === selected)
        const best = options.sort((a, b) => C.place(v, b) - C.place(v, a))[0]
        const bonus = C.place(v, best) - C.strength(selected)
        return C.name(selected) + ' has ' + C.strength(selected) + ' strength. ' +
          (bonus ? 'The ' + v.row[best.slot] + ' seat adds ' + bonus + ' in bonuses.' : 'No bonuses here. Try another card or pick a seat.')
      }
      if (mode === 'panic') {
        const [left, right] = [-1, 1].map(dir => C.shot(v, { id: selected, dir }))
        if (left.target === right.target) return 'Three steps reach the opposite bumper in either direction. Try another card to change course.'
        if (left.drain && right.drain) return 'Both flips drain. Try another Buddy before giving up points.'
        if (left.drain || right.drain) return 'The ' + (left.drain ? 'left' : 'right') + ' flip drains. The other one scores and leaves fewer safe bumpers.'
        return 'L and R mark your landings. Match the Type for +2. The bumper goes dark after the hit.'
      }
      if (mode === 'picnic') return 'Check your payout in both cases. Pick a different solo Buddy to try another split, then serve.'
    }
    let i = Math.floor(n / 2)
    if (mode === 'rush') i = n
    if (mode === 'heist') i = !game.pot ? 0 : n === 1 ? 1 : 2
    if (mode === 'panic' && n >= 10) i = 3
    if (mode === 'picnic') i = game.single ? 1 : n < 2 ? 0 : 2
    return t().guide[Math.min(t().guide.length - 1, i)]
  }
  function preview(event) {
    const coach = $('.coach span')
    if (!coach || game.turn !== null) return
    const id = event.target.closest('.option')?.querySelector('[data-print]').dataset.print
    if (!id) { coach.textContent = tip(); return }
    const v = view()
    const value = C.strength(id)
    if (mode === 'rush') {
      const match = C.type(id) === v.favors[v.n] ? 2 : 0
      const total = C.power(v, id)
      const bonus = total - value - match
      coach.textContent = C.name(id) + ' · ' + value + ' strength' + (match ? ' + 2 for Type' : '') +
        (bonus ? ' + ' + bonus + ' for ability' : '') + ' = ' + total + '. Win ' + C.prizes[v.n] + ' this round.'
    } else {
      const room = 10 - v.pot - value
      const risk = room <= 0 ? 'the vault will burst!' : room >= 5 ?
        'even a 5 is safe.' : 'a rival card of ' + room + ' or less keeps the vault safe.'
      coach.textContent = C.name(id) + ' adds ' + value + '. If both sneak, ' + risk
    }
  }
  function turnLabel() {
    const n = game.n + 1
    if (mode === 'team') return 'Team ' + Math.ceil(n / 6) + ' of 2'
    if (mode === 'panic') return 'Ball ' + Math.ceil(n / 8) + ' · Flip ' + (game.n % 8 + 1) + '/8'
    if (mode === 'picnic') return 'Tray ' + Math.ceil(n / 2) + ' of 6'
    return 'Turn ' + n + ' of ' + C.rounds[mode]
  }
  function score(e) {
    const [you, cpu] = game.scores
    const d = game.done ? cpu - you : e && e.delta[1] - e.delta[0]
    const surprise = mode === 'team' ? 8 : mode === 'picnic' ? 4 : 5
    const mood = !e || (!game.done && e.p !== null && !d) ? 'idle' :
      !game.done && Math.abs(d) >= surprise ? 'wow' : d > 0 ? 'win' : d < 0 ? 'lose' : 'wow'
    return `<div class="score">
      <div class="points"><span>You</span><strong>${you}</strong></div>
      <span class="counter">${game.done ? 'Final score' : reveal ? e.title : turnLabel()}<small>${t().unit}</small></span>
      <div class="points"><strong>${cpu}</strong><span>${rival()}</span></div>
      <div class="opponent">${palArt(pal, mood)}<span>${Pals[pal][mood]}</span></div>
    </div>`
  }
  function logLine(e) {
    const ids = e.p === null ? e.ids.map((id, i) => id ? C.name(id) + (e.totals ? ' ' + e.totals[i] : '') : 'Grab').join(' vs ') + ' · ' : ''
    return esc(ids + decode(e.text))
  }
  function showLog() {
    modal('Match log', `<p>Seed ${game.seed} · ${perks ? 'Abilities' : 'Simple rules'} · vs ${rival()}</p>
      ${game.log.map(e => `<p><b>${e.title} · ${e.delta.join(' – ')}</b><br>${logLine(e)}</p>`).join('') || '<p>No cards played yet.</p>'}`, 'small')
  }
  function result() {
    return `<div class="finish">${palArt(pal, game.scores[1] > game.scores[0] ? 'win' : 'wow')}
      <h2>${outcome(game.scores)}</h2><p>${game.scores.join(' – ')} ${t().unit} · Seed ${game.seed}</p>
      <div class="actions">${btn('rate-game', icon('star') + ' Rate game')}${btn('rematch', icon('replay') + ' Rematch', 'gold', 'data-focus')}</div>
      <div class="actions">${btn('home', 'Workshop')}${btn('restart', 'Same deal')}</div></div>`
  }
  function showdown(e) {
    if (e.p !== null) {
      const summary = e.teams ? e.teams.map((line, p) => `<div class="row"><b>${p ? rival() : 'You'}</b>
        ${line.map(id => btn('inspect:' + id, `<img src="${ClashCards[id].art}" alt="">${dots(C.type(id), C.name(id))}`, 'seat taken')).join('')}</div>`).join('')
        : `<div class="ball-summary"><i class="ball"></i>Drains · ${game.log.filter(entry => entry.drain).length}</div>`
      return `<h2>${e.title} complete!</h2><section>${summary}</section>
        <div class="call">${decode(e.text)}<br>${game.turn ? rival() + ' starts' : 'You start'} the second ${e.teams ? 'draft' : 'Ball'}.</div>
        ${btn('continue', (e.teams ? 'Draft team 2' : 'Launch Ball 2') + icon('next'), 'gold', 'data-focus')}`
    }
    return `<div class="showdown">${e.ids.map((id, p) => `<section><b>${p ? rival() : 'You'}</b>
      ${id ? print(id) : '<div class="grab">Grab!</div>'}<strong>${e.totals ? 'Total ' + e.totals[p] : '+' + e.delta[p] + ' Rings'}</strong></section>`).join('<em>VS</em>')}</div>
      <div class="call">${decode(e.text)}</div>${btn('continue', (game.done ? 'Results' : 'Next turn') + icon('next'), 'gold', 'data-focus')}`
  }
  function choice(id, i, caption, disabled = false) {
    const card = C.card(id, mode, perks)
    return `<div class="tile ${selected === id ? 'chosen' : ''}" style="--i:${i}">
      ${btn('pick:' + id, print(id) + `<span class="caption">${caption}</span>`, 'option',
        `aria-label="${esc(card.name + ', ' + card.game.type + ' ' + card.game.strength + '. ' + card.game.abilityText + ' ' + caption)}" ${disabled ? 'disabled' : ''}`)}
      ${iconBtn('inspect:' + id, 'eye', 'Inspect ' + card.name)}
    </div>`
  }
  function rush(v) {
    return `<div class="runway">${C.prizes.map((prize, i) =>
      `<div class="${i < v.n ? 'spent' : i === v.n ? 'now' : ''}"><span><i class="ring"></i>${prize}</span>${dots(v.favors[i])}</div>`).join('')}</div>
      <div class="call">${dots(v.favors[v.n], v.favors[v.n] + ' +2')} Pick a card to duel for ${C.prizes[v.n]} ${C.prizes[v.n] === 1 ? 'Ring' : 'Rings'}.</div>
      <div class="hand">${v.hand.map((id, i) => choice(id, i, 'Total ' + C.power(v, id))).join('')}</div>`
  }
  function heist(v) {
    const gap = v.pot && C.strength(v.last[0]) - C.strength(v.last[1])
    const edge = !gap ? 'Both get 0' : (gap < 0 ? 'You' : rival()) + ' get' + (gap < 0 ? '' : 's') + ' 3'
    return `<div class="vault"><div><strong><i class="ring"></i>${v.pot} / 10</strong>
      <div class="meter">${Array.from({ length: 10 }, (_,i) => `<i class="${i < v.pot ? 'full' : ''}"></i>`).join('')}</div></div>
      ${btn('grab', 'Grab ' + v.pot, 'gold', v.pot ? '' : 'disabled')}</div>
      <div class="call">${v.pot ? 'Double grab? ' + edge + '. Sneak or steal!' : 'Both sneak. Hit 10 to split. Go over and bust!'}</div>
      <div class="hand">${v.hand.map((id, i) => choice(id, i, 'Sneak +' + C.strength(id))).join('')}</div>`
  }
  function team(v) {
    const rows = [1, 0].map(p => `<div class="row"><b>${p ? rival() : 'You'}<small>${C.formation(v, v.teams[p])} pts</small></b>
      ${v.teams[p].map((id, slot) => {
        if (id) return btn('inspect:' + id, `<img src="${ClashCards[id].art}" alt="">${dots(C.type(id), C.name(id))}`, 'seat taken')
        const preview = selected && !p ? ' +' + C.place(v, { id: selected, slot }) : ''
        return btn('seat:' + slot, dots(v.row[slot]) + preview, 'seat', !preview ? 'disabled' : '')
      }).join('')}</div>`).join('')
    return `<div class="lineup">${rows}</div><div class="call">${thinking ? rival() + ' is drafting…' : selected ? 'Pick a seat on your row. Bonuses included.' : 'Pick a Buddy. Match seats or neighbors for +2. All Types +4.'}</div>
      <div class="hand">${v.market.map((id, i) => choice(id, i, C.type(id) + ' · ' + C.strength(id), thinking)).join('')}</div>`
  }

  function panic(v) {
    const targets = selected ? [-1, 1].map(dir => C.shot(v, { id: selected, dir })) : []
    const flipper = i => {
      const shot = targets[i]
      const text = !shot ? 'Pick a card' : shot.drain ? 'Drain · give ' + -shot.value : v.colors[shot.target] + ' · +' + shot.value
      return btn('flip-ball:' + (i ? 1 : -1), `<b>${i ? 'Right ↻' : '↺ Left'}</b><span>${text}</span>`,
        'flipper' + (shot?.drain ? ' drain' : ''), !shot ? 'disabled' : '')
    }
    const bumpers = v.points.map((value, i) => {
      const aim = targets.map((shot, j) => shot.target === i ? ['L','R'][j] : '').join('')
      const dark = v.dark.includes(i)
      return `<span class="bumper b${i} ${aim ? 'aim' : ''} ${dark ? 'dark' : v.colors[i]}">
        ${dark ? 'Drain' : v.colors[i] + ' ' + value}${i === v.ball ? '<i class="ball"></i>' : ''}${aim ? `<i class="aim-label">${aim}</i>` : ''}</span>`
    }).join('')
    return `<div class="machine">${flipper(0)}<div class="orbit">${bumpers}<em>${selected ? C.strength(selected) + (C.strength(selected) === 1 ? ' step' : ' steps') : 'FLIP!'}</em></div>${flipper(1)}</div>
      <div class="call">${thinking ? rival() + ' is aiming…' : selected ? 'Flip left or right. Match the Type for +2.' : 'Pick a card to aim. Its strength sets the distance.'}</div>
      <div class="hand">${v.hand.map((id, i) => choice(id, i, C.type(id) + ' · ' + C.strength(id), thinking)).join('')}</div>`
  }
  function picnic(v) {
    const single = v.single || selected
    const stamps = `<div class="stamps">${v.meals.map((meal,p) =>
      `<div>${p ? rival() : 'You'} ${C.types.map(type => dots(type, type + ' ' + (meal.filter(id => C.type(id) === type).length % 3) + '/3')).join('')}</div>`).join('')}</div>`
    const tray = single ? [single, ...v.tray.filter(id => id !== single)] : v.tray
    const guest = v.single ? game.turn : 1
    const offers = !single ? [] : ['single', 'pair'].map((take, i) => {
      const a = C.basket(v, single, take, guest)
      const b = C.basket(v, single, i ? 'single' : 'pair', 1 - guest)
      const text = (guest ? 'If ' + rival() + ' takes the ' : 'Take the ') + (i ? 'pair' : 'tart')
      const points = `<span>You +${guest ? b.value : a.value} · ${rival()} +${guest ? a.value : b.value}</span>`
      return btn('take:' + take, `<b>${text}</b>${points}`, 'offer', !v.single || thinking ? 'disabled' : '')
    })
    return `${stamps}<div class="call">${thinking ? rival() + ' is deciding…' :
      v.single ? 'Choose your share. ' + rival() + ' gets the rest.' :
      'Put one card with the +3 tart. ' + rival() + ' picks first.'}</div>
      <div class="hand ${single ? 'split' : ''}">${tray.map((id, i) =>
        choice(id, i, single ? (i ? 'Pair' : 'Tart +3') : C.type(id) + ' · ' + C.strength(id), thinking)).join('')}</div>
      <div class="offers">${single ? offers.join('') : 'Every third card of one Type earns 5 extra berries.'}
      ${selected && !v.single ? btn('serve', 'Serve this split', 'gold', 'data-focus') : ''}</div>`
  }
  function bounce(path) {
    const ball = $('.machine .ball')
    if (!ball || motionOff()) return
    const end = ball.closest('.bumper').getBoundingClientRect()
    const frames = path.map(i => {
      const from = $('.b' + i).getBoundingClientRect()
      return { translate: (from.x - end.x) + 'px ' + (from.y - end.y) + 'px' }
    })
    ball.animate(frames, { duration: (180 + path.length * 52) / speed, easing: 'ease-out' })
  }
  function render() {
    const e = game.log.at(-1)
    const done = game.done && !reveal
    const table = reveal ? showdown(e) : done ? result() : ({ rush, heist, team, panic, picnic })[mode](view())
    const foot = game.turn === null ? `<span class="sealed">${print('', 'back')}${rival()} has locked in.</span>` : ''
    const recap = !done && !reveal && e ? game.log.slice(game.turn === null ? -1 : -2).map(item =>
      `<span>${logLine(item)}</span>`).join('') : ''
    const oldFocus = document.activeElement?.dataset.act
    const moved = app.querySelector('.felt')?.dataset.turn !== String(game.n)
    show(app, `<nav class="bar">${btn('home', icon('back') + '<span>Workshop</span>', '', 'aria-label="Workshop"')}
      <h1>${modeTitle(mode)}</h1><div>${btn('rules', icon('book') + '<span>Rules</span>', '', 'aria-label="Rules"')}
      ${iconBtn('binder', 'cards', 'Card binder')}${iconBtn('restart', 'replay', 'Restart deal')}${iconBtn('settings', 'gear', 'Settings')}</div></nav>
      <section class="felt ${reveal ? 'reveal' : ''} ${moved ? 'dealing' : ''}" data-turn="${game.n}">${score(e)}
        ${guide && !reveal && !done ? `<div class="coach">${icon('learn')}<span>${tip()}</span>${iconBtn('guide', 'close', 'Hide tips')}</div>` : ''}
        <div class="stage">${table}</div>
        <div class="recap" aria-live="polite">${recap || (done && e ? logLine(e) : '')}</div>
      </section>
      <div class="match-foot"><span>Seed ${game.seed} · ${perks ? 'Abilities' : 'Simple'}</span>
      ${!reveal && !done ? foot : ''}${btn('log', icon('history') + ' Match log')}</div>`)
    if (moved && e?.path) bounce(e.path)
    const focus = app.querySelector('[data-focus]') ||
      (selected && (app.querySelector('.seat:not(.taken):enabled, .flipper:enabled') || app.querySelector('.chosen .option'))) ||
      (oldFocus && app.querySelector('[data-act="' + oldFocus + '"]:not(:disabled)')) ||
      app.querySelector('.stage button.option:not(:disabled)')
    if (focus && !thinking) focus.focus({ preventScroll: true })
  }

  function confirmAction(question, action) {
    modal(question, `<p>Your current match will end without a result.</p><div class="actions">
      ${btn('close', 'Keep playing', '', 'data-focus')}${btn(action, 'Continue', 'gold')}</div>`, 'small')
  }
  function choose(id) {
    if (thinking || game.done || reveal) return
    if (game.single) return play({ take: id === game.single ? 'single' : 'pair' })
    if (game.turn === null) return play({ id })
    selected = id === selected ? null : id
    render()
  }
  function act(action, el) {
    const [key, a, b] = action.split(':')
    switch (key) {
      case 'setup': return setup(a)
      case 'surprise': return setup(C.pick(modes, Math.random))
      case 'pal':
        pal = a
        panel.querySelectorAll('.rivals button').forEach(button => button.setAttribute('aria-pressed', button === el))
        return
      case 'play':
      case 'learn': {
        const input = $('#seed')
        if (!/^[\w-]{0,24}$/.test(input.value.trim())) {
          input.setCustomValidity('Use up to 24 letters, numbers, underscores or hyphens.')
          return input.reportValidity()
        }
        return start(input.value.trim(), key === 'learn')
      }
      case 'home':
        if (game && !game.done) return confirmAction('Leave this match?', 'leave')
        return home()
      case 'leave': return home()
      case 'restart':
        if (!game.done && game.n) return confirmAction('Restart this deal?', 'again')
        return start(game.seed, guide)
      case 'again': return start(game.seed, guide)
      case 'rematch': return start()
      case 'rules': return rules()
      case 'guide':
        guide = !guide
        dismiss()
        return render()
      case 'log': return showLog()
      case 'binder': return binder()
      case 'inspect':
        binderMode = mode
        return inspect(a, panel.open, panel.open)
      case 'cycle-mode':
        binderMode = modes[(modes.indexOf(binderMode) + 1) % modes.length]
        return inspect(inspected, !!panelBack)
      case 'flip': return inspect(inspected, !!panelBack, a === 'collection')
      case 'settings': return settings()
      case 'speed':
      case 'kit':
        if (key === 'kit') useKit = !!Number(a)
        else speed = Number(a)
        document.documentElement.dataset.speed = speed
        if (game) render()
        else {
          dismiss()
          home()
        }
        return settings()
      case 'close': return panelBack ? panelBack() : dismiss()
      case 'journal': return journal()
      case 'tab': return journal(a, reviewMode)
      case 'review': return journal('review', a)
      case 'rate-game': return journal('review', mode)
      case 'rate': {
        const row = data.reviews[reviewMode]
        row.ratings[a] = row.ratings[a] === +b ? 0 : +b
        el.parentNode.querySelectorAll('button').forEach((button, i) => button.setAttribute('aria-pressed', row.ratings[a] === i+1))
        return save()
      }
      case 'favorite':
        data.favorite = data.favorite === reviewMode ? null : reviewMode
        save()
        el.setAttribute('aria-pressed', !!data.favorite)
        el.innerHTML = icon('star') + (data.favorite ? ' Your favorite' : ' Make favorite')
        if (!game) {
          app.querySelector('.fav')?.remove()
          if (data.favorite) app.querySelector('[data-act="setup:' + data.favorite + '"] .cover').insertAdjacentHTML('beforeend', `<span class="fav">${icon('star')}</span>`)
        }
        return
      case 'export': return Journal.download()
      case 'import': return $('#load').click()
      case 'replace':
        if (!Journal.replace(pendingImport)) notify('Session only. Export to keep changes.')
        if (!game) home()
        return journal()
      case 'replay': {
        const h = data.history[a]
        mode = h.mode
        pal = h.pal
        perks = h.perks
        return start(h.seed)
      }
      case 'pick': return choose(a)
      case 'continue':
        reveal = false
        return advance()
      case 'grab': return play({ grab: true })
      case 'seat': return play({ id: selected, slot: +a })
      case 'flip-ball': return play({ id: selected, dir: +a })
      case 'serve': return play({ id: selected })
      case 'take': return play({ take: a })
    }
  }

  document.addEventListener('click', event => {
    const button = event.target.closest('button[data-act]')
    if (button && !button.disabled) act(button.dataset.act, button)
  })
  app.addEventListener('pointerover', preview)
  panel.addEventListener('cancel', e => { e.preventDefault(); act('close') })
  panel.addEventListener('input', e => {
    if (e.target.id === 'notes') {
      data.reviews[reviewMode].notes = e.target.value
      save()
    }
    if (e.target.id === 'seed') e.target.setCustomValidity('')
    if (e.target.id === 'perks') perks = e.target.checked
  })
  panel.addEventListener('change', e => {
    if (e.target.id === 'load' && e.target.files.length) {
      loadJournal(e.target.files[0])
      e.target.value = ''
    }
  })

  function moveFocus(dx, dy) {
    const area = panel.open ? panel : app
    const current = document.activeElement
    if (dx && current?.matches('.option')) {
      const hand = [...area.querySelectorAll('.option:enabled')]
      return hand[(hand.indexOf(current) + dx + hand.length) % hand.length]?.focus()
    }
    const initial = area.querySelector('[data-focus], .poster, .option:enabled')
    const list = [...area.querySelectorAll('button:enabled,input:not([hidden]),textarea')].filter(el => el.offsetWidth)
    if (!list.includes(current)) return (initial || list[0])?.focus()
    const pos = el => {
      const box = el.getBoundingClientRect()
      return [box.x + box.width / 2, box.y + box.height / 2]
    }
    const [x,y] = pos(current)
    let target, best = Infinity
    for (const el of list) {
      const [a,b] = pos(el)
      const along = (a-x)*dx + (b-y)*dy
      const side = Math.abs((a-x)*dy - (b-y)*dx)
      const cost = along + 2.8 * side
      if (along > 6 && cost < best) { target = el; best = cost }
    }
    target?.focus()
  }
  function command(key, pad = false) {
    if (key === 'Escape') {
      if (panel.open) act('close')
      else if (selected) { selected = null; render() }
      else if (game) act('home')
      return true
    }
    const arrows = { ArrowLeft: [-1,0], ArrowRight: [1,0], ArrowUp: [0,-1], ArrowDown: [0,1] }
    if (Object.hasOwn(arrows, key)) {
      moveFocus(...arrows[key])
      if (!panel.open && guide && game) preview({ target: document.activeElement })
      return true
    }
    if (key === 'Enter' && (pad || document.activeElement === document.body)) {
      const area = panel.open ? panel : app
      const target = area.contains(document.activeElement) ? document.activeElement : area.querySelector('[data-focus],.poster,.option:enabled')
      target?.click()
      return true
    }
    if (panel.open || !game) return false
    if (key === 'i' || key === 'I') {
      const id = document.activeElement.closest('.tile')?.querySelector('[data-print]').dataset.print || selected
      if (id) act('inspect:' + id)
      else binder()
      return true
    }
    if (/^[1-5]$/.test(key)) {
      app.querySelectorAll('.option')[Number(key)-1]?.click()
      return true
    }
    return false
  }
  document.addEventListener('keydown', e => {
    if (e.ctrlKey || e.metaKey || e.altKey || e.target.matches('input,textarea')) return
    if (e.repeat && (e.key === 'Enter' || e.key === ' ' || e.key === 'Escape')) return e.preventDefault()
    if (command(e.key)) e.preventDefault()
  })
  let polling = false
  window.addEventListener('gamepadconnected', () => {
    if (polling) return
    polling = true
    const keys = { 0: 'Enter', 1: 'Escape', 3: 'i', 12: 'ArrowUp', 13: 'ArrowDown', 14: 'ArrowLeft', 15: 'ArrowRight' }
    let previous = []
    function poll() {
      const pad = Array.from(navigator.getGamepads()).find(Boolean)
      if (!pad) { polling = false; return }
      const active = Object.keys(keys).filter(i => pad.buttons[i]?.pressed)
      for (const i of active) if (!previous.includes(i)) command(keys[i], true)
      previous = active
      requestAnimationFrame(poll)
    }
    poll()
  })
  home()
})()
