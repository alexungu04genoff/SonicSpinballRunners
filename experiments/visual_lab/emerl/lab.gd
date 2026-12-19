extends Node
## A deterministic playhead drives the study rig and the game's combo turn.
const Actor = preload("res://experiments/visual_lab/emerl/actor.gd")
const Assets = preload("res://experiments/visual_lab/runners_sonic_assets.gd")
const RATES := [1.0,1.5,2.0,.25,.5]
const SOURCES := ["tails","knuckles","sonic"]
const FINISHES := ["Studio","Enamel","Battle"]
const COMBO_START := 7
const SHARED_START := 10
const SPEED_CLIPS := {"Run":"sn_run_loop","Landing":"sn_landing",Actor.TARGET:"sn_boost_loop"}

@onready var camera: Camera3D = $Studio/Camera
@onready var timeline: HSlider = %Timeline
@onready var floor_node: MeshInstance3D = $Studio/Floor
var actor := Actor.new()
var reference := MeshInstance3D.new()
var copies: Array[Mesh] = []
var sonic: Node3D
var player: AnimationPlayer
var pages := HBoxContainer.new()
var combo_heading: Label
var choices: Array[Button] = []
var play_button: Button
var speed: Button
var compare: Button
var cycle: Button
var turn: Button
var playhead := 0.0
var rate := 0
var playing := true
var selected := 0
var zoom := 1.0
var yaw := 0.0
var pitch := 0.0
var pan := Vector2.ZERO
var portrait := false
var ready_to_play := false

func _ready() -> void:
 get_window().title = "Emerl Lab"
 get_viewport().scaling_3d_scale = 1.0
 get_viewport().msaa_3d = Viewport.MSAA_4X
 %Overlay.hide()
 $Studio.add_child(actor)
 if not actor.prepare():
  %Status.text = "Emerl Lab needs the rig and all clips in assets/models/emerl/motion.glb."
  return
 $Studio.add_child(reference)
 for i in SOURCES.size():
  var id: String = SOURCES[i]
  var meshes := Assets.static_meshes(Assets.POSES_PATH % id)
  copies.append(meshes.get(Assets.trick_names(id)[i]))
 sonic = Assets.animated_scene("sonic")
 if sonic:
  $Studio.add_child(sonic)
  sonic.hide()
  player = sonic.find_children("*","AnimationPlayer",true,false).pop_front()
  if player: player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 var environment: Environment = $Studio/Environment.environment
 environment.background_mode = Environment.BG_CANVAS
 environment.background_canvas_max_layer = -1
 environment.fog_enabled = false
 environment.ambient_light_energy = .48
 $Studio/FaceFill.light_energy = .29
 $Studio/Key.light_energy = 1.12
 $Studio/Rim.light_energy = .82
 var stage := ShaderMaterial.new()
 stage.shader = preload("res://experiments/visual_lab/emerl/floor.gdshader")
 floor_node.material_override = stage
 _controls()
 %Overlay.show()
 %Status.hide()
 ready_to_play = true
 _select_clip(0)
 _reset_view()
 print("EMERL_LAB_READY | clips=",choices.size()," | screen=",get_window().current_screen,
     " | origin=",DisplayServer.screen_get_position(get_window().current_screen))

func _button(container: Container, title: String, action: Callable, toggle := false) -> Button:
 var button := Button.new()
 button.text = title
 button.toggle_mode = toggle
 button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
 button.focus_mode = Control.FOCUS_NONE
 button.custom_minimum_size.y = 36
 button.pressed.connect(action)
 container.add_child(button)
 return button

func _heading(title: String) -> Label:
 var label := Label.new()
 label.text = title
 label.custom_minimum_size.y = 36
 label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
 label.add_theme_font_size_override("font_size",14)
 label.add_theme_color_override("font_color",Color("89c6e4"))
 %Clips.add_child(label)
 return label

func _row(host: Container, labels: Array, action: Callable) -> void:
 var group := ButtonGroup.new()
 for i in labels.size():
  var button := _button(host,labels[i],action.bind(i),true)
  button.add_theme_font_size_override("font_size",15)
  button.button_group = group
  button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  button.button_pressed = i == 0

