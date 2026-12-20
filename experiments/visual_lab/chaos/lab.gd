extends Node
## The Sage studio and Emerl transport conventions with a single water playhead.
const Actor = preload("res://experiments/visual_lab/chaos/actor.gd")
const RATES := [1.0,1.5,2.0,.25,.5]
const FINISHES := ["Refract","Dreamcast","Alpha"]
const STAGES := ["Lagoon","Daylight","Checks"]

@onready var camera: Camera3D = $Studio/Camera
@onready var timeline: HSlider = %Timeline
@onready var floor_node: MeshInstance3D = $Studio/Floor
var actor := Actor.new()
var floor_mat := ShaderMaterial.new()
var choices: Array[Button] = []
var play_button: Button
var speed: Button
var turn: Button
var small: Button
var tap_start := Vector2.ZERO
var playhead := 0.0
var rate := 0
var playing := true
var selected := Actor.Clip.IDLE
var zoom := 1.0
var yaw := 0.0
var pitch := 0.0
var pan := Vector2.ZERO
var portrait := false
var finish := 0
var density := .68
var waves := 1.0


func _ready() -> void:
    get_window().title = "Chaos 0 Visual Lab"
    get_viewport().scaling_3d_scale = 1.0
    get_viewport().msaa_3d = Viewport.MSAA_4X
    $Studio.add_child(actor)
    # Only the lab has a fixed waterline. The live runner can be inverted
    # or below world Y=0 when travelling around a Loop.
    for surface in [actor.water, actor.vortex, actor.eyes[0].material_override,
            actor.brain[0].material_override, actor.bubbles[0].material_override]:
        surface.set_shader_parameter("studio_floor", true)
    var environment: Environment = $Studio/Environment.environment
    environment.background_mode = Environment.BG_CANVAS
    environment.background_canvas_max_layer = -1
    environment.fog_enabled = false
    floor_mat.shader = preload("res://experiments/visual_lab/chaos/floor.gdshader")
    floor_mat.render_priority = -4
    floor_node.material_override = floor_mat
    _controls()
    _select_clip(0)
    _view(-1)
    var screen := get_window().current_screen
    print("CHAOS_LAB_READY | clips=",choices.size()," | screen=",screen,
        " | origin=",DisplayServer.screen_get_position(screen))


func _button(host: Container, title: String, action: Callable, group: ButtonGroup = null) -> Button:
    var button := Button.new()
    button.text = title
    button.toggle_mode = group != null
    button.button_group = group
    button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    button.focus_mode = Control.FOCUS_NONE
    button.custom_minimum_size.y = 37
    button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    button.pressed.connect(action)
    host.add_child(button)
    return button


func _heading(title: String) -> void:
    var label := Label.new()
    label.text = title
    label.custom_minimum_size.y = 35
    label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
    label.add_theme_font_size_override("font_size",14)
    label.add_theme_color_override("font_color",Color("89c6e4"))
    %Clips.add_child(label)


func _options(labels: Array, action: Callable) -> void:
    var row := HBoxContainer.new()
    %Clips.add_child(row)
    var group := ButtonGroup.new()
    for i in labels.size():
        var button := _button(row,labels[i],action.bind(i),group)
        button.add_theme_font_size_override("font_size",15)
        button.button_pressed = i == 0


func _slider(title: String, initial: float, limit: float, action: Callable) -> void:
    var row := HBoxContainer.new()
    %Clips.add_child(row)
    var label := Label.new()
    label.custom_minimum_size = Vector2(70,36)
    label.add_theme_font_size_override("font_size",15)
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.text = title
    row.add_child(label)
    var slider := HSlider.new()
    slider.max_value = limit
    slider.step = .01
    slider.value = initial
    slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    slider.focus_mode = Control.FOCUS_NONE
    row.add_child(slider)
    var readout := Label.new()
    readout.add_theme_font_size_override("font_size",14)
    readout.custom_minimum_size.x = 45
    readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    row.add_child(readout)
    slider.value_changed.connect(func(value: float):
        readout.text = "%d%%" % roundi(value*100)
        action.call(value)
        actor.configure(finish,density,waves))
    slider.value_changed.emit(initial)


