// Buddy Cards V1 • classic script, one isolated SVG print per host.
(() => {
  'use strict'
  const base = new URL('.', document.currentScript.src)
  const families = { circuit: 'Star Circuit', coast: 'Sun Coast', shift: 'Bit Shift', lunar: 'Moon Archive', wave: 'Airwave' }
  const finishes = { standard:'Standard', metallic:'Metallic', holographic:'Holographic', full_art:'Full art', secret:'Secret' }
  const patterns = { stars:'Starlight', prism:'Prism shards', lines:'Diagonal', confetti:'Confetti', check:'Checkerboard', ripple:'Concentric', pixel:'Pixel dust', arcade:'Arcade' }
  const backs = { orbit:'Orbit', circuit:'Circuit', sunburst:'Sunburst' }
  const tiers = { Common:'#89edb3', Rare:'#57cfff', Epic:'#cf96ff', Legendary:'#ffda45' }
  const ink = '#091936', gold = '#ffcb35', cream = '#fff6db'
  const fonts = {
    race:'"Arial Black",Arial,sans-serif', body:'"Segoe UI",Arial,sans-serif', condensed:'Impact,"Arial Narrow",sans-serif',
    serif:'Georgia,serif', tech:'Bahnschrift,Arial,sans-serif', mono:'Consolas,monospace'
  }
  const measure = document.createElement('canvas').getContext('2d')
  const escape = value => String(value ?? '').replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;')
  const clamp = (v, lo = -1, hi = 1) => Math.min(hi, Math.max(lo, Number(v) || 0))
  const valid = (obj, key, fallback) => Object.hasOwn(obj, key) ? key : fallback
  const repeat = (count, draw) => Array.from({length:count}, (_,i) => draw(i)).join('')
  const paint = id => `url(#${id})`
  const rect = (x,y,w,h,r,fill,attr='') => `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" fill="${fill}" ${attr}/>`
  const disc = (x,y,r,fill,attr='') => `<circle cx="${x}" cy="${y}" r="${r}" fill="${fill}" ${attr}/>`
  const path = (d,fill='inherit',attr='') => `<path d="${d}" fill="${fill}" ${attr}/>`
  const stroke = (color,w) => `stroke="${color}" stroke-width="${w}" stroke-linejoin="round"`
  const group = (transform,content) => `<g transform="${transform}">${content}</g>`
  const use = (id,x,y,s=1,attr='') => `<use href="#${id}" transform="translate(${x} ${y}) scale(${s})" ${attr}/>`
  const layer = (fill,attr='') => rect(0,0,630,880,0,fill,attr)
  function gradient(id,colors,attr='x2="0" y2="1"',kind='linearGradient') {
    return `<${kind} id="${id}" ${attr}>${colors.map((c,i) => {
      const [color,opacity=1] = c.split('/')
      return `<stop offset="${i/(colors.length-1)}" stop-color="${color}" stop-opacity="${opacity}"/>`
    }).join('')}</${kind}>`
  }
  const glow = (id,color,opacity=1) => gradient(id,[color+'/'+opacity,color+'/0'],'','radialGradient')

  function width(text,size,font,weight=900) {
    measure.font = `${weight} ${size}px ${fonts[font]}`
    return measure.measureText(text).width
  }
  function label(text,x,y,size,fill,max=550,style={}) {
    const {font='race',anchor='start',weight=900,space=0,slant=0,edge=''} = style
    const length = width(text,size,font,weight) + space * String(text).length
    const fit = length > max ? `textLength="${max}" lengthAdjust="spacingAndGlyphs"` : ''
    return `<text transform="translate(${x} ${y}) skewX(${slant})" text-anchor="${anchor}" font-family='${fonts[font]}' font-weight="${weight}" font-size="${size}" letter-spacing="${space}" fill="${fill}" ${fit} ${edge}>${escape(text)}</text>`
  }
  const micro = (t,x,y,s,color,max,anchor='start') => label(t,x,y,s,color,max,{font:'tech',weight:700,space:2.1,anchor})
  // Break by measured width, then fit the actual lines as a block. Keep short rules large.
  function rule(text,x,cy,w,h,color,center=false,size=35) {
    const words = String(text || '').trim().split(/\s+/)
    let lines
    do {
      lines = ['']
      for (const word of words) {
        const test = (lines.at(-1)+' '+word).trim()
        if (lines.at(-1) && width(test,size,'body',700)>w) lines.push(word)
        else lines[lines.length-1] = test
      }
      if (lines.length * size * 1.16 <= h || size<=12) break
      size--
    } while (true)
    const step = Math.min(size*1.16,h/lines.length)
    return lines.map((line,i) => label(line,x,cy+size*.33+(i-(lines.length-1)/2)*step,size,color,w,
      {font:'body',weight:700,anchor:center?'middle':'start'})).join('')
  }
  function grain() {
    const tile = document.createElement('canvas')
    tile.width=tile.height=96
    const ctx = tile.getContext('2d')
    const data = ctx.createImageData(96,96)
    let seed=381
    for (let i=0;i<data.data.length;i+=4) {
      seed=(seed*16807)%2147483647
      data.data[i]=data.data[i+1]=data.data[i+2]=seed%2?255:0
      data.data[i+3]=seed%21
    }
    ctx.putImageData(data,0,0)
    return tile.toDataURL()
  }
  const paper=grain()
  const metal=['#805123','#fff6a6','#f7a425','#fff4b1','#fff','#ba6711','#fbd24d','#fff3ab','#ad5713']
  const silver=['#56709d','#eef8ff','#95aac4','#ebffff','#fff','#415070','#cedfee','#fff','#777990']
  const commonDefs=`
    <pattern id="paper" width="96" height="96" patternUnits="userSpaceOnUse"><image width="96" height="96" href="${paper}"/></pattern>
    <pattern id="dots" width="13" height="13" patternUnits="userSpaceOnUse" patternTransform="rotate(24)">${disc(5,5,3,'white')}</pattern>
    <pattern id="grid" width="52" height="52" patternUnits="userSpaceOnUse" patternTransform="skewX(-18)">
      <path d="M0 0h26v26H0zM26 26h26v26H26z" fill="#fff"/></pattern>
    <path id="flash" d="M0-29Q2-3 20 0Q2 3 0 29Q-2 3-20 0Q-2-3 0-29Z"/>
    <path id="star" d="M0-28 8-9 29-8 13 5 18 26 0 14-18 26-13 5-29-8-8-9Z"/>
    <g id="wing">${path('M-65-17H0L-13-7H-57M-53-2H-4L-15 7H-46M-40 12H0L-10 21H-32',gold)}
      ${use('star',1,0,1.05,`fill="${gold}" ${stroke(ink,4)}`)}${use('star',1,0,.62,'fill="#fff8b6"')}</g>
    ${gradient('title',['#fff','#fffbdc','#ffda34','#ffad0b'])}
    ${gradient('pearl',['#fff','#e6fbff','#fff','#a7cfff'])}
    ${gradient('night',['#05102b','#152353','#101333','#080d25'])}
    ${glow('aura','#fffaf2',.7)}
    ${glow('dust','#33094a',.6)}
  `
  function serialBars(x,y,color) {
    return group(`translate(${x} ${y})`, repeat(26,i=>rect(5*i,0,1+((i*7)%4),16,0,color)))
  }
  function rarity(c,x,y,align='start',dark=true) {
    const off = align==='end'?-180:align==='middle'?-90:0
    const n=Object.keys(tiers).indexOf(c.rarity)+1
    return group(`translate(${x+off} ${y})`,
      disc(15,-7,15,c.tier,stroke(ink,2))+
      repeat(n,i=>path('M0-10 4 0 0 10-4 0Z',ink,`transform="translate(15 -7) rotate(${i*180/n})"`))+
      micro(c.rarity.toUpperCase(),40,0,21,dark?ink:c.tier,140))
  }
  function footer(c,color,y=842) {
    return micro(c.serial,47,y,19,color,155)+micro(c.edition,315,y,18,color,238,'middle')+serialBars(454,y-15,color)
  }
  function badge(c) {
    // The corner index stays clear of the overlap in a fanned hand.
    const type=c.type
    const tint={Speed:'#30d7ff',Fly:'#ffd444',Power:'#ff7966'}[type]
    const sigil={Speed:'M-24-16H-5L8 0-5 16H-24L-10 0ZM0-16H14L28 0 14 16H0L14 0Z',
      Fly:'M-25-16 0-7 25-16 21-4 0 4-21-4ZM-17 2 0 9 17 2 12 13 0 18-12 13Z',
      Power:'M-24 0-12-20H12L24 0 12 20H-12ZM-9 0-4 8H4L9 0 4-8H-4Z'}[type]
    return rect(19,18,163,208,26,ink,stroke('#fff7e2',6))+
      rect(28,27,145,126,17,tint)+path('M45 37H143L138 45H40ZM40 50H116L112 55H36Z',ink,'opacity=".16"')+path(sigil,ink,'transform="translate(56 99) scale(.84)" fill-rule="evenodd"')+
      label(c.strength,117,141,100,ink,83,{anchor:'middle',slant:-8})+
      label(type.toUpperCase(),101,207,48,'white',135,{anchor:'middle',font:'condensed',weight:400})
  }
  function placeholder() {
    return `<g data-placeholder transform="translate(315 330)">
      ${disc(0,0,135,ink,stroke(cream,7))}${disc(0,0,116,'none',stroke(gold,2))}
      ${use('star',0,-24,2.1,`fill="${gold}"`)}
      ${rect(-146,48,292,52,10,cream,stroke(ink,6))}
      ${micro('ART PENDING',0,82,24,ink,263,'middle')}</g>`
  }
  function portrait(c,x,y,w,h) {
    if (!c.art) return placeholder()
    const [left,top,cw,ch,iw,ih]=c.crop
    w=Math.min(w,2*(x-36),2*(594-x))
    const scale=Math.min(w/cw,h/ch)
    const image=`<image data-portrait href="${escape(c.art)}" x="${x-(left+cw/2)*scale}" y="${y-(top+ch/2)*scale}" width="${iw*scale}" height="${ih*scale}"/>`
    return `<g data-depth>${image}</g>`+(c.full?foreground(c.family):'')
  }
  // A second pass of illustration crosses the old aperture on the full-bleed prints.
  function foreground(family) {
    switch(family) {
      case 'circuit': return path('M-25 371Q-30 603 394 487Q68 579-25 371Z',paint('rim'),stroke('#fff3b7',4))+
        path('M630 277Q581 389 427 449Q593 413 652 311Z',paint('title'),stroke('#fff',5))+
        use('star',65,460,1.52,`fill="url(#title)" ${stroke(ink,5)}`)+flashField([[104,434,.9],[541,396,1.3]])
      case 'coast': {
        const leaves=repeat(5,i=>group(`rotate(${i*22-38})`,path('M0 0Q-45-84 0-154Q42-77 0 0Z',i%2?'#05a696':'#00596d')))
        return group('translate(13 577)',leaves)+group('translate(633 536) scale(-.71 .71)',leaves)+
          repeat(5,i=>group(`translate(68 526) rotate(${72*i})`,path('M0 0Q-42-34-4-55Q20-49 0 0Z','#ff5745',stroke(cream,3))))+
          disc(68,526,15,gold)
      }
      case 'shift': return repeat(4,i=>path(`M${-2+i*38} 423l35 35-35 35h-26l35-35-35-35Z`,i===3?'white':'#dfff1b',stroke(ink,4)))+
        path('M638 212L518 407 647 263M632 301L561 434 632 372Z','#dfff1b')
      case 'lunar': return repeat(2,i=>group(i?'translate(630 0) scale(-1 1)':'translate(0 0)',
        path('M0 402Q54 375 73 453Q129 449 140 511Q194 507 228 561H0Z','#121739',stroke(paint('rim'),4))+
        use('flash',60,438,.87,'fill="url(#rim)"')+use('flash',103,479,.55,'fill="#fff"')))
      case 'wave': return repeat(4,i=>group(`translate(${[44,104,519,608][i]} ${[448,497,433,371][i]}) scale(${[1.1,.5,.75,1.32][i]})`,
        disc(0,0,45,paint('pearl'),stroke('white',2))+disc(4,4,36,paint('dome'))+disc(-11,-15,11,'white')))
    }
  }
  function beams(x,y,n,color) {
    return group(`translate(${x} ${y})`,repeat(n,i=>path('M0 0L-75 -800H80Z',color,`transform="rotate(${i*360/n})"`)))
  }
  const clip = (id,shape,contents) => `<clipPath id="${id}">${shape}</clipPath><g clip-path="url(#${id})">${contents}</g>`
  const sheen = (c,shape) => c.matte?'':clip('hot',shape,layer(paint('spec'),`data-hot opacity="${c.energy*.46}"`))


  // Three groove directions. A broad spectral wash sits underneath two independently
  // registered spot-foil plates. The white lamp reflection has a separate mask.
  function facets(pattern,j) {
    const shift=j===1?0:1
    switch (pattern) {
      case 'stars': return shift ? use('flash',54,57,.76)+use('star',87,19,.34)+disc(98,89,3,'white')
        : use('star',21,29,.68)+use('flash',13,82,.35)+use('star',89,89,.38)
      case 'prism': return path(shift?'M0 0L45 22 17 95ZM45 22L112 78 17 95ZM112 0V78L79 48Z':'M0 0H112L45 22ZM17 95L45 22 79 48ZM17 95L112 78V112Z')
      case 'lines': return path(shift?'M0 15H112V22H0ZM0 42H112V45H0ZM0 99H112V104H0Z':'M0 0H112V12H0ZM0 63H112V85H0Z')
      case 'confetti': return repeat(11,i=>group(`translate(${5+i*29%101} ${11+(i*61+shift*31)%89}) rotate(${i*31+shift*19})`,path('M-3-7H4L3 7H-5Z')))
      case 'check': return path(shift?'M0 0H56V56H0ZM56 56H112V112H56Z':'M62 6H106V50H62ZM6 62H50V106H6Z')
      case 'ripple': return repeat(6,i=>disc(56,56,4+i*8+shift*4,'none',stroke('white',shift?1:3)))
      case 'pixel': return repeat(12,i=>rect(8+(i*3%7)*14,6+((i*5+shift*3)%7)*14,8,8,0,'white'))+path(shift?'M14 54H26V42H38V54H50V66H38V78H26V66H14Z':'M62 26H90V40H62ZM76 80H90V94H76Z')
      case 'arcade': return shift ? disc(74,76,21,'none',stroke('white',7))+use('flash',90,16,.48)
        : path('M7 12H20L35 28 20 44H7L22 28ZM27 12H40L55 28 40 44H27L42 28Z')+use('star',18,85,.42)
    }
  }
  function material(c) {
    const scale=c.pattern==='lines'?.57:c.pattern==='prism'?1.37:1
    const spectral=['#ff308f','#ffa114','#fffc60','#15ffae','#1080ff','#ab41ff','#ff308f']
    const plate = j => `<pattern id="facet${j}" width="112" height="112" patternUnits="userSpaceOnUse" patternTransform="rotate(${c.pattern==='lines'?32:-12}) scale(${scale})"><g fill="white">${facets(c.pattern,j)}</g></pattern>
      <mask id="plate${j}" maskUnits="userSpaceOnUse" x="0" y="0" width="630" height="880">${layer(paint('facet'+j))}</mask>`
    return gradient('rim',c.matte?['#fffbac','#ffcf33','#f68e10']:c.finish==='metallic'||c.secret?metal:silver,'x2=".6" y2="1"')+
      gradient('spec',['#fff/0','#fff/0.12','#fff/0.85','#fff/0.25','#fff/0','#fff/0','#fff/0.3','#fff/0'],'gradientUnits="userSpaceOnUse" x1="-260" x2="410" spreadMethod="reflect"')+
      glow('lamp','#ffffff',.9)+ (c.holo?plate(1)+plate(2)+repeat(3,j=>gradient('light'+j,spectral,
        `gradientUnits="userSpaceOnUse" x1="-100" x2="${j===0?460:290}" spreadMethod="repeat"`)):'')
  }
  function foil(c) {
    if (!c.holo) return ''
    const night=c.secret ? layer(paint('night'),'opacity=".89"')+
      group('translate(315 342)', repeat(30,i=>`<ellipse rx="186" ry="304" transform="rotate(${i*6})" fill="none" stroke="#ffe592" stroke-width="1.5" opacity=".58"/>`))+
      `<g data-eclipse>${repeat(12,i=>group(`rotate(${i*30} 315 342)`,use('star',315,117,.75,'fill="white"')))}
      ${group('translate(556 432) rotate(-90)',micro('FIRST PACK',0,0,16,cream,166))}</g>` : ''
    return night+`<g data-energy>
      ${layer(paint('light0'),'opacity=".42" style="mix-blend-mode:hard-light"')}
      ${[1,2].map(j=>layer(paint('light'+j),`data-facet="${j}" mask="url(#plate${j})"`)).join('')}
      ${layer(paint('spec'),'opacity=".23"')}
      ${disc(0,0,226,paint('lamp'),'data-lamp opacity=".53"')}
      ${repeat(c.small?6:23,i => use('flash',30+i*89%575,60+i*i*37%525,.25+i%5*.11,'fill="#fff" data-glint'))}
      </g>`
  }
  function fastTitle(c,x,y,max,size,color,edge,slant=-10) {
    const name=c.name.toUpperCase()
    const style={slant,anchor:'middle',space:-2}
    const s=Math.min(size,Math.max(46,size*max*1.52/width(name,size,'race')))
    return label(name,x,y+7,s,edge,max,{...style,edge:stroke(edge,14)})+
      label(name,x,y,s,color,max,{...style,edge:stroke(edge,10)+' paint-order="stroke"'})
  }
  function flashField(points) {
    return points.map(([x,y,s])=>use('flash',x,y,s,'fill="#fff"')).join('')
  }
  function circuit(c) {
    const rim=paint('rim')
    const panel='M20 598V78L77 21H610V517L580 556Z'
    const frame=path(panel,ink,stroke(ink,14))+path(panel,'none',stroke(rim,8))
    const field=gradient('rush',['#21137c','#1d4de2','#009cf5','#73e7ff','#3052e8','#241168'])+gradient('gilt',metal,'x2=".83" y2="1"')+
      layer(paint('rush'))+disc(322,312,266,paint('aura'))+
      `<g opacity=".26">${beams(315,323,16,'#fff')}</g>`+
      path('M0 164L630 51V176L0 282ZM0 451L630 329V452L0 576Z',paint('grid'),'opacity=".21"')+
      path('M0 405L630 110V184L0 454ZM0 511L630 289V305L0 548Z','#412398','opacity=".6"')+
      path('M0 414L630 117V123L0 425ZM0 518L630 271V281L0 526Z','#fff')+
      path('M0 437L630 133V157L0 460Z','#ff2a62')+
      path('M0 463L630 168V179L0 470Z',gold)+
      layer(paint('dots'),'opacity=".13"')+
      `<g transform="rotate(-23 315 313)">
        <ellipse cx="315" cy="313" rx="232" ry="192" fill="none" stroke="#112363" stroke-width="42"/>
        <ellipse cx="315" cy="311" rx="232" ry="192" fill="none" stroke="url(#gilt)" stroke-width="32"/>
        <ellipse cx="315" cy="308" rx="242" ry="202" fill="none" stroke="#fffcd0" stroke-width="4"/>
        <ellipse cx="315" cy="312" rx="262" ry="220" fill="none" stroke="white" stroke-width="5" stroke-dasharray="3 11"/>
      </g>`+foil(c)
    const flag=path('M0 0H327L272 87H0Z',ink,stroke(rim,6))+
      use('wing',94,54,.78)+label('BUDDY',130,68,34,cream,136,{slant:-11})+
      path('M551 20H610V79L600 90H370L424 20Z',ink)+rarity(c,409,65,'start',false)
    const ribbon=path('M-40 550L675 476 619 607-23 682Z',ink,stroke(rim,8))+
      path('M0 563L630 495V523L0 592Z',paint('grid'),'opacity=".24"')+
      path('M0 659L630 592V614L0 683Z','#ff2b52')+
      path('M0 668L630 600V605L0 674Z',gold)
    return layer(ink)+rect(8,8,614,864,23,'#0c2473',stroke(rim,9))+
      rect(22,390,586,465,17,'#fff7dd')+
      (c.full ? field : frame+clip('window',path(panel,'black'),field))+
      (c.full?rect(0,594,630,290,0,paint('night')):'')+
      flashField([[123,200,1.3],[482,140,.8],[510,305,1.5],[129,455,.86],[98,482,.43]])+
      group('rotate(-16 507 207)',use('star',507,207,1.48,`fill="url(#title)" ${stroke(ink,4)}`))+
      use('star',94,338,.83,`fill="url(#title)" ${stroke(ink,4)}`)+
      (c.play?'':flag)+disc(310,492,155,paint('dust'),'transform="translate(0 380) scale(1 .25)"')+
      portrait(c,c.play?350:315,c.full?302:307,c.full?556:c.play?458:494,c.full?436:410)+
      (c.play?badge(c):'')+
      ribbon+group('rotate(-6 315 594)',fastTitle(c,311,598,516,107,paint(c.matte?'title':c.metallic?'rim':'pearl'),ink))+
      path('M24 666L191 648 153 690H24ZM606 606V660H430L461 623Z',ink)+
      micro(c.play?'CLASH':`LV. ${c.level}`,53,681,21,gold,96)+
      micro(c.play?c.rarity.toUpperCase():'PINBALL',580,650,21,c.play?c.tier:gold,c.play?115:88,'end')+
      rule(c.text,315,746,511,113,c.full?cream:ink,true,c.play?51:34)+
      path('M20 814H610V860H20Z',ink)+footer(c,'#eeefff')+
      sheen(c,path('M0 0H630V20H0ZM0 550L630 481V599L0 668Z','black'))
  }


  function coast(c) {
    const teal='#073952', red='#e53732', sand='#fff4d7'
    const cloud=path('M0 0Q-2-29 31-31C45-98 116-93 127-47Q158-55 163-26Q185-34 195 0Z','#fffce8')
    const frond=path('M0 0Q69-91 166-17Q130-28 116-20L98-31 104-18 83-20 62-34 70-18Q34-19 0 0Z','#076355')
    const palm=path('M-34 230Q16 101-4 0L6 0Q37 126 2 230Z','#9a532e')+
      repeat(6,i=>group(`rotate(${i*49-74}) scale(${1-(i%3)*.13})`,frond))
    const scene=gradient('day',['#0083d9','#3fcaff','#94f6ed','#ffefc0','#ffb960'])+
      layer(paint('day'))+disc(464,224,132,'#ffec85')+disc(464,224,117,paint('title'))+
      group('translate(372 290) scale(1.45)',cloud)+group('translate(-11 360) scale(1.32)',cloud)+
      group('translate(212 228) scale(.5)',cloud)+group('translate(65 193) scale(.65)',cloud)+
      path('M0 401L105 293 198 365 269 322 395 388 526 310 630 339V501H0Z','#3993c2')+
      path('M428 392L548 314 607 329 630 303V423H428Z','#29878b')+
      rect(0,393,630,360,0,'#00a8cb')+
      repeat(12,i=>rect(5+i*171%524,395+(i*29)%117,40+i*6,7,3,i%2?'#7df6e8':'#ddfff0'))+
      path('M0 422Q137 422 221 490T630 452V681H0Z',sand)+
      path('M0 431Q133 434 226 499T630 463V700H0Z','#ffc150')+
      group('translate(93 228) rotate(14) scale(1.1)',palm)+group('translate(575 328) rotate(-8) scale(.69)',palm)+
      path('M0 510Q23 420 75 486Q76 432 121 526Q189 475 238 615L0 668ZM630 480Q598 444 580 505Q512 461 532 543Q392 489 400 659L630 688Z','#12825e')+
      foil(c)
    const photo=rect(27,22,576,564,26,teal)
    const titleX=c.play?193:54
    return layer(sand)+(c.full?scene:clip('photo',photo,scene)+rect(27,22,576,564,26,'none',stroke(c.metallic?paint('rim'):teal,c.metallic?12:5)))+
      path('M0 581Q135 554 257 580T630 550V880H0Z',sand)+
      disc(314,535,173,paint('dust'),'transform="translate(0 431) scale(1 .2)"')+
      portrait(c,c.play?358:315,c.full?358:360,c.full?556:c.play?421:524,c.full?404:385)+
      group('rotate(-4 316 115)',label(c.name,titleX,133,c.name.length>17?59:81,c.metallic?paint('rim'):red,562-titleX,{font:'serif',weight:900,slant:-12,edge:stroke(c.metallic?teal:sand,11)+' paint-order="stroke"'}))+
      micro('S U N   C O A S T',titleX,65,17,'white',262)+
      (c.play?badge(c):'')+
      group('rotate(10 526 555)',disc(526,555,64,sand,stroke(red,5))+disc(526,555,54,'none',stroke(red,3))+
        use('star',526,535,.7,`fill="${red}"`)+label(c.num,526,587,39,red,94,{anchor:'middle',font:'tech'}))+
      path('M45 608H429M45 804H586','none',stroke(teal,3)+' stroke-dasharray="7 7"')+
      micro(c.play?'CLASH':`PINBALL  /  LV. ${c.level}`,49,651,24,red,260)+rarity(c,401,651)+
      rule(c.text,49,727,530,126,teal,false,c.play?52:33)+footer(c,teal)+
      sheen(c,disc(526,555,64,ink))
  }

  function shift(c) {
    const lime='#daff30', pink='#ff2760', black='#111220'
    const action=layer(c.accent)+
      path('M0 0H620L0 530ZM630 24L3 619H630Z',pink)+
      path('M0 124L353 0H630L0 271ZM0 290L434 165 0 332ZM0 424L630 240V397L0 552Z',black)+
      label(c.num,289,424,515,'#fff',591,{font:'condensed',weight:400,slant:-13,anchor:'middle',edge:'opacity=".31"'})+
      path('M0 0H353L0 305ZM630 345V591H312Z',paint('dots'),'opacity=".44"')+
      repeat(6,i=>path(`M${432+i*37} 74l-60 89h18l61-89Z`,lime))+
      path('M0 479L630 364V394L0 547Z',lime)+foil(c)
    const side=group('translate(68 456) rotate(-90)',micro('BIT SHIFT   //   01',0,0,24,lime,235))
    return layer(black)+(c.full?action:clip('live',path('M6 4H624V503L537 576H91V194H6Z',black),action))+
      portrait(c,c.play?346:326,292,c.full?556:c.play?434:465,c.full?422:413)+
      (c.play?badge(c):rect(0,0,148,185,0,c.metallic?paint('rim'):lime)+label('01',82,133,100,black,100,{font:'condensed',weight:400,anchor:'middle',slant:-9})+
        micro('SERIES',39,165,17,black,84))+
      (c.full?'':side)+
      path('M0 523H503L544 486H630V880H0Z',black)+
      path('M0 464H150L110 524H0ZM630 470V527H517L561 470Z',black)+
      path('M0 464H150L110 524H0ZM630 470V527H517L561 470Z',paint('grid'))+
      label(c.name.toUpperCase(),42,c.name.length>17?603:617,c.name.length>17?68:104,c.metallic?paint('rim'):lime,525,{font:'condensed',weight:400,slant:-9})+
      rect(35,636,557,161,4,'#fff')+
      rect(38,637,10,160,0,pink)+rule(c.text,64,717,510,139,black,false,c.play?54:35)+
      rarity(c,45,838,'start',false)+micro(c.edition,310,838,18,lime,151,'middle')+
      micro(c.serial,585,838,21,'white',159,'end')+
      sheen(c,rect(37,637,10,160,0,black))
  }

  function lunar(c) {
    const brass=c.matte?'#ecc883':paint('rim')
    const arch='M59 533V303A256 256 0 1 1 571 303V533L315 595Z'
    const midnight=gradient('nebula',['#13183d','#463685','#c7509f','#fcab95','#161b43'])+
      layer(paint('nebula'))+disc(315,270,175,paint('aura'))+
      path('M420 106A183 183 0 1 0 477 355A177 177 0 0 1 420 106Z',paint('rim'))+
      repeat(51,i=>disc(21+i*129%572,54+(i*131)%435,1+(i%3),'#fff4c0'))+
      path('M0 444L108 338 170 432 206 392 353 485 492 348 513 392 590 318 630 401V673H0Z','#302560')+
      path('M0 470L126 401 264 510 401 478 514 406 588 433 630 394V686H0Z','#1b1b42')+foil(c)
    const trim=repeat(2,i=>group(i?'translate(630 0) scale(-1 1)':'translate(0 0)',
      path('M35 258V35H210Q40 77 35 258ZM47 133Q55 59 131 47Q98 98 47 133Z','none',stroke(brass,3))+
      use('flash',62,62,.74,`fill="${brass}"`)+
      path('M41 315V543L157 577','none',stroke(brass,3))+
      disc(49,559,6,brass)))
    return layer(paint('night'))+(c.full?midnight:clip('arch',path(arch,ink),midnight)+path(arch,'none',stroke(brass,6)))+
      trim+
      flashField([[139,207,.7],[171,179,.32],[490,259,.65],[139,336,.43],[419,115,.8]])+
      portrait(c,c.play?339:315,c.full?301:317,c.full?555:c.play?398:427,c.full?475:410)+
      (c.play?badge(c):'')+
      path('M0 574L315 539 630 574V880H0Z','#0a1028')+
      rect(15,15,600,850,19,'none',stroke(brass,4))+
      path('M39 577H591','none',stroke(brass,2))+
      group('translate(315 562)',disc(0,0,26,ink,stroke(brass,2))+use('flash',0,0,.7,`fill="${brass}"`))+
      label(c.name,315,650,c.name.length>18?49:71,brass,526,{anchor:'middle',font:'serif',weight:700})+
      path('M85 670H545','none',stroke(brass,2))+
      rule(c.text,315,739,500,118,cream,true,c.play?51:32)+
      micro(c.serial,54,835,18,cream,146)+rarity(c,315,835,'middle',false)+micro(c.edition,576,835,18,cream,146,'end')+
      sheen(c,disc(315,562,26,ink))
  }

  function wave(c) {
    const blue='#163055', orange='#fc4e1b'
    const scene=gradient('dome',['#063193',c.accent,'#73f8e9','#fff'])+
      layer(paint('dome'))+disc(402,312,202,paint('aura'))+
      repeat(9,i=>disc(383,302,93+i*30,'none',stroke('#fff',i%3?2:11)+' opacity=".54"'))+
      group('rotate(-34 315 312)',`<ellipse cx="315" cy="312" rx="401" ry="98" fill="none" stroke="#fe6214" stroke-width="23"/>
      <ellipse cx="315" cy="312" rx="424" ry="114" fill="none" stroke="white" stroke-width="7"/>`)+foil(c)
    const pod='M35 356Q35 165 216 160L454 121Q597 106 597 250V417Q597 553 418 553H205Q35 553 35 416Z'
    return layer(paint('pearl'))+
      (c.full?scene:path(pod,blue,stroke(blue,14))+clip('domeCut',path(pod,ink),scene)+path(pod,'none',stroke(c.metallic?paint('rim'):'#fff',c.metallic?10:6)))+
      portrait(c,c.play?353:315,337,c.full?553:c.play?421:487,c.full?422:401)+
      (c.play?badge(c):disc(66,69,26,c.metallic?paint('rim'):orange,stroke('#fff',5))+disc(66,69,11,'white'))+
      label(c.name.toLowerCase(),c.play?191:102,110,c.name.length>17?58:71,blue,c.play?379:464,{space:-4,slant:-9,edge:stroke('white',10)+' paint-order="stroke"'})+
      rect(0,565,630,315,0,paint('pearl'))+
      (c.full?'':rect(14,14,602,852,22,'none',stroke('#8ca1c2',3)))+
      repeat(17,i=>rect(50+i*10,586,5,21,2,blue))+
      rect(241,584,115,25,11,c.metallic?paint('rim'):orange)+micro(c.num,299,604,20,c.metallic?ink:'white',94,'middle')+
      rarity(c,407,603)+
      rect(33,629,564,170,47,c.metallic?paint('rim'):blue)+rect(38,636,554,159,42,'#d7fafd')+
      rule(c.text,315,714,514,142,ink,true,c.play?53:34)+
      micro(c.serial,56,842,18,blue,135)+micro(c.edition,315,842,18,blue,220,'middle')+
      repeat(4,i=>disc(477+i*29,835,9,i?blue:orange))+
      sheen(c,path('M35 632H595V638H35Z',ink))
  }


  function prepare(card,o) {
    const finish=valid(finishes,card.finish,'standard')
    const rarity=valid(tiers,card.rarity,'Common')
    const secret=finish==='secret', play=o.view==='play', full=finish==='full_art'
    const num=String(Math.max(0, Math.trunc(Number(card.number)||0))).padStart(3,'0')
    const game=card.game||{}
    const crop=Array.isArray(card.crop) && card.crop.length===6 && card.crop.every(Number.isFinite) &&
      card.crop.slice(2).every(n=>n>0) ? card.crop : [0,0,1,1,1,1]
    return {
      family:valid(families,o.family,'circuit'), pattern:valid(patterns,o.pattern,'stars'), small:o.thumbnail,
      energy:clamp(o.intensity??.85,0,1), metallic:finish==='metallic', matte:finish==='standard', holo:finish==='holographic'||secret||full,
      play, full, secret, finish, rarity, tier:tiers[rarity], num,
      serial:(secret?'EX / ':'NO. ')+num, edition:secret?'ECLIPSE':finishes[finish].toUpperCase(),
      accent:/^#[0-9a-f]{6}$/i.test(card.accent)?card.accent:'#08b9e8',
      name:String(card.name||'Buddy'), level:Math.max(1,Math.trunc(card.level)||1), art:card.art, crop,
      strength:Math.trunc(clamp(game.strength,1,5)), type:valid({Speed:1,Fly:1,Power:1},game.type,'Speed'),
      text:play?game.abilityText||'No special ability.':card.pinballText||card.flavorText
    }
  }

  function renderCard(host,card,options={},back="orbit") {
    const shell=document.createElement('div')
    const shadow=shell.attachShadow({mode:'open'})
    const covered=options.view==='back'
    // Never consult even a single field on the concealed card.
    const c=covered?{matte:true}:prepare(card,options)
    const interactive=!!options.interactive
    const media=matchMedia('(prefers-reduced-motion: reduce)')
    const reduced=()=>options.reducedMotion || media.matches
    let lampX=0, lampY=0, lastX=0, lastY=0
    const render={circuit,coast,shift,lunar,wave}
    const design=covered ? `<image width="630" height="880" href="${new URL('backs/'+back+'.svg',base).href}"/>` :
      render[c.family](c)
    const description=covered?'Buddy card back':`${c.name}, ${c.rarity}, ${finishes[c.finish]}. ${c.play?c.type+' '+c.strength:'Level '+c.level}. ${c.text||''}`
    shell.setAttribute('role','img')
    shell.setAttribute('aria-label',description+(!covered&&!c.art?' Art pending.':''))
    shell.style.cssText='display:block;width:100%;aspect-ratio:63/88;position:relative;isolation:isolate;line-height:0'
    shadow.innerHTML=`<style>
        svg{display:block;width:100%;height:100%;border-radius:4.76190476% / 3.40909091%;overflow:hidden;
          box-shadow:inset 0 0 0 1px #ffffff38;pointer-events:none;user-select:none;transform-origin:50% 50%}
      </style><svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 630 880" aria-hidden="true">
      <defs>${commonDefs}${material(c)}</defs>
      ${design}
      ${c.small?'':layer(paint('paper'),`opacity="${c.matte?.88:.51}"`)}
      ${layer(paint('spec'),`data-gloss opacity="${c.matte?.053:.104}"`)}
      ${rect(1,1,628,878,29,'none',stroke('#ffffff6e',2))}
    </svg>`
    const $=sel=>shadow.querySelector(sel)
    const svg=$('svg')
    const art=$('[data-portrait]')
    if (art) art.onerror=()=>{
      if (!art.parentNode) return
      shell.setAttribute('aria-label',description+' Art pending.')
      art.parentNode.innerHTML=placeholder()
    }
    const spec=$('#spec'), rim=$('#rim'), gilt=$('#gilt'), depth=$('[data-depth]')
    const lights=[0,1,2].map(j=>$('#light'+j))
    const plates=[1,2].map(j=>$(`[data-facet="${j}"]`))
    const glints=shadow.querySelectorAll('[data-glint]')
    const lamp=$('[data-lamp]'), eclipse=$('[data-eclipse]')
    const energy=$('[data-energy]')
    let visible=false, auto=false, over=false, frame=0, dead=false, last=0, paused=false
    function setLighting(degrees,intensity=c.energy) {
      const angle=(Number(degrees)||0)*Math.PI/180
      lampX=Math.cos(angle)
      lampY=Math.sin(angle)
      const strength=clamp(intensity,0,1)
      energy?.setAttribute('opacity',strength)
      $('[data-hot]')?.setAttribute('opacity',strength*.46)
      if (!c.matte) c.energy=strength
      setTilt(lastX,lastY)
    }
    function setTilt(x,y) {
      if (dead) return
      lastX=x=clamp(x); lastY=y=clamp(y)
      const u=x+.46*lampX, v=y+.46*lampY
      svg.style.transform=reduced()||(!x&&!y)?'none':`perspective(1100px) rotateY(${x*10}deg) rotateX(${-y*10}deg)`
      if (depth) depth.setAttribute('transform',reduced()?'translate(0 0)':`translate(${x*6} ${y*6})`)
      spec.setAttribute('gradientTransform',`translate(${317+u*390} ${350+v*420}) rotate(${27+14*v+lampY*22})`)
      if (!c.matte) rim.setAttribute('gradientTransform',`rotate(${(28*u+64*v)*c.energy} .5 .5) translate(${u*.18*c.energy} ${v*.14*c.energy})`)
      if (gilt && !c.matte) gilt.setAttribute('gradientTransform',`rotate(${(31*u-53*v)*c.energy} .5 .5)`)
      if (!c.holo) return
      lamp.setAttribute('transform',`translate(${315+u*226} ${340+v*239})`)
      lights.forEach((g,i)=>{
        const theta=[.48,-.82,1.3][i]+v*.28+lampY*.22
        const phase=u*Math.cos(theta)+v*Math.sin(theta)
        g.setAttribute('gradientTransform',`translate(315 343) rotate(${theta*180/Math.PI}) translate(${phase*265} 0)`)
        if (i) plates[i-1].setAttribute('opacity',.34+.64*Math.cos(phase*3.1+i*.7)**4)
      })
      glints.forEach((g,i)=>g.setAttribute('opacity',.06+.94*Math.sin(i*3.51+u*3+v*(i%3+1))**12))
      if (eclipse) eclipse.setAttribute('opacity',c.energy*Math.max(0,1-3*Math.abs(u-.7)))
    }
    const tick=t=>{
      if (t-last>33) {
        setTilt(.68*Math.sin(t*.00077),.53*Math.cos(t*.00091))
        last=t
      }
      frame=requestAnimationFrame(tick)
    }
    function sync() {
      cancelAnimationFrame(frame)
      if (!dead && !paused && !over && auto && visible && !document.hidden && !reduced()) frame=requestAnimationFrame(tick)
      else if (!over) setTilt(0,0)
    }
    const events=new AbortController()
    const on=(el,type,f)=>el.addEventListener(type,f,{signal:events.signal})
    if (interactive) {
      shell.style.cursor='grab'
      shell.style.touchAction='none'
      const turn=Number(options.rotation||0)*Math.PI/180
      const move=e=>{
        if (!over) {over=true; sync()}
        const box=shell.getBoundingClientRect()
        const dx=2*(e.clientX-box.left)/box.width-1, dy=2*(e.clientY-box.top)/box.height-1
        setTilt(dx*Math.cos(turn)+dy*Math.sin(turn),dy*Math.cos(turn)-dx*Math.sin(turn))
      }
      on(shell,'pointermove',move)
      on(shell,'pointerdown',e=>{shell.setPointerCapture(e.pointerId); shell.style.cursor='grabbing'; move(e)})
      on(shell,'lostpointercapture',()=>{shell.style.cursor='grab'; over=false; sync()})
      on(shell,'pointerleave',e=>{if (!shell.hasPointerCapture(e.pointerId)) {over=false; sync()}})
    }
    let observer
    if (options.autoTilt) {
      auto=true
      observer=new IntersectionObserver(([entry])=>{visible=entry.isIntersecting; sync()})
      observer.observe(shell)
      on(document,'visibilitychange',sync)
    }
    if (interactive||auto) on(media,'change',sync)
    setLighting(options.light??-48)
    host.append(shell)
    return {setTilt,setLighting,pause(value){ paused=value; sync() },destroy(){
      dead=true
      events.abort()
      observer?.disconnect()
      cancelAnimationFrame(frame)
      if (art) art.onerror=null
      shell.remove()
    }}
  }
  const mount=(host,card,options)=>renderCard(host,card,options)
  const previewBack=(host,back,options)=>renderCard(host,null,{...options,view:'back'},valid(backs,back,'orbit'))
  window.BuddyCardsV1=Object.freeze({mount,previewBack,families,finishes,patterns,backs,tiers})
})()
