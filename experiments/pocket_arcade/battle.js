// Only the table owns an unredacted deal. Opponents receive Bank.view().
globalThis.Battle = (() => {
  'use strict'
  let game, setup, rng, root, events, timer, selection, drag, busy, last, hovered, handRefs, boardRefs
  const live = () => game?.winner === null
  const human = () => live() && !game.active && !busy && !modal.open
  const lane = (side, i) => $(`.bs-lane[data-side="${side}"][data-lane="${i}"]`, root)
  const card = i => $(`.bs-card[data-hand="${i}"]`, root)
  const title = id => Catalog[id].name
  const seat = i => i ? rivals[state().rival].split(' · ')[0] : 'You'
  const idAt = el => el?.dataset.id
  const targetAt = e => document.elementFromPoint(e.clientX, e.clientY)?.closest('.bs-lane')
  const source = el => el?.closest('.bs-lane,.bs-card')
  function stop() {
    clearTimeout(timer)
    events?.abort()
    drag?.ghost?.remove()
    game = drag = selection = root = hovered = null
  }
  function start(scenario = '') {
    stop()
    const s = state()
    const deck = Profile.decks()[s.selected]
    const refs = deck.refs.map(r => Profile.resolve(r))
    setup = scenario
    const seed = String(Date.now())
    rng = Clash.random('rival/' + seed)
    const rival = { aggressive: 0, defensive: 1, trickster: 2 }[s.rival] ?? Math.floor(rng() * 3)
    game = Bank.create(refs.map(c => c.id), Bank.starters[rival].ids, seed, scenario)
    // Keep individual prints in draw order outside the combat state. An
    // injected lab card can use a table preview without consuming a copy.
    const player = game.players[0]
    handRefs = [...player.hand, ...player.deck].map(id => {
      const i = refs.findIndex(c => c.id === id)
      return i < 0 ? null : refs.splice(i,1)[0]
    })
    boardRefs = [null,null,null]
    busy = false
    last = player.hand.some(id=>Bank.defs[id].cost===1) ? 'Open with a 1-cost Buddy.' : 'Pass to build energy.'
    if (scenario) last = 'Practice table · Round 5'
    stage.innerHTML = `<section class="bs" aria-label="Bumper Shot">
      <div class="bs-scores"></div>
      <div class="bs-field">
        <div class="bs-line"><em>BUMPER <span>SHOT</span></em></div>
        <div class="bs-lanes"></div>
        <div class="bs-flight"></div>
      </div>
      <aside class="bs-right">
        <div class="bs-turn"></div>
        <div class="bs-scout"></div>
        <div class="bs-log" aria-live="polite"></div>
      </aside>
      <div class="bs-controls">
        <label>Rival speed<select id="bsSpeed">${opt(speeds, s.speed)}</select></label>
        <button class="plain" id="bsHelp">How to play</button>
      </div>
      <div class="bs-hand"></div>
      <button id="bsEnd" class="gold">End turn ›</button>
    </section>`
    root = $('.bs')
    events = new AbortController()
    const listen = (node, type, fn) => node.addEventListener(type, fn, { signal: events.signal })
    listen(root, 'click', e => click(source(e.target)))
    listen(root, 'pointerdown', begin)
    listen(root, 'pointerover', e => { if (!drag) hover(source(e.target)) })
    listen(root, 'focusin', e => hover(source(e.target)))
    listen(root, 'pointerleave', () => { if (!drag) hover(null) })
    listen(root, 'contextmenu', e => {
      const el = source(e.target)
      if (el) { e.preventDefault(); inspect(el) }
    })
    listen(window, 'pointermove', move)
    listen(window, 'pointerup', releaseDrag)
    listen(window, 'pointercancel', cancel)
    listen(window, 'blur', cancel)
    listen(window, 'resize', () => hover(null))
    $('#bsEnd').onclick = () => { if (human()) commit({ kind:'end' }) }
    $('#bsHelp').onclick = how
    $('#bsSpeed').onchange = e => save(d => d.speed = +e.target.value)
    render()
  }
  function inspect(el) {
    const id = idAt(el)
    if (!id || !live() || drag) return
    const owned = el.dataset.side === '0' ? boardRefs[el.dataset.lane] : handRefs[el.dataset.hand]
    Collection.inspect(owned?.uid || loan(id))
  }
  function score(p, side) {
    const fan = Array.from({length:p.hand.length}, (_, i) =>
      `<i style="--angle:${(i-(p.hand.length-1)/2)*5}deg">★</i>`).join('')
    return `<section class="bs-score ${side ? 'away' : 'home-side'} ${side === game.active ? 'current' : ''}">
      <div class="bs-who"><b>${seat(side)}</b><small>${side ? state().rival : 'Player 1'}</small></div>
      <div class="bs-rings"><i></i>${p.rings}<small>RINGS</small></div>
      <div class="bs-energy" aria-label="${p.energy} energy">ϟ ${p.energy} <span>${[1,2,3,4,5].map(i=>`<i class="${i<=p.energy?'lit':''}"></i>`).join('')}</span></div>
      <small>${p.hand.length} in hand &nbsp; · &nbsp; ${p.deck.length} in deck</small>
      ${side ? `<div class="bs-fan" aria-hidden="true">${fan}</div>` : ''}
    </section>`
  }
  function face(id, b, copy, ready) {
    const d = Bank.defs[id]
    const foil = copy?.finish && copy.finish !== 'standard'
    return `<span class="bs-print ${foil ? 'bs-foil' : ''}" style="--spot:${Catalog[id].accent}">
      ${portrait(id)}
      <span class="bs-name" style="--size:${Math.min(11,145/title(id).length)}cqw">${esc(title(id))}</span>
      ${!b ? `<b class="bs-cost">${d.cost}</b>` : b.shield ? '<b class="bs-shield">◆</b>' : ''}
      <b class="bs-atk">${d.atk}</b><b class="bs-hp ${b?.hp < d.hp?'hurt':''}">${b?.hp ?? d.hp}</b>
      <small>${b ? (ready ? 'READY' : b.shield ? 'SHIELD' : 'REST') : d.ability}</small>
    </span>`
  }
  function render() {
    const [p, q] = game.players
    root.dataset.turn = game.turn
    root.dataset.active = game.active
    $('.bs-scores').innerHTML = score(q, 1) + score(p, 0)
    $('#bsSpeed').value = state().speed
    $('.bs-turn').innerHTML = `<small>ROUND ${Math.ceil(game.turn/2)} / 12</small><strong>${game.active ? seat(1)+'’s turn' : 'Your turn'}</strong>`
    $('.bs-lanes').innerHTML = [1,0].map(side => game.players[side].board.map((b,i) => {
      const key = (side ? 'QWE' : 'ASD')[i]
      const ready = b?.ready && !side && !game.active
      return `<button class="bs-lane ${ready?'ready':''}" data-side="${side}" data-lane="${i}"
        aria-label="${side?'Rival':'Your'} lane ${i+1}, ${b ? esc(title(b.id)) : 'empty'}"
        ${b ? 'data-id="'+b.id+'"' : ''}>
        ${b ? face(b.id, b, !side && boardRefs[i], ready) : `<span class="bs-empty">${key}</span><small>${side?'OPEN':'PLACE'}</small>`}
        <span class="bs-tag"></span></button>`
    }).join('')).join('')
    const count = p.hand.length
    $('.bs-hand').innerHTML = p.hand.map((id,i) => {
      const d = Bank.defs[id], x = (i - (count-1)/2) / Math.max(2, (count-1)/2)
      const ok = !game.active && p.energy >= d.cost && p.board.includes(null)
      return `<button class="bs-card ${ok?'available':''}" data-hand="${i}" data-id="${id}"
        style="--angle:${x*7}deg;--drop:${x*x*5}%;--count:${count}" aria-label="${esc(title(id))}, cost ${d.cost}">
        ${face(id,null,handRefs[i])}</button>`
    }).join('') || '<em>No cards in hand</em>'
    $('#bsEnd').disabled = !!game.active || busy || !live()
    $('.bs-log').textContent = last
    hover(null)
  }
  function action(el) {
    if (!el || !selection || el.dataset.side !== (selection.kind === 'shot' ? '1' : '0')) return null
    return { ...selection, lane:+el.dataset.lane }
  }
  function placement(d, a, p) {
    const left = p.energy - d.cost
    const neighbors = [p.board[a.lane-1], p.board[a.lane+1]].filter(Boolean)
    const bonus = d.ability === 'Center' && a.lane === 1
    let detail = d.ability === 'Haste' ? 'Ready now' : 'Ready next turn'
    if (d.ability === 'Cover') detail = 'New shields +'+neighbors.filter(b=>!b.shield).length
    if (d.ability === 'Shield') detail = 'Shield up'
    if (d.ability === 'Rescue') detail = 'Rings +'+Math.min(2,12-p.rings)
    if (d.ability === 'Scout') detail = p.deck.length ? 'Draw 1' : 'Deck empty'
    return `${d.hp+Number(bonus)} HP · ${detail} · ${left} energy left`
  }
  function hover(el) {
    if (!root || drag?.ghost === el) return
    hovered = el
    const a = action(el)
    const result = a && Bank.preview(game, a)
    $('.bs-lane.aim')?.classList.remove('aim')
    if (result) el.classList.add('aim')
    if (!busy) trajectory(result && a.kind === 'shot' ? a : null)
    const p = game.players[0]
    const id = selection ? (selection.kind === 'play' ? p.hand[selection.hand] : p.board[selection.from].id) : idAt(el)
    const d = Bank.defs[id]
    let message = ''
    if (result) message = a.kind === 'play' ? placement(d,a,p) : result.text
    else if (selection) message = selection.kind === 'shot' ? 'Aim at a marked rival lane.' : 'Pick a glowing pocket.'
    else if (game.active) message = seat(1) + ' is lining up a move…'
    else if (d && el.dataset.hand !== undefined && d.cost > p.energy) message = 'Need ' + (d.cost-p.energy) + ' more energy.'
    else if (p.board.some(b => b?.ready)) message = 'Drag a ready Buddy toward the rival row. Bounce off an ally for +1.'
    else if (p.hand.some(id=>Bank.defs[id].cost <= p.energy) && p.board.includes(null)) message = 'Drag a lit card from your hand to your row.'
    else message = 'No moves left. End your turn to recharge.'
    $('.bs-scout').innerHTML = d ? `
      <small>${d.type} &nbsp; / &nbsp; ${d.cost} ENERGY</small><h3>${esc(title(id))}</h3>
      <div><b class="bs-orange">${d.atk} ATK</b> &nbsp; <b class="bs-red">${d.hp} HP</b></div>
      <p><b>${d.ability}</b> · ${d.text}</p><strong>${message}</strong>`
      : `<small>COACH</small><h3>${game.active ? 'Rival up' : 'Line it up!'}</h3><p>${message}</p>
        <strong>Blue is energy.<br>Orange is attack.<br>Red is health.</strong>`
  }
  function select(m) {
    selection = m
    $('.bs .picked')?.classList.remove('picked')
    const origin = m ? m.kind === 'play' ? card(m.hand) : lane(0, m.from) : null
    origin?.classList.add('picked')
    for (const el of $$('.bs-lane')) {
      const a = action(el)
      const hint = a && Bank.preview(game, a)
      el.classList.toggle('valid', !!hint)
      $('.bs-tag',el).textContent = !hint ? '' : a.kind === 'play' ? 'DROP' :
        !hint.damage ? 'BREAK' : (hint.bank?'BUMPER ':'') + '−' + hint.damage + (hint.ko?' ★':'')
    }
    hover(origin)
  }
  function pick(el) {
    if (!el || !human()) return null
    if (el.classList.contains('available')) return { kind:'play', hand:+el.dataset.hand }
    if (el.classList.contains('ready')) return { kind:'shot', from:+el.dataset.lane }
    return null
  }
  function click(el) {
    if (!human() || !el) return
    const a = action(el)
    if (a && Bank.preview(game,a)) return commit(a)
    select(el.classList.contains('picked') ? null : pick(el))
    if (!selection) hover(el)
  }
  function begin(e) {
    const el = source(e.target)
    const m = pick(el)
    if (m && e.isPrimary && e.button === 0) drag = { m, el, x:e.clientX, y:e.clientY, id:e.pointerId }
  }
  function move(e) {
    if (!drag || drag.id !== e.pointerId || !human()) return
    if (!drag.moving) {
      if (Math.hypot(e.clientX-drag.x, e.clientY-drag.y)<6) return
      drag.moving = true
      drag.el.setPointerCapture(e.pointerId)
      select(drag.m)
      if (selection.kind === 'play') {
        drag.el.classList.add('bs-dragging')
        drag.ghost = $('.bs-print',drag.el).cloneNode(true)
        drag.ghost.classList.add('bs-ghost')
        drag.ghost.style.width = lane(0,0).offsetWidth + 'px'
        root.append(drag.ghost)
      }
    }
    const el = targetAt(e)
    if (hovered !== el) hover(el)
    if (drag.ghost) {
      const r = el?.classList.contains('valid') && el.getBoundingClientRect()
      drag.ghost.style.left = (r ? r.left+r.width/2 : e.clientX) + 'px'
      drag.ghost.style.top = (r ? r.top+r.height/2 : e.clientY) + 'px'
    }
  }
  function releaseDrag(e) {
    if (!drag || drag.id !== e.pointerId) return
    const finished = drag
    drag = null
    if (!finished.moving) return
    finished.el.classList.remove('bs-dragging')
    finished.ghost?.remove()
    const a = action(targetAt(e))
    // Pointer capture sends the synthetic click back to the source.
    const suppress = e => e.stopPropagation()
    finished.el.addEventListener('click', suppress, { once:true })
    setTimeout(() => finished.el.removeEventListener('click', suppress), 0)
    if (a && human() && Bank.preview(game,a)) commit(a)
    else select(null)
  }
  function cancel() {
    drag?.el.classList.remove('bs-dragging')
    drag?.ghost?.remove()
    drag = null
    if (!busy && root) select(null)
  }
  function key(e) {
    const k = e.key.toLowerCase()
    if (k === 'i') return inspect(hovered)
    if (!human()) return
    if (k === 'escape') return cancel()
    if (k === ' ') { e.preventDefault(); return commit({kind:'end'}) }
    if (drag) return
    if (/^[1-9]$/.test(k)) click(card(+k-1))
    if (/^[asd]$/.test(k)) click(lane(0,'asd'.indexOf(k)))
    if (/^[qwe]$/.test(k)) click(lane(1,'qwe'.indexOf(k)))
  }

  function trajectory(m, duration = 0) {
    const layer = $('.bs-flight')
    layer.replaceChildren()
    if (!m) return
    const origin = layer.getBoundingClientRect()
    function point(side,i) {
      const r = lane(side,i).getBoundingClientRect()
      return [r.left + r.width/2 - origin.left, r.top + r.height/2 - origin.top]
    }
    const a = game.active
    const bank = m.from !== m.lane
    const path = 'M'+point(a,m.from) + (bank ? ' L'+point(a,m.lane) : '') + ' L'+point(1-a,m.lane)
    layer.innerHTML = `<svg width="100%" height="100%"><path d="${path}" fill="none" stroke="#092644" stroke-width="9"/>
      <path d="${path}" fill="none" stroke="#ffed60" stroke-width="5" stroke-dasharray="9 6"/></svg>
      <i class="ball" style="offset-path:path('${path}');animation-duration:${duration}ms"></i>`
  }
  function pause(ms, fn) {
    timer = setTimeout(function next() {
      if (modal.open || document.hidden) timer = setTimeout(next, 180)
      else fn()
    }, ms)
  }
  function commit(m) {
    const info = Bank.preview(game, m)
    if (!info || busy) return
    cancel()
    const side = game.active
    const shot = m.kind === 'shot', end = m.kind === 'end'
    const instant = state().reduced || (!state().speed && side)
    const duration = instant || !shot ? 0 : info.bank ? 380 : 250
    busy = true
    $('#bsEnd').disabled = true
    if (duration) trajectory(m, duration)
    function finish() {
      const knockedOut = !instant && shot && info.ko && !info.direct &&
        $('.bs-print',lane(1-side,m.lane)).cloneNode(true)
      if (!side && m.kind === 'play') boardRefs[m.lane] = handRefs.splice(m.hand,1)[0]
      Bank.apply(game,m)
      if (!end && (!side || state().speed)) Sfx(shot ? 'bank' : 'place')
      trajectory(null)
      busy = false
      if (!end) last = seat(side) + ' · ' + info.text
      render()
      if (!instant && !end) {
        const target = lane(shot?1-side:side,m.lane)
        target.classList.add(shot?'bs-hit':'bs-land')
        if (shot) {
          if (info.direct) $('.bs-rings', $$('.bs-score')[side]).classList.add('bs-hit')
          if (knockedOut) {
            knockedOut.classList.add('bs-out')
            target.append(knockedOut)
          }
          const label = !info.damage ? 'SHIELD!' : (info.bank?'BUMPER ':'')+'−'+info.damage+(info.ko?' ★':'')
          target.insertAdjacentHTML('beforeend', `<b class="bs-pop">${label}</b>`)
        }
      }
      if (end) $('.bs-turn').classList.add('bs-change')
      if (!live()) return result()
      if (game.active) pause(state().speed, () => commit(Bank.bot(Bank.view(game),state().rival,rng)))
    }
    if (duration) pause(duration, finish)
    else finish()
  }
  function result() {
    const win = game.winner === 0, [p,q] = game.players
    root.insertAdjacentHTML('beforeend', `<div class="bs-finish"><div class="panel">
      <div class="kicker">★ &nbsp; BUMPER SHOT &nbsp; ★</div>
      <h1>${win?'Victory!':game.winner===-1?'Draw!':'Defeat'}</h1>
      <p>You <b>${p.rings} : ${q.rings}</b> ${seat(1)} · Round ${Math.ceil(game.turn/2)}</p>
      <button class="gold" id="bsRematch">Rematch</button> <button data-go="home">Main menu</button>
    </div></div>`)
    $('#bsRematch').onclick = () => start(setup)
    save(s => { s.played++; if (win) s.wins++ })
  }
  return { start, stop, live, key }
})()
