// Local Chrome task for capture.mjs. No imports from the game or network access in Chrome.
import {readFileSync, writeFileSync} from 'node:fs'
const archive = new URL('../../../docs/art-review-20261219/', import.meta.url)
const report = new URL('../review/', import.meta.url)
const read = file => readFileSync(file, 'utf8')
const summary = JSON.parse(read(new URL('measurements.js', archive)).replace(/^const D = |;\s*$/g, ''))
const budget = JSON.parse(read(new URL('headroom.json', report)))

// Runs in proof.html. Sample texture patches on the same empty parts of the playfield
// in each matched First Try Smooth Decor frame. Decode just one Zone at a time.
async function sample(zone, files) {
  const width = 576, height = 400
  const canvas = document.createElement('canvas')
  const ctx = canvas.getContext('2d', {willReadFrequently:true})
  const lin = Array.from({length:256}, (_,i) => i <= 10 ? i/3294.6 : ((i/255+.055)/1.055)**2.4)
  const luminance = (p,i) => lin[p[i]]*.2126 + lin[p[i+1]]*.7152 + lin[p[i+2]]*.0722
  const patches = [[425,460],[490,700],[590,545],[804,256],[895,424],[790,625],[651,332],[380,233]]
  const backgrounds = []
  canvas.width = canvas.height = 32
  for (const data of files) {
    const img = new Image()
    img.src = 'data:image/webp;base64,' + data
    await img.decode()
    if (img.naturalWidth !== 1440 || img.naturalHeight !== 1000) throw Error('Capture size changed')
    backgrounds.push(patches.map(([x,y]) => {
      ctx.drawImage(img, x-16,y-16,32,32,0,0,32,32)
      const rgba = ctx.getImageData(0,0,32,32).data
      return Array.from({length:1024}, (_,i) => luminance(rgba, i*4)).sort((a,b) => a-b)[512]
    }))
  }
  canvas.width = width
  canvas.height = height
  const frame = ctx.createImageData(width, height)
  const pixels = frame.data
  const samples = []
  for (const spec of Object.values(machines)) {
    const id = spec.id
    for (let v = -1; v < spec.variants.length; v++) {
      for (const repel of (id === 'magnetic_field' ? [false,true] : [false])) {
        const opt = {spec, zone, finish:'enamel', field:true, ball:false, fx:'off', repel, zoom:1}
        const pose = id === 'enemy_hit' ? .47 : 0
        let cost = 0
        for (const t of Object.values(spec.stages)) {
          cost = Math.max(cost, compose(spec,v,t,opt).solid)
          if (!press.buffer.subarray(0,press.count).every(Number.isFinite)) throw Error(id + ' has nonfinite coordinates at ' + t)
        }
        const {solid} = compose(spec,v,pose,opt)
        if (!solid) throw Error('Missing ready pose for ' + id)
        render(width,height,spec.size,opt,solid,solid)
        gl.readPixels(0,0,width,height,gl.RGBA,gl.UNSIGNED_BYTE,pixels)
        const edges = []
        let clipped = false
        for (let i=3; i<pixels.length; i+=4) {
          if (pixels[i] < 250) continue
          const x = (i >> 2) % width
          if (!x || x === width-1 || i < width*4 || i >= pixels.length-width*4) {
            clipped = true
            continue
          }
          if (pixels[i-4] < 250 || pixels[i+4] < 250 || pixels[i-width*4] < 250 || pixels[i+width*4] < 250) {
            edges.push(luminance(pixels,i-3))
          }
        }
        if (!edges.length) throw Error('Empty silhouette for ' + id)
        const scores = backgrounds.map(patches => {
          let hits = 0
          for (const floor of patches) for (const pixel of edges) {
            if ((Math.max(floor,pixel)+.05) / (Math.min(floor,pixel)+.05) >= 2) hits++
          }
          return Math.round(1000*hits/(edges.length*patches.length))/10
        })
        samples.push({id:repel ? 'magnetic_repel' : id, variant:v<0?'current':spec.variants[v][0],
          first:v===0, cost:Math.max(cost,solid), edges:edges.length, clipped, scores})
      }
    }
    await new Promise(resolve => setTimeout(resolve, 2))
  }
  return samples
}