func _controls() -> void:
    _heading("MOTION")
    var group := ButtonGroup.new()
    for i in Actor.CLIPS.size():
        var button := _button(%Clips,"  %d      %s" % [i+1,Actor.CLIPS[i]],_select_clip.bind(i),group)
        button.alignment = HORIZONTAL_ALIGNMENT_LEFT
        choices.append(button)
    _heading("WATER")
    _options(FINISHES,_finish)
    _slider("Density",density,1.0,func(value: float): density = value)
    _slider("Ripples",waves,2.0,func(value: float): waves = value)
    _heading("BACKDROP")
    _options(STAGES,_stage)
    play_button = _button(%Transport,"Pause",_toggle_playback)
    _button(%Transport,"Restart",_restart)
    speed = _button(%Transport,"1×",_rate)
    for i in 4:
        _button(%Cameras,["Front","Side","Back","Close-up"][i],_view.bind(i))
    small = _button(%Orbit,"40 px pass",_small_view)
    small.toggle_mode = true
    turn = _button(%Orbit,"Turntable",_aim_camera)
    turn.toggle_mode = true
    _button(%Orbit,"Reset view",_view.bind(-1))
    %StageInput.gui_input.connect(_stage_input)
    %StageInput.resized.connect(_aim_camera)
    timeline.value_changed.connect(_scrub)
    timeline.focus_mode = Control.FOCUS_NONE


func _stage(index: int) -> void:
    %Wash.material.set_shader_parameter("stage",index)
    floor_mat.set_shader_parameter("stage",index)


func _finish(index: int) -> void:
    finish = index
    actor.configure(finish,density,waves)


func _select_clip(index: int) -> void:
    selected = index
    choices[index].button_pressed = true
    timeline.set_value_no_signal(0)
    timeline.max_value = Actor.LENGTHS[index]
    small.visible = index in [Actor.Clip.SPHERE,Actor.Clip.BOUNCE]
    if not small.visible:
        small.button_pressed = false
    %Hint.text = ("Click the sphere to ripple     •     " if index == Actor.Clip.SPHERE else "") + "Drag to orbit     •     Right drag to pan     •     Wheel to zoom     •     Tab to hide controls"
    _restart()


func _toggle_playback() -> void:
    playing = not playing
    play_button.text = "Pause" if playing else "Play"


func _restart() -> void:
    playhead = 0.0
    actor.tap_time = -10.0
    _show_frame()


func _rate() -> void:
    rate = (rate+1)%RATES.size()
    speed.text = str(RATES[rate]).trim_suffix(".0")+"×"


func _scrub(seconds: float) -> void:
    if playing:
        _toggle_playback()
    playhead = seconds
    _show_frame()


func _process(delta: float) -> void:
    if turn.button_pressed:
        yaw += delta*.48
    if playing:
        playhead += delta * RATES[rate]
        if playhead >= timeline.max_value:
            actor.tap_time -= timeline.max_value
            playhead = fposmod(playhead,timeline.max_value)
        _show_frame()
    elif turn.button_pressed:
        _aim_camera()


func _show_frame() -> void:
    actor.sample(selected,playhead)
    timeline.set_value_no_signal(playhead)
    %Time.text = "%.2f  /  %.2f s" % [playhead,timeline.max_value]
    %Wash.material.set_shader_parameter("phase",TAU*playhead/timeline.max_value)
    floor_mat.set_shader_parameter("foot_l",actor.foot_l)
    floor_mat.set_shader_parameter("foot_r",actor.foot_r)
    floor_mat.set_shader_parameter("sphere",actor.ball.visible)
    floor_mat.set_shader_parameter("ripple",actor.ripple)
    floor_mat.set_shader_parameter("height",maxf(0,actor.height))
    floor_mat.set_shader_parameter("pool",actor.submersion)
    _aim_camera()


func _view(index: int) -> void:
    small.button_pressed = false
    turn.button_pressed = false
    portrait = index == 3
    zoom = 1.0
    pan = Vector2.ZERO
    yaw = deg_to_rad([0,90,180,17][index]) if index >= 0 else .34
    pitch = -.167 if index < 0 else -.046
    _aim_camera()


