// Lightweight print for visible sleeves. No animation, observers or canvas per pocket.
const palette = ['#b2d8ea','#36edff','#e599ff','#ffdb39']
function portrait(c) {
  const motif = Object.keys(decals)[c.number%Object.keys(decals).length]
  if (!c.art) return sticker(motif)
  const [x,y,w,h,iw,ih] = c.crop || [0,0,1,1,1,1]
  const scale = 93/Math.max(w,h)
  return `<img draggable="false" alt="" src="${esc(c.art)}" style="width:${iw*scale}%;height:${ih*scale}%;left:${50-(x+w/2)*scale}%;top:${50-(y+h/2)*scale}%">`
}
document.addEventListener('error', e => {
  if (e.target.matches?.('.portrait img')) e.target.parentNode.innerHTML = sticker('Spark star')
},true)
function cardPrint(c, view='small') {
  if (view==='back') return `<div class="print reverse"><i>${sticker('Gold ring')}</i><b>SPINBALL</b><strong>RUNNERS</strong><small>BUDDY SERIES</small></div>`
  const rank = rarities.indexOf(c.rarity)
  const play = view==='play'
  const color = /^#[\da-f]{6}$/i.test(c.accent) ? c.accent : '#23b8ff'
  const name = esc(c.name)
  const size = Math.min(11.9,142/c.name.length)
  return `<div class="print ${view} ${finishes.includes(c.finish)?c.finish:''}" style="--spot:${color};--tier:${palette[rank]};--type-size:${size}cqw">
    <i class="artburst"></i><div class="portrait">${portrait(c)}</div>
    <div class="serial">${play?c.game.strength:pad(c.number,3)}</div>
    <div class="pips">${'★'.repeat(rank+1)}</div>
    <div class="nameband"><b>${name}</b>
    <small>${play?esc(c.game.type):c.pool==='demo'?'POSTCARD':esc(c.rarity)}${view==='collection'?' &nbsp; / &nbsp; LV '+c.level:''}</small></div>
    ${view==='small'?'':`<div class="rules">${esc(play?c.game.abilityText || 'No special ability.':c.pinballText)}</div>`}
    <i class="topcoat"></i></div>`
}
const BinderFallback = {
  mount(host, card, options={}) {
    const shell = document.createElement('div')
    shell.className = 'binder-print'
    const view = ['play','back'].includes(options.view) ? options.view : 'collection'
    shell.innerHTML = cardPrint(card, view)
    host.append(shell)
    function setTilt(x,y) {
      x=clamp(x,-1,1)
      y=clamp(y,-1,1)
      if (!options.reducedMotion) shell.style.transform = `perspective(1000px) rotateY(${x*12}deg) rotateX(${-y*12}deg)`
      shell.style.setProperty('--beam', (50+x*44+y*20)+'%')
    }
    function follow(e) {
      const r=host.getBoundingClientRect()
      setTilt(2*(e.clientX-r.left)/r.width-1,2*(e.clientY-r.top)/r.height-1)
    }
    if (options.interactive) shell.addEventListener('pointermove',follow)
    return {setTilt,destroy() {shell.removeEventListener('pointermove',follow); shell.remove()}}
  }
}
window.BinderFallback = BinderFallback
function mountPrint(host,c,view) {
  const options = {view, interactive:false, reducedMotion:reduced()}
  if (window.BuddyCardsV1?.mount && state.renderer==='Auto' && c.pool!=='demo') {
    try {
      const handle = window.BuddyCardsV1.mount(host,c,options)
      if (handle?.setTilt && handle?.destroy) return handle
      handle?.destroy?.()
    } catch { toast('Card kit unavailable. Using the local print.') }
    host.replaceChildren()
  }
  return BinderFallback.mount(host,c,options)
}
