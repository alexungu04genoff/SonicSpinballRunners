// A sealed pack gets its prints once. Opening and filing only advance that pack.
globalThis.Packs = (() => {
  const designs = {
    0:['First Serve','chao','#0164c2','#38eedf'],
    7:['Coast Circuit','froggy','#048c99','#bff453'],
    10:['Sky Sprint','flicky','#205be0','#42e5ff'],
    14:['Solar Flare','orange_wisp','#bd3543','#ffbf27'],
    20:['Moon Chase','hero_chaos','#5625ab','#ff74c8'],
    30:['Prism Rush','cheese','#321678','#4bffe4']
  }
  const floors = {
    7:'1 Holographic or better',10:'2 Holographic or better',14:'3 Holographic or better',
    20:'1 Full Art + 3 other holograms or better',30:'1 Rainbow Foil + 1 Full Art + 3 other holograms or better'
  }
  const runners=['Random','Cream','Sonic','Tails','Knuckles','Amy','Big','Shadow','Rouge','Omega','Espio','Charmy','Vector','Metal Sonic','Sage','Eggman','Marine','Silver','Blaze','Emerl','Tikal','Chaos 0']
  const defaultSettings={zones:7,runner:'Random',controlled:false,roster:[],rarity:'All',special:'ordinary',
    family:'auto',finish:'auto',layout:'auto',upgrade:18,fullChance:5,rainbowChance:2,secretChance:.5}
  const grade=c=>['standard','metallic','holographic','rainbow','secret'].indexOf(c.finish)*2+Number(c.layout==='full_art')
  const config=()=>({...defaultSettings,...state().settings})
  const getPack=id=>state().packs.find(p=>p.key===id)
  const tier=p=>p.source==='Endless'?Rewards.milestone(p.run.zones):0
  const best=c=>['Epic','Legendary'].includes(Catalog[c.id].rarity) || grade(c)>=6 || c.layout==='full_art'
  let active='', busy=false, face='front', deskPage=0
  function wrapper(zone,id='',caption='') {
    const [name,buddy,a,b]=designs[zone]
    return `<button type="button" class="wrapper z${zone}" data-pack="${id}" aria-label="${name} booster" style="--bag:${a};--foil:${b}">
      <span class="crimp"></span><span class="package">
        <span class="packNo">★ &nbsp; ${zone?zone+' ZONES':'SERIES 01'} &nbsp; ★</span>
        <img src="logo.svg" draggable="false" alt="Pocket Arcade">
        <span class="medal">${portrait(buddy)}</span>
        <strong>${name}</strong><small>5 BUDDY CARDS</small>
      </span><span class="crimp bottom"></span><span class="seal"></span>
      ${caption?`<span class="packCaption">${esc(caption)}</span>`:''}</button>`
  }
  function motion() {
    return `<label class="mode">Opening <select id="pace">${opt({normal:'Normal',quick:'Quick',instant:'Instant'},state().mode)}</select></label>`
  }
  function bindMotion() {
    $('#pace').onchange=e=>save(s=>s.mode=e.target.value)
  }
  function saveSettings(change) {
    save(s=>{if (s.lab) s.settings={...config(),...change}})
  }
  function simulate(settings,key,zones,runner,roster) {
    const run=Rewards.simulate({key,runner,zones,roster})
    const prints=Rewards.pack({key,zones,roster:run.picks.map(p=>p.id),upgrade:settings.upgrade,
      fullChance:settings.fullChance,rainbowChance:settings.rainbowChance,secretChance:settings.secretChance,
      ...(settings.controlled?{family:settings.family,finish:settings.finish,layout:settings.layout,
        duplicate:settings.special==='duplicate',exceptional:settings.special==='exceptional'}:{})})
    // Keep guaranteed slots unpredictable, even when opening fifty packs in a row.
    const rng=Clash.random('pocket-shuffle/'+key)
    for (let j=4;j>0;j--) {
      const k=Math.floor(rng()*(j+1))
      ;[prints[k],prints[j]]=[prints[j],prints[k]]
    }
    run.controlled=settings.controlled
    return {run,prints}
  }
  function create(count=1,endless=false) {
    if (!state().lab) throw Error('Open the Playtest Lab first.')
    const settings=config()
    if(endless) {settings.controlled=false;settings.zones=7}
    const {zones,controlled}=settings
    const roster=controlled?BuddyCatalog.filter(c=>
      (!settings.roster.length||settings.roster.includes(c.id))&&(settings.rarity==='All'||settings.rarity===c.rarity)).map(c=>c.id):[]
    if (controlled && !roster.length) throw Error('No cards match that rarity and roster.')
    let latest
    save(s=>{
      for (let i=0;i<count;i++) {
        const key=crypto.randomUUID()
        const rng=Clash.random('pocket-runner/'+key)
        const runner=settings.runner==='Random'?Clash.pick(runners.slice(1),rng):settings.runner
        const {run,prints}=simulate(settings,key,zones,runner,roster)
        latest=Profile.enqueue(s,'Endless',prints,run)
        if(endless) s.packs.at(-1).upgrading=settings
      }
    })
    return latest
  }
  // Keep the same sealed pack and odds throughout an Endless simulation.
  function marathon(id) {
    if(!state().lab) return
    const p=getPack(id), zone=tier(p)
    const nextZone=[10,14,20,30].find(n=>n>zone)
    const title=`${esc(p.run.runner)} · ${zone} Zones`
    dialog(`<div class="kicker">Simulated Endless · #${num(id.slice(1))}</div>
      <h2>${title}</h2><div class="rewardSample">${wrapper(zone)}</div>
      <p><b>Secured</b> · ${floors[zone]}</p>
      <p>${nextZone?'Keep going to upgrade this same pack. A loss keeps your last milestone.':'Top milestone secured. Your reward is safe.'}</p>
      <div class="row">${nextZone?`<button class="gold" id="advance">Reach ${nextZone} Zones</button>`:''}
      <button id="lose">Simulate loss</button><button id="take">Open pack</button></div>`,'marathon')
    if(nextZone) $('#advance').onclick=()=>{
      const upgrade=simulate(p.upgrading,p.run.key,nextZone,p.run.runner,[])
      for (const pick of upgrade.run.picks) {
        const prior=p.run.picks.find(c=>c.id===pick.id)
        if(prior) pick.act=prior.act
      }
      save(s=>Object.assign(s.packs.find(q=>q.key===id),upgrade))
      marathon(id)
    }
    function finish(loss) {
      save(s=>{
        const pack=s.packs.find(q=>q.key===id)
        delete pack.upgrading
        pack.run.lost=loss
      })
      dismiss()
      if(loss) {desk();toast(`Run over. Your ${zone}-Zone pack is on the desk.`)}
      else lift(id)
    }
    $('#lose').onclick=()=>finish(true)
    $('#take').onclick=$('.rewardSample button').onclick=()=>finish(false)
  }
  function stats() {
    const s=state(), ids=new Set(s.cards.map(c=>c.id))
    const standard=[...ids].filter(id=>Catalog[id].pool==='standard').length
    return `<div class="packStats">${[[s.packs.filter(p=>p.opened).length,'Opened'],[s.cards.length-ids.size,'Duplicates'],[standard+'/52','Standard'],[ids.size+'/100','Pilot']].map(([value,label])=>
      `<span><b>${value}</b> ${label}</span>`).join('')}</div>`
  }
  function labControls() {
    const c=config()
    return `<div class="labControls panel">
      <div class="kicker">Playtest Lab · Isolated profile</div>
      <h2>Booster sandbox</h2>
      <div class="switcher"><button data-control="0" aria-pressed="${!c.controlled}">Natural</button><button data-control="1" aria-pressed="${c.controlled}">Controlled</button></div>
      <p>${c.controlled?'Set the eligible pool and override any print layer.':'Each pack rolls a fresh Standard run. Only its recruits can appear.'}</p>
      <div class="row">
        <label>Milestone<select id="zones">${opt(Object.fromEntries(Object.keys(floors).map(n=>[n,n+' Zones'])),c.zones)}</select></label>
        <label>Runner<select id="runner">${options(runners,c.runner)}</select></label>${motion()}
      </div>
      <p class="floor">★ ${floors[c.zones]}${c.controlled?' before overrides':''}</p>
      ${c.controlled?`<div class="controls">
        <label>Rarity<select id="rarity">${options(['All','Common','Rare','Epic','Legendary'],c.rarity)}</select></label>
        <label>Pack<select id="special">${opt({ordinary:'Mixed',duplicate:'Duplicates',exceptional:'Exceptional'},c.special)}</select></label>
        <label>Surface<select id="finish">${opt({auto:'Random',...surfaces},c.finish)}</select></label>
        <label>Layout<select id="layout">${opt({auto:'Random',regular:'Regular',full_art:'Full Art'},c.layout)}</select></label>
        <label>Edition<select id="family">${opt({auto:'Buddy default',...families},c.family)}</select></label>
        <button id="roster">Buddies · ${c.roster.length||'All'}</button>
      </div>`:''}
      <div class="row"><button id="odds">Drop rates</button><button id="stock">+5 sealed</button>${c.controlled?'':'<button id="endless">Endless run</button>'}<button id="trial">Test battle</button></div>
      <button class="test" id="openTest">${icon('lab')} OPEN TEST PACK</button>
      <div class="row extras"><button class="plain" id="unlock">Unlock all 100</button>
        <button class="plain" id="almost">99 / 100</button><button class="plain" id="reset">Reset sandbox</button></div>
    </div>`
  }
  function roster() {
    const chosen=new Set(config().roster)
    dialog(`<h2>Custom roster</h2><p>Choose one Buddy for five copies, or up to five to guarantee each one. An empty list uses the whole catalogue. The rarity filter still applies.</p>
      <div class="row"><input id="findBuddy" type="search" placeholder="Find a Buddy"><button id="none">Clear</button><button class="gold" id="applyRoster">Use roster</button></div>
      <div class="pickList">${BuddyCatalog.map(c=>`<label class="row"><input type="checkbox" value="${c.id}" ${chosen.has(c.id)?'checked':''}>${portrait(c.id)} ${esc(c.name)} <small>${c.rarity}</small></label>`).join('')}</div>`,'roster')
    $('#findBuddy').oninput=e=>$$('.pickList label').forEach(l=>l.hidden=!l.innerText.toLowerCase().includes(e.target.value.toLowerCase()))
    $('#none').onclick=()=>$$('.pickList input').forEach(box=>box.checked=false)
    $('#applyRoster').onclick=()=>{saveSettings({roster:$$('.pickList :checked').map(c=>c.value)});dismiss();desk()}
  }
  function odds() {
    const settings=config()
    dialog(`<div class="kicker">Experimental · per card</div><h2>Drop rates</h2>
      <form id="rates"><div class="controls">${Object.entries({upgrade:'Metallic or Holo',fullChance:'Full Art',rainbowChance:'Rainbow Foil',secretChance:'Secret'}).map(([k,v])=>
        `<label>${v} %<input type="number" required min="0" max="100" step="0.1" name="${k}" value="${Number(settings[k])}"></label>`).join('')}</div>
      <p>Full Art rolls independently. Secret beats Rainbow Foil, then the milestone sets a floor. Extra upgrades split evenly between Metallic and Holographic. The 30-Zone Rainbow slot stays Rainbow.</p>
      <p>Natural rosters draw without replacement using Common / Rare / Epic / Legendary weights of 50 / 30 / 16 / 4. Each pack samples its recruits equally.</p>
      <div class="row"><button type="button" id="defaults">Defaults</button><button class="gold">Save rates</button></div></form>`)
    $('#rates').onsubmit=e=>{
      e.preventDefault()
      saveSettings(Object.fromEntries([...new FormData(e.target)].map(([k,v])=>[k,Number(v)])))
      dismiss()
    }
    $('#defaults').onclick=()=>$$('#rates input').forEach(x=>x.value=defaultSettings[x.name])
  }
  function trial() {
    dialog(`<div class="kicker">Practice table</div><h2>Test battle</h2>
      <div class="row"><button id="banks">Bumper combo</button><button id="shield">Break a shield</button></div>
      <label>Try a Buddy<select id="which">${opt(Object.fromEntries(BuddyCatalog.map(c=>[c.id,c.name+' · '+Bank.defs[c.id].ability])),'cheese')}</select></label>
      <button class="gold" id="try">Play with 5 energy</button>`)
    $('#banks').onclick=()=>go('battle','banks')
    $('#shield').onclick=()=>go('battle','shield')
    $('#try').onclick=()=>go('battle','try:'+$('#which').value)
  }
  function fill(almost) {
    if (!state().lab) return
    if (almost) Profile.reset()
    save(s=>{
      const owned=new Set(s.cards.map(c=>c.id))
      for(const c of BuddyCatalog) if(!owned.has(c.id)&&(!almost||c.id!=='froggy')) {
        s.cards.push({uid:'test-'+c.id,id:c.id,family:BuddyPrints[c.id].family,finish:'standard',layout:'regular'})
      }
      if(almost) s.settings={...defaultSettings,controlled:true,roster:['froggy','chao','cheese','cubot','chip']}
    })
    desk()
    toast(almost?'One missing Buddy. Open a test pack to finish the set.':'All 100 Buddies unlocked in the sandbox.')
  }
  function bindLab() {
    $$('[data-control]').forEach(b=>b.onclick=()=>{saveSettings({controlled:b.dataset.control==='1'});desk()})
    $$('.labControls select:not(#pace)').forEach(sel=>sel.onchange=()=>{
      saveSettings({[sel.id]:sel.id==='zones'?+sel.value:sel.value})
      if(sel.id==='zones') desk()
    })
    if ($('#roster')) $('#roster').onclick=roster
    $('#odds').onclick=odds
    $('#trial').onclick=trial
    $('#stock').onclick=()=>{create(5);deskPage=0;desk()}
    if($('#endless')) $('#endless').onclick=()=>{
      const id=state().packs.find(p=>p.upgrading)?.key || create(1,true)
      deskPage=0
      desk()
      marathon(id)
    }
    $('#openTest').onclick=()=>openAnother()
    $('#unlock').onclick=()=>fill(false)
    $('#almost').onclick=()=>confirmAction('Replace all sandbox data with the 99-card test?', 'Set up',()=>fill(true))
    $('#reset').onclick=()=>confirmAction('Erase only the sandbox collection, decks and settings?', 'Reset sandbox',()=>{Profile.reset();desk()})
  }
  function pile() {
    const waiting=state().packs.filter(p=>!p.filed).reverse()
    const pages=Math.max(1,Math.ceil(waiting.length/5))
    deskPage=Math.min(deskPage,pages-1)
    const shown=waiting.slice(deskPage*5,deskPage*5+5)
    return `<section class="pile">
      <div class="row"><h3>${waiting.length?'On the desk · '+waiting.length:'The desk is clear'}</h3>
        ${pages>1?`<button id="older" ${deskPage+1===pages?'disabled':''}>Older</button><button id="newer" ${!deskPage?'disabled':''}>Newer</button>`:''}</div>
      <div class="sealedStack" style="--count:${shown.length}">${shown.length?shown.map((p,i)=>
        `<div style="--n:${i-(shown.length-1)/2}">${wrapper(tier(p),p.key,(p.opened?'Resume':p.run?.runner||p.source)+' · #'+num(p.key.slice(1)))}</div>`).join(''):
        `<div class="emptyPile">${wrapper(config().zones)}<strong>${state().lab?'Make a fresh pack':'Complete a seven-Zone Challenge'}</strong></div>`}</div>
      <small>${waiting.length?'Pick a booster to lift it off the desk.':state().lab?'Open a test pack or add five to the pile.':'Import a run in Run Memories to earn a pack.'}</small>
    </section>`
  }
  function desk() {
    clear();active='';busy=false
    nav()
    const s=state()
    stage.innerHTML=`<div class="wrap boosterDesk">
      <div class="deskGrid">${s.lab?labControls():`<section class="panel welcome">
        <div class="kicker">Pocket Treasures · Series 01</div><h2>Booster Packs</h2>
        <p>Five playable cards in every foil wrapper. Your first pack is on the house.</p>
        <p>Bring back a full Challenge run to earn a pack featuring the Buddies you recruited.</p>
        ${motion()}<div class="row"><button class="gold" data-go="runs">Run Memories</button><button data-go="lab">Booster sandbox</button></div>
      </section>`}${pile()}</div>
      <div class="shelfFoot">${stats()}<button id="history">Recent pulls</button><button id="best">Best pulls</button><button data-go="copies">All copies</button></div>
      ${s.lab?'<p class="hint">Sandbox only · N opens another pack · Space tears or reveals · 1–5 selects · S skips</p>':''}</div>`
    bindMotion()
    if(s.lab) bindLab()
    $('#history').onclick=()=>history(false)
    $('#best').onclick=()=>history(true)
    if($('#older')) {
      $('#older').onclick=()=>{deskPage++;desk()}
      $('#newer').onclick=()=>{deskPage--;desk()}
    }
    $$('.sealedStack [data-pack]').forEach(b=>{
      b.onclick=()=>b.dataset.pack?lift(b.dataset.pack):s.lab?openAnother():go('runs')
    })
  }
  function opened() {
    return state().packs.filter(p=>p.opened && p.revealed.length===5).sort((a,b)=>String(b.opened).localeCompare(String(a.opened)))
  }
  function runLine(p) {
    return p.run ? `${esc(p.run.runner)} · ${Number(p.run.zones)} Zones · ${esc(p.run.team)}` : 'Welcome pack'
  }
  function history(top) {
    const packs=opened()
    const bestCards=packs.flatMap(p=>p.prints.map((c,i)=>({...c,uid:p.key+'-'+i}))).sort((a,b)=>grade(b)-grade(a)).slice(0,12)
    dialog(`<div class="kicker">${packs.length} packs revealed</div><h2>${top?'Personal bests':'Recent pulls'}</h2>
      ${top?'<p>Ranked by surface, then Full Art. Rarity and battle strength are separate.</p>':''}
      ${packs.length?'':'Reveal a full pack to see it here.'}
      <div class="reel">${top?bestCards.map(c=>`<button data-copy="${c.uid}">${portrait(c.id)} <span>${esc(Catalog[c.id].name)}<small>${label(c)}</small></span></button>`).join(''):
        packs.map(p=>`<button data-revisit="${p.key}"><span>#${num(p.key.slice(1))} · ${runLine(p)}<small>${esc(new Date(p.opened).toLocaleString())}</small></span>
          ${p.prints.map(c=>portrait(c.id)).join('')}</button>`).join('')}</div>`,'history')
    $$('[data-copy]',modal).forEach(b=>b.onclick=()=>Collection.inspect(b.dataset.copy))
    $$('[data-revisit]',modal).forEach(b=>b.onclick=()=>{dismiss();lift(b.dataset.revisit)})
  }
  function speed() {return state().reduced || state().mode==='instant'?0:state().mode==='quick'?.38:1}
  function lift(id,resume=false) {
    const p=getPack(id)
    if(!p) return desk()
    if(p.upgrading) return marathon(id)
    clear()
    active=id
    busy=false
    face='front'
    nav()
    const zone=tier(p)
    stage.innerHTML=`<section class="opening" data-mode="${state().mode}">
      <div class="openBar"><button id="toPile">${icon('back')} Desk</button>
        <div><div class="kicker">${state().lab?'Sandbox · '+(p.run?.controlled?'Controlled':'Natural'):p.source} / Pack ${num(id.slice(1))}</div>
          <strong>${runLine(p)}</strong></div>
        ${motion()}</div>
      <div id="unpack"></div>
      <div id="openActions" class="row"></div>
      <div class="hint" id="tips"></div>
    </section>`
    $('#toPile').onclick=desk
    $('#pace').onchange=e=>{
      save(s=>s.mode=e.target.value)
      $('.opening').dataset.mode=state().mode
      if(!busy && state().mode==='instant' && !p.filed) skip()
    }
    if(p.opened) return deal(false)
    if(state().mode==='instant'&&!resume) return skip()
    if(!resume) Sfx('lift')
    $('#unpack').innerHTML=`<div class="lifted ${p.prints.some(best)?'bright':''}">${wrapper(zone,id)}
      <span class="tearTab">TEAR HERE &nbsp; ››</span></div>`
    $('#openActions').innerHTML=`<button id="flipBag">Inspect back</button><button id="tear" class="gold">Tear seal</button><button id="skip">Skip</button>`
    $('#tips').textContent='Drag across the seal or click the wrapper · Space to tear · S to skip'
    $('#tear').onclick=tear
    $('#skip').onclick=skip
    const bag=$('.lifted .wrapper')
    $('#flipBag').onclick=()=>{
      face=face==='front'?'back':'front'
      if(face==='back') {
        bag.insertAdjacentHTML('beforeend',`<span class="backLabel"><b>POCKET ARCADE</b><strong>${designs[zone][0]}</strong>
        <span>${zone?floors[zone]:p.source+' · Series 01'}</span><small>5 CARDS · 63 × 88 mm</small><span class="barcode"></span>PA / ${num(id.slice(1))}</span>`)
      } else $('.backLabel')?.remove()
      $('#flipBag').textContent=face==='front'?'Inspect back':'Show front'
      bag.animate([{scale:'1 1'},{scale:'0 1'},{scale:'1 1'}],{duration:280*speed()})
    }
    let start=null
    bag.onpointerdown=e=>{
      if(e.button!==0) return
      bag.setPointerCapture(e.pointerId)
      start=[e.clientX,e.clientY]
    }
    bag.onpointermove=e=>{
      const r=bag.getBoundingClientRect(), x=(e.clientX-r.left)/r.width,y=(e.clientY-r.top)/r.height
      bag.style.setProperty('--beam',x*125-12+'%')
      if(start) {
        const t=Math.min(1,Math.hypot(e.clientX-start[0],e.clientY-start[1])/(r.width*.62))
        bag.style.setProperty('--tear',t*100+'%')
        if(t===1){start=null;tear()}
      } else if(speed()) bag.style.transform=`perspective(800px) rotateY(${(x-.5)*24}deg) rotateX(${(.5-y)*20}deg)`
    }
    bag.onpointerup=e=>{
      if(!start) return
      const d=Math.hypot(e.clientX-start[0],e.clientY-start[1])
      start=null
      bag.style.setProperty('--tear','0%')
      if(d<9||d>bag.clientWidth*.3) tear()
    }
    bag.onpointercancel=()=>{start=null;bag.style.setProperty('--tear','0%')}
    bag.onpointerleave=()=>{bag.style.transform='';bag.style.removeProperty('--beam')}
    bag.onclick=e=>{if(e.detail===0) tear()}
  }
  function tear() {
    if(busy||!active||getPack(active).opened) return
    Profile.open(active)
    Sfx('tear')
    busy=true
    const sheet=$('.lifted')
    sheet.classList.add('torn')
    $('#tips').textContent='Five cards inside…'
    setTimeout(()=>{if(sheet.isConnected) deal(true)},440*speed())
  }
  function skip() {
    if(!active || getPack(active)?.revealed.length===5) return
    if(!getPack(active).opened) Profile.open(active)
    Profile.reveal(active)
    deal(false)
    Sfx('flip')
  }
  function deal(fresh) {
    busy=false
    const p=getPack(active)
    release($('#unpack'))
    $('#unpack').innerHTML=`<div class="spread ${fresh?'deal':''}">${p.prints.map((_,i)=>
      `<div class="slot" style="--slot:${i}"><button aria-label="Reveal card ${i+1}" class="pull" data-index="${i}"><span class="print"></span></button><div class="tag">${i+1}</div></div>`).join('')}</div>`
    $$('.pull').forEach((b,i)=>{
      if(p.revealed.includes(i)) showCard(i,false)
      else {
        const v=print($('.print',b),null,false,true)
        b.onpointermove=e=>tilt(v,b,e)
        b.onpointerleave=()=>v.setTilt(0,0)
        b.onclick=()=>reveal(i)
      }
    })
    updateActions()
  }
  function tilt(view,b,e) {
    const r=b.getBoundingClientRect()
    view.setTilt(2*(e.clientX-r.left)/r.width-1,2*(e.clientY-r.top)/r.height-1)
  }
  function showCard(i,animate) {
    const b=$$('.pull')[i], c=Profile.resolve(active+'-'+i), slot=b.parentElement
    const rare=best(c)
    const v=print($('.print',b),c)
    v.setTilt(.23,-.27)
    b.setAttribute('aria-label','Inspect '+Catalog[c.id].name)
    b.classList.add('up',c.finish)
    if(rare) {
      slot.classList.add('pullStar')
      slot.style.setProperty('--tier', BuddyCardsV1.tiers[Catalog[c.id].rarity])
    }
    b.onclick=()=>Collection.inspect(c.uid)
    b.onpointermove=e=>tilt(v,b,e)
    b.onpointerleave=()=>v.setTilt(.23,-.27)
    $('.tag',slot).innerHTML=`<b>${c.isNew?'NEW':'COPY'}</b><span>${label(c)}</span>`
    if(!animate) return
    Sfx(rare?'shine':'flip')
    if(!speed()) return
    slot.classList.add('flip')
    if(rare || c.finish==='holographic') {
      const fx=document.createElement('span')
      fx.className='sparks'
      fx.innerHTML=Array.from({length:rare?15:7},(_,n)=>`<i style="--angle:${n*137}deg;--reach:${6+n%3}em">✦</i>`).join('')
      slot.append(fx)
      setTimeout(()=>fx.remove(),1150)
    }
    setTimeout(()=>slot.classList.remove('flip'),900*speed())
  }
  function reveal(i) {
    if(busy||!active) return
    const p=getPack(active)
    if(!p.opened) return
    if(p.revealed.includes(i)) return Collection.inspect(active+'-'+i)
    Profile.reveal(active,i)
    showCard(i,true)
    updateActions()
  }
  function updateActions() {
    const p=getPack(active), done=p.revealed.length===5
    if(!done) {
      $('#openActions').innerHTML=`<button class="gold" id="nextCard">Reveal next · ${p.revealed.length}/5</button><button id="skip">Reveal all</button>`
      $('#nextCard').onclick=next
      $('#skip').onclick=skip
      $('#tips').textContent='Choose any card · 1–5 to flip or inspect · Space for next · S for all'
      return
    }
    const news=state().cards.filter(c=>c.pack===active&&c.isNew).length
    $('#openActions').innerHTML=`<div class="pullSummary"><b>${news} new · ${5-news} duplicate${news===4?'':'s'}</b>${p.prints.some(best)?' ★':''}</div>
      <button id="fileCards">${p.filed?'My Binder':'File in binder'}</button>
      ${state().lab?'<button id="another" class="gold">Open another pack</button>':''}
      <button id="recent">History</button><button id="best">Best pulls</button>`
    $('#tips').textContent=`Inspect any card · ${state().lab?'N / Space for another · ':''}${state().packs.filter(p=>p.opened).length} opened · ${state().cards.length-new Set(state().cards.map(c=>c.id)).size} duplicates · ${new Set(state().cards.map(c=>c.id)).size}/100 collected`
    $('#fileCards').onclick=()=>{file();go('binder')}
    $('#recent').onclick=()=>history(false)
    $('#best').onclick=()=>history(true)
    if($('#another')) $('#another').onclick=openAnother
    file()
  }
  function file() {
    const p=getPack(active)
    if(!p||p.filed||p.revealed.length!==5) return
    save(s=>s.packs.find(q=>q.key===active).filed=true)
    nav()
  }
  function openAnother() {
    if(state().lab&&!busy) lift(create())
  }
  function next() {
    if(!active) return
    const p=getPack(active)
    if(!p.opened) return tear()
    if(p.revealed.length===5) return openAnother()
    reveal([0,1,2,3,4].find(i=>!p.revealed.includes(i)))
  }
  function key(e) {
    const k=e.key.toLowerCase()
    if(k===' ' && active) {e.preventDefault();next()}
    else if(k==='n'&&state().lab) openAnother()
    else if(k==='s'&&active) skip()
    else if(k==='escape'&&active) desk()
    else if(/^[1-5]$/.test(k)&&active) reveal(Number(k)-1)
  }
  function runs() {
    clear()
    const s=state(), discovered=new Set(s.runs.flatMap(r=>r.picks.map(p=>p.id)))
    stage.innerHTML=`<div class="wrap memories">
      <div class="kicker">${s.lab?'Sandbox':'Local archive'} · Read-only imports</div><h2>Run Memories</h2>
      <p>Import a Prototype JSON export. A seven-Zone Challenge win with 21 cleared Acts earns one booster from confirmed recruits.</p>
      <p>Losses and replacements still count as discoveries here. This local list only reflects imported picks. The game’s Compendium stays separate.</p>
      <div class="row"><button class="gold" id="runFile">Import run JSON</button><button id="paste">Paste JSON</button><button id="allPacks">Pack history</button>
        <button data-go="packs">Booster Packs</button></div>
      <h3>${discovered.size} recruits discovered · ${s.runs.length} runs</h3>
      ${s.runs.length?'':'<p>Reports without draft history cannot confirm recruits. Choose a V6 export with buddy_drafts.</p>'}
      ${s.runs.slice().reverse().map(r=>{
        const pack=s.packs.find(p=>p.source==='Challenge'&&p.run.key===r.key)
        return `<article class="panel"><div class="kicker">${esc(r.mode)} · ${esc(r.ended?.replace('T',' '))}</div>
          <h3>${esc(r.runner)} / ${esc(r.team||'—')} · ${Number(r.acts)} Acts · ${esc(r.score??'—')} points</h3>
          <p>${esc(r.reason||'Full Challenge complete.')} Seed ${esc(r.seed)}.</p>
          ${pack?`<button data-claimed="${pack.key}">${pack.opened?'Review':'Open'} pack #${num(pack.key.slice(1))}</button>`:''}
          <div class="row recruits">${r.picks.map(p=>`<span>${portrait(p.id)}${esc(Catalog[p.id].name)}${p.removed?' · replaced':''}</span>`).join('')}</div></article>`
      }).join('')}</div>`
    $('#runFile').onclick=()=>readFile(importRuns)
    $('#allPacks').onclick=()=>history(false)
    $('#paste').onclick=()=>{
      dialog('<h2>Paste run data</h2><textarea id="json" rows="8" aria-label="Run JSON"></textarea><button class="gold" id="parseRun">Import</button><p id="error"></p>')
      $('#parseRun').onclick=()=>{
        try {importRuns(JSON.parse($('#json').value));dismiss()}
        catch(e){$('#error').textContent=e.message}
      }
    }
    $$('[data-claimed]').forEach(b=>b.onclick=()=>go('packs',b.dataset.claimed))
  }
  function importRuns(json) {
    const list=Rewards.parse(json)
    let added=0, packs=0
    save(s=>{
      for(const r of list) {
        if(s.runs.some(x=>x.key===r.key)) continue
        s.runs.push(r)
        added++
        if(r.eligible) {
          Profile.enqueue(s,'Challenge',Rewards.pack({run:r}),r)
          packs++
        }
      }
    })
    go('runs')
    toast(`${added} new runs · ${packs} packs · ${list.length-added} already imported`)
  }
  function show(where,detail) {
    active='';busy=false;deskPage=0
    if(where==='runs') runs()
    else if(detail==='open') openAnother()
    else if(detail) lift(detail,true)
    else desk()
  }
  return {wrapper,show,key,importRuns,current:()=>active}
})()
