const $ = (selector, root = document) => root.querySelector(selector)
const $$ = (selector, root = document) => Array.from(root.querySelectorAll(selector))
const clamp = (n, low, high) => Math.max(low, Math.min(high, n))
const pad = (n, length = 2) => String(n).padStart(length, '0')
const esc = s => String(s).replace(/[&<>"']/g, c => '&#'+c.charCodeAt(0)+';')
const designs = {
  purple: ['Transparent Purple','#7542d8'], blue: ['Classic Blue','#1256bf'],
  white: ['Dream White','#fff4db'], casino: ['Casino Collector','#241148'],
  black: ['Industrial Black & Red','#272931'], garden: ['Garden Edition','#90d9bd']
}
const metals = {
  Chrome: '#414261,#b5bdd4,#fbfcff,#83879a,#50546a,#ffffff,#91909a,#323143',
  Brass: '#6f3a18,#eba138,#fff5c3,#edb448,#915523,#fff8c6,#e09c2e,#663813',
  Gunmetal: '#16192b,#596384,#aebddd,#434b62,#232039,#7984a0,#3d3947,#1c1c23'
}
const finishes = ['standard','metallic','holographic','full_art','secret']
const rarities = ['Common','Rare','Epic','Legendary']
const cards = new Map(BinderCatalog.cards.map(c => [c.id, c]))
const defaults = {
  design:'purple', shell:'#7542d8', label:"Alex’s collection", rings:'Chrome', tint:'#d1e1ff',
  divider:'#ff7457', backing:'Clear', reflection:'Soft', border:'Plain', strap:true,
  badge:false, stamp:true, accessories:true, desk:'wood',
  stickers: [{name:'Pond pal',x:20,y:14,r:-14,w:17},{name:'Sea glass',x:79,y:82,r:15,w:16}]
}
const choices = {
  design:Object.keys(designs), rings:Object.keys(metals), backing:['Clear','Dark'],
  reflection:['Soft','Glossy','Matte'], border:['Plain','Stitched','Gold foil'],
  desk:['wood','arcade','picnic','studio'], layout:['Auto','Single','Spread'],
  motion:['Normal','Fast','Reduced'], mystery:['Number','Silhouette','Hidden'],
  order:['Number','Rarity','Discovery','Favorites','Custom'], renderer:['Auto','Fallback']
}
const clone = value => JSON.parse(JSON.stringify(value))
const key = 'spinball.buddyBinder.v1'
function roster(size) {
  return BinderCatalog.cards.filter(c => size === 52 ? c.pool === 'standard' : size === 151 || c.pool !== 'demo')
}
function demo(size, stage) {
  const count = {New:0, Early:Math.ceil(size*.18), Half:Math.floor(size/2), Almost:size-1, Complete:size}[stage]
  const set = roster(size)
  // Deterministic discovery order scatters gaps across all pages. Save Froggy for the last trade.
  const hash = c => [...c.id].reduce((n,s) => (n*31+s.charCodeAt(0))%65521, 17)
  const found = set.filter(c => c.id!=='froggy').sort((a,b) => hash(a)-hash(b)).concat(cards.get('froggy')).slice(0,count)
  return {size, stage, levels:Object.fromEntries(found.map(c => [c.id, c.maxLevel>1 && hash(c)%3===0 ? 2 : 1])),
    latest:stage==='Complete' ? '' : found.at(-1)?.id || ''}
}
function fresh() {
  return {kind:'buddy-binder',version:1, look:clone(defaults), collection:demo(52,'Almost'),
    placements:{}, favorites:[], finishes:{froggy:'holographic',chao:'metallic'}, page:1,
    layout:'Auto', motion:matchMedia('(prefers-reduced-motion: reduce)').matches?'Reduced':'Normal',
    mystery:'Number', order:'Number', renderer:'Auto', notes:'', saved:[]}
}
function valid(value) {
  if (!value) throw Error('Invalid binder data')
}
function fitDecal(d) {
  // A rotated square stays inside the usable cover even at the largest size.
  const half = .71*d.w
  d.x = clamp(d.x, 3+half, 97-half)
  d.y = clamp(d.y, 3+half*25/32, 97-half*25/32)
  return d
}
function readLook(o) {
  const result = {}
  for (const [k,v] of Object.entries(defaults)) {
    const x = o[k]
    if (k==='stickers') {
      valid(Array.isArray(x) && x.length<=32)
      result[k] = x.map(({name,x,y,r,w}) => {
        valid(typeof name==='string' && Object.hasOwn(decals,name) && [x,y,r,w].every(Number.isFinite) && w>=8 && w<=36 && Math.abs(r)<=180)
        return fitDecal({name,x,y,r,w})
      })
    } else {
      valid(typeof v===typeof x)
      if (choices[k]) valid(choices[k].includes(x))
      else if (typeof x==='string') valid(k==='label' ? x.length<=28 : /^#[\da-f]{6}$/i.test(x))
      result[k] = x
    }
  }
  return result
}
function readLevels(source, size) {
  valid(source && typeof source==='object' && !Array.isArray(source))
  const levels = {}
  const ids = new Set(roster(size).map(c=>c.id))
  for (const [id,level] of Object.entries(source)) {
    valid(Number.isSafeInteger(level) && level>0)
    if (ids.has(id)) levels[id] = Math.min(level, cards.get(id).maxLevel)
  }
  valid(Object.keys(levels).length || !Object.keys(source).length)
  return levels
}
function parseData(x, current) {
  valid(x.version===1)
  if (!x.kind && x.levels && current) {
    const size = Object.keys(x.levels).some(id=>cards.get(id)?.pool==='pilot') ? 100 : current.collection.size===100 ? 100 : 52
    const levels = readLevels(x.levels,size)
    const latest = typeof x.latest==='string' && Object.hasOwn(levels,x.latest) ? x.latest : ''
    return {...current, collection:{size,levels,latest,stage:'Snapshot'}, order:'Number',page:1}
  }
  valid(x.kind==='buddy-binder')
  const s = fresh()
  s.look = readLook(x.look)
  const {size,stage,latest} = x.collection
  valid([52,100,151].includes(size) && ['New','Early','Half','Almost','Complete','Custom','Snapshot'].includes(stage))
  const levels = readLevels(x.collection.levels,size)
  valid(typeof latest==='string' && (!latest || Object.hasOwn(levels,latest)))
  s.collection = {size,stage,levels,latest}
  for (const k of ['layout','motion','mystery','order','renderer']) {
    valid(choices[k].includes(x[k]))
    s[k] = x[k]
  }
  valid(Array.isArray(x.favorites) && x.favorites.every(id=>cards.has(id)))
  s.favorites = [...new Set(x.favorites)]
  for(const [key,ids] of Object.entries(x.placements||{})) {
    valid(['52','100','151'].includes(key) && Array.isArray(ids) && ids.length===+key)
    const keys=new Set(ids)
    valid(roster(+key).every(c=>keys.has(c.id)))
    s.placements[key]=ids
  }
  s.finishes = {}
  for (const [id,f] of Object.entries(x.finishes)) {
    valid(cards.has(id) && finishes.includes(f))
    s.finishes[id] = f
  }
  valid(Number.isInteger(x.page) && x.page>=1 && x.page<=17 && typeof x.notes==='string' && x.notes.length<=4000)
  s.page = x.page
  s.notes = x.notes
  valid(Array.isArray(x.saved) && x.saved.length<=12)
  s.saved = x.saved.map(readLook)
  return s
}
let state = fresh(), stored = true
try {
  const data = localStorage.getItem(key)
  if (data) state = parseData(JSON.parse(data))
} catch { stored = false }
function save() {
  try { localStorage.setItem(key,JSON.stringify(state)) }
  catch { if(stored) toast('Storage unavailable. Export JSON to keep your changes.'); stored=false }
}
function known(c) { return !!state.collection.levels[c.id] }
function ordered() {
  const set = roster(state.collection.size)
  if (state.order==='Custom' && state.placements[state.collection.size]) return state.placements[state.collection.size].map(id=>cards.get(id))
  if (state.order==='Favorites') return set.filter(c=>known(c) && state.favorites.includes(c.id))
  if (state.order==='Rarity') set.sort((a,b)=>rarities.indexOf(a.rarity)-rarities.indexOf(b.rarity))
  if (state.order==='Discovery') {
    const rank = new Map(Object.keys(state.collection.levels).map((id,i)=>[id,i]))
    set.sort((a,b)=>(rank.get(a.id)??999)-(rank.get(b.id)??999))
  }
  return set
}
function cardData(c) {
  const level = state.collection.levels[c.id] || 1
  const pilot = state.collection.size>52
  const pinballText = (level>1 && ((pilot && c.pilotUpgrade) || c.upgrade)) || (pilot && c.pilotText) || c.pinballText
  return {...c, level, pinballText, finish:state.finishes[c.id] || c.finish}
}
const reduced = () => state.motion==='Reduced'
const duration = ms => reduced() ? 0 : Math.round(ms * (state.motion==='Fast' ? .42 : 1))
const count = () => Object.keys(state.collection.levels).length
const complete = () => count()===state.collection.size
const isSnapshot = () => state.collection.stage==='Snapshot'
