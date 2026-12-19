extends SceneTree
## Exercise the same GLB, playhead and expression controls as the standalone lab.
const Lab = preload("res://experiments/visual_lab/marine/lab.gd")
const Scene = preload("res://experiments/visual_lab/marine/lab.tscn")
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
   moved = moved or not start.is_equal_approx(pose)
   _check(pose.is_finite() and _pose("Tail6").is_finite(),"Invalid transform in "+actor.clip)
   _check(_visible("Helm")==(i==2) and _visible("Spyglass")==(i==1),"Wrong prop in "+actor.clip)
   _check(int(_visible("Smirk"))+int(_visible("Laugh"))+int(_visible("Gasp"))==1,"Mouth transition in "+actor.clip)
   for side in ["R","L"]:
    _check(_visible("Eye_"+side)!=_visible("Wink_"+side),"Invalid eyelid in "+actor.clip)
    var palm := _pose("Hand_"+side)*Vector3(0,-.035,0)
    if i==1 and side=="R":
     var barrel := _pose("Spyglass")*Vector3(-.021,-.0214,.0417)
     max_error = maxf(max_error,palm.distance_to(barrel))
    if i==2:
     var sign_x := -1 if side=="R" else 1
     var grip := _pose("Helm")*Vector3(.1412*sign_x,-.0136*sign_x,-.0062)
     max_error = maxf(max_error,palm.distance_to(grip))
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
 print("MARINE_LAB_REVIEW | bones=",sk.get_bone_count()," | clips=",lab.choices.size(),
     " | grip error=",snapped(max_error,.0001)," | failures=",failures)
 quit(0 if failures==0 else 1)
