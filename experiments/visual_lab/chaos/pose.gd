extends RefCounted
## Poses use the supplied Runners Chaos illustration and joint proportions.
## A continuous sweep from chin to crest lets the tip lag behind the gaze.
const Surface = preload("res://experiments/visual_lab/chaos/surface.gd")

var skin := Surface.new()
var head: Transform3D
var bubbles: Array[Vector4] = []
var feet: Array[Vector3] = []
var phase: float
var glide: float
var reach: float
var windup: float
var fingertip: Vector3
var fold: float
var sinking: float
var spring := false
var victory := -1


func build(angle: float, skating: float, strike: float, pull: float, gather: float, melt: float) -> void:
    phase = angle
    glide = skating
    reach = strike
    windup = pull
    fold = gather
    sinking = smoothstep(.02,.32,melt)
    var sway := sin(phase)
    var breath := sin(phase * 2.0)
    if glide > 0.0:
        # Highest between contacts, lowest as the support leg takes the weight.
        sway *= .28
        breath = cos(phase * 2.0)
    var hips := Vector3(.045 * sway, .85 + .035 * breath - .076 * glide - .13 * reach, -.085 - .075 * glide)
    var chest := hips + Vector3(.064 * sway + .22 * reach, .296 - .061 * glide, .10 + .23 * glide + .09 * reach)
    chest += Vector3(-.14,-.095,-.055)*windup
    var skull := chest + Vector3(.028 * sway, .239 + .012 * sin(phase * 2.0 - .65), .095 + .08 * glide)
    var tilt := .053 * sin(phase * 2.0 - .4) - .10 * glide - .19 * fold
    var yaw := lerpf(.23,.042,glide) * sin(phase - .52) + .77 * reach + .27 * windup
    if spring:
        hips = Vector3(0,1.09,.042)
        chest = hips + Vector3(0,.307,-.038)
        skull = chest + Vector3(0,.248,-.015)
        tilt = -.53
        yaw = 0.0
    elif victory >= 0:
        # A lifted claw, a diving sweep and a two-handed guard. Hold each
        # silhouette through the camera turn, with a small upward follow-through.
        sway = [-.52, .69, .0][victory]
        hips = Vector3(-sway*.08, .83 + .05*sin(phase*.5), -.04)
        chest = hips + Vector3(.14*sway, .28, .10)
        skull = chest + Vector3(.08*sway, .24, .12)
        tilt = [-.15, .16, .08][victory]
        yaw = [-.24, .32, .0][victory]
    head = Transform3D(Basis.from_euler(Vector3(tilt, yaw, -.073 * sway)), skull)
    skin.sweep([hips - Vector3.UP * .096, hips - Vector3.UP * .065, hips,
        hips.lerp(chest,.34), hips.lerp(chest,.57), hips.lerp(chest,.89), chest,
        chest.lerp(skull,.31), chest.lerp(skull,.51), skull],
        [0,.105,.139,.078,.088,.144,.169,.129,.072,.054], Vector3.RIGHT, .71, 16)
    _air(hips.lerp(chest,.28), .035)
    _air(hips.lerp(chest,.62) + Vector3(.036,0,.013), .019)
    _air(chest + Vector3(-.055,-.01,.018), .045)
    _crown()
    for s: float in [-1.0, 1.0]:
        _arm(s, chest)
        _leg(s, hips)


func _crown() -> void:
    var bend := -.17 * glide - lerpf(.055,.023,glide) * cos(phase)
    var flick := .035 * sin(phase - 1.0)
    skin.crown(head,bend,flick)
    _air(head * Vector3(flick * .7,.501 + .044 * sin(phase),.034 + bend * .78),.032)
    _air(head * Vector3(flick,.57 + .017 * cos(phase),.032 + bend),.012)
    for s: float in [-1.0,1.0]:
        # A pair of narrow, pointed cheek fins frames the lower face.
        skin.sweep([head * Vector3(.156*s,.104,.079), head * Vector3(.196*s,.059,.11),
            head * Vector3(.213*s,-.022,.117), head * Vector3(.222*s,-.128,.133),
            head * Vector3(.231*s,-.191,.142)], [0,.042,.032,.016,0],head.basis.x,.79,9)
        var trail := lerpf(.115,.046,glide) * sin(phase - 1.2 + s * .55)
        var root := head * Vector3(.14*s,.149,-.065)
        var tip := root + Vector3((.34 + trail * s + .18 * fold)*s, -.83 + .06 * cos(phase + s) + .51 * glide, -.47 - .57 * glide)
        var elbow := root.lerp(tip,.51) + Vector3(.099*s,.093,-.132)
        # The first segment runs along head X. Start its cross-section on
        # head Y so tiny rounding changes cannot flip the entire tendril.
        skin.sweep([root - head.basis.x * .085*s, root, root.lerp(elbow,.48) + Vector3(0,.03,0),
            elbow, elbow.lerp(tip,.49) + Vector3(.018*s,0,0), elbow.lerp(tip,.85) + Vector3(-.017*s,0,.023), tip],
            [0,.115,.114,.095,.066,.028,0],head.basis.y,.78,14)
        _air(elbow,.029)
        _air(elbow.lerp(tip,.22),.013)


