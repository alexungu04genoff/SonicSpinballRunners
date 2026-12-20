extends "res://experiments/visual_lab/emerl/source/model.gd"
## Authoring poses for the baked GLB. The lab only plays the resulting tracks.
const CLIPS := {"Standby":4.8, "Battle Idle":1.2, "Run":.6, "One Two":1.8,
    "High Kick":2.0, "Landing":2.4, "Skill Link":3.6,
    "Victory Tails":1.2, "Victory Knuckles":1.2, "Victory Sonic":1.2}
var tricks := {}


# Two rigid links, with the bend direction projected onto the plane normal
# to the hip-to-ankle line. The boot keeps its own orientation on the floor.
func _plant(i: int, ankle: Vector3, toe: float, pitch := 0.0, lift := 0.0) -> void:
 var forward := FRONT.rotated(Vector3.UP,deg_to_rad(toe))
 _bend(thighs[i],knees[i],THIGH,SHIN,ankle,forward.lerp(Vector3.UP,lift))
 feet[i].global_rotation_degrees = Vector3(pitch,toe,0)

func _bend(base: Node3D, joint: Node3D, a: float, b: float, target: Vector3, pole: Vector3) -> void:
 var axis := target - base.global_position
 var reach := clampf(axis.length(),absf(a-b)+.001,a+b-.001)
 var down := axis.normalized()
 var hinge := pole.cross(down).normalized()
 var distance := (a*a-b*b+reach*reach)/(2*reach)
 var upper := down * distance + down.cross(hinge)*sqrt(maxf(0,a*a-distance*distance))
 var lower := down * reach - upper
 base.global_basis = Basis(hinge,-upper.normalized(),hinge.cross(-upper.normalized()))
 joint.global_basis = Basis(hinge,-lower.normalized(),hinge.cross(-lower.normalized()))

func _arm_pose(i: int, lift: float, spread: float, turn: float, curl: float,
    grip: float, wrist := 0.0, roll := 0.0) -> void:
 var side := i*2 - 1
 arms[i].rotation_degrees = Vector3(-lift,side*turn,side*spread)
 elbows[i].rotation_degrees = Vector3(-curl,0,0)
 hands[i].rotation_degrees = Vector3(wrist,side*roll,0)
 for d in 5:
  for j in fingers[i][d].size():
   var joint: Node3D = fingers[i][d][j]
   if d == 4:
    joint.rotation_degrees = Vector3(lerpf(-34,29,grip)+j*22,0,-side*(26+grip*8))
   else:
    var splay := (1.5-d)*(1.0-grip)*-5.0 if j == 0 else 0.0
    var bend := lerpf(5+j*3+d, [68,87,63][j],grip)
    joint.rotation_degrees = Vector3(splay,0,-side*bend)

func _pulse(t: float, start: float, peak: float, hold: float, end: float) -> float:
 return smoothstep(start,peak,t)*(1.0-smoothstep(hold,end,t))

