extends Node
## A deterministic playhead drives the study rig and the game's combo turn.
const Actor = preload("res://experiments/visual_lab/marine/actor.gd")
const RATES := [1.0,1.5,2.0,.25,.5]
const TRICKS := ["New Heading","Cheeky Wink","Sea Star"]
const FINISHES := ["Studio","Sun","Ink"]
const COMBO_START := 7
const SHARED_START := 10

@onready var camera: Camera3D = $Studio/Camera
@onready var timeline: HSlider = %Timeline
@onready var floor_node: MeshInstance3D = $Studio/Floor
var actor := Actor.new()
var pages := HBoxContainer.new()
var combo_heading: Label
var choices: Array[Button] = []
var idle_button: Button
var idle_index := Actor.CLIPS.find("Idle")
var play_button: Button
var speed: Button
var combos: Button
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
 get_window().title = "Marine Lab"
 get_viewport().scaling_3d_scale = 1.0
 get_viewport().msaa_3d = Viewport.MSAA_4X
 %Overlay.hide()
 $Studio.add_child(actor)
 if not actor.prepare():
  %Status.text = "Marine Lab needs the rig and all clips in assets/models/marine/motion.glb."
  return
 var environment: Environment = $Studio/Environment.environment
 environment.background_mode = Environment.BG_CANVAS
 environment.background_canvas_max_layer = -1
 environment.fog_enabled = false
 environment.ambient_light_energy = .48
 $Studio/FaceFill.light_energy = .29
 $Studio/Key.light_energy = 1.12
 $Studio/Rim.light_energy = .82
 var stage := ShaderMaterial.new()
 stage.shader = preload("res://experiments/visual_lab/marine/compass.gdshader")
 floor_node.material_override = stage
 _controls()
 %Overlay.show()
 %Status.hide()
 ready_to_play = true
 _select_clip(idle_index)
 _reset_view()
 print("MARINE_LAB_READY | clips=",Actor.CLIPS.size()," | screen=",get_window().current_screen,
     " | origin=",DisplayServer.screen_get_position(get_window().current_screen))

func _button(container: Container, title: String, action: Callable, toggle := false) -> Button:
 var button := Button.new()
 button.text = title
 button.toggle_mode = toggle
 button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
 button.focus_mode = Control.FOCUS_NONE
 button.custom_minimum_size.y = 33
 button.pressed.connect(action)
 container.add_child(button)
 return button

func _heading(title: String) -> Label:
 var label := Label.new()
 label.text = title
 label.custom_minimum_size.y = 28
 label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
 label.add_theme_font_size_override("font_size",14)
 label.add_theme_color_override("font_color",Color("89c6e4"))
 %Clips.add_child(label)
 return label

func _row(host: Container, labels: Array, action: Callable) -> void:
 var group := ButtonGroup.new()
 for i in labels.size():
  var button := _button(host,labels[i],action.bind(i),true)
  button.add_theme_font_size_override("font_size",14)
  button.button_group = group
  button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  button.button_pressed = i == 0

func _controls() -> void:
 var group := ButtonGroup.new()
 %Clips.add_child(pages)
 _row(pages,["Captain","Actions"],_page)
 for i in Actor.LAB_CLIPS.size():
  if i == COMBO_START: combo_heading = _heading("BONUS COMBOS")
  var title: String = Actor.CLIPS[i]
  if title in Actor.VICTORIES:
   title = "Combo %d   /   %s" % [i-COMBO_START+1,TRICKS[i-COMBO_START]]
  var key := str((i+1)%10)
  var button := _button(%Clips,key+"     "+title,_select_clip.bind(i),true)
  button.alignment = HORIZONTAL_ALIGNMENT_LEFT
  button.button_group = group
  choices.append(button)
 var options := HBoxContainer.new()
 %Clips.add_child(options)
 idle_button = _button(options,"Idle",_select_clip.bind(idle_index),true)
 idle_button.button_group = group
 combos = _button(options,"Combos",_combos,true)
 cycle = _button(options,"Cycle page",_cycle,true)
 for control in [idle_button,combos,cycle]:
  control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  control.add_theme_font_size_override("font_size",15)
 _heading("EXPRESSION")
 var faces := HBoxContainer.new()
 %Clips.add_child(faces)
 _row(faces,Actor.EXPRESSIONS,_expression)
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

