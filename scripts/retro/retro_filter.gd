extends Node
## World effects and a final display pass. No gameplay references, timers, input actions or physics writes.
const Settings := preload("res://scripts/retro/retro_settings.gd")
const DEFAULTS := preload("res://data/retro_settings.tres")
const DITHER := preload("res://third_party/retro/psx/dither.gdshader")
const DITHER_TEXTURE := preload("res://third_party/retro/psx/psxdither.png")
const CRT := preload("res://scripts/retro/crt_display.gdshader")
const VHS := preload("res://third_party/retro/crt_vhs/vhs.gdshader")
enum Preset { OFF, PIXEL, N64, CRT, VHS }
const NAMES := ["OFF", "PIXEL / DITHER", "N64-ish", "CRT", "VHS"]
const ORDER := [Preset.PIXEL, Preset.N64, Preset.VHS, Preset.CRT]
const VGA_LINES := 480
signal preset_changed(index: int)

## The player session owns one display across menus and runs. Standalone scenes
## create their own display when attaching the world.
class CRTLayer extends CanvasLayer:
 var material := ShaderMaterial.new()
 # The playfield draws on layer 0, the HUD on 20 and embedded popups on 1024.
 # Moving this one pass keeps the playfield's resolution and shader identical.
 var include_ui: bool:
  get: return layer > 1024
  set(value): layer = 1025 if value else 1

 func _init() -> void:
  name = "RetroCRT"
  include_ui = true
  var copy := BackBufferCopy.new()
  copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
  add_child(copy)
  var screen := ColorRect.new()
  screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
  material.shader = CRT
  screen.material = material
  add_child(screen)
  screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
  reset()

 func reset() -> void:
  configure(DEFAULTS, Preset.CRT in DEFAULTS.default_effects)

 func configure(config: Settings, enabled: bool) -> void:
  visible = enabled
  material.set_shader_parameter("raster_lines", VGA_LINES if config.crt_480p and enabled else config.crt_raster_lines)
  material.set_shader_parameter("scanline_strength", config.crt_scanlines)
  material.set_shader_parameter("broad_lines", config.crt_broad_lines)
  material.set_shader_parameter("grille_pitch", config.crt_cell_size)
  material.set_shader_parameter("grille_strength", config.crt_mask)
  material.set_shader_parameter("glow_strength", config.crt_glow)
  material.set_shader_parameter("glow_radius", config.crt_glow_radius)
  material.set_shader_parameter("vignette", config.crt_vignette)
  material.set_shader_parameter("curvature", config.crt_curvature)
  material.set_shader_parameter("brightness", config.crt_brightness)

var settings: Settings = DEFAULTS.duplicate()
## -1 denotes a custom stack; F4 returns a custom stack to OFF.
var preset := Preset.OFF
var selected_effects: Array[int] = []
var container: SubViewportContainer
var world_view: SubViewport
var effect_layer: CanvasLayer
var passes: Dictionary = {}
var crt_layer: CRTLayer
var crt_display: ShaderMaterial:
 get: return crt_layer.material
var _original_material: Material
var _original_filter: int
var _original_shrink: int
var _original_view_index: int
var _viewport_host: Node
var _output: TextureRect
var _resolution_divisor := 1.0
var _tape_time := 0.0

func _ready() -> void:
 if passes.is_empty(): set_process(false)

func _process(delta: float) -> void:
 _tape_time += delta * settings.vhs_speed
 passes[Preset.VHS].material.set_shader_parameter("tape_time",_tape_time)

func attach(target: SubViewportContainer, viewport: SubViewport, display: CRTLayer = null) -> void:
 container = target
 world_view = viewport
 crt_layer = display
 if crt_layer == null:
  crt_layer = CRTLayer.new()
  add_child(crt_layer)
 _original_material = container.material
 _original_filter = container.texture_filter
 _original_shrink = container.stretch_shrink
 _original_view_index = world_view.get_index()
 # SubViewportContainer only supports integer divisors. A plain parent and
 # TextureRect let the same viewport render at fractional resolution scales.
 _viewport_host = Node.new()
 _viewport_host.name = "RetroViewportHost"
 container.add_child(_viewport_host)
 world_view.reparent(_viewport_host)
 _output = TextureRect.new()
 _output.name = "RetroWorldOutput"
 _output.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 _output.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 _output.mouse_filter = Control.MOUSE_FILTER_IGNORE
 _output.texture = world_view.get_texture()
 container.add_child(_output)
 _output.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 # Dither BEFORE upscale so its pattern is locked to source texels. This canvas
 # belongs only to the 3D SubViewport; parent HUD/debug/menu canvases never enter it.
 effect_layer = CanvasLayer.new()
 effect_layer.name = "RetroWorldEffects"
 effect_layer.layer = 100
 world_view.add_child(effect_layer)
 for effect: int in ORDER:
  if effect == Preset.CRT: continue # The CRT runs at display resolution.
  # Each selected pass reads the result of the previous one in this same frame.
  # Explicit copies prevent Godot's first screen snapshot being reused by every pass.
  var copy := BackBufferCopy.new()
  copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
  effect_layer.add_child(copy)
  var material := ShaderMaterial.new()
  material.shader = VHS if effect == Preset.VHS else DITHER
  if effect in [Preset.PIXEL, Preset.N64]:
   material.set_shader_parameter("dither_tex", DITHER_TEXTURE)
  var rect := ColorRect.new()
  rect.name = "RetroPass%d" % effect
  rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
  rect.material = material
  effect_layer.add_child(rect)
  rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
  passes[effect] = {"copy": copy, "rect": rect, "material": material}
 container.resized.connect(_refresh_output)
 var initial_effects: Array = settings.default_effects
 # Explicit grounding diagnostics must compare startup with the requested
 # stack too. These process-local switches never alter player preferences.
 if OS.has_feature("editor") and "--grounding-lab" in OS.get_cmdline_user_args():
  if "--grounding-retro=off" in OS.get_cmdline_user_args(): initial_effects = []
  elif "--grounding-retro=n64" in OS.get_cmdline_user_args(): initial_effects = [Preset.N64]
 set_effects(initial_effects)

