extends TextureRect
## Only the selected runner owns a 3D preview. The portrait sheet stays visible
## until a frame from the new rig has actually been drawn.
const Motion = preload("res://scripts/prototype/runner_idle.gd")
const OUTLINE = preload("res://assets/ui/runners/portrait_outline.gdshader")
const RIG_PATH := "res://assets/ui/runners/idle/%s.res"
var stage := preload("res://scripts/prototype/portrait_stage.gd").new(640)
var actor: Node3D
var motion: Motion
var selected := ""
var active := ""
var loading := ""
var elapsed := 0.0
var sampled_frame := -1

func _ready() -> void:
 name = "AnimatedPortrait"
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var outline := ShaderMaterial.new()
 outline.shader = OUTLINE
 material = outline
 add_child(stage)
 visibility_changed.connect(_refresh)
 _refresh()

func select(id: String) -> void:
 if id == selected: return
 selected = id
 # The outline shader writes its own alpha. Detach the old viewport texture
 # so it cannot draw over the new runner's still while the rig loads.
 texture = null
 get_parent_control().self_modulate = Color.WHITE
 _refresh()

func _refresh() -> void:
 set_process(is_visible_in_tree() and not selected.is_empty())

# Keep a single disk read in flight during rapid selection. Always finish the
# loader request, even if the player has already started a run.
static func _request(view, id: String, tree: SceneTree) -> void:
 var path := RIG_PATH % id
 if ResourceLoader.load_threaded_request(path, "PackedScene") != OK:
  view.loading = ""
  view.set_process(false)
  return
 while ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
  await tree.process_frame
 var scene := ResourceLoader.load_threaded_get(path) as PackedScene
 if not is_instance_valid(view): return
 view.loading = ""
 if id != view.selected: return
 if not scene:
  view.set_process(false)
 elif view.is_visible_in_tree():
  view._mount(scene)

func _mount(scene: PackedScene) -> void:
 if actor: actor.free()
 active = selected
 actor = scene.instantiate()
 stage.add_child(actor)
 stage.camera.transform = actor.get_meta("portrait_camera")
 # Match the still's 352px silhouette in its 384px cell. Chaos needs
 # extra clearance as the water and bubbles crest above his head.
 var framing := 1.07 if active == "chaos" else 0.978
 stage.camera.set_orthogonal(actor.get_meta("portrait_size") * framing, 0.01, 20.0)
 motion = Motion.new(actor, active)
 elapsed = 0.0
 sampled_frame = -1

func _process(delta: float) -> void:
 if selected != active:
  if loading.is_empty():
   loading = selected
   _request(self, selected, get_tree())
  return
 # Limit expensive pose updates on high-refresh displays. Round the clock
 # once so a steady 60 Hz idle never skips a frame due to accumulated error.
 elapsed += minf(delta, 1.0 / 30.0)
 var frame := roundi(elapsed * 60.0)
 if frame == sampled_frame: return
 sampled_frame = frame
 motion.sample(elapsed)
 stage.render_target_update_mode = SubViewport.UPDATE_ONCE
 if texture == null:
  RenderingServer.frame_post_draw.connect(_reveal.bind(active), CONNECT_ONE_SHOT)

func _reveal(id: String) -> void:
 if id != selected or id != active or not is_inside_tree(): return
 texture = stage.get_texture()
 get_parent_control().self_modulate = Color.TRANSPARENT
