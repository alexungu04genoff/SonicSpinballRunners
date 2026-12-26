'use strict'
;(()=>{
const sides=[-1,1],pi=Math.PI
function bolt(g,x,y,z,r){
 g.poly(x,y,z,[[-.55,.03],[.1,1],[.02,.27],[.65,.27],[-.2,-1],[-.03,.03]].map(([a,b])=>[a*r,b*r]),.35,'gold')
}
function digit(g,x,y,z,n,key){
 const glyphs=['','0010010','1011101','1011011']
 const segments=[[0,3.8,5,1.3],[-1.95,2,1.25,4],[1.95,2,1.25,4],[0,0,5,1.25],[-1.95,-2,1.25,4],[1.95,-2,1.25,4],[0,-3.8,5,1.3]]
 segments.forEach(([a,b,w,h],j)=>{
  if(glyphs[n][j]==='1')g.box(x+a-(n===1?1.95:0),y+b,z,w,h,.32,key)
 })
}
function cap(g,x,y,z,r,lit,key='gold'){
 g.disc(x,y,z,r,1.6,key,8,r*.85)
 g.disc(x,y,z+1,r*.59,.7,lit?'lamp':'ink',8)
}
function handle(g,x,y,z,turn,side){
 g.group(x,y,z,0,0,side*turn,()=>{
  g.rod([0,0,0],[side*6,7,0],1.2,'chrome',6)
  g.sphere(side*6,7,0,3.3,'red',8)
 })
}
const bars=[.4,.4+1/6,.4+2/6]
function chute(g,v,t,c){
 const r=c.radius,x=c.entry*(29-r),age=t-.4,release=pulse(t,.9,.29)
 const payout=t>=bars[2]&&age<.69
 const lit=t>=.9?0:bars.filter(b=>t>=b).length
 const body=['blue','red','ink','steel'][v]
 for(const s of sides){
  g.group(29*s,0,0,0,0,0,()=>{
   if(v===0){
    g.poly(0,0,3,[[-4,-26],[4,-23],[5,-15],[3,-10],[3,10],[5,18],[3,25],[-4,25]],6,'ink')
    g.box(0,0,6.1,7,44,2,body,2)
    for(const dy of [-1,1])g.box(0,dy*8.6,7.3,4,5,1,'chrome')
   }else if(v===1){
    g.box(0,0,3,7,52,6,'ink',3)
    g.box(0,0,7,5.1,49,3,'red',2)
    g.rod([0,22,10],[0,-22,10],1.25,'gold')
    for(const dy of [-1,1])g.sphere(0,dy*23,10,3.6,'gold',8)
   }else if(v===2){
    g.box(0,0,5,9,54,10,'red',2)
    g.box(0,0,10,7,51,2,'gold',2)
    g.box(0,0,11.3,5,46,2,'ink',1.8)
    for(let i=0;i<7;i++)g.disc(0,6*(i-3),12.5,1.65,1,payout||i%3===Math.floor(t*8)%3?'lamp':'amber',8)
    handle(g,2,0,6,-pulse(t,.38,.48)*1.8,s)
    g.disc(0,0,12,4.7,2.1,'red',10)
    g.disc(0,0,13.2,3.35,.8,'gold',10)
    bolt(g,0,0,13.9,3.25)
   }else{
    g.box(0,0,4,8,50,8,'ink',2.4)
    for(const dy of [-1,1])g.box(0,dy*22,9,9,9,3,'gold',2)
   }
  },s,1,1)
 }
 for(let i=0;i<3;i++){
  const y=17.4*(1-i),active=lit>i,hit=pulse(t,bars[i],[.155,.195,.13,.115][c.motion])
  const kick=smooth(bars[i],bars[i]+[.15,.095,.135,.11][c.motion],t)
  const hue=['mint','gold','red'][i],bright=active?(i===2?'lamp':'cyan'):hue
  g.group(0,y,0,0,0,0,()=>{
   g.rod([-29,0,4],[29,0,4],2,'steel')
   if(v===0){
    // A band of vulcanized rubber rolls under the Ball. Outer badges stay legible.
    g.group(0,0,5-hit*2,kick*pi,0,0,()=>{
     g.rod([-23,0,0],[23,0,0],6.6,active?'mint':'rubber',10)
     for(const a of [0,pi])g.group(0,0,0,a,0,0,()=>{
      g.box(0,0,6.52,28,5,.5,a?'white':hue,1.5)
      for(const s of sides)g.arrow(9*s,0,6.9,5,3.6,.37,'ink',pi)
      g.box(0,0,6.97,7,6,.45,'blue',1.5)
      digit(g,0,0,7.4,i+1,'white')
     })
    })
    for(const s of sides){
     g.rod([s*22,0,5],[s*26,0,5],7,'chrome',10)
     g.rod([s*18,0,5],[s*21,0,5],6.9,bright,10)
     cap(g,s*29,0,9,4.7,active)
    }
   }else if(v===1){
    const bounce=hit*5+release*(2-i)
    g.group(0,0,7-bounce,(.21-hit*.5)*(i===1?-1:1),0,0,()=>{
     g.poly(0,0,0,[[-25,3],[-17,6],[17,6],[25,3],[22,-3],[9,-4],[0,-8],[-9,-4],[-22,-3]],4,'ink')
     g.poly(0,0,2.4,[[-23,3],[-15,5],[15,5],[23,3],[20,-2],[9,-3],[0,-7],[-9,-3],[-20,-2]],1.8,bright)
     for(const s of sides)for(let k=0;k<2;k++)g.box(s*(12+5*k),1,3.59,2.25,5,1,'white')
     g.arrow(0,-.7,3.82,14,9,1,active?'blue':'ink',pi)
    })
    for(const s of sides){
     g.box(s*28,0,10,7,6,3,'blue',1.5)
     g.box(s*28,0,12,4,3.6,1,bright)
    }
   }else if(v===2){
    g.box(0,0,3,51,17,5,'ink',1.6)
    for(let j=-1;j<=1;j++){
     g.group(j*16,0,6,(kick*.5+hit*(.3+j*.15))*TAU,0,0,()=>{
      g.rod([-7.6,0,0],[7.6,0,0],7,active?'white':'chrome',8)
      for(const a of [0,pi])g.group(0,0,0,a,0,0,()=>{
       const suit=active?2:(j+i+1)%3
       g.box(0,0,6.74,13.4,8,.64,'white',1)
       if(suit===2)g.poly(0,0,7.23,[[-5,4],[-2,1],[0,4],[2,1],[5,4],[3.6,-3.3],[-3.6,-3.3]],.71,active?'red':'amber')
       if(suit===0)g.poly(0,0,7.3,[[-4,0],[0,4],[4,0],[0,-4]],.65,'blue')
       if(suit===1)g.star(0,0,7.38,4.5,.62,'red')
      })
     })
    }
   }else{
    for(const s of sides)g.group(s*(1.1+hit*7+release*12),0,5,0,0,0,()=>{
     g.poly(0,0,0,[[0,5],[23,5],[26,1],[24,-5],[6,-5],[0,-1]],6,body)
     g.poly(0,0,3.1,[[0,5],[21,5],[24,1],[21,-3],[6,-3],[0,0]],1.5,bright)
     for(let j=0;j<3;j++)g.group(7+j*5.2,.9,4,0,0,.4,()=>g.box(0,0,0,2.8,8,.5,'ink'))
     cap(g,28-(hit*7+release*12),0,10,4,active,'red')
    },s,1,1)
   }
  })
 }
 return {lit,ball:[x,age<0?17.4-age*115:age<.5?17.4-(lit-1)*17.4:-17.4-r-1-(age-.5)*100,23],
  hits:[...bars.flatMap((time,i)=>sides.map(s=>[time,27*s,(1-i)*17.4,14,'score',s<0?pi:0])),[.9,x,-21,16,'jackpot',-pi/2]]}
}
register({
 id:'score_chute',name:'Score Chute',group:'Scoring',size:74,duration:1.55,
 stages:{Idle:0,Approach:.31,'I · 25':.46,'II · 25':.63,'III · 25':.80,Release:.91,Recovery:1.08},
 audit:'Drop in from above to score. Three narrow sockets are hard to count on grass. Keep the open lane and make each step move. Three 25-point events at 0, ⅙ and ⅓ s. Release at ½ s preserves entry X and exits at 100 px/s.',
 variants:[
 ['ticker','Ticker Tape','Numbered rubber drums index half a turn. Twin bearing lamps punch out each beat, even on a dead-centre descent.'],
 ['marimba','Marimba','Three floating brass keys rock on long tie rods. The heaviest key recoils last, then all three hop on release.'],
 ['crown','Crown Mint','A tiny nine-reel prize press. Suits tumble into rows of red crowns as the two handles throw. The final row opens the payout.'],
 ['zip','Zip Strike','Split safety jaws kick out in pairs. A closing diagonal stripe makes the return stroke visible without a lamp chase.']
 ],draw:chute
})

function spinner(g,v,t,c){
 const dt=Math.max(0,t-.4),n=[5,4,3][c.motion],turns=5*(1-Math.pow(1-clamp(dt/1.52),n)),spin=turns*TAU
 const speed=1-smooth(.4,1.45,t)
 for(const s of sides){
  const x=s*20
  g.box(x,0,1.5,9,14,3,'ink',2)
  g.group(x,0,0,0,0,pi/2,()=>{
   g.poly(0,0,9,[[-6,-8],[6,-8],[3.2,7],[-3.2,7]],3.8,'blue')
  })
  g.box(x,0,10,4.2,7,15,'blue',1.5)
  g.box(x,0,16,6.8,9,6,'red',2)
  for(const z of [5,11])g.box(x,0,z,5,7.5,2,'chrome')
  g.rod([x-s*2,0,17],[x+s*4.4,0,17],4.7,'gold',10)
  g.rod([x+s*4.3,0,17],[x+s*5.5,0,17],3.1,'ink')
 }
 g.rod([-20,0,17],[20,0,17],1.4,'chrome')
 g.group(0,0,17,spin,0,0,()=>{
  if(v===0){
   g.poly(0,0,0,[[-16,-4],[-9,-7],[-4,-7],[0,-10],[4,-7],[9,-7],[16,-4],[13,0],[16,5],[10,5],[6,8],[-6,8],[-10,5],[-16,5],[-13,0]],3.2,'red')
   for(const a of [0,pi])g.group(0,0,0,a,0,0,()=>{
    for(const s of sides)g.group(0,0,0,0,0,0,()=>{
     g.poly(0,0,1.86,[[3,3],[14,4],[10,.6],[12,-1],[4,-4]],.6,'white')
    },s,1,1)
    g.disc(0,0,2.1,7.8,1,'gold',10)
    g.disc(0,0,2.87,6.5,.7,'blue',10)
    bolt(g,0,0,3.56,6)
   })
  }else if(v===1){
   g.rod([-15,0,0],[15,0,0],9,'blue',6)
   for(const s of sides)g.rod([s*12,0,0],[s*15.3,0,0],9.2,'gold',6)
   for(let i=0;i<6;i++)g.group(0,0,0,pi/6+i*pi/3,0,0,()=>{
    g.box(0,0,7.86,22.5,8.5,.41,i%2?'red':'mint',1.5)
    for(const s of [-1,0,1])g.poly(s*6.8,0,8.29,[[-2.8,0],[0,3.25],[2.8,0],[0,-3.25]],.54,i%2?'white':'ink')
   })
  }else{
   for(let i=0;i<4;i++)g.group(0,0,0,pi*.5*i,0,0,()=>{
    g.poly(0,0,0,[[-15,1],[15,1],[13,8],[6,11],[-13,8]],1.6,i%2?'gold':'blue')
    for(let j=-1;j<=1;j++)g.arrow(j*7,5,1,6,5,.6,i%2?'red':'white',-pi/2)
    g.rod([-13,8,-.25],[12,8,-.25],1,'red',6)
   })
  }
 })
 for(let i=0;i<10;i++)g.box((i-4.5)*3.2,-1,1,2.6,4,1.1,i<Math.floor(turns*2)?'cyan':'steel')
 const hits=[[.4,0,0,16,'impact',pi/2]]
 for(let j=1;j<=10;j++)hits.push([.4+1.52*(1-(1-j/10)**(1/n)),j*3.2-17.6,0,13,j===10?'complete':'score',pi/2])
 return {ball:[-5,(t-.4)*123,10],hits,spin,speed}
}
register({id:'spinner',name:'Spinner',group:'Scoring',size:51,duration:2.55,stages:{Idle:0,Entry:.37,Spin:.49,Coast:1.13,Goal:1.95,Settle:2.35},
 audit:'Cross the axle to spin. The little diamond vanishes edge-on. Double-sided devices show rotation while ten floor inserts count half-turns toward the optional goal.',
 variants:[['wing','Thunderwing','A winged medallion suspended between tool-red journals. The struck coin spins in open air.'],['dice','High Roller','Six alternating dice faces flash over gold end bands. A slower coast keeps the dots readable.'],['impeller','Paddle Pop','A four-bladed paddle wheel with rim bars and opposing bright scoops. The edge never disappears.']],draw:spinner})
})()
