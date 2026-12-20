extends "res://experiments/visual_lab/emerl/source/motion.gd"
## Offline action studies. The driver uses one normalized cycle per preview.
const Actor = preload("res://experiments/visual_lab/emerl/actor.gd")
const RunnerMotion = preload("res://experiments/visual_lab/runner_motion.gd")
const SPEED := {
 "Spin Ball":.8, "Boost Run":.8, "Stumble":1.1, "Fall":1.2, "Spring Jump":1.1,
 "Dash Ring":RunnerMotion.DASH_RING_SECONDS, "Defeat":2.2, "Asteroid Start":1.5, "Laser Start":1.5,
 "Drill Start":1.5, "Target Boost":1.6,
}

func sample(clip: String, phase: float) -> void:
 if not SPEED.has(clip):
  super.sample(clip,phase)
  return
 for i in 2:
  shutters[i].position = Vector3(0,.35,1.455)
  shutters[i].scale = Vector3.ONE
 hips.rotation = Vector3.ZERO
 match clip:
  "Boost Run": _dash(phase,1.0,0.0)
  "Target Boost":
   # Rock onto the back leg, then accelerate into three strides.
   var wind := _pulse(phase,.0,.135,.15,.25)
   var power := _pulse(phase,.135,.25,.84,1.0)
   _dash(Actor.target_strides(phase),power,wind)
  "Spin Ball": _curl(phase)
  "Stumble","Defeat": _recover(clip,phase)
  "Dash Ring": _ring_launch(phase*TAU)
  "Fall","Spring Jump": _air(clip,phase)
  _: _start(clip,phase)

# Contact, rear extension, tucked recovery and leading heel from the dash row.
# X is reach along the lane and Y is toe clearance above the standing ankle.
const STEP := [Vector2(1.38,0),Vector2(0,0),Vector2(-1.38,0),Vector2(-2.44,1.66),
    Vector2(-1.26,1.81),Vector2(.20,1.05),Vector2(1.80,1.09),Vector2(2.40,1.72)]
const TILT := [0.0,0.0,0.0,73.0,53.0,14.0,-29.0,-42.0]

func _dash(phase: float, power: float, wind: float) -> void:
 var t := phase*TAU
 var lift := .5-.5*sin(2*t)
 var swing := cos(t+.25*PI)
 hips.position = Vector3(.085*sin(t),lerpf(3.64,3.31+.63*lift,power)-wind*.69,
     lerpf(0.0,-.55,power)-.36*wind)
 hips.rotation_degrees.y = 14*swing*power+wind*20
 chest.rotation_degrees = Vector3(10+power*(23+lift*4)+wind*21,-29*swing*power-42*wind,4*sin(t)*power)
 # Keep the head tracking the lane independently of shoulder counter-rotation.
 head.global_rotation_degrees = Vector3(1+power*(4+lift*2)+11*wind,-3*swing*power,2*sin(t)*power)
 for i in 2:
  var s := float(i*2-1)
  var u := fposmod(phase+i*.5,1.0)*STEP.size()
  var k := floori(u)
  var v := u-k
  var j := (k+1)%STEP.size()
  var path: Vector2 = STEP[k].cubic_interpolate(STEP[j],STEP[k-1],STEP[(j+1)%STEP.size()],v)
  var tilt := lerpf(TILT[k],TILT[j],smoothstep(0,1,v))
  var drop := 1.83*sin(deg_to_rad(maxf(tilt*power,0.0)))
  var floor_height := maxf(drop,path.y*power) + .032*power
  var foot := Vector3(s*.864,ANKLE+floor_height,hips.position.z+lerpf(-s*.77,path.x,power))
  _plant(i,foot,s*(17-13*power),tilt*power)
  var drive := swing*s
  _arm_pose(i,lerpf(-9.0,4+47*drive,power)-s*32*wind,
      25-3*drive*power,-9-4*drive,lerpf(67.0,56+34*drive,power),.95,0,20)

func _curl(phase: float) -> void:
 hips.rotation.x = TAU*phase
 hips.position = Vector3(0,4.31,0)+hips.basis*Vector3(0,-1.86,-1.72)
 chest.rotation_degrees = Vector3(59,0,0)
 head.rotation_degrees = Vector3(-17,0,0)
 for i in 2:
  var s := float(i*2-1)
  thighs[i].rotation_degrees = Vector3(-158,0,s*13)
  knees[i].rotation_degrees = Vector3(103,0,0)
  feet[i].rotation_degrees = Vector3(51,0,0)
  _arm_pose(i,47,62,9,86,.86,-10,0)