func _expression(index: int) -> void:
 actor.expression = index
 _show_frame()

func _page(index: int) -> void:
 cycle.button_pressed = false
 combos.button_pressed = false
 _select_clip(0 if index == 0 else SHARED_START+1)
 _reset_view()

func _select_clip(index: int) -> void:
 var idle := index == idle_index
 var shared := index >= SHARED_START and not idle
 pages.get_child(1 if shared else 0).button_pressed = true
 combo_heading.visible = not shared
 combos.visible = not shared
 for i in choices.size(): choices[i].visible = (i >= SHARED_START) == shared
 if shared or idle or index < COMBO_START: combos.button_pressed = false
 selected = index
 if idle:
  cycle.button_pressed = false
  idle_button.button_pressed = true
 else:
  choices[index].button_pressed = true
 timeline.set_value_no_signal(0)
 timeline.max_value = actor.play(index)
 playhead = 0.0
 _show_frame()

func _combos() -> void:
 if not combos.button_pressed: return
 cycle.button_pressed = false
 if selected < COMBO_START or selected == idle_index: _select_clip(COMBO_START)
 _set_playing(true)

func _cycle() -> void:
 if not cycle.button_pressed: return
 combos.button_pressed = false
 if selected == idle_index: _select_clip(0)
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
  if next >= timeline.max_value and (cycle.button_pressed or combos.button_pressed):
   next -= timeline.max_value
   if combos.button_pressed:
    _select_clip(COMBO_START+(selected-COMBO_START+1)%TRICKS.size())
   elif selected>=SHARED_START:
    _select_clip(SHARED_START+(selected-SHARED_START+1)%(choices.size()-SHARED_START))
   else:
    _select_clip((selected+1)%SHARED_START)
  playhead = fposmod(next,timeline.max_value)
  _show_frame()
 elif turn.button_pressed: _aim_camera()

func _show_frame() -> void:
 actor.sample(playhead)
 timeline.set_value_no_signal(playhead)
 %Time.text = "%.2f  /  %.2f s" % [playhead,timeline.max_value]
 _aim_camera()

func _reset_view() -> void:
 _view(-1)

func _view(index: int) -> void:
 turn.button_pressed = false
 portrait = index == 3
 zoom = 1.0
 pan = Vector2.ZERO
 yaw = deg_to_rad([0,90,180,22][index]) if index >= 0 else .39
 if index < 0 and selected>=SHARED_START: yaw = .987
 pitch = -.102 if index < 0 else -.035
 if index < 0 and selected==idle_index:
  yaw = 0.0
  pitch = -.035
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
 var height := 1.263
 var focus := .509
 if selected >= COMBO_START and selected != idle_index:
  height = 1.412
  focus = .567
 if actor.clip in ["Ghost Ship","Drill Start","Spring Jump","Fall","Dash Ring"]:
  height = 1.526
  focus = .625
 if actor.clip in ["Run","Boost Run","Spin Ball"]:
  focus = .476
 var span := maxf(height,1.372/aspect)
 var center := Vector3.UP*focus
 %Hint.visible = not portrait and zoom < 1.17
 floor_node.visible = pitch<=0.0
 if portrait:
  center = actor.to_global(actor.skeleton.get_bone_global_pose(actor.skeleton.find_bone("Head")).origin)
  center.y += .034
  span = .717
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
  _select_clip((SHARED_START if pages.get_child(1).button_pressed else 0)+(event.keycode-KEY_0+9)%10)
 elif event.keycode == KEY_SPACE: _toggle_playback()
 elif event.keycode == KEY_R: _reset_view()
 elif event.keycode in [KEY_LEFT,KEY_RIGHT]:
  _scrub(clampf(playhead+(-1.0 if event.keycode == KEY_LEFT else 1.0)/60.0,0,timeline.max_value))
 else: return
 get_viewport().set_input_as_handled()
