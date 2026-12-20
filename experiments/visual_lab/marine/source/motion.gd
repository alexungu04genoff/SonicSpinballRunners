extends "res://experiments/visual_lab/marine/source/model.gd"
const RunnerMotion = preload("res://experiments/visual_lab/runner_motion.gd")
const CLIPS := {
 "Captain's Orders":3.8, "Land Ho!":3.4, "Hard to Port":3.2, "Ghost Ship":3.7,
 "Ahoy!":2.4, "Run":.6, "Landing":1.6, "Idle":3.0,
 "Victory Heading":1.2, "Victory Wink":1.2, "Victory Star":1.2,
 "Spin Ball":.8, "Boost Run":.4, "Stumble":1.2, "Fall":1.2, "Spring Jump":1.1,
 "Dash Ring":RunnerMotion.DASH_RING_SECONDS, "Defeat":2.4, "Asteroid Start":1.6, "Laser Start":1.5, "Drill Start":1.6,
}
enum Smile { SMIRK, LAUGH, GASP }

func _expression(smile: int, blink: int, look: float, lift: float) -> void:
 for i in 2:
  var closed := blink & (1<<i)
  eyes[i].scale = Vector3.ONE*(.02 if closed else 1.0)
  pupils[i].scale = eyes[i].scale
  pupils[i].rotation_degrees = Vector3(-lift,look,0)
  lids[i].scale = Vector3.ONE*(1.0 if closed else .02)
 for i in mouths.size():
  mouths[i].scale = Vector3.ONE*(1.0 if i==smile else .02)

func _pulse(p: float, start: float, peak: float, hold: float, end: float) -> float:
 return smoothstep(start,peak,p)*(1.0-smoothstep(hold,end,p))

# Two-link IK keeps a planted sneaker flat and a gripping wrist on its handle.
func _bend(base: Node3D, hinge: Node3D, l1: float, l2: float, end: Vector3, pole: Vector3) -> void:
 var axis := end-base.global_position
 var reach := clampf(axis.length(),absf(l1-l2)+.016,l1+l2-.003)
 var along := axis.normalized()
 var right := pole.cross(along).normalized()
 var x := (reach*reach+l1*l1-l2*l2)/(2*reach)
 var upper := along*x+along.cross(right)*sqrt(maxf(0,l1*l1-x*x))
 var lower := along*reach-upper
 base.global_basis = Basis(right,-upper.normalized(),right.cross(-upper.normalized()))
 hinge.global_basis = Basis(right,-lower.normalized(),right.cross(-lower.normalized()))

func _foot(i: int, x: float, z: float, height := 0.0, pitch := 0.0, yaw := 22.0) -> void:
 var toe := (2*i-1)*deg_to_rad(yaw)
 _bend(thighs[i],knees[i],THIGH,SHIN,Vector3(x,ANKLE+height,z),FRONT.rotated(UP,toe))
 shoes[i].global_basis = Basis(UP,toe)*Basis(RIGHT,deg_to_rad(pitch))

func _arm(i: int, lift: float, spread: float, turn: float, curl: float, grip: float,
    roll := 0.0, wrist := 0.0) -> void:
 var s := i*2-1
 arms[i].rotation_degrees = Vector3(-lift,s*turn,s*spread)
 elbows[i].rotation_degrees = Vector3(-curl,0,0)
 hands[i].rotation_degrees = Vector3(-wrist,s*roll,0)
 gloves.pose(i,grip)

func _reach(i: int, target: Vector3, pole: Vector3, direction: Vector3, palm: Vector3, grip: float) -> void:
 var y := -direction.normalized()
 var z := ((1-2*i)*palm).cross(y).normalized()
 _bend(arms[i],elbows[i],SLEEVE,WRIST,target+y*.454*gloves.FIT,pole)
 hands[i].global_basis = Basis(y.cross(z),y,z)
 gloves.pose(i,grip)

func _hip_hand(i: int) -> void:
 var s := i*2-1
 _reach(i,hips.to_global(Vector3(s*1.092,.476,.547)),Vector3(s,-.695,-.804),
     Vector3(-s*.196,-.595,.525),Vector3(-s,0,0),.9)