func _ring_launch(angle: float) -> void:
 hips.basis = Basis(Vector3.UP,angle)
 hips.position = hips.basis * Vector3(0,4.65,.18)
 chest.rotation_degrees = Vector3(-6,0,0)
 head.rotation_degrees = Vector3(-30,0,0)
 for i in 2:
  var s := i*2-1
  thighs[i].rotation_degrees = Vector3(4,0,4*s)
  knees[i].rotation_degrees = Vector3(4,0,0)
  feet[i].rotation_degrees = Vector3(47,3*s,0)
  _arm_pose(i,0,35,0,3,.055,0,17)
  hands[i].rotation_degrees.z = s*10

func _air(clip: String, phase: float) -> void:
 var pulse := sin(phase*TAU)
 var rise := .5-.5*cos(phase*TAU)
 var spring := clip == "Spring Jump"
 hips.position = Vector3(.13*pulse,4.82+.61*rise,0)
 hips.rotation_degrees.y = 9*pulse
 chest.rotation_degrees = Vector3(-12+13*rise,-12,6*pulse)
 head.rotation_degrees = Vector3(-22+7*rise if spring else 16+5*pulse,9,-3*pulse)
 for i in 2:
  var s := float(i*2-1)
  var tuck := .5+.5*s*pulse
  thighs[i].rotation_degrees = Vector3(-18-49*tuck,8*s,s*10)
  knees[i].rotation_degrees = Vector3(17+75*tuck,0,0)
  feet[i].rotation_degrees = Vector3(21-29*tuck,0,0)
  if spring:
   _arm_pose(i,-27+24*rise,32+86*rise,0,42,.79)
  else:
   _arm_pose(i,8+14*s*pulse,115+17*s*pulse,7,23,.06,4,53)

func _recover(clip: String, phase: float) -> void:
 var wobble := sin(phase*TAU)
 var dip := .5-.5*cos(phase*TAU)
 if clip == "Defeat":
  hips.position = Vector3(0,.512,0)
  chest.rotation_degrees = Vector3(-28+48*dip,0,-9)
  head.rotation_degrees = Vector3(-11+37*dip,7,-9*dip)
  for i in 2:
   thighs[i].rotation_degrees = Vector3(-116,0,(2*i-1)*11)
   knees[i].rotation_degrees = Vector3(32,0,0)
   feet[i].rotation_degrees = Vector3(8,0,0)
   _arm_pose(i,45+18*dip,46-17*dip,-11,48,.18+.59*dip)
 else:
  hips.position = Vector3(.32*wobble,3.44-.49*dip,-.11)
  chest.rotation_degrees = Vector3(9+52*dip,-21*wobble,14*wobble)
  head.rotation_degrees = Vector3(-6-35*dip,-5,9*wobble)
  for i in 2:
   var s := float(i*2-1)
   var catch_step := maxf(0,s*wobble)
   _plant(i,Vector3(1.12*s,ANKLE+1.02*catch_step,.60*s-1.11*catch_step),s*13,23*catch_step)
   _arm_pose(i,-19+72*s*wobble,47+47*dip,0,31,.08)

# Three short startup gestures in the Spin Lab's original preview slots.
func _start(clip: String, phase: float) -> void:
 var load_up := _pulse(phase,.0,.18,.23,.44)
 var snap := _pulse(phase,.2,.39,.61,.96)
 var drill := clip == "Drill Start"
 var reach := clip == "Asteroid Start"
 hips.position = Vector3(0,3.65-.67*load_up+(1.36 if drill else .06)*snap,0)
 if drill: hips.rotation_degrees.y = 360*smoothstep(.22,.80,phase)
 chest.rotation_degrees = Vector3(9+18*load_up-20*snap if reach else 11+21*load_up,
     25*load_up-23*snap,9*load_up)
 head.rotation_degrees = Vector3(-6+4*load_up-29*snap if reach else -8-12*load_up,13*snap,0)
 for i in 2:
  var s := float(i*2-1)
  if drill:
   _plant(i,Vector3(s*(1.16-.37*snap),ANKLE+1.12*snap,-.41*snap),s*13,36*snap)
   _arm_pose(i,12-47*snap,31+57*load_up-23*snap,0,52-45*snap,.97)
  else:
   _plant(i,Vector3(s*1.14,ANKLE,-s*.55),s*23)
   var raise := 117.0 if reach else (93.0 if i == 0 else 31.0)
   _arm_pose(i,-26*load_up+raise*snap,26-12*snap,(-6 if reach else -21),
       53+29*load_up-(21 if reach else 38)*snap,1.0-.91*snap,0,56*snap)
