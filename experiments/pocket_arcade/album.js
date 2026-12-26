// Memory Lane owns the physical book, controls and stationery. The enclosing
// Pocket Arcade profile owns the cards. Only presentation choices travel back.
(() => {
  'use strict'
  if (parent === window) {
    document.body.className = 'standalone'
    document.body.insertAdjacentHTML('beforeend', '<a class="btn" href="index.html">Open Pocket Arcade</a>')
    document.body.hidden = false
    return
  }
  const send = message => parent.postMessage(message, '*') // file: frames have opaque origins.
  const copies = new Map()
  let loaded = false
  const preferences = ['look', 'saved', 'notes', 'placements', 'order', 'layout', 'mystery', 'page']
  const settings = source => Object.fromEntries(preferences.map(k => [k, source[k]]))
  const snapshot = size => ({size, stage:'Snapshot', levels:{}, latest:''})

  function restore(value, size) {
    const initial = {...fresh(), collection:snapshot(size), finishes:{}, order:'Discovery'}
    if (!value) return initial
    try {
      valid(value.version === 1 && [52,100].includes(value.size))
      return parseData({...initial, ...settings(value), collection:snapshot(value.size)})
    } catch {
      toast('Could not restore the binder layout. Your cards are safe.')
      return initial
    }
  }

  save = () => {
    if (loaded) send({type:'album-save', look:{version:1, size:state.collection.size, ...settings(state)}})
  }

  function display(id) {
    const group = copies.get(id)
    if (!group) return null
    const star = group.find(c => c.favorite)
    if (state.order === 'Favorites' && star) return star
    return group.find(c => c.preferred) || star || group[0]
  }

  function fill(size) {
    const collection = state.collection = snapshot(size)
    state.favorites = []
    for (const [id, group] of copies) {
      if (cards.get(id).number > size) continue
      collection.levels[id] = 1
      collection.latest = id
      if (group.some(c => c.favorite)) state.favorites.push(id)
    }
  }

  window.addEventListener('message', event => {
    const data = event.data
    if (event.source !== parent || data?.type !== 'album-data' || !Array.isArray(data.cards)) return
    copies.clear()
    let size = 52
    for (const card of data.cards) {
      if (!cards.has(card?.id) || typeof card.uid !== 'string') continue
      if (cards.get(card.id).pool === 'pilot') size = 100
      if (!copies.has(card.id)) copies.set(card.id, [])
      copies.get(card.id).push(card)
    }
    if (!loaded) {
      state = restore(data.look, size)
      opened = copies.size > 0
      loaded = true
      document.body.hidden = false
    }
    state.motion = data.reduced ? 'Reduced' : 'Normal'
    fill(state.collection.size)
    draw()
    paintStudio()
  })

  // Empty slots must never trigger the workshop's demo filing action.
  discover = () => toast('Open a booster to collect this Buddy.')
  window.inspect = id => {
    const card = display(id)
    if (card) send({type:'album-inspect', uid:card.uid})
    else discover()
  }
  window.favorite = id => {
    const card = display(id)
    if (card) send({type:'album-star', uid:card.uid})
  }
  delete keys.f

  const changeOption = applyOption
  applyOption = (key, value) => {
    if (key !== 'size') return changeOption(key, value)
    fill(+value === 100 ? 100 : 52)
    state.page = 1
    opened = true
    draw()
    save()
    paintStudio()
  }

  // Preserve the lightweight sleeve print. Surface, layout and family can vary
  // independently, and inspecting the sleeve opens the exact instance.
  cardData = card => {
    const finish = display(card.id)?.finish
    return {...card, finish:finish === 'rainbow' ? 'holographic' : finish}
  }
  const controls = drawControls
  drawControls = () => {
    controls()
    const latest = state.collection.latest
    const jump = latest ? `<button class="btn" data-jump="${latest}">Latest find</button>`
      : copies.size ? '<button class="btn" data-do="pilot">View Pilot</button>'
      : button('packs','cards','Open a booster')
    $('#collection').innerHTML = field('size','Set',[52,100],['52 · Standard','100 · Pilot']) +
      field('order','Sort by') + jump
    const extra = $('#collection [data-do]')
    if (extra) extra.onclick = () => copies.size ? applyOption('size',100) : send({type:'album-packs'})
    $('#tools').innerHTML = button('copies','cards','All copies','Browse all copies','library') +
      button('director','pen','Customize') + button('help','help','','Binder controls')
    $('#tools .library').onclick = () => send({type:'album-copies'})
    $('.meter small').textContent = 'collected'
    for (const slot of $$('.pocket[data-id]', book)) {
      const id = slot.dataset.id
      const copy = display(id)
      if (!copy) continue
      if (!copy.favorite) $('.starred', slot)?.remove()
      const print = $('.print', slot)
      print.classList.toggle('full-bleed', copy.layout === 'full_art')
      print.classList.toggle('rainbow', copy.finish === 'rainbow')
      print.dataset.family = copy.family || 'circuit'
      const n = copies.get(id).length
      const label = [slot.title, copy.layout === 'full_art' ? 'Full Art' : '', copy.finish,
        n > 1 ? n + ' copies' : ''].filter(Boolean).join(' · ')
      slot.title = label
      slot.setAttribute('aria-label', label)
      if (n > 1) slot.insertAdjacentHTML('beforeend', '<b class="tag quantity">×' + n + '</b>')
    }
  }

  const allPages = overview
  overview = () => {
    allPages()
    $('#panel p').textContent = count() + ' of ' + state.collection.size + ' Buddies collected'
  }
  options = () => modal('Binder controls', `
    <p>Lift a card to view its certificate or choose a favorite. Each pocket shows your preferred copy, then a favorite, then the first copy you collected.</p>
    <p>Drag a page or click a folded corner to turn it. Select a page number on a sleeve to see it alone. Choose Custom sorting to drag cards between pockets.</p>
    <p>Use arrow keys to browse, Enter to inspect, Y to star, Page Up or Page Down to turn and Esc to close. Press G for the full index.</p>
    <div class="row sort">${field('layout','Pages')}${field('mystery','Empty slots')}${button('overview','grid','All pages')}</div>`)

  pageTools = () => `
    <div class="field-row">${field('layout','Page layout')}${field('mystery','Empty slots')}</div>
    <h3>Sleeves &amp; hardware</h3>
    <div class="field-row">${field('backing','Backing')}${field('reflection','Reflections')}</div>
    <div class="field-row">${color('tint','Page tint')}${color('divider','First tab')}</div>
    ${field('rings','Ring finish')}${check('stamp','Page completion stamps')}`
  const studioTools = paintStudio
  paintStudio = () => {
    if (!editing()) return
    studioTools()
    $('#studio h2').textContent = 'Customize binder'
    if (editTab === 'Review') {
      $('#studio [data-do=export]').parentNode.remove()
      $('#studio p').textContent = 'Your Pocket Arcade profile includes your saved looks and notes.'
    }
  }

  // Keep the embedded controller quiet while an inspection has focus.
  const pollFrame = poll
  poll = time => {
    if (!document.hasFocus()) return
    try { pollFrame(time) }
    catch (error) { if (error.name !== 'SecurityError') throw error }
  }
  window.addEventListener('focus', watchPad)
  watchPad()
  send({type:'album-ready'})
})()
