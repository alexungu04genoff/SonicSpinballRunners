extends Node3D
## Presentation only. All motion, including shader time, is a function of one playhead.
const Pose = preload("res://experiments/visual_lab/chaos/pose.gd")
const Surface = preload("res://experiments/visual_lab/chaos/surface.gd")
const WATER = preload("res://experiments/visual_lab/chaos/water.gdshader")
const CORE = preload("res://experiments/visual_lab/chaos/core.gdshader")
const RunnerMotion = preload("res://experiments/visual_lab/runner_motion.gd")
enum Clip { IDLE, GLIDE, STRIKE, GATHER, SPHERE, BOUNCE, MELT, SPRING }
const CLIPS := ["Idle", "Tidal glide", "Stretch strike", "Gather into ball", "Water sphere", "Impact test", "Melt & reform", "Dash Ring"]
const LENGTHS := [4.8, .48, 2.4, 4.2, 3.6, 2.8, 4.8, RunnerMotion.DASH_RING_SECONDS]
const RADIUS := .476
# One table Ball radius in pose units. The standing crest is about 2.04
# units high. Keep the studio's smaller floating sphere for the lab studies.
const PLAY_RADIUS := .80
const VICTORIES := ["Rising tide", "Breaker", "Undertow"]

var body := Node3D.new()
var water := ShaderMaterial.new()
var vortex := ShaderMaterial.new()
var shell: MeshInstance3D
var puddle: MeshInstance3D
var ball: MeshInstance3D
var eyes: Array[MeshInstance3D] = []
var brain: Array[MeshInstance3D] = []
var bubbles: Array[MeshInstance3D] = []
var drops: Array[MeshInstance3D] = []
var bubble_count := 0
var gameplay := false
var focus := Vector3.ZERO
var ripple := 0.0
var submersion := 0.0
var height := 0.0
var foot_l := Vector3.ZERO
var foot_r := Vector3.ZERO
var tap_time := -10.0


func tap(point: Vector3, seconds: float) -> void:
    tap_time = seconds
    vortex.set_shader_parameter("tap_axis",point.normalized())


func _ready() -> void:
    water.shader = WATER
    vortex.shader = WATER
    vortex.set_shader_parameter("orb", true)
    add_child(body)
    shell = _part(body, null, water)
    puddle = _part(self, null, water)
    ball = _part(self, _sphere(20, 9) if gameplay else _sphere(48, 28), vortex)
    var eye_mat := _inside(1)
    var brain_mat := _inside(0)
    var air_mat := _inside(2)
    var lens := _sphere(8, 3) if gameplay else _sphere(24, 14)
    var bead := _sphere(4, 1) if gameplay else _sphere(12, 6)
    for i in 2:
        eyes.append(_part(body, lens, eye_mat))
        brain.append(_part(body, lens, brain_mat))
    for i in 26:
        bubbles.append(_part(self, bead, air_mat))
    for i in 12:
        drops.append(_part(self, bead, water))


func _inside(kind: int) -> ShaderMaterial:
    var mat := ShaderMaterial.new()
    mat.shader = CORE
    mat.set_shader_parameter("kind",kind)
    return mat


func _sphere(sides: int, rings: int) -> SphereMesh:
    var sphere := SphereMesh.new()
    sphere.radial_segments = sides
    sphere.rings = rings
    return sphere


func _part(parent: Node3D, mesh: Mesh, material: ShaderMaterial) -> MeshInstance3D:
    var part := MeshInstance3D.new()
    part.mesh = mesh
    part.material_override = material
    part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(part)
    return part


func configure(finish: int, density: float, waves: float) -> void:
    for mat: ShaderMaterial in [water, vortex]:
        mat.set_shader_parameter("finish",finish)
        mat.set_shader_parameter("density",density)
        mat.set_shader_parameter("waves",waves)


