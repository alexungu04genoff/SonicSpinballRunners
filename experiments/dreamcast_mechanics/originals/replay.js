// The three fixture palettes share one mipmapped array of the project's route artwork.
// Keep the shadow map on unit 0. No image loading or extra draw is needed.
const originalTextures = new WeakMap()
function bindOriginalArt(gl, program) {
  if (originalTextures.has(program)) return
  const {pixels, side} = window.ORIGINAL_ART || {pixels:'/////w==', side:1}
  const bytes = Uint8Array.from(atob(pixels), c => c.charCodeAt(0))
  const layers = bytes.length / (4*side*side)
  const target = gl.TEXTURE_2D_ARRAY
  const tex = gl.createTexture()
  gl.activeTexture(gl.TEXTURE1)
  gl.bindTexture(target,tex)
  gl.texImage3D(target,0,gl.RGBA8,side,side,layers,0,gl.RGBA,gl.UNSIGNED_BYTE,bytes)
  gl.generateMipmap(target)
  gl.texParameteri(target,gl.TEXTURE_MIN_FILTER,gl.LINEAR_MIPMAP_LINEAR)
  gl.uniform1i(gl.getUniformLocation(program,'originalArt'),1)
  gl.activeTexture(gl.TEXTURE0)
  originalTextures.set(program,tex)
}