func _follow(t: float, energy: float) -> void:
 for i in 2:
  var s := i*2-1
  ties[i].rotation_degrees = Vector3(13+energy*40+5*sin(t*2-.55),s*(28+energy*6),
      s*(3+4*energy+4*sin(2*t-.7)+s*2*sin(t)))
  tips[i].rotation_degrees = Vector3(-9-16*energy+6*cos(2*t-.3),s*5*cos(t-.69),s*8*sin(t*2-1.6))
 for j in tail.size():
  var wave := sin(t-j*.47)
  var bob := cos(2*t-j*.57)
  if j==0:
   tail[j].rotation_degrees = Vector3(-19+6*bob+energy*16,-53+11*wave+energy*39,0)
  else:
   tail[j].rotation_degrees = Vector3(13+4*bob-11*energy,3.8*wave,0)

func sample(clip: String, phase: float) -> void:
 var t := phase*TAU
 var sway := sin(t)
 var bounce := sin(2*t)
 var blink := 3 if phase>.704 and phase<.74 and CLIPS[clip]>1.8 else 0
 for prop: Node3D in [wheel,scope]:
  prop.transform = Transform3D(Basis.from_scale(Vector3.ONE*.001),Vector3.ZERO)
 var wave := clip=="Ahoy!"
 hips.position = Vector3(0 if wave or clip=="Idle" else .097*sway,3.196+.046*bounce,0)
 hips.rotation_degrees = Vector3.ZERO
 chest.rotation_degrees = Vector3.ZERO
 head.rotation_degrees = Vector3.ZERO
 for i in 2:
  var s := i*2-1
  _foot(i,s*.967,s*.106-.125,0,0,18)
  _arm(i,-14+5*sway*s,26,-9,29,.12)
 _expression(Smile.LAUGH,blink,0,0)
 _follow(t,0)
 match clip:
  "Idle":
   # Keep both hands at the waist, one slightly forward like Cream's idle.
   tail[0].rotation_degrees.y = -40+8*sway
   _reach(0,hips.position+Vector3(-1.65,.71+.048*sway,1.37),Vector3(-.72,-.8,-1),
       Vector3(-.55,.38,.76),Vector3(.53,-.51,.64),1.035)
   _reach(1,hips.position+Vector3(1.86,.68-.048*sway,.55),Vector3(.34,-1,-.81),
       Vector3(.90,-.14,.28),Vector3(-.05,-.8,.4),1.063)
   _expression(Smile.SMIRK,blink,0,0)
  "Captain's Orders","Ahoy!":
   var call := _pulse(phase,.1,.255,.615,.79)
   var lean := sin(4*t)*call
   # Turn toward the pointing hand only during the captain's order.
   if not wave:
    chest.rotation_degrees.y = -12+4*sway+15*call
    head.rotation_degrees.y = 12-4*sway-21*call
   _hip_hand(1)
   if wave:
    var greeting := Vector3(-2.333-.435*call,3.683+1.996*call,1.121)
    var direction := Vector3(-.8+.65*call+.524*lean,-.69+1.69*call,.218)
    _reach(0,greeting,Vector3(-.3,-1,-.38),direction,FRONT,.026)
    _expression(Smile.LAUGH,1 if phase>.29 and phase<.56 else blink,0,0)
   else:
    # A sweeping order followed by a very satisfied hand on hip.
    _arm(0,-14+96*call,32-13*call,3+30*call,38-30*call,.17+.79*call,62-38*call)
    gloves.pose(0,.17+.79*call,1)
    _expression(Smile.LAUGH if call>.29 else Smile.SMIRK,blink,-5*call,1)
  "Land Ho!": _lookout(t)
  "Hard to Port": _steer(t,blink)
  "Ghost Ship": _scare(phase)
  "Run","Boost Run": _run(t,clip=="Boost Run")
  "Landing","Stumble","Defeat": _ground(clip,t)
  "Victory Heading","Victory Wink","Victory Star": _combo(clip,t)
  "Spin Ball": _roll(t)
  "Dash Ring": _ring_launch(t)
  _: _air(clip,phase)

func _ring_launch(angle: float) -> void:
 hips.basis = Basis(UP,angle)
 hips.position = hips.basis * Vector3(0,4.23,.16)
 chest.rotation_degrees = Vector3(-5,0,0)
 head.rotation_degrees = Vector3(-30,0,0)
 _expression(Smile.SMIRK,0,0,4)
 _follow(0,.35)
 tail[0].rotation_degrees = Vector3(-24,-12,0)
 for i in 2:
  var s := i*2-1
  thighs[i].rotation_degrees = Vector3(4,0,9*s)
  knees[i].rotation_degrees = Vector3(5,0,0)
  shoes[i].rotation_degrees = Vector3(46,4*s,0)
  _arm(i,0,32,0,3,.035,22)
  hands[i].rotation_degrees.z = s*8

