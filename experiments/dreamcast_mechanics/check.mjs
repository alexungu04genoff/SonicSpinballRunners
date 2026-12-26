// Run with Node 22+. Exercise the same classic scripts as index.html without creating a GPU context.
import { readFileSync, mkdirSync, writeFileSync } from 'node:fs'
import { createContext, runInContext } from 'node:vm'
import assert from 'node:assert/strict'

const root = new URL('.', import.meta.url)
const vm = createContext({window:{}, Math, Number, Object, Array})
const js = (source, filename) => runInContext(source, vm, {filename})
const load = name => js(readFileSync(new URL(name,root),'utf8'),name)
load('factory.js')
js(`
  const press = new Press()
  const addMachine = register
  register = spec => {
    if (machines[spec.id]) throw Error('Duplicate mechanic ' + spec.id)
    addMachine(spec)
  }
`, 'bench')
for (const name of ['scoring.js','playfield.js','transit.js','originals/meshes.js','originals/replay.js','effects.js']) load(name)
const {machines,compose,press,fxNames,intensities} = js('({machines,compose,press,fxNames,intensities})', 'workshop')
const major = new Set('score_chute left_flipper right_flipper aux_flipper round_bumper triangle_bumper spring launch_tube spinner drop_target_bank dash_panel magnetic_field teleporter goal'.split(' '))
const roster = 'moving_bumper slingshot switch_target wall_switch lane_barrier lane_indicator diverter one_way_gate elevated_rail covered_tube terrain_ramp sonic_loop ring ring_link bonus_rack spawn enemy_hit'
const symbol = /^[a-z][a-z0-9_-]*$/
const effects = new Set('impact speed score charge complete danger pull push recover jackpot warp'.split(' '))
const palette = ['studio','green_hill','casino_night','ice_cap']
const finish = ['enamel','pearl','circuit','pit']
const kits = Object.keys(fxNames)
const report = {
  basis:'Sampled peaks in staged WebGL replays. Counts describe a single pane, excluding the two-triangle shadow receiver. Draw calls include shadow, model, receiver and optional Ball passes.',
  poses:0, models:0, combinations:0, mechanics:{}
}
const close = (actual,expected,where) => assert(Math.abs(actual-expected)<1e-8, where+' expected '+expected+', got '+actual)

// pinball_mechanics.gd, _advance_chute. The fixture has a clear exit, width 58 and Ball radius 7.
const beats = [.4, .4+1/6, .4+2/6]
function checkChute(t,ev,entry,where) {
  const count = t>=.9?0:beats.filter(beat=>t>=beat).length
  assert.equal(ev.lit,count,where+' lit bars')
  close(ev.ball[0],entry*22,where+' entry X')
  if (count) close(ev.ball[1],(2-count)*17.4,where+' captured Y')
  if (t>=.9) close(ev.ball[1],-25.4-(t-.9)*100,where+' exit Y')
  const times = new Set(ev.hits.filter(hit=>hit[4]==='score').map(hit=>hit[0]))
  assert.deepEqual([...times],beats,where+' score accents')
  assert.equal(ev.hits.filter(hit=>hit[4]==='jackpot'&&hit[0]===.9).length,1,where+' release')
}

for (const id of [...major,...roster.split(' ')]) assert(machines[id], 'Missing mechanic '+id)
for (const spec of Object.values(machines)) {
  const {id,variants,size,duration,stages,name,group,audit} = spec
  assert(symbol.test(id) && name && group && audit && size>0 && duration>0, 'Invalid record '+id)
  assert(variants.length >= (major.has(id)?3:1), 'Missing designs for '+id)
  assert(vm.window.ORIGINALS[id]?.length, 'Missing current meshes for '+id)
  const marks = Object.values(stages)
  assert(marks.length>=2 && marks.every((t,i)=>t>=0 && t<=duration && (!i||t>=marks[i-1])), 'Invalid stages '+id)
  const designs = report.mechanics[id] = {}
  for (const [v,[slug,title,description]] of [['current','Current','Godot meshes'],...variants].map((row,i)=>[i-1,row])) {
    const key = id+'/'+slug
    assert(symbol.test(slug) && title && description && !designs[slug], 'Invalid or duplicate design '+key)
    const peaks = designs[slug] = {model:0,fx:0,total:0,calls:0}
    report.models++
    const options = id==='score_chute' ? [{entry:-1},{entry:0},{entry:1}] :
      id==='magnetic_field' ? [{repel:false},{repel:true}] : [{}]
    // The current mesh keeps its native motion. Every new assembly accepts every motion in its family.
    for (const motion of v===-1?[0]:variants.keys()) {
      report.combinations++
      for (const setting of options) {
        const times = new Set([0,...marks,duration])
        if (id==='score_chute') for (const t of [...beats,.9]) {
          times.add(t-1e-6)
          times.add(t)
        }
        let first = true
        for (const t of times) {
          const index = report.poses++ % 4
          const where = key+' at '+t+' s, motion '+motion
          const opt = {zone:palette[index], finish:finish[index], motion, ball:true,
            power:index===1?.05:1, fx:kits[index], intensity:intensities[index%3], combo:index+1, ...setting}
          const {ev,solid,ballStart,total,calls} = compose(spec,v,t,opt)
          assert([solid,ballStart,total,calls].every(Number.isInteger) && solid>=0 && solid<=ballStart && ballStart<=total, where)
          assert(press.buffer.subarray(0,press.count).every(Number.isFinite),where+' nonfinite mesh')
          assert(!ev.ball || (ev.ball.length>=3 && ev.ball.every(Number.isFinite)),where+' invalid Ball')
          for (const [at,x,y,z,type,aim=0] of ev.hits||[]) {
            assert(at>=0 && at<=duration && [at,x,y,z,aim].every(Number.isFinite) && effects.has(type),where+' invalid event '+type)
            if (first) times.add(Math.min(at+.07,duration))
          }
          if (id==='score_chute') checkChute(t,ev,setting.entry,where)
          peaks.model = Math.max(peaks.model,solid)
          peaks.fx = Math.max(peaks.fx,ballStart-solid)
          peaks.total = Math.max(peaks.total,total)
          peaks.calls = Math.max(peaks.calls,calls)
          first=false
        }
      }
    }
    assert(peaks.model>0,'No visible geometry for '+key)
  }
}
mkdirSync(new URL('review/',root),{recursive:true})
writeFileSync(new URL('review/costs.json',root),JSON.stringify(report,null,2)+'\n')
console.log(Object.keys(report.mechanics).length+' mechanics, '+report.models+' models including current, '+
  report.combinations+' model and motion combinations, '+report.poses+' poses checked. Wrote review/costs.json.')
