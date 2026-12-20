extends SceneTree
## Exercise the same GLB, playhead and reference meshes as the standalone lab.
const Lab = preload("res://experiments/visual_lab/emerl/lab.gd")
const Scene = preload("res://experiments/visual_lab/emerl/lab.tscn")
var failures := 0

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

func _review() -> void:
 var lab: Lab = Scene.instantiate()
 root.add_child(lab)
 lab.set_process(false)
 await process_frame
 if not lab.ready_to_play:
  push_error("Could not load the standalone Emerl rig")
  quit(1)
  return
 var actor := lab.actor
 var sk := actor.skeleton
 _check(lab.choices.size() == 21 and lab.copies.size() == 3 and not lab.copies.has(null),
     "A full Battle and Speed library and three references are required")
 _check(lab.find_children("*","CollisionObject3D",true,false).is_empty(),"Lab must be collisionless")
 for i in lab.choices.size():
  if i == Lab.SHARED_START:
   lab.pages.get_child(1).pressed.emit()
   _check(actor.clip == "Boost Run","Speed should open on Boost Run")
   lab.compare.button_pressed = true
   lab.compare.pressed.emit()
  var number := i%10
  _key(KEY_T if i == 20 else (KEY_1+number if number < 9 else KEY_0))
  _check(i == lab.selected and lab.timeline.max_value > .3,"Missing clip or shortcut %d" % i)
  if i >= Lab.SHARED_START:
   var source: String = actor.RUNNERS.get(actor.clip,"sn_boost_loop")
   _check(lab.sonic.visible and lab.player.current_animation == source,"Wrong reference for "+actor.clip)
  if actor.clip == "Boost Run":
   var cadence := Lab.Assets.BOOST_CYCLES_PER_SECOND*Lab.Assets.BOOST_SPEED
   _check(is_equal_approx(lab.timeline.max_value*cadence,1.0),"Unexpected boost cadence")
  var head := sk.find_bone("Head")
  var start := sk.get_bone_global_pose(head)
  var moved := false
  for phase in [.17,.39,.5,.75,1.0]:
   lab._scrub(phase*lab.timeline.max_value)
   var pose := sk.get_bone_global_pose(head)
   moved = moved or not start.is_equal_approx(pose)
   _check(pose.is_finite(),"Invalid head pose in "+actor.clip)
   if actor.clip == "Boost Run":
    _check(pose.basis.z.dot(Vector3.BACK) > .985, "Boost run turned the visor away from the lane")
   if phase == .5:
    _check(actor.wake.visible == (actor.clip == actor.TARGET),"Incorrect boost effect in "+actor.clip)
   if i == 6 and phase == .5:
    var upper := sk.get_bone_pose_position(sk.find_bone("ShutterTop"))
    var lower := sk.get_bone_pose_position(sk.find_bone("ShutterBase"))
    _check(upper.y-lower.y > .05,"Skill Link sensor did not open")
   if i == 9:
    var chest := sk.get_bone_global_pose(sk.find_bone("Spine1"))
    var ankle := sk.get_bone_global_pose(sk.find_bone("Foot_L"))
    var shin := sk.get_bone_global_pose(sk.find_bone("Calf_L"))
    _check(pose.basis.y.dot(chest.basis.y) > .78,"Sonic copy lost neck alignment")
    _check(ankle.basis.y.dot(shin.basis.y) > .8,"Sonic copy twisted the raised boot")
  _check(moved,"Clip froze during baking: "+actor.clip)
  _check(start.origin.distance_to(sk.get_bone_global_pose(head).origin) < .001,"Loop seam in "+actor.clip)
 lab.cycle.button_pressed = true
 lab.cycle.pressed.emit()
 lab._process(.01)
 _check(actor.clip == "Spin Ball" and lab.sonic.visible,"Speed cycle did not wrap")
 lab.pages.get_child(0).pressed.emit()
 _key(KEY_1)
 lab.compare.button_pressed = true
 lab.compare.pressed.emit()
 lab.cycle.button_pressed = true
 lab.cycle.pressed.emit()
 for i in 3:
  lab._process(lab.timeline.max_value*.35)
  _check(lab.reference.visible and lab.reference.mesh == lab.copies[i],"Wrong combo reference")
  _check(lab.reference.basis.orthonormalized().is_equal_approx(actor.basis),"Combo turn is out of sync")
  lab._process(lab.timeline.max_value*.66)
 _check(lab.selected == 7,"Combo cycle must wrap to Tails")
 lab.timeline.value = .25
 lab._process(.5)
 _check(not lab.playing and is_equal_approx(lab.playhead,.25),"Scrubbing must pause the study")
 _key(KEY_RIGHT)
 _check(is_equal_approx(lab.playhead,.25+1.0/60),"Single frame advance")
 _key(KEY_3)
 _check(not lab.reference.visible and not lab.cycle.button_pressed,"Reference leaked into Run")
 _key(KEY_SPACE)
 lab._process(.1)
 _check(lab.playing and is_equal_approx(lab.playhead,.1),"Play after seeking")
 _key(KEY_TAB)
 _check(not lab.get_node("Overlay").visible,"Tab must hide controls")
 print("EMERL_LAB_REVIEW | bones=",sk.get_bone_count()," | clips=",lab.choices.size()," | failures=",failures)
 quit(0 if failures == 0 else 1)