func _lookout(t: float) -> void:
 var scan := sin(t)
 hips.position.y = 3.005+.085*cos(t*2)
 # Lean back with the scope so the eyepiece stays on the pupil within arm's reach.
 chest.rotation_degrees = Vector3(-11,12*scan,3)
 head.rotation_degrees = Vector3(8+3*cos(2*t),12*scan,-3)
 _expression(Smile.LAUGH if scan>.36 else Smile.SMIRK,2,0,0)
 scope.global_transform = head.global_transform*Transform3D(Basis(UP,-.085),Vector3(-.498,-.417,1.716))
 scope.scale = Vector3.ONE*gloves.FIT
 for i in 2: _foot(i,(2*i-1)*1.018,(2*i-1)*.178)
 var grasp := scope.to_global(Vector3(-.209,-.214,.417))
 _reach(0,grasp,Vector3(-1,-.68,.22),scope.global_basis.y+.68*FRONT,RIGHT,.481)
 _hip_hand(1)

func _steer(t: float, blink: int) -> void:
 var turn := sin(t)
 hips.position = Vector3(-.186*turn,2.904-.102*cos(t*2),0)
 chest.rotation_degrees = Vector3(4,2,turn*10)
 head.rotation_degrees = Vector3(-6,turn*17,-turn*14)
 _expression(Smile.LAUGH if turn>-.54 else Smile.GASP,blink,turn*5,1.3)
 wheel.global_transform = Transform3D(Basis(FRONT,.51*turn),Vector3(0,hips.position.y+.035,1.446))
 wheel.scale = Vector3.ONE*gloves.FIT
 for i in 2:
  var s := i*2-1
  _foot(i,1.36*s,.42*s)
  # Fit the handle through the channel between the thumb and curled fingers.
  # Resolve the wrist from that contact frame at every point of the turn.
  var axis := Vector3(-.13,.34*s,-s).normalized()
  var up := Vector3.DOWN.cross(axis).normalized()
  var frame := wheel.global_basis.orthonormalized()*Basis(RIGHT,.39)*Basis(axis,up,axis.cross(up)).transposed()
  var socket := Vector3(-.334*s,-.676,0)*gloves.FIT
  var wrist := wheel.to_global(Vector3(1.79*s,0,0))-frame*socket
  _bend(arms[i],elbows[i],SLEEVE,WRIST,wrist,Vector3(s,-1,-.6))
  hands[i].global_basis = frame
  gloves.pose(i,1,0,gloves.HELM_GRIP[i])

func _scare(p: float) -> void:
 var peer := _pulse(p,.045,.147,.206,.283)
 var shock := _pulse(p,.211,.258,.401,.52)
 var flight := _pulse(p,.215,.324,.334,.454)
 var cover := _pulse(p,.444,.511,.591,.702)
 var smug := _pulse(p,.655,.78,.9,.994)
 var wobble := sin(p*TAU*15)*cover
 hips.position = Vector3(.31*shock,3.165-.467*peer+1.695*flight-.725*cover,-.427*shock)
 chest.rotation_degrees = Vector3(19*peer-18*shock+18*cover-9*smug,-18+25*peer,6+9*shock+5*wobble)
 head.rotation_degrees = Vector3(-9*peer+7*shock+15*cover-8*smug,20+32*peer-24*shock,3+9*wobble)
 _expression(Smile.GASP if shock+peer>.47 else Smile.SMIRK,3 if cover>.6 or smug>.79 else 0,5*peer,1)
 for i in 2:
  var s := i*2-1
  _foot(i,s*(.971+.395*flight),s*.21+flight*(s*.76-.26),flight*(2.29+.458*s),flight*(24+26*s))
  _arm(i,5+25*cover,32+85*shock+38*cover,-15+13*shock,49+62*cover-22*shock,.42-.42*shock+.54*cover,51*shock)
  ties[i].rotation_degrees.z += s*(34*shock-16*cover)
 tail[0].rotation_degrees.x += 47*shock
 if smug>.01:
  # Having recovered her dignity, she brings one fist to her chest.
  _arm(0,5+31*smug,32-17*smug,-15-29*smug,49+57*smug,.42+.55*smug)

