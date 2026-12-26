'use strict'
window.Lab = (() => {
  const $ = id => document.getElementById(id)
  const icons = {
    star:'M12 2.5 15 9l7 .8-5.2 4.9 1.4 7-6.2-3.5-6.2 3.5 1.4-7L2 9.8 9 9Z',
    download:'M12 2v13m-5-5 5 5 5-5M4 15v5h16v-5',
    focus:'M3 9V3h6m6 0h6v6m0 6v6h-6m-6 0H3v-6m13-3a4 4 0 1 1-8 0 4 4 0 1 1 8 0',
    compare:'M3 4h18v16H3zM12 4v16M3 12h18',
    expand:'M9 3H3v6m12-6h6v6M3 15v6h6m6 0h6v-6',
    shrink:'M3 9h6V3m6 0v6h6M3 15h6v6m6 0v-6h6',
    grid:'M6 4h12l4 16H2ZM10 4 8 20m6-16 2 16M5 8h14M4 13h16',
    down:'m6 9 6 6 6-6',play:'M6 4v16l13-8Z',pause:'M6 4h4v16H6zm8 0h4v16h-4z',
    prev:'M5 5v14M19 5 9 12l10 7Z',next:'M19 5v14M5 5l10 7-10 7Z',
    replay:'M4 11a8 8 0 1 1 3 8M3 5v6h6',
    reset:'M4 11a8 8 0 1 1 3 8M3 5v6h6',
    loop:'M3 10V8a2 2 0 0 1 2-2h15l-3-3m0 6 3-3m1 8v2a2 2 0 0 1-2 2H4l3-3m0 6-3-3',
    bolt:'m14 2-10 12h7l-1 8 10-13h-7z',rapid:'m3 6 6 6-6 6m6-12 6 6-6 6m6-12 6 6-6 6',
    tune:'M3 7h3m5 0h10M3 17h10m5 0h3M11 7a2.5 2.5 0 1 0-5 0 2.5 2.5 0 1 0 5 0M18 17a2.5 2.5 0 1 0-5 0 2.5 2.5 0 1 0 5 0',
    layers:'m2 8 10-5 10 5-10 5Zm0 4 10 5 10-5M2 16l10 5 10-5',
    motion:'M2 9h5m-6 4h5m-3 4h5m13-5a6.5 6.5 0 1 0-13 0 6.5 6.5 0 1 0 13 0',
    art:'m12 2 1.7 6.7L21 5l-4 7 5 4-7-.4L12 22l-2.7-6.5-7 .5L7 12 3 5l7.2 3.6Z',
    trail:'m3 18 11-11M8 20l5-5M2 12l5-5m14 0a4 4 0 1 0-8 0 4 4 0 1 0 8 0',
    sparks:'m9 6 2 6 6 2-6 2-2 6-2-6-6-2 6-2zm9-4v7m-3.5-3.5h7M19 18v4m-2-2h4',
    light:'M16 12a4 4 0 1 0-8 0 4 4 0 1 0 8 0M12 2v2m0 16v2M2 12h2m16 0h2M5 5l1.5 1.5m11 11L19 19M5 19l1.5-1.5m11-11L19 5',
    arrow:'m4 12 16 0-6-6m6 6-6 6',close:'M5 5l14 14m0-14L5 19',
    keyboard:'M2 5h20v14H2ZM6 9h.1m3.9 0h.1m3.9 0h.1m3.9 0h.1M6 12h.1m3.9 0h.1m3.9 0h.1m3.9 0h.1M9 15h6'
  }
  const svg = name => '<svg aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="'+icons[name]+'"/></svg>'
  const icon = name => '<i data-icon="'+name+'">'+svg(name)+'</i>'
  document.querySelectorAll('i[data-icon]').forEach(i=>i.innerHTML=svg(i.dataset.icon))
  const events = {flipper:'Flipper',bumper:'Bumper',spring:'Spring',ring:'Ring',combo:'Combo'}
  const letters = 'ABCD', levels = ['Classic','Arcade','Overdrive']
  const names = {motion:'Squash & rebound',art:'Impact shapes',trail:'Trails & echoes',sparks:'Sparks & stars',light:'Light pulse'}
  const defaults = event => ({event,variant:0,combo:event==='combo'?4:1,level:1,angle:Stage.defaults[event],strength:85,build:false,layers:{...Stage.all}})
  let options=defaults('bumper'), compare=false, game=false, rapid=false, loop=false
  let playing=false, frame=21, elapsed=0, previous=null, callback=0, timer
  const getDeck = () => Effects.deck[options.event]
  const poster = () => getDeck()[options.variant][4]
  const active = (btn,value) => btn.setAttribute('aria-pressed',String(value))
  function button(parent,html,action,cls='') {
    const b=document.createElement('button')
    b.innerHTML=html; b.onclick=action; b.className=cls; parent.append(b)
    return b
  }
  function notify(message) {
    $('toast').textContent=message
    clearTimeout(timer)
    timer=setTimeout(()=>$('toast').textContent='',2400)
  }

  // Cache a background per visible viewport size. A paused or hidden lab has no render loop.
  const surfaces = {}
  for(const name of ['turf','tile']) {
    const image=new Image()
    image.onload=()=>{ if($('floor').value===name) rebuild() }
    image.src=name+'.png'
    surfaces[name]=image
  }
  function studio(g,w,h,thumb) {
    const r=Math.min(w,h)
    const field=g.createRadialGradient(w*.49,h*.51,0,w*.5,h*.52,Math.max(w*.6,h*.82))
    field.addColorStop(0,thumb?'#24437e':'#18478a')
    field.addColorStop(.42,'#12295c'); field.addColorStop(1,'#080e25')
    g.fillStyle=field; g.fillRect(0,0,w,h)
    const line=(x,y,u,v,color,width=1)=>{
      g.lineWidth=width; g.strokeStyle=color
      g.beginPath(); g.moveTo(x,y); g.lineTo(u,v); g.stroke()
    }
    const grid=Math.max(thumb?17:29,r*.095)
    for(let i=-Math.ceil(w/grid);i<=Math.ceil(w/grid);i++) {
      line(w/2+i*grid*.63,0,w/2+i*grid*1.38,h,'#76adff23')
    }
    for(let y=h*.53;y<h*1.01;y+=grid*.66*(.49+y/h)) line(0,y,w,y,'#76adff27')
    for(let y=h*.53-grid*.66;y>0;y-=grid*.66*(.49+y/h)) line(0,y,w,y,'#76adff27')
    g.save()
    g.translate(w/2,h*.54); g.scale(1,.63)
    const ring=(radius,color,width,segments=[])=>{
      g.beginPath();g.arc(0,0,radius,0,Math.PI*2);g.strokeStyle=color;g.lineWidth=width;g.setLineDash(segments);g.stroke()
    }
    ring(r*.55,'#8eceff39',1.2)
    ring(r*.565,'#75cbff52',r*.017,[1,r*.029])
    ring(r*.79,'#549cff32',1.2)
    ring(r*.8,'#549cff20',r*.013,[r*.145,r*.09])
    g.restore()
    if(!thumb) {
      // Sparse registration crosses and a vignette leave the travel corridor clear.
      for(const x of [w*.11,w*.89]) for(const y of [h*.27,h*.75]) {
        line(x-4,y,x+4,y,'#a8cdff6b',1.5);line(x,y-4,x,y+4,'#a8cdff6b',1.5)
      }
      const shade=g.createLinearGradient(0,0,0,h)
      shade.addColorStop(0,'#03081b80');shade.addColorStop(.26,'#00000000')
      shade.addColorStop(.69,'#00000000');shade.addColorStop(1,'#060a21c0')
      g.fillStyle=shade;g.fillRect(0,0,w,h)
    }
  }
  function background(w,h,dpr,thumb) {
    const canvas=document.createElement('canvas')
    canvas.width=Math.round(w*dpr); canvas.height=Math.round(h*dpr)
    const g=canvas.getContext('2d')
    g.scale(dpr,dpr)
    const key=$('floor').value, photo=surfaces[key]
    if(thumb || !photo?.naturalWidth) studio(g,w,h,thumb)
    else {
      const span=(key==='tile'?400:480)*Stage.scale(w,h,{...options,game})
      const elevation=.766
      g.save();g.translate(w*.5,h*.5);g.scale(span/512,elevation*span/512)
      g.translate(-279,-199)
      g.fillStyle=g.createPattern(photo,'repeat')
      g.fillRect(279-w*256/span,199-h*256/span/elevation,w*512/span,h*512/span/elevation)
      g.restore()
    }
    return canvas
  }
  function stage(g,w,h,o,f,dpr,thumb=false) {
    g.save()
    const scale=Stage.scale(w,h,o)*(thumb?1.02:1)
    g.translate(w*dpr/2,h*dpr*.5)
    g.scale(scale*dpr,scale*dpr)
    Stage.paint(g,o,f)
    g.restore()
  }

  let panes=[]
  function rebuild() {
    const holder=$('panes')
    holder.classList.toggle('compare',compare)
    holder.replaceChildren()
    const views=compare?[0,1,2,3]:[options.variant]
    const dpr=Math.min(window.devicePixelRatio || 1,1.65,
      Math.sqrt(1700000/(holder.clientWidth*holder.clientHeight)))
    const cache=new Map()
    panes=views.map(v=>{
      const pane=document.createElement('div')
      pane.className='pane';holder.append(pane)
      const canvas=document.createElement('canvas')
      pane.append(canvas)
      canvas.setAttribute('aria-label',getDeck()[v][0]+' staged preview. Click to trigger.')
      canvas.onclick=()=>trigger(false)
      if(compare) button(pane,'<b>'+letters[v]+'</b>'+getDeck()[v][0],()=>{compare=false;select(v)},'tag')
      return {canvas,v}
    })
    for(const entry of panes) {
      const {canvas}=entry
      const w=canvas.clientWidth,h=canvas.clientHeight,key=w+'x'+h
      if(!cache.has(key)) cache.set(key,background(w,h,dpr,false))
      const bg=cache.get(key)
      canvas.width=bg.width; canvas.height=bg.height
      Object.assign(entry,{w,h,bg,g:canvas.getContext('2d',{alpha:false}),dpr})
    }
    $('scale').textContent=game?(Stage.retro(panes[0].w,panes[0].h)?'Retro · 692×480':'1440×1000'):''
    sync()
    show(frame)
  }
  function show(n) {
    frame=Math.min(Stage.limits(rapid),Math.max(0,Math.round(n)))
    for(const {g,w,h,dpr,bg,v} of panes) {
      g.drawImage(bg,0,0)
      stage(g,w,h,{...options,variant:v,rapid,game},frame,dpr)
    }
    $('scrub').value=frame; fill($('scrub'))
    $('frame').textContent='F '+String(frame).padStart(2,'0')
    const age=Stage.age(frame,rapid)
    const tier=Stage.comboAt({...options,rapid},Stage.count(frame,rapid))
    if($('combo').dataset.tier!==String(tier)) {
      $('combo').dataset.tier=tier
      Array.from($('combo').children).forEach((el,i)=>active(el,i+1===tier))
    }
    const phase=age<0?'Wind-up':age<9?'Impact':'Recovery'
    $('phase').textContent=rapid?(Stage.count(frame,rapid)+1)+'/5 '+phase:phase
    $('phase').style.color=age<0?'#64e3ff':age<9?'#ffcf49':'#bcb3ff'
  }
  function setPlaying(value) {
    playing=value
    const action=value?'Pause':'Play'
    $('play').setAttribute('aria-label',action)
    $('play').innerHTML=icon(value?'pause':'play')
    cancelAnimationFrame(callback)
    if(playing) {
      previous=null
      elapsed=frame
      callback=requestAnimationFrame(tick)
    }
  }
  function tick(now) {
    // A cold browser or a busy GPU must not skip the entire impact pose after a stall.
    const delta=previous===null ? 0 : Math.min(50,Math.max(0,now-previous))
    previous=now
    elapsed+=delta*.06*Number($('speed').value)
    const total=Stage.limits(rapid)+1
    if(elapsed>=total) {
      if(!loop) {show(total-1);setPlaying(false);return}
      elapsed%=total
    }
    const n=Math.floor(elapsed)
    if(n!==frame) show(n)
    callback=requestAnimationFrame(tick)
  }
  function trigger(multi) {
    rapid=multi
    timeline()
    show(0);setPlaying(true)
  }
  function pauseAt(n) {setPlaying(false);show(n)}
  function timeline() {
    const end=Stage.limits(rapid)
    $('scrub').max=end
    $('frames').textContent='/ '+end
    $('marks').replaceChildren()
    $('marks').style.backgroundSize=(7100/end)+'% 100%'
    for(let i=0;i<=(rapid?4:0);i++) {
      const mark=document.createElement('span')
      mark.style.left=(100*(Stage.HIT+i*Stage.GAP)/end)+'%'
      $('marks').append(mark)
    }
  }
  function fill(input) {
    input.style.setProperty('--fill',100*(+input.value-input.min)/(input.max-input.min)+'%')
  }
  const select = v => {
    options.variant=v
    if(!playing && frame===Stage.limits(rapid)) frame=poster()
    rebuild()
  }
  function switchEvent(event) {
    options={...options,event,variant:0,angle:Stage.defaults[event]}
    if(event==='combo') options.combo=4
    setPlaying(false); rapid=false; frame=poster()
    gallery();timeline();rebuild()
  }
  function update() {
    sync()
    if(!playing && frame===Stage.limits(rapid)) frame=poster()
    show(frame)
  }

  // Favorite entries are pinned snapshots. Restoring one also restores its isolated layer choices.
  const key='arcade-juice/v1'
  const id=(event,variant)=>event+'/'+letters[variant]
  let saved={}
  function valid(o) {
    return o && Object.hasOwn(events,o.event) && Number.isInteger(o.variant) && o.variant>=0 && o.variant<4 &&
      typeof o.build==='boolean' && [1,2,3,4].includes(o.combo) && [0,1,2].includes(o.level) &&
      Number.isInteger(o.angle) && o.angle>=0 && o.angle<360 && Number.isInteger(o.strength) &&
      o.strength>=10 && o.strength<=100 && Object.keys(names).every(k=>typeof o.layers?.[k]==='boolean')
  }
  try {
    const entries=JSON.parse(localStorage.getItem(key) || '{}')
    for(const o of Object.values(entries)) if(valid(o)) saved[id(o.event,o.variant)]=o
  } catch { notify('Browser storage unavailable. Export favorites before closing.') }
  function save() {
    try { localStorage.setItem(key,JSON.stringify(saved)) }
    catch {notify('Browser storage unavailable. Export favorites before closing.')}
    sync()
  }
  function pin(v) {
    const k=id(options.event,v)
    if(saved[k]) {delete saved[k];notify('Removed '+getDeck()[v][0])}
    else {
      saved[k]=structuredClone({...options,variant:v,combo:Number($('combo').dataset.tier)})
      notify('Saved '+getDeck()[v][0]+' with current tuning')
    }
    save()
  }
  function decisions() {
    return {schema:'arcade-juice/v1',fps:60,staged:true,favorites:Object.values(saved).map(o=>({
      event:o.event,candidate:letters[o.variant],name:Effects.deck[o.event][o.variant][0],
      intensity:levels[o.level],combo:o.combo,rapidBuild:o.build,directionDeg:o.angle,strengthPercent:o.strength,layers:o.layers
    }))}
  }
  function download() {
    const file = new Blob([JSON.stringify(decisions(),null,2)+'\n'],{type:'application/json'})
    const link=document.createElement('a')
    link.href=URL.createObjectURL(file)
    link.download='arcade-juice.json';link.click()
    setTimeout(()=>URL.revokeObjectURL(link.href),3000)
  }
  function dialog(title) {
    setPlaying(false); $('title').textContent=title
    const content=$('contents')
    content.replaceChildren()
    if(!$('modal').open) $('modal').showModal()
    return content
  }
  function book() {
    const content=dialog('Favorites')
    const list=Object.entries(saved)
    const detail=document.createElement('p')
    detail.textContent=list.length?'Select a take to restore its tuning and layers.':'Star any candidate to save it with the current tuning and layers.'
    content.append(detail)
    for(const [k,o] of list) {
      const entry=document.createElement('div')
      entry.className='entry'
      const name=Effects.deck[o.event][o.variant][0]
      const text=events[o.event]+' · '+letters[o.variant]+' / '+name+
        '<small>'+levels[o.level]+' · ×'+o.combo+' · '+o.angle+'° · '+o.strength+'%'+(o.build?' · Build on rapid':'')+'</small>'
      button(entry,text,()=>{
        options=structuredClone(o);compare=false;rapid=false;frame=poster()
        gallery();timeline();rebuild();$('modal').close()
      },'load')
      const remove=button(entry,icon('close'),()=>{delete saved[k];save();book()})
      remove.setAttribute('aria-label','Remove '+name)
      content.append(entry)
    }
    if(list.length) button(content,icon('download')+' Export JSON',download,'primary')
  }

  function gallery() {
    const row=$('candidates')
    row.replaceChildren()
    const o=defaults(options.event)
    const w=432,h=137,dpr=1.35
    const bg=background(w,h,dpr,true)
    getDeck().forEach(([name,,,tint,f],v)=>{
      const card=document.createElement('div')
      card.className='card'
      row.append(card)
      const pick=button(card,'<canvas></canvas><span class="choice"><span class="id">'+letters[v]+'</span>'+name+'</span>',()=>select(v),'pick')
      const canvas=pick.querySelector('canvas'),g=canvas.getContext('2d')
      canvas.width=bg.width;canvas.height=bg.height
      g.drawImage(bg,0,0)
      g.fillStyle=tint+'10';g.fillRect(0,0,canvas.width,canvas.height)
      stage(g,w,h,{...o,variant:v},f,dpr,true)
      const favorite=button(card,icon('star'),()=>pin(v),'favorite')
      favorite.setAttribute('aria-label','Favorite '+name)
      favorite.title='Save '+name+' with current tuning'
    })
  }
  function sync() {
    const o=options
    $('current').textContent=getDeck()[o.variant][0]
    $('letter').textContent=letters[o.variant]
    for(const [event,btn] of Object.entries(eventButtons)) active(btn,o.event===event)
    active($('game'),game);active($('compare'),compare);active($('loop'),loop)
    $('build').checked=o.build
    Array.from($('level').children).forEach((el,i)=>active(el,i===o.level))
    for(const key of ['angle','strength']) {$(key).value=o[key];fill($(key))}
    $('heading').innerHTML=icon('arrow')+o.angle+'°'
    $('heading').firstElementChild.style.transform='rotate('+(-o.angle)+'deg)'
    $('power').textContent=o.strength+'%'
    for(const [k,b] of Object.entries(layerButtons)) b.setAttribute('aria-checked',o.layers[k])
    $('all').textContent=Object.values(o.layers).every(Boolean)?'Hide all':'Show all'
    const count=Object.keys(saved).length
    $('saved').textContent=count
    $('book').classList.toggle('has',count>0)
    Array.from($('candidates').children).forEach((el,i)=>{
      el.classList.toggle('active',i===o.variant)
      active(el.firstElementChild,i===o.variant)
      active(el.lastElementChild,!!saved[id(o.event,i)])
    })
  }

  const eventButtons={}, layerButtons={}
  for(const [event,label] of Object.entries(events)) {
    const btn=eventButtons[event]=button($('events'),'<canvas width="96" height="84"></canvas>'+label,()=>switchEvent(event))
    const g=btn.firstElementChild.getContext('2d')
    g.translate(48,42)
    if(event==='combo') {
      g.rotate(-.16);g.font='italic 49px "Segoe UI Black", sans-serif'
      g.lineWidth=7;g.strokeStyle='#c13b34';g.strokeText('×4',-39,17)
      g.fillStyle='#ffdc45';g.fillText('×4',-39,14)
    } else {
      const z={flipper:1.55,bumper:1.65,spring:1.78,ring:8}[event]
      g.scale(z,z)
      if(event==='flipper') g.translate(-21,10)
      Hardware.draw(g,event,{angle:event==='flipper'?-.46:0,spin:.3})
    }
  }
  for(const [k,label] of Object.entries(names)) {
    const toggle=button($('switches'),icon(k)+label,()=>{options.layers[k]=!options.layers[k];update()},'switch')
    toggle.setAttribute('role','switch')
    layerButtons[k]=toggle
  }
  levels.forEach((name,i)=>button($('level'),name,()=>{options.level=i;update()}))
  $('build').onchange=()=>{options.build=$('build').checked;update()}
  for(let n=1;n<=4;n++) button($('combo'),'×'+n,()=>{
    if(rapid) options.build=false
    options.combo=n;update()
  })
  for(const key of ['angle','strength']) $(key).oninput=()=>{options[key]=+$(key).value;update()}
  $('all').onclick=()=>{
    const on=!Object.values(options.layers).every(Boolean)
    for(const k of Object.keys(names)) options.layers[k]=on
    update()
  }
  $('reset').onclick=()=>{options={...defaults(options.event),variant:options.variant};update()}
  $('scrub').oninput=()=>pauseAt(+$('scrub').value)
  $('play').onclick=()=>{
    if(!playing && frame===Stage.limits(rapid)) show(0)
    setPlaying(!playing)
  }
  $('prev').onclick=()=>pauseAt(frame-1)
  $('next').onclick=()=>pauseAt(frame+1)
  $('replay').onclick=()=>trigger(rapid)
  $('loop').onclick=()=>{loop=!loop;active($('loop'),loop)}
  $('speed').onchange=()=>{if(playing)setPlaying(true);$('speed').blur()}
  $('trigger').onclick=()=>trigger(false)
  $('rapid').onclick=()=>trigger(true)
  $('compare').onclick=()=>{compare=!compare;rebuild()}
  $('floor').onchange=rebuild
  $('game').onclick=()=>{
    game=!game;rebuild()

  }
  $('full').onclick=()=>{
    const expanded=$('player').classList.toggle('expanded')
    $('full').innerHTML=icon(expanded?'shrink':'expand')
    $('full').title=expanded?'Collapse preview (Esc)':'Expand preview'
    $('full').setAttribute('aria-label',$('full').title)
    rebuild()
  }
  $('book').onclick=book
  $('export').onclick=()=>Object.keys(saved).length?download():book()
  $('close').onclick=()=>$('modal').close()
  $('help').onclick=()=>{
    dialog('Lab shortcuts').innerHTML='<dl>'+
      [['T','Trigger one impact'],['F','Fire five hits, 200 ms apart'],['R','Replay the last sequence'],['Space','Play or pause'],
        ['← →','Step one frame'],['A – D','Switch candidate'],['Esc','Collapse the expanded preview']]
        .map(([k,v])=>'<dt><kbd>'+k+'</kbd></dt><dd>'+v+'</dd>').join('')+
      '</dl><p>Click a stage to trigger. In Compare, click a name to isolate that take. The four thumbnails show default Arcade poses. Build on rapid steps through ×1, ×2, ×3, ×4 and a final ×4 hit.</p>'+
      '<p>All shots are staged. Game scale crops the Dramatic view at 1.3× zoom. Small panes use the 692 × 480 internal Retro frame. The Ball, lighting and timing are illustrative. Direction runs counterclockwise from right.</p>'
  }
  window.addEventListener('keydown',e=>{
    if(e.ctrlKey || e.metaKey || e.altKey || $('modal').open) return
    const k=e.key.toLowerCase()
    if(k==='escape' && $('player').classList.contains('expanded')) {$('full').click();return}
    if(e.target.matches('select,input') && k.startsWith('arrow')) return
    const action={' ':'play',r:'replay',t:'trigger',f:'rapid',arrowleft:'prev',arrowright:'next'}[k]
    if(action) {e.preventDefault();if(!e.repeat || k.startsWith('arrow')) $(action).click()}
    else if(k.length===1 && letters.includes(k.toUpperCase())) select(letters.indexOf(k.toUpperCase()))
  })
  document.addEventListener('visibilitychange',()=>{if(document.hidden)setPlaying(false)})
  gallery();timeline();setPlaying(false)
  new ResizeObserver(rebuild).observe($('view'))
  return {
    get frame(){return frame},
    review(event,speed) {
      compare=true;game=false;loop=false
      options=defaults(event);$('floor').value='studio'
      $('speed').value=speed
      switchEvent(event);trigger(false)
    }
  }
})()
