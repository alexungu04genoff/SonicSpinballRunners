// Standalone contact sheet. No server, WebGL session or access to the decision store is needed.
(() => {
  const $ = selector => document.querySelector(selector)
  const escape = value => String(value).replace(/[&<>"']/g, s => '&#' + s.charCodeAt(0) + ';')
  const zones = {studio:'Studio',green_hill:'Green Hill',casino_night:'Casino Night',ice_cap:'Ice Cap'}
  const groups = ['Scoring','Impact','Travel','Objectives']
  const designs = []
  for (const group of groups) for (const machine of Object.values(machines)) {
    if (machine.group !== group) continue
    const original = ['current','Current','Production geometry sampled for the workshop. Materials and motion are approximated in the new rig.']
    for (const [slug,name,description] of [original,...machine.variants]) {
      designs.push({machine,slug,name,description,key:machine.id+'/'+slug,number:String(designs.length+1).padStart(2,'0')})
    }
  }
  const items = new Map(designs.map(d => [d.key,d]))
  const plates = new Map()
  for (const p of window.PLATES || []) {
    if (!items.has(p.id+'/'+p.slug) || !Object.hasOwn(zones,p.zone)) continue
    if (p.file !== [p.id,p.slug,p.zone].join('-')+'.webp') continue
    plates.set(p.id+'/'+p.slug+'/'+p.zone,p)
  }
  const maxFrames = designs.length * Object.keys(zones).length
  const get = (design,zone) => plates.get(design.key+'/'+zone)
  const path = p => 'images/'+p.file
  const stamp = p => Number(p.time).toFixed(3)+' s'
  const gallery = $('#overview'), detail = $('#detail')
  let zone = 'studio', selected = null, galleryY = 0

  const favorites = (() => {
    const storageKey = 'spinball.roster.favorites.v1'
    const filter = document.querySelector('#favorites')
    const download = document.querySelector('#export')
    const warning = document.querySelector('#save-warning')
    let picks = new Map()
  
    function load() {
      try {
        const rows = JSON.parse(localStorage.getItem(storageKey) || '[]')
        picks = new Map(rows.filter(([key,note]) => items.has(key) && typeof note === 'string'))
      } catch {
        warning.hidden = false
      }
      update()
    }
  
    function update() {
      filter.textContent = '★ Favorites (' + picks.size + ')'
      download.disabled = !picks.size
    }
  
    function save() {
      try {
        localStorage.setItem(storageKey, JSON.stringify([...picks]))
        warning.hidden = true
      } catch {
        warning.hidden = false
      }
      update()
    }
  
    function render(container, design) {
      const active = picks.has(design.key)
      const button = document.createElement('button')
      button.type = 'button'
      button.textContent = active ? '★ Favorite' : '☆ Favorite'
      button.setAttribute('aria-pressed', String(active))
      button.setAttribute('aria-label', 'Favorite ' + design.machine.name + ' · ' + design.name)
      button.onclick = () => {
        if (active) {
          if (picks.get(design.key) && !confirm('Remove this favorite and its note?')) return
          picks.delete(design.key)
        } else {
          picks.set(design.key, '')
        }
        save()
        if (filter.getAttribute('aria-pressed') === 'true' && !selected) grid()
        else {
          render(container, design)
          container.firstChild.focus({preventScroll:true})
        }
      }
      container.replaceChildren(button)
      if (!active) return
      const note = document.createElement('textarea')
      note.placeholder = 'Add a note…'
      note.setAttribute('aria-label', 'Note for ' + design.machine.name + ' · ' + design.name)
      note.rows = 2
      note.value = picks.get(design.key)
      note.oninput = () => {
        picks.set(design.key, note.value)
        save()
      }
      container.append(note)
    }
  
    filter.onclick = () => {
      const active = filter.getAttribute('aria-pressed') !== 'true'
      filter.setAttribute('aria-pressed', String(active))
      filter.classList.toggle('on', active)
      grid()
    }
    download.onclick = () => {
      const favorites = designs.filter(d => picks.has(d.key)).map(d => ({
        number:d.number, mechanic:d.machine.name, design:d.name, key:d.key, note:picks.get(d.key)
      }))
      const link = document.createElement('a')
      link.href = URL.createObjectURL(new Blob([JSON.stringify({favorites}, null, 2)], {type:'application/json'}))
      link.download = 'hardware-favorites.json'
      link.click()
      setTimeout(() => URL.revokeObjectURL(link.href), 5000)
    }
    load()
    return {render, matches: d => filter.getAttribute('aria-pressed') !== 'true' || picks.has(d.key)}
  })()

  function missing(title) {
    $('#rebuild').hidden = false
    $('#missing').textContent = title
  }
  if (plates.size !== maxFrames) {
    missing(plates.size ? 'Local album · '+plates.size+' of '+maxFrames+' renders' : 'Build the Godot album')
  }
  const empty = '<span class="missing">Render unavailable</span>'
  document.addEventListener('error', e => {
    if (e.target.tagName !== 'IMG') return
    e.target.outerHTML = empty
    missing('Some local renders are missing')
  },true)

  const link = (d,z=zone) => '#'+d.key+'/'+z
  function image(d,z,lazy=false) {
    const p = get(d,z)
    if (!p) return empty
    const title = [d.machine.name,d.name,zones[z]].map(escape).join(' · ')
    return '<img src="'+path(p)+'" alt="'+title+'" width="800" height="600" '+
      (lazy?'loading="lazy" decoding="async"':'')+'>'
  }
  function zoneTabs() {
    return Object.entries(zones).map(([z,label]) =>
      '<button data-zone="'+z+'" aria-pressed="'+(z===zone)+'" class="'+(z===zone?'on':'')+'">'+label+'</button>').join('')
  }
  function cover() {
    const picks = [
      ['score_chute/crown','casino_night'],['round_bumper/sunburst','green_hill'],
      ['spring/ribbon','ice_cap'],['goal/laurel','casino_night']
    ].filter(([key,z]) => items.has(key) && get(items.get(key),z))
    const shortcuts = picks.map(([key,z]) =>
      '<a href="'+link(items.get(key),z)+'">'+escape(items.get(key).name)+' ↗</a>').join('')
    const p = picks.length ? get(items.get(picks[0][0]),picks[0][1]) : plates.values().next().value
    const d = items.get(p.id+'/'+p.slug)
    $('#cover').innerHTML = '<div class="copy"><span class="kicker">Godot 4 / '+plates.size+' local renders</span>'+
      '<h1>Hardware album</h1><p>'+Object.keys(machines).length+' mechanics. '+designs.length+' designs. '+
      'Compare existing hardware and proposals at the same scale. See each in the studio and in three staged Zone palettes.</p>'+
      '<div class="choices">'+shortcuts+'</div></div>'+
      '<a class="feature" href="'+link(d,p.zone)+'"><span class="preview">'+image(d,p.zone)+'</span>'+
      '<span class="stamp">'+escape(d.name)+' / '+zones[p.zone]+' ↗</span></a>'
  }
  function tile(d) {
    return '<div class="design"><a class="card" href="'+link(d)+'"><span class="preview">'+image(d,zone,true)+
      '<span class="thumb-id">'+d.number+'</span>'+(d.slug==='current'?'<span class="type">Current</span>':'')+
      '</span><span class="label"><b>'+escape(d.name)+'</b><small>'+escape(d.machine.name)+'</small></span></a>'+favoriteSlot(d)+'</div>'
  }
  function favoriteSlot(d) {
    return '<div class="favorite" data-key="'+escape(d.key)+'"></div>'
  }
  function showFavorites(root) {
    for (const slot of root.querySelectorAll('.favorite')) {
      favorites.render(slot,items.get(slot.dataset.key))
    }
  }
  function grid() {
    $('#zones').innerHTML = zoneTabs()
    const query = $('#query').value.toLowerCase().trim()
    const kind = $('#kind').value
    const visible = designs.filter(d => favorites.matches(d) && (!$('#group').value || d.machine.group === $('#group').value) &&
      [d.machine.name,d.key,d.name].join(' ').toLowerCase().includes(query) &&
      (kind==='all' || (kind==='current')===(d.slug==='current')))
    const summary = '<div class="summaryline"><strong>'+visible.length+' designs</strong><span class="keys">'+
      zones[zone]+' / '+(zone==='studio'?'Construction studies':'Staged interactions')+' / 800 × 600</span></div>'
    const sheets = groups.map(group => {
      const rows = visible.filter(d => d.machine.group === group)
      if (!rows.length) return ''
      return '<div class="leaf"><h2>'+group+'</h2><span class="keys">'+rows.length+' designs</span></div>'+
        '<div class="sheet">'+rows.map(tile).join('')+'</div>'
    }).join('')
    $('#grid').innerHTML = summary + (sheets || '<p class="quiet">No matches. Try a different name or category.</p>')
    showFavorites(gallery)
  }
  function panel(d) {
    const p = get(d,zone)
    const role = d.slug==='current' ? 'Existing model' : 'Proposal '+d.number
    const cost = p ? [
      stamp(p), Number(p.tris).toLocaleString('en-US')+' model tris',
      Number.isFinite(p.calls)?p.calls+' draw calls':''
    ].filter(Boolean).join(' · ') : 'Pending local render'
    return '<figure class="panel"><div class="panelTop"><h2>'+escape(d.name)+'</h2>'+favoriteSlot(d)+'<span class="kicker">'+role+'</span></div>'+
      '<button class="preview" type="button" data-zoom="'+d.key+'" '+(p?'':'disabled')+'>'+image(d,zone)+
      (p?'<span class="peek">800 × 600 ↗</span>':'')+'</button><figcaption>'+cost+'</figcaption></figure>'
  }
  function strip(d) {
    return Object.entries(zones).map(([z,label]) => {
      const p = get(d,z)
      return '<button class="card" data-zone="'+z+'" aria-pressed="'+(zone===z)+'"><span class="preview">'+image(d,z)+
        '</span><span class="label"><b>'+label+'</b><small>'+(p?stamp(p):'Pending')+'</small></span></button>'
    }).join('')
  }
  function next(step) {
    const i = designs.indexOf(selected)
    return designs[(i+step+designs.length)%designs.length]
  }
  function spread() {
    const d=selected, m=d.machine
    const sibling=slug => items.get(m.id+'/'+slug)
    const proposal=d.slug==='current' ? sibling(m.variants[0][0]) : d
    const candidates=designs.filter(x => x.machine===m).map(x =>
      '<a href="'+link(x)+'" '+(d===x?'aria-current="page"':'')+'>'+escape(x.name)+'</a>').join('')
    const title = escape(m.name)
    document.title = d.name+' · '+m.name+' · Godot album'
    $('#workshop').href = '#album'
    $('#workshop').textContent = 'All renders'
    detail.innerHTML = '<div class="crumb"><a href="#album">‹ All renders</a><div class="paging">'+
      '<a href="'+link(next(-1))+'" aria-label="Previous design">‹ Previous</a>'+
      '<span class="keys">'+d.number+' / '+designs.length+'</span><a href="'+link(next(1))+'" aria-label="Next design">Next ›</a></div></div>'+
      '<div class="heading"><div><span class="kicker">Godot / '+m.group+' / '+(zone==='studio'?'Studio':'Staged interaction')+'</span>'+
      '<h1>'+title+'</h1></div><div class="zones" role="group" aria-label="Render set">'+zoneTabs()+'</div></div>'+
      '<div class="candidates">'+candidates+'</div><div class="plates">'+panel(sibling('current'))+panel(proposal)+'</div>'+
      '<div class="cross"><h2>'+escape(d.name)+'</h2><span class="keys">Godot 4 / '+zones[zone]+'</span></div>'+
      '<p>'+escape(d.description)+'</p><div class="cross"><span class="quiet">The three Zone palettes share one interaction cue. Select either large image to inspect the full frame.</span></div>'+
      '<div class="rail">'+strip(d)+'</div>'+
      '<div class="box"><p>'+escape(m.audit)+'</p><p>These staged Godot studies use extracted current geometry and the same camera for each comparison. '+
      'The Ball stays visible through the hardware. The colored stages show Zone palettes in isolation. '+
      'Triangle counts cover the model. Draw calls include the floor and any Ball or effects.</p></div>'
    showFavorites(detail)
  }

  function route() {
    const [id,slug,z]=location.hash.slice(1).split('/')
    const candidate=items.get(id+'/'+slug)
    if (!candidate) {
      const restore=!!selected
      selected=null
      document.title='Godot render album · Gimmick Factory'
      $('#workshop').href='#score_chute/ticker/'+zone
      $('#workshop').textContent='Start comparing ↗'
      detail.hidden=true
      gallery.hidden=false
      grid()
      if (restore) window.scrollTo(0,galleryY)
      return
    }
    if (!selected) galleryY=window.scrollY
    gallery.hidden=true
    detail.hidden=false
    zone=Object.hasOwn(zones,z)?z:'studio'
    selected=candidate
    spread()
    window.scrollTo(0,0)
  }
  function setZone(z) {
    zone=z
    if (!selected) { $('#workshop').href='#score_chute/ticker/'+zone; grid(); return }
    // Keep the frame switch local so Back returns to the preceding comparison.
    history.replaceState(null,'',link(selected))
    spread()
  }
  function zoom(d) {
    $('#caption').textContent=d.machine.name+' · '+d.name+' / '+zones[zone]
    $('#print').innerHTML=image(d,zone)
    $('#large').showModal()
  }
  function start() {
    gallery.hidden=!plates.size
    if (!plates.size) return
    $('#group').innerHTML += groups.map(label => '<option>'+label+'</option>').join('')
    for (const id of ['query','kind','group']) $('#'+id).oninput=grid
    document.addEventListener('click',e => {
      const button=e.target.closest('button')
      if (!button) return
      if (button.dataset.zone) setZone(button.dataset.zone)
      if (button.dataset.zoom) zoom(items.get(button.dataset.zoom))
      if (button.id==='close') $('#large').close()
    })
    document.addEventListener('keydown',e => {
      if (e.target.matches('textarea,input,select') || !selected || $('#large').open || e.ctrlKey || e.metaKey || e.altKey) return
      if (e.key==='ArrowRight') location.hash=link(next(1))
      if (e.key==='ArrowLeft') location.hash=link(next(-1))
      if (e.key==='Escape') location.hash='album'
    })
    window.addEventListener('hashchange',route)
    cover()
    route()
  }
  start()
})()
