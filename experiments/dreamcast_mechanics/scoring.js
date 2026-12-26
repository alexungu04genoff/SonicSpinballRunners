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

// Table switches, targets and earned routes.
;(()=>{
const sides=[-1,1],pi=Math.PI
const times=[.4,.74,1.08,1.42,1.76]
function target(g,v,lit,fall,flash,i){
 const hue=['red','blue','mint','red','blue'][i],flag=lit?'lamp':'steel'
 g.box(0,0,.5,28,15,2,'ink',2.4)
 g.box(0,-6,2.1,22,3,1.2,lit?'gold':'chrome')
 g.box(0,-6,3,14,2.3,.8,lit?'cyan':'ink')
 if(fall>.999)return
 const tilt=v===2?-.58+fall*.67:-.44
 g.group(0,fall*1.6,2.4,tilt,0,0,()=>{
  g.group(0,0,12,pi*.5,0,0,()=>{
   if(!v){
    g.poly(0,0,0,[[-11,-10],[-11,5],[-5,11],[5,11],[11,5],[11,-10]],5,hue)
    for(const s of sides)g.group(0,0,0,0,s===1?0:pi,0,()=>{
     g.poly(0,0,3,[[-9,-5],[-9,3],[-5,8],[5,8],[9,3],[9,-5]],1,'white')
     for(const side of sides)g.box(4*side,2.3,4,2.7,5,.9,'ink')
     g.poly(0,-3,4.81,[[-6,1],[0,2],[6,1],[3,-2],[-3,-2]],2,'gold')
    })
    g.box(0,9,0,22,3,7,lit?'lamp':'gold')
    g.box(0,12,0,12,4,5,hue)
   }else if(v===1){
    const shield=[[-11,8],[-7,12],[7,12],[11,8],[11,-4],[0,-12],[-11,-4]]
    g.poly(0,0,0,shield,5.7,'blue')
    for(const s of sides)g.group(0,0,0,0,s===1?0:pi,0,()=>{
     g.poly(0,0,3.2,shield.map(([a,b])=>[a*.83,b*.84]),1,lit?'lamp':'gold')
     g.arrow(0,2,4.2,14,12,1,'ink',pi)
    })
    g.box(0,10,0,16,3,7,'red')
   }else{
    g.box(0,-6,0,7,12,4,'chrome')
    g.disc(0,1,0,11.4,5,flash?'lamp':'red',10)
    for(const s of sides){
     g.disc(0,1,s*2.88,8.35,1,'white',10)
     g.disc(0,1,s*3.58,4.92,1,hue,8)
    }
   }
  })
 },1,1,1-fall)
}
register({id:'drop_target_bank',name:'Drop Target Bank',group:'Scoring',size:161,duration:3.26,
 stages:{Ready:0,Strike:.437,Pair:.89,Triple:1.24,Last:1.8,Complete:2.08,Reset:2.83},
 audit:'Five individual swept targets share a bank. The old inlay marks an upright target, but a down one gets lost. Leave a lit socket, run a victory wave and wait for clearance before the bank rises. This staged reset uses a short delay.',
 variants:[['crew','Deckhands','A row of toy sailors ducks into five lamp wells. Their hats vanish first on impact.'],
 ['crest','Falling Colours','Blue kite shields punch straight down. A gold-to-ice sweep crosses the base once the last crest falls.'],
 ['duck','Bull’s-eye','A little shooting gallery. A circular target folds toward its slot, then springs upright on a single stem.']],
 draw(g,v,t,c){
  const lit=t>=2.78?0:times.filter(at=>t>=at).length
  const hits=times.map((at,i)=>[at,(i-2)*32,-4,12,'impact',-pi/2])
  for(let i=0;i<5;i++){
   const x=(i-2)*32,hit=pulse(t,times[i],.105)
   const f=clamp((t-times[i])*8),drop=[smooth(0,1,f),f,1-(1-f)**2][c.motion]*(1-smooth(2.78,2.905,t))
   const wave=pulse(t,1.92+i*.067,.28)
   g.group(x,0,0,0,0,hit*.17,()=>target(g,v,i<lit,drop,hit,i))
   if(wave>0)g.star(x,0,wave*19,6*wave,.9,'gold',5,wave)
  }
  const i=clamp(Math.round((t-.4)/.34),0,4)
  const d=t-times[i]
  return {lit,ball:[(i-2)*32,-11-190*Math.abs(d),8,1-smooth(.09,.168,Math.abs(d))],hits:[...hits,[1.9,0,0,8,'complete']]}
 }
})
function pad(g,t,wall){
 const hit=pulse(t,.4,.18),pressed=smooth(.4,.462,t)-smooth(1.4,1.52,t)
 const color=pressed>.3?'mint':'blue'
 g.disc(0,0,2.2,18,4.4,'ink',10,17)
 g.disc(0,0,4,16.3,2.4,'gold',10,15)
 g.disc(0,0,5.13,13.4,1.3,'rubber',12)
 for(let i=0;i<4;i++)g.group(0,0,0,0,0,pi/4+i*pi/2,()=>{
  g.box(0,15,5.62,6,3,1.4,pressed?'lamp':'steel')
 })
 const z=8.3-3.85*pressed
 g.group(0,0,z,0,hit*.16,0,()=>{
  g.disc(0,0,0,12.1,5.2,color,12)
  g.disc(0,0,3.3,12.1,2.1,color,12,10.25)
  if(wall){
   g.poly(0,0,4.8,[[-8,-5],[-5,-2],[-5,4],[0,8],[5,4],[5,-2],[8,-5]],.9,'gold')
   g.disc(4*hit,-6,5.1,2.7,1.2,'white',8)
  }else if(pressed<.45){
   g.ring(0,0,5,7.4,4.7,.7,'white',10,pi*.66,pi*2.34)
   g.box(0,5,5,2.75,7.5,.9,'white')
  }else g.poly(0,0,5,[[-8,0],[-5,2],[-2,-1],[5,6],[8,3],[-2,-7]],1,'white')
 })
}
for(const wall of [false,true])register({
 id:wall?'wall_switch':'switch_target',name:wall?'Wall switch':'Floor switch',group:'Scoring',size:wall?45:37,duration:1.94,
 stages:{Ready:0,Approach:.36,Contact:.4,Latched:.55,Reset:1.41,ReadyAgain:1.55},
 audit:(wall?'A wall hit rebounds. The thin upright power stamp reads side-on. Lean the gong into view.':'Cross the floor pad to latch it. Keep the raised power mark and replace a weak tint change with a check.')+' Each activation can finish a linked Switch Bank.',
 variants:wall?[['gong','Doorbell','A little brass clapper flicks on impact. The tilted gong sinks until the bank rearms.']]:
 [['stamp','Checkmate','A power stamp sinks below four rim lights and snaps to a punched check.']],
 draw(g,v,t){
  if(wall){
   g.box(0,1,2.4,35,16,4.8,'blue',4)
   g.group(0,2,16,1.08,0,0,()=>pad(g,t,true),1,1,.65)
  }else pad(g,t,false)
  const d=t-.4
  return {ball:[3,wall?-19-Math.abs(d)*139:-25+d*124,10],hits:[[.4,0,-12,16,wall?'impact':'score',-pi/2],[1.41,0,0,12,'recover']]}
 }
})
// Three repeatable crossings with an example light-all set. Indicators and posts
// can be reviewed independently while sharing the same socket spacing.
function laneSet(g,t,showFlags){
 const stages=[.37,.91,1.45],active=t<2.39?stages.filter(at=>t>=at).length:0
 for(let j=0;j<4;j++){
  const x=(j-1.5)*50
  const hot=j<active||active===3,lift=pulse(t,1.45+j*.07,.3)
  g.disc(x,0,2,9,4,'ink',8)
  g.disc(x,0,15,7.4,24,showFlags?'steel':'blue',8,6)
  g.disc(x,0,24,8,7,'rubber',8)
  g.disc(x,0,29,8.5,4,'gold',8)
  g.disc(x,0,34+lift*6,7.4,7,hot?'lamp':'red',8,4.7)
  if(!showFlags)for(const s of sides)g.box(x,s*6.6,14,5,1.5,11,hot?'mint':'white')
 }
 const hits=[]
 for(let j=0;j<3;j++){
  const x=(j-1)*50,earned=j<active,wave=pulse(t,1.49+.08*j,.38)
  const color=active===3?'lamp':earned?'mint':'steel'
  g.box(x,0,1,32,14,2,'ink',3)
  if(showFlags){
   g.disc(x,0,2,12,2,'blue',8)
   g.group(x,0,4+12*wave,earned?.55:.05,0,0,()=>{
    g.poly(0,0,0,[[-10,9],[10,9],[10,-3],[0,-11],[-10,-3]],1.5,color)
    if(earned)g.star(0,0,1.36,8,1,'red')
    else g.arrow(0,0,1,15,12,1,'white')
   })
  }else{
   for(let k=-1;k<=1;k++)g.box(x+9*k,0,2.51+wave*3,7,10,1.6,color)
  }
  hits.push([stages[j],x,0,7,'score',pi/2])
 }
 const n=clamp(Math.round((t-.37)/.54),0,2),d=t-stages[n]
 return {lit:active,ball:[(n-1)*50,d*226,10,1-smooth(.19,.27,Math.abs(d))],hits:[...hits,[1.55,0,0,19,'complete']]}
}
for(const flags of [false,true])register({
 id:flags?'lane_indicator':'lane_barrier',name:flags?'Lane lights & set':'Lane barriers',group:'Scoring',size:168,duration:2.86,
 stages:{Ready:0,First:.4,Second:.95,Third:1.46,Set:1.68,Cooldown:2.12,Reset:2.4},
 audit:'Cross between posts to light a lane. The original slim ribbon is easy to miss between high posts. The light-all mode ends with a complete set. Ring-reward lanes use the same signal.',
 variants:flags?[['colors','Pennant Parade','The inlaid flag flips from an arrow to a star, then pops up in sequence on completion.']]:
 [['buoys','Bell Buoys','Thick rubber collars mark solid posts. Rotating beacon caps hop one after the other as the set lights.']],
 draw:(g,v,t)=>laneSet(g,t,flags)
})
register({id:'diverter',name:'Diverter',group:'Travel',size:92,duration:2.03,
 stages:{RouteA:0,Pending:.35,Clear:.69,RouteB:.78,Settle:1.1,Reset:1.77},
 audit:'A bank commands a new route. The pending lamp was tiny. Amber chevrons wait for clearance and the arm changes angle only when the Ball is clear.',
 variants:[['crossing','Crossing Guard','A railway semaphore with an oversized pivot pin, fixed kick plates and a clicking route dial.']],
 draw(g,v,t){
  const ready=t>=.73&&t<1.73,angle=ready?-.46:.46,pending=t>=.23&&t<.73
  const ink=pending?'amber':'mint'
  g.disc(0,0,4,11,8,'ink',10)
  g.group(0,0,0,0,0,angle,()=>{
   g.box(0,0,11,82,8,18,'ink')
   g.box(0,0,17,82,8.4,6,'red')
   for(const s of sides){
    g.disc(s*41,0,11,4,18,'red',8)
    g.box(s*24,0,20.2,29,8,1,'white')
    for(let i=0;i<3;i++)g.arrow((14+i*9)*s,0,21,7.7,7,1.5,pending?'amber':'blue',s*-pi/2)
    for(let i=0;i<3;i++)g.box((15+i*11)*s,0,10,4,8.5,11,'gold')
   }
   g.disc(0,0,21,9,5,'gold',10,8)
   g.disc(0,0,24,6.6,3,ink,10)
   g.arrow(0,0,26,10,7,1,'ink',ready?pi/2:-pi/2)
  })
  return {angle,ball:[(t-.23)*135,14+(t-.23)*66,7],hits:[[.23,0,0,26,'danger'],[.73,0,0,26,'recover']]}
 }})
register({id:'one_way_gate',name:'One-way gate',group:'Travel',size:87,duration:2,
 stages:{Closed:0,Approach:.26,Open:.4,Through:.63,Hold:1.04,Reset:1.48},
 audit:'Cross from the marked side. The original flap disappears at unlock. Folding stiles show an earned open route while the floor arrow keeps pointing through.',
 variants:[['crossbar','Butterfly Stiles','Counterweighted booms fold into their hinge seats. The striped reverse carries a red stop bar.']],
 draw(g,v,t){
  const open=smooth(.4,.56,t)-smooth(1.45,1.63,t)
  for(const s of sides){
   g.box(39*s,0,5,9,17,10,'ink',3)
   g.disc(s*39,0,12,5,11,'blue',8)
   g.group(39*s,0,9,0,0,-s*open*1.49,()=>{
    g.box(-s*19,0,0,34,6,10,'gold')
    for(let i=0;i<4;i++)g.group(-s*(8+7*i),0,0,0,0,s*.21,()=>g.box(0,0,0,3.55,6.6,10.7,'ink'))
    g.box(-s*32,0,1,10,8,13,'red',2)
    g.box(-s*32,0,8,7,2,1.1,'white')
   })
   g.disc(s*39,0,18,4,2,open?'cyan':'red',8)
  }
  for(const y of [-20,-11])g.arrow(0,y,1,24,11,1.5,open?'cyan':'mint')
  return {ball:[2,(t-.63)*108,8],hits:[[.4,0,0,14,'recover'],[1.49,0,0,12,'danger']]}
 }})
register({id:'enemy_hit',name:'Enemy hit burst',group:'Objectives',size:61,duration:1.37,
 stages:{Target:0,Hit:.4,Break:.49,Drift:.61,Spent:.84},
 audit:'A confirmed defeat builds the combo. The existing animated burst has a good central flash. Push the pieces outward to clear the Ball and keep the score receipt readable. The target here is a stand-in for an enemy.',
 variants:[['pop','Loose Screws','A toy clockwork target pops its wind-up key. Four cap screws jump out of the flash and tumble away.']],
 draw(g,v,t){
  const q=clamp((t-.4)/.35),flash=pulse(t,.4,.25)
  if(t<.4){
   g.disc(0,0,5,13,9,'ink',10);g.disc(0,0,10,11,5,'red',10)
   g.disc(0,0,13,7,2,'white',10);g.disc(0,0,14.4,4,1.5,'red',10)
  }
  if(q<1){
   for(const s of sides)g.ring(s*3,16+q*24,9,4,2.2,2,'gold',8)
   g.box(0,12+q*24,9,2,10,2,'gold')
   for(let i=0;i<4;i++)g.group(0,0,0,0,0,i*pi/2+.63,()=>{
    g.group(10+q*23,-q*q*9,13+Math.sin(q*pi)*9,q*9,0,q*3,()=>{
     g.disc(0,0,0,2.9,2,'chrome',6)
     g.box(0,0,1.2,4,1,.5,'ink')
    })
   })
  }
  if(flash>0){
   g.star(0,0,11,24*flash,.23,'red',8,q*.3)
   g.star(0,0,11.5,17*flash,.2,'lamp',6,-q*.4)
  }
  return {ball:[(t-.4)*126,-13,9],hits:[[.4,0,0,12,'danger'],[.51,0,0,15,'score']]}
 }})
})()
