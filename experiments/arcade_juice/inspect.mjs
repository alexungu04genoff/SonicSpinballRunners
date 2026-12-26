// Node 22+ and local Chrome. Usage: node inspect.mjs [desktop|motion|check] [width] [height]
import { spawn } from 'node:child_process'
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { fileURLToPath } from 'node:url'
import { setTimeout as wait } from 'node:timers/promises'

const [mode = 'desktop', width = '1440', height = '1000'] = process.argv.slice(2)
if (!['desktop', 'motion', 'check'].includes(mode)) throw Error('Expected desktop, motion or check')
const output = fileURLToPath(new URL('review/', import.meta.url))
mkdirSync(output, { recursive: true })
function save(name, data) {
  if (!/^[\w.-]+$/.test(name)) throw Error('Expected a file name')
  writeFileSync(join(output, name + '.png'), Buffer.from(data, 'base64'))
}

// Use a private pipe and profile so the test cannot connect to another browser.
const profile = mkdtempSync(join(tmpdir(), 'arcade-juice-'))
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

// Runs inside Chrome. Collect the first available paint at or after each cue.
// If the machine misses a frame, report what it drew instead of seeking back.
async function sample(event, speed) {
  const cues = [9, 15, 17, 20, 24, 30, 39, 50]
  const sheet = document.createElement('canvas')
  sheet.width = 200 * cues.length
  sheet.height = 24 + 4 * 136
  const ctx = sheet.getContext('2d')
  ctx.fillStyle = '#0c1022'
  ctx.fillRect(0, 0, sheet.width, sheet.height)
  ctx.font = 'bold 12px monospace'
  ctx.fillStyle = '#e6ecff'
  const frames = []
  window.Lab.review(event, speed)
  const start = performance.now()
  for (const [col, cue] of cues.entries()) {
    do {
      await new Promise(requestAnimationFrame)
      if (performance.now() - start > 10000) throw Error('Playback stalled at ' + window.Lab.frame)
    } while (window.Lab.frame < cue)
    const panes = document.querySelectorAll('#panes canvas')
    if (panes.length !== 4) throw Error('Expected four comparison panes')
    if (!Number.isInteger(window.Lab.frame)) throw Error('Invalid timeline frame')
    frames.push(window.Lab.frame)
    ctx.fillText(event + ' ' + speed + '×  F' + window.Lab.frame, col * 200 + 8, 17)
    panes.forEach((canvas, row) => {
      const s = Math.min(198 / canvas.width, 134 / canvas.height)
      const w = canvas.width * s, h = canvas.height * s
      ctx.drawImage(canvas, col * 200 + 100 - w / 2, 24 + row * 136 + 68 - h / 2, w, h)
    })
  }
  return { frames, data: sheet.toDataURL('image/png').split(',')[1] }
}

const timer = setTimeout(() => browser.kill(), 90000)
try {
  const { targetInfos } = await send('Target.getTargets')
  const { targetId } = targetInfos.find(t => t.type === 'page')
  sessionId = (await send('Target.attachToTarget', { targetId, flatten: true })).sessionId
  await send('Runtime.enable')
  await send('Emulation.setDeviceMetricsOverride', {
    width: +width, height: +height, deviceScaleFactor: 1, mobile: false
  })
  const { errorText } = await send('Page.navigate', { url: new URL('index.html', import.meta.url).href })
  if (errorText) throw Error(errorText)
  await run('new Promise(resolve => document.readyState === "complete" ? resolve() : addEventListener("load", () => resolve(), {once:true}))')
  await run('document.fonts.ready.then(() => new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve))))')
  if (mode === 'motion') {
    for (const event of ['flipper', 'bumper', 'spring', 'ring', 'combo']) {
      for (const speed of [1, 0.25]) {
        const { frames, data } = await run(`(${sample})('${event}', ${speed})`)
        save(`${event}-${speed}x`, data)
        console.log(event, speed + '×', frames.join(' '))
      }
    }
  } else if (mode === 'check') {
    await (await import('./check.mjs')).default({ run, send, shot, wait })
  } else await shot('desktop')
  if (errors.length) throw Error(errors.join('\n'))
} finally {
  await send('Browser.close').catch(() => browser.kill())
  clearTimeout(timer)
}
