extends SceneTree
## Exercise the same GLB, playhead and expression controls as the standalone lab.
const Lab = preload("res://experiments/visual_lab/marine/lab.gd")
const Scene = preload("res://experiments/visual_lab/marine/lab.tscn")
const Glove = preload("res://experiments/visual_lab/marine/source/gloves.gd")
var failures := 0
var sk: Skeleton3D

func _initialize() -> void:
 _review.call_deferred()

func _check(condition: bool, message: String) -> void:
 if not condition:
  failures += 1
  push_error(message)

func _key(code: Key) -> void:
 var event := InputEventKey.new()
 event.keycode = code
 event.pressed = true
 root.push_input(event,true)

func _pose(joint: String) -> Transform3D:
 return sk.get_bone_global_pose(sk.find_bone(joint))

func _visible(joint: String) -> bool:
 return sk.get_bone_pose_scale(sk.find_bone(joint)).x>.5

func _review() -> void:
 var lab: Lab = Scene.instantiate()
 root.add_child(lab)
 lab.set_process(false)
 await process_frame
 if not lab.ready_to_play:
  push_error("Could not load Marine's standalone rig")
  quit(1)
  return
 var actor := lab.actor
 sk = actor.skeleton
 for side in ["R","L"]:
  var upper := _pose("UpperArm_"+side).origin
  var elbow := _pose("ForeArm_"+side).origin
  var reach := upper.distance_to(elbow)+elbow.distance_to(_pose("Hand_"+side).origin)
  _check(reach>.22 and reach<.23,"Keep Marine's arm length proportional to the body")
 _check(actor.clip=="Idle" and lab.idle_button.button_pressed,"Open on Marine's neutral stance")
 _check(lab.choices.size()==20,"Missing Captain or Actions clips")
 _check(lab.find_children("*","CollisionObject3D",true,false).is_empty(),"Keep the lab collisionless")
 _check(lab.play_button.get_global_rect().end.y<=root.get_visible_rect().end.y,"Transport is offscreen")
 var max_error := 0.0
 for i in lab.choices.size():
  if i==Lab.SHARED_START: lab.pages.get_child(1).pressed.emit()
  _key(KEY_1+i%10 if i%10<9 else KEY_0)
  _check(i==lab.selected and lab.timeline.max_value>.3,"Missing shortcut %d"%i)
  var start := _pose("Head")
  var moved := false
  for frame in 61:
   lab._scrub(frame/60.0*lab.timeline.max_value)
   var pose := _pose("Head")
   if actor.clip in actor.VICTORIES:
    var collar := _pose("Spine1").origin
    _check(absf(pose.origin.x-collar.x)<.03 and pose.basis.y.dot(Vector3.UP)>.995,
        "Victory pose shifted the head off the collar in "+actor.clip)
   if actor.clip=="Ahoy!":
    _check(absf(pose.origin.x)<.001 and pose.basis.x.is_equal_approx(Vector3.RIGHT),
        "Keep Marine centered and level through the wave")
   if actor.clip in ["Run","Boost Run"]:
    var torso := pose.origin-_pose("Hips").origin
    var lean := rad_to_deg(atan2(torso.z,torso.y))
    _check(lean>0 and lean<(34 if actor.clip=="Boost Run" else 16),"Excessive lean in "+actor.clip)
   moved = moved or not start.is_equal_approx(pose)
   _check(pose.is_finite() and _pose("Tail6").is_finite(),"Invalid transform in "+actor.clip)
   _check(_visible("Helm")==(i==2) and _visible("Spyglass")==(i==1),"Wrong prop in "+actor.clip)
   _check(int(_visible("Smirk"))+int(_visible("Laugh"))+int(_visible("Gasp"))==1,"Mouth transition in "+actor.clip)
   for side in ["R","L"]:
    _check(_visible("Eye_"+side)!=_visible("Wink_"+side),"Invalid eyelid in "+actor.clip)
    var palm := _pose("Hand_"+side)*(Vector3(0,-.0454,0)*Glove.FIT)
    if i==1 and side=="R":
     var barrel := _pose("Spyglass")*Vector3(-.021,-.0214,.0417)
     max_error = maxf(max_error,palm.distance_to(barrel))
    if i==2:
     var sign_x := -1 if side=="R" else 1
     var wheel := _pose("Helm")
     var socket := _pose("Hand_"+side)*(Vector3(-.0334*sign_x,-.0676,0)*Glove.FIT)
     var grip := wheel*Vector3(.179*sign_x,0,0)
     max_error = maxf(max_error,socket.distance_to(grip))
     _check(socket.distance_to(grip)<.001,"Hand slipped off the helm")
     _check(pose.origin.y-wheel.origin.y>.34,"Wheel obscures the muzzle")
    if i in [0,1,2,4]:
     var sole := _pose("Foot_"+side)*Vector3(0,-.1086,0)
     _check(absf(sole.y)<.002,"Foot lost deck contact in "+actor.clip)
  _check(moved,"No motion in "+actor.clip)
  _check(start.origin.distance_to(_pose("Head").origin)<.001,"Loop seam in "+actor.clip)
 _check(max_error<.014,"Loose grip on the wheel or spyglass")
 lab.pages.get_child(0).pressed.emit()
 lab._expression(2)
 _check(_visible("Wink_R") and _visible("Eye_L") and _visible("Laugh"),"Wink override")
 lab._expression(3)
 _check(_visible("Gasp"),"Gasp override")
 lab._expression(0)
 _check(_visible("Smirk"),"Could not restore live expression")
 lab.combos.button_pressed = true
 lab.combos.pressed.emit()
 for i in 3:
  _check(actor.clip==actor.VICTORIES[i],"Incorrect bonus sequence")
  lab._process(lab.timeline.max_value)
 _check(lab.selected==Lab.COMBO_START,"Bonus sequence must loop")
 lab.timeline.value = .25
 _key(KEY_RIGHT)
 _check(not lab.playing and is_equal_approx(lab.playhead,.25+1.0/60),"Frame advance while paused")
 _key(KEY_TAB)
 _check(not lab.get_node("Overlay").visible,"Tab must hide controls")
 lab.idle_button.pressed.emit()
 _check(actor.clip=="Idle" and not lab.combos.button_pressed,"Return to Idle from a combo")
 var duration := lab.timeline.max_value
 for frame in 61:
  actor.sample(duration*frame/60.0)
  var face := _pose("Head")
  var chest := _pose("Spine1").origin
  _check(face.basis.is_equal_approx(Basis.IDENTITY) and absf(face.origin.x-chest.x)<.001
      and absf(face.origin.z-chest.z)<.01,"Keep Marine upright over the collar in Idle")
  for side in ["R","L"]:
   var wrist := _pose("Hand_"+side).origin
   _check(wrist.y<_pose("UpperArm_"+side).origin.y-.025 and wrist.y>chest.y,
       "Keep both gloves near the waist in Idle")
   _check(absf((_pose("Foot_"+side)*Vector3(0,-.1086,0)).y)<.002,"Foot slipped in Idle")
 print("MARINE_LAB_REVIEW | bones=",sk.get_bone_count()," | clips=",actor.CLIPS.size(),
     " | grip error=",snapped(max_error,.0001)," | failures=",failures)
 quit(0 if failures==0 else 1)
