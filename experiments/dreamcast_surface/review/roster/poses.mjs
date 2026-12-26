// Sample the browser's exact geometry in memory. All intermediate poses stay in review/.
import {readFileSync,writeFileSync,mkdirSync} from 'node:fs'
import {createContext,runInContext} from 'node:vm'
const root=new URL('../../../dreamcast_mechanics/',import.meta.url),out=new URL('scratch/',import.meta.url)
mkdirSync(out,{recursive:true})
const ctx=createContext({window:{},Math,Number,Object,Array})
for(const file of ['factory.js','scoring.js','playfield.js','transit.js','originals/meshes.js','originals/replay.js','effects.js'])
 runInContext(readFileSync(new URL(file,root),'utf8'),ctx,{filename:file})
const {press,compose,machines}=runInContext('const press=new Press();({press,compose,machines})',ctx)
const art=ctx.window.ORIGINAL_ART
writeFileSync(new URL('routes.rgba',out),Buffer.from(art.pixels,'base64'))
writeFileSync(new URL('machines.js',import.meta.url),'const machines='+JSON.stringify(machines)+'\n')
const bounds=new Map()
const poses=[]
const action={
 score_chute:.795,spinner:.524,drop_target_bank:1.123,switch_target:.70,wall_switch:.481,
 lane_barrier:1.64,lane_indicator:1.64,diverter:.36,one_way_gate:.567,enemy_hit:.482,
 left_flipper:.47,right_flipper:.47,aux_flipper:.47,round_bumper:.48,triangle_bumper:.48,spring:.477,
 moving_bumper:.476,slingshot:.478,launch_tube:1.457,spawn:.39,dash_panel:.51,magnetic_field:.83,
 teleporter:.685,ring:.636,ring_link:.79,bonus_rack:1.13,goal:1.975,
 elevated_rail:.463,terrain_ramp:1.14,covered_tube:1.56,sonic_loop:.88
}
const ids=process.argv.slice(2)
for(const m of Object.values(machines)){
 const id=m.id
 if(ids.length&&!ids.includes(id))continue
 if(!(id in action))throw Error('Missing interaction pose '+id)
 for(let v=-1;v<m.variants.length;v++){
  const slug=v<0?'current':m.variants[v][0]
  for(const zone of ['studio','green_hill','casino_night','ice_cap']){
   const studio=zone==='studio',time=studio?({enemy_hit:.5,launch_tube:1.24,covered_tube:1.24})[id]??0:action[id]
   let yaw=studio?-.34:-.14,tilt=studio?-.67:-.56
   if(id==='sonic_loop'){tilt=-1.05;yaw=-.29}
   if(id==='wall_switch'||id==='drop_target_bank'||id==='spring')tilt=-.89
   if(id==='teleporter'||id.endsWith('flipper'))yaw=-.08
   if(id==='launch_tube'||id==='covered_tube')yaw=-.64
   const stats=compose(m,v,time,{spec:m,zone,finish:'enamel',power:1,motion:0,entry:.55,combo:2,
    ball:!studio||id==='spawn',fx:studio?'off':'burst',intensity:'Arcade',tilt,yaw})
   const stem=[id,slug,zone].join('-')
   const data=press.buffer.subarray(0,press.count)
   if(!data.length||!data.every(Number.isFinite))throw Error('Empty or invalid geometry '+stem)
   // Fit the union in camera space. Studio and staged comparisons each keep one common lens.
   const group=id+(studio?'/studio':'/action')
   const ext= bounds.get(group)||[Infinity,Infinity,-Infinity,-Infinity]
   const c=Math.cos(yaw),s=Math.sin(yaw),a=Math.cos(tilt),b=Math.sin(tilt)
   for(let j=0;j<data.length;j+=7){
    const x=data[j],y=data[j+1],z=data[j+2]
    const u=c*x-s*y,v=a*(s*x+c*y)-b*z
    ext[0]=Math.min(ext[0],u);ext[1]=Math.min(ext[1],v)
    ext[2]=Math.max(ext[2],u);ext[3]=Math.max(ext[3],v)
   }
   bounds.set(group,ext)
   writeFileSync(new URL(stem+'.bin',out),data)
   poses.push({id,slug,zone,time,yaw,tilt,size:m.size,tris:stats.solid,fx:stats.ballStart-stats.solid,ball:stats.total-stats.ballStart,file:stem+'.webp',bounds:ext})
  }
 }
}
if(!poses.length)throw Error('No matching IDs')
writeFileSync(new URL('poses.json',out),JSON.stringify({side:art.side,poses}))
console.log('Prepared '+poses.length+' Godot frames.')