func sample(clip: String, phase: float) -> void:
 if tricks.has(clip):
  _copy_trick(clip,phase)
  return
 var t := phase*TAU
 var sway := sin(t)
 var bounce := sin(t*2)
 var guard := clip in ["Battle Idle","One Two","High Kick"]
 var first := _pulse(phase,.12,.205,.26,.41) if clip == "One Two" else 0.0
 var second := _pulse(phase,.36,.46,.54,.79) if clip == "One Two" else 0.0
 var wind := _pulse(phase,.02,.115,.12,.20) if clip == "One Two" else 0.0
 var knee := _pulse(phase,.06,.265,.51,.792) if clip == "High Kick" else 0.0
 var kick := _pulse(phase,.255,.36,.475,.636) if clip == "High Kick" else 0.0
 var crouch := _pulse(phase,.0,.22,.52,.9) if clip == "Landing" else 0.0
 var link := _pulse(phase,.04,.32,.72,.95) if clip == "Skill Link" else 0.0
 var scan := _pulse(phase,.32,.43,.647,.78) if clip == "Skill Link" else 0.0
 var look := _pulse(phase,.17,.267,.39,.61) - .55*_pulse(phase,.61,.725,.80,.935)
 hips.position = Vector3(.075*sway,3.897+.039*bounce,0)
 hips.rotation_degrees = Vector3.ZERO
 chest.rotation_degrees = Vector3(3+1.3*bounce,-6+4*sway,-2*sway)
 head.rotation_degrees = Vector3(-3-5*bounce,7+21*look,2+6*look)
 if guard:
  hips.position = Vector3(-.14+.09*sway+.64*knee,3.56+.106*bounce+.19*knee,
      .27*first+.41*second-.12*wind)
  hips.rotation_degrees.y = 12+13*first-29*second-29*knee
  chest.rotation_degrees = Vector3(11+3*bounce+10*second-20*kick,
      7+18*first-33*second-17*wind+30*knee,4+4*sway-9*first+11*second-27*kick)
  head.rotation_degrees = Vector3(-9-2*bounce,-6-30*first+42*second+10*wind-23*knee,-5+13*first-7*second+17*kick)
  if clip == "Battle Idle":
   # A square guard keeps the crest and chest centered over both boots.
   hips.position = Vector3(0,3.69+.043*bounce,0)
   hips.rotation_degrees = Vector3.ZERO
   chest.rotation_degrees = Vector3(5+1.5*bounce,2*sway,0)
   head.rotation_degrees = Vector3(-5-1.5*bounce,-2*sway,0)
 elif clip == "Run":
  hips.position = Vector3(.10*sway,3.686-.17*cos(2*t),-.245)
  hips.rotation_degrees.y = -14*sway
  chest.rotation_degrees = Vector3(26+3*cos(t*2),35*sway,-6*sway)
  head.rotation_degrees = Vector3(-22-2*cos(t*2),-19*sway,6*sway)
 elif clip == "Landing":
  hips.position = Vector3(-.27*crouch,3.897-1.715*crouch,-.45*crouch)
  chest.rotation_degrees = Vector3(3+46*crouch,-6+30*crouch,21*crouch)
  head.rotation_degrees = Vector3(-3-55*crouch+24*_pulse(phase,.025,.22,.26,.44),
      7-23*crouch,-15*crouch)
 elif clip == "Skill Link":
  chest.rotation_degrees = Vector3(3-6*scan,-6-14*link,5*link)
  head.rotation_degrees = Vector3(-3+24*link-21*scan,7-22*link+15*scan,-10*link)
 for i in 2:
  var s := float(i*2-1)
  shutters[i].position = Vector3(0,.35+s*.292*scan,1.455-.168*scan)
  shutters[i].scale.y = 1.0-.66*scan
  var foot := Vector3(s*1.082,ANKLE,s*.115)
  var toe := s*24
  var tilt := 0.0
  if clip == "Battle Idle":
   foot = Vector3(s*1.12,ANKLE,-s*.105)
   toe = s*17
   _arm_pose(i,6+3*bounce+4*s,24,-14,96+5*s+2*sway,.96,-6,26)
  elif guard:
   foot = Vector3(s*1.225-.13,ANKLE,-s*.59)
   toe = -7 if i == 0 else 50
   if i == 0:
    foot += Vector3(-.40*knee,1.29*knee, .51*knee)+Vector3(-1.22,2.87,1.775)*kick
    tilt = 27*knee-97*kick
    toe -= 20*knee
   var hit := first if i == 0 else second
   var other := first if i == 1 else second
   _arm_pose(i,12+4*bounce+92*hit-33*other-22*knee+35*kick, 22+4*sway-19*hit+32*knee-19*kick,
       -14+52*hit+13*knee,106-101*hit+14*other-19*knee,.96,-9+9*hit,32-46*hit)
  elif clip == "Run":
   var u := fposmod(phase+i*.5,1.0)
   var air := clampf((u-.34)/.66,0,1)
   var swing := sin(air*PI)
   var stride := 1.0-2.0*u/.34 if u < .34 else -cos(air*PI)
   tilt = 45*swing*(1.0-stride)*.61-12*maxf(0,stride)*swing
   foot = Vector3(.81*s,ANKLE+1.53*swing*(1-.45*stride)+.12*sin(2*air*PI),1.15*stride-.29)
   tilt = minf(tilt,rad_to_deg((foot.y-ANKLE)/1.82))
   toe = 3*s
   _arm_pose(i,-24-50*cos(t)*s,16,-14,67-36*s*cos(t),.86,0,14)
  elif clip == "Landing":
   foot += Vector3(.735*s,0,.62*s)*crouch
   toe += s*17*crouch
   if i == 0:
    _arm_pose(i,-16,20,8,38,.21-.21*crouch)
    if crouch > 0.0:
     var start := arms[i].global_basis
     var bend := elbows[i].basis
     var wrist := hands[i].global_position.lerp(Vector3(-.44,1.02,2.13),crouch)
     var palm := Basis(Vector3(0,-.756,-.655),Vector3(0,.655,-.756),Vector3.RIGHT).orthonormalized()
     var direction := hands[i].global_basis.slerp(palm,crouch)
     _bend(arms[i],elbows[i],UPPER_ARM,FOREARM,wrist,Vector3(-1,-.28,-.38))
     var approach := smoothstep(0,.82,crouch)
     arms[i].global_basis = start.slerp(arms[i].global_basis,approach)
     elbows[i].basis = bend.slerp(elbows[i].basis,approach)
     hands[i].global_basis = direction
   else:
    _arm_pose(i,-13-58*crouch,20+22*crouch,4,43+14*crouch,.53,0,5)
  elif clip == "Skill Link" and i == 0:
   _arm_pose(i,-15+40*link,18+4*link,4-18*link,36+56*link,.26-.25*link,
       17*link,78*link)
  else:
   _arm_pose(i,-13+3*sway*s,19+3*bounce*s,3-8*look*s,
       39-15*s+6*bounce,.407+.294*s+.08*sin(t+s),3,18-27*s)
  _plant(i,foot,toe,tilt,.75*knee if i == 0 else 0.0)