func cycle() -> void:
 set_preset((preset + 1) % NAMES.size())

func set_preset(index: int) -> void:
 index = clampi(index, Preset.OFF, Preset.VHS)
 set_effects([] if index == Preset.OFF else [index])

func is_enabled(effect: int) -> bool:
 return selected_effects.has(effect)

func toggle_effect(effect: int) -> void:
 var next := selected_effects.duplicate()
 if next.has(effect):
  next.erase(effect)
 else:
  next.append(effect)
 set_effects(next)

func set_effects(effects: Array) -> void:
 selected_effects = []
 for effect: int in ORDER:
  if effects.has(effect):
   selected_effects.append(effect)
 preset = Preset.OFF if selected_effects.is_empty() else (selected_effects[0] if selected_effects.size() == 1 else -1)
 apply_settings()
 preset_changed.emit(preset)

func display_name() -> String:
 var labels := PackedStringArray()
 for effect: int in selected_effects:
  labels.append("PIXEL" if effect == Preset.PIXEL else NAMES[effect])
 return "OFF" if labels.is_empty() else " + ".join(labels)

func apply_settings() -> void:
 set_process(is_instance_valid(container) and is_enabled(Preset.VHS) and settings.vhs_speed > 0.0)
 if not is_instance_valid(container):
  return
 # OFF restores every property owned by this adapter; there is no identity shader.
 var shrink := float(_original_shrink)
 var sampling := _original_filter
 if is_enabled(Preset.PIXEL):
  shrink = clampf(settings.pixel_resolution_divisor, 1, 4)
  sampling = CanvasItem.TEXTURE_FILTER_NEAREST
 if is_enabled(Preset.N64):
  shrink = maxf(shrink, clampf(settings.n64_resolution_divisor, 1, 4))
  sampling = CanvasItem.TEXTURE_FILTER_LINEAR
 container.material = _original_material
 container.texture_filter = sampling
 _resolution_divisor = shrink
 _output.stretch_mode = TextureRect.STRETCH_SCALE if uses_480p() else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 _output.material = _original_material
 crt_layer.configure(settings, is_enabled(Preset.CRT))
 effect_layer.visible = not selected_effects.is_empty()
 for effect: int in passes:
  passes[effect].copy.visible = is_enabled(effect)
  passes[effect].rect.visible = is_enabled(effect)
 for effect: int in [Preset.PIXEL, Preset.N64]:
  var pixel := effect == Preset.PIXEL
  _parameters(passes[effect].material, {
   "col_depth": clampf(settings.pixel_color_levels if pixel else settings.n64_color_levels, 1, 256),
   "dith_range": clampf(settings.pixel_dither_strength if pixel else settings.n64_dither_strength, 0, 1),
  })
 _parameters(passes[Preset.VHS].material, {
  "tape_time": _tape_time,
  "scanline_intensity": 0.0 if is_enabled(Preset.CRT) else 0.025,
  "wobble_intensity": settings.vhs_wobble, "tape_noise_intensity": settings.vhs_grain,
  "tracking_height": 0.06, "tracking_distortion": settings.vhs_tracking,
  "tracking_noise": 0.015, "chroma_streak_frequency": 0.0, "dropout_frequency": 0.0,
 })
 _refresh_output()

func uses_480p() -> bool:
 return settings.crt_480p and is_enabled(Preset.CRT)

func _refresh_output() -> void:
 if not is_instance_valid(world_view):
  return
 var size := container.size.max(Vector2(2, 2))
 if uses_480p():
  # Square pixels and a fixed line count preserve the camera's display aspect.
  var width := maxi(2, 2 * roundi(size.aspect() * VGA_LINES * 0.5))
  world_view.size = Vector2i(width, VGA_LINES)
 else:
  world_view.size = Vector2i(size / _resolution_divisor).max(Vector2i(2, 2))
 var output_height := size.y * container.get_screen_transform().y.length()
 var pixels_per_texel := maxf(output_height / world_view.size.y, 0.001)
 _parameters(passes[Preset.VHS].material, {
  "luminance_blur": 0.2 / pixels_per_texel, "chroma_bleed": settings.vhs_chroma_bleed / pixels_per_texel,
  "chroma_shift": settings.vhs_chroma_offset / pixels_per_texel,
 })

func _parameters(material: ShaderMaterial, values: Dictionary) -> void:
 for parameter: String in values:
  material.set_shader_parameter(parameter, values[parameter])

func _exit_tree() -> void:
 if is_instance_valid(crt_layer) and crt_layer.get_parent() != self:
  crt_layer.reset()
 if is_instance_valid(container):
  container.material = _original_material
  container.texture_filter = _original_filter
  container.stretch_shrink = _original_shrink
  if is_instance_valid(world_view) and not container.is_queued_for_deletion():
   world_view.reparent(container)
   container.move_child(world_view, _original_view_index)
 if is_instance_valid(_output):
  _output.queue_free()
 if is_instance_valid(_viewport_host):
  _viewport_host.queue_free()
 if is_instance_valid(effect_layer):
  effect_layer.queue_free()
