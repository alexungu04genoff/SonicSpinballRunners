function action(a) {
  if(examining) return inspectAction(a)
  switch(a) {
    case 'open':
      if(editing() && editTab==='Stickers') return selectTab('Pages')
      if(!opened) navigate(state.page)
      break
    case 'next': step(1); break
    case 'prev': step(-1); break
    case 'close': navigate(state.page,false); break
    case 'layout': applyOption('layout',spread?'Single':'Spread');break
    case 'number': applyOption('order','Number');break
    case 'overview': overview();break
    case 'director': director();break
    case 'help': options();break
    case 'dismiss': panel.close();break
    case 'import': panel.close(); $('#import').click();break
    case 'full':
      if (document.fullscreenElement) document.exitFullscreen()
      else document.documentElement.requestFullscreen().catch(()=>toast('Full screen unavailable here.'))
      break
  }
}
function selectCard(id) {
  finishTurn()
  finishInsertion()
  if(known(cards.get(id))) inspect(id)
  else discover(id)
  if(editing()) paintStudio()
}
document.addEventListener('click',e=>{
  if(e.defaultPrevented) return
  const t=e.target.closest('button,[data-do]')
  if (!t) return
  const d=t.dataset
  if(studio.contains(t) && d.do!=='director' && d.do!=='import') return studioAction(d)
  if(d.do) action(d.do)
  else if(d.page) { panel.close(); navigate(+d.page) }
  else if(d.single) { panel.close();state.layout='Single';navigate(+d.single);paintStudio() }
  else if(d.file) discover(d.file)
  else if(d.jump) {panel.close();jump(d.jump)}
  else if(d.id) selectCard(d.id)
})

// Scrub the actual page animation. A short drag can still be let go and undone.
let drag=null
book.addEventListener('pointerdown',e=>{
  if(e.button!==0||!e.isPrimary||e.target.closest('.tabs,.folio')) return
  finishTurn()
  if(!e.target.isConnected) return
  const vinyl=e.target.closest('.vinyl')
  const d=drag={x:e.clientX,y:e.clientY,id:e.pointerId}
  if(state.order==='Custom' && opened) {
    const slot=e.target.closest('[data-id]')
    if(slot && $('.card-size',slot)) d.source=slot
  }
  if(vinyl && editing()) {
    selected=+vinyl.dataset.decal
    d.decal=state.look.stickers[selected]
    d.rect=vinyl.parentNode.getBoundingClientRect()
    d.vinyl=vinyl
    d.ox=d.decal.x
    d.oy=d.decal.y
    vinyl.setPointerCapture(e.pointerId)
    e.preventDefault()
  }
})
book.addEventListener('pointermove',e=>{
  const d=drag
  if(!d) {
    if(!opened||turn||reduced()||state.look.reflection==='Matte') return
    const slot=e.target.closest('.pocket')
    if(!slot) return
    const r=slot.getBoundingClientRect()
    const film=$('.film',slot)
    film.style.setProperty('--light-x',100*(e.clientX-r.left)/r.width+'%')
    film.style.setProperty('--light-y',100*(e.clientY-r.top)/r.height+'%')
    return
  }
  if(d.id!==e.pointerId) return
  const dx=e.clientX-d.x, dy=e.clientY-d.y
  if(d.decal) {
    if(!d.moved && Math.abs(dx)+Math.abs(dy)<3) return
    if(!d.moved) remember()
    d.moved=true
    // Compensate for the slight clockwise travel of the cover's local y-axis.
    d.decal.x=d.ox+(dx-dy*.07)*108/d.rect.width
    d.decal.y=d.oy+(dy+dx*.07)*105/d.rect.height
    fitDecal(d.decal)
    d.vinyl.style.left=d.decal.x+'%'
    d.vinyl.style.top=d.decal.y+'%'
    return
  }
  if(d.source) {
    if(!d.ghost) {
      if(Math.hypot(dx,dy)<8) return
      const card=$('.card-size',d.source)
      d.ghost=card.cloneNode(true)
      d.ghost.classList.add('carried')
      d.ghost.style.width=card.offsetWidth+'px'
      document.body.append(d.ghost)
      book.setPointerCapture(e.pointerId)
      d.source.classList.add('out')
    }
    d.ghost.style.transform=`translate(${e.clientX}px,${e.clientY}px) translate(-50%,-50%) rotate(-5deg)`
    d.to?.classList.remove('target')
    d.to=document.elementFromPoint(e.clientX,e.clientY)?.closest('[data-id]')
    d.to?.classList.add('target')
    return
  }
  if(!d.moved) {
    if(Math.abs(dx)<9||Math.abs(dx)<Math.abs(dy)) return
    d.moved=true
    d.direction=dx<0?1:-1
    d.width=book.clientWidth/visibleCount()
    book.setPointerCapture(e.pointerId)
    if(!reduced()) step(d.direction,true)
  }
  d.progress=clamp(-dx*d.direction/d.width,0,.998)
  if(turn) turn.fx.forEach(a=>a.currentTime=turn.time*d.progress)
})
function endDrag(e) {
  const d=drag
  if(!d||d.id!==e.pointerId) return
  drag=null
  if(d.ghost) {
    d.ghost.remove()
    d.source.classList.remove('out')
    d.to?.classList.remove('target')
    if(d.to && e.type==='pointerup' && d.to!==d.source) {
      const ids=ordered().map(c=>c.id)
      const a=ids.indexOf(d.source.dataset.id), b=ids.indexOf(d.to.dataset.id)
      if(a<0||b<0) return
      focusId=ids[a]
      ids[a]=ids[b]
      ids[b]=focusId
      state.placements[state.collection.size]=ids
      draw()
      save()
    }
  } else if(d.decal) {
    editTab='Stickers'
    draw()
    paintStudio()
    save()
  } else if(d.moved) {
    const commit=e.type==='pointerup' && d.progress>=.18
    if(turn) {
      if(!commit && !d.progress) finishTurn(true)
      else replay(!commit)
    } else if(commit && reduced()) step(d.direction)
  }
}
book.addEventListener('pointerup',endDrag)
book.addEventListener('pointercancel',endDrag)
book.addEventListener('lostpointercapture',endDrag)