const mean = values => values.reduce((a,b) => a+b,0)/values.length
const write = (name,rows) => writeFileSync(new URL(name+'.csv',report), rows.map(r => r.join(',')).join('\n')+'\n')
export default async function({run}) {
  const camera = await run('followDistance(1.44)')
  if (Math.abs(camera-276.18945) > .01) throw Error('Check Prototype FOV and 1.3× follow framing')
  const scope = process.env.AUDIT_ZONES?.split(',') ?? summary.ids
  const reportRows = [['Zone','Look','Enabled','Mechanic','Design','Edge pixels','Percent at 2x','Clipped','Staged triangles']]
  const costRows = [['Zone','Act','Baked','Headroom','First choices estimate','Economy estimate','Heaviest estimate','Largest added cost']]
  const zoneRows = [['Zone','Looks','Range low','Range high','Mean','Weakest look','Weakest proposal','Baked peak','First choices peak','Economy peak','Heaviest peak']]
  for (const id of scope) {
    const zone = summary.zones[id]
    const {stale,totals} = budget.zones[id]
    const images = zone.variants.map(({key}) => {
      const state = summary.receipts[key].state
      if (state.camera_settings.zoom !== 1.3 || state.camera_fov !== 52) throw Error('Unmatched archive camera in ' + key)
      return readFileSync(new URL('media/zones/'+key+'.webp',archive)).toString('base64')
    })
    const samples = await run('('+sample.toString()+')('+JSON.stringify(id)+','+JSON.stringify(images)+')')
    const byId = Object.groupBy(samples, m => m.id)
    const peaks = []
    for (const [act,counts] of Object.entries(budget.inventory)) {
      const total = totals[act]
      let first = total, economy = total, heaviest = total, largest = 0, candidate = ''
      for (const [key,count] of Object.entries(counts)) {
        if (!byId[key]) continue
        const [current, ...candidates] = byId[key]
        const increase = count*(candidates[0].cost-current.cost)
        first += increase
        economy += count*(Math.min(...candidates.map(c => c.cost))-current.cost)
        heaviest += count*(Math.max(...candidates.map(c => c.cost))-current.cost)
        if (increase > largest) { largest = increase; candidate = key }
      }
      peaks.push({act,first,economy,heaviest})
      costRows.push([id,act,total,budget.limit-total,first,economy,heaviest,candidate])
    }
    if (stale) console.warn(id + ' has ' + stale + ' stale bakes')
    const proposals = samples.filter(s => s.first)
    const scores = zone.variants.map((look,i) => {
      for (const m of samples) reportRows.push([id,look.id,look.enabled,m.id,m.variant,m.edges,m.scores[i],m.clipped,m.cost])
      return {id:look.id, coverage:mean(proposals.map(m => m.scores[i]))}
    }).sort((a,b) => a.coverage-b.coverage)
    const weak = proposals.sort((a,b) => mean(a.scores)-mean(b.scores))[0]
    const row = [id,images.length,scores[0].coverage.toFixed(1),scores.at(-1).coverage.toFixed(1),
      mean(scores.map(s => s.coverage)).toFixed(1),scores[0].id,weak.id,Math.max(...Object.values(totals)),
      Math.max(...peaks.map(r => r.first)),Math.max(...peaks.map(r => r.economy)),Math.max(...peaks.map(r => r.heaviest))]
    zoneRows.push(row)
    console.log(row.join(' · '))
  }
  const prefix = scope.length === summary.ids.length ? '' : 'sample-'
  write(prefix+'appearance',reportRows)
  write(prefix+'budget',costRows)
  write(prefix+'zones',zoneRows)
  console.log(reportRows.length-1, 'appearance comparisons,',costRows.length-1,'Act estimates')
}