// Presentation-only playback of extracted parts, using the design bench's staged event clock.
// The rig is already in playfield pixels. Preserve each machine's own hinge and stroke.
function drawOriginal(g, id, t, c, event) {
  const key = id === 'magnetic_field' && c.repel ? 'magnetic_repel' : id
  const parts = (window.ORIGINAL_ZONES[c.zone] || window.ORIGINALS)[key]
  const all = () => { for (const mesh of parts) g.mesh(mesh) }
  const {sin, cos, ceil} = Math
  const age = t - .43
  const flash = age < 0 ? 0 : Math.max(0, .12 - age)
  const down = t >= .4 && t < 1.4
  if (id.endsWith('_flipper')) {
    const side = id === 'right_flipper' ? -1 : 1
    const hinge = -side * (id === 'aux_flipper' ? 16.25 : 24.375)
    const angle = -.32 + clamp((t-.38)*8.5, 0, .8) - clamp((t-.65)*7, 0, .8)
    g.group(hinge, 0, 0, 0, 0, side*angle, () => g.group(-hinge, 0, 0, 0, 0, 0, all))
    return
  }
  if (['moving_bumper', 'round_bumper', 'triangle_bumper'].includes(id)) {
    const x = id === 'moving_bumper' ? 24 * sin(age * 3.75) : 0
    g.group(x, 0, 0, 0, 0, 0, all, 1, 1, 1 + 2 * flash)
    return
  }
  for (const mesh of parts) {
    const {name, part} = mesh
    const i = Number(part)
    const draw = () => g.mesh(mesh)
    switch (id) {
      case 'score_chute':
        if (!part || (t >= .4 + i/6 && t < .9)) draw()
        break
      case 'spinner':
        if (part === 'vane') {
          g.group(0, 0, 20, event.spin, 0, 0, () => g.group(0, 0, -20, 0, 0, 0, draw))
        } else draw()
        break
      case 'spring': {
        const stroke = part ? 3.5 * pulse(t, .43, .2) : 0
        g.group(0, -stroke, -.3*stroke, 0, 0, 0, draw)
        break
      }
      case 'slingshot':
        if (name === 'ActiveRubber' && age >= 0 && age < .2) {
          const scale = 1 + (.2 - age)*2
          g.group(0, 0, 8*(1-scale), 0, 0, 0, draw, 1, 1, scale)
        } else draw()
        break
      case 'switch_target':
      case 'wall_switch': {
        const press = down && part ? -5.3 : 0
        const wall = id === 'wall_switch'
        const color = down && name === 'ColoredButton' ? '#2689ff' : mesh.rgb
        g.group(0, wall ? -.4*press : 0, wall ? 0 : press, 0, 0, 0, () => g.mesh(mesh, color))
        break
      }
      case 'drop_target_bank': {
        const hit = event.hits[i]?.[0]
        const retraction = part ? clamp((t - hit)*8) * (1-clamp((t-2.78)*8)) : 0
        g.group(0, 0, 0, 0, 0, 0, draw, 1, 1, Math.max(.08, 1 - retraction))
        break
      }
      case 'lane_indicator':
      case 'lane_barrier':
        if (!name.startsWith('PassingLane')) draw()
        else g.mesh(mesh, event.lit === 3 ? '#b6fff1' : Number(name.slice(-1)) <= event.lit ? '#4affaa' : mesh.rgb)
        break
      case 'one_way_gate':
        if (!part || t < .4 || t >= 1.45) draw()
        break
      case 'diverter':
        if (part === 'arm') g.group(0, 0, 0, 0, 0, event.angle, draw)
        else if (name === 'PendingStateIndicator' && t >= .23 && t < .73) g.mesh(mesh, '#ffc84c')
        else draw()
        break
      case 'dash_panel':
        if (name.startsWith('CyanChevron') && t >= .44 && t < .74) g.mesh(mesh, '#c6ffff')
        else draw()
        break
      case 'launch_tube':
      case 'covered_tube': {
        const tunnel = id === 'covered_tube'
        const release = tunnel ? 1.36 : 1.4
        const exit = tunnel ? 1.82 : 1.8
        const charge = clamp(1 + (t - release)/1.2)
        const time = clamp(t-release)
        const distance = tunnel ? 160*time/.46 : 410*time - 27.5*time*time
        const pull = charge * 19.2 * (1 - clamp(distance/22))
        if (part === 'head') g.group(0, -pull, 0, 0, 0, 0, draw)
        else if (part === 'coil') {
          const scale = 1 - pull/25
          g.group(0, -94.4*(1-scale), 0, 0, 0, 0, draw, 1, scale, 1)
        } else if (part === 'pulse') {
          if (t >= release && t < exit) g.group(0, Math.min(160,distance), 0, 0, 0, 0, draw)
        } else if (part === 'burst') {
          if (t >= exit && t < exit+.28) {
            const s = 1 + (t-exit)/.28 * 1.5
            g.group(0, 97*(1-s), 4.8*(1-s), 0, 0, 0, draw, s, s, s)
          }
        } else if (!part || (t < exit && i < ceil(4*charge))) draw()
        break
      }
      case 'magnetic_field':
      case 'magnetic_repel': {
        if (!part) { draw(); break }
        const phase = (t*.4 + i/6) % 1
        const radius = 20 + 68*(key === 'magnetic_repel' ? phase : 1-phase)
        const angle = -i*TAU/6
        g.group(cos(angle)*radius, sin(angle)*radius, .012*radius, 0, 0, 0, draw)
        break
      }
      case 'ring':
      case 'ring_link':
      case 'bonus_rack': {
        const start = id === 'ring' ? .6 : .4 + i*.3
        const u = clamp((t-start)/.2)
        if (u === 1) break
        const x = id === 'ring' ? 0 : (i-1)*18
        const ball = event.ball || [x, 0, 6]
        const s = 1 - .75*smooth(.7, 1, u)
        g.group(mix(x, ball[0], u*u), mix(0, ball[1], u*u), mix(6, ball[2], u*u), 0, 0, t*.75*TAU,
          () => g.group(-x, 0, -6, 0, 0, 0, draw), s, s, s)
        break
      }
      case 'goal':
        if (t >= .62) g.mesh(mesh, name === 'GoalClasps' ? '#fff3bc' : '#ffd447')
        else draw()
        break
      case 'spawn':
        if (t < .35) draw()
        break
      case 'enemy_hit': {
        const progress = (t-.4)/.28
        if (Math.floor(progress*17) === i) {
          const s = 1 - .12*smooth(.6, 1, progress)
          const pitch = c.field ? 40*Math.PI/180 : -(c.tilt ?? -.58)
          const yaw = c.field ? 0 : -(c.yaw ?? -.29)
          g.group(0, 0, 10.5, pitch, 0, yaw, () => g.group(0, 0, -10.5, 0, 0, 0, draw), s, s, s)
        }
        break
      }
      default: draw()
    }
  }
}
