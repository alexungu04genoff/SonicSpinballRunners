'use strict'
const TAU=Math.PI*2
const clamp=(v,a=0,b=1)=>Math.min(b,Math.max(a,v))
const mix=(a,b,u)=>a+(b-a)*u
function smooth(a,b,t){const p=clamp((t-a)/(b-a));return p*p*(3-2*p)}
const pulse=(t,start,duration)=>Math.sin(Math.PI*clamp((t-start)/duration))
const machines={}
function register(spec){machines[spec.id]=spec}

const paint={
 ink:'#142041',rubber:'#302c52',steel:'#5b74a1',chrome:'#c8e3f2',white:'#fffae5',
 blue:'#1853d9',red:'#f33535',pink:'#ff5687',mint:'#00ceb1',gold:'#ffbd11',
 lamp:'#fffcb3',amber:'#ff8920',cyan:'#58faff'
}
// Enamel, rim, insert, gasket and neutral response. Functional light keys stay stable.
const finishes={
 enamel:{}, pearl:{steel:'#7997b5',blue:'#ecf8ff',white:'#163975',red:'#ff482b',chrome:'#91b2c3',mint:'#1ab49e',gold:'#ffc738'},
 circuit:{ink:'#1a0e36',rubber:'#342453',blue:'#7135cc',red:'#ff256a',gold:'#ffda46',mint:'#57ffc7',steel:'#66458f',chrome:'#efbd79',white:'#fff3ee'},
 pit:{ink:'#191f32',rubber:'#302e36',blue:'#216389',red:'#fb591b',gold:'#ffdb35',steel:'#636572',white:'#fff3ce',mint:'#8ce247'}
}
const liveries={
 studio:[],green_hill:['165cdc','ffcb32','2ad791','172f44','fa432a'],
 casino_night:['4932b4','ffce42','aef456','211445','ff256e'],
 ice_cap:['1c518f','a2f6ff','3bcaef','142e52','ff604a'],
 aquarium_park:['145896','ffd48b','5be3db','0a3444','eb4644'],
 egg_fleet:['205080','ffc42e','7bdbd8','30343d','de3321'],
 rooftop_run:['0b808e','f4b655','54d0c0','332338','da383a'],
 amber_archive:['843c26','ffb739','d4ea77','281d37','fe6028'],
 chaos_island:['5543a3','ffe767','37eadf','161833','fc3f1e'],
 crazy_gadget:['2f31a9','ffc343','7df159','24194d','f83e80'],
 crisis_city:['33457d','ffdb63','3defd6','22192f','ff4619'],
 cryptic_castle:['692da2','ffc471','95f45e','251737','fd446f'],
 emerald_coast:['186cb9','ffc12e','38e9bf','0d2a4d','ff4632'],
 meridian_garden:['167888','ffe39a','9ad449','18374a','eb5340'],
 prism_foundry:['6630aa','ffbd67','00ffda','291f49','fc4168'],
 stardust_speedway:['2339be','ffcb45','49fcc2','181241','f52975'],
 tapestry_heights:['2852b1','ffcf70','6beaed','291d44','e82658']
}
const paletteCache=new Map()
function palette(zone,finish){
 const key=zone+'/'+finish
 if(paletteCache.has(key))return paletteCache.get(key)
 const set={...paint,...finishes[finish]}
 ;(liveries[zone]||[]).forEach((value,i)=>{
  const k=['blue','gold','mint','ink','red'][i]
  if(!finishes[finish]?.[k])set[k]='#'+value
 })
 paletteCache.set(key,set)
 return set
}
const identity=[1,0,0,0, 0,1,0,0, 0,0,1,0]
const unit=(x,y,z)=>{const s=Math.hypot(x,y,z)||1;return [x/s,y/s,z/s]}
function point(m,x,y,z){
 return [m[0]*x+m[1]*y+m[2]*z+m[3],m[4]*x+m[5]*y+m[6]*z+m[7],m[8]*x+m[9]*y+m[10]*z+m[11]]
}
function product(a,b){
 const r=[]
 for(let j=0;j<12;j+=4)for(let k=0;k<4;k++)
  r.push(a[j]*b[k]+a[j+1]*b[k+4]+a[j+2]*b[k+8]+(k===3?a[j+3]:0))
 return r
}
function orientation(x,y,z,rx,ry,rz,i=1,j=1,k=1){
 const a=Math.cos(rx),b=Math.sin(rx),c=Math.cos(ry),d=Math.sin(ry),e=Math.cos(rz),f=Math.sin(rz)
 return [i*e*c,j*(e*d*b-f*a),k*(e*d*a+f*b),x,
         i*f*c,j*(f*d*b+e*a),k*(f*d*a-e*b),y,-i*d,j*c*b,k*c*a,z]
}
const colorCache=new Map(), circles=new Map()
function arc(n,start=0,end=TAU){
 if(start===0&&end===TAU&&circles.has(n))return circles.get(n)
 const pts=Array.from({length:n+1},(_,i)=>[Math.cos(mix(start,end,i/n)),Math.sin(mix(start,end,i/n))])
 if(start===0&&end===TAU)circles.set(n,pts)
 return pts
}
const cross=(a,b,c)=>(b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
// Ear clipping keeps lightning strokes and stamped silhouettes concave.
function caps(points){
 const faces=[],ids=points.map((_,i)=>i)
 if(points.reduce((area,p,i)=>area+cross([0,0],p,points[(i+1)%points.length]),0)<0)ids.reverse()
 while(ids.length>2){
  let found=false
  for(let i=0;i<ids.length;i++){
   const j=ids[i],k=ids[(i+1)%ids.length],l=ids[(i+2)%ids.length],a=points[j],b=points[k],c=points[l]
   if(cross(a,b,c)<=0)continue
   if(ids.some(h=>h!==j&&h!==k&&h!==l&&cross(a,b,points[h])>=0&&cross(b,c,points[h])>=0&&cross(c,a,points[h])>=0))continue
   faces.push([j,k,l])
   ids.splice((i+1)%ids.length,1)
   found=true
   break
  }
  if(!found)break
 }
 return faces
}
class Press{
 constructor(){this.buffer=new Float32Array(131072);this.reset()}
 reset(zone='studio',finish='enamel'){
  this.m=identity
  this.palette=palette(zone,finish)
  this.count=0
  this.extra=0
  return this
 }
 get tris(){return this.count/21}
 group(x,y,z,rx,ry,rz,build,sx=1,sy=1,sz=1){
  const old=this.m
  this.m=product(old,orientation(x,y,z,rx,ry,rz,sx,sy,sz))
  build()
  this.m=old
 }
 color(key){
  const rgb=this.palette[key]||key
  const hash=rgb+(this.palette[key]?key:'')
  if(!colorCache.has(hash)){
   if(!/^#[\da-f]{6}$/i.test(rgb))throw Error('Unknown paint '+key)
   const n=parseInt(rgb.slice(1),16)
   const sheen={lamp:3,cyan:3,amber:3,chrome:2,steel:1.55,gold:1.3,ink:.35,rubber:.05}
   colorCache.set(hash,[(n>>16)/255,(n>>8&255)/255,(n&255)/255,sheen[key]??.84])
  }
  return colorCache.get(hash)
 }
 vertex(p,col){
  if(this.count+7>this.buffer.length){
   const next=new Float32Array(this.buffer.length*2)
   next.set(this.buffer)
   this.buffer=next
  }
  const b=this.buffer
  let i=this.count
  b[i++]=p[0];b[i++]=p[1];b[i++]=p[2]
  b[i++]=col[0];b[i++]=col[1];b[i++]=col[2];b[i++]=col[3]+this.extra
  this.count=i
 }
 face(a,b,c,col,d){
  this.vertex(a,col);this.vertex(b,col);this.vertex(c,col)
  if(d){this.vertex(a,col);this.vertex(c,col);this.vertex(d,col)}
 }
 tri(a,b,c,key){this.face(point(this.m,...a),point(this.m,...b),point(this.m,...c),this.color(key))}
 quad(a,b,c,d,key){this.face(point(this.m,...a),point(this.m,...b),point(this.m,...c),this.color(key),point(this.m,...d))}
 mesh(mesh,override){
  const col=this.color(override||mesh.rgb),pos=mesh.xyz,ix=mesh.indices
  for(let k=0;k<(ix?.length||pos.length/3);k++){
   const i=ix?.length?ix[k]:k,j=i*3
   const surface=!override&&mesh.uv&&window.ORIGINAL_ART?
    [mesh.uv[i*2],mesh.uv[i*2+1],mesh.mode,5+mesh.layer]:
    !override&&mesh.colors?.[i]?this.color(mesh.colors[i]):col
   this.vertex(point(this.m,pos[j],pos[j+1],pos[j+2]),surface)
  }
 }
 poly(x,y,z,pts,d,key){
  const col=this.color(key),top=[],bot=[]
  for(const [a,b] of pts){
   top.push(point(this.m,x+a,y+b,z+d*.5));bot.push(point(this.m,x+a,y+b,z-d*.5))
  }
  for(const [a,b,c] of caps(pts)){
   this.face(top[a],top[b],top[c],col)
   if(d)this.face(bot[c],bot[b],bot[a],col)
  }
  if(d)for(let i=0,j=pts.length-1;i<pts.length;j=i++)this.face(top[j],top[i],bot[i],col,bot[j])
 }
 box(x,y,z,w,h,d,key,cut=0){
  const a=w*.5,b=h*.5,k=Math.min(cut,a*.98,b*.98)
  this.poly(x,y,z,k>0?[[-a+k,-b],[a-k,-b],[a,-b+k],[a,b-k],[a-k,b],[-a+k,b],[-a,b-k],[-a,-b+k]]:[[-a,-b],[a,-b],[a,b],[-a,b]],d,key)
 }
 disc(x,y,z,r,d,key,n=12,rt=r){
  const col=this.color(key),uv=arc(n)
  let a,b,first,last
  for(let i=0;i<n;i++){
   const [u,v]=uv[i],c=point(this.m,x+u*r,y+v*r,z-d/2),e=point(this.m,x+u*rt,y+v*rt,z+d/2)
   if(!i){first=c;last=e}
   else{
    if(i>1){this.face(last,b,e,col);if(d)this.face(first,c,a,col)}
    if(d)this.face(a,b,e,col,c)
   }
   a=c;b=e
  }
  if(d)this.face(a,b,last,col,first)
 }
 ring(x,y,z,r,s,d,key,n=16,start=0,end=TAU){
  const col=this.color(key)
  let prev
  for(const [u,v] of arc(n,start,end)){
   const a=point(this.m,x+r*u,y+r*v,z-d/2),b=point(this.m,x+s*u,y+s*v,z-d/2)
   const c=point(this.m,x+s*u,y+s*v,z+d/2),e=point(this.m,x+r*u,y+r*v,z+d/2)
   if(prev){
    this.face(e,c,prev[2],col,prev[3])
    if(d){
     this.face(a,b,prev[1],col,prev[0]);this.face(b,c,prev[2],col,prev[1]);this.face(e,a,prev[0],col,prev[3])
    }
   }else if(d&&end-start<TAU)this.face(a,b,c,col,e)
   prev=[a,b,c,e]
  }
  if(d&&end-start<TAU)this.face(...prev.slice(0,3),col,prev[3])
 }
 rod(a,b,r,key,n=8){
  const x=b[0]-a[0],y=b[1]-a[1],z=b[2]-a[2],d=Math.hypot(x,y,z)
  this.group(a[0]+x/2,a[1]+y/2,a[2]+z/2,0,Math.atan2(Math.hypot(x,y),z),Math.atan2(y,x),()=>this.disc(0,0,0,r,d,key,n))
 }
 sphere(x,y,z,r,key,n=10){
  const col=this.color(key),s=Math.ceil(n/2)
  let prev
  for(let j=0;j<=s;j++){
   const t=Math.PI*(j/s-.5),w=r*Math.cos(t)
   const row=arc(n).map(([a,b])=>point(this.m,x+w*a,y+w*b,z+r*Math.sin(t)))
   if(j)for(let i=0;i<n;i++){
    if(j>1)this.face(prev[i],prev[i+1],row[i],col)
    if(j<s)this.face(row[i],prev[i+1],row[i+1],col)
   }
   prev=row
  }
 }
 star(x,y,z,r,d,key,tips=5,rot=0){
  this.poly(x,y,z,arc(2*tips,rot,rot+TAU).slice(1).map(([a,b],i)=>{
   const w=i%2?r:r*.46
   return [-b*w,a*w]
  }),d,key)
 }
 arrow(x,y,z,w,h,d,key,ang=0){
  this.group(x,y,z,0,0,ang,()=>this.poly(0,0,0,[[-w/2,-h/2],[0,0],[w/2,-h/2],[w/2,0],[0,h/2],[-w/2,0]],d,key))
 }
}
