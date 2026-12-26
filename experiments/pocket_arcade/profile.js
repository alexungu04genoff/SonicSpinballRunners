// The only persistence boundary. Pack ownership, reveals and history share one snapshot.
const Catalog = Object.fromEntries(BuddyCatalog.map(c => [c.id, c]))
const surfaces = {standard:'Standard', metallic:'Metallic', holographic:'Holographic', rainbow:'Rainbow Foil', secret:'Secret'}
const families = BuddyCardsV1.families
const loan = id => 'loan-' + id
const loaners = Object.keys(ClashCards)
const Profile = (() => {
  const key = lab => 'pocket-arcade.v1.' + (lab ? 'sandbox' : 'collection')
  const known = id => typeof id === 'string' && Object.hasOwn(Catalog, id)
  const isPrint = c => c && known(c.id) && Object.hasOwn(surfaces,c.finish) &&
    ['regular','full_art'].includes(c.layout) && Object.hasOwn(families,c.family)
  const fresh = lab => ({
    kind:'pocket-arcade', version:1, lab, decks:[], selected:0, speed:650, rival:'casual',
    reduced:matchMedia('(prefers-reduced-motion: reduce)').matches, mode:'normal',
    cards:[], packs:[], runs:[], look:null, settings:{}, wins:0, played:0, muted:false
  })
  let data, previous, storage, visible
  // All five instances are secured atomically. Keep their identities out of
  // the binder, deck picker and copy menus until that slot is turned over.
  function project() {
    const hidden=new Set()
    for (const p of data.packs) {
      if (p.opened && p.revealed.length<5) {
        p.prints.forEach((_,i)=>{if (!p.revealed.includes(i)) hidden.add(p.key+'-'+i)})
      }
    }
    visible=hidden.size ? {...data,cards:data.cards.filter(c=>!hidden.has(c.uid))} : data
  }
  const memory = {}
  function warn(message) {
    document.getElementById('warning').textContent = message
  }
  function resolve(ref, state=data) {
    if (typeof ref !== 'string') return
    if (ref.startsWith('loan-')) {
      const id = ref.slice(5)
      if ((state.lab && known(id)) || loaners.includes(id)) return {id,uid:ref}
    }
    return state.cards.find(c=>c.uid===ref)
  }
  function legal(refs,state=data) {
    if (!Array.isArray(refs) || refs.length !== 12 || new Set(refs).size !== 12) return false
    return refs.every(r => resolve(r,state))
  }
  function validate(s,lab) {
    const guard = ok => {if (!ok) throw Error('Invalid Pocket Arcade backup for this profile.')}
    guard(s?.kind==='pocket-arcade' && s.version===1 && lab===s.lab)
    guard(['normal','quick','instant'].includes(s.mode) && [0,280,650,1150].includes(s.speed) &&
      ['casual','aggressive','defensive','trickster'].includes(s.rival) && typeof s.reduced==='boolean')
    guard([s.packs,s.runs,s.cards,s.decks].every(Array.isArray) && s.settings && typeof s.settings==='object' && !Array.isArray(s.settings))
    const cfg=s.settings
    guard(!('roster' in cfg) || Array.isArray(cfg.roster) && cfg.roster.every(known))
    guard(!('zones' in cfg) || [7,10,14,20,30].includes(cfg.zones))
    guard(!('runner' in cfg) || typeof cfg.runner==='string')
    for (const k of ['upgrade','rainbowChance','secretChance','fullChance']) {
      guard(!(k in cfg) || Number.isFinite(cfg[k]) && cfg[k]>=0 && cfg[k]<=100)
    }
    guard([s.wins,s.played,s.selected].every(n=>Number.isSafeInteger(n) && n>=0) && s.selected<Bank.starters.length+s.decks.length)
    const keys = new Set(), copies = new Map(), claims = new Set()
    function checkRun(r) {
      guard(typeof r?.key==='string' && typeof r.runner==='string' && typeof r.team==='string' &&
        typeof r.ended==='string' && Number.isSafeInteger(r.zones) && Array.isArray(r.picks) && r.picks.every(p=>known(p.id)))
    }
    for (const r of s.runs) {
      checkRun(r)
      guard(!keys.has(r.key))
      keys.add(r.key)
    }
    const packIds = new Set()
    for (const p of s.packs) {
      guard(p.key==='p'+(packIds.size+1))
      packIds.add(p.key)
      guard(['Welcome','Challenge','Endless'].includes(p.source) && (p.source!=='Endless'||lab))
      guard(p.source==='Welcome' ? !p.run : !!p.run)
      if (p.run) checkRun(p.run)
      guard(!p.opened || typeof p.opened==='string' && Number.isFinite(Date.parse(p.opened)))
      guard(!p.upgrading || p.source==='Endless' && !p.opened)
      if (p.source==='Challenge') {
        guard(p.run && keys.has(p.run.key) && !claims.has(p.run.key))
        claims.add(p.run.key)
      }
      guard(Array.isArray(p.prints) && p.prints.length===5 && p.prints.every(isPrint))
      guard(Array.isArray(p.revealed) && p.revealed.every(n=>Number.isInteger(n) && n>=0 && n<5) &&
        new Set(p.revealed).size===p.revealed.length && (!p.filed || p.revealed.length===5) && (p.opened || !p.revealed.length))
      if (p.opened) p.prints.forEach((c,i)=>copies.set(p.key+'-'+i,c))
    }
    for (const c of s.cards) {
      guard(isPrint(c) && typeof c.uid==='string' && /^[a-zA-Z0-9_-]{1,110}$/.test(c.uid))
      if (c.pack) {
        const original = copies.get(c.uid)
        guard(original && c.uid.startsWith(c.pack+'-') && packIds.has(c.pack) &&
          ['id','finish','layout','family'].every(k=>original[k]===c[k]))
        copies.delete(c.uid)
      } else guard(lab && c.uid==='test-'+c.id)
    }
    guard(!copies.size && new Set(s.cards.map(c=>c.uid)).size===s.cards.length)
    guard(s.decks.every(d=>typeof d.name==='string' && d.name.length<=36 && legal(d.refs,s)))
    return s
  }
  function load(lab) {
    try {
      previous=localStorage.getItem(key(lab))
      storage=true
    } catch {
      storage=false
      previous=memory[key(lab)] || null
      warn('Storage unavailable. Export your profile before closing this tab.')
    }
    data=fresh(lab)
    if (previous) {
      try { data=validate(JSON.parse(previous),lab) }
      catch {
        storage=false
        warn('Unreadable local profile preserved. This session is temporary. Export before closing.')
      }
    }
    project()
  }
  function update(change) {
    const draft=structuredClone(data)
    change(draft)
    const raw=JSON.stringify(draft)
    if (storage) {
      if (localStorage.getItem(key(data.lab))!==previous) throw Error('Profile changed in another tab. Reload before continuing.')
      try {localStorage.setItem(key(data.lab),raw)}
      catch {throw Error('Storage full. No changes made. Export your profile for safekeeping.')}
    } else memory[key(data.lab)]=raw
    previous=raw
    data=draft
    project()
  }
  function restore(value) {
    validate(value,data.lab)
    update(s=>{for (const k of Object.keys(fresh(data.lab))) s[k]=value[k]})
  }
  function enqueue(state,source,prints,run=null) {
    const pack={key:'p'+(state.packs.length+1), source, run, prints, opened:null, revealed:[], filed:false}
    state.packs.push(pack)
    return pack.key
  }
  function open(key) {
    update(s=>{
      const p=s.packs.find(p=>p.key===key)
      if (p.opened) return
      p.opened=new Date().toISOString()
      p.prints.forEach((c,i)=>{
        s.cards.push({...c,uid:key+'-'+i,pack:key,favorite:false,preferred:false})
      })
    })
  }
  function reveal(key,index) {
    update(s=>{
      const p=s.packs.find(p=>p.key===key)
      if (!p?.opened) throw Error('Tear the seal first.')
      const seen=new Set(visible.cards.map(c=>c.id))
      for (const i of index===undefined?[0,1,2,3,4]:[index]) {
        if (p.revealed.includes(i) || !Number.isInteger(i) || i<0 || i>=5) continue
        const c=resolve(key+'-'+i,s)
        c.isNew=!seen.has(c.id)
        seen.add(c.id)
        p.revealed.push(i)
      }
    })
  }
  function decks() {
    return [...Bank.starters.map(d=>({...d,refs:d.ids.map(loan)})),...data.decks]
  }
  return {load,update,restore,enqueue,open,reveal,resolve,legal,decks,validate,get data(){return visible},
    backup:()=>JSON.stringify(data,null,2),
    reset(){if (data.lab) update(s=>Object.assign(s,fresh(true)))}}
})()