function move(dx,dy) {
  if(panel.open) return menuMove(dx||dy)
  if(examining) {
    if(examining.zoom>1) pan(-dx*35,-dy*35)
    else examining.handle.setTilt(.78*dx,.78*dy)
    return
  }
  if(!opened) return step(dx||dy)
  finishTurn()
  const els=$$('[data-id]',book)
  const el=els.find(x=>x.dataset.id===focusId)
  if(!els.length) return
  if(!el) return aim(els[0].dataset.id)
  const i=els.indexOf(el), slot=+el.dataset.slot
  let next=i+dx+3*dy
  if(dx===1 && slot%3===2) next=i+7
  if(dx===-1 && slot%3===0) next=i-7
  if(dy && (slot+3*dy<0 || slot+3*dy>8)) return
  if(els[next]) return aim(els[next].dataset.id)
  const p=firstPage()+dx*visibleCount()
  if(dx&&p>=1&&p<=totalPages()) {
    step(dx)
    const fresh=$$('.leaf:not([inert]) [data-id]',book)
    aim(fresh[dx>0?0:fresh.length-1]?.dataset.id||'')
  }
}
function menuMove(n) {
  const list=$$('button:not(:disabled), select, summary, a',panel).filter(el=>el.offsetWidth)
  const pos=list.indexOf(document.activeElement)
  list[(pos+n+list.length)%list.length]?.focus()
}
function confirmChoice() {
  if(panel.open) {
    const el=document.activeElement
    if(el.tagName==='SELECT') {
      el.selectedIndex=(el.selectedIndex+1)%el.options.length
      el.dispatchEvent(new Event('change',{bubbles:true}))
    } else el.click()
  } else if(!opened) action('open')
  else if(!examining) {
    const first=$('.leaf:not([inert]) [data-id]',book)
    if(first) selectCard($('.leaf:not([inert]) .aim',book)?.dataset.id||first.dataset.id)
    else if(state.order==='Favorites') applyOption('order','Number')
  }
}
function back() {
  if(panel.open) panel.close()
  else if(examining) returnCard()
  else if(editing()) director()
  else if(opened) action('close')
}
function command(key) {
  if(panel.open && !['up','down','right','left','confirm','back','options'].includes(key)) return
  if(examining && !['up','down','right','left','flip','star','view','more','less','resetZoom','prev','next','back'].includes(key)) return
  switch(key) {
    case 'confirm': return confirmChoice()
    case 'back': return back()
    case 'left': return move(-1,0)
    case 'right': return move(1,0)
    case 'up': return move(0,-1)
    case 'down': return move(0,1)
    case 'options': return panel.open?panel.close():options()
    case 'star': return favorite(examining?.card.id||focusId)
    default: action(key)
  }
}
const keys={ArrowUp:'up',ArrowDown:'down',ArrowLeft:'left',ArrowRight:'right',PageUp:'prev',PageDown:'next',
  Enter:'confirm',' ':'confirm',Escape:'back',x:'flip',y:'star',v:'view','+':'more','=':'more','-':'less','0':'resetZoom',g:'overview','?':'options',f:'full'}
