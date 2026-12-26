const historyLooks=[]
const deskNames={wood:'Bedroom oak',arcade:'Arcade grid',picnic:'Garden picnic',studio:'Photo studio'}
const stages=['New','Early','Half','Almost','Complete']
const stageNames=['Brand new','Early finds','Half full','Last trade','Complete']
const titleCase=s=>s[0].toUpperCase()+s.slice(1)
const choice=(value,label,current)=>`<option value="${esc(value)}" ${value===current?'selected':''}>${esc(label)}</option>`
function field(k,title,list=choices[k],labels=list) {
  const x=state.look[k]??state[k]??state.collection[k]
  return `<label class="field">${title}<select data-option="${k}">${list.map((v,i)=>choice(v,labels[i],x)).join('')}</select></label>`
}
function color(k,title) {
  return `<label class="field">${title}<input type="color" data-option="${k}" value="${state.look[k]}"></label>`
}
function check(k,title) {
  return `<label class="check"><input type="checkbox" data-option="${k}" ${state.look[k]?'checked':''}>${title}</label>`
}
function modal(title,content) {
  finishTurn()
  panel.innerHTML=`<div class="panel-top"><h2>${title}</h2>${button('dismiss','close','','Close')}</div>${content}`
  if(!panel.open) panel.showModal()
  else $('[data-do=dismiss]',panel).focus()
  panel.scrollTop=0
}
function overview() {
  const set=roster(state.collection.size)
  const missing=set.filter(c=>!known(c))
  const latest=state.collection.latest
  const source=isSnapshot()?'Imported snapshot':'Demonstration collection'
  const pages=Array.from({length:totalPages()},(_,i)=>{
    const entries=slice(i+1)
    return `<button data-page="${i+1}" class="mini ${i+1===state.page?'here':''}">
      <div>${Array.from({length:9},(_,j)=>{
        const c=entries[j]
        if(!c) return '<i></i>'
        return `<i style="--sw:${known(c)?c.accent:'#c4c6de'}">${known(c)?'<span class="portrait">'+portrait(c)+'</span>':''}</i>`
      }).join('')}</div>
      <b>Page ${pad(i+1)}</b><small>${entries.filter(known).length} / ${entries.length}</small></button>`
  }).join('')
  modal('All pages',`<p>${source} &nbsp; · &nbsp; ${count()} / ${set.length} collected${set.length===151?' &nbsp; · &nbsp; Includes 51 demo postcards':''}</p>
    <div class="totals">${rarities.map(t=>{
      const tier=set.filter(c=>c.rarity===t)
      return `<span>${t} <b>${tier.filter(known).length}/${tier.length}</b></span>`
    }).join('')}</div>
    <div class="row sort">${field('order','Sort by')}${field('layout','Layout')}${latest?`<button class="btn" data-jump="${latest}">Latest find</button>`:''}</div>
    ${state.order==='Custom'?'<p>Drag a card to another pocket to swap them. Turn pages with the folded corners. Switching to Number restores the catalogue view.</p>':''}
    <div class="minis">${pages}</div>
    ${missing.length?`<details><summary>${missing.length} missing</summary><div class="missing">${missing.map(c=>`<button data-jump="${c.id}">${state.mystery==='Hidden'?'Pocket '+(set.indexOf(c)+1):'#'+pad(c.number,3)}</button>`).join('')}</div></details>`:''}
    ${!isSnapshot()&&missing.length?`<p>Pick an empty pocket to file its demo card.</p>`:''}`)
}
function options() {
  modal('Binder options',`
    <div class="row sort">${field('layout','Pages')}${field('motion','Motion')}${field('mystery','Missing')}</div>
    <table><thead><tr><th>Action</th><th>Keyboard</th><th>Controller</th></tr></thead>
    <tbody>${[
      ['Move between pockets','Arrow keys','D-pad / left stick'],
      ['Turn pages','Page Up / Down','LB / RB'],
      ['Open, inspect or file','Enter','A'],['Return or close','Esc','B'],
      ['Flip · Favorite','X · Y','X · Y'],['Tilt','Arrow keys','Right stick'],
      ['Zoom','− / +','LT / RT'],['Collection or play','V','Left stick click'],['Change finish','Page Up / Down','LB / RB'],
      ['All pages','G','View'],['Options','?','Start']
    ].map(row=>'<tr>'+row.map(s=>'<td>'+s+'</td>').join('')+'</tr>').join('')}</tbody></table>
    <p>Drag a page or click its folded corner. Choose a page number on the sleeve to see it alone. Tilt a card with the pointer. Zoom with the wheel and drag to pan.</p>
    <div class="row wrap">${button('overview','grid','All pages')}${button('director','pen',editing()?'Collector':'Art director')}${button('import','cards','Import JSON')}</div>
    <p>Only demo data or a local JSON file you select. No connection to your game saves.</p>
    <p>Other local workshops &nbsp; <a href="../buddy_cards/index.html">Pocket Treasures</a> &nbsp; · &nbsp; <a href="../buddy_clash/index.html">Buddy Clash</a></p>`)
}
function director() {
  panel.close()
  studio.hidden=!studio.hidden
  document.body.classList.toggle('editing',editing())
  if(editing()) selectTab(opened?'Pages':'Cover')
  else {
    selected=-1
    studio.replaceChildren()
    draw()
  }
}
function selectTab(name) {
  editTab=name
  selected=-1
  if(['Cover','Stickers'].includes(name)) opened=false
  if(name==='Pages') opened=true
  draw()
  paintStudio()
  studio.scrollTop=0
}
function plate(k,uid,hex=designs[k][1]) {
  return `<div class="plate" style="--shell:${hex}">${BinderCovers.render(k,uid)}</div>`
}
function coverTools() {
  return `<div class="designs">${Object.entries(designs).map(([k,[name]])=>
    `<button data-design="${k}" aria-pressed="${state.look.design===k}">${plate(k,'preview')}${name}</button>`).join('')}</div>
    <div class="field-row">${color('shell','Cover color')}${field('border','Border')}</div>
    <label class="field">Spine label<input type="text" data-option="label" maxlength="28" value="${esc(state.look.label)}"></label>
    <div class="field-row">${check('strap','Elastic strap')}${check('badge','Club badge')}</div>
    ${field('desk','Desk',Object.keys(deskNames),Object.values(deskNames))}
    ${check('accessories','Desk accessories')}`
}
function decalTools() {
  const d=state.look.stickers[selected]
  return `<p>Pick a sticker, then drag it on the cover. Select an existing sticker to change it.</p>
    <div class="decal-grid">${Object.keys(decals).map(name=>`<button data-add="${name}" title="${name}" aria-label="Add ${name}">${sticker(name)}</button>`).join('')}</div>
    ${d?`<h3>${d.name}</h3>
      <label class="field">Size <input type="range" min="8" max="36" data-decal-edit="w" value="${d.w}"></label>
      <label class="field">Rotation <input type="range" min="-180" max="180" data-decal-edit="r" value="${d.r}"></label>
      ${button('remove','close','Remove sticker')}`:'<small>'+state.look.stickers.length+' of 32 stickers</small>'}`
}
function pageTools() {
  const coll=state.collection
  const extra=stages.includes(coll.stage)?[]:[coll.stage]
  return `<h3>${isSnapshot()?'Imported snapshot':'Demo collection'}</h3>
    <div class="field-row">${field('size','Set',[52,100,151],['52 · Standard','100 · Pilot','151 · Concept'])}${field('stage','Progress',stages.concat(extra),stageNames.concat(extra))}</div>
    ${coll.size===151?'<small>Includes 51 demo postcards and two commemorative inserts.</small>':''}
    ${isSnapshot()?'<small>Choose a demo state to try filing cards.</small>':button('find','add',complete()?'Replay last trade':'File next card')}
    <div class="field-row">${field('mystery','Missing cards')}${field('renderer','Card renderer')}</div>
    <h3>Sleeves &amp; hardware</h3>
    <div class="field-row">${field('layout','Page layout')}${field('motion','Page turn')}</div>
    <div class="field-row">${field('backing','Backing')}${field('reflection','Reflections')}</div>
    <div class="field-row">${color('tint','Page tint')}${color('divider','First tab')}</div>
    ${field('rings','Ring finish')}${check('stamp','Page completion stamps')}
    <small>Inspection uses ${window.BuddyCardsV1&&state.renderer==='Auto'?'the artist’s kit for Buddies':'the local card renderer'}. Postcards use the local print.</small>`
}
function reviewTools() {
  return `<h3>Favorite combinations</h3>
    ${button('pin','star','Save current look')}
    ${state.saved.map((o,i)=>`<div class="saved">
      <button data-load="${i}">${plate(o.design,'saved',o.shell)}<span>${designs[o.design][0]}<small>${deskNames[o.desk]} · ${o.reflection} · ${o.rings}</small></span></button>
      <button data-forget="${i}" title="Remove saved look">${icon('close')}</button></div>`).join('')}
    <label class="field">Revision notes<textarea data-option="notes" rows="5" maxlength="4000" placeholder="Which details feel right?">${esc(state.notes)}</textarea></label>
    <div class="row wrap">${button('export','save','Export JSON')}${button('import','cards','Import JSON')}</div>
    <p>Export includes your notes, saved looks, stickers, collection, favorites and settings. Import a binder file or a copy of a version 1 Compendium snapshot.</p>`
}
function paintStudio() {
  if(!editing()) return
  const scroll=studio.scrollTop
  const tabs={Cover:coverTools,Stickers:decalTools,Pages:pageTools,Review:reviewTools}
  studio.innerHTML=`<div class="studio-top"><div class="panel-top"><h2>Art director</h2>${button('director','close','','Back to collector')}</div>
    <nav>${Object.keys(tabs).map(t=>`<button data-tab="${t}" aria-pressed="${editTab===t}">${t}</button>`).join('')}</nav></div>
    <div class="tools-body">${tabs[editTab]()}
      <div class="row wrap"><button data-do="undo" class="btn" ${historyLooks.length?'':'disabled'}>${icon('undo')}Undo</button>
      <button data-do="reset" class="btn">Reset look</button></div></div>`
  studio.scrollTop=scroll
}
function remember() {
  if(historyLooks.length>=40) historyLooks.shift()
  historyLooks.push(clone(state.look))
  const undo=$('[data-do="undo"]',studio)
  if(undo) undo.disabled=false
}
function applyOption(k,value) {
  if(Object.hasOwn(state.look,k)) {
    remember()
    state.look[k]=value
    if(['rings','reflection','tint','divider','backing','stamp'].includes(k)) opened=true
    if(['shell','label','border','strap','badge'].includes(k)) opened=false
  } else if(k==='size'||k==='stage') {
    const old=state.collection
    state.collection=demo(k==='size'?+value:old.size,k==='stage'?value:stages.includes(old.stage)?old.stage:'Almost')
    state.page=1
    state.order='Number'
    opened=true
  } else {
    state[k]=value
    if(k==='order') state.page=1
  }
  selected=-1
  draw()
  save()
  paintStudio()
  if(panel.open && $('.minis',panel)) overview()
}
function studioAction(d) {
  if(d.tab) return selectTab(d.tab)
  if(d.design) {
    remember()
    const k=d.design
    Object.assign(state.look,{design:k,shell:designs[k][1],rings:k==='casino'?'Brass':k==='black'?'Gunmetal':'Chrome'})
    opened=false
  } else if(d.add) {
    if(state.look.stickers.length>=32) return toast('The sheet holds 32 stickers.')
    remember()
    selected=state.look.stickers.push({name:d.add,x:42+state.look.stickers.length%4*6,y:50,r:-8,w:18})-1
    opened=false
  } else if(d.load) {
    remember()
    state.look=clone(state.saved[+d.load])
    opened=false
  } else if(d.forget) state.saved.splice(+d.forget,1)
  else switch(d.do) {
    case 'remove': remember();state.look.stickers.splice(selected,1);selected=-1;break
    case 'undo': state.look=historyLooks.pop()||state.look;selected=-1;break
    case 'reset': remember();state.look=clone(defaults);selected=-1;break
    case 'pin':
      if(state.saved.length>=12) return toast('Remove a look to make space for another.')
      state.saved.push(clone(state.look))
      break
    case 'find':
      if(complete()) state.collection=demo(state.collection.size,'Almost')
      discover(roster(state.collection.size).find(c=>!known(c)).id)
      return paintStudio()
    case 'export': return exportJSON()
    default: return
  }
  draw()
  save()
  paintStudio()
}
function exportJSON() {
  const a=document.createElement('a')
  a.href=URL.createObjectURL(new Blob([JSON.stringify(state,null,2)],{type:'application/json'}))
  a.download='memory-lane.json'
  a.click()
  setTimeout(()=>URL.revokeObjectURL(a.href),1200)
}
$('#import').onchange=async e=>{
  const file=e.target.files[0]
  e.target.value=''
  if(!file) return
  try {
    valid(file.size<=1024*1024)
    state=parseData(JSON.parse(await file.text()),state)
  } catch { return toast('Invalid binder or collection JSON. Your settings are unchanged.') }
  historyLooks.length=0
  selected=-1
  opened=isSnapshot()
  if(isSnapshot() && state.collection.latest) {
    state.page=1+Math.floor(ordered().findIndex(c=>c.id===state.collection.latest)/9)
  }
  draw()
  paintStudio()
  save()
  toast(isSnapshot()?'Snapshot loaded · '+count()+' discoveries':'Binder loaded')
}
let rangeEdit=false
studio.addEventListener('input',e=>{
  const el=e.target,k=el.dataset.decalEdit
  if(k) {
    if(!rangeEdit) remember()
    rangeEdit=true
    const d=state.look.stickers[selected]
    d[k]=+el.value
    fitDecal(d)
    draw()
  }
  if(el.dataset.option==='notes') state.notes=el.value
  if(el.dataset.option==='label') {
    if(!rangeEdit) remember()
    rangeEdit=true
    state.look.label=el.value
    if($('.lid .label')) $('.lid .label').textContent=el.value
  }
  save()
})
document.addEventListener('change',e=>{
  const el=e.target,k=el.dataset.option
  rangeEdit=false
  if(k && k!=='notes' && k!=='label') applyOption(k,el.type==='checkbox'?el.checked:el.value)
})
panel.addEventListener('click',e=>{
  if(e.target===panel) {
    const r=panel.getBoundingClientRect()
    if(e.clientX<r.left||e.clientX>r.right||e.clientY<r.top||e.clientY>r.bottom) panel.close()
  }
})

panel.addEventListener('close',()=>{if(!panel.open)panel.replaceChildren()})
