// One private headless Chrome process. Node 22+, no packages.
import { spawn } from 'node:child_process'
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'
import { fileURLToPath } from 'node:url'
import { setTimeout as wait } from 'node:timers/promises'

const output = fileURLToPath(new URL('review/', import.meta.url))
mkdirSync(output, { recursive: true })
function save(name, data) {
  if (!/^[\w.-]+$/.test(name)) throw Error('Expected a file name')
  writeFileSync(join(output, name + '.png'), Buffer.from(data, 'base64'))
}

// Use a private pipe and profile so the test cannot connect to another browser.
const profile = mkdtempSync(join(output, 'profile-'))
const browser = spawn(process.env.CHROME || 'C:/Program Files/Google/Chrome/Application/chrome.exe', [
  '--headless=new', '--disable-gpu', '--remote-debugging-pipe', '--disable-background-networking',
  '--no-default-browser-check', '--no-first-run', '--disable-extensions',
  '--user-data-dir=' + profile, 'about:blank'
], { windowsHide: true, stdio: ['ignore', 'ignore', 'ignore', 'pipe', 'pipe'] })
const pending = new Map(), errors = []
let sessionId, sequence = 0, partial = '', stopped
function disconnect(reason) {
  stopped = reason
  for (const { reject } of pending.values()) reject(reason)
  pending.clear()
}
browser.on('error', disconnect)
browser.stdio[3].on('error', disconnect)
browser.on('close', () => {
  disconnect(Error('Chrome exited'))
  rmSync(profile, { recursive: true, force: true, maxRetries: 5 })
})
browser.stdio[4].setEncoding('utf8').on('data', chunk => {
  const messages = (partial + chunk).split('\0')
  partial = messages.pop()
  for (const message of messages) {
    const { id, method, result, error, params } = JSON.parse(message)
    if (method === 'Runtime.exceptionThrown') {
      const e = params.exceptionDetails
      errors.push(e.exception?.description || e.text)
    }
    if (!pending.has(id)) continue
    const { resolve, reject } = pending.get(id)
    pending.delete(id)
    if (error) reject(Error(error.message))
    else resolve(result)
  }
})
function send(method, params = {}) {
  if (stopped) return Promise.reject(stopped)
  return new Promise((resolve, reject) => {
    const id = ++sequence
    pending.set(id, { resolve, reject })
    browser.stdio[3].write(JSON.stringify({ id, method, params, sessionId }) + '\0')
  })
}
async function run(expression) {
  const { result, exceptionDetails: e } = await send('Runtime.evaluate', {
    expression, returnByValue: true, awaitPromise: true
  })
  if (e) throw Error(e.exception?.description || e.text)
  return result.value
}
async function shot(name) {
  save(name, (await send('Page.captureScreenshot', { format: 'png' })).data)
}

async function size(width,height) {
  await send('Emulation.setDeviceMetricsOverride',{width,height,deviceScaleFactor:1,mobile:false})
  await wait(100)
}
async function load(url='index.html') {
  await send('Page.navigate',{url:new URL(url,import.meta.url).href})
  await wait(170)
  await run('new Promise(done=>document.readyState==="complete"?done():addEventListener("load",()=>done(),{once:true}))')
  await wait(120)
}
const timer=setTimeout(()=>browser.kill(),120000)
try {
  const { targetInfos }=await send('Target.getTargets')
  sessionId=(await send('Target.attachToTarget',{targetId:targetInfos.find(t=>t.type==='page').targetId,flatten:true})).sessionId
  await send('Runtime.enable')
  await size(1366,850)
  await load()
  if(process.argv.includes('--preview')) {
    await shot('cover')
    await run("discover('froggy')")
    await wait(2550)
    await run("toast('')")
    await shot('spread')
    await run("inspect('froggy');examining.handle.setTilt(.23,.23)")
    await wait(600)
    await shot('inspection')
    await run("putAway();director();selectTab('Cover')")
    await wait(140)
    await shot('director')
  } else {
    await (await import('./regression.mjs')).default({run,send,wait,size,load})
  }
  if(errors.length) throw Error(errors.join('\n'))
} finally {
  await send('Browser.close').catch(()=>browser.kill())
  clearTimeout(timer)
}
