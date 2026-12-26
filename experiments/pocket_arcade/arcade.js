'use strict'
const $ = (s, root=document) => root.querySelector(s)
const $$ = (s, root=document) => [...root.querySelectorAll(s)]
const esc = s => String(s ?? '').replace(/[&<>"']/g,c=>'&#'+c.charCodeAt(0)+';')
const num = n => String(n).padStart(3,'0')
const label = c => [c.layout==='full_art'?'Full Art':'',surfaces[c.finish]].filter(Boolean).join(' · ')
const opt = (values,value) => Object.entries(values).map(([v,n])=>
  `<option value="${esc(v)}" ${String(value)===v?'selected':''}>${esc(n)}</option>`).join('')
const options = (values,value) => opt(Object.fromEntries(values.map(v=>[v,v])),value)
const stage = $('#stage'), modal = $('#modal')
const rivalName = 'Emerl'
const playStyles = {casual:'Casual',aggressive:'Aggressive',defensive:'Defensive',trickster:'Trickster'}
const speeds = {1150:'Relaxed',650:'Normal',280:'Quick',0:'Instant'}
const state = () => Profile.data
const save = Profile.update
let page, toastTimer
const mounts = new Map()
const icons = {
  home:'M2 12 12 3 22 12M5 10v11h5v-6h4v6h5V10',
  binder:'M6 3h14v18H6zM9 3v18M3 8h4M3 16h4M12 8h5',
  decks:'M9 6h11v15H9zM5 18 2 4l12-2M12 11h5M12 15h3',
  packs:'M4 3h16v18H4zM4 6h16M4 18h16M12 9l3 3-3 3-3-3z',
  runs:'M3 10a9 9 0 1 1 1 7M3 4v6h6M12 7v6l4 2',
  lab:'M9 3h6M10 3v6L3 20q0 1 2 1h14q2 0 2-1L14 9V3M7 14h10',
  settings:'M3 6h6m4 0h8M3 18h10m4 0h4M3 12h2m4 0h12M9 4h4v4H9zM5 10h4v4H5zM13 16h4v4h-4z',
  play:'M6 3v18l14-9z',close:'M5 5l14 14M19 5 5 19',back:'M20 12H4M11 5l-7 7 7 7'
}
function icon(name) {
  return `<svg aria-hidden="true" class="icon" viewBox="0 0 24 24"><path d="${icons[name]}" stroke="currentColor" fill="${name==='play'?'currentColor':'none'}" stroke-linecap="round" stroke-linejoin="round" stroke-width="2"/></svg>`
}
function toast(text) {
  $('#toast').textContent=text
  clearTimeout(toastTimer)
  toastTimer=setTimeout(()=>$('#toast').textContent='',3600)
}
window.addEventListener('error',e=>{if(e.message) toast(e.error?.message || e.message)})
function release(root) {
  for (const [host,view] of mounts) if (root.contains(host) || !host.isConnected) {
    view.destroy()
    mounts.delete(host)
  }
}
function clear() {release(stage);stage.replaceChildren()}
function dismiss() {release(modal);modal.close();modal.replaceChildren()}
function dialog(html,style='') {
  release(modal)
  modal.className=style
  modal.innerHTML=`<button class="close" aria-label="Close">${icon('close')}</button>`+html
  $('.close',modal).onclick=dismiss
  if (!modal.open) modal.showModal()
}
modal.oncancel=e=>{e.preventDefault();dismiss()}
modal.onclick=e=>{if(e.target===modal) {
  const b=modal.getBoundingClientRect()
  if(e.clientX<b.left||e.clientX>b.right||e.clientY<b.top||e.clientY>b.bottom) dismiss()
}}
function confirmAction(message,action,accept) {
  dialog(`<h2>${esc(message)}</h2><div class="row"><button id="cancel">Cancel</button><button class="gold" id="accept">${esc(action)}</button></div>`)
  $('#cancel').onclick=dismiss
  $('#accept').onclick=()=>{dismiss();accept()}
}
function portrait(id) {
  const c=Catalog[id], [x,y,w,h,iw,ih]=c.crop
  const side=Math.max(w,h)*1.09
  return `<span class="portrait"><img alt="" draggable="false" src="${esc(c.art)}" onerror="this.parentNode.classList.add('missing');this.remove()"
    style="width:${100*iw/side}%;height:${100*ih/side}%;left:${50-100*(x+w/2)/side}%;top:${50-100*(y+h/2)/side}%"></span>`
}
// V1 combines the full-art layout and foil. The adapter grades that layer separately.
function print(host,c,interactive=false,back=false) {
  release(host)
  if (back) {
    const view=BuddyCardsV1.mount(host,null,{view:'back',interactive,reducedMotion:state().reduced})
    mounts.set(host,view)
    return view
  }
  const full=c.layout==='full_art', finish=full?'full_art':c.finish==='rainbow'?'holographic':c.finish||'standard'
  const design=BuddyPrints[c.id]
  const rarity=Catalog[c.id].rarity
  const view=BuddyCardsV1.mount(host,{...Catalog[c.id],finish},{
    family:c.family || design.family,view:'collection',interactive,reducedMotion:state().reduced,
    pattern:c.finish==='rainbow'?'prism':c.finish==='secret'?'ripple':'stars',
    intensity:c.finish==='rainbow' ? .81 : .61
  })
  mounts.set(host,view)
  const svg=host.firstChild.shadowRoot
  // Keep the five workshop frames and print each Buddy's own sky through them.
  const sky=svg.querySelector('#rush,#day,#nebula,#dome')
  if(sky) {
    const stops=sky.querySelectorAll('stop')
    stops[0].setAttribute('stop-color','#'+design.sky)
    stops[Math.floor(stops.length/2)].setAttribute('stop-color','#'+design.horizon)
  }
  if(c.finish==='rainbow' || full) {
    const printed=BuddyCardsV1.finishes[finish].toUpperCase()
    const surface={standard:'FA',metallic:'FA · METAL',holographic:'FA · HOLO',rainbow:full?'FA · PRISM':'RAINBOW',secret:'FA · SECRET'}[c.finish]
    for (const t of svg.querySelectorAll('text')) if(t.textContent===printed) t.textContent=surface
    host.firstChild.setAttribute('aria-label',Catalog[c.id].name+', '+label(c))
  }
  if (full && ['standard','metallic'].includes(c.finish)) {
    svg.querySelectorAll('[data-energy]').forEach(g=>g.style.display='none')
    if (c.finish==='metallic') svg.querySelectorAll('#rim stop').forEach((stop,i)=>
      stop.setAttribute('stop-color',['#854624','#fffcc9','#ffac14','#fff'][i%4]))
  }
  if (c.finish==='rainbow'||c.finish==='secret'&&full) {
    svg.querySelectorAll('[data-facet]').forEach(g=>g.setAttribute('opacity',.8))
    const edge=document.createElementNS('http://www.w3.org/2000/svg','rect')
    for(const [k,v] of Object.entries({x:7,y:7,width:616,height:866,rx:25,fill:'none',stroke:c.finish==='secret'?'url(#gilt)':'url(#light0)','stroke-width':13})) edge.setAttribute(k,v)
    svg.querySelector('svg').append(edge)
  }
  const frame=document.createElementNS('http://www.w3.org/2000/svg','rect')
  const width={Common:5,Rare:9,Epic:13,Legendary:17}[rarity]
  for(const [key,value] of Object.entries({x:10,y:10,width:610,height:860,rx:23,
      fill:'none',stroke:BuddyCardsV1.tiers[rarity],'stroke-width':width})) frame.setAttribute(key,value)
  svg.querySelector('svg').append(frame)
  return view
}
function nav() {
  const lab=state().lab, pending=state().packs.filter(p=>!p.filed).length
  document.body.classList.toggle('sandbox',lab)
  document.body.classList.toggle('reduced',state().reduced)
  document.body.dataset.page=page
  $('#nav').innerHTML=`<button class="brand" data-go="home"><i class="ball"></i>POCKET <em>ARCADE</em></button>
    <nav>${Object.entries({home:'Play',binder:'My Binder',decks:'My Decks',packs:'Booster Packs',runs:'Run Memories',lab:'Playtest Lab'}).map(([id,title])=>
      `<button data-go="${id}" class="${page===id||id==='binder'&&page==='copies'?'active':''}">${icon(id)}<span>${title}</span>${id==='packs'&&pending?`<b>${pending}</b>`:''}</button>`).join('')}</nav>
    ${lab?'<button id="exitLab">Exit sandbox</button>':''}
    <button id="settings" title="Options and backups" aria-label="Options">${icon('settings')}</button>`
  if(lab) $('#exitLab').onclick=()=>go('exit')
  $('#settings').onclick=settings
}
function go(next,detail) {
  if (page==='battle' && Battle.live()) return confirmAction('Leave this match?', 'Leave',()=>{Battle.stop();go(next,detail)})
  if (page==='battle') Battle.stop()
  if (next==='exit') {Profile.load(false);next='home'}
  if (next==='lab'&&!state().lab) Profile.load(true)
  dismiss()
  clear()
  page=next
  nav()
  window.scrollTo(0,0)
  switch(next) {
    case 'battle': Battle.start(detail);break
    case 'decks': Decks.show(detail);break
    case 'binder': case 'copies': Collection.show(next,detail);break
    case 'lab': case 'packs': case 'runs': Packs.show(next,detail);break
    default: home()
  }
}
document.addEventListener('click',e=>{
  const b=e.target.closest('[data-go]')
  if (b) go(b.dataset.go)
})
function home() {
  const s=state(), packs=s.packs.filter(p=>!p.filed).length
  stage.innerHTML=`<section class="home">
    <div class="launch">
      <img class="logo" src="logo.svg" alt="Pocket Arcade · Spinball Runners">
      <div class="kicker">★ &nbsp; BUMPER SHOT &nbsp; ★</div>
      <button class="gold jumbo" data-go="battle">${icon('play')} PLAY NOW</button>
      <div class="row choices">
        <label>My deck<select id="chooseDeck">${opt(Profile.decks().map(d=>d.name),s.selected)}</select></label>
        <label>Emerl’s play style<select id="rival">${opt(playStyles,s.rival)}</select></label>
      </div>
      <button class="plain" id="how">How to play</button>
    </div>
    <div class="showcase">
      <div class="fan"><div></div><div></div><div></div></div>
      <div class="featured">${Packs.wrapper(7)}</div>
      <button class="test" id="test">${icon('lab')} OPEN TEST PACK</button>
      <button class="plain" data-go="packs">${packs?packs+' waiting · '+(s.lab?'Sandbox':'My packs'):'Browse boosters'} ›</button>
    </div>
  </section>`
  $('#chooseDeck').onchange=e=>save(s=>s.selected=+e.target.value)
  $('#rival').onchange=e=>save(s=>s.rival=e.target.value)
  $('#how').onclick=how
  $('#test').onclick=()=>go('lab','open')
  $('.featured button').onclick=()=>go('packs')
  ;['froggy','sonic_omochao','merlina'].forEach((id,i)=>print($$('.fan>div')[i],{id,finish:i===2?'secret':'holographic'}).setTilt(i/3-.4,.2))
}
function how() {
  dialog(`<div class="kicker">Pocket Arcade</div><h2>Bumper Shot</h2><ol>${Bank.help.map(t=>`<li>${esc(t)}</li>`).join('')}</ol>
    <p>Your practice rival is Emerl, the robot who learns other fighters’ techniques in Sonic Battle.</p>
    <p>Drag or select a card, then choose a glowing lane. Hover to predict the shot. Right-click or press I to inspect.</p>
    <p>Use 1–9 for your hand, A / S / D for your lanes, Q / W / E for targets and Space to pass. Esc cancels aim.</p>`)
}
function download() {
  const a=document.createElement('a')
  a.href=URL.createObjectURL(new Blob([Profile.backup()],{type:'application/json'}))
  a.download='pocket-'+(state().lab?'sandbox':'collection')+'.json'
  a.click()
  setTimeout(()=>URL.revokeObjectURL(a.href),1000)
}
function readFile(callback) {
  const input=$('#file'),lab=state().lab
  input.value=''
  input.onchange=async()=>{
    try {
      const file=input.files[0]
      if (!file) return
      if (file.size>32*1024*1024) throw Error('Choose a JSON file smaller than 32 MB.')
      const json=JSON.parse(await file.text())
      if (lab===state().lab) callback(json)
    } catch(e) {toast(e.message)}
  }
  input.click()
}
function settings() {
  dialog(`<div class="kicker">${state().lab?'Sandbox':'Personal collection'}</div><h2>Options</h2>
    <label>Opponent speed<select id="speed">${opt(speeds,state().speed)}</select></label>
    <label class="row"><input type="checkbox" id="motion" ${state().reduced?'checked':''}> Reduce motion</label>
    <label class="row"><input type="checkbox" id="mute" ${state().muted?'checked':''}> Mute sound effects</label>
    <p>Stored in this browser on this device. Export before moving the folder or clearing browser data.</p>
    <div class="row"><button id="backup">Export JSON</button><button id="restore" ${page==='battle'?'disabled':''}>Restore backup</button></div>`)
  $('#speed').onchange=e=>save(s=>s.speed=+e.target.value)
  $('#mute').onchange=e=>{save(s=>s.muted=e.target.checked);Sfx('flip')}
  $('#motion').onchange=e=>{save(s=>s.reduced=e.target.checked);nav();Collection.syncAlbum()}
  $('#backup').onclick=download
  $('#restore').onclick=()=>readFile(json=>{
    Profile.validate(json,state().lab)
    confirmAction('Replace this entire profile with the backup?', 'Restore',()=>{Profile.restore(json);go('home')})
  })
}
document.addEventListener('keydown',e=>{
  if(modal.open || e.ctrlKey || e.metaKey || e.altKey || e.repeat || /INPUT|SELECT|TEXTAREA/.test(e.target.tagName)) return
  if(page==='battle') Battle.key(e)
  else if(['packs','lab'].includes(page)) Packs.key(e)
})
document.addEventListener('visibilitychange',()=>document.body.classList.toggle('hidden',document.hidden))
// Resume only in the same tab, so a new visit always starts in the personal collection.
let resume
try { resume=JSON.parse(sessionStorage.getItem('pocket-arcade.resume')) } catch {}
window.addEventListener('pagehide',()=>{
  try {
    const id=['lab','packs'].includes(page) ? Packs.current() : ''
    sessionStorage.setItem('pocket-arcade.resume',JSON.stringify({lab:state().lab,id}))
  } catch {}
})
Profile.load(resume?.lab===true)
if(!state().packs.length && globalThis.Rewards) {
  save(s=>Profile.enqueue(s,'Welcome',Rewards.pack({key:'welcome-v1',zones:7,roster:loaners})))
}
go(resume?.id?'packs':'home',resume?.id)