func _small_view() -> void:
    portrait = false
    pan = Vector2.ZERO
    zoom = 1.0
    _aim_camera()


func _aim_camera() -> void:
    var tilt := pitch
    if selected == Actor.Clip.MELT and not portrait:
        tilt = maxf(-1.48,tilt-.45*actor.submersion)
    var axes := Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,tilt)
    var viewport_size := get_viewport().get_visible_rect().size
    var gutter: float = %Sidebar.size.x if %Overlay.visible else 0.0
    var aspect := maxf(.2,(viewport_size.x-gutter)/viewport_size.y)
    var span := maxf(2.62,2.23/aspect)
    var center := Vector3.UP*1.012
    if selected == Actor.Clip.SPHERE:
        span = maxf(1.63,1.64/aspect)
        center.y = .731
    elif selected == Actor.Clip.STRIKE:
        span = maxf(2.8,3.55/aspect)
        center += Vector3.RIGHT*.47
    elif selected == Actor.Clip.MELT:
        center.y -= .78*actor.submersion
    if portrait:
        center = actor.focus
        span = 1.19 if actor.ball.visible else 1.05
    %Hint.visible = not portrait and zoom < 1.17
    # A small moving target checks readability independently of gameplay framing.
    if small.button_pressed:
        span = actor.RADIUS * 2.0 * get_window().size.y / 40.0
        center += axes.x * span * aspect * .36 * cos(TAU*playhead/timeline.max_value)
    floor_node.visible = tilt <= 0.0
    camera.size = span / zoom
    center += axes.x*pan.x + axes.y*pan.y - axes.x * camera.size*gutter*.5/viewport_size.y
    camera.global_transform = Transform3D(axes,center+axes.z*4.0)
    %Wash.material.set_shader_parameter("focus",Vector2(.5+gutter*.5/viewport_size.x,.48))


func _stage_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        if event.pressed:
            tap_start = event.position
        elif selected == Actor.Clip.SPHERE and tap_start.distance_to(event.position) < 5.0:
            var origin := camera.project_ray_origin(event.position)
            var direction := camera.project_ray_normal(event.position)
            var hit := Geometry3D.segment_intersects_sphere(origin,origin+direction*10,actor.ball.position,actor.RADIUS)
            if not hit.is_empty():
                actor.tap(hit[1],playhead)
                if not playing:
                    _toggle_playback()
        return
    if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
        turn.button_pressed = false
        yaw -= event.relative.x*.007
        pitch = clampf(pitch+event.relative.y*.005,-1.45,1.45)
    elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
        pan += event.relative*Vector2(-1,1)*camera.size/get_viewport().get_visible_rect().size.y
    elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
        small.button_pressed = false
        zoom = clampf(zoom* (1.13 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0/1.13),.35,4.0)
    else:
        return
    _aim_camera()
    %StageInput.accept_event()


func _input(event: InputEvent) -> void:
    if not event is InputEventKey or not event.pressed or event.echo:
        return
    if event.keycode == KEY_ESCAPE:
        get_tree().quit()
    elif event.keycode == KEY_F11:
        var window := get_window()
        window.mode = Window.MODE_FULLSCREEN if window.mode == Window.MODE_WINDOWED else Window.MODE_WINDOWED
    elif event.keycode == KEY_TAB:
        %Overlay.visible = not %Overlay.visible
        get_viewport().gui_release_focus()
        _aim_camera()
    elif event.keycode >= KEY_1 and event.keycode < KEY_1 + choices.size():
        _select_clip(event.keycode-KEY_1)
    elif event.keycode == KEY_SPACE:
        _toggle_playback()
    elif event.keycode == KEY_R:
        _view(-1)
    elif event.keycode in [KEY_LEFT,KEY_RIGHT]:
        _scrub(clampf(playhead+(-1.0 if event.keycode == KEY_LEFT else 1.0)/60.0,0,timeline.max_value))
    else:
        return
    get_viewport().set_input_as_handled()