func sample(clip: int, seconds: float, victory := -1) -> void:
    var t: float = seconds / LENGTHS[clip]
    var phase := t * TAU
    var gather := 0.0
    var melt := 0.0
    var splash := 0.0
    var impact := 0.0
    var recoil := 0.0
    var orb_y := .73 + .059 * sin(phase * 2.0)
    var pool_size := 0.0
    ripple = 0.0
    bubble_count = 0
    height = 0.0
    match clip:
        Clip.GATHER:
            gather = smoothstep(.08,.38,t) - smoothstep(.68,.92,t)
        Clip.SPHERE:
            gather = 1.0
            if gameplay: orb_y = PLAY_RADIUS
        Clip.BOUNCE:
            gather = 1.0
            var beat := fposmod(t*2.0 + .5,1.0)
            var flight := clampf((beat-.084)/.916,0.0,1.0)
            var pulse := maxf(0.0,beat-.046)
            recoil = sin(pulse*33.0) * exp(-12.0*pulse)
            impact = smoothstep(0,.039,beat) - smoothstep(.039,.12,beat)
            orb_y = RADIUS * (1.0 - .34*impact + .17*recoil) + 3.57*flight*(1.0-flight)
            height = orb_y - RADIUS
            splash = beat * 2.6
            ripple = minf(1,beat*1.76)
        Clip.MELT:
            melt = smoothstep(.09,.39,t) - smoothstep(.61,.89,t)
            pool_size = smoothstep(.01,.17,t) - smoothstep(.82,.99,t)
            ripple = clampf((t-.18)*2.65,0,1)
            splash = (t-.23)*5.0 if t < .6 else (t-.655)*5.0

    submersion = melt
    var age := seconds - tap_time
    var tap_age := age if clip == Clip.SPHERE and age >= 0.0 else 1.0
    vortex.set_shader_parameter("tap_age",minf(1.0,tap_age))
    water.set_shader_parameter("phase",phase)
    vortex.set_shader_parameter("phase",phase)
    vortex.set_shader_parameter("impact",impact + absf(recoil)*.5)
    body.visible = gather < .82 and melt < .985
    if body.visible:
        _figure(clip,phase,gather,melt,orb_y,victory)
    ball.visible = gather > .08
    if ball.visible:
        var radius := (PLAY_RADIUS if gameplay else RADIUS) * smoothstep(.08,.86,gather)
        var squash := 1.0 - .34*impact + .17*recoil
        if clip != Clip.BOUNCE and not gameplay:
            squash += .018*sin(phase*3.0)
        var width := 1.0 / sqrt(squash)
        ball.position = Vector3(0,orb_y,0)
        ball.scale = Vector3(width,squash,width)*2.0*radius
        focus = focus.lerp(ball.position,smoothstep(.35,.76,gather))
        if gather >= .72:
            for i in 13:
                var a := phase*(1+i%2) + i*2.4
                var q := Vector3(cos(a),sin(a)*.6 + .5*cos(i*4.68),sin(a)*.74).normalized()
                q *= .57 + .21*sin(i*1.38)
                _bubble(ball.position + q*ball.scale*.5, radius*(.029+.034*absf(sin(i*3.6))))
    puddle.visible = pool_size > .01
    if puddle.visible:
        var pool := Surface.new()
        pool.pool((1.0-.087*melt) * pool_size,phase,.16*sin(melt*PI))
        puddle.mesh = pool.bake()
        if melt >= .985:
            focus = Vector3.UP*.09
    for i in range(bubble_count,bubbles.size()):
        bubbles[i].hide()
    if clip != Clip.STRIKE:
        _spray(splash,clip == Clip.MELT)