func _arm(s: float, chest: Vector3) -> void:
    var wave := sin(phase * 2.0 - .74 + s * .93)
    var shoulder := chest + Vector3(.146*s,.004,0)
    var elbow := shoulder + Vector3((.17 + wave * .04)*s,-.245,-.04)
    var wrist := elbow + Vector3((.16 + wave * .054)*s,-.228,.159 + .074 * cos(phase + s))
    var down := Vector3(.44*s,-.89,.23).normalized()
    var fan := Vector3(s,.30,0).normalized()
    var close_fingers := 0.0
    if glide > 0.0:
        # Drive the opposite arm forward and fold the elbow on the upswing.
        var stroke := -s * cos(phase - .10)
        var upper := -.50 + 1.04 * stroke
        var lower := upper + .91 + .56 * stroke
        # Sweep wide of the rising knee as the fingers pass the hip.
        var pass_hip := 1.0 - stroke*stroke
        elbow = shoulder + Vector3((.108+.115*pass_hip)*s,-.29*cos(upper),.29*sin(upper))
        wrist = elbow + Vector3((.065+.104*pass_hip)*s,-.254*cos(lower),.254*sin(lower))
        down = Vector3((.17+.18*pass_hip)*s,-cos(lower-.16),sin(lower-.16)).normalized()
        close_fingers = .28 * pass_hip
    elif spring:
        elbow = shoulder + Vector3(.173*s,-.239,.024)
        wrist = elbow + Vector3(.164*s,-.212,.027)
        down = Vector3(.74*s,-.66,.08).normalized()
    elif victory >= 0:
        if victory == 0 and s < 0:
            elbow = shoulder + Vector3(-.25,.18,.04)
            wrist = elbow + Vector3(-.12,.28,.05)
            down = Vector3(-.21,.97,.12).normalized()
        elif victory == 1 and s > 0:
            elbow = shoulder + Vector3(.34,.035,.15)
            wrist = elbow + Vector3(.31,.14,.08)
            down = Vector3(.86,.43,.28).normalized()
            fan = Vector3(-.42,.90,.04)
        elif victory == 2:
            elbow = shoulder + Vector3(.32*s,-.08,-.04)
            wrist = elbow + Vector3(.08*s,.14,.26)
            down = Vector3(.24*s,.84,.48).normalized()
            close_fingers = .18
        else:
            elbow = shoulder + Vector3(.27*s,-.12,-.12)
            wrist = elbow + Vector3(.13*s,-.21,.12)
            down = Vector3(.59*s,-.73,.27).normalized()
            close_fingers = .22
    if windup > 0.0:
        elbow = elbow.lerp(shoulder + Vector3(.157*s,-.08,-.26*s),windup)
        wrist = wrist.lerp(shoulder + Vector3(.19*s,.055,-.33*s),windup)
        down = down.lerp(Vector3(.23,.18,.96),windup).normalized()
    if reach > 0.0:
        if s > 0:
            elbow = shoulder.lerp(elbow,1.0-reach) + Vector3(.51,-.059,.215)*reach
            wrist = wrist.lerp(shoulder + Vector3(1.03,.152,.43),reach)
            down = down.lerp(Vector3(.91,.18,.37),reach).normalized()
            fan = fan.lerp(Vector3(0,.92,-.38),reach).normalized()
        else:
            elbow = elbow.lerp(shoulder + Vector3(-.27,-.11,-.23), reach)
            wrist = wrist.lerp(shoulder + Vector3(-.36,-.35,-.11), reach)
            down = down.lerp(Vector3(-.54,-.54,.65),reach).normalized()
    elbow = elbow.lerp(chest + Vector3(s*.32,.14,-.12),fold)
    wrist = wrist.lerp(chest + Vector3(s*.21,.19,.228),fold)
    down = down.lerp(Vector3(-s,.06,.12),fold).normalized()
    wrist = wrist.lerp(chest + Vector3(s*.31,-.42,.27),sinking)
    down = down.lerp(Vector3(0,-1,.05),sinking).normalized()
    var palm := wrist + down * .115
    skin.sweep([chest, chest.lerp(shoulder,.78), shoulder.lerp(elbow,.19), shoulder.lerp(elbow,.48), elbow,
        elbow.lerp(wrist,.54), wrist, palm, palm + down * .088, palm + down * .144],
        [0,.054,.063,.045,.04,.055,.091,.132,.115,0],fan,.67,12)
    var across := (fan - down * down.dot(fan)).normalized()
    var normal := down.cross(across) * s
    for finger: float in [-1.0,0.0,1.0]:
        var spread := across * finger + normal * (.45 if finger == 0 else -.26)
        var length := (.35 if finger != 0 else .282) * (1.0 - close_fingers)
        var root := palm + spread * .067
        var end := palm + down * length + spread * (.182 + .022 * wave - reach * .038 - close_fingers*.235)
        if s > 0 and finger == 0:
            fingertip = end
        var knuckle := root.lerp(end,.48) + spread * .023
        skin.sweep([palm, root + down * .053, knuckle, knuckle.lerp(end,.68), end],
            [0,.064,.043,.024,0],across,.8,9)
    _air(palm,.048)
    _air(wrist.lerp(elbow,.32),.021)
    _air(shoulder.lerp(elbow,.41),.018)