# Read the first held frame, as in tools/bake_runners_ball_and_tricks.py.
# Copy link directions, never the source lengths or character-specific anatomy.
func read_trick(label: String, character: String, clip: String, yaw: float) -> void:
 var doc := GLTFDocument.new()
 var state := GLTFState.new()
 var err := doc.append_from_file("res://assets/models/%s/motion.glb" % character,state)
 assert(err == OK)
 var rig := doc.generate_scene(state,60.0,false,false)
 hips.get_parent().add_child(rig)
 var player: AnimationPlayer = rig.find_children("*","AnimationPlayer",true,false)[0]
 var sk: Skeleton3D = rig.find_children("*","Skeleton3D",true,false)[0]
 player.play(clip)
 player.seek(0,true)
 var points := {}
 for i in sk.get_bone_count():
  var p := sk.global_transform * sk.get_bone_global_pose(i).origin
  points[String(sk.get_bone_name(i))] = p.rotated(Vector3.UP,deg_to_rad(yaw))
 tricks["Victory "+label] = points
 rig.free()

func _axis(up: Vector3, right: Vector3) -> Basis:
 var facing := right.cross(up).normalized()
 return Basis(up.normalized().cross(facing),up.normalized(),facing)

func _copy_trick(clip: String, phase: float) -> void:
 var p: Dictionary = tricks[clip]
 var tail_pose := clip == "Victory Tails"
 var power_pose := clip == "Victory Knuckles"
 var sonic_pose := clip == "Victory Sonic"
 var rise := sin(phase*PI)
 var spread: Vector3 = p.UpperArm_L-p.UpperArm_R
 var spine: Vector3 = p.Head-p.Hips
 hips.position = Vector3(0,(3.50 if tail_pose else (5.0 if power_pose else 4.65))+.09*rise,0)
 # Sonic curls sideways. Keep the wide helmet on the neck and tilt his
 # torso toward the viewer to leave room for the crest during the turn.
 if sonic_pose:
  spine = Vector3(-.825,.55,-.11)
  hips.position.x = .565
 hips.basis = _axis(spine,p.Thigh_L-p.Thigh_R)
 chest.global_basis = _axis(spine,spread)
 if sonic_pose:
  var face := Vector3(.43,-.02,.90).normalized()
  var across := spine.lerp(Vector3.UP,.23).cross(face).normalized()
  head.global_basis = Basis(across,face.cross(across),face)
 else:
  head.global_rotation_degrees = Vector3(-3+2*rise,7 if tail_pose else 56,-8 if power_pose else 6)
 for i in 2:
  var suffix := "_R" if i == 0 else "_L"
  var hand: Vector3 = p["Hand"+suffix]
  var elbow: Vector3 = p["ForeArm"+suffix]
  var knee: Vector3 = p["Calf"+suffix]
  var foot: Vector3 = p["Foot"+suffix]
  var toe: Vector3 = p["Toe"+suffix]
  var shoulder: Vector3 = p["UpperArm"+suffix]
  var hip: Vector3 = p["Thigh"+suffix]
  shutters[i].position = Vector3(0,.35,1.455)
  shutters[i].scale = Vector3.ONE
  _arm_pose(i,0,0,0,0,.96)
  arms[i].global_basis = _axis(shoulder-elbow,chest.global_basis.x)
  var reach := (elbow-hand).normalized()
  if sonic_pose and i == 1: reach = Vector3(.115,.16,-1)
  elbows[i].global_basis = _axis(reach,arms[i].global_basis.x)
  hands[i].rotation_degrees.y = (1-2*i)*29
  if tail_pose or (not power_pose and i == 1):
   _peace_sign(i,tail_pose)
  elif not power_pose:
   hands[i].global_rotation_degrees = Vector3(15,35,-58)
   for joint: Node3D in fingers[i][0]: joint.rotation = Vector3.ZERO
  thighs[i].global_basis = _axis(hip-knee,hips.global_basis.x)
  knees[i].global_basis = _axis(knee-foot,thighs[i].global_basis.x)
  var forward := (toe-foot).normalized()
  var right := (knee-foot).cross(forward).normalized()
  feet[i].global_basis = Basis(right,forward.cross(right),forward)
  if tail_pose and i == 1: feet[i].global_rotation_degrees = Vector3(28,92,-8)
  if power_pose and i == 1: feet[i].global_rotation_degrees = Vector3(57,81,12)
  if power_pose and i == 0: feet[i].global_rotation_degrees = Vector3(-54,25,48)
  if sonic_pose:
   # The original's folded heels fit inside the gloves. Emerl needs a
   # wider scissor and ankle rolls relative to his own shin hinges.
   var ankle := Vector3(1.41,-.38,-1.17) if i == 0 else Vector3(1.51,3.40,-.64)
   var pole := Vector3(.2,-1,.91) if i == 0 else Vector3(.42,.28,1)
   _bend(thighs[i],knees[i],THIGH,SHIN,hips.position+ankle,pole)
   var aim := Vector3(.90,.55,.09) if i == 0 else Vector3(-.94,-.12,.33)
   var sole := knees[i].global_basis.y.lerp(aim.normalized(),-.25).normalized()
   feet[i].global_basis = _axis(sole,sole.cross(aim))

func _peace_sign(i: int, both: bool) -> void:
 var side := i*2-1
 var palm := Basis(Vector3(0,0,-side),Vector3.DOWN,Vector3(-side,0,0))
 var yaw := side*.26 if both else .18
 var lean := -side*.36 if both else -.33
 hands[i].global_basis = Basis(Vector3.UP,yaw)*Basis(FRONT,lean)*palm
 for d in 2:
  for j in 3:
   var finger: Node3D = fingers[i][d][j]
   finger.rotation_degrees = Vector3(-19+38*d if j == 0 else 0,0,-side*3)