func _figure(clip: int, phase: float, gather: float, melt: float, orb_y: float, victory: int) -> void:
    var pose := Pose.new()
    var t := phase/TAU
    var strike := 0.0
    var pull := 0.0
    if clip == Clip.STRIKE:
        pull = smoothstep(.03,.208,t) - smoothstep(.22,.31,t)
        strike = smoothstep(.235,.347,t) - smoothstep(.47,.676,t)
    pose.skin.gameplay = gameplay
    pose.spring = clip == Clip.SPRING
    pose.victory = victory
    body.rotation.y = phase if pose.spring else 0.0
    pose.build(0.0 if pose.spring else phase,1.0 if clip == Clip.GLIDE else 0.0,strike,pull,gather,melt)
    if clip == Clip.STRIKE:
        _strike_spray((t-.338)/.145,pose.fingertip)
    shell.mesh = pose.skin.bake()
    var weight := 1.0-gather*.94
    # Let the waterline swallow the legs first. The face stays full until
    # submersion, and the crest is the first thing to resurface.
    var sink := 1.0 - .42*melt
    body.scale = Vector3(weight*(1.0-.32*melt),weight*sink,weight*(1.0-.32*melt))
    body.position = Vector3.UP * (gather * (orb_y-.14) - 1.29*melt)
    foot_l = body.transform * pose.feet[0]
    foot_r = body.transform * pose.feet[1]
    focus = body.transform * (pose.head * (Vector3.UP*.213))
    focus.y = maxf(.09,focus.y)
    var blink := 1.0 if clip in [Clip.GLIDE, Clip.SPRING] else 1.0 - .89*pow(maxf(0,cos(phase-4.18)),185)
    for i in 2:
        var s := float(i*2-1)
        var lens := Basis(Vector3.UP,.60*s) * Basis(Vector3.BACK,.49*s)
        eyes[i].transform = pose.head * Transform3D(lens.scaled_local(Vector3(.242,.116*blink,.108)),
            Vector3(.115*s,-.018,.191))
        brain[i].transform = pose.head * Transform3D(Basis(Vector3.RIGHT,-.17).scaled_local(Vector3(.099,.205,.152)),
            Vector3(.036*s,.284+.007*sin(phase*2.0),.052))
    if gather < .72:
        for bead in pose.bubbles:
            var point := Vector3(bead.x,bead.y,bead.z)
            point.y += .011*sin(phase*2.0+point.x*12.0)
            _bubble(body.transform * point, bead.w*weight*sink)


func _bubble(point: Vector3, radius: float) -> void:
    if point.y < radius:
        return
    var bubble := bubbles[bubble_count]
    bubble.show()
    bubble.position = point
    bubble.scale = Vector3.ONE*radius*2.0
    bubble_count += 1


func _strike_spray(age: float, tip: Vector3) -> void:
    var direction := Vector3(.91,.18,.37).normalized()
    var lateral := direction.cross(Vector3.UP).normalized()
    for i in drops.size():
        var drop := drops[i]
        var f := age * (1.14+.15*sin(i*2.4))
        drop.visible = f > 0 and f < 1
        if not drop.visible:
            continue
        var radial := Vector3.UP*sin(i*2.4) + lateral*cos(i*2.4)
        var velocity := direction*(.12+.05*cos(i)) + radial*.295
        drop.position = tip + velocity*f - Vector3.UP*f*f*.14
        drop.basis = Basis(Quaternion(Vector3.UP,velocity.normalized()))
        drop.scale = Vector3(1,2.1,1)*(.037+.014*sin(i))*sin(PI*f)


func _spray(age: float, melting: bool) -> void:
    for i in drops.size():
        var a := i*2.4
        var f := age * (1.14+.15*sin(a))
        var drop := drops[i]
        drop.visible = f > 0 and f < 1
        if not drop.visible:
            continue
        var direction := Vector3(cos(a),0,sin(a))
        var distance := (.47 if melting else .32) + f*(.55+.19*cos(a*3.0))
        drop.position = direction*distance + Vector3.UP*(.028+f*(1.0-f)*(1.33+.65*cos(a*4.0)))
        drop.basis = Basis(direction.cross(Vector3.UP), (f-.5)*2.7)
        drop.scale = Vector3(1,1.6,1)*(.059+.021*sin(a*7.0))*sin(f*PI)