document.addEventListener('keydown',e=>{
  if(e.ctrlKey||e.altKey||e.metaKey||e.target.matches('input,textarea,select')) return
  if(panel.open) return
  const key=keys[e.key]||keys[e.key.toLowerCase()]
  if(!key) return
  if(key==='confirm'&&e.target.matches('button:focus-visible')) return
  e.preventDefault()
  if(e.repeat && !['left','right','up','down','less','more'].includes(key)) return
  if(['left','right','up','down'].includes(key)) document.activeElement?.blur()
  command(key)
})

// Standard mapping only. Start polling on connection and suspend on hidden tabs.
const padKeys=['confirm','back','flip','star','prev','next','less','more','overview','options','view',null,'up','down','left','right']
const deadzone=v=>Math.abs(v)<.2?0:Math.sign(v)*(Math.abs(v)-.2)/.8
let padFrame=0, lastButtons=[], heldUntil=[], tilted=false
function readPad(pad,now) {
  const [x,y,rx,ry]=pad.axes
  const stick=[y<-.55,y>.55,x<-.55,x>.55]
  padKeys.forEach((key,i)=>{
    const down=pad.buttons[i]?.pressed||stick[i-12]||false
    if(key && down && (!lastButtons[i] || (i>=12 && now>=heldUntil[i]))) {
      heldUntil[i]=now+(lastButtons[i]?140:350)
      command(key)
    }
    lastButtons[i]=down
  })
  if(examining && (rx||ry||tilted)) {
    const u=deadzone(rx||0),v=deadzone(ry||0)
    if(u||v||tilted) examining.handle.setTilt(u,v)
    tilted=!!(u||v)
  }
}
function poll(now) {
  padFrame=0
  if(document.hidden||!navigator.getGamepads) return
  const pad=Array.from(navigator.getGamepads()).find(p=>p?.connected && p.mapping==='standard')
  if(!pad) {lastButtons=[];return}
  readPad(pad,now)
  padFrame=requestAnimationFrame(poll)
}
function watchPad() {
  cancelAnimationFrame(padFrame)
  if(document.hidden) {
    if(turn) finishTurn()
    if(insertion) finishInsertion()
    return
  }
  padFrame=requestAnimationFrame(poll)
}
window.addEventListener('gamepadconnected',watchPad)
document.addEventListener('visibilitychange',watchPad)
window.addEventListener('resize',()=>{
  drag?.ghost?.remove()
  drag=null
  if(examining) {
    // Keep the source pocket on screen if an automatic spread becomes a single.
    state.page=+examining.slot.closest('.leaf').dataset.leaf
    draw()
    const slot=$('[data-id="'+examining.card.id+'"]',book)
    if(!slot) return putAway()
    slot.classList.add('out')
    examining.slot=slot
    pan(0,0)
    return
  }
  draw()
})
draw()
watchPad()
if(!stored) toast('Preferences unavailable. Use Export JSON to keep this binder.')
