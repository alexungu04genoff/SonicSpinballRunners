let examining=null
const lift=$('#lift'),face=$('#face'),display=$('#display')
function renderFace() {
  const x=examining
  x.handle?.destroy()
  x.handle=mountPrint(face,cardData(x.card),x.back?'back':x.view)
  renderTools()
}
function renderTools() {
  const {card,view,zoom,back}=examining
  const fav=state.favorites.includes(card.id)
  const c=cardData(card)
  $('#caption').textContent=back?'Buddy Series  •  2001':view==='collection'?(c.pool==='demo'?'Memory Lane  ·  Saturday postcards  ·  '+(c.number-100)+' / 51':c.flavorText):c.game.type+'  ·  Strength '+c.game.strength+'  ·  '+c.game.abilityText
  $('#inspectTools').innerHTML=button('return','back','Return','Return card to pocket')+
    button('flip','flip','Flip','Flip card')+button('favorite','star','',fav?'Remove favorite':'Favorite',fav?'fav':'')+
    button('view',view==='play'?'book':'cards',view==='play'?'Collection':'Play',view==='play'?'Collection view':'Play view')+
    `<select id="finish" aria-label="Cosmetic finish">${finishes.map(f=>`<option value="${f}" ${c.finish===f?'selected':''}>${(f[0].toUpperCase()+f.slice(1)).replace('_',' ')}</option>`).join('')}</select>
    <div class="group"><button data-do="less" aria-label="Zoom out">${icon('minus')}</button><button data-do="resetZoom" title="Reset zoom">${Math.round(zoom*100)}%</button><button data-do="more" aria-label="Zoom in">${icon('add')}</button></div>`
}
function slide(out) {
  const x=examining
  x.movement?.cancel()
  const dest=x.slot.querySelector('.card-size').getBoundingClientRect()
  const origin=display.getBoundingClientRect()
  const dx=dest.left+dest.width/2-origin.left-origin.width/2
  const dy=dest.top+dest.height/2-origin.top-origin.height/2
  const s=dest.width/origin.width
  const frames=[
    {transform:`translate(${dx}px,${dy}px) scale(${s})`,boxShadow:'0 1px 2px #12142b40',offset:0},
    {transform:`translate(${dx}px,${dy-dest.height*.47}px) rotate(-2deg) scale(${s*1.07})`,boxShadow:'5px 13px 15px #10102e99',offset:.33},
    {transform:'translate(0,-1%) scale(1.015) rotate(1deg)',boxShadow:'9px 24px 35px #0f113899',offset:.85},
    {transform:'none',boxShadow:'6px 21px 30px #0f113882',offset:1}
  ]
  if(!out) frames[3].transform=lift.style.transform||'none'
  const speed=duration(out?515:430)
  if(speed) {
    x.movement=lift.animate(frames,{duration:speed,easing:'ease-in-out',direction:out?'normal':'reverse',fill:'backwards'})
    if (!out) x.movement.onfinish=putAway
  } else if(!out) putAway()
}
function inspect(id) {
  if(examining||!opened) return
  const slot=$('[data-id="'+id+'"]',book)
  const card=cards.get(id)
  if(!slot || !card || !known(card)) return
  aim(id)
  examining={card,slot,view:'collection',back:false,zoom:1,panX:0,panY:0}
  slot.classList.add('out')
  renderFace()
  viewer.showModal()
  viewer.classList.add('raised')
  slide(true)
}
function putAway() {
  if(!examining) return
  const x=examining
  x.movement?.cancel()
  grip=null
  x.flip?.cancel()
  x.handle.destroy()
  viewer.close()
  viewer.classList.remove('raised')
  lift.style.transform=''
  examining=null
  draw()
  if(!state.favorites.includes(x.card.id) && state.order==='Favorites') focusId=''
}
function returnCard() {
  const x=examining
  if(!x||x.closing) return
  x.closing=true
  x.flip?.cancel()
  x.handle.setTilt(0,0)
  if(x.back||x.view==='play') {
    x.back=false
    x.view='collection'
    renderFace()
  }
  viewer.classList.remove('raised')
  slide(false)
}
function flipCard() {
  const x=examining
  if(!x||x.closing) return
  const swap=()=>{
    x.back=!x.back
    renderFace()
    if(!reduced()) x.flip=face.animate([{transform:'perspective(1200px) rotateY(-89deg)'},{transform:'none'}],{duration:duration(170),easing:'ease-out'})
  }
  x.flip?.cancel()
  if(reduced()) return swap()
  x.flip=face.animate([{transform:'none'},{transform:'perspective(1200px) rotateY(89deg)'}],{duration:duration(145),easing:'ease-in'})
  x.flip.onfinish=()=>{if(examining===x&&!x.closing)swap()}
}
function favorite(id) {
  if(!cards.has(id)||!known(cards.get(id))) return
  const i=state.favorites.indexOf(id)
  if(i<0) state.favorites.push(id)
  else state.favorites.splice(i,1)
  if(examining) renderTools()
  else draw()
  save()
}
function zoomBy(change) {
  const x=examining
  x.zoom=change?clamp(Math.round((x.zoom+change)*10)/10,.7,2.4):1
  pan(0,0)
  $('[data-do="resetZoom"]').textContent=Math.round(x.zoom*100)+'%'
}
function pan(dx,dy) {
  const x=examining
  const maxX=display.offsetWidth*Math.max(x.zoom-1,0)/2
  const maxY=display.offsetHeight*Math.max(x.zoom-1,0)/2
  x.panX=clamp(x.panX+dx,-maxX,maxX)
  x.panY=clamp(x.panY+dy,-maxY,maxY)
  lift.style.transform=`translate(${x.panX}px,${x.panY}px) scale(${x.zoom})`
}
function inspectAction(a) {
  const x=examining
  if(!x||x.closing) return
  if(a==='next'||a==='prev') {
    const finish=$('#finish')
    finish.selectedIndex=(finish.selectedIndex+finishes.length+(a==='next'?1:-1))%finishes.length
    finish.dispatchEvent(new Event('change',{bubbles:true}))
  }
  if(a==='return') returnCard()
  if(a==='flip') flipCard()
  if(a==='favorite') favorite(x.card.id)
  if(a==='view') {
    x.flip?.cancel()
    x.back=false
    x.view=x.view==='play'?'collection':'play'
    renderFace()
  }
  if(a==='more'||a==='less'||a==='resetZoom') zoomBy(a==='more' ? .2 : a==='less' ? -.2 : 0)
}
viewer.addEventListener('change',e=>{
  if(e.target.id!=='finish'||!examining||examining.closing) return
  examining.flip?.cancel()
  state.finishes[examining.card.id]=e.target.value
  examining.back=false
  renderFace()
  save()
})
viewer.addEventListener('cancel',e=>{e.preventDefault();returnCard()})
viewer.addEventListener('click',e=>{if(e.target===viewer) returnCard()})
display.addEventListener('wheel',e=>{
  e.preventDefault()
  zoomBy(e.deltaY<0 ? .1 : -.1)
},{passive:false})
let grip=null
display.addEventListener('pointerdown',e=>{
  grip={x:e.clientX,y:e.clientY}
  display.setPointerCapture(e.pointerId)
})
display.addEventListener('pointermove',e=>{
  if(!examining||examining.closing) return
  const r=display.getBoundingClientRect()
  if(grip && examining.zoom>1) pan(e.clientX-grip.x,e.clientY-grip.y)
  else examining.handle.setTilt(clamp((e.clientX-r.left)*2/r.width-1,-1,1),clamp((e.clientY-r.top)*2/r.height-1,-1,1))
  if(grip) grip={x:e.clientX,y:e.clientY}
})
display.addEventListener('lostpointercapture',()=>grip=null)
display.addEventListener('pointerleave',()=>{if(!grip) examining?.handle.setTilt(0,0)})
