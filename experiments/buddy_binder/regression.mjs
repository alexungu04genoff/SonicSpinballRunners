import assert from 'node:assert/strict'

// Exercises the same local file, DOM events and saved preferences as the desk.
export default async function regression({run,send,wait,size,load}) {
  const expect=async (expr,why=expr)=>assert.equal(await run('!!('+expr+')'),true,why)
  const click=sel=>run(`document.querySelector(${JSON.stringify(sel)}).click()`)
  const act=name=>click(`[data-do="${name}"]`)
  async function until(expr) {
    for(let i=0;i<80;i++) {
      if(await run('!!('+expr+')')) return
      await wait(50)
    }
    assert.fail('Timed out waiting for '+expr)
  }
  async function change(k,v) {
    await run(`(()=>{const el=$('[data-option="${k}"]');el.value=${JSON.stringify(String(v))};el.dispatchEvent(new Event('change',{bubbles:true}))})()`)
  }
  async function key(name) {
    await send('Input.dispatchKeyEvent',{type:'keyDown',key:name})
    await send('Input.dispatchKeyEvent',{type:'keyUp',key:name})
  }
  async function drag(sel,dx,dy=0) {
    const [x,y]=await run(`(()=>{let r=$('${sel}').getBoundingClientRect();return [r.left+r.width/2,r.top+r.height/2]})()`)
    const mouse=(type,x,y)=>send('Input.dispatchMouseEvent',{type,x,y,button:'left',buttons:type==='mouseReleased'?0:1,clickCount:1})
    await mouse('mousePressed',x,y)
    for(const step of [.4,.8,1]) await mouse('mouseMoved',x+step*dx,y+step*dy)
    await mouse('mouseReleased',x+dx,y+dy)
  }
  async function importData(json) {
    await run(`(async()=>{const el=$('#import'), data=new DataTransfer()
      data.items.add(new File([${JSON.stringify(json)}],'test.json',{type:'application/json'}))
      el.files=data.files
      await el.onchange({target:el})})()`)
  }
  await size(1366,850)
  await run('localStorage.removeItem(key)')
  await load()
  await expect("!opened && count()===51 && !$('.leaf')")
  await click('[data-file]')
  await until('!turn && !insertion')
  await expect("opened && complete() && $('.stamp') && $$('.pocket').length===18")
  await click('[data-id="froggy"]')
  await expect("viewer.open && $('.out') && !!examining.handle")
  const artist=await run('!!window.BuddyCardsV1')
  if(artist) await expect("!$('#face .binder-print')",'artist renderer in use')
  await run("examining.handle.setTilt(.65,-.4)")
  await key('PageDown')
  await expect("cardData(examining.card).finish==='full_art'")
  await key('PageUp')
  await expect("cardData(examining.card).finish==='holographic'")
  await act('favorite')
  await key('x')
  await until("examining.back")
  await act('view')
  await expect("!examining.back && examining.view==='play'")
  await act('more')
  await expect('examining.zoom>1')
  await run("$('#finish').value='secret';$('#finish').dispatchEvent(new Event('change',{bubbles:true}))")
  await act('return')
  await until('!examining')
  await expect("!$('.out') && !$('#face').children.length && $('.starred') && $('.secret')")
  await key('PageDown')
  await until('!turn')
  await expect('firstPage()===3')
  await click('.left .corner')
  await until('!turn')
  await expect('firstPage()===1')
  await drag('.right .pocket',-190)
  await until('!turn')
  await expect('firstPage()===3 && !examining && !drag','drag to turn')
  await drag('.left .pocket',23)
  await until('!turn')
  await expect('firstPage()===3 && !examining','release a short drag')
  await act('close')
  await until('!turn')
  await expect("!opened && !$('.leaf') && $('.lid')")
  await load()
  await expect("state.favorites.includes('froggy') && state.finishes.froggy==='secret' && state.page===3")
  await act('open')
  await until('!turn')
  await expect('firstPage()===3')
  await act('overview')
  await change('order','Favorites')
  await click('.mini')
  await until('!turn')
  await expect("ordered().length===1 && $('[data-id=froggy]')")
  await act('overview')
  await change('order','Number')
  await click('.mini')
  await act('director')
  await change('motion','Reduced')
  await change('layout','Single')
  for(const [n,p] of [[52,6],[100,12],[151,17]]) {
    await change('size',n)
    for(const [stage,count] of [['New',0],['Early',Math.ceil(.18*n)],['Half',Math.floor(n/2)],['Almost',n-1],['Complete',n]]) {
      await change('stage',stage)
      await expect(`totalPages()===${p} && count()===${count} && $$('.pocket').length===9 && !turn`,n+' '+stage)
    }
    await act('overview')
    await expect(`$$('.mini').length===${p} && !$('.mini .print')`)
    await click(`.mini[data-page="${p}"]`)
    await expect(`state.page===${p} && $$('[data-id]').length===${n%9}`)
    await act('next')
    await expect("!opened && $('.lid')")
    await act('open')
    await expect('opened')
  }
  await expect("$$('.tribute').length===2 && count()===151")
  await change('layout','Spread')
  const stats=await run(`(()=>{
    const t=performance.now()
    for(let n=1;n<=17;n+=2) navigate(n)
    const constructionMs=performance.now()-t
    navigate(1)
    const a=$('.card-size'),p=$('.pocket')
    return {constructionMs:Math.round(constructionMs), visible:$$('.pocket .print').length,
      ratio:parseFloat(getComputedStyle(a).width)/parseFloat(getComputedStyle(a).height),
      pocket:parseFloat(getComputedStyle(p).width)/parseFloat(getComputedStyle(p).height),
      instances:$('#face').children.length,nodes:$$('#book *').length}
  })()`)
  assert.ok(Math.abs(stats.ratio-63/88)<.001 && Math.abs(stats.pocket-67/93)<.001)
  assert.equal(stats.visible,18)
  assert.equal(stats.instances,0)
  await act('overview')
  await change('order','Custom')
  await click('.mini')
  const dx=await run("$('[data-id=froggy]').getBoundingClientRect().x-$('[data-id=yacker]').getBoundingClientRect().x")
  await drag('[data-id=yacker]',dx)
  await expect("ordered()[0].id==='froggy' && ordered()[0].number===2 && !examining && !$('.carried')",'custom placement preserves ID and number')
  await act('overview')
  await change('order','Number')
  await click('.mini')
  await expect("ordered()[0].id==='yacker'")
  await click('[data-tab="Cover"]')
  for(const d of ['blue','white','casino','black','garden','purple']) {
    await click('[data-design="'+d+'"]')
    await expect(`$('.lid .bc-${d}') && !opened`)
  }
  for(const name of ['arcade','picnic','studio','wood']) {
    await change('desk',name)
    await expect("desk.dataset.desk==='"+name+"'")
  }
  await click('[data-tab="Stickers"]')
  await click('[data-add="Gold ring"]')
  await drag('.chosen',55,32)
  await expect('state.look.stickers.length===3 && state.look.stickers[2].x>60 && !opened','move vinyl')
  await run("const slider=$('[data-decal-edit=r]');slider.value='42';slider.dispatchEvent(new Event('input',{bubbles:true}));slider.dispatchEvent(new Event('change',{bubbles:true}))")
  await act('remove')
  await act('undo')
  await expect('state.look.stickers[2].r===42')
  await click('[data-tab="Review"]')
  await act('pin')
  await run("const notes=$('textarea');notes.value='Saturday <3';notes.dispatchEvent(new Event('input',{bubbles:true}))")
  const json=await run(`(async()=>{
    const create=URL.createObjectURL,click=HTMLAnchorElement.prototype.click
    let blob
    try {
      URL.createObjectURL=b=>{blob=b;return 'blob:demo'}
      HTMLAnchorElement.prototype.click=()=>{}
      document.querySelector('[data-do=export]').click()
      return await blob.text()
    } finally {URL.createObjectURL=create; HTMLAnchorElement.prototype.click=click}
  })()`)
  assert.equal(JSON.parse(json).notes,'Saturday <3')
  await act('reset')
  await importData(json)
  assert.deepEqual(await run('state'),JSON.parse(json))
  await importData('{"kind":"buddy-binder","version":1,"look":{}}')
  assert.deepEqual(await run('state'),JSON.parse(json))
  await importData('{"version":1,"levels":{"chao":2,"obsolete":1},"latest":"chao"}')
  await expect("isSnapshot() && count()===1 && cardData(cards.get('chao')).level===2")
  await click('[data-id="yacker"]')
  await expect('count()===1 && isSnapshot()')
  await act('director')
  await run("state=fresh();state.motion='Fast';opened=true;draw();inspect('yellow_wisp')")
  await size(390,844)
  await expect("!!examining && $('.out').dataset.id==='yellow_wisp'")
  await act('return')
  await until('!examining')
  await expect("state.page===2 && !$('.out') && !!$('[data-id=yellow_wisp]')")
  await size(768,1024)
  await run("state=fresh();opened=false;draw()")
  await expect("$('#trade').getBoundingClientRect().right<=innerWidth")
  await size(390,844)
  await run("state=fresh();state.motion='Reduced';opened=true;draw()")
  await expect("!spread && $$('.pocket').length===9 && book.getBoundingClientRect().right<innerWidth")
  await key('ArrowRight')
  await expect("focusId==='yacker'")
  await key('Enter')
  await expect('!!examining')
  await key('Escape')
  await until('!examining')
  await run(`(()=>{
    const pad={axes:[0,0,0,0],buttons:Array.from({length:16},()=>({pressed:false}))}
    pad.buttons[5].pressed=true
    readPad(pad,0); readPad(pad,100); readPad(pad,900)
    pad.buttons[5].pressed=false
    readPad(pad,950)
  })()`)
  await expect("firstPage()===2",'simulated RB debounce')
  // Refuse the two optional scripts, leaving both sibling directories untouched.
  await send('Network.enable')
  await send('Network.setBlockedURLs',{urls:['*buddy_cards/kit.js*','*buddy_cards/catalog.js*']})
  try {
    await load()
    await expect('!window.BuddyCardsV1 && cards.size===151')
    await run("state=fresh();state.motion='Reduced';navigate(1)")
    await expect(`(()=>{
      const parent=document.createElement('div')
      const host=document.createElement('div')
      parent.append(host)
      const handle=BinderFallback.mount(parent,null,{view:'back'})
      handle.setTilt(.3,.4);handle.destroy()
      return parent.children.length===1 && host.parentNode===parent
    })()`)
    await click('[data-id="chao"]')
    await expect("$('#face .binder-print .collection')")
    await act('view')
    await expect("$('#face .play')")
    await act('flip')
    await expect("$('#face .reverse') && !$('#face').textContent.includes('Chao')")
    await act('return')
    await expect("!$('#face').children.length")
  } finally {
    await send('Network.setBlockedURLs',{urls:[]})
    await send('Network.disable')
  }
  console.log('Passed binder regressions. Artist kit present:',artist,stats)
}