# Ankle travel, lift and shoe pitch from heel strike through recovery.
const STRIDE: Array[Vector3] = [
 Vector3(1.22,.196,-13), Vector3(.045,.002,0), Vector3(-1.28,.512,18),
 Vector3(-1.94,1.761,51), Vector3(-1.689,2.27,66), Vector3(-.69,1.966,47),
 Vector3(.93,1.306,6), Vector3(1.932,.937,-26)]

func _run(t: float, boost: bool) -> void:
 var speed := float(boost)
 var lean := 14+speed*18+1.6*sin(t*2)
 hips.position = Vector3(.056*sin(t),3.045-.216*sin(t*2),-.154-.251*speed)
 hips.rotation_degrees.y = -7*cos(t+.28)
 chest.rotation_degrees = Vector3(lean,18*cos(t+.28),-3*sin(t))
 head.rotation_degrees = Vector3(3+9*speed-lean,-10*cos(t+.28),2*sin(t))
 _follow(t,.64+.36*speed)
 # Lift the root clear of the recovering heel. The tip follows a beat later.
 tail[0].rotation_degrees = Vector3(56+3*sin(t*2),35*cos(t+.43),0)
 for j in range(1,tail.size()):
  tail[j].rotation_degrees = Vector3([-19,-29,-10,0,0][j-1]+3*sin(t*2-j*.62),-5*cos(t-j*.31),0)
 for i in 2:
  var s := i*2-1
  var u := fposmod(t/TAU+i*.5,1.0)*STRIDE.size()
  var k := floori(u)
  var step := STRIDE[k].cubic_interpolate(STRIDE[(k+1)%8],STRIDE[(k+7)%8],STRIDE[(k+2)%8],u-k)
  # Roll over the heel, sole and toe without dipping below the ground plane.
  var angle := deg_to_rad(step.z)
  var lift := ANKLE*(cos(angle)-1)+absf(sin(angle))*(1.814 if angle>0 else .85)+.012+.026*speed
  var stride := .877+.18*smoothstep(1.3,2.27,step.y)
  _foot(i,stride*s,step.x*(1+.09*speed)+hips.position.z,maxf(lift,step.y),step.z,3)
  if boost:
   # Keep the trailing hands close to the body with a relaxed elbow bend.
   _arm(i,-55+6*s*cos(t),29,-6,32,.64,50,-6)
  else:
   var swing := s*cos(t+.46)
   # The opposite fist leads the high knee. Keep the glove above the shoe
   # as it passes the hip, then let the elbow trail through the backswing.
   var pass_hip := 1-swing*swing
   var fist := Vector3(s*(1.97-.31*swing+.22*pass_hip),.56+.61*swing+.42*pass_hip,.757+1.709*swing)
   _reach(i,hips.position+fist,Vector3(.51*s,-1,-1.2),
       Vector3(-.12*s,-.2+.65*swing,1),Vector3(-s,-.29,0),1.13)
 _expression(Smile.SMIRK if boost else Smile.LAUGH,0,0,0)

func _ground(clip: String, t: float) -> void:
 var down := .5-.5*cos(t)
 var sway := sin(t)
 var trip := clip=="Stumble"
 var sad := clip=="Defeat"
 hips.position = Vector3(.214*sway,3.186-down*(.598 if trip else 1.09),-.399*down)
 chest.rotation_degrees = Vector3(2+down*(46 if trip else 24),-14+22*sway,12*sway)
 head.rotation_degrees = Vector3(-3+down*(15 if sad else -22),12-25*sway,4*sway)
 for i in 2:
  var s := i*2-1
  var catch_step := maxf(s*sway,0) if trip else 0.0
  _foot(i,s*(1+.29*down),s*.44-.73*catch_step,1.229*catch_step,29*catch_step)
  if sad: _arm(i,-6+41*down,24,-28,47+72*down,.93)
  else: _arm(i,-19+48*s*sway,34+46*down,5,39-18*down,.07,21)
 _expression(Smile.GASP if sad or trip else Smile.SMIRK,3 if down>.6 and not trip else 0,0,0)

