const book = $('#book'), desk = $('#desk'), stage = $('#stage'), studio = $('#studio')
const panel = $('#panel'), viewer = $('#viewer')
let opened=false, spread=false, focusId='', editTab='Cover', selected=-1
let turn=null, toastTimer, deskKey, insertion=null
const editing=()=> !studio.hidden
const totalPages=()=> Math.max(1,Math.ceil(ordered().length/9))
const firstPage=()=> spread ? state.page-(state.page-1)%2 : state.page
const visibleCount=()=> spread?2:1
const slice=p=>ordered().slice((p-1)*9,p*9)
function toast(message) {
  clearTimeout(toastTimer)
  $('#toast').textContent=message
  toastTimer=setTimeout(()=>$('#toast').textContent='',2900)
}
function button(action,symbol,label='',title=label,css='') {
  return `<button class="btn ${label?'':'round'} ${css}" data-do="${action}" title="${esc(title)}" aria-label="${esc(title)}">${symbol?icon(symbol):''}${label?'<span>'+label+'</span>':''}</button>`
}
function cover() {
  const look = state.look
  return `<div class="stack"></div><div class="lid" role="button" aria-label="Open binder" tabindex="0" data-do="open">
    ${BinderCovers.render(look.design,'front')}<div class="trim ${look.border.split(' ')[0].toLowerCase()}"></div>
    <div class="label" style="font-size:${Math.min(2.15,78/Math.max(1,look.label.length))}cqw">${esc(look.label)}</div>
    ${look.stickers.map((d,i)=>`<div class="vinyl ${i===selected?'chosen':''}" data-decal="${i}" style="width:${d.w}%;left:${d.x}%;top:${d.y}%;--turn:${d.r}deg">${sticker(d.name)}</div>`).join('')}
    ${complete()||look.badge?`<div class="seal"><b>${complete()?count():'★'}</b>${complete()?'COMPLETE':'CLUB ’01'}</div>`:''}
    ${look.strap?'<div class="elastic"></div>':''}</div>`
}
function tabs() {
  const total=totalPages(), current=ordered().findIndex(c=>c.id===state.collection.latest)
  const sections=Array.from({length:Math.min(4,total)},(_,i)=>Math.floor(total*i/Math.min(4,total))+1)
  return `<div class="tabs">${sections.map((n,i)=>{
    const end=(sections[i+1]||total+1)-1
    const fresh=current>=9*(n-1)&&current<9*end
    return `<button style="--tab:${['color-mix(in srgb,var(--divider) 85%,white)','#ffda4a','#32e2bc','#62caff'][i]}" class="${fresh?'fresh':''}" data-page="${n}" title="Pages ${n}–${end}" aria-label="Jump to page ${n}"><span>${pad(n)}${n<end?'–'+pad(end):''}</span></button>`
  }).join('')}</div>`
}
function pocket(c,slot,p) {
  if (!c) {
    const souvenir=state.collection.size===151 && state.order!=='Favorites' && p===17 && slot>=7
    return `<div class="pocket">${souvenir?`<div class="tribute">${sticker(slot===7?'Finish flag':'Gold ring')}${slot===7?'FIRST TRADE':'CLASS OF ’01'}</div>`:''}<i class="film"></i><i class="lip"></i></div>`
  }
  const found=known(c), id=c.id
  const label=found ? c.name : state.mystery==='Hidden'?'Undiscovered':('Undiscovered '+pad(c.number,3))
  const artwork=found?`<div class="card-size" style="--slip:${((c.number*7%11)-5)*.084}deg">${cardPrint(cardData(c))}</div>
    ${id===state.collection.latest?'<b class="tag">NEW</b>':''}
    ${state.favorites.includes(id)?'<b class="tag starred">★</b>':''}`:
    `${state.mystery==='Silhouette'?'<div class="portrait silhouette">'+portrait(c)+'</div>':''}
    <span class="empty">${state.mystery==='Hidden'?'':pad(c.number,3)}</span>`
  return `<button class="pocket ${id===focusId?'aim':''}" data-id="${id}" data-slot="${slot}" aria-label="${esc(label)}" title="${esc(label)}${found?'':isSnapshot()?'':' · File demo card'}">
    ${artwork}<i class="film"></i><i class="lip"></i></button>`
}
function leaf(p,left) {
  const set=slice(p)
  const done=set.length>0&&set.every(known)
  const depth=clamp((left?p-1:totalPages()-p)/totalPages(),0,1)
  const slots=set.length || (p===1 && state.order!=='Favorites') ? `<div class="pockets">${Array.from({length:9},(_,i)=>pocket(set[i],i,p)).join('')}</div>` :
    `<div class="endpaper">${sticker('Spark star')}
      ${p===1?'Star a Buddy to start your favorites page.<button data-do="number">Show all cards</button>':
      '<div class="paper">Saturday afternoon<br>One more look before dinner.</div><button data-page="1">Back to page 01</button>'}</div>`
  const num=p<=totalPages()
  return `<div class="leaf ${left?'left':'right'}" data-leaf="${p}">
    <div class="pile" style="--depth:${.35+depth*(.8+count()/100)}%"></div><div class="sheet">
    <div class="margin"><b>S R &nbsp; • &nbsp; 9 &nbsp; POCKET</b></div>
    ${slots}${num?`<button class="folio" data-single="${p}" title="Inspect page ${p}">PAGE &nbsp;${pad(p)}</button>`:''}
    ${done && state.look.stamp && state.order!=='Favorites'?'<span class="stamp">✓ COMPLETE</span>':''}
    <button class="corner" data-do="${left?'prev':'next'}" aria-label="${left?'Previous':'Next'} page"></button>
    </div></div>`
}
function hardware() {
  return `<div class="hardware">${[14,50,86].map(y=>`<div class="ring" style="top:${y}%"><i class="grommet"></i><i class="grommet"></i></div>`).join('')}</div>`
}
function drawControls() {
  const total=totalPages(), start=firstPage(), end=Math.min(start+visibleCount()-1,total)
  const tools=$('#tools')
  tools.innerHTML=button('director',editing()?'back':'pen',editing()?'Collector':'Art director',editing()?'Collector mode':'Art director mode')+
    button('help','help','','Controls and options')+button('full','full','','Full screen')
  $('footer').innerHTML=`<button class="meter" data-do="overview" title="Collection progress" style="--done:${100*count()/state.collection.size}%">${icon(complete()?'star':'cards')}<div><b>${count()} / ${state.collection.size}</b> <small>${isSnapshot()?'Snapshot':'Demo'}</small><i></i></div></button>
    <div class="center">${opened?
    button('close','cover','','Close binder')+`<div class="group"><button data-do="prev" title="Previous page" aria-label="Previous page">${icon('left')}</button>
      <button class="number" data-do="overview" title="Jump to page">${pad(start)}${end>start?'–'+pad(end):''} <small>/ ${pad(total)}</small> ${icon('down')}</button>
      <button data-do="next" title="Next page" aria-label="Next page">${icon('right')}</button></div>`:
    button('open','book','Open binder','Open binder','gold')}</div>
    <div class="row">${opened?button('layout',spread?'page':'book','',spread?'Single page':'Double page'):''}
    ${button('overview','grid','All pages')}</div>`
  const last = !opened && !editing() && !isSnapshot() && count()===state.collection.size-1
  if (last) {
    const c=roster(state.collection.size).find(c=>!known(c))
    $('#trade').innerHTML=`<button data-file="${c.id}" title="Slide the last card into place"><div class="card-size">${cardPrint(null,'back')}</div><span class="note">The last one!<b>★ File card ★</b></span></button>`
  } else $('#trade').replaceChildren()
}
function draw() {
  finishTurn()
  finishInsertion()
  const look=state.look
  document.body.toggleAttribute('data-still',reduced())
  if (look.desk+look.accessories!==deskKey) {
    deskKey=look.desk+look.accessories
    desk.dataset.desk=look.desk
    desk.innerHTML=BinderDesk.render(look.desk,look.accessories)
  }
  spread=opened && (state.layout==='Spread'||(state.layout==='Auto' && stage.clientWidth>=640 && stage.clientWidth>stage.clientHeight*1.05))
  state.page=clamp(state.page,1,totalPages())
  if(!ordered().some(c=>c.id===focusId)) focusId=''
  book.className=opened?'open'+(spread?' spread':''):''
  book.dataset.design=look.design
  book.style.cssText=`--shell:${look.shell};--divider:${look.divider};--tint:${look.tint};
    --metal:linear-gradient(90deg,${metals[look.rings]});--arc:linear-gradient(${metals[look.rings]});
    --thick:${.65+count()/90}%;--gloss:${{Soft:.66,Glossy:1,Matte:.14}[look.reflection]};
    ${look.backing==='Dark'?'--lining:#192138;--missing:#bedaff88;':''}`
  const p=firstPage()
  book.innerHTML=`<div class="board"></div>`+(opened?leaf(p,spread)+(spread?leaf(p+1,false):'')+hardware():cover())+tabs()
  drawControls()
}
function finishTurn(cancel=false) {
  if (!turn) return
  const last=turn
  turn=null
  last.fx.forEach(a=>a.cancel())
  last.remove.forEach(el=>el.remove())
  last.restore.forEach(el=>el.removeAttribute('style'))
  book.classList.remove('swing')
  if(last.closing&&!cancel) draw()
  if(cancel) {
    state.page=last.page
    opened=last.open
    draw()
  }
  save()
}
function replay(back=false) {
  if (!turn) return
  const active=turn
  for (const a of active.fx) back?a.reverse():a.play()
  active.fx[0].onfinish=()=>{if(turn===active) finishTurn(back)}
}
function navigate(page,open=true,scrub=false) {
  finishTurn()
  const prevOpen=opened, prevPage=state.page, oldStart=firstPage()
  const old=$$('.leaf',book), lid=$('.lid',book)
  const closing=prevOpen && !open && !reduced()
  if(closing) {
    const temp=document.createElement('div')
    temp.innerHTML=cover()
    book.append($('.lid',temp))
  }
  opened=open
  focusId=''
  state.page=clamp(page,1,totalPages())
  const forward=page>oldStart
  if(!closing) draw()
  save()
  if (reduced() || (prevOpen===opened && firstPage()===oldStart)) return
  const time=duration(prevOpen===opened?480:610)
  const fx=[],remove=[],restore=[]
  function motion(el,frames) {
    const a=el.animate(frames,{duration:time,fill:'both',easing:'cubic-bezier(.27,.05,.22,1)'})
    a.pause()
    fx.push(a)
  }
  function overlay(el) {
    book.append(el)
    el.inert=true
    el.style.pointerEvents='none'
    remove.push(el)
  }
  if(opened!==prevOpen) {
    const cap=opened?lid:$('.lid',book)
    overlay(cap)
    cap.style.transformOrigin='left center'
    cap.style.zIndex=6
    cap.style.backfaceVisibility='hidden'
    if (spread) {cap.style.left='49.4%';cap.style.right='.6%'}
    book.classList.add('swing')
    const swing=(el,frames)=>motion(el,opened?frames:frames.reverse())
    swing(cap,[{transform:'perspective(2200px) rotateY(0)'},{transform:'perspective(2200px) rotateY(-180deg)'}])
    swing(book,[{transform:`translateX(${spread?-25:0}%) perspective(2200px) rotateX(5deg) rotateZ(-4deg)`},
      {transform:'translateX(0) perspective(2600px) rotateX(3.2deg) rotateZ(-.75deg)'}])
    if (spread) {
      const left=$('.left',book)
      swing(left,[{transform:'perspective(2200px) rotateY(180deg)'},{transform:'perspective(2200px) rotateY(0deg)'}])
      swing($('.hardware',book),[{opacity:0},{opacity:0},{opacity:1},{opacity:1}])
    }
    const elastic=$('.elastic',cap)
    if(elastic) swing(elastic,[{transform:'none'},{transform:'translateX(235%)',opacity:0,offset:opened ? .23 : .77},{opacity:0}])
  } else {
    const oldMoving=old[forward?old.length-1:0]
    const incoming=$(forward?'.left':'.right',book)
    const opposite=old.find(el=>el!==oldMoving)
    if (opposite) overlay(opposite)
    overlay(oldMoving)
    const side=forward?-1:1
    const faces=spread?[oldMoving,incoming]:[oldMoving]
    faces.forEach((face,i)=>{
      if (i) restore.push(face)
      face.style.transformOrigin=((forward===!i) ?'left':'right')+' center'
      face.style.backfaceVisibility='hidden'
      face.style.zIndex=4
      const fold=document.createElement('i')
      fold.className='fold'
      face.append(fold)
      remove.push(fold)
      const bends=[0,38,86,94,152,181,180]
      motion(face,bends.map((angle,j)=>{
        const lift=[0,.85,1.3,1.3,.74,.19,0][j]
        return {opacity:i?+(angle>90):+(angle<90),transform:`perspective(2450px) rotateY(${side*(angle-180*i)}deg) skewY(${side*lift}deg) scaleY(${1+lift*.012})`,
          borderRadius:`${1+lift*6}% / ${1+lift*2}%`,boxShadow:`0 ${lift*8}px ${lift*22}px #1e123a55`}
      }))
      motion(fold,[{opacity:0,backgroundPosition:'0% 50%'},{opacity:1,backgroundPosition:'50% 50%'},{opacity:0,backgroundPosition:'100% 50%'}])
      // A loaded plastic leaf flexes along its welded column lines.
      const sheet=$('.sheet',face)
      motion(sheet,[{borderRadius:'1.8% / 1.4%'},{borderRadius:'48% / 3.2%'},{borderRadius:'1.8% / 1.4%'}])
      for(const row of [0,1,2]) {
        const cell=$('.pocket',face)[3*row+1]
        if(cell) motion(cell,[{transform:'none'},{transform:'scale(1.035)'},{transform:'none'}])
      }
    })
    if (!spread) motion($('.leaf',book),[{filter:'brightness(.67)'},{filter:'brightness(1)'}])
  }
  turn={fx,remove,restore,closing,page:prevPage,open:prevOpen,time}
  if(!scrub) replay()
}
function step(n,scrub=false) {
  if(!opened) return navigate(n===1?state.page:totalPages(),true,scrub)
  const p=firstPage()+n*visibleCount()
  if(p<1||p>totalPages()) navigate(state.page,false,scrub)
  else navigate(p,true,scrub)
}
function jump(id) {
  if(state.order==='Favorites' && !state.favorites.includes(id)) state.order='Number'
  const pos=ordered().findIndex(c=>c.id===id)
  if (pos<0) return
  navigate(1+Math.floor(pos/9))
  aim(id)
}
function aim(id) {
  focusId=id
  for (const el of $$('.leaf:not([inert]) [data-id]',book)) el.classList.toggle('aim',el.dataset.id===id)
}
function finishInsertion() {
  if (!insertion) return
  insertion.a.cancel()
  insertion.el.remove()
  insertion.slot.classList.remove('out')
  insertion.slot.closest('.sheet')?.classList.remove('receiving')
  insertion=null
}
function discover(id) {
  if(isSnapshot()) return toast('This pocket is empty in the imported snapshot.')
  const c=cards.get(id)
  if(!c||known(c)) return
  const original=$('#trade .card-size')?.getBoundingClientRect()
  const coll=state.collection
  coll.stage='Custom'
  coll.levels[id]=1
  coll.latest=id
  if(state.order!=='Custom' && state.order!=='Rarity') state.order='Number'
  state.finishes[id]??='holographic'
  jump(id)
  const slot=$('.leaf:not([inert]) [data-id="'+id+'"]',book)
  const tierDone=roster(coll.size).filter(other=>other.rarity===c.rarity).every(known)
  const msg=complete()?'★  Every pocket filled!  ·  '+coll.size+' / '+coll.size:tierDone?c.rarity+' set complete!':c.name+'  ·  Filed in '+pad(c.number,3)
  if(reduced()) return toast(msg)
  const holder=$('.card-size',slot)
  slot.classList.add('out')
  slot.closest('.sheet').classList.add('receiving')
  // Animate relative to the final, settled book even while the lid swings open.
  for (const a of turn?.fx||[]) a.currentTime=turn.time
  const r=holder.getBoundingClientRect()
  for (const a of turn?.fx||[]) a.currentTime=0
  const el=holder.cloneNode(true)
  el.classList.add('filing')
  // Only the universal back shows while lifting a face-down trade from the desk.
  if(original) {
    const back=document.createElement('div')
    back.className='card-size trade-back'
    back.innerHTML=cardPrint(null,'back')
    el.append(back)
    back.animate([{opacity:1},{opacity:1,offset:.49},{opacity:0,offset:.51},{opacity:0}],
      {duration:duration(440),fill:'forwards'})
  }
  el.style.cssText=`position:fixed;left:${r.left}px;top:${r.top}px;width:${r.width}px;z-index:10`
  document.body.append(el)
  const dx=original?original.left-r.left:innerWidth/2-r.left-r.width/2
  const dy=original?original.top-r.top:innerHeight/2-r.top-r.height/2
  const area=stage.getBoundingClientRect()
  const cx=area.left+area.width/2-r.left-r.width/2, cy=area.top+area.height/2-r.top-r.height/2
  const raised=`translate(${cx}px,${cy}px) rotate(-5deg) scale(2.2)`
  const a=el.animate([
    {transform:`translate(${dx}px,${dy}px) rotate(9deg) scale(1.05)`,easing:'ease-in'},
    {transform:`translate(${(dx+cx)/2}px,${(dy+cy)/2}px) rotate(2deg) scale(1.55) scaleX(${original ? .01 : 1})`,offset:220/1490,easing:'ease-out'},
    {transform:raised,boxShadow:'8px 15px 20px #0006',offset:.33},
    {transform:raised,boxShadow:'8px 15px 20px #0006',offset:.44,easing:'ease-in-out'},
    {transform:'translateY(-42%) scale(1.04)',offset:.8,boxShadow:'4px 8px 8px #0006',easing:'ease-out'},
    {transform:'translateY(0) scale(1)'}
  ],{duration:duration(1490),fill:'both'})
  insertion={el,a,slot}
  a.onfinish=()=>{
    if(insertion?.el!==el) return
    finishInsertion()
    slot.animate([{filter:'brightness(1.25)'},{filter:'none'}],{duration:duration(410)})
    const seal=$('.stamp',slot.closest('.sheet'))
    if(seal) seal.animate([{transform:'scale(2) rotate(-10deg)',opacity:0},{transform:'scale(.86) rotate(-1deg)',opacity:1},{transform:'scale(1) rotate(-2deg)'}],{duration:duration(330)})
    if(tierDone) {
      for(let i=0;i<8;i++) {
        const glint=document.createElement('i')
        glint.className='glint'
        const angle=i*Math.PI/4
        const dx=62*Math.cos(angle),dy=62*Math.sin(angle)
        glint.style.cssText=`left:${50+dx}%;top:${50+dy}%`
        slot.append(glint)
        const spark=glint.animate([
          {transform:`translate(${-dx*2}%,${-dy*2}%) scale(0)`},
          {transform:'scale(1.1) rotate(35deg)',offset:.45},
          {transform:`translate(${dx*2}%,${dy*2}%) scale(0) rotate(90deg)`}
        ],{duration:duration(550+i*28)})
        spark.onfinish=()=>glint.remove()
      }
    }
    toast(msg)
  }
}
