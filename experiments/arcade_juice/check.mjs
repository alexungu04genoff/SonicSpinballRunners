// Run with node inspect.mjs check. The Chrome profile is disposable and never opens a game save.
import assert from 'node:assert/strict'
import { mkdtempSync, existsSync, readFileSync } from 'node:fs'
import { fileURLToPath } from 'node:url'

function artwork() {
  const canvas = document.createElement('canvas')
  canvas.width=180; canvas.height=152
  const g=canvas.getContext('2d',{willReadFrequently:true})
  const pose = (o,frame) => {
    g.reset()
    g.fillStyle='#153168'
    g.fillRect(0,0,180,152)
    g.setTransform(1.42,0,0,1.42,90,76)
    Stage.paint(g,o,frame)
    return canvas.toDataURL()
  }
  const check=(test,why)=>{ if(!test) throw Error(why) }
  const set=new Set()
  let samples=0
  for(const [event,angle] of Object.entries(Stage.defaults)) {
    const o={event,angle,strength:88,level:1,combo:4,layers:Stage.all}
    for(let v=0;v<4;v++) {
      const current={...o,variant:v}
      const original=pose(current,21)
      check(!set.has(original),'Duplicate pose '+event+v)
      set.add(original)
      check(original!==pose(current,10),'Missing hit')
      check(original===pose(current,21),'Unstable scrub '+event+v)
      for(let i=0;i<3;i++) {
        const sample={...current,level:i,angle:[0,90,238][i],strength:[10,60,100][i],rapid:true}
        for(const f of [0,15,16,19,23,27,28,44,64,70,119]) {
          const p=Stage.sample(sample,f)
          check([p.x,p.y,p.angle,p.press,p.stretch].every(Number.isFinite),'Invalid transform')
          g.setTransform(1.42,0,0,1.42,90,76)
          Stage.paint(g,sample,f)
          samples++
        }
      }
      const tiers=new Set([1,2,3,4].map(combo=>pose({...current,combo},22)))
      check(tiers.size===4,'Combo progression missing '+event+v)
      const levels=new Set([0,1,2].map(level=>pose({...current,level},22)))
      check(levels.size===3,'Intensity missing '+event+v)
    }
  }
  check(Math.abs(Stage.gameScale*14-53.14)<.02,'Game scale drift')
  return {unique:set.size,samples}
}

export default async function check({run,send,shot,wait}) {
  const click=selector=>run('document.querySelector('+JSON.stringify(selector)+').click()')
  const change=(selector,value,event='input')=>run('(()=>{const e=document.querySelector('+JSON.stringify(selector)+');e.value='+JSON.stringify(value)+';e.dispatchEvent(new Event("'+event+'"))})()')
  const frame=()=>run('Lab.frame')
  const resize=async(width,height)=>{
    await send('Emulation.setDeviceMetricsOverride',{width,height,deviceScaleFactor:1,mobile:false})
    await wait(120)
    assert.equal(await run('document.documentElement.scrollWidth <= innerWidth'),true,'Overflow '+width)
  }
  assert.equal(await run('location.protocol'),'file:')
  await shot('desktop')
  const test=await run('('+artwork+')()')
  console.log('Pose checks',test)
  assert.equal(await run('document.querySelectorAll(".pick").length'),4)
  await click('#compare')
  assert.equal(await run('document.querySelectorAll("#panes canvas").length'),4)
  await click('#level button:last-child')
  await click('#combo button:last-child')
  await change('#strength',100)
  await change('#angle',45)
  await click('#rapid')
  await change('#scrub',44)
  assert.equal(await frame(),44)
  await shot('rapid')
  await click('#prev')
  assert.equal(await frame(),43)
  await click('#next')
  assert.equal(await frame(),44)
  await click('#build')
  for(const [i,tier] of [1,2,3,4,4].entries()) {
    await change('#scrub',16+i*12)
    assert.equal(await run('document.querySelector("#combo [aria-pressed=true]").textContent'),'×'+tier)
  }
  await shot('build')
  await click('#build')
  await change('#scrub',44)
  await click('#all')
  assert.equal(await run('document.querySelectorAll("[aria-checked=false]").length'),5)
  await click('#all')
  await click('#switches button:last-child')
  await click('.card:nth-child(2) .favorite')
  await click('#reset')
  await click('#book')
  await click('.load')
  assert.equal(await run('document.getElementById("current").textContent'),'Echo Circuit')
  assert.equal(await run('document.querySelectorAll("[aria-checked=false]").length'),1)
  await click('#game')
  await change('#floor','turf','change')
  assert.equal(await run('document.getElementById("scale").textContent'),'1440×1000')
  await shot('field')
  await click('#compare')
  await shot('field-four')
  await click('#events button:last-child')
  await change('#floor','tile','change')
  await shot('tile')
  await click('.card:first-child .favorite')
  const path=mkdtempSync(fileURLToPath(new URL('review/export-',import.meta.url)))
  await send('Browser.setDownloadBehavior',{behavior:'allow',downloadPath:path})
  await click('#export')
  const file=path+'/arcade-juice.json'
  for(let i=0;!existsSync(file) && i<60;i++) await wait(50)
  const data=JSON.parse(readFileSync(file,'utf8'))
  assert.equal(data.favorites.length,2)
  assert.deepEqual(data.favorites[0],{event:'bumper',candidate:'B',name:'Echo Circuit',intensity:'Overdrive',
    combo:4,rapidBuild:false,directionDeg:45,strengthPercent:100,layers:{motion:true,art:true,trail:true,sparks:true,light:false}})
  assert.equal(data.favorites[1].event,'combo')
  await click('#game')
  await change('#floor','studio','change')
  await click('#events button:nth-child(3)')
  await click('#reset')
  await shot('springs')
  await click('#events button:first-child')
  await shot('flippers')
  await click('#events button:nth-child(4)')
  await shot('rings')
  await click('#events button:last-child')
  await shot('combos')
  await click('.pane:nth-child(3) .tag')
  await click('#full')
  await shot('expanded')
  await click('#full')
  await change('#speed','0.25','change')
  await click('#trigger')
  await wait(400)
  await click('#play')
  const paused=await frame()
  await wait(120)
  assert.equal(await frame(),paused)
  assert.ok(paused>0 && paused<16,'Expected quarter speed')
  await click('#replay')
  await change('#scrub',2)
  assert.equal(await frame(),2)
  await click('#events button:nth-child(2)')
  await click('#reset')
  await change('#speed','1','change')
  await click('#loop')
  await change('#scrub',70)
  await click('#play')
  await wait(240)
  await click('#play')
  assert.ok(await frame()<70,'Loop did not wrap')
  await click('#loop')
  await change('#scrub',21)
  await resize(1280,720)
  await shot('laptop')
  await resize(390,844)
  await shot('narrow')
  await click('#compare')
  await shot('narrow-compare')
  await click('#game')
  assert.equal(await run('document.getElementById("scale").textContent'),'Retro · 692×480')
  await send('Page.reload')
  await wait(700)
  assert.equal(await run('document.querySelector("#saved").textContent'),'2','Favorites after reload')
  console.log('Passed controls, isolation, export and layout checks.')
}
