// Table furniture, paved routes and objectives. Positions are in Act pixels.
// Each clip observes an example event timeline. None of the art owns a hit test.
(() => {
  const { PI, sin, cos, abs, atan2, hypot } = Math
  const sides = [-1, 1]
  const turn = (g, n, offset, fn) => {
    for (let i = 0; i < n; i++) g.group(0, 0, 0, 0, 0, offset + i * TAU / n, () => fn(i))
  }
  const at = (g, xyz, run) => g.group(...xyz, 0, 0, 0, run)
  const repeat = x => x - Math.floor(x)
  const swell = (t, a, b, d) => smooth(a, a + d, t) * (1 - smooth(b, b + d, t))

  // The force arrow is solid with a forked tail. The score and routing
  // hardware use smaller, open chevrons, so these still read from far away.
  function dart(g, x, y, z, w, h, color) {
    const a = w / 2, b = h / 2
    g.poly(x, y, z, [[0,b],[-a,0],[-a*.4,0],[-a*.4,-b],[0,-b*.62],
      [a*.4,-b],[a*.4,0],[a,0]], .68, color)
  }

  function sprint(g, kick, hot) {
    // Two air intakes carry the aft wing. Hinged fins pull away from the lane.
    g.poly(0, 0, 1.4, [[-19,-16],[-20,9],[-8,17],[8,17],[20,9],[19,-16],[0,-12]], 2.8, 'ink')
    for (const s of sides) {
      g.group(s * 17, -2, 1.2, 0, -s * kick * .26, s * kick * .17, () => {
        g.poly(0, 0, 1.9, [[-4,-11],[-3,9],[0,16],[4,9],[8,-13],[5,-16],[-1,-16]], 3.8, 'red')
        g.poly(0, 0, 4.1, [[-1,-9],[0,13],[5,-9]], .7, 'white')
        g.poly(0, 0, 4.6, [[.5,-9],[1,4],[3.6,-9]], .5, 'gold')
        g.group(2, -15.5, 2.8, PI / 2, 0, 0, () => {
          g.disc(0, 0, 0, 4, 4, 'steel', 8, 4.6)
          g.disc(0, 0, 2.1, 3.4, .45, 'ink', 8)
          g.disc(0, 0, 2.4, hot ? 2.65 : 1.7, .3, hot ? 'lamp' : 'amber', 8)
        })
      }, s, 1, 1)
    }
    g.arrow(0, -9, 3.1, 23, 9, .8, hot ? 'lamp' : 'red')
    dart(g, 0, 2 + kick * 2, 3.45, 28, 26, 'gold')
    dart(g, 0, 2 + kick * 2, 4.18, 19, 20, hot ? 'lamp' : 'white')
  }

  function roll(g, spin, hot) {
    g.box(0, 0, 1, 46, 34, 2, 'ink', 4)
    for (const s of sides) {
      g.box(s*21, 0, 3, 8, 36, 6, 'blue', 2)
      g.box(s*21, 0, 6.2, 6, 33, .6, 'gold', 1)
      g.box(s*21, 0, 6.65, 3.5, 30, .5, 'ink', 1)
    }
    for (let i = -1; i <= 1; i++) {
      // The rubber drums rotate on X. Contrasting bands chase the Ball.
      g.group(0, 11*i, 2.8, 0, PI / 2, 0, () => {
        g.disc(0, 0, 0, 4.9, 35, 'rubber', 10)
        // The narrow metal sleeves meet the chassis. Their caps are internal.
        for (const s of sides) for (let k=0;k<10;k++) {
          const end = (i,z) => [5.15*cos(i*TAU/10),5.15*sin(i*TAU/10),s*z]
          g.quad(end(k,13.4),end(k,17.1),end(k+1,17.1),end(k+1,13.4),'chrome')
        }
      })
      g.group(0, 11*i, 2.8, -spin + .2*i, 0, 0, () => {
        turnDrum(g, hot)
      })
      for (const s of sides) g.disc(s*21, 11*i, 7.1, 1.25, .6, hot ? 'lamp' : 'cyan', 6)
    }
  }

  function turnDrum(g, hot) {
    // Paint two opposed arrows directly around the drum.
    const p = (x, a) => [x, 5.37*sin(a), 5.37*cos(a)]
    for (const a of [0, TAU/3, TAU*2/3]) for (const s of sides) {
      for (let i=0; i<3; i++) for (let k=0; k<2; k++) {
        const corner = (j, dy) => p(s * j * 4.2, a + .78 - j * .33 - dy*.375)
        g.quad(corner(i,k), corner(i+1,k), corner(i+1,k+1), corner(i,k+1), hot ? 'lamp' : 'cyan')
      }
    }
  }

  function feathers(g, t, kick) {
    g.poly(0, 0, 1.3, [[0,18],[-22,10],[-22,-16],[0,-9],[22,-16],[22,10]], 2.6, 'ink')
    for (const s of sides) {
      g.group(s*20, -2, 0, 0, 0, -.13*s, () => {
        g.box(0, 0, 2, 6, 28, 4, 'steel', 2)
        g.box(0, 0, 4, 4.5, 25, 2, 'pink', 1)
        g.disc(0, -9, 5, 1.6, 1.5, 'gold', 6)
      })
    }
    for (let i = 0; i < 3; i++) {
      const snap = pulse(t, .39 + i*.047, .19)
      const y = -10 + 9.5 * i + kick
      g.group(0, y, 4.5 + snap, .26*snap, 0, 0, () => {
        const w = 17 + 2*i
        const plate = [[0,9],[-w,0],[-w,-7],[0,1.5],[w,-7],[w,0]]
        g.poly(0, 0, 0, plate, 3.6, ['blue','mint','gold'][i])
        g.poly(0, 0, 2, [[0,7],[-w+2,-1],[-w+2,-4],[0,3.8],[w-2,-4],[w-2,-1]], .55, snap ? 'lamp' : 'white')
      })
    }
  }

  register({
    id: 'dash_panel', name: 'Dash panel', group: 'Travel', size: 50, duration: 1.58,
    stages: {Ready:0, Approach:.29, Boost:.44, Sprint:.53, Cooldown:.61, Reset:1.19},
    audit: 'Swept entry adds speed and steers toward the arrow. The cyan paint reads well. Give that flat strip a drive train, with a burst on entry and no hold.',
    variants: [
      ['firebird','Firebird GT','A forked launch mark between swept tailfins. Twin bell nozzles burn once and the intakes kick apart.'],
      ['rolling-road','Rolling Road','Three rubber rollers carry wraparound arrows. The incoming shot spins the drums up together.'],
      ['skipjack','Skipjack','Nested V plates flick up from tail to nose, like graduated keys on a mechanical organ.']
    ],
    draw(g, v, t, c) {
      const wave = [.21, .39, .16][c.motion]
      const hot = t >= .44 && t < .62
      const kick = pulse(t, .44, wave)
      const spin = 1.3*t + TAU * [1,3,2][c.motion] * (1-(1-clamp((t-.44)/.57))**3)
      if (v === 0) sprint(g, kick, hot)
      if (v === 1) roll(g, spin, hot)
      if (v === 2) feathers(g, t + (wave - .21) * .22, kick)
      const y = -25 + (t-.44) * (t < .44 ? 68 : 376)
      const lift = swell(y, -31, 16, 15)
      return {ball:[0, y, c.radius + lift * (v ? 7 : 4), 1-smooth(43,60,y)], hits:[[.44,0,-15,6,'speed',PI/2]]}
    }
  })

  const polarity = repel => repel ? '#ff673b' : '#9970ff'
  function pole(g, z, repel, active, width) {
    const d = width / 2
    g.disc(0, 0, z, d, 4, 'ink', 12, d*.89)
    g.disc(0, 0, z+2, d*.8, 2, active ? polarity(repel) : 'steel', 12)
    g.box(0, 0, z+3.45, d*1.23, d*.3, 1, 'lamp')
    if (repel) g.box(0, 0, z+3.55, d*.3, d*1.23, 1, 'lamp')
  }

  function horseshoe(g, repel, charge) {
    g.disc(0, 0, 1, 31, 3, 'rubber', 12, 27)
    g.group(0,-6,5,0,0,(repel ? -1 : 1)*charge*.15, () => {
      for (const side of sides) {
        const color = side < 0 ? 'red' : 'blue'
        g.group(0, 0, 0, 0, 0, 0, () => {
          g.ring(0,0,0,28,13,9,color,5,-PI/2,0)
          g.ring(0,0,4.7,24,21,1,'white',5,-PI/2,0)
          g.box(20.5,10,0,15,20,9,color)
          g.box(20.5,17,0,16,5,10,'gold')
          g.box(20.5,24 + charge*4,0,16,12,11,'chrome',2)
          g.box(20.5,29 + charge*4,0,13,2,12,charge ? 'lamp' : 'steel')
        }, side, 1, 1)
      }
    })
    pole(g, 6+charge*2, repel, charge, 25)
  }

  function cyclone(g, repel, charge, phase) {
    g.disc(0,0,2.4,34,5,'ink',16,33)
    g.ring(0,0,5,33,30,4,'gold',16)
    g.ring(0,0,5,30,26,2,polarity(repel),16)
    turn(g, 6, phase, i => {
      g.group(0,0,6,0,-.2,0,() => {
        g.poly(0,0,0,[[0,6],[12,16],[15,23],[6,27],[-2,27],[-7,21],[-7,9]],3,i%2 ? 'white' : 'mint')
        g.poly(0,0,1.9,[[2,12],[12,22],[6,24]],.9,'steel')
      })
    })
    pole(g,10+charge*2,repel,charge,24)
  }

  function needle(g, repel, charge, phase) {
    const push = (repel ? 1 : -1) * charge
    turn(g, 3, 0, () => {
      g.box(0,20,2,10,36,4,'steel')
      g.box(0,23,4,5,29,1,'ink')
      g.group(0,35 + 7*push,6,0,0,0,() => {
        g.poly(0,0,0,[[-12,-2],[0,-11],[12,-2],[10,6],[-10,6]],9,'red')
        g.poly(0,0,5,[[-8,-2],[0,-8],[8,-2],[7,4],[-7,4]],2,'gold')
        g.box(0,1,6.6,10,3,1.6,'ink')
        g.box(0,1,7.6,7,2,1.1,charge ? 'lamp' : polarity(repel))
      })
    })
    g.disc(0,0,5,19,6,'ink',12,16)
    turn(g, 2, phase, i => {
      g.poly(0,0,10,[[0,25],[-10,0],[10,0]],4,i ? 'white' : 'red')
      g.poly(0,0,12.4,[[0,21],[-4,12],[4,12]],1,'gold')
    })
    pole(g,14,repel,charge,22)
  }

  function field(g, t, c, charge, v) {
    // Sparse rim and inward/outward travelling marks leave the floor readable.
    const sign = c.repel ? 1 : -1
    const glow = polarity(c.repel)
    const phase = repeat(t*.73 + charge*.06)
    const n = [4,6,8][v]
    turn(g, n, v === 1 ? sign*t*.36 : 0, i => {
      if (v === 0) {
        g.ring(0,0,.45,100,96,0,glow,7,.13,1.44)
        g.box(0,97,.75,24,7,1.5,'ink',2)
        for (const s of sides) g.box(6*s,97,1.9,10,5,1.5,s < 0 ? 'red' : 'blue')
      } else if (v === 1) {
        const p = (j,r) => [r*sin(j*.177),r*cos(j*.177),.7]
        for (let j=0;j<5;j++) {
          g.quad(p(j,100),p(j+1,100),p(j+1,90+j*2),p(j,88+j*2),glow)
        }
        g.arrow(0,93,1.2,14,9,0,'lamp',-PI/2)
      } else {
        g.ring(0,0,.7,100,97,0,glow,4,.09,.69)
        g.poly(0,97,1,[[0,5],[6,0],[0,i%2 ? -7 : -16],[-6,0]],0,i%2 ? 'chrome':'lamp')
      }
      const y = 53 + 32*(sign > 0 ? phase : 1-phase)
      const a = sign > 0 ? 0 : PI
      const w = 22 + 7*charge
      g.arrow(0,y,2,w,14,0,glow,a)
      if (charge > .2) g.arrow(0,y-sign*10,2,w*.68,8,0,'lamp',a)
    })
  }

  // Isolate the signed force in PinballMechanics.magnetic_acceleration. These
  // two tabletop shots omit gravity. Slightly different entry speeds align
  // their crossings with the same cue sheet without changing the force.
  function fieldTrial(repel) {
    let x = -48, y = -Math.sqrt(100**2-48**2), dx = 0, dy = repel ? 145 : 166
    const poses=[[x,y]]
    for (let i=0;i<132;i++) {
      const d = hypot(x,y)
      const signed = (repel ? 260 : -260) * clamp(1-d/100) / Math.max(20,d)
      dx += signed*x/120
      dy += signed*y/120
      x += dx/120
      y += dy/120
      poses.push([x,y])
    }
    return t => {
      const k=(t-.26)*120, i=clamp(Math.floor(k),0,poses.length-2)
      return poses[i].map((p,j) => mix(p,poses[i+1][j],k-i))
    }
  }
  const pullPath=fieldTrial(false), pushPath=fieldTrial(true)

  register({
    id:'magnetic_field', name:'Magnetic field', group:'Travel', size:200, duration:2.1,
    stages:{Idle:0, Entry:.26, Influence:.58, Closest:.81, Exit:1.36, Recovery:1.6},
    audit:'The thin perimeter preserves floor detail but its tiny hub vanishes. Watch the signed source bend the shot. Gravity is off for this isolated 260 px/s² field trial.',
    variants:[
      ['horseshoe','Horsepower','An enamel horseshoe with sliding pole shoes. Purple marks funnel inward. Orange marks run outward.'],
      ['cyclone','Cyclone Six','Six curved fan blades scoop or expel air. Watch the flywheel coast after a close pass.'],
      ['compass','Compass Rose','Three pole carriages on exposed tracks chase the north needle. Their stroke reverses with polarity.']
    ],
    draw(g, v, t, c) {
      const charge = swell(t,.26,1.36,.18)
      const phase = (c.repel ? 1 : -1) * (t*.98 + [2,8,4][c.motion]*smooth(.26,1.68,t))
      if (v === 0) horseshoe(g,c.repel,charge + .2*charge*sin(phase*4))
      if (v === 1) cyclone(g,c.repel,charge,phase)
      if (v === 2) needle(g,c.repel,charge,phase*.69)
      field(g,t,c,charge,v)
      const path = c.repel ? pushPath : pullPath
      const event = c.repel ? 'push' : 'pull'
      return {ball:[...path(t),c.radius+5,1-smooth(1.57,1.85,t)],
        hits:[[.26,...path(.26),4,event,PI/2],[.81,0,0,18,event,PI],[1.36,...path(1.36),4,'recover',PI/2]]}
    }
  })

  // Matching inset plates are the pair identifier. Only OUT has a launch arrow.
  function iris(g, color, open, phase) {
    g.disc(0,0,1.6,20,3,'ink',12,18)
    g.disc(0,0,3.3,15,1,color,12)
    g.ring(0,0,4,19,14,2,'gold',12)
    turn(g,6,phase,() => {
      g.group(0,14+4*open,5,0,0,-.86*open, () => {
        g.poly(0,0,0,[[0,-11],[8,-6],[8,3],[2,7],[-5,4],[-5,0]],2.2,'blue')
        g.poly(0,0,1.3,[[0,-8],[6,-4],[6,2],[2,4],[-2,2]],.6,color)
        g.disc(2,2,1.8,1.9,.65,'lamp',6)
      })
    })
  }

  function mailbox(g, color, open, out) {
    g.box(0,0,2,34,32,4,'ink',6)
    g.box(0,0,4,32,28,2,color,5)
    for (const s of sides) {
      g.group(0,0,0,0,0,0, () => {
        g.poly(0,0,3,[[12,-8],[27,10],[14,8]],3,'gold')
        g.poly(0,0,5,[[12,-6],[25,8],[14,6]],2,'white')
        g.poly(0,0,3,[[12,-13],[24,1],[13,-1]],3,'gold')
        g.poly(0,0,5,[[12,-11],[22,-1],[13,-3]],2,'white')
        g.box(14,0,6,6,28,6,color,2)
        g.box(14,0,9,3,9,1,'white')
      },s,1,1)
      g.group(0,s * (6 + open*4),5.5,0,0,s < 0 ? PI : 0,() => {
        const a = s < 0 ? -9 : -2
        const b = s < 0 ? -2 : -9
        g.poly(0,0,0,[[-12,a],[0,b],[12,a],[12,7],[-12,7]],3,'ink')
        g.poly(0,0,1.7,[[-11,a+1],[0,b+1],[11,a+1],[11,6],[-11,6]],1,s < 0 ? color : 'white')
      })
    }
    g.arrow(0, out ? 10 : -10, 8, 13, 7, .8, 'red')
  }

  function gyro(g, color, open, phase) {
    g.disc(0,0,1,16,2,'rubber',10)
    g.ring(0,0,2.2,15,10,2,color,10)
    g.disc(0,0,2.5,9,3,'ink',10)
    turn(g, 3, phase, () => {
      g.group(0,14,4,-.17-open*.68,0,0, () => {
        g.poly(0,0,0,[[-8,-2],[0,-7],[10,-5],[13,0],[4,6],[-5,6]],4,'steel')
        g.poly(0,0,2,[[-6,-1],[0,-5],[8,-4],[10,-1],[4,4],[-4,4]],2,color)
        g.box(1,1,3.3,8,2,1,'lamp')
      })
    })
    // Two perpendicular bows tilt together, but leave the centre open on arrival.
    g.group(0,0,9,(1-open)*.68,0,-phase,() => {
      g.ring(0,0,0,12,9.5,2.5,'gold',10)
      for (const s of sides) g.disc(s*10.8,0,0,2.3,4,'white',6)
    })
  }

  register({
    id:'teleporter', name:'Teleporter pair', group:'Travel', size:188, duration:1.75,
    stages:{Idle:0, Approach:.48, Departure:.63, Arrival:.64, Form:.73, Interlock:.96, Reset:1.47},
    audit:'Transfer is instantaneous from entrance contact to the exit arrow. Both original rings are legible, though it is easy to miss the link. Match their mechanisms and echo the transfer with a short line of lights.',
    variants:[
      ['iris','Shutterbug','Six shutter petals peel away from the aperture and snap shut behind the transfer.'],
      ['airmail','Air Mail','A pair of winged postboxes. The folds of the envelope separate to send the Ball and seal on arrival.'],
      ['gimbal','Gyro Relay','Three slanted scoops on a rotating dock and a hinged brass orbit fold into alignment.']
    ],
    draw(g, v, t, c) {
      const release = .64
      for (const out of [false,true]) {
        const x = out ? 75 : -75
        const age = t - release - (out ? .025 : -.15)
        const open = swell(age,-.05,[.18,.09,.26][c.motion],.13)
        const phase = (out ? -1 : 1)*(.48*t + [1.05,.48,2.09][c.motion]*smooth(-.1,.24,age))
        const color = out ? '#36efd2' : '#f47eff'
        const size = out ? .66 : 1
        g.group(x,0,0,0,0,0,() => {
          if (v === 0) iris(g,color,open,phase)
          if (v === 1) mailbox(g,color,open,out)
          if (v === 2) gyro(g,color,open,phase)
        }, size, size, size)
        if (out) {
          dart(g,x,24+open*4,2,20,19,'ink')
          dart(g,x,24+open*4,2.8,14,15,color)
        }
      }
      // These lights are a pairing cue. There is no interpolated Ball in transit.
      for (let i=0; i<5; i++) {
        const light = pulse(t,.57 + .036*i,.31)
        const x = -44 + i*22
        if (light > .01) g.arrow(x,0,2,light*9,light*8,1.5,i < 2 ? '#f47eff' : '#36efd2',-PI/2)
      }
      const a = t-release, y = a*78
      const ball = a < 0 ? [-75,y-25,c.radius,1-.48*smooth(-.072,0,a)] :
        [75,y,c.radius+5,.55+.45*smooth(0,.086,a)-smooth(45,76,y)]
      return {ball,hits:[[release,-75,-16,6,'warp',PI/2],[release,75,0,7,'recover',PI/2]]}
    }
  })
  // Connected bands let a single stamped edge catch light without a second torus.
  function rolledEdge(g, sections, count) {
    let prev
    for (const [r,z,shade] of sections) {
      const row = Array.from({length:count}, (_,i) => [r*cos(TAU*i/count),r*sin(TAU*i/count),z])
      if (prev) for (let i=0; i<count; i++) {
        const j=(i+1)%count
        g.quad(prev[i],prev[j],row[j],row[i],Array.isArray(shade) ? shade[i%shade.length] : shade)
      }
      prev = row
    }
  }

  function jewel(g, v, t, x, age, ball, twist=v) {
    const u = clamp(age / .2)
    if (u >= 1) return
    const lift = sin(PI*u)
    const size = 1+.17*lift-.78*smooth(.7,1,u)
    g.group(mix(x,ball[0],u*u), 0, mix(6,ball[2],u*u)+(twist?2:4)*lift,
      PI/2, twist ? -.7*lift : 0, t*TAU*.75+u*(twist ? TAU : PI),
      () => {
        if (v) {
          const stripe = ['lamp','#fe7a00','#ffbf00']
          rolledEdge(g, [[4.5,-.62],[4.5,.62,'#5b2b08'],[3.75,1.43,stripe],[2.5,.64,'#ffd53d'],
            [2.5,-.64,'#e46f05'],[3.75,-1.43,'#ffbf00'],[4.5,-.62,stripe]],12)
        } else {
          rolledEdge(g, [[4.5,-.46],[4.5,.46,'#60240a'],[3.9,1.08,'#ffb300'],[2.86,1.08,'#fff296'],
            [2.4,0,'#9b410b'],[2.86,-1.08,'#ffbf00'],[3.9,-1.08,'#fff296'],[4.5,-.46,'#ffa600']],12)
        }
        const star = Math.max(0,cos(t*TAU*1.5))**8
        if (star > .05) g.star(-2.44,2.6,1.3,1.79*star,0,'lamp',4)
      },size,size,size)
  }

  register({
    id:'ring', name:'Ring pickup', group:'Objectives', size:26, duration:1.32,
    stages:{Spin:0, Approach:.47, Claim:.6, Scoop:.7, Collected:.8},
    audit:'A physical pickup gives score and Special charge. Keep the 12-sided opening and shared spin. A rolled edge and timed glint separate it from gold floors.',
    variants:[
      ['honey','Honey Dip','Amber undercut, warm foil face and one sharp glint. The Ring hops into the Ball in the existing 0.20 seconds.'],
      ['citrus','Citrus Twist','A segmented orange peel rolls around the bevel. It doubles as a speed cue on longer Ring trails.']
    ],
    draw(g, v, t, c) {
      const ball = [-11.5 + (t-.6)*40,0,c.radius,1-smooth(.97,1.25,t)]
      jewel(g,v,t,0,t-.6,ball,c.motion)
      return {ball,hits:[[.6,0,0,7,'score',PI/2]]}
    }
  })

  function link(g, t) {
    // The meter represents the already armed Link. It vanishes when consumed.
    const lift = smooth(1.02,1.28,t)
    if (lift < 1) g.group(0,12 + 8*lift,2,0,0,0,() => {
      g.box(0,0,0,28,2,1.5,'ink')
      for (let i=0; i<3; i++) {
        const age = t - (.4 + i*.3)
        g.group((i-1)*11,0,1+pulse(age,0,.24)*3,0,0,0,() => {
          g.ring(0,0,0,5.3,2.9,1.7,'ink',8)
          g.ring(0,0,1,4.6,2.7,.6,age >= 0 ? 'lamp' : 'steel',8)
          if (age >= 0) g.disc(0,0,1,2.2,1,'mint',8)
        })
      }
    },1-lift,1-lift,1-lift)
    const arrow = lift * (1-smooth(1.33,1.52,t))
    if (arrow) g.arrow(0,12+12*lift,5,14*arrow,10*arrow,1,'gold')
  }

  function rack(g, t) {
    // Fingers stay in place until the pattern pays. No tracking across racks.
    const cash = smooth(1,1.32,t)
    for (let i=0; i<3; i++) {
      const age = t - (.4 + i*.3)
      g.group((i-1)*18, 0, 1, 0, 0, PI*cash, () => {
        g.ring(0,0,0,7,5.4,1,'ink',10)
        if (age >= 0) g.disc(0,0,.5,5.4,1,cash ? 'gold' : 'red',10)
        g.star(0,0,1.3,4,.65,age >= 0 ? 'lamp' : 'steel')
      })
    }
    if (cash) g.group(0,14,2,0,0,0,() => crown(g,'gold'),cash*.52,cash*.52,cash*.52)
  }

  for (const bonus of [false,true]) register({
    id:bonus ? 'bonus_rack' : 'ring_link', name:bonus ? 'Bonus Rack' : 'Ring Link',
    group:'Objectives', size:48, duration:1.86,
    stages:{Ready:0, First:.4, Second:.7, Third:1, Completion:1.18, Spent:1.61},
    audit:bonus ?
      'Collect a complete marked pattern before timeout for a fixed bonus. Plain Rings hide membership. Light each socket and stamp a crown on completion. The next rack waits for its own respawn.' :
      'Three physical Rings on an armed Link advance a tier below the cap. The HUD explains progress away from the Ball. Here a small three-link meter closes and lifts once.',
    variants:bonus ?
      [['rosette','Prize Rosettes','Individual star sockets flip from indigo to red, then make one gold revolution. The award can refresh an active chain.']] :
      [['clasp','Chain Clasp','Three open brass links close with each claim. The filled clasp rises into one upward mark and disappears.']],
    draw(g,v,t,c) {
      const ball = [-29.5+(t-.4)*60,0,c.radius,1-smooth(1.35,1.55,t)]
      const hits = []
      if (bonus) rack(g,t)
      else link(g,t)
      for (let i=0;i<3;i++) {
        const x = (i-1)*18, claim = .4+i*.3
        jewel(g,bonus,t,x,t-claim,ball)
        hits.push([claim,x,0,6,'score',PI/2])
      }
      hits.push([1,0,11,4,'complete',PI/2])
      return {ball,hits}
    }
  })

  function crown(g, color) {
    g.poly(0,0,0,[[-15,-7],[-19,8],[-8,2],[0,13],[8,2],[19,8],[15,-7]],4,color)
    g.box(0,-7,0,31,4,5,'ink')
    g.box(0,-7,2.6,27,2,1,'lamp')
    g.group(0,1,2.4,0,0,PI/4,() => g.box(0,0,0,6,6,2,'red'))
  }

  function padlock(g, unlocked) {
    const scale = 1 - smooth(.15,.83,unlocked)
    if (scale === 0) return
    g.group(0,0,14+unlocked*5,0,0,-.17*unlocked,() => {
      g.ring(0,4+10*unlocked,0,11,6.6,4,'chrome',8,0,PI)
      for (const s of sides) g.box(s*8.8,2+10*unlocked,0,4.5,5,4,'chrome')
      g.box(0,-6,2,30,20,6,'ink',3)
      g.box(0,-6,4.9,27,17,2,'red',2)
      g.disc(0,-4,6.1,4,.8,'white',8)
      g.poly(0,-8,6.6,[[-3,-4],[0,4],[3,-4]],.5,'white')
    },scale,scale,scale)
  }

  function photoFinish(g, unlock, victory) {
    // Slatted bridge doubles as a pair of chequered pennants on the open Goal.
    for (const s of sides) {
      g.group(s*42,0,9,0,0,0,() => {
        g.group(0,0,0,0,0,-1.97*unlock-.15*victory,() => {
          const w = 42 - unlock*10
          g.box(-w/2,0,0,w,18,5,'ink',2)
          for (let i=0;i<5;i++) {
            g.box(-w*(i+.5)/5,i%2 ? -4 : 4,2.8,w/5,8,1,'white')
          }
          for (const r of sides) g.box(-w/2,9*r,2.7,w,2,2,unlock ? 'gold' : 'steel')
        })
        g.disc(0,0,4,10,7,'red',8,8)
        g.disc(0,0,8,5.5,3,'gold',8)
      },s,1,1)
    }
    turn(g, 2, 0, () => {
      for (const s of sides) g.group(0,0,0,0,0,s*.48,() => g.box(0,44.5,10,9,8,4,unlock ? 'lamp':'steel',1))
    })
  }

  function laurels(g, unlock, victory) {
    for (const s of sides) {
      g.group(0,0,0,0,0,0,() => {
        g.ring(0,0,2,55,47,5,'ink',8,-1.35,.8)
        for (let i=0;i<5;i++) {
          const spread = smooth(i*.085,.61+i*.085,unlock)
          g.group(0,0,0,0,0,-1.1 + .366*i, () => {
            g.group(51,0,6,0,0,-.7*spread-.1*victory, () => {
              g.poly(0,0,0,[[0,-7],[6,0],[6,11],[0,18],[-5,8],[-4,-3]],4,spread ? 'gold':'steel')
              g.poly(0,0,2.5,[[0,-4],[4,5],[0,14]],1,spread ? 'lamp':'chrome')
            })
          })
        }
        g.box(16+28*unlock,0,8,34-20*unlock,8,6,'ink')
        g.box(16+28*unlock,0,11.3,34-20*unlock,3,1,unlock ? 'gold':'chrome')
      },s,1,1)
    }
    at(g,[0,43+9*unlock,10+6*victory],() => crown(g,unlock ? 'gold':'steel'))
    g.poly(0,-44,8,[[-19,-13],[-14,7],[14,7],[19,-13],[0,-7]],5,'red')
  }

  function vault(g, unlock, victory) {
    turn(g, 4, PI/4+unlock*PI*.5, () => {
      g.group(0,24+unlock*27,9,0,0,0, () => {
        g.box(0,0,0,18,39,7,'ink',3)
        g.box(0,0,3.8,13,35,3,unlock ? 'gold' : 'steel',2)
        for (const s of sides) g.box(4*s,0,5,2,29,1.5,'chrome')
        g.box(0,9,7,22,14,6,'red',3)
        g.box(0,9,10,14,5,2,unlock ? 'lamp':'amber')
      })
    })
    turn(g, 12, victory*PI/6, () => g.box(0,42,10,3,8,2,'white'))
  }

  function trophy(g,t) {
    // The prize stamp is reserved for a physical clear, never the target cue.
    const k=smooth(1.96,2.18,t)
    if (!k) return
    const size=k+.13*pulse(t,2.12,.21)
    g.group(0,-6,9+k*7,.39,0,-.52*(1-k),() => {
      for (const s of sides) {
        g.poly(0,0,0,[[10*s,15],[22*s,15],[21*s,6],[9*s,-1],[9*s,3],
          [17*s,8],[17*s,12],[10*s,12]],2,'#ee800e')
      }
      g.poly(0,0,1,[[-15,17],[-12,2],[-4,-5],[-4,-11],[4,-11],[4,-5],[12,2],[15,17]],4,'#ffc422')
      g.box(0,17,1,33,3,6,'lamp')
      g.box(0,-11,1,18,4,5,'#ef8417')
      g.box(0,-15,1,25,6,6,'ink')
      g.box(0,-15,4.2,15,2,0,'#ffb32f')
      g.poly(0,0,3.2,[[-5,9],[0,13],[3,13],[3,0],[-1,0],[-1,8],[-4,6]],0,'ink')
    },size,size,size)
  }

  register({
    id:'goal', name:'Goal Ring', group:'Objectives', size:100, duration:2.94,
    stages:{Locked:0, Target:.62, Unlock:.81, Ready:1.29, Approach:1.63, Touch:1.8, Clear:2.09, Finish:2.58},
    audit:'Reaching the score target unlocks the hoop. Only physical contact clears the Act. The original silver-to-gold swap can disappear against scenery. Split the latch, open the hole and reserve the crown burst for touch.',
    variants:[
      ['photo','Photo Finish','A striped beam parts into a pair of finish flags. At contact the flagstaffs salute and the brass rim pops up.'],
      ['laurel','Victory Garden','A trophy seal with a scarlet sash. The leaves of a gilded wreath fold out in order as the lock lifts.'],
      ['vault','Time Vault','Four radial bolts wind back one quarter turn. A revolving chapter ring indexes the moment of clearance.']
    ],
    draw(g, v, t, c) {
      const unlock = smooth(.62, [.99,1.15,1.23][c.motion],t)
      const victory = pulse(t,1.8,.47)
      const live = t >= .62
      g.group(0,0,victory*7,0,0,0,() => {
        const top = live ? '#ffca28':'chrome'
        rolledEdge(g,[[50,1],[50,6,'ink'],[47,10,live?'#ef7808':'steel'],
          [39,10,top],[36,7,live?'lamp':'steel'],[36,1,'ink'],[50,1,'rubber']],20)
        if (v === 0) photoFinish(g,unlock,victory)
        if (v === 1) laurels(g,unlock,victory)
        if (v === 2) vault(g,unlock,victory)
        padlock(g,unlock)
      })
      trophy(g,t)
      const scale = smooth(1.26,1.43,t)*(1-smooth(1.92,2.15,t))
      const y = Math.min(0,-57+(t-1.8)*245)
      return {ball:[0,y,c.radius+5,scale],
        hits:[[.62,0,0,24,'charge',PI/2],[1.8,0,-44,16,'score',PI/2],[1.98,0,0,22,'jackpot',PI/2]]}
    }
  })
  // Match the three default control points, 20 samples per span and true
  // distance lookup in RailPath. The artwork can sample the same ribbon
  // more sparsely than the staged Ball, including at the short aprons.
  const railSamples = [[-50,-85,0]]
  for (let i=1;i<=40;i++) {
    const u = i<=20 ? i/20 : i/20-1
    const control = i<=20 ? [[0,0],[0,0],[0,100],[100,170]] : [[0,0],[0,100],[100,170],[100,170]]
    const [x,y] = [-50,-85].map((bias,k) => {
      const [a,b,c,d] = control.map(p=>p[k])
      return bias + b + .5*u*(c-a + u*(2*a-5*b+4*c-d + u*(3*(b-c)+d-a)))
    })
    const [px,py,length]=railSamples[i-1]
    railSamples.push([x,y,length + hypot(x-px,y-py)])
  }
  const railLength=railSamples[40][2]
  function trackPoint(d) {
    let i=1
    while (i<40 && railSamples[i][2]<d) i++
    const [x,y,from]=railSamples[i-1], [xx,yy,to]=railSamples[i]
    return [mix(x,xx,(d-from)/(to-from)),mix(y,yy,(d-from)/(to-from))]
  }

  function road(d, hill) {
    const [x,y]=trackPoint(d), [x0,y0]=trackPoint(d-.5), [x1,y1]=trackPoint(d+.5)
    const angle = atan2(x0-x1,y1-y0)
    const u = clamp(d/railLength)
    const z = 1.2 + 40 * (hill ? sin(u*PI)**2 : smooth(0,.22,u)*smooth(0,.22,1-u))
    return {angle, point:(w,h=0)=>[x+w*cos(angle),y+w*sin(angle),z+h]}
  }

  // The colored section traverses the actual tread instead of projecting an arrow through a slope.
  function markRoad(g, hill, d, lamp) {
    const p = (u, w) => road(d+u,hill).point(w,1.35)
    for (const s of sides) {
      g.quad(p(0,0),p(7,0),p(0,12*s),p(-7,12*s),'ink')
      g.quad(p(7,0),p(11,0),p(4,12*s),p(0,12*s),lamp ? 'lamp' : 'white')
    }
  }

  function mouth(g,hill,exit,stroke) {
    const d = exit ? railLength-9 : 9
    const gate = road(d,hill)
    for (const s of sides) {
      g.group(...gate.point(20*s),0,0,gate.angle,() => {
        g.box(0,0,1.5,9,16,6,'ink',2)
        g.box(0,0,4.7,7,13,3,exit ? 'gold' : 'red',2)
        g.group(0,0,7+stroke*3,-stroke*.5,0,0,() => {
          g.box(0,0,0,5,8,2,stroke > .05 ? 'lamp' : 'chrome',1)
          g.arrow(0,0,1.1,4,5,0,'ink')
        })
      })
    }
    markRoad(g,hill,exit ? d-4 : d+1,stroke>.05)
  }

  function trestle(g,d) {
    const station = road(d,false)
    for (const s of sides) {
      g.group(...station.point(s*16,-41.2),0,0,station.angle,() => {
        g.box(0,0,2.4,8,10,5,'ink',2)
        g.box(0,0,18,5,6,32,'steel')
        g.box(0,0,35,7,18,6,'gold')
        g.box(0,0,31,6,9,4,'red')
      })
    }
  }

  function roadPrint(g, hill, zone, d, heart) {
    const p = (x,y,h) => road(d+y,hill).point(x,h)
    if (zone === 'casino_night') {
      // 5:7 ivory print. Split across the sampled rise to keep it on the tread.
      for (let i=-14;i<14;i+=7) {
        g.quad(p(-10,i,1.3),p(10,i,1.3),p(10,i+7,1.3),p(-10,i+7,1.3),'#fff2d6')
      }
      if (heart) {
        for (const s of sides) {
          g.quad(p(0,-7,2),p(7*s,1,2),p(7*s,5,2),p(0,3,2),'#cb1f34')
          g.tri(p(0,3,2),p(7*s,5,2),p(4*s,7,2),'#cb1f34')
        }
      } else g.quad(p(0,-8,2),p(6,0,2),p(0,8,2),p(-6,0,2),'#162045')
    } else if (zone === 'ice_cap') {
      for (const s of sides) {
        g.tri(p(0,-12,1.1),p(7*s,0,1.1),p(0,12,1.1),s>0 ? '#3d92ba' : '#f1fffe')
      }
    }
  }

  function highway(g, hill, position, zone) {
    const tread = {
      green_hill:hill ? ['#6dcc18','#8ae627'] : ['#eca852','#ffcb71'],
      casino_night:['#992049','#bd2251'], ice_cap:['#d6eeff','#a3daff']
    }[zone] || (hill ? ['#23816a','#31a387'] : ['#2064b5','#3084dd'])
    const wall = {
      green_hill:['#b45719','#7f3010'], casino_night:['#750c32','#f3be3f'], ice_cap:['#2085bb','#6acee7']
    }[zone] || ['blue','ink']
    const stripes = 20
    let prev=road(0,hill).point
    for (let i=1;i<=stripes;i++) {
      const d = railLength*i/stripes
      const next = road(d,hill).point
      const band = (w,h,W,H,col) => g.quad(prev(w,h),prev(W,H),next(W,H),next(w,h),col)
      const on = abs(d-position)<16
      band(-16,0,16,0,tread[(i>>1)%2])
      if (!hill) band(-20,-3,20,-3,'ink')
      for (const s of sides) {
        band(s*16,0,s*18,1.5,on ? 'lamp':'ink')
        band(s*18,1.5,s*21,1.5,on ? 'lamp':(i%4 < 2 ? (hill ? 'white':'gold') : 'red'))
        if (hill) {
          const ratio = .53
          const low = (fn,p) => {
            const [x,y,z]=fn(s*21,1.5)
            return [x,y,z*p]
          }
          for (const p of [0,1]) {
            const v = p === 0 ? 0 : ratio, w = p === 0 ? ratio : 1
            g.quad(low(prev,v),low(next,v),low(next,w),low(prev,w),wall[((i>>1)+p)%2])
          }
        } else {
          band(s*21,1.5,s*20,-3,'ink')
          band(s*14,.35,s*12,.35,on ? 'cyan':'white')
        }
      }
      prev=next
    }
    if (!hill) for (const f of [.25,.5,.75]) trestle(g,railLength*f)
    roadPrint(g,hill,zone,railLength*.255,true)
    roadPrint(g,hill,zone,railLength*.745,false)
    if (hill) {
      // Paired pennants sit on the outer shoulder. The repeat is on the wall.
      for (const s of sides) {
        const station=road(.5*railLength+s*24,true)
        g.group(...station.point(20*s),0,0,station.angle,() => {
          g.disc(0,0,10,1.5,22,'ink',6)
          g.group(0,0,20,PI/2,0,0,() => {
            g.poly(0,0,0,[[0,3],[16*s,3],[11*s,-2],[16*s,-8],[0,-8]],1.2,'red')
            g.box(4*s,-2.5,0,3,11,1.6,'white')
          })
        })
      }
      markRoad(g,hill,railLength*.5, abs(position-railLength*.5)<20)
    }
  }

  for (const hill of [false,true]) register({
    id:hill ? 'terrain_ramp' : 'elevated_rail', name:hill ? 'Terrain ramp' : 'Elevated rail',
    group:'Travel', size:202, duration:2.55,
    stages:{Approach:0, Entry:.38, Climb:.63, Crest:1.14, Descent:1.75, Exit:1.9, Reset:2.24},
    audit:hill ?
      'A low shot can roll back down the hill. Preserve the floor and bank colors. A pair of pennants announces the crest and edge guides lead down to the exit.' :
      'The bridge carries the Ball above lower-table contacts. The old timber deck is clear in profile but hard to enter head-on. A pair of red lips frames the entry and gold marks the exit.',
    variants:hill ?
      [['summit','Summit Rally','An alternating curb and a checker bank follow the smooth crest. Two folded pennants and flush arrows tell the player which way to climb.']] :
      [['viaduct','Coast Express','A bobsled deck on capped piers, with live route stripes. The second pair of lip lights lifts as the Ball rolls out.']],
    draw(g,v,t,c) {
      const d = (t-.38)*railLength/1.52
      highway(g,hill,d,c.zone)
      mouth(g,hill,false,pulse(t,.38,.28))
      mouth(g,hill,true,pulse(t,1.9,.28))
      const start = road(0,hill), end = road(railLength,hill)
      return {ball:[...road(d,hill).point(0,c.radius),1-smooth(2.1,2.32,t)],
        hits:[[.38,...start.point(0,5),'speed',start.angle+PI/2],[1.9,...end.point(0,5),'recover',end.angle+PI/2]]}
    }
  })
  // The straight proof lane has the same 40 x 160 route and 34 px dock as
  // the exposed rig. Open the top strip for a direct view of the traveller.
  function tunnel(g, position, zone) {
    const shell = zone === 'ice_cap' ? 'chrome' : zone === 'casino_night' ? 'red' : 'blue'
    g.box(0,0,.7,40,194,1.4,'ink',4)
    g.box(0,17,1.6,32,158,1,'steel')
    for (let i=0;i<5;i++) {
      const y = -55+i*34
      g.arrow(0,y,2.4,19,14,0,Math.abs(y-position)<18 ? 'lamp' : 'chrome')
    }
    for (const s of sides) {
      g.box(19*s,17,3.8,4,160,6,'ink')
      const p = (t,y,r=19) => [s*r*cos(t),y,5+r*sin(t)]
      for (let i=0;i<4;i++) {
        const a = i*40-63, b=a+40
        for (let k=0;k<3;k++) {
          const r=k*.35
          g.quad(p(r,a),p(r+.35,a),p(r+.35,b),p(r,b),k===2?'chrome':shell)
        }
        g.quad(p(.34,a,19.5),p(.55,a+4,19.5),p(.55,b,19.5),p(.34,b-4,19.5),abs(position-a-20)<25 ? 'lamp':'gold')
      }
    }
    // Broad collars carry a moving band of light between the dock and the flare.
    for (let i=0;i<=4;i++) {
      const y=i*40-63, active=abs(y-position)<22
      const end=i===0 || i===4
      g.group(0,y,5,PI/2,0,0,() => {
        g.ring(0,0,0,end?24:21.5,17,end?9:5,end?'red':'ink',8,0,PI)
        if (end || active) g.ring(0,0,0,end?24.5:22,end?24:21.5,3,active?'lamp':'gold',8,0,PI)
      })
    }
  }

  register({
    id:'covered_tube', name:'Covered tube', group:'Travel', size:202, duration:2.43,
    stages:{Dock:0, Charge:.16, Ready:1.35, Release:1.36, Inside:1.6, Exit:1.82, Reset:2.22},
    audit:'The covered launch lane masks the travelling Ball. Keep the pulsing collars and plunger, cut a continuous skylight and place each charge step beside the dock.',
    variants:[['glasswing','Glasswing','A split hard shell with exposed runner stripes. Five signal ribs pass a pulse down the lane. The red exit bell reads from either side.']],
    draw(g,v,t,c) {
      const age = Math.max(0,t-1.36)
      const charge = clamp((t-.16)/1.2)
      const distance = 160*age/.46
      const pull = charge*19.2*(1-clamp(distance/22))
      const y = -63-pull+distance
      tunnel(g,t<1.36 ? -125 : y,c.zone)
      g.box(0,-82,2.1,18,28,2,'steel',3)
      g.box(0,-80-pull*.5,5,5,25-pull,5,'ink')
      for (let i=0;i<4;i++) {
        const k=i/4
        g.box(0,-93 + (24-pull)*k,5,9,1,7,'chrome')
        for (const s of sides) g.box(s*14,-72-i*6,2.5,5,4,3,
          charge>k && t<1.82 ? (i===3 ? 'lamp':'mint') : 'steel',1)
      }
      g.box(0,-71-pull,6,16,6,10,'red',2)
      g.box(0,-69-pull,6,13,3,11,'gold')
      return {ball:[0,y,c.radius+2,1-smooth(1.86,1.99,t)],
        hits:[[.16,0,-71,7,'charge',PI/2],[1.36,0,-80,9,'speed',PI/2],[1.82,0,97,9,'speed',PI/2]]}
    }
  })

  // LoopPath in tabletop coordinates, with the fixture facing right. The
  // width follows the helical normal, keeping the offset aprons independent.
  const radius = 72, shift = 54, lead = 36
  const arcLength = hypot(TAU*radius,shift), perimeter=2*lead+arcLength
  function loopPoint(d) {
    const u = clamp((d-lead)/arcLength), a=u*TAU
    const c=cos(a), s=sin(a), h=shift/arcLength, k=TAU*radius/arcLength
    const x = Math.min(d,lead) + Math.max(0,d-lead-arcLength) - lead +
      shift*(u-.5)*h + radius*s*k
    const y = -shift*(u-.5)*k - radius*s*h
    const z = radius*(1-c)+7
    return (w,height) => [x+w*h*k*(1-c)-height*s*k, y-w*(k*k+h*h*c)-height*s*h, z-w*h*s+height*c]
  }

  function loopSurface(g, progress, zone) {
    const surface = {
      green_hill:['#86d727','#64b627','#a45423','#723315'],
      ice_cap:['#d4f4ff','#a6ebff','#377dad','#5cc6da'],
      casino_night:['#b01949','#8b0a32','red','gold']
    }[zone] || ['#2b73e6','#2259b2','red','white']
    const sections = [0, ...Array.from({length:25},(_,i) => lead+arcLength*i/24), perimeter]
    let before=loopPoint(0)
    for (let i=1;i<sections.length;i++) {
      const d=sections[i], next=loopPoint(d)
      const p = (fn,x,h) => {
        const [u,v,z]=fn(x,h-7)
        return [u,v,Math.max(0,z)]
      }
      const band = (w,h,W,H,col) =>
        g.quad(p(before,w,h),p(next,w,h),p(next,W,H),p(before,W,H),col)
      const lit = d>=progress && d<progress+50 && progress>=0 && progress<=perimeter
      band(-19,0,19,0,surface[(i>>1)%2])
      if (i>1 && i<sections.length-1) {
        // Keep the outside of each crest readable in the high follow view.
        // The low aprons have no underside, since the playfield already seals them.
        const checker = zone === 'green_hill'
        if (checker) {
          band(-23,-14,0,-14,surface[2+i%2])
          band(0,-14,23,-14,surface[3-i%2])
        } else {
          band(-23,-14,-13,-14,i%4<2 ? 'white':surface[2])
          band(-13,-14,13,-14,surface[0])
          band(13,-14,23,-14,i%4<2 ? 'white':surface[2])
        }
      }
      for (const s of sides) {
        band(s*19,0,s*23,0,lit ? 'lamp':'gold')
        band(s*23,0,s*23,-4,'ink')
        band(s*23,-4,s*23,-14,lit ? 'lamp':surface[2+(i>>1)%2])
      }
      before=next
    }
    // Two boxed feet meet the lower banks. Keep the side opening free under the arch.
    for (const s of sides) {
      const [x,y,z] = loopPoint(lead+arcLength*(.5-s*.25))(0,-13)
      g.group(x,y,0,PI/2,0,0,() => {
        const shape=[[-18,0],[12,0],[5,z+4],[-14,z*.47]]
        g.poly(0,0,0,shape,41,surface[2])
        for (const side of sides) g.poly(0,0,side*21,[[-12,8],[6,8],[3,z*.68],[-8,z*.42]],2,'gold')
      },s,1,1)
      g.box(x-2*s,y,5,38,47,10,'ink',3)
    }
    for (const entry of [true,false]) {
      const pos=loopPoint(entry ? 14 : perimeter-14)(0,-6.5)
      g.arrow(...pos,30,19,0,'ink',-PI/2)
      g.arrow(pos[0]+2,pos[1],pos[2]+.3,25,14,0,entry ? 'white':'lamp',-PI/2)
    }
  }

  function crest(g, signal) {
    g.group(0,-23,163,PI/2,0,0, () => {
      for (const s of sides) {
        g.poly(0,0,0,[[s*9,-6],[s*31,-6],[s*53,7],[s*16,7]],4,'ink')
        g.poly(0,0,2.5,[[s*11,-3],[s*29,-3],[s*42,4],[s*12,4]],1,signal ? 'lamp':'gold')
      }
      g.disc(0,0,2,16,6,'gold',10)
      g.disc(0,0,6,13,3,'red',10)
      g.arrow(0,0,8,18,14,2,'white',-PI/2)
    })
  }

  register({
    id:'sonic_loop', name:'Loop', group:'Travel', size:208, duration:2.12,
    stages:{Approach:.17, Mouth:.38, Rise:.65, Inverted:.88, Descent:1.1, Exit:1.38, Recovery:1.66},
    audit:'Speed and approach angle matter at the mouth. The large bore is already a landmark. Keep it open and wrap the two banks in alternating livery. A rolling edge light traces the default one-second pass.',
    variants:[['sunwheel','Sunwheel','A pair of reinforced shoes, separate entry and exit arrows and a winged crest. The upper badge lights at inversion. Both lips trace the helix.']],
    draw(g,v,t,c) {
      const d=(t-.38)*perimeter
      loopSurface(g,d,c.zone)
      crest(g,t>.79 && t<1.06)
      return {ball:[...loopPoint(d)(0,0),1-smooth(1.49,1.64,t)],
        hits:[[.38,...loopPoint(0)(0,0),'speed',0],[1.38,...loopPoint(perimeter)(0,0),'score',0]]}
    }
  })
})()
