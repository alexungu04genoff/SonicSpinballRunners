extends SceneTree
## Exercise the same scene and transport as Chaos Lab.cmd.
const Lab = preload("res://experiments/visual_lab/chaos/lab.gd")
const Scene = preload("res://experiments/visual_lab/chaos/lab.tscn")
const OUT := "res://test-results/chaos/"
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
    var actor := lab.actor
    _check(lab.find_children("*","CollisionObject3D",true,false).is_empty(),"Lab must be collisionless")
    _check(lab.choices.size() == 7,"Motion list is incomplete")
    for i in lab.choices.size():
        _key(KEY_1+i)
        _check(lab.selected == i,"Missing clip shortcut %d" % (i+1))
        var start := actor.focus
        for f in 25:
            lab._scrub(lab.timeline.max_value * f/24.0)
            _check(actor.focus.is_finite(),"Invalid focus for clip %d" % i)
            _check(actor.body.visible or actor.puddle.visible or actor.ball.visible,"Empty pose")
            if actor.body.visible:
                _check(actor.shell.mesh.get_aabb().is_finite(),"Invalid surface")
        _check(start.is_equal_approx(actor.focus),"Loop seam in %d" % i)
    _check_stride(actor)
    _key(KEY_3)
    lab._scrub(.91)
    _check(actor.drops[0].visible,"Strike spray missing")
    _key(KEY_4)
    lab.timeline.value = 2.1
    _check(actor.ball.visible and not actor.body.visible,"Gather must reach ball form")
    lab._process(.5)
    _check(not lab.playing and is_equal_approx(lab.playhead,2.1),"Scrubbing must pause the study")
    _key(KEY_RIGHT)
    _check(is_equal_approx(lab.playhead,2.1+1.0/60),"Single frame advance")
    _key(KEY_5)
    lab.small.button_pressed = true
    lab._small_view()
    _check(is_equal_approx(lab.camera.size*40.0/root.size.y,actor.RADIUS*2.0),"Scale check drifted")
    lab._view(-1)
    var click := InputEventMouseButton.new()
    click.button_index = MOUSE_BUTTON_LEFT
    click.position = lab.camera.unproject_position(actor.ball.position)
    var motion := InputEventMouseMotion.new()
    motion.position = click.position
    root.push_input(motion,true)
    for pressed in [true,false]:
        click.pressed = pressed
        root.push_input(click,true)
    _check(lab.playing and actor.tap_time == 0.0,"Sphere did not react to a tap")
    lab._process(.05)
    _check(is_equal_approx(actor.vortex.get_shader_parameter("tap_age"),.05),"Lost traveling tap wave")
    for finish in Lab.FINISHES.size():
        lab._finish(finish)
        for mat: ShaderMaterial in [actor.water,actor.vortex]:
            _check(mat.get_shader_parameter("finish") == finish,"Finish did not reach both surfaces")
    lab._finish(0)
    _key(KEY_6)
    lab._scrub(.755)
    _check(actor.ball.scale.y < actor.ball.scale.x*.7 and actor.ripple > 0,"Missing impact")
    _check(absf(actor.ball.scale.x*actor.ball.scale.y*actor.ball.scale.z - pow(actor.RADIUS*2.0,3)) < .001,"Impact volume drift")
    _key(KEY_7)
    lab._scrub(2.4)
    _check(actor.puddle.visible and not actor.body.visible and not actor.ball.visible,"Pool hold")
    lab._scrub(4.78)
    _check(actor.body.visible and not actor.puddle.visible,"Failed to reform")
    _key(KEY_1)
    lab._view(3)
    _check(lab.actor.focus.y > 1.4,"Close-up should focus above the eyes")
    lab._scrub(4.5)
    _key(KEY_SPACE)
    _key(KEY_2)
    _check(lab.playing,"Shorter clip incorrectly paused playback")
    if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
        await _capture(lab)
    print("CHAOS_LAB_REVIEW | failures=",failures)
    quit(1 if failures else 0)


func _check_stride(actor: Lab.Actor) -> void:
    var glide := Lab.Actor.Clip.GLIDE
    for step in [0.0, .5]:
        actor.sample(glide, (step + .2) * Lab.Actor.LENGTHS[glide])
        var planted := actor.foot_r if step == 0 else actor.foot_l
        var raised := actor.foot_l if step == 0 else actor.foot_r
        actor.sample(glide, (step + .3) * Lab.Actor.LENGTHS[glide])
        var push := actor.foot_r if step == 0 else actor.foot_l
        var swing := actor.foot_l if step == 0 else actor.foot_r
        _check(planted.y < raised.y and push.y < swing.y, "Alternating foot contact")
        _check(push.z < planted.z and swing.z > raised.z, "Push backward and recover forward along +Z")


func _capture(lab: Lab) -> void:
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
    print("Lab screen ",root.current_screen," at ",DisplayServer.screen_get_position(root.current_screen))
    for shot in [
        ["lab",0,.0,0,0,-1], ["face",0,.15,0,0,3], ["classic",0,.0,1,1,-1],
        ["alpha",0,.0,2,2,-1], ["side",0,.54,0,0,1], ["back",0,.54,0,0,2],
        ["glide",1,.53,0,0,-1], ["strike",2,.39,0,0,-1], ["gather",3,.227,0,0,-1],
        ["ball_ui",4,.0,0,0,-1], ["ball",4,.0,0,0,-1], ["tap",4,.18,0,0,-1], ["small",4,.1,0,0,-1], ["impact",5,.27,0,0,-1], ["spray",5,.33,0,0,-1],
        ["melt",6,.239,0,0,-1], ["pool",6,.5,0,0,-1], ["rise",6,.78,0,0,-1]]:
        lab._select_clip(shot[1])
        lab._scrub(lab.timeline.max_value*shot[2])
        lab._finish(shot[3])
        lab._stage(shot[4])
        lab.get_node("%Overlay").visible = shot[0] in ["lab","ball_ui"]
        lab._view(shot[5])
        if shot[0] == "small":
            lab.small.button_pressed = true
            lab._small_view()
        if shot[0] == "tap":
            lab.actor.tap(Vector3(.92,.13,.36),lab.playhead-.063)
            lab._show_frame()
        await RenderingServer.frame_post_draw
        var frame := root.get_texture().get_image()
        _check(frame.save_png(OUT + shot[0] + ".png") == OK,"Could not save " + shot[0])
