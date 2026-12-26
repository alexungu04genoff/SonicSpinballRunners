'use strict'
// All artwork lives in 256-square texel coordinates. These are paint strokes,
// not extra model faces. The bearing and roller masks share the same trim bands.
const pigments={
 stock:['142041','302c52','5b74a1','c8e3f2','fffae5','1853d9','f33535','00ceb1','ffbd11'],
 lagoon:['0b203f','182e52','526991','d7f0ff','fff7d9','0765cd','ed3433','14e3c2','ffc126'],
 rally:['151e2f','252934','677281','e1edf0','fff2ce','183353','ff5523','8dde42','ffce2d'],
 royal:['270f36','281f42','704067','ffdd9b','fff1cd','097468','aa164e','32ffca','f3ac43']
}
const styles={stock:'Factory',lagoon:'High Tide',rally:'Pit Lane',royal:'Crown Club'}
const products={sunburst:'Sunburst',jump:'Jump Jet',relay:'Jet Relay',ticker:'Ticker Tape'}
function paintAtlas(id,style){
 const board=document.createElement('canvas')
 board.width=board.height=256
 const g=board.getContext('2d',{alpha:false})
 const [ink,tire,steel,chrome,white,blue,red,mint,gold]=pigments[style].map(s=>'#'+s)
 const stock=style==='stock',club=style==='royal',race=style==='rally'
 const dark=club?'#290d37':'#081935',sun='#fffada',glint='#ffffff'
 const grad=(r,stops)=>{
  stops.forEach((s,i)=>Array.isArray(s)?r.addColorStop(s[0],s[1]):r.addColorStop(i/(stops.length-1),s))
  return r
 }
 const linear=(x,y,X,Y,...colors)=>grad(g.createLinearGradient(x,y,X,Y),colors)
 const halo=(x,y,r,...colors)=>grad(g.createRadialGradient(x,y,0,x,y,r),colors)
 const fill=(col,x,y,w,h)=>{g.fillStyle=col;g.fillRect(x,y,w,h)}
 const brush=(col,path,w=0)=>{
  const p=new Path2D(path)
  if(w){g.lineWidth=w;g.strokeStyle=col;g.stroke(p)}
  else{g.fillStyle=col;g.fill(p)}
 }
 function ring(col,x,y,r,w=0,a=0,b=2*Math.PI){
  g.beginPath();g.arc(x,y,r,a,b)
  if(w){g.lineWidth=w;g.strokeStyle=col;g.stroke()}
  else{g.fillStyle=col;g.fill()}
 }
 function windowAt(x,y,w,h,fn){
  g.save();g.translate(x,y);g.beginPath();g.rect(0,0,w,h);g.clip();fn();g.restore()
 }
 function sweep(n,x,y,fn,offset=0){
  for(let i=0;i<n;i++){
   g.save();g.translate(x,y);g.rotate(i*2*Math.PI/n+offset);fn(i);g.restore()
  }
 }
 function checks(x,y,size,n,a,b,rows=2){
  for(let r=0;r<rows;r++)for(let j=0;j<n;j++)
   fill((r+j)%2?a:b,x+j*size,y+r*size,size+.15,size+.15)
 }
 function twinkle(x,y,s){
  g.save();g.translate(x,y);g.scale(s,s)
  brush(glint,'M-8 0 Q-1 -1 0 -11 Q1 -1 8 0 Q1 1 0 11 Q-1 1 -8 0')
  g.restore()
 }
 function washer(x,y,r,body=gold){
  ring(dark,x,y+1,r+.7);ring(body,x,y,r)
  ring(sun,x,y,r-1,1.3,3.55,5.75)
  ring(dark,x,y,r*.58);ring(steel,x,y,r*.42)
  g.save();g.translate(x,y);g.rotate(-.64);fill(dark,-r*.4,-.7,r*.8,1.4);g.restore()
 }
 // Wide stripes wrap the contact rubber, seat, spring wire and enamel trim.
 const slots=[ink,tire,steel,chrome,white,blue,red,mint,gold]
 slots.forEach((base,i)=>windowAt((i%2)*128,128+Math.floor(i/2)*25,128,25,()=>{
  fill(base,0,0,128,25)
  if(stock)return
  if(id==='jump'&&i===5){
   fill(linear(0,0,0,25,dark,blue,blue,dark),0,0,128,25)
   fill('#b4f4ffa6',0,4,128,1.3)
   for(let j=0;j<6;j++){
    const x=3+j*20.3
    fill(dark,x,9,13,7)
    fill('#bceaff9e',x,16,13,1.4)
    if(club)fill(gold,x+4,10,5,4)
    else for(let h=2;h<13;h+=4)fill(race?gold:steel,x+h,10,2,4)
   }
  }else if(id==='jump'&&i===3){
   // The top face carries sky, followed by a narrow reflected horizon.
   const deep=club?'#65233f':'#244174'
   fill(linear(0,0,0,25,deep,[.22,chrome],[.39,glint],[.45,glint],[.49,deep],[.62,deep],[.82,chrome],[1,dark]),0,0,128,25)
   for(const x of [0,41,88,107]){
    brush('#04113152','M'+x+' 0h8l6 25h-6Z')
    brush('#fffcdfc9','M'+(x+10)+' 0h7l4 25h-6Z')
   }
  }else if(id==='relay'&&i===4){
   fill(linear(0,0,0,25,steel,white,white,'#8da0be'),0,0,128,25)
   fill('#152250a4',0,15,128,2)
   fill('#ffffffd6',0,17,128,2)
   for(let j=0;j<4;j++)brush(race?red:blue,'M'+(12+j*4)+' 7h2l-2 6h-2Z')
   for(const x of [7,118])washer(x,11,3.8,steel)
  }else if(i<2){
   fill(linear(0,0,0,25,dark,steel,base,base,dark),0,0,128,25)
   fill('#0b112299',0,6,128,2);fill('#c2e9ff55',0,8,128,1)
   for(let j=0;j<14;j++){
    const x=9.4*j
    brush(i===1?'#00051ea0':'#070a1d91','M'+x+' 11l-4 7h3l4 -7z')
    brush('#deeaff45','M'+(x+3)+' 11l-4 7',.75)
   }
   fill('#0a0a22ad',0,19,128,1.6)
  }else if(i===2||i===3||i===8){
   // An illustrated horizon. The tight dark break belongs on the metal only.
   const deep=i===8?club?'#9a5529':'#ef830f':i===2?ink:'#314164'
   const mid=i===8?'#ffcd42':i===2?'#789aad':club?'#ffe9b8':'#a6d9fc'
   const high=i===8?'#fff8a4':'#ffffff'
   fill(linear(0,2,0,23,deep,[.14,high],[.24,base],[.48,mid],[.53,deep],[.62,deep],[.81,base],[.9,high],[1,deep]),0,0,128,25)
   for(const x of [3,49,94]){
    brush('#ffffff89','M'+x+' 0h9l-10 25h-9z')
    brush('#5825485b','M'+(x+15)+' 0h6l-12 25h-6z')
   }
   if(club&&i===8)for(let j=0;j<10;j++)brush('#9a4122','M'+(j*13)+' 12l4 -3 4 3 -4 3z',1)
  }else{
   const deep=i===6?(club?'#440b39':'#94072b'):ink
   fill(linear(0,0,0,25,deep,base,base,base,deep),0,0,128,25)
   fill('#ffffff88',0,4,128,1.5)
   fill('#19042e70',0,19.5,128,1.4)
   if(i===6){
    if(race)checks(0,5,7.6,17,ink,white)
    else for(const x of [0,64]){
     if(club){
      brush(gold,'M'+x+' 12l15 -5h34l15 5 -15 5H'+(x+15)+'z',1.4)
      brush(sun,'M'+(x+22)+' 12l10 -5 10 5 -10 5z')
     }else{
      brush('#b8102e','M'+(x+6)+' 8h16l-7 9h-15z')
      brush('#ff9154','M'+(x+22)+' 8l-7 9',2)
      brush('#fff3bc','M'+(x+29)+' 8h13l-8 9h-13z')
      brush('#ffe070','M'+(x+46)+' 8h6l-7 9h-6z')
     }
    }
   }
  }
 }))
 // A die-cut round face and a separate raised applique.
 function circular(){
  const jump=id==='jump'
  if(!jump)windowAt(128,228,128,28,()=>{
   fill(gold,0,0,99,28)
   fill(red,99,0,29,28)
   if(stock)return
   const enamel=club?'#bf6934':race?'#fa6d11':'#ffc323'
   fill(linear(0,0,4,27,sun,enamel,gold,'#ca511e'),0,0,99,28)
   brush('#fff5b4','M2 5L53 3L40 7L6 8Z')
   brush('#ad471c','M7 11L42 15L94 24L39 18Z')
   brush('#fff1aa','M69 4L94 15L95 20L65 8Z')
   if(race)for(let k=0;k<3;k++)brush(ink,'M'+(17+k*8)+' 2h4l-6 7h-5z')
   if(club)brush('#ffe794','M11 5L31 2L58 5L31 9Z',1.5)
   fill(linear(99,0,125,22,red,club?'#8e0b48':'#bc0c2d',red),99,0,29,28)
  })
  windowAt(0,0,128,128,()=>{
   fill(blue,0,0,128,128)
   if(stock)return
   const deep=club?'#002136':race?'#091225':'#0c227d'
   fill(halo(53,42,79,club?'#11bd94':race?'#344864':'#1c9bfb',blue,deep),0,0,128,128)
   ring('#080d45ac',64,64,56,8)
   ring(club?gold:race?white:'#5ce9ff',64,64,51.25,1.7)
   ring('#09133e99',64,65.6,48.9,1.45)
   if(race){
    if(jump){
     checks(15,49,7,14,ink,white,3)
     fill(red,14,44,100,3);fill(red,14,72,100,3)
    }else{
     sweep(20,64,64,j=>{
      fill(j%2?white:red,-3.9,-48,7.8,j%4===0?11:5)
     })
    }
   }else if(club){
    sweep(jump?16:15,64,64,()=>{
     brush('#e3ce747a','M0 -49 Q4 -39 9 -34 L0 -13 L-9 -34 Q-4 -39 0 -49Z',1.25)
     brush(sun,'M-2 -44L0 -47L2 -44L0 -41Z')
    })
    ring('#caa96b',64,64,37,1.25)
   }else{
    // Swept breakers echo the vanes and turn up at the end of the arrow.
    sweep(jump?2:5,64,64,()=>{
     brush('#0648a0','M-18 -44 Q17 -45 31 -15 Q20 -25 4 -27 L-7 -32 Q11 -32 23 -26 Q8 -39 -18 -44')
     brush('#24cee9','M-16 -42 Q10 -42 23 -26 Q6 -39 -16 -42')
    },jump?.2:-.5)
   }
   if(jump){
    brush('#0d113b9e','M15 75L66 8L117 77L87 69L83 116L46 116L43 70Z')
   }else{
    sweep(5,64,67,()=>brush('#06103f98','M-15 -19L0 -56L15 -19Z'))
   }
   if(!race){
    brush('#e5ffff44','M20 49Q30 11 80 15L99 27Q53 23 25 61Z')
    brush('#ffffff9a','M28 34Q38 18 68 17Q45 21 28 40Z')
    ring('#20e9f8a5',64,64,47,2,.48,1.5)
   }
  })
  windowAt(128,0,128,128,()=>{
   fill(jump?gold:white,0,0,128,128)
   if(jump){
    const arrow='M64 21L99 64L64 46L29 64Z'
    brush(white,arrow)
    if(stock)return
    fill(linear(18,30,96,79,club?'#c06225':'#ff9220',sun,gold,'#e6600d',gold),0,0,128,128)
    brush('#a84918','M13 72L64 8L115 72L84 64L79 112L49 112L44 64Z',3.3)
    brush(race?red:club?'#923e27':'#e66716','M64 50L68 62L64 110L59 62Z')
    brush('#fff794','M47 64L52 69L53 105L50 107Z')
    brush(white,arrow)
    brush('#d4e5ec','M64 21L99 64L64 46Z')
    brush(glint,'M30 62L64 21L74 34L64 29Z')
    brush('#9a522a','M28 66L64 47L100 66',2)
    if(race)checks(49,87,5,6,ink,white)
    if(club)brush('#ffe7a4','M64 65L74 84L64 104L54 84Z',2)
   }else{
    const star='M64 29.6L73.3 51.2L96.7 53.4L79 68.9L84.2 91.8L64 79.8L43.8 91.8L49 68.9L31.3 53.4L54.7 51.2Z'
    if(!stock){
     fill(linear(20,12,66,120,glint,white,'#8eb9e6',white),0,0,128,128)
     sweep(5,64,64,()=>{
      brush('#ffffffdd','M0 -56L0 0L-15 -20Z')
      brush('#5175ad91','M0 -56L15 -20L0 -8Z')
     })
     brush(dark,star,4.2)
    }
    brush(gold,star)
    if(!stock){
     sweep(5,64,64,()=>{
      brush(club?'#55ffe5':race?'#ff9023':'#ffdd55','M0 -34L0 0L-9 -12Z')
      brush(club?'#018c88':race?'#e42711':'#ff9825','M0 -34L9 -12L0 0Z')
     })
     brush('#fffad4',star,1.4)
     if(club){ring('#005052',64,64,7.3,1.9);ring('#fffce7',64,64,4.5)}
     if(!race)twinkle(52,54,1.06)
    }
   }
  })
 }
 function bat(){
  // Profiles in the pivot's local coordinates, from heel to toe.
  ;[white,blue,red].forEach((base,i)=>windowAt(0,i*32,256,32,()=>{
   fill(base,0,0,256,32)
   if(stock)return
   const low=i===0?'#84afcc':i===1?ink:club?'#690d41':'#bf0a2b'
   fill(linear(0,1,0,30,low,base,base,low),0,0,256,32)
   fill('#ffffffa6',0,7,256,2)
   fill('#ffffff52',0,10,256,1)
   fill('#10143566',0,24,256,2)
   if(i===0){
    brush('#3221459e','M54 26L132 6L153 13L238 10L145 29L127 22Z')
    if(race){
     brush(ink,'M47 29L76 3L119 3L90 29ZM152 29L179 3L203 3L176 29Z')
     brush(red,'M93 29L122 3L131 3L102 29ZM179 29L206 3L214 3L187 29Z')
    }
    if(club)for(let j=0;j<15;j++)brush('#ce8b35','M'+(34+13*j)+' 9l8 7 -8 7 -8 -7Z',1.6)
   }
   if(i===1){
    brush(gold,'M77 3L105 16L74 29H68L95 16L71 3Z')
    if(race)checks(59,5,7,3,red,white,3)
    if(club)brush(mint,'M200 25L231 10L201 20Z')
    ring(dark,16,16,12.5)
    ring(white,16,16,13,1.5)
   }
   if(i===2){
    brush('#fffbd1','M56 23L130 5L143 11L129 9Z')
    brush('#ffab72','M125 14L147 13L227 8L154 16Z')
    brush('#60103a','M130 19L145 25L230 10L146 28Z')
    if(race)brush(gold,'M103 18L121 9L129 12L113 18Z')
    if(club)brush(gold,'M117 16L142 9L165 14L144 21Z',2)
   }
  }))
  windowAt(0,96,256,32,()=>{
   fill(ink,0,0,128,32);fill(red,128,0,128,32)
   if(stock)return
   ring(steel,31,16,11,2);ring(gold,31,16,8,1.3)
   ring(halo(158,10,17,white,red,'#7e082d'),162,16,13)
   ring(sun,162,16,8,1.6,3,5)
   if(club)brush(white,'M156 16L162 10L168 16L162 22Z')
  })
 }
 function drums(){
  windowAt(0,0,256,46,()=>{
   fill(tire,0,0,256,46)
   if(stock)return
   fill(linear(0,1,0,45,ink,steel,tire,tire,ink),0,0,256,46)
   for(const y of [5,36,41]){
    fill('#030d1d',8,y,240,1.5)
    fill('#aec4f760',8,y+1.6,240,1.3)
   }
   if(club){
    fill(linear(0,0,0,44,ink,blue,ink,'#05413f',ink),46,2,164,41)
    fill('#bc8532',46,37,164,1.2)
    brush('#087969','M46 32L93 36H47ZM210 32L166 36H210Z')
   }
   fill('#07142e9e',46,12,164,23);fill('#9cc6e5',58,10,140,1.5)
   for(const x of [26,210]){
    if(race)checks(x-1,0,10,2,'#cdcfbe',ink,5)
    else{
     for(let i=0;i<4;i++)brush(club?'#b9803d':'#73abc3','M'+x+' '+(12*i-2)+'l10 5 10 -5',club?2:1.55)
     for(const j of [x-2,x+23])fill('#06152e',j,0,2,46)
    }
   }
   fill('#fcf6cf73',0,8,256,2)
   fill(dark,101,6,54,34)
   fill(steel,101,6,54,1.4)
   for(const x of [95,154])fill('#000c20',x,9,7,30)
  })
  ;[mint,gold,red].forEach((base,i)=>windowAt(0,46+i*26,186,26,()=>{
   fill(base,0,0,186,26)
   if(stock)return
   fill(linear(0,0,0,26,ink,base,base,base,ink),0,0,186,26)
   fill('#ffffffa6',0,5,186,1.75)
   fill('#081735a0',0,20,186,2)
   fill(dark,65,0,57,26)
   fill(steel,65,3,57,1.25)
   for(const x of [8,167]){
    if(race)checks(x,6,4,3,white,ink,3)
    else brush(white,'M'+x+' 9l5 4 5 -4v4l-5 5 -5 -5Z')
   }
   for(const x of [55,121])fill('#14204199',x,3,6,19)
   if(club)for(const x of [48,134])twinkle(x,13,.83)
  }))
  windowAt(186,46,70,82,()=>{
   fill(ink,0,0,70,82)
   fill(stock?blue:dark,0,0,70,15)
   if(stock)return
   ring(halo(32,40,27,club?'#ffd66e':race?'#93ef43':'#26e8ea',blue,ink),38,48,25)
   ring(gold,38,48,23,2)
   ring(glint,38,48,19,2.4,3.65,4.98)
   if(club)twinkle(37,46,1.15)
   else washer(38,48,11,chrome)
  })
 }
 if(id==='ticker')drums()
 else if(id==='relay')bat()
 else circular()
 return board
}
