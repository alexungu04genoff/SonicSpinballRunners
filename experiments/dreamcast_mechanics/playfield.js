// The three bench families share the same playfield coordinates as the Godot comparison rigs.
// Everything here is a display pose. The contact beat only drives the demonstrations.
(() => {
  const { sin, cos, PI, exp } = Math
  const touch = .43
  const sides = [-1, 1]

  function radial(n, r, angle = 0) {
    return Array.from({length: n}, (_, i) => [r * cos(angle + TAU*i/n), r * sin(angle + TAU*i/n)])
  }

  // Connected cross-sections keep the profiles sculptural without stacked, hidden disc caps.
  function turn(g, sections, n = 12) {
    let last
    for (const [radius, z, paint] of sections) {
      const row = radial(n, radius, PI/n).map(([x,y]) => [x,y,z])
      if (last) for (let i=0; i<n; i++) {
        const a = i, b = (i+1)%n, color = Array.isArray(paint) ? paint[i%paint.length] : paint
        if (!radius) g.tri(last[a], last[b], row[a], color)
        else g.quad(last[a], last[b], row[b], row[a], color)
      }
      last = row
    }
  }

  function capsule(length, heel, toe=heel) {
    const points = []
    for (let i=0; i<2; i++) {
      const r = i ? toe : heel
      for (let j=0; j<=6; j++) {
        const angle = PI * (.5 + j/6 + i)
        points.push([i * length + cos(angle)*r, sin(angle)*r])
      }
    }
    return points
  }

  function beat(t, c) {
    const d = t-touch
    const force = .58 + .42*c.power
    const squeeze = pulse(d,0,[.064,.108,.083][c.motion])
    const kick = pulse(d,[.05,.10,.07][c.motion],[.088,.14,.12][c.motion])
    const settle = pulse(d,[.16,.25,.19][c.motion],[.1,.13,.09][c.motion])
    const chatter = c.motion===2 ? .18*pulse(d,.29,.12) : 0
    return {
      crush: force * squeeze,
      action: force * (kick - .21*settle - squeeze + chatter),
      lit: d>=0 && d<[.17,.23,.26][c.motion]*force,
      turn: smooth(0, [.17,.28,.46][c.motion], d)
    }
  }

  function bounce(c,t,x,y,angle,travel,z=c.radius) {
    const d = t-touch
    const distance = Math.abs(d) * travel * (d<=0 ? 2 : 2.2+c.power)
    const lean = d <= 0 ? angle+.23 : angle-.19
    return {
      ball:[x + Math.cos(angle)*c.radius + Math.cos(lean)*distance,
        y + Math.sin(angle)*c.radius + Math.sin(lean)*distance, z, 1-smooth(.25,.36,d)],
      hits:[[touch,x,y,z,'impact',angle]]
    }
  }

  const paddles = [
    ['relay','Jet Relay','A ceramic fairing splits around the intake. A single scarlet lightning stripe conducts the strike out to the toe.'],
    ['jack','Piston Jack','Exposed steel ram, yellow safety ribs and a weighted toe. The striker takes a short second stroke under the rubber.'],
    ['kestrel','Kestrel','A stepped flight of enamel feathers fans open above a deep blue racket. The gold bearing winds up with the swing.']
  ]

  function paddle(g, v, t, c, side, short) {
    const length = short ? 32.5 : 48.75
    const a = -.32 + clamp((t-.38)*8.5,0,.8) - clamp((t-.65)*7,0,.8)
    const {action, lit, turn: swing} = beat(t,c)
    const x = -length/2
    const d = t - touch
    const wave = clamp(d / [.12,.2,.16][c.motion])
    const fraction = .76+.18*c.power
    g.group(side*x, 0, 0, 0, 0, side*a, () => {
      // The unbroken band is the capsule. The upper assemblies sit inside that outline.
      if(v!==1) {
        g.poly(0,0,.68,capsule(length,2.14),1.25,'ink')
        g.poly(0,0,2.14,capsule(length,2.5),1.96,v===0?'ink':'blue')
        g.poly(0,0,3.25,capsule(length,2.4),.45,v===0?'red':'mint')
      }
      if (v===0) {
        g.poly(0,0,4.56,capsule(length,2.43,2.02),2.27,'white')
        g.poly(0,0,5.97,[[0,-2.36],[length*.28,-2.24],[length*.49,0],
          [length*.25,2.26],[0,2.36]],.73,'blue')
        // One large, asymmetric bolt reads across the entire stroke.
        g.poly(0,0,6.21,[[length*.16,-1.78],[length*.51,2.12],[length*.59,.79],
          [length*.99,1.79],[length*.56,-2.13],[length*.48,-.79]],1.15,lit ? 'amber':'red')
        for (let i=0;i<3;i++) {
          const s = .08+i*.045
          g.poly(length*s,0,6.48,[[0,-.8],[.87,-.8],[1.68,1.36],[.81,1.36]],.38,
            wave>.1*i && lit ? 'lamp':'mint')
        }
        g.poly(length*.77,0,5.92,[[0,-1.97],[length*.23,-1.97],[length*.23,.49]],.52,'blue')
        g.disc(length,0,6.21,1.96,1.16,lit?'lamp':'red',10,1.38)
        g.group(0,0,5.91,0,0,swing*TAU/3,()=>{
          turn(g,[[2.45,0],[2.43,.93,'ink'],[2.05,1.4,'chrome'],[1.64,1.4,'white'],
            [1.37,.96,'steel'],[0,.96,'ink']])
          for (let i=0;i<4;i++) g.group(0,0,1.17,0,0,i*PI/2,()=>{
            g.poly(0,0,0,[[.28,0],[1,.78],[1.33,.16],[.24,-.23]],.23,'mint')
          })
          g.disc(0,0,1.37,.64,.41,'gold',8)
        })
      } else if (v===1) {
        const travel = 1.35*action
        // Twin rubber rails bridge the daylight under the moving ram.
        for(const x of [0,length*.77]) {
          g.poly(x,0,1.66,capsule(length*.23,2.5),3.12,'rubber')
          g.poly(x,0,3.27,capsule(length*.23,2.27),.42,'steel')
        }
        for(const y of sides) {
          g.box(length*.5,y*2.08,1.83,length,.84,2.58,'rubber')
          g.box(length*.5,y*2.08,3.49,length,.84,.83,'gold')
        }
        g.rod([length*.21,0,4.41],[length*.82,0,4.41],1.27,'chrome')
        g.box(length*.15,0,4.37,length*.3,4.86,3.28,'blue',.6)
        g.box(length*.29,0,4.57,2,4.8,3.62,'gold',.43)
        for(let i=0;i<2;i++)g.box(length*(.145+.063*i),0,6.12,short?.95:1.55,3.82,.4,'white')
        g.box(length*.764+travel,0,4.58,length*.24,3.93,2.16,'red',.5)
        for(let i=0;i<3;i++) {
          const x = length*(.655+i*.077) + travel
          g.poly(x,0,5.75,[[0,-1.47],[1.13,-1.47],[2.5,1.47],[1.37,1.47]],.27,lit ? 'lamp':'ink')
        }
        g.box(length*.936,0,4.41,length*.14,4.8,2.42,'gold',.6)
        g.disc(length,0,4.6,2.34,2.11,'gold',10,2.13)
        for (const x of [0,length]) {
          g.disc(x,0,5.19,2.05,1.73,'ink',10,1.68)
          g.disc(x,0,6.21,1.28,.6,lit?'amber':'chrome',6)
          g.box(x,0,6.53,1.62,.39,.13,'steel')
        }
      } else {
        const count = short ? 3 : 4
        const reach = length / (count+1)
        g.poly(0,0,3.68,capsule(length,2.12,1.75),.52,'ink')
        g.poly(length*.06,0,4.1,capsule(length*.91,.72,1.37),.58,'gold')
        for (let i=count-1;i>=0;i--) {
          const flap = pulse(t,touch + i*.027,.166+.09*c.motion)
          g.group(1.6+i*reach,-2.36,4.6+(count-i)*.37,0,-.25*flap,.053*flap,()=>{
            g.poly(0,0,0,[[0,0],[reach*1.05,0],[reach*1.8,4.69],[reach*.75,4.69]],.97,
              flap>.63 ? 'lamp' : i%2 ? 'mint':'white')
            g.poly(0,0,.59,[[reach*.67,.11],[reach*.95,.11],[reach*1.64,4.4]],.29,'blue')
          })
        }
        g.group(0,0,4.48,0,0,a*2,()=>{
          g.disc(0,0,.57,2.46,2.36,'gold',12,2.04)
          g.disc(0,0,1.97,1.71,.56,'blue',10)
          g.star(0,0,2.34,1.48,.24,lit?'lamp':'white',4)
        })
        g.disc(length,0,4.28,1.77,1.08,'red',8,1.29)
      }
    },side)
    const angle = -.32+.05*8.5
    const normal = PI/2 + angle*side
    const px = side*(x+cos(angle)*length*fraction) + cos(normal)*2.5
    const py = sin(angle)*length*fraction + sin(normal)*2.5
    const shot = bounce(c,t,px,py,normal,short?75:107)
    if(c.power>=.66) shot.hits.push([touch+.028,px,py,4.3,'speed',normal])
    return shot
  }

  for (const [id,name,side,short] of [
    ['left_flipper','Left flipper',1,false],
    ['right_flipper','Right flipper',-1,false],
    ['aux_flipper','Middle / auxiliary flipper',1,true]
  ]) register({
    id,name,group:'Impact',size:short?37.5:53.75,duration:1.28,
    stages:{Ready:0,Approach:.31,Press:.38,Contact:touch,Drive:.48,Release:.65,Reset:.78},
    audit:(short?'The same pivot on a shorter authored arm covers the middle court or a side lane. ':
      'A timed stroke redirects the Ball. ') +
      'The original stripe and bearing read well. Its flat inset gives little sense of weight. Keep the full rubber capsule and 0.8 radian swing, put the secondary motion inside the shell and save the accent for a confirmed strike.',
    variants:paddles,
    draw:(g,v,t,c)=>paddle(g,v,t,c,side,short)
  })


  function tire(g, crush, color) {
    g.disc(0,0,1.67,15.3,3.3,'ink',12,16)
    g.group(0,0,3,0,0,0,()=>turn(g,[
      [16,0],[18.35,.8,'steel'],[20,2.7,color],[20,7.55,color],
      [19.25,9.12,'rubber'],[18,10,'ink'],[0,10,'steel']
    ]),1-.034*crush,1-.034*crush,1-.21*crush)
  }

  register({
    id:'round_bumper', name:'Round bumper', group:'Impact', size:40, duration:1.55,
    stages:{Ready:0, Approach:.29, Contact:touch, Squash:.466, Kick:.55, Settle:.72, Reset:1.23},
    audit:'A solid rebound scores from every side. The current white star reads instantly but the rim and cap flash as one. Separate the rubber, scoring mechanism and metal foot so the strike travels through them.',
    variants:[
      ['sunburst','Sunburst','Three swept lugs claw around a spinning star badge. The inner drum ratchets by one point per strike.'],
      ['pip','Pip','A lacquered bell with a rubber beak and bright oval eyes. The little referee blinks shut on compression and springs back with its whistle open.'],
      ['turbine','Cyclone','A recessed six-vane fan floats in a checkered intake. Rebound spins the impeller and kicks its central hub free of the rim.']
    ],
    draw(g,v,t,c) {
      const {action,crush,lit,turn:progress} = beat(t,c)
      const d = t-touch
      tire(g,crush,['red','rubber','blue'][v])
      const stroke = 2.6*action
      const roll = .075*action
      const twitch = c.motion===1 ? .23*action : c.motion===2 ? .5*pulse(t,touch,.37) : 0
      g.group(0,0,12.11+stroke,roll,-roll*.7,twitch,()=>{
        if(v===0) {
          turn(g,[[13,-2.5],[17,-1,'ink'],[18,1,'red'],[17,3,'red'],[14,4,'gold'],
            [11,3.62,'ink'],[0,3.62,'blue']])
          for (let i=0;i<3;i++) g.group(0,0,0,0,0,i*TAU/3+.18,()=>{
            g.poly(0,0,4,[[-1,12],[6,10],[13.31,4.46],[9.83,11.38],[3.58,15.37],[-6.12,15.2]],
              1.5, lit ? 'lamp':'gold')
            g.poly(0,0,4.91,[[-.55,13.07],[8.95,9.24],[4.2,12.76],[-1.85,14.53]],.34,'red')
          })
          g.group(0,0,3.82,0,0,progress*TAU/5,()=>{
            g.disc(0,0,.33,11.63,.98,'blue',12,11.24)
            g.star(0,0,1.32,10.65,1.19,lit ? 'lamp':'white')
            g.star(0,0,2.02,6.52,.46,lit ? 'amber':'gold')
          })
        } else if(v===1) {
          turn(g,[[14,-2.8],[17,0,'blue'],[18,1.8,'gold'],[17.45,3.21,'gold'],
            [15.26,3.35,'white'],[14.9,6.1,'red'],[11.31,9.42,'red'],[6.15,11,'red'],[0,11,'red']])
          // The face rides the near side of the bell. Keep it pitched into the play camera.
          g.group(0,-4,9.61,.39,0,0,()=>{
            for(const s of sides) {
              g.group(s*4.4,1.3,1.14,0,.12*s,.1*s,()=>{
                g.disc(0,0,.04,4.62,.92,'white',10,4.38)
                g.group(-.31*s,-.2,.53,0,0,0,()=>{
                  g.disc(0,0,.25,3.05,.64,'ink',10)
                  if(crush<.4) g.disc(-.75,1.18,.73,1.04,.34,'lamp',6)
                },.7,1-crush*.95,1)
              },.81,1.21,1)
            }
            const gape = pulse(t,touch+.049,.234)
            g.box(0,-5,-.87,8.35,3.64+2.35*gape,2.9,'ink',1.2)
            g.box(0,-6.29-1.6*gape,1.3,8.8,2.21,2.86,'gold',.81)
            g.box(0,-4.76+.74*gape,1.7,10.8,2.54,3.69,lit?'amber':'gold',.91)
          })
          for(const s of sides) g.group(s*14.75,0,4.5,0,s*1.04,0,()=>{
            g.disc(0,0,0,4.35,2.41,'ink',10,3.95)
            g.disc(0,0,1.59,3.29,.97,lit?'lamp':'mint',10)
          })
        } else {
          turn(g,[[15,-2.65],[18,.52,'blue'],[18.4,2.83,'white'],
            [16.12,4.6,['ink','white']],[13.28,4.6,'gold'],[12.64,.55,'steel'],[0,.55,'ink']])
          const roll = d>0 ? (1-exp(-d*5)) * TAU*1.33 : 0
          g.group(0,0,1.92,0,0,t*.53+roll,()=>{
            for(let i=0;i<6;i++) g.group(0,0,0,0,0,i*TAU/6,()=>{
              // Split the vanes along the ridge so their rolling highlights track the rotation.
              g.tri([1,4,0],[7,10,2],[-1,11.84,1],i%2?'mint':'white')
              g.tri([1,4,0],[-1,11.84,1],[-3,4,-.54],i%2?'blue':'mint')
            })
            turn(g,[[5.82,-.6],[5.16,2.25,'gold'],[3.44,3.3,'red'],[0,3.3,lit?'lamp':'red']])
          })
        }
      })
      return bounce(c,t,16,12,.644,56)
    }
  })

  // A continuous four-sided wire follows the two seats. No spring is stretched by scaling its gauge.
  function coil(g,x,base,top,r,wire,turns=3.5,color='chrome') {
    const n = Math.round(turns*10)
    let last
    for(let i=0;i<=n;i++) {
      const a=i*TAU*turns/n, z=mix(base,top,i/n)
      const row = [[r+wire,z],[r,z+wire],[r-wire,z],[r,z-wire]]
        .map(([rad,h])=>[x+rad*cos(a),rad*sin(a),h])
      if (last) for(let j=0;j<4;j++) g.quad(last[j],row[j],row[(j+1)%4],last[(j+1)%4],j===2?'steel':color)
      last=row
    }
  }

  register({
    id:'spring',name:'Spring',group:'Impact',size:49,duration:1.42,
    stages:{Ready:0,Approach:.31,Contact:touch,Compress:.47,Extend:.536,Settle:.68,Reset:1},
    audit:'A touch immediately launches the Ball up the authored axis. The red, blue and yellow pad has strong identity. Viewed from above it can pass for another bumper, and its own lid hides the coil. Pitch the head forward, expose the travel and aim the marking along the launch.',
    variants:[
      ['jump','Jump Jet','A broad flying arrow cuts across an angled red pad. The chrome helix expands from a navy cup under the leading edge.'],
      ['scissor','Hopscotch','A padded vaulting horse rides two folding scissor arms. The cream chevrons blink in sequence and the steel crossbars swing out on release.'],
      ['ribbon','Ribbon Rocket','Two outboard springs drive a peaked, forked striker with fin tips and a rising center stripe. The open waist keeps the mechanism visible.']
    ],
    draw(g,v,t,c) {
      const {action,crush,lit} = beat(t,c)
      const z=19.25+action*5.2, y=2+action*1.6
      const pitch=-.14+[.047,-.093,.138][c.motion]*crush
      const hot = lit?'lamp':'gold'
      if(v===0) {
        g.group(0,-5,0,0,0,0,()=>{
          turn(g,[[12.5,.2],[14,2,'ink'],[12.66,4.35,'blue'],[8.75,4.35,'gold'],[0,4.35,'ink']])
          g.disc(0,0,z*.46,3,z*.84,'ink',8)
          coil(g,0,4.5,z-1.1,8.7,1.13,2.25)
        })
        g.group(0,y,z,pitch,0,0,()=>{
          turn(g,[[0,-2.81],[17.71,-2.81,'ink'],[20,-1.47,'red'],[20,2.1,'red'],
            [18.52,3.95,'red'],[16.48,4.29,'gold'],[14.87,4.1,'gold'],[13.72,3.92,'ink'],[0,3.92,'blue']])
          g.poly(0,0,4.81,[[-11.75,-1.9],[0,12.67],[11.75,-1.9],[4.61,.12],
            [3.53,-10.51],[-3.53,-10.51],[-4.61,.12]],1.18,hot)
          g.poly(0,0,5.66,[[-8.26,0],[0,10.13],[8.26,0],[0,4.15]],.58,'white')
          for(const s of sides) g.box(s*17.27,0,4.31,2,6,.64,'white')
        },1,.76,1)
      } else if(v===1) {
        g.box(0,0,2,31,21,3.72,'ink',3.6)
        g.box(0,0,4.02,27,17,1.56,'blue',2.4)
        const leg = z-5.22
        const reach = Math.sqrt(23*23-leg*leg)*.5
        for(const y of [-6.6,6.6]) {
          for(const s of sides) {
            g.rod([s*reach,y+s,4.45],[-s*reach,y+s,z-1],1.68,s>0?'chrome':'steel',6)
            g.rod([s*reach,y-1.8,4.45],[s*reach,y+1.8,4.45],2.08,'red')
          }
          g.rod([0,y-3.1,4.28+leg/2],[0,y+3.1,4.28+leg/2],2.35,'gold')
        }
        g.group(0,y-1.92,z,pitch-.04,0,0,()=>{
          g.box(0,0,-.8,34,22,4,'rubber',2.7)
          g.box(0,0,1.32,40,24,4.67,'red',4.49)
          g.box(0,0,3.92,37.5,20.8,1.46,'gold',3.38)
          g.box(0,0,4.81,26.63,20.8,1.19,'blue',3.45)
          for(const i of [-1,1]) {
            g.arrow(0,i*4.01,5.65,19.65,8.4,.74, lit && (t<touch+.083)===(i<0) ? 'amber':'white')
            for (const s of sides) g.box(s*16,i*3.54,4.91,2.23,4.21,.93,'red',.5)
          }
        })
      } else {
        g.box(0,0,2,36,13,3.98,'blue',2.5)
        for(const s of sides) {
          g.disc(s*12,0,3.25,6,3,'ink',8)
          coil(g,s*12,4.67,z-1.14,4.5,1.12,2.5)
        }
        g.group(0,y-1.55,z,pitch,0,0,()=>{
          g.poly(0,0,0,[[-19,-7],[-19,5],[-3,16],[3,16],[19,5],[19,-7],
            [14,-11],[0,-4],[-14,-11]],5.69,'red')
          g.poly(0,0,3.06,[[-17,-6],[-17,4],[0,15.97],[17,4],[17,-6],[0,.32]],1.09,'blue')
          g.arrow(0,5.6,4.16,28.6,13,1.26,hot)
          g.poly(0,0,4.89,[[-4,-3],[0,-7],[4,-3],[0,8]],1.75,'white')
          for (const s of sides) g.box(s*17.4,.19,2.53,4.35,11.42,3.44,'gold',1.77)
        })
      }
      const result = bounce(c,t,0,20,PI/2,80)
      if(t>=touch) result.ball = [0,20+c.radius+300*(t-touch),c.radius,1-smooth(.25,.36,t-touch)]
      result.hits.push([touch+.055,0,20,z,'speed',PI/2])
      return result
    }
  })

  const points = [[-22.667,-24],[-9.333,24],[22.667,-24]]
  function wedge(scale, cut=0) {
    const corners = points.map(([x,y])=>[mix(-4,x,scale), mix(-8,y,scale)])
    if (!cut) return corners
    return corners.flatMap(([x,y],i)=>[2,1].map(n=>{
      const [u,v] = corners[(i+n)%3]
      return [mix(x,u,cut),mix(y,v,cut)]
    }))
  }
  register({
    id:'triangle_bumper',name:'Triangle bumper',group:'Impact',size:48,duration:1.55,
    stages:{Ready:0,Approach:.31,Contact:touch,Compress:.47,Rebound:.56,Settle:.72,Reset:1.14},
    audit:'All three edges rebound and score. The flat triangle emblem repeats the silhouette without showing how it works. Keep the pointed footprint and make the return mechanism visible inside it.',
    variants:[
      ['rail','Triple Tap','A three-post pop assembly. The tension band kicks the central token up, then passes a scoring pulse to the three brass ferrules.'],
      ['delta','Delta Kite','A split airfoil climbs to a raised spine. The two folded enamel wings hinge on the centerline and the racing stripes open like air brakes.'],
      ['chime','Dinner Bell','Three folded bars frame a suspended triangle. A rubber mallet recoils as the chime judders on its mounts.']
    ],
    draw(g,v,t,c) {
      const {action,crush,lit,turn:progress}=beat(t,c)
      const stroke = 2.45*action
      const d = t-touch
      g.poly(0,0,2.4,wedge(.91,.065),4.63,'ink')
      g.poly(0,0,5.51,wedge(.984),2.34,'steel')
      g.poly(0,0,8.29-1.42*crush,wedge(1),5.41-2.81*crush,['red','blue','pink'][v])
      g.poly(0,0,11.38-2.84*crush,wedge(.913,.042),1.25,'rubber')
      if (v===0) {
        const sockets = [[-15.31,-18.68],[-8.23,9.21],[11.74,-18.68]]
        for(let i=0;i<3;i++) {
          const [x,y]=sockets[i], [u,w]=sockets[(i+1)%3]
          g.rod([x,y,13],[u,w,13],2.47,'blue',6)
          g.rod([x,y,15],[u,w,15],.81,'mint',5)
          const light = pulse(t,touch+.06*(2-i),.18)
          g.group(x,y,10+light*1.72,0,0,0,()=>{
            turn(g,[[3.88,-1.58],[4.65,2.6,'ink'],[4.64,5.85,'gold'],[3.18,7.36,'gold'],
              [2.67,7.36,'blue'],[0,7.36,light>.52?'lamp':'white']],8)
          })
        }
        g.group(-4.28,-8.83,13+stroke,0,0,progress*PI,()=>{
          turn(g,[[8.22,-3.96],[8.22,2.22,'red'],[7.16,3.54,'white'],[6.28,3.61,'white'],[0,3.61,'blue']],10)
          g.poly(0,0,4.14,[[1.83,5.54],[-5.46,-1.02],[-1.28,-.33],[-1.98,-5.64],
            [5.51,1.14],[1.27,.72]],1.12,lit?'lamp':'gold')
        })
      } else if(v===1) {
        const z=12.38+stroke
        const rise=4.83+action*2.7
        const tip=[-9.16,19.12,z], tail=[-2.82,-21.95,z+rise]
        for(const s of sides) {
          const corner=[s*18.72,-21.95,z]
          g.tri(tip,corner,tail,s<0?'mint':'white')
          g.tri(corner,tail,[tail[0],tail[1],z-1.18],'steel')
          // Use the surface's barycentric coordinates so every stripe folds with the wing.
          function wing(f,g) {
            return tip.map((p,j)=>p+(corner[j]-p)*f+(tail[j]-p)*g+(j===2?.18:0))
          }
          g.quad(wing(.12,.12),wing(.30,.70),wing(.57,.43),wing(.32,.08),lit?'amber':'red')
          g.quad(wing(.52,.05),wing(.69,.31),wing(.81,.19),wing(.64,.02),'blue')
          g.rod(tip,corner,1.01,'gold',5)
          const jet=s<0?-11.6:8.42
          g.rod([jet,-20.3,10],[jet,-23.25,10],3.24,'steel',8)
          g.rod([jet,-22.96,10],[jet,-23.76,10],2.42,lit?'amber':'ink',8)
        }
        g.rod(tip,tail,1.72,'ink',6)
        g.rod([-4.82,-10,z+rise*.74],tail,2.5,lit?'lamp':'red',6)
      } else {
        const wave = d<0 ? 0 : sin(d*80)*exp(-d*7)
        g.poly(0,0,12.32+stroke,wedge(.81,.095),1.97,'blue')
        const corners = wedge(.65,.086)
        g.group(0,0,15.46+stroke,0,.065*wave,.075*wave,()=>{
          for(let i=0;i<5;i++){
            const [x,y] = corners[i], [u,w] = corners[i+1]
            g.rod([x,y,0],[u,w,0],2.26,lit?'lamp':'gold',8)
          }
          const [a,b]=corners[0], [u,w]=corners[5]
          g.rod([a,b,0],[u-7,w,0],2.26,lit?'lamp':'gold',8)
          g.rod([-14,-14,0],[-2.2+2.55*action,-6.27,1+.9*action],1.54,'white',6)
          g.sphere(-2.2+2.55*action,-6.27,2.57,5.63,'red',8)
          g.disc(-2.2+2.55*action,-6.27,7.75,2.21,.69,lit?'amber':'white',8)
        })
      }
      return bounce(c,t,6.667,0,Math.atan2(2,3),67)
    }
  })

  register({
    id:'moving_bumper',name:'Moving bumper',group:'Impact',size:90,duration:1.675,
    stages:{Patrol:0,Approach:.3,Contact:touch,Kick:.53,Turn:.85,Return:1.28},
    audit:'This scoring puck patrols horizontally. Its flat oval shows the contact span, but the original tiny arrows disappear in the glow. Put a moving bearing between two bold direction vanes and light the leading one.',
    variants:[['skate','Sidewinder','A roller skate with an open wheel well. Each change of direction hands the light to the opposite end while the bearing freewheels under the cap.']],
    draw(g,v,t,c) {
      const {action,crush,lit}=beat(t,c)
      const phase=(t-touch)*3.75
      const offset=24*sin(phase)
      g.group(offset,0,0,0,0,0,()=>{
        g.group(0,0,0,0,0,0,()=>{
          turn(g,[[23,.24],[28,2.8,'steel'],[32,5.56,'rubber'],[32,10.22,'red'],
            [30,12,'red'],[26,13,'gold'],[0,13,'ink']],16)
        },1,.48,1-.16*crush)
        for(const s of sides) {
          const lead=cos(phase)*s>0
          const x=s*19
          g.group(x,0,13+1.89*action,0,0,-s*PI/2,()=>{
            g.poly(0,0,0,[[-8.73,-7],[8.73,-7],[6.79,1.86],[0,9.4],[-6.79,1.86]],3.07,'blue')
            g.arrow(0,.27,2.12,12.51,11.53,1.42,lead?(lit?'lamp':'gold'):'steel')
          })
        }
        g.group(0,0,13+2.79*action,0,0,-offset*.12,()=>{
          turn(g,[[11.46,-3],[11.27,1.28,'white'],[9.76,3.5,['white','mint']],
            [6.8,3.5,'white'],[5.6,2.34,'steel'],[0,2.34,'ink']])
          g.disc(0,0,3.52,4.37,2.54,lit?'lamp':'red',6)
          g.box(0,0,4.86,5.84,1.46,.38,'ink')
        })
      })
      return bounce(c,t,0,15.36,PI/2,82)
    }
  })

  register({
    id:'slingshot',name:'Directional slingshot',group:'Impact',size:80,duration:1.28,
    stages:{Ready:0,Approach:.32,Contact:touch,Load:.461,Fire:.514,Reset:.7},
    audit:'Only the straight front edge fires. The original slim rail and floating chevron hide that distinction. Leave both ends and the back dark, with a bright tension band across the live edge.',
    variants:[['bow','Snap Bow','A pair of cleats pulls a red rubber strip taut. The central release shoe dips, slaps forward and draws the twin braces back into their sockets.']],
    draw(g,v,t,c) {
      const {action,lit}=beat(t,c)
      const stretch=3.12*action
      g.poly(-36,0,1.56,capsule(72,4),3.08,'ink')
      g.box(0,-2.31,5.32,69,2.96,5.52,'rubber',.64)
      for(const s of sides) {
        g.disc(36*s,0,6.67,4,8.62,'blue',10)
        g.disc(36*s,0,11.69,3.25,1.63,'gold',8)
        g.disc(36*s,0,12.92,1.59,1.08,'ink',6)
        g.rod([s*35,2.31,9.33],[s*4,2.31+stretch,9.33],1.75,lit?'amber':'red',8)
        g.rod([s*27,-2,7.25],[s*7,stretch,10.55],1.19,'chrome',6)
        g.group(s*29,0,7,0,0,0,()=>{
          g.box(-s*1.65,0,0,9.61,7.8,8.73,'blue',1.22)
          g.arrow(-s*1.65,0,4.66,7.36,6.58,.87,lit?'lamp':'white')
        })
      }
      g.group(0,stretch,9,0,0,0,()=>{
        g.box(0,0,0,17,7.8,6.82,'red',1.4)
        g.poly(0,0,3.7,[[-8,-3.83],[8,-3.83],[8,1.22],[0,5.22],[-8,1.22]],1.46,'gold')
        g.arrow(0,0,4.97,13,6.93,1.21,lit?'lamp':'blue')
      })
      const shot=bounce(c,t,0,4,PI/2,110)
      if(t>=touch)shot.ball=[0,4+c.radius+650*(t-touch),c.radius,1-smooth(.16,.27,t-touch)]
      shot.hits.push([touch,0,5,12,'speed',PI/2])
      return shot
    }
  })


  function plunger(g,v,pull,lit) {
    // At full compression the head sits five pixels in front of the seat.
    const head=-70-pull
    if(v===0) {
      g.box(0,-95.12,5.75,16,3.54,10.43,'red',1.22)
      g.rod([0,-94.5,6.6],[0,head,6.6],1.61,'steel')
      g.group(0,-95.12,6.6,-PI/2,0,0,()=>{
        coil(g,0,.44,head+92.47,4.38,.93-.46*pull/19.2,2.8)
      })
      g.rod([0,head-3,6.6],[0,head,6.6],6.42,'rubber',10)
      g.rod([0,head-3.68,6.6],[0,head-2.37,6.6],6.78,lit?'lamp':'gold',10)
    } else if(v===1) {
      g.box(0,-95.4,6,16.58,3.16,11.58,'gold',1.2)
      const steps=6, space=(head+91.4)/steps
      const sleeves=[[6,0]]
      for(let i=0;i<steps;i++) sleeves.push([6-.61*i,space*(i+1),i%2?'chrome':'red'])
      g.group(0,-94.21,6,-PI/2,0,0,()=>turn(g,sleeves,8))
      g.box(0,head-2,6,16,4,11,'blue',1.6)
      g.box(0,head-1,6,13,2,12,'red',.67)
    } else {
      for(const s of sides) {
        g.rod([s*5.7,-95.8,5],[s*5.7,head,5],2.08,'chrome',6)
        g.rod([s*5.7,-96,5],[s*5.7,head*.7-28.8,5],3.05,'gold',6)
      }
      g.box(0,head-2,5.28,17,4,10.4,'rubber',1.8)
      g.box(0,head-2,10.37,16,2.77,1.68,lit?'lamp':'mint')
    }
  }

  function runway(g,traffic,charge,shot,ready) {
    g.box(0,0,0,40,194,1.42,'blue',3.3)
    for(const s of sides) {
      g.box(s*17.4,0,2.83,5.28,192,5.29,'ink')
      g.box(s*16.36,0,5.63,2.31,192,.65,'white')
      g.poly(0,0,6.25,[[s*9,-96],[s*20,-96],[s*20,-36],[s*12,-51]],6,'ink')
      g.poly(0,0,9.42,[[s*9.31,-96],[s*18.72,-96],[s*18.72,-41],[s*12,-51]],.67,'red')
      g.box(s*14.63,-73,9.42,7.88,38,1.6,'ink',2.4)
      for(let n=0;n<4;n++){
        const active=ready && charge>n*.25
        g.box(s*14.63,-61-n*8,10.66,5.51,6.24,.92,active ? n===3?'lamp':'amber':'steel')
      }
    }
    for(let i=0;i<4;i++) g.arrow(0,-31+i*28,1,22,16,0,traffic(-31+i*28)?'lamp':'mint')
    for(let j=0;j<2;j++)for(let i=0;i<6;i++) {
      g.box(-12.5+i*5,78+j*5,1.1,5,5,0,(i+j)%2?'ink':'white')
    }
    for(const s of sides){
      g.group(s*14.63,73,4,0,0,0,()=>{
        const kick=1.81*pulse(shot,.366,.15)
        g.poly(0,0,2.66+kick,[[s*-2,-21],[s*5,-13],[s*5,22],[s*-4,22],[s*-4,3]],7.81,'white')
        g.box(0,10,7.39+kick,7.61,18,2.54,'red',1.66)
        g.box(0,13,8.89+kick,5.82,5,.88,traffic(89)?'lamp':'blue')
      })
    }
  }

  function carnival(g,traffic,charge,shot,ready) {
    g.box(0,0,0,39.6,194,1.38,'gold',5.51)
    g.box(0,0,.62,32,193,.87,'ink',3.31)
    g.box(0,14.4,1.17,24,161,.41,'red',2)
    for(let i=0;i<3;i++) {
      const y=1+i*29
      g.star(0,y,1.59,11,0,traffic(y)?'lamp':'gold',4)
      g.star(0,y,1.91,6,0,'white',4)
    }
    for(const s of sides) {
      g.rod([s*17,-91,3],[s*17,91,3],2.6,'gold')
      g.box(s*15,-66,4.71,10,59,9.19,'blue',4.32)
      for(let i=0;i<4;i++) {
        const lens=charge>i*.25 && ready?'lamp':'pink'
        g.group(s*15,-47-i*13,8.94,0,0,0,()=>{
          turn(g,[[4.42,0],[3.82,1.76,'gold'],[2.62,3.36,lens],[0,3.36,lens]],8)
        })
      }
    }
    for (let i=0;i<2;i++) {
      const y=-25+i*106
      g.group(0,y,2,0,0,0,()=>{
        const r=18.37+1.53*pulse(shot,.084+i*.25,.145)
        g.group(0,0,0,PI/2,0,0,()=>{
          g.ring(0,0,0,r,r-4,9.28,'blue',10,0,PI)
          g.ring(0,0,-5,r+.46,r-4.46,2,'gold',10,0,PI)
          g.ring(0,0,5,r+.46,r-4.46,2,'gold',10,0,PI)
        })
        g.box(0,0,r-1,13.68,12.38,4.44,'red',2.04)
        g.star(0,0,r+1.57,6.88,0,traffic(y)?'lamp':'white')
      })
    }
  }

  function feeder(g,traffic,charge,shot,ready) {
    g.box(0,0,0,39.62,194,1.81,'rubber',5.71)
    g.box(0,11.52,.98,19,162,.46,'blue')
    for(let i=0;i<8;i++) {
      const y=-49+i*19
      g.arrow(0,y,1.58,15.51,11.23,0,traffic(y)?'lamp':'mint')
    }
    for(const s of sides) {
      g.box(s*15,-73.8,4,9.71,43.6,7.42,'red',2.82)
      for(let i=0;i<4;i++) {
        g.box(s*15,-59.6-i*9,8.32,7.45,7.16,1.87,ready && charge>.25*i?'lamp':'ink')
      }
      for(let i=0;i<3;i++) {
        const y=-30+i*51
        g.box(s*15,y,4.66,9.75,40.31,8.75,'gold',2.4)
        g.box(s*15,y,9.26,7.3,31.68,1.43,'steel')
        for(const tip of sides) g.box(s*15,y+tip*16.77,10,6.68,3.41,2.17,'ink')
        const feed=charge*PI+clamp(shot,0,.51)*28
        g.group(s*14.34,y,10.73,0,0,s*feed,()=>{
          turn(g,[[6.43,-3.1],[6.58,1.23,'ink'],[6.15,2.74,['white','blue']],
            [3.87,2.67,'blue'],[2.53,3.81,'chrome'],[0,3.81,traffic(y)?'lamp':'red']],8)
        })
      }
    }
  }

  register({
    id:'launch_tube',name:'Launch tube & plunger',group:'Impact',size:194,duration:2.27,
    stages:{Dock:0,Hold:.2,Half:.8,Charged:1.393,Release:1.4,Stroke:1.43,Run:1.63,Exit:1.8,Reset:2.13},
    audit:'The real dock catches returns and pulls the Ball back with charge. The old track follows the terrain beautifully, but the plunger gets lost in the deck. Frame the stroke between two four-step meters. This bench shows a full 1.2 second charge on a straight 160 px lane.',
    variants:[
      ['grid','Grid Start','A wind-up race track with checkered finish tape. The exposed coil squeezes into a red socket and the two fairings pop as the shot leaves.'],
      ['midway','Big Top','A telescoping plunger slides through a parade of brass bulbs. The star crests spring apart when the Ball passes beneath them.'],
      ['mill','Speed Mill','Twin hydraulic rods feed a row of opposing flywheels. Six striped hubs wind up slowly, then race with the shot.']
    ],
    draw(g,v,t,c) {
      const charge=clamp((t-.2)/1.2)
      const shot=t-1.4
      const time=clamp(shot,0,1)
      const distance=410*time-27.5*time*time
      const pull=charge*19.2*(1-clamp(distance/22))
      const y=-63+distance-pull
      const ready=shot<.4
      const traffic = line => {
        if(shot<0) return charge>.97 || c.motion===1 && line<charge*137-52
        if(c.motion===0)return Math.abs(line-y)<26
        if(c.motion===1)return shot<.46 && line<=y
        return Math.abs(line-y)<13 || Math.abs(line-y+43)<16
      }
      const deck = [runway,carnival,feeder][v]
      deck(g,traffic,charge,time,ready)
      plunger(g,v,pull,shot>0 && shot<.08)
      return {
        ball:[0,y,c.radius+1,1-smooth(.53,.73,shot)],
        hits:[[1.18,0,-83,9,'charge'],[1.4,0,-71,9,'speed',PI/2],[1.8,0,94,8,'speed',PI/2]]
      }
    }
  })

  register({
    id:'spawn',name:'Checkpoint seat',group:'Impact',size:28,duration:1.16,
    stages:{Ready:0,Count:.18,Drop:.35,Retract:.43,Clear:.57},
    audit:'The broken brackets mark a waiting Ball when there is no tube. Keep the gaps so the seat cannot read as a collectible. The transfer timer releases the Ball into gravity with no launch force.',
    variants:[['clasp','Safety Catch','Four soft catches curl around the waiting Ball. Their tabs count down in pairs, then the feet fold flat and disappear.']],
    draw(g,v,t,c) {
      const open=smooth(.35,.52,t)
      if(open<1) for (let i=0;i<4;i++) {
        const angle=(i+.5)*PI/2
        g.group(0,0,.22,0,0,angle,()=>{
          g.group(9+2*open,0,0,0,.67*open,0,()=>{
            g.box(0,0,1.18,5.32,7.62,2.24,'ink',.84)
            g.box(-.89,0,2.63,2.63,7.87,2.58,'mint',.56)
            g.box(1.37,0,2.79,1.78,5.72,1.38,t>.09*(1+i%2)?'lamp':'gold')
          },1-open,1-open,1-open)
        })
      }
      return {ball:[0,-87.5*Math.max(0,t-.35)**2,c.radius,1-smooth(.87,1.02,t)], hits:[[.35,0,0,2,'recover']]}
    }
  })

})()
