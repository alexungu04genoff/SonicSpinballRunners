// Node 22+, local Chrome. Each run has an independent, disposable profile.
import {spawn} from 'node:child_process'
import {mkdtempSync,writeFileSync,rmSync,mkdirSync} from 'node:fs'
import assert from 'node:assert/strict'
import {join} from 'node:path'
import {fileURLToPath} from 'node:url'
const here=fileURLToPath(new URL('.',import.meta.url))
const page='index.html',width=1400,height=920
const scratch=join(here,'scratch')
mkdirSync(scratch,{recursive:true})
const dir=mkdtempSync(join(scratch,'album-chrome-'))
const proc=spawn(process.env.CHROME||'C:/Program Files/Google/Chrome/Application/chrome.exe',
 ['--remote-debugging-pipe','--headless=new','--no-default-browser-check','--no-first-run','--disable-background-networking','--disable-extensions','--user-data-dir='+dir,'about:blank'],
 {windowsHide:true,stdio:['ignore','ignore','ignore','pipe','pipe']})
proc.on('exit',()=>{
 if(dir.startsWith(join(scratch,'album-chrome-')))rmSync(dir,{recursive:true,force:true,maxRetries:4})
})
let sequence=0,partial='',sessionId
const waiting=new Map(),errors=[]
proc.stdio[4].setEncoding('utf8').on('data',chunk=>{
 const packets=(partial+chunk).split('\0')
 partial=packets.pop()
 for(const msg of packets){
  const {id,method,result,error,params}=JSON.parse(msg)
  if(waiting.has(id)){
   const [done,fail]=waiting.get(id)
   waiting.delete(id)
   if(error)fail(Error(error.message))
   else done(result)
  }
  if(method==='Runtime.exceptionThrown') errors.push(params.exceptionDetails.exception?.description||params.exceptionDetails.text)
  if(method==='Runtime.consoleAPICalled' && ['warn','error','log'].includes(params.type))console.log(...params.args.map(a=>a.value))
 }
})
function send(method,params={}){
 return new Promise((resolve,reject)=>{
  const id=++sequence
  waiting.set(id,[resolve,reject])
  proc.stdio[3].write(JSON.stringify({id,method,params,sessionId})+'\0')
 })
}
const wait=ms=>new Promise(r=>setTimeout(r,ms))
async function run(expression){
 const reply=await send('Runtime.evaluate',{expression,returnByValue:true,awaitPromise:true})
 if(reply.exceptionDetails)throw Error(reply.exceptionDetails.exception?.description||reply.exceptionDetails.text)
 return reply.result.value
}
async function shot(name){
 const {data}=await send('Page.captureScreenshot',{format:'png'})
 writeFileSync(join(scratch,name+'.png'),Buffer.from(data,'base64'))
}
const timer=setTimeout(()=>proc.kill(),90000)
try{
 const {targetInfos}=await send('Target.getTargets')
 sessionId=(await send('Target.attachToTarget',{flatten:true,targetId:targetInfos.find(t=>t.type==='page').targetId})).sessionId
 await send('Runtime.enable')
 await send('Emulation.setDeviceMetricsOverride',{width:+width,height:+height,deviceScaleFactor:1,mobile:false})
 await send('Page.navigate',{url:new URL(page,import.meta.url).href})
 await wait(350)
 await run('Promise.all(Array.from(document.images,i=>i.decode().catch(()=>false))).then(()=>true)')
 await wait(250)
 await shot('shelf')
 assert.equal(await run('document.querySelectorAll(".sheet .card").length'),92)
 assert.equal(await run('document.querySelector("#rebuild").hidden'),true)
 await run('document.querySelector("#workshop").click()')
 await wait(200)
 assert.equal(await run('document.querySelectorAll(".panel img").length'),2)
 await run('document.querySelector("#detail [data-zone=casino_night]").click()')
 await wait(200)
 assert.equal(await run('location.hash'),'#score_chute/ticker/casino_night')
 await shot('pair')
 await run('document.querySelectorAll(".panel .preview")[1].click()')
 assert.equal(await run('document.querySelector("#large").open'),true)
 await run('document.querySelector("#close").click()')
 const fail=await run(`(async()=>{
  const bad=[]
  for(let i=0;i<PLATES.length;i+=8){
   await Promise.all(PLATES.slice(i,i+8).map(async p=>{
    const img=new Image()
    img.src='images/'+p.file
    await img.decode()
    if(img.naturalWidth!==800||img.naturalHeight!==600)bad.push(p.file)
   }))
  }
  return bad
 })()`)
 assert.deepEqual(fail,[])
 console.log('Offline album gallery, pair switch, image zoom, and full image decode passed.')
 if(errors.length)throw Error(errors.join('\n'))
}finally{
 clearTimeout(timer)
 await send('Browser.close').catch(()=>{})
}