func _controls() -> void:
 var group := ButtonGroup.new()
 %Clips.add_child(pages)
 _row(pages,["Battle","Speed"],_page)
 for i in actor.clips.size():
  if i == COMBO_START: combo_heading = _heading("BONUS COMBOS")
  var title: String = actor.clips[i]
  if title in Actor.VICTORIES:
   title = "Combo %d   /   %s" % [i-COMBO_START+1,SOURCES[i-COMBO_START].capitalize()]
  var key := "T" if title == Actor.TARGET else str((i+1)%10)
  var button := _button(%Clips,key+"     "+title,_select_clip.bind(i),true)
  button.alignment = HORIZONTAL_ALIGNMENT_LEFT
  button.button_group = group
  choices.append(button)
 var options := HBoxContainer.new()
 %Clips.add_child(options)
 compare = _button(options,"Compare",_comparison,true)
 cycle = _button(options,"Cycle three",_cycle_clips,true)
 for control in [compare,cycle]:
  control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  control.add_theme_font_size_override("font_size",15)
 _heading("FINISH")
 var finishes := HBoxContainer.new()
 %Clips.add_child(finishes)
 _row(finishes,FINISHES,actor.set_finish)
 play_button = _button(%Transport,"Pause",_toggle_playback)
 _button(%Transport,"Restart",_restart)
 speed = _button(%Transport,"1×",_rate)
 for button: Button in %Transport.get_children(): button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 for i in 4:
  _button(%Cameras,["Front","Side","Back","Portrait"][i],_view.bind(i))
 turn = _button(%Orbit,"Turntable",_turntable,true)
 _button(%Orbit,"Reset view",_reset_view)
 %StageInput.gui_input.connect(_stage_input)
 %StageInput.resized.connect(_aim_camera)
 timeline.value_changed.connect(_scrub)

func _page(index: int) -> void:
 cycle.button_pressed = false
 compare.button_pressed = false
 _select_clip(0 if index == 0 else SHARED_START+1)
 _reset_view()

func _select_clip(index: int) -> void:
 var shared := index >= SHARED_START
 var was_comparing := reference.visible or (sonic != null and sonic.visible)
 pages.get_child(1 if shared else 0).button_pressed = true
 combo_heading.visible = not shared
 for i in choices.size(): choices[i].visible = (i >= SHARED_START) == shared
 cycle.text = "Cycle all" if shared else "Cycle three"
 selected = index
 choices[index].button_pressed = true
 timeline.set_value_no_signal(0)
 timeline.max_value = actor.play(index)
 playhead = 0.0
 if index < COMBO_START: cycle.button_pressed = false
 var motion: String = Actor.RUNNERS.get(actor.clip,SPEED_CLIPS.get(actor.clip,""))
 if motion.is_empty() and index < COMBO_START: compare.button_pressed = false
 compare.text = "vs Sonic" if not motion.is_empty() else "Compare"
 _reference(motion)
 if was_comparing and not compare.button_pressed: _reset_view()
 _show_frame()

func _reference(motion: String) -> void:
 reference.visible = false
 if sonic: sonic.hide()
 %Status.hide()
 if not compare.button_pressed: return
 if actor.clip in Actor.VICTORIES:
  %Donor.text = SOURCES[selected-COMBO_START].to_upper()
  reference.mesh = copies[selected-COMBO_START]
  reference.visible = reference.mesh != null
  if reference.visible: return
 elif player and player.has_animation(motion):
  %Donor.text = "SONIC"
  sonic.show()
  Assets.start_clip(sonic,player,motion)
  return
 compare.button_pressed = false
 %Status.text = "The reference model for %s is missing." % actor.clip
 %Status.show()

func _comparison() -> void:
 if compare.button_pressed and selected < COMBO_START and not SPEED_CLIPS.has(actor.clip):
  _select_clip(COMBO_START)
 else:
  _reference(Actor.RUNNERS.get(actor.clip,SPEED_CLIPS.get(actor.clip,"")))
 _reset_view()
 _show_frame()

func _cycle_clips() -> void:
 if not cycle.button_pressed: return
 if selected < COMBO_START: _select_clip(COMBO_START)
 _set_playing(true)

func _set_playing(value: bool) -> void:
 playing = value
 play_button.text = "Pause" if value else "Play"

func _toggle_playback() -> void:
 _set_playing(not playing)

func _restart() -> void:
 playhead = 0.0
 _show_frame()

func _rate() -> void:
 rate = (rate+1)%RATES.size()
 speed.text = str(RATES[rate]).trim_suffix(".0")+"×"

func _scrub(seconds: float) -> void:
 _set_playing(false)
 playhead = seconds
 _show_frame()

func _process(delta: float) -> void:
 if not ready_to_play: return
 if turn.button_pressed: yaw += delta*.48
 if playing:
  var next: float = playhead + delta*RATES[rate]
  if next >= timeline.max_value and cycle.button_pressed:
   next = fposmod(next,timeline.max_value)
   if selected >= SHARED_START:
    _select_clip(SHARED_START+(selected-SHARED_START+1)%(choices.size()-SHARED_START))
   else:
    _select_clip(COMBO_START+(selected-COMBO_START+1)%SOURCES.size())
  playhead = fposmod(next,timeline.max_value)
  _show_frame()
 elif turn.button_pressed: _aim_camera()

