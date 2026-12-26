// Freeze a neutral, unlit pose. Positions and triangle order pass through unchanged.
// Reading the shared checkout is optional after the first snapshot.
import {readFileSync,writeFileSync,mkdirSync} from 'node:fs'
import {createContext,runInContext} from 'node:vm'
import assert from 'node:assert/strict'
const dir=new URL('assets/',import.meta.url)
const refresh=process.argv.includes('--refresh')
if(refresh)mkdirSync(dir,{recursive:true})
function snapshot(name,data){
 const file=new URL(name,dir)
 if(refresh)writeFileSync(file,data)
 else assert.ok(readFileSync(file).equals(Buffer.from(data)),name+' differs from the frozen Factory snapshot')
}
const ctx=createContext({Math,Number,Object,Array})
for(const name of ['factory','playfield','scoring']){
 const source=readFileSync(new URL('../dreamcast_mechanics/'+name+'.js',import.meta.url),'utf8')
 runInContext(source,ctx,{filename:name+'.js'})
}
const {press,machines,paint}=runInContext('({press:new Press(),machines,paint})',ctx)
const kit={sunburst:'round_bumper',jump:'spring',relay:'left_flipper',ticker:'score_chute'}
const slots=['ink','rubber','steel','chrome','white','blue','red','mint','gold']
const clamp=v=>Math.min(1,Math.max(0,v))
const sub=(a,b)=>a.map((v,i)=>v-b[i])
function norm([a,b,c]){
 const [x,y,z]=sub(b,a),[u,v,w]=sub(c,a)
 const n=[y*w-z*v,z*u-x*w,x*v-y*u]
 const d=Math.hypot(...n)||1
 return n.map(f=>f/d)
}
const pi=Math.PI
function local(id,[x,y,z]){
 if(id==='relay')return [(x+24.375)*Math.cos(.32)-y*Math.sin(.32),(x+24.375)*Math.sin(.32)+y*Math.cos(.32),z]
 if(id==='jump'&&z>13)return [x,((y-2)*Math.cos(.14)-(z-19.25)*Math.sin(.14))/.76,(y-2)*Math.sin(.14)+(z-19.25)*Math.cos(.14)+19.25]
 return [x,y,z]
}
// Each face keeps its paint role. Curled strips split at a shared facet, so
// adjacent triangles on opposite sides of a wrap never sample through the seam.
function chart(id,key,tri){
 const wire=id==='jump'&&['chrome','steel'].includes(key)
 const points=wire?tri:tri.map(p=>local(id,p))
 const [x,y,z]=points[0].map((_,k)=>points.reduce((s,p)=>s+p[k]/3,0))
 const up=Math.abs(norm(points)[2])>.75
 const strip=(u,v,k=key)=>{
  const j=slots.indexOf(k)
  assert(j>=0,'Unknown paint slot '+k)
  return [128*(j%2)+3+122*clamp(u),128+25*Math.floor(j/2)+3+19*clamp(v)]
 }
 const circle=(a,b,r,second=false)=>[(second?192:64)+58*a/r,64-58*b/r]
 const wrap=(a,b,center)=>{
  let angle=Math.atan2(b,a)
  if(center<-pi/2&&angle>pi/2)angle-=2*pi
  if(center>pi/2&&angle< -pi/2)angle+=2*pi
  return .5+angle/(2*pi)
 }
 return points.map(([a,b,h])=>{
  if(id==='relay'){
   const t=(a+2.6)/54
   const band=(k)=>[4+248*clamp(t),k*32+4+24*clamp(.5-b/5)]
   if(up&&z>4.5&&z<6.97){
    if(key==='white')return band(0)
    if(key==='blue')return band(1)
    if(key==='red'&&x<46)return band(2)
   }
   if((key==='ink'||key==='red'||key==='white')&&z<5.68&&!up)
    return strip(t,1-clamp((h-(key==='white'?3.42:key==='red'?3:.1))/(key==='white'?2.29:key==='red'?.48:2.99)))
   const q=x>24?a-48.75:a
   if(key==='red'&&!up&&z>5.5)return strip(t,.84)
   if(z>6&&up&&key==='red')return [162+q*7,112-b*7]
   if(z>6.36&&up&&Math.hypot(x,y)<2.9&&key==='ink')return [31+9*q,112-9*b]
   return strip(.5+q/5.15,.5-b/5.15)
  }
  if(id==='ticker'){
   const j=Math.round(1-y/17.4),dy=b-17.4*(1-j)
   const ax=Math.abs(a),cx=Math.abs(x)
   if(key==='blue'&&cx<6&&z>10)return [193+53*clamp((a+3.5)/7),48+9*clamp(.5-dy/6)]
   if(key==='rubber')return [4+248*clamp((a+23)/46),4+38*clamp(.5-dy/13.2)]
   if(cx>24.9&&z>8.5&&up&&(key==='ink'||key==='gold')){
    const u=ax-29
    if(key==='ink')return [224+dy*8.6,94-u*8.6]
    return strip(.5+dy/9.5,.5+u/9.5)
   }
   if(cx>16&&cx<26&&['red','mint','gold','chrome'].includes(key))
    return strip(clamp(.5+dy/14),1-(ax-(key==='chrome'?22:18))/(key==='chrome'?4:3))
   if(up&&z>11.1&&['mint','red','gold'].includes(key))
    return [4+179*clamp((a+14)/28),49+26*j+18*clamp(.5-dy/5)]
   if(cx<18&&z>10.9)return strip(.5+a/30,.5-dy/9)
   return strip((b+26)/52,.5-(ax-29)/10)
  }
  const jump=id==='jump',foot=jump&&z<5
  const r=Math.hypot(a,b+(foot?5:0)),center=Math.atan2(y+(foot?5:0),x)
  const onTop=jump?z>22.95:z>15.5
  if(onTop&&key==='blue'&&up)return circle(a,b,jump?14:11.66)
  if(onTop&&up&&(key==='white'||(key==='gold'&&z>(jump?23.67:17.65)))&&Math.hypot(x,y)<14)
   return circle(a,b,jump?13.6:11,true)
  const u=wrap(a,b+(foot?5:0),center)
  if(foot&&key==='blue')return strip(u,(4.35-h)/2.35)
  // Three stamped fins reuse a single brushed strip. The cap's red insert
  // has its own swatch so the painted rim never crosses the raised lip.
  if(!jump&&key==='gold'&&points.some(p=>Math.abs(p[2]-16.86)<.002||Math.abs(p[2]-15.36)<.002)){
   const ang=.18+Math.round((center-1.22-.18)/(2*pi/3))*2*pi/3
   const lx=a*Math.cos(ang)+b*Math.sin(ang)
   const ly=-a*Math.sin(ang)+b*Math.cos(ang)
   return [131+91*clamp((lx+6.12)/19.43),231+21*clamp((15.37-ly)/10.91)]
  }
  if(!jump&&key==='red'&&z>16.7)return [231+20*clamp((a+16)/32),232+19*clamp(.5-b/32)]
  if(wire){
   const turn=(Math.atan2(y+5,x)+2*pi)%(2*pi)
   const f=Math.atan2(b+5,a)
   const q=f+Math.round((turn-f)/(pi*2))*pi*2
   const out=Math.hypot(a,b+5)-8.7
   const top=(h-4.5)/13.65*2.25-q/(2*pi)
   const side=top-Math.round(top)
   return strip(q/(pi*2),.54-side*2.56-out*.037)
  }
  if(key==='red'){
   const face=Math.round(center/(pi/6))
   const t=(face%4+4)%4
   const angle=Math.atan2(b,a)-face*pi/6
   const faceU=(t+.5+Math.atan2(Math.sin(angle),Math.cos(angle))/(pi/6))/4
   if(!jump&&z<11.1)return strip(faceU,1-(h-5.7)/4.85)
   if(!jump)return strip(faceU,1-(h-11.1)/4)
   if(z<17.78)return strip(faceU,1)
   if(z>21.36)return strip(faceU,0)
   return strip(faceU,1-(h-17.78)/3.57)
  }
  if(key==='gold'&&r>7){
   if(jump&&z<9)return strip(u,(r-8.5)/4.4)
   return strip(u,(r-(jump?14.1:12))/(jump?5.5:6.2))
  }
  if(key==='ink'||key==='rubber')return strip(u,(Math.round(z*2)*.5-h+2)/4)
  return strip(.5+a/40,.5-b/40)
 })
}
const assets={}
for(const [id,machine] of Object.entries(kit)){
 const m=machines[machine],variant=m.variants.findIndex(([k])=>k===id)
 assert(variant>=0)
 press.reset('studio','enamel')
 m.draw(press,variant,0,{motion:variant,radius:7,power:1,zone:'studio',entry:0})
 const model=press.buffer.slice(0,press.count)
 const out=[]
 for(let i=0;i<model.length;i+=21){
  const tri=[0,7,14].map(k=>Array.from(model.subarray(i+k,i+k+3)))
  const col='#'+Array.from(model.subarray(i+3,i+6),x=>Math.round(x*255).toString(16).padStart(2,'0')).join('')
  const key=Object.keys(paint).find(k=>paint[k]===col)
  const n=norm(tri),uv=chart(id,key,tri)
  tri.forEach((p,j)=>out.push(...p,...uv[j].map(v=>v/256),...n,model[i+6]/2))
 }
 const floats=Float32Array.from(out)
 assert(floats.every(Number.isFinite))
 for(let i=0;i<floats.length/9;i++){
  for(let k=0;k<3;k++)assert.equal(floats[i*9+k],model[i*7+k])
  for(let k=3;k<5;k++)assert(floats[i*9+k]>=0&&floats[i*9+k]<=1,'Invalid UV at '+id+' '+i)
 }
 console.log(id,press.tris+' triangles, all positions identical')
 const bytes=Buffer.from(floats.buffer)
 snapshot(id+'.bin',bytes)
 assets[id]=bytes.toString('base64')
}
snapshot('geometry.js','// Generated by unwrap.mjs for file:// use.\nconst geometry='+JSON.stringify(assets)+'\n')
