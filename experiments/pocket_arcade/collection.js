// The display pocket, favorite mark, certificate and deck list refer to a
// particular print. The Buddy's catalogue entry is never changed.
globalThis.Collection = (() => {
  'use strict'
  const album = () => $('#albumFrame')
  function syncAlbum() {
    const frame = album()
    if (!frame) return
    const {cards, look, reduced} = state()
    frame.contentWindow.postMessage({type:'album-data', cards, look, reduced}, '*')
  }
  window.addEventListener('message', event => {
    // Both pages run on file: URLs. Check the current frame, including after
    // switching profiles, instead of trusting an opaque "null" origin.
    const frame = album()
    if (!frame || event.source !== frame.contentWindow) return
    const data = event.data
    switch (data?.type) {
      case 'album-ready': syncAlbum(); frame.focus({preventScroll:true}); break
      case 'album-inspect': inspect(data.uid); break
      case 'album-copies': go('copies'); break
      case 'album-packs': go('packs'); break
      case 'album-star': mark(data.uid,'favorite'); break
      case 'album-save': save(s => s.look = data.look); break
    }
  })

  const inDecks = uid => Profile.decks().filter(d => d.refs.includes(uid)).map(d => d.name)
  const edition = c => [families[c.family], label(c)].filter(Boolean).join(' · ')
  const quantity = n => Number.isSafeInteger(n) ? n.toLocaleString() : '—'
  function mark(uid,key) {
    save(s => {
      const card = s.cards.find(c => c.uid === uid)
      if (!card) return
      if (key === 'preferred') {
        for (const other of s.cards) if (other.id === card.id && other !== card) other.preferred = false
      }
      card[key] = !card[key]
    })
    syncAlbum()
    if (page === 'copies') refreshGrid()
  }
  function dateText(value) {
    const date = new Date(value)
    if (!value || !Number.isFinite(date.getTime())) return '—'
    return date.toLocaleString(undefined, {dateStyle:'medium',timeStyle:'short'})
  }
  function receipt(c) {
    const pack = state().packs.find(p => p.key === c.pack)
    if (!pack) return '<p>Playtest Lab · Unlocked sample</p>'
    const run = pack.run
    const pick = run?.picks.find(p => p.id === c.id)
    const original = pack.prints[Number(c.uid.split('-').pop())] || c
    const fields = [
      ['Booster', pack.source + ' · ' + pack.key.toUpperCase()],
      ['Opened', dateText(pack.opened)],
      ['Original print', edition(original)]
    ]
    if (run) fields.push(
      ['Runner', [run.runner, run.team].filter(Boolean).join(' · ')],
      ['Completed', quantity(run.zones) + ' Zones · ' + quantity(run.acts) + ' Acts'],
      ['Recruited', pick?.act ? 'After Act ' + pick.act + (pick.removed ? ' · later replaced' : '') : '—'],
      ['Best level', quantity(pick?.level)],
      ['Buddy score', quantity(pick?.score)],
      ['Run score', quantity(run.score)],
      ['Run seed', run.seed ?? '—'])
    return '<dl>' + fields.map(([k,v]) => `<dt>${k}</dt><dd>${esc(v)}</dd>`).join('') + '</dl>'
  }

  function inspect(uid, back=false) {
    if (typeof uid !== 'string') return
    const loaned = uid.startsWith('loan-')
    const c = loaned ? {uid, id:uid.slice(5), finish:'standard', layout:'regular', family:BuddyPrints[uid.slice(5)]?.family} : Profile.resolve(uid)
    if (!c || !Object.hasOwn(Catalog,c.id)) return
    const buddy = Catalog[c.id], d = Bank.defs[c.id]
    const copies = state().cards.filter(card => card.id === c.id)
    const decks = inDecks(uid)
    const grade = loaned ? 'Table preview' : state().lab ? 'Sandbox print' : 'Collector certificate'
    const canUse = !loaned && (page === 'binder' || page === 'copies')
    dialog(`<div class="folio-view">
      <section class="lifted">
        <div id="collectorPrint"></div>
        <div class="row"><button id="flipPrint">${back ? 'View front' : 'Flip card'}</button>
          ${canUse ? '<button id="usePrint" class="gold">Use in deck</button>' : ''}</div>
      </section>
      <article class="certificate">
        <div class="stub">${grade}<b>№ ${num(buddy.number)}</b></div>
        <h2>${esc(buddy.name)}</h2>
        <div class="print-grade">${buddy.rarity} · ${loaned ? d.type : esc(label(c))}</div>
        <section class="table-values">
          <div>Bumper Shot &nbsp;·&nbsp; ${d.type} &nbsp;·&nbsp; ${d.cost} Energy &nbsp;·&nbsp; ${d.atk} ATK &nbsp;·&nbsp; ${d.hp} HP</div>
          <p><b>${d.ability}</b> &nbsp;${d.text}</p>
        </section>
        ${loaned ? `<p>${esc(buddy.flavorText)}</p><p><b>Pinball</b> &nbsp;${esc(buddy.pinballText)}</p>` : `
          <div class="copy-buttons">
            <button id="starCopy" aria-pressed="${!!c.favorite}">${c.favorite ? '★' : '☆'} Favorite</button>
            <button id="pinCopy" aria-pressed="${!!c.preferred}">${icon('binder')}${c.preferred ? 'Pinned' : 'Pin to binder'}</button>
          </div>
          ${copies.length > 1 ? `<label class="choose-print">Your ${copies.length} copies<select id="copyChoice">
            ${opt(Object.fromEntries(copies.map(card => [card.uid,
              (card.favorite ? '★ ' : '') + card.uid.toUpperCase() + ' · ' + edition(card)])), uid)}
          </select></label>` : ''}
          ${receipt(c)}`}
        <p class="deck-note"><b>My decks</b> &nbsp;${decks.length ? esc(decks.join(' · ')) : 'None'}</p>
        <div class="serial-strip">${loaned ? 'BUMPER SHOT' : esc(c.uid.toUpperCase())}</div>
      </article>
    </div>`, 'collector')
    const host = $('#collectorPrint')
    print(host,c,true,back)
    $('#flipPrint').onclick = () => {
      back = !back
      print(host,c,true,back)
      $('#flipPrint').textContent = back ? 'View front' : 'Flip card'
    }
    if (loaned) return
    if (canUse) $('#usePrint').onclick = () => go('decks',uid)
    if ($('#copyChoice')) $('#copyChoice').onchange = e => {
      inspect(e.target.value)
      $('#copyChoice').focus({preventScroll:true})
    }
    function toggle(key) {
      mark(uid,key)
      inspect(uid,back)
      $(key === 'favorite' ? '#starCopy' : '#pinCopy').focus({preventScroll:true})
    }
    $('#starCopy').onclick = () => toggle('favorite')
    $('#pinCopy').onclick = () => toggle('preferred')
  }

  const perPage = 8
  let sheet = 0
  function library() {
    const owned = state().cards
    const ids = new Set(owned.map(c => c.id))
    const standard = [...ids].filter(id => Catalog[id].pool === 'standard').length
    const progress = (name, count, size) => `<div>${name} <b>${count} / ${size}</b>
      <progress value="${count}" max="${size}" aria-label="${name} completion"></progress></div>`
    stage.innerHTML = `<section class="wrap library">
      <div class="library-head">
        <div><div class="kicker">My Binder</div><h1>All copies</h1></div>
        <div class="tallies">${progress('Standard',standard,52)}${progress('Pilot',ids.size,100)}</div>
        <button data-go="binder">${icon('binder')} Open binder</button>
      </div>
      ${owned.length ? `
      <div class="panel copy-tools">
        <label>Find a copy<input id="findPrint" type="search" placeholder="Buddy, number or print ID"></label>
        <label>Show<select id="showPrint">${opt({all:'All copies',favorite:'Favorites',preferred:'Display picks',
          duplicate:'Duplicates',full:'Full Art',deck:'In decks',pilot:'Pilot extras'},'all')}</select></label>
        <label>Surface<select id="surfaceFilter">${opt({all:'All finishes',...surfaces},'all')}</select></label>
        <label>Rarity<select id="tierFilter">${options(['All rarities','Common','Rare','Epic','Legendary'])}</select></label>
        <label>Sort by<select id="copySort">${options(['Newest','Oldest','Number','Name','Energy'])}</select></label>
      </div>
      <div id="copyPages"></div><div id="copyGrid"></div>` :
      '<div class="panel"><h2>Your first empty sleeve</h2><p>Open a booster to start collecting.</p><button class="gold" data-go="packs">Booster Packs</button></div>'}
    </section>`
    if (!owned.length) return
    $('.copy-tools').oninput = () => {sheet = 0; refreshGrid()}
    sheet = 0
    refreshGrid()
  }

  function refreshGrid() {
    const grid = $('#copyGrid')
    if (!grid) return
    release(grid)
    const owned = state().cards
    const query = $('#findPrint').value.trim().toLowerCase().replace(/^#/,'')
    const filter = $('#showPrint').value, surface = $('#surfaceFilter').value, tier = $('#tierFilter').value
    const inUse = new Set(state().decks.flatMap(d => d.refs))
    const counts = new Map()
    for (const c of owned) counts.set(c.id, (counts.get(c.id) || 0) + 1)
    const items = owned.filter(c => {
      const b = Catalog[c.id]
      if (![b.name, b.id, num(b.number), c.uid].join(' ').toLowerCase().includes(query)) return false
      if (surface !== 'all' && surface !== c.finish || tier !== 'All rarities' && tier !== b.rarity) return false
      switch (filter) {
        case 'favorite': case 'preferred': return !!c[filter]
        case 'duplicate': return counts.get(c.id) > 1
        case 'deck': return inUse.has(c.uid)
        case 'full': return c.layout === 'full_art'
        case 'pilot': return b.pool === 'pilot'
        default: return true
      }
    })
    switch ($('#copySort').value) {
      case 'Newest': items.reverse(); break
      case 'Number': items.sort((a,b) => Catalog[a.id].number - Catalog[b.id].number); break
      case 'Name': items.sort((a,b) => Catalog[a.id].name.localeCompare(Catalog[b.id].name)); break
      case 'Energy': items.sort((a,b) => Bank.defs[a.id].cost - Bank.defs[b.id].cost); break
    }
    const sheets = Math.max(1,Math.ceil(items.length / perPage))
    sheet = Math.min(sheet,sheets-1)
    const end = Math.min(items.length, (sheet+1)*perPage)
    const range = items.length ? `${sheet*perPage+1}–${end} of ${items.length}` : '0'
    $('#copyPages').innerHTML = `<span>${range} matching copies · ${owned.length} owned · ${owned.length-counts.size} extras</span>
      <div class="row"><button id="copyPrev" aria-label="Previous copies" ${sheet ? '' : 'disabled'}>‹</button>
      ${sheet+1} / ${sheets}<button id="copyNext" aria-label="Next copies" ${sheet+1<sheets ? '' : 'disabled'}>›</button></div>`
    $('#copyPrev').onclick = () => {sheet--; refreshGrid()}
    $('#copyNext').onclick = () => {sheet++; refreshGrid()}
    grid.replaceChildren()
    if (!items.length) grid.textContent = 'No copies match these filters.'
    for (const card of items.slice(sheet*perPage, (sheet+1)*perPage)) {
      const button = document.createElement('button')
      button.className = 'sleeved'
      button.setAttribute('aria-label', 'Inspect ' + Catalog[card.id].name + ' · ' + card.uid)
      button.innerHTML = `<span class="copy-print"></span><b>${esc(label(card))}</b>
        <small>${esc(card.uid.toUpperCase())}${card.preferred ? ' · Display' : ''}${inUse.has(card.uid) ? ' · In deck' : ''}</small>
        ${card.favorite ? '<i>★</i>' : ''}`
      button.onclick = () => inspect(card.uid)
      grid.append(button)
      print($('.copy-print',button),card)
    }
  }

  function show(destination) {
    if (destination === 'copies') return library()
    stage.innerHTML = '<iframe id="albumFrame" title="My Binder" src="album.html" allow="gamepad *"></iframe>'
  }
  return {show, inspect, syncAlbum}
})()