func _show_frame() -> void:
 actor.sample(playhead)
 timeline.set_value_no_signal(playhead)
 %Time.text = "%.2f  /  %.2f s" % [playhead,timeline.max_value]
 if sonic and sonic.visible: player.seek(player.current_animation_length*actor.reference_phase,true)
 if reference.visible:
  var bounds := reference.mesh.get_aabb()
  reference.basis = actor.basis.scaled(Vector3.ONE * (.945/bounds.size[bounds.size.max_axis_index()]))
 _aim_camera()

func _reset_view() -> void:
 _view(-1)

func _view(index: int) -> void:
 turn.button_pressed = false
 portrait = index == 3
 zoom = 1.0
 pan = Vector2.ZERO
 yaw = deg_to_rad([0,90,180,22][index]) if index >= 0 else (0.0 if reference.visible else .51)
 if index < 0 and selected >= SHARED_START: yaw = 1.14
 pitch = -.136 if index < 0 and not reference.visible else -.035
 _aim_camera()

func _turntable() -> void:
 if turn.button_pressed: portrait = false
 _aim_camera()

func _aim_camera() -> void:
 if not ready_to_play: return
 var axes := Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)
 var viewport_size := get_viewport().get_visible_rect().size
 var gutter: float = %Sidebar.size.x if %Overlay.visible else 0.0
 var aspect := (viewport_size.x-gutter)/viewport_size.y
 var comparing := compare.button_pressed
 var combo := actor.clip in Actor.VICTORIES
 var height := 1.36 if combo else 1.24
 var focus := .551 if combo else .494
 var width := 2.43 if comparing else 1.17
 if selected >= SHARED_START:
  height = 1.42
  focus = .584
  width = 2.88 if comparing else 1.44
  if actor.clip in ["Boost Run",Actor.TARGET,"Spin Ball","Defeat"]:
   focus = .442
   if not comparing:
    if actor.clip == "Defeat": focus = .373
    if actor.clip == "Spin Ball": focus = .412
    height = 1.28 if actor.clip in ["Boost Run",Actor.TARGET] else 1.05
    width = height
 var span := maxf(height,width/aspect)
 var center := Vector3.UP*focus
 var offset := axes.x*(.72 if selected >= SHARED_START else .595) if comparing else Vector3.ZERO
 actor.position = offset
 %Hint.visible = not portrait and zoom < 1.17
 %Names.visible = comparing and %Hint.visible and pan.is_zero_approx()
 reference.position = Vector3.UP*.542-offset
 if sonic: sonic.position = -offset
 floor_node.visible = not comparing and pitch <= 0.0
 if portrait:
  center = actor.to_global(actor.skeleton.get_bone_global_pose(actor.skeleton.find_bone("Head")).origin)
  center.y += .034
  span = .639
 camera.size = span / zoom
 center += (axes.x*pan.x+axes.y*pan.y) - axes.x * camera.size*gutter*.5/viewport_size.y
 camera.global_transform = Transform3D(axes,center+axes.z*3.0)
 %Wash.material.set_shader_parameter("focus",Vector2(.5+gutter*.5/viewport_size.x,.48))

func _stage_input(event: InputEvent) -> void:
 if not ready_to_play: return
 if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
  turn.button_pressed = false
  yaw -= event.relative.x*.007
  pitch = clampf(pitch+event.relative.y*.005,-1.45,1.45)
 elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
  pan += event.relative*Vector2(-1,1)*camera.size/get_viewport().get_visible_rect().size.y
 elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
  zoom = clampf(zoom* (1.13 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0/1.13),.35,4.0)
 else: return
 _aim_camera()
 %StageInput.accept_event()

func _input(event: InputEvent) -> void:
 if not event is InputEventKey or not event.pressed or event.echo: return
 if event.keycode == KEY_ESCAPE: get_tree().quit()
 elif not ready_to_play: return
 elif event.keycode == KEY_F11:
  var window := get_window()
  window.mode = Window.MODE_FULLSCREEN if window.mode == Window.MODE_WINDOWED else Window.MODE_WINDOWED
 elif event.keycode == KEY_TAB:
  %Overlay.visible = not %Overlay.visible
  get_viewport().gui_release_focus()
  _aim_camera()
 elif event.keycode >= KEY_0 and event.keycode <= KEY_9:
  _select_clip((SHARED_START if selected >= SHARED_START else 0)+(event.keycode-KEY_0+9)%10)
 elif event.keycode == KEY_T:
  var from_battle := selected < SHARED_START
  _select_clip(actor.clips.find(Actor.TARGET))
  if from_battle: _reset_view()
 elif event.keycode == KEY_SPACE: _toggle_playback()
 elif event.keycode == KEY_R: _reset_view()
 elif event.keycode in [KEY_LEFT,KEY_RIGHT]:
  _scrub(clampf(playhead+(-1.0 if event.keycode == KEY_LEFT else 1.0)/60.0,0,timeline.max_value))
 else: return
 get_viewport().set_input_as_handled()
