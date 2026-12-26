(() => {
  'use strict'
  const kit=window.BuddyCardsV1, cards=window.BuddyCatalog
  const {families,finishes,patterns,backs,tiers}=kit
  const byId=new Map(cards.map(c=>[c.id,c]))
  const showcase=['chao','froggy','wizard_chao','merlina','tornado','dark_chaos','chip','rc_ufo','dreamcast','master_king_koco','shahra','flicky']
  const featured=showcase.map(id=>byId.get(id))
  const roster=[...featured,...cards.filter(c=>!showcase.includes(c.id))]
  const $=q=>document.querySelector(q), $$=q=>Array.from(document.querySelectorAll(q))
  const icons={
    studio:'M4 5q0-2 2-2h10q2 0 2 2v14q0 2-2 2H6q-2 0-2-2ZM20 6v12M11 7l1.3 3.7L15 12l-2.7 1.3L11 17l-1.3-3.7L7 12l2.7-1.3Z',
    compare:'M3 4h7v16H3ZM14 4h7v16h-7Z', binder:'M3 3h7v7H3ZM14 3h7v7h-7ZM3 14h7v7H3ZM14 14h7v7h-7Z',
    hand:'M8 4h8v16H8ZM5 8l-3 1 3 10M19 8l3 1-3 10',
    pack:'M5 2h14v20H5ZM5 6h14M5 18h14M12 8l1 3 3 1-3 1-1 3-1-3-3-1 3-1Z',
    heart:'M12 21C9 18 2 14 2 8a5.3 5.3 0 0 1 10-2 5.3 5.3 0 0 1 10 2c0 6-7 10-10 13Z',
    file:'M14 3H4v18h16V9ZM14 3v6h6M8 13h8M8 17h5',
    search:'M18 10a8 8 0 1 1-16 0 8 8 0 0 1 16 0ZM16 16l6 6',
    design:'M3 7h3m5 0h10M3 17h10m5 0h3M11 7a2.5 2.5 0 1 1-5 0 2.5 2.5 0 1 1 5 0ZM18 17a2.5 2.5 0 1 1-5 0 2.5 2.5 0 1 1 5 0Z',
    details:'M22 12a10 10 0 1 1-20 0 10 10 0 1 1 20 0ZM12 10v7m0-11v1',
    notes:'M4 16 17 3l4 4L8 20l-5 1ZM14 6l4 4M12 20h9',
    expand:'M3 9V3h6M15 3h6v6M21 15v6h-6M9 21H3v-6',
    close:'M5 5l14 14M5 19 19 5', prev:'M15 5l-7 7 7 7',next:'M9 5l7 7-7 7',
    flip:'M10 3v18l-7-3V6ZM14 4h6v4M14 20h6v-4M13 12h9m-3-3 3 3-3 3',
    auto:'M5 5h7C23 5 26 17 12 18H6M8 2 5 5l3 3M5 15l-3 3 3 3M10 10l5 2-5 3Z',
    check:'M4 12l5 5L20 6', rotate:'M4 10a8 8 0 1 1 2 8M4 4v6h6', download:'M12 3v12m-5-5 5 5 5-5M4 16v5h16v-5',
    upload:'M12 15V3m-5 5 5-5 5 5M4 16v5h16v-5', sun:'M17 12a5 5 0 1 1-10 0 5 5 0 1 1 10 0ZM12 1v2m0 18v2M1 12h2m18 0h2M4 4l2 2m12 12 2 2M4 20l2-2M18 6l2-2'
  }
  const icon=id=>`<svg class="icon" viewBox="0 0 24 24" aria-hidden="true"><path d="${icons[id]}"/></svg>`
  function button(action,name,glyph='',cls='',title=name) {
    const toggle=/^(studio|compare|hand|binder|design|details|notes|family|finish|collection|play|auto|favorite|backs|editionPair|familyPair)(\/|$)/.test(action)
    const pressed=toggle?`aria-pressed="${cls.includes('active')||cls.includes('on')}"`:''
    return `<button data-act="${action}" class="${cls}" ${pressed} aria-label="${title}" title="${title}">${glyph?icon(glyph):''}${name}</button>`
  }
  const options=(set,value)=>Object.entries(set).map(([k,name])=>`<option value="${k}" ${k===value?'selected':''}>${name}</option>`).join('')
  const choice=(key,set,value,label)=>`<select aria-label="${label}" data-choice="${key}">${options(set,value)}</select>`
  const no=c=>String(c.number).padStart(3,'0')
  const modes={studio:'Studio',compare:'Compare',hand:'Hand',binder:'Binder'}
  const tabs={design:'Design',details:'Details',notes:'Notes'}
  const ratings={real:'Catalogue',...Object.fromEntries(Object.keys(tiers).map(k=>[k,k]))}
  const sizes={fit:'Fit',126:'126 px',160:'160 px',189:'189 px',252:'252 px'}
  const groups={all:'All '+cards.length,picks:'Featured 12',standard:'Standard 52',pilot:'Pilot +48',number:'By number',...Object.fromEntries(Object.keys(tiers).map(k=>[k,k]))}
  const storage='buddy-cards.review.v1'
  const reduce=matchMedia('(prefers-reduced-motion: reduce)')
  const defaults={id:'chao',family:'circuit',finish:'holographic',pattern:'stars',rarity:'real',back:'orbit',light:-48,intensity:85}
  let design={...defaults}, mode='studio',tab='design',view='collection',size='fit',flipped=false,auto=false,rotation=0,reduced=false
  let compare='family',other='coast',page=0,packIndex=0,results=roster
  let saved=[],toastTimer,focusCard,focusBack,hand=[]
  const live={panel:[],stage:[],dialog:[]}
  const current=()=>byId.get(design.id)
  const motion=()=>reduced||reduce.matches
  const key=d=>JSON.stringify(Object.keys(defaults).map(field=>d[field]))
  const existing=()=>saved.find(s=>key(s.design)===key(design))
  function notify(message) {
    clearTimeout(toastTimer)
    $('#notice').textContent=message
    $('#notice').classList.add('show')
    toastTimer=setTimeout(()=>$('#notice').classList.remove('show'),3100)
  }
  function persist() {
    try { localStorage.setItem(storage,JSON.stringify(saved)) }
    catch { notify('Browser storage unavailable. Export JSON to keep changes.') }
    $('#count').textContent=saved.filter(d=>d.favorite).length
    $('#saved').classList.toggle('marked',saved.some(d=>d.favorite))
  }
  function updateReview(prop,value) {
    let entry=existing()
    if (!entry) {
      entry={design:{...design},favorite:false,note:''}
      saved.push(entry)
    }
    entry[prop]=value
    if (!entry.note&&!entry.favorite) saved.splice(saved.indexOf(entry),1)
    persist()
  }
  function validate(entries) {
    if (!Array.isArray(entries)||entries.length>5000) throw Error()
    return entries.map(({design:d,note,favorite})=>{
      const look={...defaults}
      for (const [k,v] of Object.entries({family:families,finish:finishes,rarity:ratings,pattern:patterns,back:backs})) {
        if (typeof d[k]!=='string'||!Object.hasOwn(v,d[k])) throw Error()
        look[k]=d[k]
      }
      if (!byId.has(d.id)||typeof note!=='string'||note.length>4000||typeof favorite!=='boolean') throw Error()
      if (!Number.isInteger(d.light)||Math.abs(d.light)>180||!Number.isInteger(d.intensity)||d.intensity<0||d.intensity>100) throw Error()
      return {design:{...look,id:d.id,light:d.light,intensity:d.intensity},note,favorite}
    })
  }
  function dispose(area) {
    for (const card of live[area]) card.destroy()
    live[area]=[]
  }
  function mount(el,c=current(),d=design,opts={},area='stage') {
    const {family,finish,pattern,rarity,light,intensity,back}=d
    const config={family,pattern,light,intensity:intensity/100,view,reducedMotion:motion(),...opts}
    const preview={...c,finish,rarity:rarity==='real'?c.rarity:rarity}
    const instance=config.view==='back'&&back!=='orbit' ? kit.previewBack(el,back,config) : kit.mount(el,preview,config)
    live[area].push(instance)
    return instance
  }
  function fillSky() {
    let stars=''
    for (let i=1;i<=200;i++) {
      const x=i*i*133%919, y=(i*673+i*i*41)%857
      stars+=`<circle cx="${x}" cy="${y}" r="${i%4*.37+.4}" fill="#b9ddff" opacity="${.16+i%5*.1}"/>`
    }
    for (const [x,y,s] of [[152,224,1],[748,260,.6],[179,653,.7],[720,590,1.1],[107,541,.4],[784,178,.3],[702,608,.37],[127,253,.42]]) {
      stars+=`<path d="M0-12Q1-1 8 0Q1 1 0 12Q-1 1-8 0Q-1-1 0-12" transform="translate(${x} ${y}) scale(${s})" fill="#b3d4ff"/>`
    }
    $('#stars').innerHTML=`<g fill="none" stroke="#799cf5" opacity=".22" transform="translate(450 410) rotate(-31)">
      <ellipse rx="471" ry="206"/><ellipse rx="461" ry="199" stroke-dasharray="2 8" stroke-width="2"/>
      <circle r="331"/><circle r="343" stroke-dasharray="1 13" stroke-width="5"/></g>`+stars
  }
  function thumb(c) {
    const [x,y,w,h,iw,ih]=c.crop, s=80/Math.max(w,h)
    return `<button type="button" class="thumb ${c.id===design.id?'active':''}" data-act="pick/${c.id}" title="#${no(c)} · ${c.name} · ${c.rarity}">
      <b style="--accent:${c.accent};--tier:${tiers[c.rarity]}"><img loading="lazy" decoding="async" alt="" src="${c.art}" style="width:${iw*s}%;height:${ih*s}%;left:${50-s*(x+w/2)}%;top:${49-s*(y+h/2)}%"><i></i></b><span>${c.name}</span></button>`
  }
  function shelf() {
    const q=$('#find').value.toLowerCase().trim().replace(/^#/,'')
    const group=$('#pool').value
    const list=group==='picks'?featured:group==='number'?cards:roster
    results=list.filter(c=>(['all','picks','number'].includes(group)||group===c.pool||group===c.rarity)&&
      (c.name.toLowerCase().includes(q)||c.id.includes(q)||no(c).includes(q)))
    $('#shelf').innerHTML=results.map(thumb).join('')||'<p class="wide muted">No matching Buddies.</p>'
    $('#shelf').scrollTop=0
    page=0
    if (mode==='binder'||mode==='hand') stage()
  }
  function navigate(step) {
    const list=mode==='hand' && (results.length<5 || !results.includes(current())) ? roster : results.length?results:roster
    const index=list.indexOf(current())
    pick(list[(index<0?0:(index+step+list.length)%list.length)].id)
  }
  function pick(id) {
    design.id=id
    if (mode==='binder') page=Math.floor(Math.max(0,results.indexOf(current()))/9)
    flipped=false
    refresh()
    $('#shelf .active')?.scrollIntoView({block:'nearest',inline:'nearest',container:'nearest'})
  }
  function tabsFor(target,set,active) {
    $(target).innerHTML=Object.entries(set).map(([id,name])=>button(id,name,id,active===id?'active':'')).join('')
  }
  function refresh() {
    tabsFor('#modes',modes,mode)
    for (const b of $$('.thumb')) b.classList.toggle('active',b.dataset.act==='pick/'+design.id)
    panel()
    stage()
  }


  function panel() {
    dispose('panel')
    tabsFor('#tabs',tabs,tab)
    const p=$('#panel'), c=current()
    const heading=`<div class="kicker">No. ${no(c)} <strong style="color:${tiers[c.rarity]}">${c.rarity}</strong></div>
      <h2>${c.name}</h2><p class="muted">${families[design.family]} · ${finishes[design.finish]}</p>`
    if (tab==='details') {
      p.innerHTML=`<section class="info">${heading}
        <p class="quote">“${c.flavorText}”</p>
        <p>${c.origin} · ${c.pool==='pilot'?'Pilot addition':'Standard roster'}</p>
        ${design.rarity!=='real'?`<small>Preview tier · ${design.rarity}. Catalogue tier stays ${c.rarity}.</small>`:''}</section>
        <section class="info"><div class="kicker">${c.pool==='pilot'?'Pilot':'Pinball'} rules</div>
        <h3>Level 1</h3><p>${c.pinballText}</p>
        ${c.upgrade?`<h3>Level 2</h3><p>${c.upgrade}</p>`:'<p class="muted">No further upgrade.</p>'}
        ${c.pilotText?`<h3>Alternate Pilot rules</h3><p>${c.pilotText}</p><p>${c.pilotUpgrade||''}</p>`:''}</section>
        <section class="info"><div class="kicker">Card game · sample</div><h3>${c.game.type} · Strength ${c.game.strength}</h3><p>${c.game.abilityText}</p></section>
        <section class="info"><div class="kicker">Collector record · concept</div><p class="muted">No player profile connected. The game records best levels and the latest discovery.</p>
        ${['First discovery','Times selected','Victories','Lifetime contributions','Achievement progress'].map(n=>`<p class="row">${n}<span class="muted">—</span></p>`).join('')}</section>`
      return
    }
    if (tab==='notes') {
      p.innerHTML=`<section class="info">${heading}<p class="muted">${patterns[design.pattern]} · ${design.intensity}% foil · ${design.light}°</p></section>
        <section class="info"><label for="note" class="kicker">Revision notes</label><textarea rows="7" maxlength="4000" id="note" placeholder="What should change on this print?"></textarea>
        <small>Saved in this browser for this combination. Export JSON to share or back up your review.</small>
        ${button('reviews','Saved designs','heart') }${button('export','Export JSON','download')}${button('import','Import JSON','upload')}</section>`
      $('#note').value=existing()?.note||''
      return
    }
    const foil=!['standard','metallic'].includes(design.finish)
    const slider=(id,label,lo,hi,unit)=>`<label class="range"><span class="row">${label}<output id="${id}Value">${design[id]}${unit}</output></span>
      <input type="range" min="${lo}" max="${hi}" value="${design[id]}" data-slider="${id}" aria-label="${label}"></label>`
    p.innerHTML=`<section><div class="kicker">Design family <strong>${families[design.family]}</strong></div>
      <div class="families">${Object.keys(families).map(f=>button('family/'+f,'','',design.family===f?'active':'',families[f])).join('')}</div></section>
      <section><div class="kicker">Finish</div><div class="finishes">
      ${Object.entries(finishes).map(([k,name])=>button('finish/'+k,`<i class="swatch ${k}"></i>${name}${design.finish===k?icon('check'):''}`,'',design.finish===k?'active':'',name)).join('')}</div></section>
      <section class="fields">
        ${foil?`<label class="wide">Foil pattern${choice('pattern',patterns,design.pattern,'Foil pattern')}</label>`:''}
        <label>Rarity preview${choice('rarity',ratings,design.rarity,'Rarity preview')}</label>
        <label>Back design${choice('back',backs,design.back,'Back design')}</label>
      </section>
      <section><div class="kicker">Lighting ${icon('sun')}</div>
        ${slider('light','Light angle',-180,180,'°')}
        ${design.finish!=='standard'?slider('intensity','Foil intensity',0,100,'%'):''}
        <label class="check"><input type="checkbox" id="reduce" ${motion()?'checked':''} ${reduce.matches?'disabled':''}>Reduce motion</label>
      </section>`
    $$('.families button').forEach((el,i)=>mount(el,c,{...design,family:Object.keys(families)[i],finish:'standard'},
      {view:'collection',thumbnail:true},'panel'))
  }
  function controls() {
    const fav=existing()?.favorite
    const segment=(items,selected)=>`<div class="segment">${Object.entries(items).map(([act,name])=>button(act,name,'',selected===act?'active':'')).join('')}</div>`
    const inspect=button('expand','','expand','expand','Full-screen inspection')
    const bar=$('#bar'), actions=$('#actions')
    bar.innerHTML=(mode==='hand'?'<h3>Five-card hand</h3>':segment({collection:'Collection',play:'Play'},view))+
      (mode==='studio'&&view==='play'?choice('size',sizes,size,'Gameplay width'):'')+inspect
    const like=button('favorite',fav?'Saved':'Favorite','heart',fav?'filled on':'')
    const flip=button('flip',flipped?'Front':'Flip','flip',flipped?'on':'')
    if (mode==='studio') {
      actions.innerHTML=flip+button('rotate','','rotate','mini','Rotate 90°')+
        (motion()?'':button('auto','Auto tilt','auto',auto?'on':''))+like
    } else if (mode==='compare') {
      actions.innerHTML=segment({familyPair:'Families',editionPair:'Editions',backs:'Backs'},compare==='backs'?'backs':compare+'Pair')
    } else if (mode==='hand') {
      actions.innerHTML=flip+choice('size',sizes,size,'Gameplay width')+button('next','Next hand','next')
    } else {
      const pages=Math.max(1,Math.ceil(results.length/9))
      actions.innerHTML=button('prevPage','','prev','','Previous page')+`<b>Page ${page+1} of ${pages}</b>`+button('nextPage','','next','','Next page')
    }
  }
  function stage() {
    dispose('stage')
    controls()
    const box=$('#stage'), c=current()
    box.className=mode
    if (mode==='studio') {
      const fit=rotation%180?'min(59cqw,76cqh,630px)':'min(64cqw,68cqh,630px)'
      const width=view==='play'&&size!=='fit'?`min(${size}px,${fit})`:fit
      box.innerHTML=button('prev','','prev','arrow prev','Previous Buddy')+
        `<div class="single" style="width:${width};transform:rotate(${rotation}deg)"></div>`+
        button('next','','next','arrow next','Next Buddy')
      mount($('.single'),c,design,{rotation,view:flipped?'back':view,interactive:true,autoTilt:auto&&!motion()})
    } else if (mode==='compare') {
      const designs=compare==='family'?[design,{...design,family:other}]:
        compare==='edition'?[{...design,finish:'standard'},{...design,finish:design.finish==='standard'?'holographic':design.finish}]:
        Object.keys(backs).map(back=>({...design,back}))
      box.innerHTML=designs.map((d,i)=>`<div class="pair ${compare==='backs'?'three':''}">
        <div class="print"></div>
        ${compare==='family'&&i?choice('other',families,other,'Second family'):
          `<b>${compare==='family'?families[d.family]:compare==='edition'?finishes[d.finish]:backs[d.back]}</b>`}</div>`).join('')
      $$('.pair .print').forEach((el,i)=>mount(el,c,designs[i],{view:compare==='backs'?'back':view,interactive:true}))
    } else if (mode==='hand') {
      const list=results.length>=5&&results.includes(c)?results:roster
      hand=Array.from({length:5},(_,i)=>list[(list.indexOf(c)+i)%list.length])
      box.innerHTML=`<div class="fan" style="--w:${size==='fit'?'min(24cqw,54cqh,210px)':size+'px'}">${hand.map((item,i)=>
        `<button data-act="inspect/${i}" aria-label="Inspect card ${i+1}" style="--i:${i-2};--j:${Math.abs(i-2)}"></button>`).join('')}</div>`
      $$('.fan button').forEach((el,i)=>mount(el,hand[i],design,{view:flipped?'back':'play',thumbnail:true}))
    } else {
      const slice=results.slice(page*9,page*9+9)
      if (!slice.length) { box.innerHTML='<p>No matching Buddies.</p>';return }
      box.innerHTML=`<div class="sleeves">${Array.from({length:9},(_,i)=>slice[i]?
        button('inspect/'+slice[i].id,'','','sleeve',slice[i].name):'<div class="sleeve"></div>').join('')}</div>`
      $$('.sleeves button').forEach((el,i)=>mount(el,slice[i],design,{thumbnail:true}))
    }
  }


  const dialog=$('#dialog')
  function open(type,content) {
    dispose('dialog')
    dialog.className=type
    dialog.innerHTML=button('close','','close','dismiss','Close')+content
    dialog.setAttribute('aria-label',type.startsWith('pack')?'Sample pack':type==='inspect'?'Collector inspection':'Saved design decisions')
    for (const card of live.stage) card.pause(true)
    if (!dialog.open) dialog.showModal()
  }
  function inspect() {
    const c=focusCard
    open('inspect',`<div class="large"></div><div class="inspectTools">
      ${button('prev','','prev','','Previous Buddy') }${button('flip',focusBack?'Front':'Flip','flip')}
      ${motion()?'':button('auto','Auto tilt','auto',auto?'on':'')}${button('next','','next','','Next Buddy')}</div>`)
    mount($('.large'),c,design,{view:focusBack?'back':mode==='hand'?'play':view,interactive:true,autoTilt:auto&&!motion()},'dialog')
  }
  function reviews() {
    open('reviews',`<h2>Saved designs</h2><p class="muted">Favorites and revision notes</p>
      <div class="reviewsList"></div>${button('export','Export JSON','download','primary') } ${button('import','Import JSON','upload')}`)
    if (!saved.length) $('.reviewsList').textContent='Favorite a print or write a note to keep it here.'
    saved.forEach(({design:d,note,favorite},i)=>{
      const c=byId.get(d.id)
      const row=document.createElement('button')
      row.dataset.act='review/'+i
      row.innerHTML=`<img loading="lazy" alt="" src="${c.art}"><span><strong>${c.name}</strong> · ${families[d.family]}<small>${finishes[d.finish]} · ${patterns[d.pattern]} · ${d.rarity==='real'?c.rarity:d.rarity}</small><span></span></span>${favorite?icon('heart'):''}`
      row.querySelector('span span').textContent=note
      $('.reviewsList').append(row)
    })
  }
  const pack=[
    ['froggy','coast','standard','stars'],['dreamcast','shift','metallic','lines'],
    ['wizard_chao','wave','full_art','confetti'],['merlina','lunar','secret','ripple'],['chao','circuit','holographic','stars']
  ]
  function unwrap(i) {
    packIndex=i
    if (i<0) {
      open('pack',`<h2>Pocket Treasures</h2><button class="wrapper" data-act="unwrap" aria-label="Open sample pack">
        <img src="backs/orbit.svg" alt=""><b>5 COLLECTOR CARDS</b></button>
        ${button('unwrap','Open sample pack','pack','primary')}<p>Fixed five-card preview · No rewards or save changes</p>`)
    } else {
      const [id,family,finish,pattern]=pack[i]
      open('pack reveal',`<div class="kicker">Pocket Treasures · 0${i+1} / 05</div>
        <div class="pull"></div><div class="row">${button('keep','View in studio','studio')}
        ${i===pack.length-1?button('close','Done','check','primary'):button('unwrap','Next card','next','primary')}</div>`)
      mount($('.pull'),byId.get(id),{...defaults,family,finish,pattern},{view:'collection',interactive:true},'dialog')
    }
  }
  function download() {
    const payload={schemaVersion:1,workshop:'buddy_cards',decisions:saved}
    const link=document.createElement('a')
    link.href=URL.createObjectURL(new Blob([JSON.stringify(payload,null,2)],{type:'application/json'}))
    link.download='buddy-card-decisions.json'
    link.click()
    setTimeout(()=>URL.revokeObjectURL(link.href),3000)
  }
  async function upload(file) {
    if (!file) return
    try {
      if (file.size>8000000) throw Error()
      const data=JSON.parse(await file.text())
      if (data.schemaVersion!==1||data.workshop!=='buddy_cards') throw Error()
      const incoming=validate(data.decisions)
      const merged=new Map([...saved,...incoming].map(entry=>[key(entry.design),entry]))
      saved=Array.from(merged.values())
      persist()
      dialog.close()
      refresh()
      notify('Imported '+incoming.length+' designs.')
    } catch { dialog.close();notify('Invalid Buddy Cards review. Current decisions kept.') }
  }
  function act(action) {
    const [cmd,v]=action.split('/')
    const inspecting=dialog.open&&dialog.classList.contains('inspect')
    if (Object.hasOwn(modes,cmd)) { mode=cmd; flipped=false;rotation=0;page=0;refresh();return }
    if (Object.hasOwn(tabs,cmd)) { tab=cmd;panel();$('#panel').scrollTop=0;return }
    switch(cmd) {
      case 'pick': pick(v);return
      case 'family': case 'finish':
        design[cmd]=v
        flipped=false
        if (compare==='backs') compare=cmd==='finish'?'edition':'family'
        if (other===design.family) other=Object.keys(families).find(f=>f!==design.family)
        panel();break
      case 'prev':case 'next':{
        const step=cmd==='next'?1:-1
        if (!inspecting) navigate(step*(mode==='hand'?5:1))
        else {
          const list=mode==='hand'?hand:results.includes(focusCard)?results:roster
          focusCard=list[(list.indexOf(focusCard)+step+list.length)%list.length]
          inspect()
        }
        return
      }
      case 'nextPage':case 'prevPage':{
        const pages=Math.max(1,Math.ceil(results.length/9))
        page=(page+pages+(cmd==='nextPage'?1:-1))%pages
        break
      }
      case 'collection':case 'play':view=cmd;flipped=false;break
      case 'familyPair':case 'editionPair':case 'backs':compare=cmd.replace('Pair','');break
      case 'auto':auto=!auto;break
      case 'rotate':rotation=(rotation+90)%360;break
      case 'flip':if (inspecting) {focusBack=!focusBack;inspect();return} flipped=!flipped;break
      case 'favorite':updateReview('favorite',!existing()?.favorite);controls();return
      case 'expand':case 'inspect':
        focusCard=!v?current():mode==='hand'?hand[Number(v)]:byId.get(v)
        focusBack=flipped
        inspect();return
      case 'reviews':reviews();return
      case 'review':design={...saved[Number(v)].design};dialog.close();mode='studio';rotation=0;size='fit';pick(design.id);return
      case 'unwrap':unwrap(packIndex+1);return
      case 'keep':{
        const [id,family,finish,pattern]=pack[packIndex]
        design={...defaults,id,family,finish,pattern}
        mode='studio';view='collection';rotation=0;dialog.close();pick(id);return
      }
      case 'close':dialog.close();return
      case 'export':download();return
      case 'import':$('#json').click();return
      default:return
    }
    stage()
    if (inspecting) inspect()
  }
  document.addEventListener('click',e=>{
    const source=e.target.closest('button')
    const action=source?.dataset.act
    if (!action) return
    const keyboard=e.detail===0
    act(action)
    if (keyboard && !source.isConnected) {
      const area=dialog.open?dialog:document
      area.querySelector(`[data-act="${action}"]`)?.focus({preventScroll:true})
    }
  })
  document.addEventListener('input',e=>{
    const t=e.target,slider=t.dataset.slider
    if (slider) {
      design[slider]=Number(t.value)
      $('#'+slider+'Value').textContent=t.value+(slider==='light'?'°':'%')
      for (const card of live.stage) card.setLighting(design.light,design.intensity/100)
      if (mode==='studio') controls()
    } else if (t.id==='note') updateReview('note',t.value)
    else if (t.id==='find') shelf()
  })
  document.addEventListener('change',e=>{
    const t=e.target,k=t.dataset.choice
    if (t.id==='pool') return shelf()
    if (t.id==='reduce') {reduced=t.checked;auto=false;document.body.classList.toggle('still',reduced)}
    else if (t.id==='json') { upload(t.files[0]); t.value='';return }
    else if (k==='size') size=t.value
    else if (k==='other') other=t.value
    else if (k) {
      design[k]=t.value
      flipped=k==='back'
      if (flipped&&mode==='compare') compare='backs'
      if (flipped&&mode==='binder') mode='studio'
      if (k==='back') tabsFor('#modes',modes,mode)
    } else return
    stage()
  })
  document.addEventListener('keydown',e=>{
    if (e.target.matches('input,textarea,select')||e.ctrlKey||e.altKey||e.metaKey) return
    if (dialog.open&&!dialog.classList.contains('inspect')) return
    const action={ArrowLeft:'prev',ArrowRight:'next',f:'flip'}[e.key]
    if (action==='flip'&&!dialog.open&&!['studio','hand'].includes(mode)) return
    if (action) {e.preventDefault();act(action)}
  })
  document.addEventListener('error',e=>{
    if(e.target.matches?.('.thumb img,.reviewsList img')) {
      const tag=document.createElement('small')
      tag.textContent='Art pending'
      tag.className='pending'
      e.target.replaceWith(tag)
    }
  },true)
  dialog.addEventListener('close',()=>{
    dispose('dialog')
    dialog.replaceChildren()
    for (const card of live.stage) card.pause(false)
  })
  $('#saved').onclick=reviews
  $('#openPack').onclick=()=>unwrap(-1)
  $('#files').onclick=()=>open('files',`<h2>Design decisions</h2><p>Export favorites and notes as JSON. Import merges designs and updates matching combinations.</p>
    ${button('export','Export JSON','download','primary')} ${button('import','Import JSON','upload')}`)
  reduce.addEventListener('change',()=>{
    auto=false
    refresh()
    if (dialog.open&&dialog.classList.contains('inspect')) inspect()
  })
  $$('[data-icon]').forEach(el=>el.insertAdjacentHTML('afterbegin',icon(el.dataset.icon)))
  $('#pool').innerHTML=options(groups,'all')
  try {saved=validate(JSON.parse(localStorage.getItem(storage)||'[]'));persist()}
  catch {notify('Could not load browser storage. Export reviews to keep changes.')}
  fillSky()
  shelf()
  refresh()
})()