func _leg(s: float, hips: Vector3) -> void:
    var joint := hips + Vector3(.081*s,-.042,0)
    var ankle := Vector3((.269 + reach * .115)*s, .182, -.072 - .096*s)
    var knee := hips.lerp(ankle,.56) + Vector3(.047*s,.012,.123)
    var pitch := Basis.IDENTITY
    if glide > 0.0:
        # +Z is forward. Plant while the foot sweeps back, then tuck the
        # heel on recovery. Both feet leave the ground at full extension.
        var stride := s * cos(phase)
        var lift := smoothstep(-.36,.91,-s*sin(phase))
        ankle = Vector3(.155*s, .182 + lift*(.337-.13*stride), hips.z + .50*stride - .123*lift)
        pitch = Basis(Vector3.RIGHT, lift*(.66-.43*stride))
        # Bend toward the front of the runner without stretching the shin.
        var span := ankle - joint
        var forward := Vector3(0,span.z,-span.y).normalized()
        knee = joint.lerp(ankle,.5) + forward*sqrt(maxf(.003,.36*.36-.25*span.length_squared()))
    elif spring:
        ankle = Vector3(.162*s,.438,-.059)
        knee = joint.lerp(ankle,.5) + Vector3(0,0,.02)
        pitch = Basis(Vector3.RIGHT,.87)
    elif victory >= 0:
        var tuck := (victory == 0 and s > 0) or (victory == 1 and s < 0)
        ankle = hips + (Vector3(.32*s,-.32,-.22) if tuck else Vector3(.30*s,-.61,.045))
        knee = hips + (Vector3(.31*s,-.09,.20) if tuck else Vector3(.18*s,-.33,.15))
        pitch = Basis(Vector3.RIGHT,.87 if tuck else .29)
    var aligned := glide > 0.0 or spring or victory >= 0
    var toes := Vector3(.20*s,-.43,1).normalized() if aligned else Vector3(.52*s,-.43,.88).normalized()
    ankle = ankle.lerp(hips + Vector3(s*.224,-.262,.168),fold)
    knee = knee.lerp(hips + Vector3(s*.242,-.031,.235),fold)
    feet.append(ankle)
    skin.sweep([hips, joint, joint.lerp(knee,.17), joint.lerp(knee,.48), knee, knee.lerp(ankle,.61),
        ankle + Vector3.UP*.052, ankle, ankle + pitch*toes*.124, ankle + pitch*toes*.201],
        [0,.068,.073,.058,.046,.061,.091,.123,.119,0],Vector3.RIGHT,.87,12)
    var side := Vector3(.98*s,0,-.196) if aligned else Vector3(.84*s,0,-.51)
    for toe: float in [-1.0,1.0]:
        var start := ankle + pitch*(toes*.075 + side*toe*.058)
        var tip := ankle + pitch*(toes*.419 + side*toe*.156)
        if not aligned: tip.y = .022 + fold * .34
        skin.sweep([ankle, start, start.lerp(tip,.37), start.lerp(tip,.71), start.lerp(tip,.93),tip],
            [0,.088,.074,.052,.026,0],pitch*side,.80,10)
    skin.sweep([ankle, ankle + pitch*Vector3(0,-.039,-.062),ankle + pitch*Vector3(0,-.107,-.149),
        ankle + pitch*Vector3(0,-.17,-.196)], [0,.091,.057,0], Vector3.RIGHT,.82,10)
    _air(ankle,.055)
    _air(ankle.lerp(knee,.37),.023)
    _air(knee,.015)


func _air(p: Vector3, radius: float) -> void:
    bubbles.append(Vector4(p.x,p.y,p.z,radius))