func _combo(clip: String,t: float) -> void:
 var bob := .5-.5*cos(t)
 # A combo plays in a fraction of a second. Let the tail settle once
 # behind the pose instead of compressing two idle sways into each hit.
 for j in tail.size():
  var settle := bob * (1.0 - j * .08)
  tail[j].rotation_degrees = Vector3(-16+3*settle,-49-4*settle,0) if j==0 else Vector3(12+settle,-1.2*settle,0)
 var wink := clip=="Victory Wink"
 var star := clip=="Victory Star"
 hips.position = Vector3(0,4.228+.281*bob,0)
 hips.rotation_degrees.y = 13 if wink else -12
 chest.rotation_degrees = Vector3(-4,-9 if wink else 8,-5 if wink else 4)
 # Keep the smile facing the camera as the shoulders rise for each gesture.
 head.global_rotation_degrees = Vector3(-2,4 if wink else -3,-4 if wink else 2)
 _expression(Smile.LAUGH,3 if star else (2 if wink else 0),0,0)
 for i in 2:
  var s := i*2-1
  var bent := (i==1 and not wink) or (i==0 and wink)
  thighs[i].rotation_degrees = Vector3(18 if bent else -34,s*14,s*(47 if star else 21))
  knees[i].rotation_degrees = Vector3(94 if bent else 13,0,0)
  shoes[i].rotation_degrees = Vector3(8 if bent else -14,0,0)
  if star:
   _arm(i,15,129-5*bob,-8,17,.01,84)
  elif wink:
   if i==0: _hip_hand(i)
   else:
    _reach(i,hips.position+Vector3(2.68,2.38,.94),Vector3(1,-1,.18),Vector3(.48,1,0),FRONT,.94)
    gloves.pose(i,.94,2)
  elif i==0:
   _arm(i,108,12,43,9,.98,21)
   gloves.pose(i,.98,1)
  else:
   _hip_hand(i)

func _roll(t: float) -> void:
 hips.rotation.x = t
 hips.position = Vector3(0,4.73,0)+hips.basis*Vector3(0,-1.79,-1.424)
 chest.rotation_degrees = Vector3(52,0,0)
 head.rotation_degrees = Vector3(-11,0,0)
 for i in 2:
  var s := 2*i-1
  thighs[i].rotation_degrees = Vector3(-151,0,s*36)
  knees[i].rotation_degrees = Vector3(100,0,0)
  # Keep both soles side by side as the knees fold outward.
  shoes[i].global_basis = hips.global_basis*Basis(UP,s*.091)*Basis(RIGHT,.376)
  _arm(i,48,65,3,83,1.04)
  ties[i].rotation_degrees = Vector3(72,s*22,s*11)
  tips[i].rotation_degrees.y += 27*s
 for j in tail.size():
  tail[j].rotation_degrees = Vector3(35 if j==0 else 27,0,0)
 _expression(Smile.SMIRK,3,0,0)

func _air(clip: String, p: float) -> void:
 var t := p*TAU
 var sway := sin(t)
 var rise := .5-.5*cos(t)
 var drill := clip=="Drill Start"
 var fall := clip=="Fall"
 var launch := clip.ends_with("Start")
 var snap := _pulse(p,.143,.356,.601,.941)
 var charge := _pulse(p,.0,.137,.179,.324)
 hips.position = Vector3(.154*sway,4.976+.372*rise,0)
 if launch:
  hips.position.y = 3.12-.72*charge+(1.861 if drill else .071)*snap
 hips.rotation_degrees.y = 360*smoothstep(.138,.884,p) if drill else 8*sway
 chest.rotation_degrees = Vector3(21*charge-13*rise,-11*sway,-8*sway)
 head.rotation_degrees = Vector3(15 if fall else -7-9*rise,14*sway,6*sway)
 _expression(Smile.GASP if fall else Smile.LAUGH,0,0,2)
 for i in 2:
  var s := i*2-1
  var tuck := .5+.5*s*sway
  if launch:
   _foot(i,s*(1.078-.32*snap),s*.329,2.02*snap if drill else 0.0,31*snap if drill else 0.0)
  else:
   thighs[i].rotation_degrees = Vector3(-33+45*tuck,13*s,s*15)
   knees[i].rotation_degrees = Vector3(18+62*tuck,0,0)
   shoes[i].rotation_degrees = Vector3(-12+38*tuck,0,0)
  if drill:
   _arm(i,-15+43*snap,25+54*charge,3,51+72*snap,.97)
  elif launch:
   var reach := 122.0 if clip=="Asteroid Start" else (87.0 if i==0 else -35.0)
   _arm(i,-25*charge+reach*snap,29-16*snap,-4,45+25*charge-37*snap,1.0-.969*snap,59*snap)
  elif fall:
   _arm(i,17,109+16*s*sway,0,11,.036,45)
  else:
   _arm(i,58 if i==0 else -31,35+93*rise if i==0 else 42,-10,57,.976)
