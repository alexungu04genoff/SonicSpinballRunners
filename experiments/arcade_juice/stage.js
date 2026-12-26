'use strict'
// A staged 60 Hz contact sheet. Coordinates are playfield pixels with +X along the outgoing shot.
window.Stage = (() => {
  const TAU = Math.PI * 2
  const HIT = 16, GAP = 12, END = 71
  const clamp = x => Math.max(0, Math.min(1, x))
  const smooth = x => clamp(x) ** 2 * (3 - 2 * clamp(x))
  const out = x => 1 - (1 - clamp(x)) ** 3
  const pulse = x => Math.sin(Math.PI * clamp(x))
  const limits = rapid => END + (rapid ? 4 * GAP : 0)
  const count = (frame, rapid) => rapid ? Math.min(4, Math.max(0, Math.floor((frame - HIT) / GAP))) : 0
  const comboAt = (o,index) => o.rapid && o.build ? Math.min(4,1+index) : o.combo
  const age = (frame, rapid) => frame - HIT - count(frame, rapid) * GAP
  const layers = ['motion', 'art', 'trail', 'sparks', 'light']
  const all = Object.fromEntries(layers.map(k => [k, true]))
  const defaults = {bumper:34, spring:90, flipper:111, ring:19, combo:12}

  // Prototype Dramatic camera at 1.3x. A 1:1 crop of the 1440 × 1000 reference, focused on the Ball.
  const rad = Math.PI / 180, s = Math.sin(50*rad), c = Math.cos(50*rad), t = Math.tan(26*rad)
  let distance = 0
  for (const y of [-143.75/1.3,143.75/1.3]) for (const z of [-32,60]) {
    const fit = Math.max(115.625/1.3/1.44, Math.abs(z*c-y*s))
    distance = Math.max(distance,z*s+y*c+fit/(.94*t))
  }
  const gameScale = 1000/(2*t*(distance - 8*s))
  // Small panes show the internal 692 × 480 Retro raster, without stretching it to fit.
  const retro = (w,h) => Math.min(w,h)<370
  function scale(w,h,opt) {
    if (opt.game) return gameScale*(retro(w,h) ? .48 : 1)
    const span = {bumper:88, spring:96, flipper:99, ring:76, combo:90}[opt.event]
    return Math.min(w/(span*1.14), h/span)
  }

  // Rebound and return are animation curves. No impulse, scoring or collision logic runs here.
  function sample(o, frame) {
    const index = count(frame,o.rapid), a = age(frame,o.rapid)
    const next = o.rapid && index < 4
    const pre = next && a > GAP/2 ? a-GAP : Math.min(a,0)
    const e = o.event, power = o.strength/100
    const f = o.layers.motion ? (.48 + .45*power + .08*o.level) : 0
    const squeeze = (smooth((pre+5)/5) * (pre < 0 || a === 0 ? 1 : 0) +
      (a > 0 ? 1-out(a/4) - .88*pulse((a-1)/7) + .28*pulse((a-8)/5) - .12*pulse((a-13)/6) : 0))
    const press = squeeze*f
    const flash = o.layers.light && a >= 0 ? (.31+.14*o.level) * (1-smooth(a/7)) : 0
    const aim = -o.angle*rad
    const spring = e === 'spring', flipper = e === 'flipper', pickup = e === 'ring' || e === 'combo'
    const contact = spring ? 12 : flipper ? 1 : pickup ? -6 : 8.5
    let x = contact, y = 0
    // Rapid previews arc back to the same contact. Pickups wrap behind the next Ring.
    if (a < 0) {
      x += (pickup ? -23 : 21) * (-a/HIT)
      y = (flipper ? -5 : spring ? 0 : pickup ? 0 : 13) * (-a/HIT)
    } else if (next) {
      const u = a/GAP
      x += pickup ? 11*Math.sin(TAU*u) : (11+7*power)*pulse(u)
      y = pickup ? 9*(1-Math.cos(TAU*u)) : 4*Math.sin(TAU*u)
    } else {
      const throwLength = (pickup ? 21 : spring ? 14 : 11) + 9*power
      x += throwLength * (1 - Math.exp(-a/(pickup ? 11 : 9))) + a*.056
      y = (pickup ? 1 : -4)*smooth(a/45)
    }
    // Once the pad releases, its settling oscillation can no longer pull the Ball back.
    if (spring) x -= 7*(a<0 || (next && a>=7) ? press : f*(1-out(a/5)))
    if (flipper && a>0) x += 2.8*f*pulse(a/9)
    if (e === 'bumper') x -= 1.25*press
    const lift = flipper ? smooth((pre+6)/6)*(pre < 0 ? 1 : 0) : 0
    const swing = a < 0 ? lift : Math.max(1-smooth((a-(next?3:9))/(next?4:7)),lift)
    const angle = flipper ? Math.PI/2 + .8*(1-swing)-.135*f*pulse(a/8) : spring ? Math.PI/2 : -aim
    const stretch = f * (pickup ? .48 : 1) * (a < 0 ? -.14*smooth((a+3)/3) : -.17*(1-smooth(a/3))+.16*pulse((a-1)/8))
    return {a, pre, index, aim, x, y, angle, flash, press, stretch, next, power}
  }

  function fixture(g,o,p) {
    const {press,flash,angle,a,x,y,next} = p
    g.save()
    if (o.event === 'bumper') {
      g.translate(-11 - press, 0)
      g.scale(.625,.625) // 20 px Factory study to the authored 12.5 px default.
    } else if (o.event === 'spring') g.translate(-12,0)
    else if (o.event === 'flipper') g.translate(-9,-36)
    else if (o.event === 'ring') {
      const u = clamp(a/12)
      if (next && a >= 7) {
        const appear = out((a-6)/5)
        g.scale(appear,appear)
      } else {
        const shrink = (1-.75*smooth((u-.7)/.3)) * (next ? 1-smooth((a-4)/3) : +(u<1))
        g.translate(x*u*u, y*u*u)
        g.scale(shrink,shrink)
      }
    }
    if (o.event !== 'combo') Hardware.draw(g,o.event,{angle,press,flash,spin:.28+a*TAU*.75/60})
    g.restore()
  }

  // High-contrast enamel stand-in. Draw last so the silhouette survives even a stack of five hits.
  function ball(g,p,frame) {
    g.save()
    g.translate(p.x,p.y)
    g.scale(1+p.stretch,1/(1+p.stretch))
    g.rotate(-p.aim)
    const disc = (x,y,size,color) => {
      g.fillStyle = color; g.beginPath(); g.arc(x,y,size,0,TAU); g.fill()
    }
    disc(.2,.48,7.36,'#030e30a8')
    disc(0,0,7,'#efffff')
    const enamel = g.createRadialGradient(-2.8,-3.6,.15,0,0,6.65)
    ;[[0,'#b3fcff'],[.26,'#34caff'],[.55,'#1373fe'],[.8,'#1141c0'],[.95,'#131d75'],[1,'#7bbfff']]
      .forEach(([at,color])=>enamel.addColorStop(at,color))
    disc(0,0,6.64,enamel)
    g.save()
    g.rotate(.8-p.aim+frame*.21)
    for (let i=0;i<2;i++) {
      g.rotate(Math.PI)
      g.fillStyle = '#fff'
      g.beginPath(); g.moveTo(-6.43,0); g.bezierCurveTo(-4,6,2,6,5.6,2)
      g.bezierCurveTo(1,9,-6,5,-6.43,0); g.fill()
      g.fillStyle = '#ff4755'
      g.beginPath(); g.moveTo(-5.8,1.3); g.quadraticCurveTo(-1,6.8,4,3.8)
      g.quadraticCurveTo(-2,8,-5.8,1.3); g.fill()
    }
    g.restore()
    g.rotate(-.63); g.fillStyle='#fff'
    g.beginPath(); g.ellipse(-.25,-4.38,1.83,.8,0,0,TAU); g.fill()
    disc(2.4,-3.83,.48,'#ecffff')
    g.restore()
  }

  function paint(g,o,frame) {
    const p = sample(o,frame)
    g.save()
    g.rotate(p.aim)
    if(o.event==='bumper') g.translate(3,0)
    if(o.event==='flipper') g.translate(6,5)
    if(o.event==='spring') g.translate(-3,0)
    g.save()
    g.translate(p.x-3*Math.sin(-p.aim),p.y+3*Math.cos(p.aim))
    g.rotate(-p.aim)
    g.fillStyle='#09102c55'; g.beginPath(); g.ellipse(0,0,7.6,5.9,0,0,TAU); g.fill()
    g.restore()
    const history = []
    // Keep at most two prior accents. Only the newest contact owns the Ball and the hardware.
    for (let i=Math.min(p.index,2);i>=0;i--) {
      const a = p.a+i*GAP
      const fade = i ? .44*(1-smooth((a-GAP)/15)) : 1
      if (fade > 0) {
        const combo = comboAt(o,p.index-i)
        history.push(Effects.hit({...o,combo},p,a,fade,i))
      }
    }
    for (const hit of history) Effects.back(g,hit)
    fixture(g,o,p)
    for (const hit of history) Effects.front(g,hit)
    ball(g,p,frame)
    g.restore()
  }
  return {paint, sample, scale, retro, gameScale, comboAt, age, limits, count, HIT, GAP, defaults, all}
})()
