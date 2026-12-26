'use strict'
// A short deterministic vocabulary. Rewind and side-by-side panes sample identical bursts.
const fxNames={cut:'Cut paper',burst:'Prize sparks',orbit:'Slip rings',off:'None'}
const intensities=['Classic','Arcade','Overdrive']
function accent(g,event,t,c){
 const [at,x,y,z,type,aim]=event
 const level=Math.max(0,intensities.indexOf(c.intensity))
 const prize=['complete','jackpot'].includes(type),wind=['pull','push','charge','warp'].includes(type)
 const dt=t-at,d=prize?.48:wind?.34:type==='score'?.195:.245
 if(dt<0||dt>=d||c.fx==='off')return
 const p=dt/d,life=Math.sin(Math.PI*Math.sqrt(p)),u=1-(1-p)**3
 const strength=(.76+.18*level)*(1+.055*(clamp(c.combo,1,4)-1))
 const radius=(prize?27:type==='score'?10:wind?19:15)*strength
 const count=(prize?7:type==='score'?3:4)+level*2
 const ink=({impact:'gold',speed:'cyan',score:'gold',charge:'amber',complete:'mint',danger:'red',
  pull:'cyan',push:'pink',recover:'mint',jackpot:'gold',warp:'pink'})[type]||'gold'
 const spread=aim==null||prize||wind?TAU:type==='speed'?.78:2.6
 const flow=type==='pull'||type==='charge'?1-u:u
 const r=radius*(.37+flow*.67)
 const spin=wind?p*2:0
 g.group(x,y,z,0,0,(aim??0)+spin,()=>{
  if(wind||prize||c.fx==='orbit'){
   for(let j=0;j<3;j++){
    const a=TAU*j/3
    g.ring(0,0,.2,r,Math.max(0,r-life*(1+level*.38)),0,j===1?'lamp':ink,6,a,a+1.53)
   }
  }
  for(let i=0;i<count;i++){
   const a=spread*((i+.5)/count-.5),f=(i*17%7)/7
   const color=i%3===0?'lamp':prize&&i%3===2?'pink':ink
   g.group(0,0,prize?14*p*(1-p)+i%3:.8,0,0,a,()=>{
    const dist=r*(.78+f*.42),long=(type==='speed'?10:prize?6:5)*(1+f)*life*strength
    if(wind){
     g.arrow(dist,0,0,5*life,4*life,0,color,flow===u?-Math.PI/2:Math.PI/2)
    }else if(c.fx==='cut'||(prize&&i%2===0)){
     g.star(dist,0,0,long*.55,0,color,prize?5:4,p*2+i)
    }else if(c.fx==='orbit'&&type!=='speed'){
     g.disc(dist,0,0,life*(.9+f),0,color,6)
    }else{
     const h=(type==='speed'?.72:1.55)*life
     g.poly(dist,0,0,[[-long*.52,0],[0,h],[long*.75,0],[0,-h]],0,color)
    }
   })
  }
 })
}
function showBall(g,[x,y,z,scale=1],t){
 if(!Number.isFinite(x+y+z+scale)||scale<=.001)return
 g.group(x,y,z,0,0,0,()=>{
  g.sphere(0,0,0,7,'ink',16)
  g.sphere(0,0,.45,6.84,'#2184ff',16)
  g.group(0,0,.45,t*6,-.46,.6,()=>{
   for(let i=0;i<2;i++){
    g.ring(0,0,0,7.06,6.5,2.38,'white',12,i*Math.PI,i*Math.PI+2.58)
    g.ring(0,0,0,7.2,6.8,1.18,'red',12,i*Math.PI,i*Math.PI+1.89)
   }
  })
  g.sphere(-2.2,-2.1,6.51,1.48,'lamp',8)
  g.sphere(-.05,-2.15,7.15,.59,'white',6)
 },scale,scale,scale)
}
const dummy=new Proxy({}, {get:(_,key)=>key==='group'?((x,y,z,a,b,c,fn)=>fn()):()=>{}})
function compose(m,v,t,opt){
 const c={radius:7,power:1,entry:.41,combo:1,tilt:-.58,yaw:-.29,...opt,spec:m}
 c.motion=clamp(c.motion??v,0,m.variants.length-1)
 const g=press.reset(c.zone,v<0?'enamel':c.finish)
 const ev=m.draw(v<0?dummy:g,Math.max(v,0),t,c)||{}
 if(v<0)drawOriginal(g,m.id,t,c,ev)
 const solid=g.tris
 if(v>=0&&c.fx&&c.fx!=='off')for(const hit of ev.hits||[])accent(g,hit,t,c)
 const ballStart=g.tris
 if(c.ball&&ev.ball)showBall(g,ev.ball,t)
 return {solid,ballStart,total:g.tris,calls:3+Number(g.tris>ballStart),ev}
}
