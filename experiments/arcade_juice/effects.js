'use strict'
// Screen-space cels. All functions sample an absolute contact age in frames, including negative wind-up.
window.Effects = (() => {
  const {sin,cos,PI,max,min} = Math, TAU=2*PI
  const ink='#0b1236', snow='#fffef1', gold='#ffdc20', heat='#ff6026', ice='#45f8ff',
    red='#ff3653', pink='#ff4cb6', lime='#c8ff41', blue='#2875ff', mint='#30ffc1', violet='#9750ff'
  const tiers = [null,snow,'#40e87d','#ffd433','#ff424a']
  // Name, main ink, shadow ink, accent and the preferred inspection frame.
  const deck = {
    bumper:[
      ['Star Punch',gold,heat,ice,21], ['Echo Circuit',ice,blue,pink,23],
      ['Thunderclap',lime,mint,violet,21], ['Candy Pop',pink,red,gold,23]
    ],
    flipper:[
      ['Crescent Cut',ice,blue,gold,20], ['Hot Rod',gold,red,heat,21],
      ['Slipstream',mint,blue,lime,22], ['Prism Edge',pink,violet,ice,20]
    ],
    spring:[
      ['Corkscrew',mint,blue,gold,22], ['Soda Bounce',pink,violet,ice,23],
      ['Jet Kick',gold,red,ice,21], ['Sky Wings',ice,blue,pink,22]
    ],
    ring:[
      ['Gold Chime',gold,heat,snow,22], ['Diamond Cut',ice,violet,pink,23],
      ['Lucky Flip',lime,heat,gold,24], ['Sugar Loop',pink,red,mint,24]
    ],
    combo:[
      ['Super Stamp',gold,heat,red,22], ['Lap Record',mint,blue,gold,24],
      ['Star Royal',pink,violet,gold,23], ['Beat Dial',ice,blue,lime,24]
    ]
  }
  const unit = u => min(1,max(0,u))
  const out = u => 1-(1-unit(u))**3
  const wave = u => sin(PI*unit(u))
  const vec = (a,r) => [cos(a)*r,sin(a)*r]
  function place(g,x,y,angle,fn,sx=1,sy=sx) {
    g.save(); g.translate(x,y); g.rotate(angle); g.scale(sx,sy); fn(); g.restore()
  }
  function poly(g,points,color,line,width=.65) {
    g.beginPath()
    for (const [x,y] of points) g.lineTo(x,y)
    g.closePath()
    if (line && width>0) { g.strokeStyle=line; g.lineWidth=width; g.stroke() }
    g.fillStyle=color; g.fill()
  }
  function arc(g,x,y,r,w,color,from=0,len=TAU) {
    if (w<=.01 || r<=0 || len<=0) return
    g.beginPath(); g.arc(x,y,r,from,from+len)
    g.strokeStyle=color; g.lineWidth=w; g.stroke()
  }
  function dot(g,x,y,r,color) {
    if (r<=0) return
    g.beginPath(); g.arc(x,y,r,0,TAU); g.fillStyle=color; g.fill()
  }
  function star(g,x,y,r,color,n=4,turn=0,inner=.33,line) {
    if (r<.04) return
    const points=[]
    for (let i=0;i<2*n;i++) {
      const [u,v]=vec(turn+i*PI/n, r*(i%2 ? inner : 1))
      points.push([x+u,y+v])
    }
    poly(g,points,color,line,r*.19)
  }
  function glint(g,x,y,r,color,rot=0) {
    star(g,x,y,r,color,4,rot,.27,ink)
    star(g,x,y,r*.61,snow,4,rot,.32)
  }
  function cut(g,x,y,len,w,color,rot=0) {
    place(g,x,y,rot,()=>poly(g,[[0,0],[len*.76,-w],[len,0],[len*.68,w]],color))
  }
  // Sweep a taper along a centerline. The left/right edges are also suitable for a triangle strip.
  function ribbon(g,fn,width,color,steps=24) {
    const left=[],right=[]
    for(let i=0;i<=steps;i++) {
      const u=i/steps,[x,y]=fn(u),[x2,y2]=fn(u+.001)
      const normal=Math.atan2(y2-y,x2-x)+PI/2
      const [a,b]=vec(normal,width*wave(u)**.72)
      left.push([x+a,y+b]); right.push([x-a,y-b])
    }
    poly(g,left.concat(right.reverse()),color)
  }
  function sweep(g,r,from,len,w,color) {
    ribbon(g,u=>vec(from+u*len,r),w,color)
  }
  // Authored asymmetry keeps the same silhouette on a replay. Each ray opens on a different angle.
  function burst(g,x,y,turn,r,inside,colors) {
    const rays=[1,.72,.95,.6,1.08,.66,1,.75,1.06,.62,.97,.66]
    place(g,x,y,turn,()=>{
      for(let j=0;j<colors.length;j++) {
        const points=[]
        rays.forEach((v,i)=>{
          const a=i*TAU/rays.length
          points.push(vec(a,r*v*(1-.18*j)),vec(a+.21,inside*(1-.15*j)))
        })
        poly(g,points,colors[j],j===0?ink:null,.95)
      }
    })
  }
  function light(g,x,y,r,tint,life) {
    if(life<=0) return
    g.save()
    g.globalAlpha*=unit(life)
    const lamp=g.createRadialGradient(x,y,0,x,y,r)
    lamp.addColorStop(0,snow); lamp.addColorStop(.28,tint+'c0'); lamp.addColorStop(1,tint+'00')
    g.fillStyle=lamp; g.fillRect(x-r,y-r,2*r,2*r)
    g.restore()
  }

  function hit(o,p,a,fade,old) {
    const {event:e,variant:v,level,combo,layers:L}=o
    const [,main,shade,trim]=deck[e][v]
    const amount = (.72+.31*p.power)*[.79,1,1.14][level]*(1+.032*(combo-1))
    // Bumpers spend the extra combo budget on timing and stars before reach.
    const size = e==='bumper' && amount>1 ? 1+.34*(amount-1) : amount
    const life = [16,20,24][level] + (e==='ring'?4:0) + [0,4,-2,3][v]
    const b = unit(a/life)
    const release = 1-unit((b-.24)/.76)**1.4
    const kick = [ .58+.42*out(a/4), .45+.55*out(a/9),
      .82+.18*out(a/2), .48+.52*out(a/6)+.14*wave((a-8)/7) ][v]*release
    return {e,v,level,combo,L,main,shade,trim,a,fade,old,p,size,life,b,kick,
      travel:out(a/life), bits:3+level*2+combo, tier:tiers[combo]}
  }

  function back(g,h) {
    const {e,v,L,main,trim,a,fade,old,p,size,b,kick,travel}=h
    g.save(); g.globalAlpha*=fade
    const x = e==='bumper' ? -11 : e==='spring' ? -6 : 0
    if(L.light) {
      const charge = 1-unit(Math.abs(a)/9)
      light(g,x,0,(24+10*kick)*size,main,.58*charge)
      if(!old && a>=0 && a<13) light(g,p.x,p.y,14,trim,.42*(1-a/13))
    }
    if(!old && L.art && p.pre<0 && p.pre>=-7) {
      g.save()
      const wind = 1+p.pre/7
      g.globalAlpha*=wave(wind)*.83
      const r = (e==='bumper'?14:9) + (1-wind)*7
      for(let i=0;i<4;i++) {
        const t = i*PI/2+.24+wind*.25
        if(v%2) arc(g,x,0,r,.76,main,t,.63)
        else place(g,x,0,t,()=>cut(g,r+5,0,-5,1.05,main))
      }
      g.restore()
    }
    if(e==='flipper' && L.trail && a>=-5 && a<15) flipWake(g,h)
    if(a>=0 && b<1) {
      if(e==='bumper' && L.art) bumper(g,h)
      if(e==='spring' && L.art) spring(g,h)
      if(e==='ring' && L.art) ring(g,h)
      if(e==='combo' && L.art) {
        const radius=7+22*travel*size
        for(let i=0;i<=h.combo;i++) {
          const t=i*TAU/(1+h.combo)
          sweep(g,radius,t+2*b,.85*kick,1.25*kick,i%2?main:h.tier)
        }
      }
      if(!old && L.trail) trail(g,h)
    }
    g.restore()
  }

  function bumper(g,h) {
    const {v,main,shade,trim,a,kick:k,b,size,travel:u}=h
    place(g,-11,0,0,()=>{
      if(v===0) {
        const r=11+20*size*k
        burst(g,0,0,-.06+b*.31,r,12+4*k,[red,heat,gold,snow])
        for(let i=0;i<3;i++) {
          const t=i*TAU/3+.18+u
          sweep(g,15+17*u*size,t,1.4*k,.85*k,trim)
          sweep(g,17+17*u*size,t+.28,.62*k,.25*k,snow)
        }
      } else if(v===1) {
        for(let j=0;j<3;j++) {
          const f=unit((a-j*3)/(h.life-j*3)), r=11+(20-j*4)*out(f)*size
          for(let i=0;i<6;i++) {
            const t=i*PI/3+f*(j%2?-1:1)+j*.19
            arc(g,0,0,r,(1-f)*(j===1?3:.86),[main,shade,trim][j],t,.81)
            if(j===0) {
              place(g,...vec(t,r),t,()=>poly(g,[[-2,0],[0,-1.7],[2,0],[0,1.7]],snow,main),k)
            }
          }
        }
        arc(g,0,0,12+6*u,2*k,snow)
      } else if(v===2) {
        for(let j=0;j<6;j++) {
          const t=j*PI/3+.38*b, r=11+(j%2?15:22)*size*k
          place(g,0,0,t,()=>{
            poly(g,[[10,-4],[r*.83,-8],[r*.67,-2],[r,1],[r*.51,3],[r*.65,-2],[10,5]],
              j%2?trim:main,ink,1)
            poly(g,[[11,-1],[r*.74,-5],[r*.59,0],[r,1],[r*.57,1],[r*.68,-3]],snow)
          })
        }
        arc(g,0,0,13+2*k,2*k,shade)
      } else {
        for(let i=0;i<8;i++) {
          const t=i*PI/4+u*.44, [x,y]=vec(t,10+11*u*size)
          const r=(i%2?6.6:8.7)*size*k
          dot(g,x,y,r+.38,ink); dot(g,x,y,r,i%2?trim:shade)
          dot(g,x,y-1,r*.84,i%2?snow:main)
          dot(g,x-1,y-r*.56,r*.25,snow)
        }
        arc(g,0,0,13+2*u,1.5*k,snow)
      }
    })
  }

  // A streak of moving diamonds, built once as an eight-cel texture strip.
  let strip
  function tape(g,x,y,length,height,a) {
    if(!strip) {
      strip=document.createElement('canvas'); strip.width=128; strip.height=8*24
      const ctx=strip.getContext('2d')
      for(let i=0;i<8;i++) for(let j=-1;j<5;j++) {
        place(ctx,j*32+i*4,i*24,0,()=>{
          poly(ctx,[[0,0],[13,0],[28,12],[13,24],[0,24],[14,12]],snow)
          poly(ctx,[[0,5],[9,12],[0,19],[5,12]],lime)
        })
      }
    }
    g.drawImage(strip,0,(a%8)*24,128,24,x,y-height/2,length,height)
  }

  function flipWake(g,h) {
    const {a,p,v,main,shade,trim,size}=h
    const phase=unit((a+5)/6), k=phase*(1-unit(a/15))
    place(g,-9,-36,0,()=>{
      const start=a<0?p.angle:1.45
      const sweepAngle=.93*k
      g.globalAlpha*=k
      if(v===0) {
        sweep(g,48,start,sweepAngle,5.1*size,shade)
        sweep(g,50,start,sweepAngle,3.8*size,main)
        sweep(g,51,start,sweepAngle,1.2*size,snow)
        sweep(g,55,start+.13,sweepAngle*.78,.68*size,trim)
      } else if(v===1) {
        for(let i=0;i<5;i++) {
          sweep(g,45-i*6,start,sweepAngle*(1-i*.11),2.6,i%2?main:shade)
        }
      } else if(v===2) {
        for(let i=1;i<=3;i++) {
          g.globalAlpha*=.78
          Hardware.draw(g,'flipper',{angle:start+i*k*.24})
        }
      } else {
        for(let i=0;i<3;i++) {
          const r=49-i*4
          poly(g,[vec(start,r),vec(start+sweepAngle*.34,r+7),vec(start+sweepAngle,r-2),vec(start+.21,r-3)],
            [trim,main,shade][i])
        }
      }
    })
  }
  function flipper(g,h) {
    const {v,a,b,main,shade,trim,kick:k,travel:u,size}=h
    if(v===0) {
      burst(g,-5,0,-.09,19*k*size,5*k,[shade,main,snow])
      sweep(g,9+14*u,-1.4,2.1,1.35*k,trim)
    } else if(v===1) {
      for(let i=-1;i<=1;i++) {
        const len=(i===0?35:24)*size*k
        place(g,-6,i*2*k,.38*i,()=>{
          poly(g,[[0,-4],[len*.63,-5],[len*.48,-2],[len,0],[len*.33,3],[len*.49,.3],[0,4]],shade,ink)
          cut(g,-2,0,len,2.5,main); cut(g,-2,0,len*.81,1.05,snow)
        },1,k)
      }
    } else if(v===2) {
      for(const sign of [-1,1]) {
        place(g,-5,sign*6,sign*.15,()=>{
          cut(g,-6,0,31*u,3*k,shade)
          tape(g,-3,0,25*size*k,5*k,a)
        })
      }
    } else {
      for(let i=-1;i<=1;i++) {
        const end=(19+i*2)*size
        place(g,-4+u*6,0,i*.8+b*.59,()=>{
          cut(g,-end*k,0,2*end*k,3.8*k,[main,shade,trim][i+1])
          cut(g,-end*k,0,2*end*k,1.2*k,snow)
        })
      }
    }
  }

  function spring(g,h) {
    const {v,main,shade,trim,a,travel:u,b,kick:k,size}=h
    const length=11+23*size*u
    if(v===0) {
      for(const sign of [-1,1]) {
        const path = t=>[t*length,sign*(13-6*t)*sin(t*TAU*1.35-a*.33)]
        ribbon(g,path,2.4*k,sign>0?shade:trim)
        ribbon(g,path,1.05*k,sign>0?main:snow)
      }
    } else if(v===1) {
      for(let j=0;j<4;j++) {
        const q=out((a-j*2)/17)
        place(g,q*length,0,0,()=>{
          arc(g,0,0,10+q*5,2*k,j%2?trim:main)
          arc(g,0,0,11+q*5,.7*k,snow,.24,2.5)
          arc(g,0,0,11+q*5,.7*k,snow,PI+.24,2.5)
        },.31,1)
      }
    } else if(v===2) {
      for(let j=-1;j<2;j++) {
        const f=unit((a-2*Math.abs(j))/18)
        const x=length*(.38+.72*out(f))
        place(g,x,j*11,.12*j,()=>{
          cut(g,-20,0,26,4.6*k,shade)
          cut(g,-17,0,22,2.4*k,main)
          if(j) tape(g,-18,0,20,3*k,a)
        })
      }
    } else {
      for(const sign of [-1,1]) for(let j=0;j<4;j++) {
        const tip=(31-j*6)*k*size
        place(g,0,sign*6,sign*(.58+j*.28-b*.5),()=>{
          ribbon(g,t=>[t*tip,sign*(6*t-7*wave(t))],(4.5-j*.56)*k,[shade,main,trim,snow][j])
          ribbon(g,t=>[t*tip,sign*(6*t-7*wave(t))],.62*k,snow)
        })
      }
    }
  }

  function ring(g,h) {
    const {a,v,main,shade,trim,kick:k,b,travel:u,size}=h
    if(v===0) {
      glint(g,0,0,17*size*k,main,-.22+.46*b)
      for(let j=0;j<2;j++) {
        const r=(7+10*out((a-3*j)/17))*size
        arc(g,0,0,r,(j?.58:1.55)*k,j?shade:main,b*3+j*PI,5.2*k)
        arc(g,0,0,r,.63*k,snow,b*3+j*PI,2*k)
      }
    } else if(v===1) {
      for(let i=0;i<4;i++) {
        place(g,0,0,i*PI/2+b*1.38,()=>{
          const x=14*u*size
          poly(g,[[x-7*k,0],[x,-4*k],[x+8*k,0],[x,4*k]],i%2?main:trim,ink)
          poly(g,[[x-7*k,0],[x+8*k,0],[x,4*k]],shade)
          poly(g,[[x-7*k,0],[x,-4*k],[x+2*k,0]],snow)
        })
      }
    } else if(v===2) {
      // A second view of the same prize flips upward in screen space.
      place(g,0,0,-h.p.aim,()=>{
        const y=-18*wave(unit(a/29))
        place(g,-2,y,0,()=>Hardware.draw(g,'ring',{spin:a*.34,flash:0}),1.55*k)
        sweep(g,10+8*u,PI-.16,2.85*k,1.6*k,main)
        glint(g,4,y,4.6*wave(a/14),trim)
      })
    } else {
      for(const sign of [-1,1]) {
        const path=t=>[15*t+8*sin(t*TAU+b*3),sign*13*size*wave(t)]
        ribbon(g,path,2.35*k,sign===1?shade:trim)
        ribbon(g,path,.8*k,snow)
        const [x,y]=path(u)
        star(g,x,y,4*k,main,5,u*4,.5,ink)
      }
    }
  }

  // Hand-cut figures keep the badge shape stable across fonts and offline browsers.
  const numbers = [null,
    [[1,3],[4,0],[7,0],[7,12],[3.6,12],[3.6,4],[1,5]],
    [[0,0],[9,0],[9,6.6],[3.3,8.2],[3.3,9],[9,9],[9,12],[0,12],[0,6],[5.7,4.5],[5.7,3],[0,3]],
    [[0,0],[9,0],[9,5],[7.5,6],[9,7],[9,12],[0,12],[0,9],[5.6,9],[5.6,7.2],[2,7.2],[2,4.6],[5.6,4.6],[5.6,3],[0,3]],
    [[3,0],[6.3,0],[3.3,6.9],[6.5,6.9],[6.5,3],[9.6,3],[9.6,12],[6.5,12],[6.5,9.7],[0,9.7],[0,6.9]]
  ]
  function figure(g,h) {
    const cross = [[-9,-.6],[-7,-2.5],[-5,.1],[-3,-2.5],[-1,-.6],[-3.2,1.8],[-1,4.3],[-3,6],[-5,3.8],[-7,6],[-9,4.3],[-7,1.8]]
    g.save()
    g.transform(1,0,-.17,1,0,0)
    const points=numbers[h.combo].map(([x,y])=>[x,y-6])
    g.lineJoin='round'
    for(const shape of [cross,points]) {
      place(g,0,1.2,0,()=>poly(g,shape,h.shade,ink,2.5))
      poly(g,shape,shape===cross?snow:h.tier,ink,1.75)
    }
    poly(g,[[2.9,-6],[h.combo===4?6.25:7,-6],[h.combo===4?5.85:7,-5.1],[2.9,-5.1]],snow)
    g.restore()
  }

  function combo(g,h) {
    const {a,v,main,shade,trim,size,combo:n,tier,p,life}=h
    const u=unit(a/6), exit=unit((a-life-9)/13)
    const k=(.38+.62*out(u)+.27*wave(u)-.09*wave((a-6)/6))*(1-exit)*(.68+.32*size)
    // Place on the upper side of the shot, away from the rolling Ball.
    const flip=cos(p.aim)<0?1:-1
    const x=-2+5*out(a/13)-5*exit, y=flip*(17+3*out(a/9)+4*exit)
    place(g,x,y,-p.aim-.12,()=>{
      if(v===0) {
        burst(g,0,0,.1,15,10,[shade,main,snow])
        for(let i=0;i<3;i++) {
          const delta=5*wave((a+i*3)/18)
          cut(g,-21-delta,1-i*3,12,1,i%2?snow:trim)
        }
      } else if(v===1) {
        poly(g,[[-17,-9],[16,-9],[12,10],[-21,10]],shade,ink,1.3)
        poly(g,[[-14,-8],[15,-8],[12,8],[-17,8]],main)
        for(let i=0;i<4;i++) {
          cut(g,-15,5-3*i,4,1.1,i<n?ink:snow)
        }
        tape(g,11,-4,12,5,a)
      } else if(v===2) {
        star(g,0,0,17,shade,5,-PI*.5,.62,ink)
        star(g,0,0,14,main,5,-PI*.5,.7)
        for(let i=0;i<n;i++) {
          const x=(i-(n-1)/2)*5
          star(g,x,-10-Math.min(i,n-i-1)*2,3*unit((a-i)/3),trim,5,-PI*.5,.54,ink)
        }
      } else {
        dot(g,0,0,12,ink); arc(g,0,0,11.1,1.6,main)
        for(let j=0;j<12;j++) {
          const t=j*PI/6+a*.057
          arc(g,0,0,13.4+1.6*sin(j+a*.5),1.6,j%3===0?trim:shade,t,.33)
        }
        arc(g,0,0,9,.7,tier,0,n*PI/2)
      }
      figure(g,h)
    },k,k*(.73+.27*out(u)))
  }

  function trail(g,h) {
    const {a,e,v,main,shade,trim,kick:k,p,level,combo}=h
    const len=min(p.x+6,(14+level*3+combo*1.25)*k)
    if(len<2) return
    const x=p.x-len
    g.save(); g.globalAlpha*=.78*k
    if(v===2) {
      g.save()
      for(let i=1;i<=2+level;i++) {
        g.globalAlpha*=.66
        dot(g,p.x-i*len/4.5,p.y,6-i*.6,i%2?main:trim)
      }
      g.restore()
    } else if(v===1) {
      for(let i=-1;i<=1;i++) cut(g,x-i*2,p.y+i*4.5,len+3,1.55, i?main:snow)
      if(combo>2) tape(g,x,p.y,len,3,a)
    } else {
      for(const sign of [-1,1]) {
        const path = t=>[x+len*t,p.y*t+sign*((v===0?5:7)*t+2*wave(t))+ (v===3?4*sin(t*5+a*.38):0)]
        ribbon(g,path,2.7,sign===1?shade:trim)
        ribbon(g,path,.94,sign===1?main:snow)
      }
    }
    if(e!=='combo' && combo>1) {
      // The tier color travels beside the Ball. Each new strand stays outside its core.
      cut(g,x-2,p.y-7,len,.84,h.tier)
      if(combo>2) cut(g,x-1,p.y+7,len,.84,h.tier)
      if(combo===4) cut(g,x-6,p.y-9,len*.72,.52,snow)
    }
    g.restore()
  }

  function sparks(g,h) {
    const {a,bits,e,v,main,trim,tier,life,size,combo}=h
    // Each event has its own emission pattern. Diamonds coast, droplets fall, bolts fly straight.
    const full=e==='bumper' || e==='ring'
    const origin=e==='bumper' ? -11 : e==='flipper' ? -6 : 0
    const radius=e==='bumper'?13:5
    for(let i=0;i<bits;i++) {
      const t=unit((a-i%4)/(life+6-i%3*2))
      if(t<=0 || t>=1) continue
      const angle=(full?i*TAU/bits +.39:(i%2?-1:1)*(.59+1.02*i/bits))+.18*sin(12*i)
      const distance=radius+(14+10*(.5+.5*cos(i*7.9)))*size*out(t)
      const [x,y]=vec(angle,distance)
      const f=wave(Math.sqrt(t)), r=(2.65+1.42*(i%3===0))*f*size
      const color=i===0?tier:i%3===1?trim:i%3===2?main:snow
      const fall = v===3 ? 7*t*t : 0
      place(g,origin+x+fall*sin(h.p.aim),y+fall*cos(h.p.aim),angle,()=>{
        if(v===3 || (i<combo && combo>1)) {
          star(g,0,0,r,color,5,t*3,.51,ink)
          star(g,0,0,r*.45,snow,5,t*3,.51)
        } else if(v===1 || e==='ring') {
          glint(g,0,0,r,color,t*.47)
        } else {
          cut(g,-r*2,0,r*3.4,r*.42,color)
          cut(g,-r*.9,0,r*2,r*.18,snow)
        }
        if(i%2===0) dot(g,r*1.62,2,r*.33,color)
      })
    }
  }

  function front(g,h) {
    const {L,a,e,fade,main,trim,kick:k,life,v}=h
    if(a<0 || a>=life+22) return
    g.save(); g.globalAlpha*=fade
    if(L.art && a<life) {
      if(e==='flipper') flipper(g,h)
      if(e==='bumper' || e==='spring') {
        const x=e==='bumper'?2:6
        if(v===0) {
          star(g,x,0,9*k,main,4,.1,.24,ink)
          star(g,x,0,7*k,snow,4,.1,.32)
        } else {
          for(const sign of [-1,1]) {
            cut(g,x,0,(9+4*v)*k,1.45*k,trim,sign*1.14)
            cut(g,x,0,12*k,.65*k,snow,sign*1.13)
          }
        }
      }
    }
    if(L.sparks) sparks(g,h)
    if(L.art && e==='combo' && !h.old) combo(g,h)
    g.restore()
  }
  return {deck,hit,back,front}
})()
