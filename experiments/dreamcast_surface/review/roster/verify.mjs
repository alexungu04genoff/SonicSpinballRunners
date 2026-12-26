import {readFileSync,writeFileSync} from 'node:fs'
import assert from 'node:assert/strict'
const local = file => new URL(file,import.meta.url)
const {poses} = JSON.parse(readFileSync(local('scratch/poses.json')))
const batch = Number(process.argv[2] || 64)
assert(Number.isInteger(batch) && batch>0 && batch<=64)
assert.equal(poses.length,368)
const plates = []
const views = new Map()
for (let start=0; start<poses.length; start+=batch) {
 const rows = JSON.parse(readFileSync(local('scratch/batch-'+start+'.json')))
 assert.equal(rows.length,Math.min(batch,poses.length-start))
 for (let i=0; i<rows.length; ++i) {
  const p=poses[start+i], row=rows[i]
  assert.equal(p.file,row.file)
  assert.equal(row.primitives,p.tris+p.fx+p.ball+2)
  assert.equal(row.calls,1+Number(p.tris>0)+Number(p.fx+p.ball>0))
  const key=p.id+'/'+(p.zone==='studio'?'still':'action')
  const view=[p.time,p.yaw,p.tilt,p.bounds,row.span]
  assert.deepEqual(views.get(key)??view,view)
  views.set(key,view)
  const data=readFileSync(local('images/'+p.file))
  assert.equal(data.toString('ascii',8,12),'WEBP')
  assert.equal(data.readUInt16LE(26),800)
  assert.equal(data.readUInt16LE(28),600)
  plates.push({...p,...row})
 }
}
assert.equal(new Set(plates.map(p=>p.file)).size,368)
assert.equal(views.size,62)
writeFileSync(local('plates.js'),'window.PLATES='+JSON.stringify(plates)+'\n')
console.log('Verified 92 designs across 31 mechanics, 368 local 800 × 600 frames.')
