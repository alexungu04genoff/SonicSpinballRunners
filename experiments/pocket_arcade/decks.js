// Decks reference physical copies. Loan cards have separate, stable references
// and never enter the binder or count toward collection progress.
globalThis.Decks = (() => {
  'use strict'

  function show(detail) {
    const saved = Profile.decks()
    const index = Number.isInteger(detail) && saved[detail] ? detail : state().selected
    const base = saved[index], starter = index < Bank.starters.length
    const blank = detail === 'new', duplicate = detail === 'duplicate'
    const draft = blank || duplicate
    const refs = blank ? [] : [...base.refs]
    const pool = state().lab ? Object.keys(Catalog) : loaners
    const library = [...state().cards].reverse().concat(pool.map(id => ({ id, uid: loan(id) })))
    const copies = new Map(library.map(c => [c.uid, c]))
    const name = uid => Catalog[copies.get(uid).id].name
    const rules = uid => Bank.defs[copies.get(uid).id]
    const mark = c => c.finish ? label(c) : state().lab ? 'Lab loan' : 'Starter loan'
    const description = c => [name(c.uid), mark(c), c.finish ? c.uid.toUpperCase() : ''].filter(Boolean).join(' · ')
    const copyName = () => base.name.slice(0, 29) + ' • Copy'
    const initial = blank ? 'New deck' : duplicate ? copyName() : base.name
    let pending = copies.has(detail) && !refs.includes(detail) ? detail : ''
    const limit = 20
    let dragged = '', changed = false, offset = 0

    stage.innerHTML = `<div class="wrap deck-builder">
      <div class="row deck-switch">
        <h2>My Decks</h2>
        <select id="deck-select" aria-label="Active deck">
          ${draft ? '<option value="-1" selected>Unsaved deck</option>' : ''}
          ${opt(saved.map((d,i) => (i < Bank.starters.length ? 'Starter · ' : '') + d.name),draft ? -1 : index)}
        </select>
        <button id="deck-new">+ New deck</button>
        <button id="deck-copy" ${draft ? 'disabled' : ''}>Copy</button>
        ${!starter && !draft ? '<button id="deck-delete">Delete</button>' : ''}
      </div>
      <div class="deck-columns">
        <section class="deck-shelf panel" aria-label="Available cards">
          <div class="deck-search">
            <input id="deck-find" type="search" aria-label="Find a Buddy" placeholder="Find a Buddy…">
            <select id="deck-source" aria-label="Ownership">${opt({all:'All cards', owned:'Owned', loan:'Loans'},'all')}</select>
            <select id="deck-cost" aria-label="Energy cost"><option value="">All costs</option>${options([1,2,3,4,5])}</select>
            <select id="deck-type" aria-label="Type"><option value="">All Types</option>${options(Clash.types)}</select>
            <select id="deck-skill" aria-label="Ability"><option value="">All abilities</option>${options([...new Set(Object.values(Bank.defs).map(d => d.ability))].sort())}</select>
          </div>
          <div class="row deck-pages">
            <span id="deck-page"></span>
            <button id="deck-prev" aria-label="Previous cards">‹</button>
            <button id="deck-next" aria-label="Next cards">›</button>
          </div>
          <div id="deck-library"></div>
        </section>
        <section class="deck-case panel" aria-label="Deck slots">
          <div class="row"><input id="deck-name" aria-label="Deck name" value="${esc(initial)}" maxlength="36"><b id="deck-count"></b></div>
          <div id="deck-tip" role="status"></div>
          <div id="deck-slots"></div>
          <div id="deck-stats"></div>
          <div class="row deck-controls"><button id="deck-save">Save deck</button>
            <button class="gold" id="deck-play">${icon('play')} Play now</button></div>
        </section>
      </div>
    </div>`

    const root = $('.deck-builder'), shelf = $('#deck-library'), box = $('.deck-case')
    const field = $('#deck-name'), picker = $('#deck-select')
    const focusCard = ref => $$('[data-add]', shelf).find(el => el.dataset.add === ref)?.focus({ preventScroll:true })
    function tile(c) {
      const {id,uid} = c, {cost,type,ability,text,atk,hp} = rules(uid)
      const used = refs.includes(uid), checking = uid === pending
      const word = used ? 'Remove' : checking ? 'Cancel' : refs.length === 12 ? 'Swap in' : 'Add'
      const title = description(c)
      return `<div class="deck-tile ${used ? 'used' : checking ? 'pending' : ''}" style="--spot:${Catalog[id].accent}">
        <button class="deck-face" draggable="${!used}" data-add="${uid}" aria-label="${esc(word+' '+title)}"
          title="${esc(title + ' · ' + text)}">
          <span class="deck-art ${c.finish || ''}">${portrait(id)}<b>${cost}</b><em>${type}</em></span>
          <strong>${esc(name(uid))}</strong>
          <span class="deck-numbers"><b title="Attack">${atk}</b> ${ability} <b title="Health">${hp}</b></span>
          <small>${used ? '✓ In deck' : checking ? 'Select a slot' : esc(mark(c))}</small>
        </button>
        <button class="deck-loupe" data-view="${uid}" aria-label="Inspect ${esc(title)}" title="Inspect (I)">i</button>
      </div>`
    }

    function drawLibrary() {
      const query = $('#deck-find').value.trim().toLowerCase(), source = $('#deck-source').value
      const cost = Number($('#deck-cost').value), type = $('#deck-type').value, skill = $('#deck-skill').value
      const filtered = library.filter(c => {
        const def = rules(c.uid)
        return (!cost || cost === def.cost) && (!type || type === def.type) && (!skill || skill === def.ability)
          && (source === 'all' || (source === 'owned') === Boolean(c.finish))
          && (!query || [name(c.uid), c.id, num(Catalog[c.id].number), c.uid].join(' ').toLowerCase().includes(query))
      })
      $('#deck-page').textContent = filtered.length
        ? `${offset + 1}–${Math.min(filtered.length, offset + limit)} of ${filtered.length} · Drag or click to swap`
        : 'No matches'
      $('#deck-prev').disabled = offset === 0
      $('#deck-next').disabled = offset + limit >= filtered.length
      shelf.innerHTML = filtered.slice(offset, offset + limit).map(tile).join('') ||
        '<p>Try a different filter or open a pack for more cards.</p>'
    }
    function validate() {
      const legal = !pending && Profile.legal(refs) && field.value.trim().length > 0
      $('#deck-save').disabled = !legal
      $('#deck-play').disabled = !legal
      $('#deck-save').textContent = !draft && starter ? 'Save copy' : 'Save deck'
      $('#deck-play').lastChild.textContent = changed || draft ? ' Save & play' : ' Play now'
      $('#deck-tip').textContent = pending ? 'Choose a slot for ' + name(pending) + '. Esc cancels.'
        : !field.value.trim() ? 'Give your deck a name.'
        : refs.length < 12 ? `Add ${12-refs.length} more. Use each copy once.`
        : changed || draft ? 'Ready to save. Click a slot to remove its card.'
        : base.description || 'Ready to play. Click a slot to remove its card.'
    }
    function draw() {
      $('#deck-count').textContent = refs.length + ' / 12'
      box.classList.toggle('choosing', Boolean(pending))
      $('#deck-slots').innerHTML = Array.from({length:12}, (_, i) => {
        const uid = refs[i]
        if (!uid) return `<span class="deck-gap" data-slot="${i}">+ ${i+1}</span>`
        const c = copies.get(uid)
        const title = description(c)
        return `<button data-slot="${i}" title="${esc(title)}" aria-label="${pending?'Replace':'Remove'} ${esc(title)}">
          ${portrait(c.id)}<span><b>${esc(name(uid))}</b><small>${rules(uid).cost} · ${rules(uid).ability} ${c.finish?'★':''}</small></span>
          <b>${pending?'↔':'×'}</b></button>`
      }).join('')
      const defs = refs.map(rules)
      $('#deck-stats').innerHTML = `<div class="deck-curve" aria-label="Energy costs">
        ${[1,2,3,4,5].map(cost => `<span><b>${cost}</b> × ${defs.filter(d => d.cost === cost).length}</span>`).join('')}
      </div>${Clash.types.map(t => t + ' ' + defs.filter(d => d.type === t).length).join('　·　')}`
      validate()
      drawLibrary()
    }
    function edit() {
      if (!draft && starter && field.value === base.name) field.value = copyName()
      changed = true
      pending = ''
      draw()
    }
    function put(uid, slot) {
      if (!copies.has(uid) || refs.includes(uid)) return
      if (slot < refs.length) refs[slot] = uid
      else if (refs.length < 12) refs.push(uid)
      else { pending = uid; draw(); return }
      edit()
    }
    function commit(play) {
      if (pending || !Profile.legal(refs) || !field.value.trim()) return
      const insert = draft || starter
      const write = !play || changed || draft
      save(s => {
        const deck = { name: field.value.trim(), refs:[...refs] }
        if (write && insert) {
          if (starter && !draft && deck.name === base.name) deck.name = copyName()
          s.decks.push(deck)
          s.selected = saved.length
        } else {
          if (write) s.decks[index - Bank.starters.length] = deck
          s.selected = index
        }
      })
      if (play) go('battle')
      else { show(); toast('Deck saved and selected.') }
    }
    const switchDeck = fn => changed ? confirmAction('Discard unsaved deck changes?', 'Discard', fn) : fn()
    picker.onchange = () => {
      const next = Number(picker.value)
      picker.value = draft ? -1 : index
      if (next >= 0) switchDeck(() => { save(s => s.selected = next); show() })
    }
    $('#deck-new').onclick = () => switchDeck(() => show('new'))
    $('#deck-copy').onclick = () => switchDeck(() => show('duplicate'))
    if ($('#deck-delete')) $('#deck-delete').onclick = () => confirmAction('Delete ' + base.name + '?', 'Delete', () => {
      save(s => { s.decks.splice(index - Bank.starters.length,1); s.selected = 0 })
      show()
    })
    $('#deck-save').onclick = () => commit(false)
    $('#deck-play').onclick = () => commit(true)
    field.oninput = () => { changed = true; validate() }
    function browse(start) {
      offset = start
      drawLibrary()
      shelf.scrollTop = 0
    }
    $('.deck-search').oninput = () => browse(0)
    $('#deck-prev').onclick = () => browse(offset - limit)
    $('#deck-next').onclick = () => browse(offset + limit)
    root.onclick = e => {
      const target = e.target.closest('[data-view],[data-add],[data-slot]')
      if (!target) return
      const { view, add, slot } = target.dataset
      if (view) return Collection.inspect(view)
      if (add) {
        if (refs.includes(add)) { refs.splice(refs.indexOf(add), 1); edit() }
        else if (pending === add) { pending = ''; draw() }
        else put(add)
        if (pending && e.detail === 0) $('[data-slot]', box).focus()
        else focusCard(add)
      } else if (pending) put(pending, +slot)
      else if (refs[slot]) { refs.splice(+slot, 1); edit() }
    }
    function inspect(e) {
      const item = e.target.closest('[data-add],[data-slot]')
      const ref = item?.dataset.add || refs[item?.dataset.slot]
      if (ref) { e.preventDefault(); Collection.inspect(ref) }
    }
    root.oncontextmenu = inspect
    root.onkeydown = e => {
      if (e.key === 'Escape' && pending) { pending = ''; draw() }
      else if (e.key.toLowerCase() === 'i') inspect(e)
    }
    shelf.ondragstart = e => {
      dragged = e.target.dataset.add
      if (!dragged || refs.includes(dragged)) return e.preventDefault()
      e.dataTransfer.effectAllowed = 'copy'
      e.dataTransfer.setData('text/plain', dragged)
      box.classList.add('choosing')
    }
    function clearDrag() {
      dragged = ''
      box.classList.toggle('choosing', Boolean(pending))
      $('.over',box)?.classList.remove('over')
    }
    shelf.ondragend = clearDrag
    box.ondragenter = box.ondragover = e => {
      if (!dragged) return
      e.preventDefault()
      e.dataTransfer.dropEffect = 'copy'
      $('.over',box)?.classList.remove('over')
      e.target.closest('[data-slot]')?.classList.add('over')
    }
    box.ondrop = e => {
      e.preventDefault()
      const uid = dragged
      clearDrag()
      put(uid, Number(e.target.closest('[data-slot]')?.dataset.slot))
    }
    draw()
  }
  return { show }
})()
