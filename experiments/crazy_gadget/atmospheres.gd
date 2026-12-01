extends "res://experiments/crazy_gadget/capture.gd"
## Capture one saved appearance through the single-Act Prototype picker.
const Variants := preload("res://scripts/atmosphere/variants.gd")
const WeatherFade := preload("res://scripts/atmosphere/weather_fade.gd")
const REVIEW := "res://test-results/crazy-gadget/atmospheres/"

func run() -> void:
 var id := "default"
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("--appearance="): id = arg.trim_prefix("--appearance=")
 var variants := Variants.new()
 var records := variants.read("crazy_gadget")
 var enabled := records.filter(func(record): return record.enabled)
 var weight := 0.0
 for record in records: weight += record.weight
 if not variants.error.is_empty() or records.size() != 6 or enabled.size() != 1 or enabled[0].id != "default" or weight != 100.0 or not records.any(func(record): return record.id == id):
  push_error("Invalid Crazy Gadget atmosphere records: " + variants.error)
  quit(1)
  return
 output = REVIEW + id + "/"
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
 if not await fixture.open(self,ACT,"crazy_gadget",output,id,"production"):
  push_error(fixture.error)
  quit(1)
  return
 var game := fixture.game
 var valid: bool = game.active.plan.atmosphere.id == id
 var zoom: float = game.presentation.camera_settings.zoom
 var layers: Array[WeatherFade] = []
 for node in root.find_children("WeatherFade","",true,false):
  if node is WeatherFade and not node.current.is_empty(): layers.append(node)
 var motion := {}
 if id != "default":
  valid = valid and not layers.is_empty()
  # Let the normal weather process run while the appearance fixture holds the ball.
  for layer in layers:
   layer.process_mode = Node.PROCESS_MODE_ALWAYS
   motion.merge(layer.current)
  var start: float = layers[0].clock if not layers.is_empty() else 0.0
  await create_timer(0.65).timeout
  if layers.is_empty() or layers[0].clock <= start: valid = false
  for layer in layers:
   layer.process_mode = Node.PROCESS_MODE_PAUSABLE
   layer.clock = 0.0
   if layer.motion.has("color_pulse"):
    var rate: float = layer.motion.color_pulse.x
    layer.motion.erase("color_pulse")
    layer.set_motion("color_pulse",rate)
   layer._process(2.0)
 else: valid = valid and layers.is_empty()
 await shot("01-classic-court",game.ball.position,zoom)
 await shot("03-traversal-court",Vector2(313,424),zoom)
 if not layers.is_empty():
  var duration: float = game.active.plan.atmosphere.values.get("weather/color_pulse/cycle_seconds",8.0)
  DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output+"motion"))
  for i in 24:
   for layer in layers: layer._process(duration/24.0)
   await process_frame
   await RenderingServer.frame_post_draw
   var frame := root.get_texture().get_image()
   frame.resize(576,400,Image.INTERPOLATE_LANCZOS)
   valid = (frame.save_jpg(output+"motion/%02d.jpg" % i,0.92) == OK) and valid
  for layer in layers:
   layer.clock = 2.0
   layer._process(0)
 await shot("05-orbital-range",Vector2(102,1430),.60)
 valid = valid and fixture.still_current() and fixture.authority_error().is_empty()
 var receipt := fixture.receipt.duplicate(true)
 receipt["frames"] = frames
 receipt["active_weather"] = motion
 var bindings: RefCounted = game.backgrounds[0].layer.atmosphere.bindings
 var bound := {}
 for entry: Dictionary in bindings.palette_parameters:
  if entry.key.begins_with("palette/gadget_"): bound[entry.key] = true
 for key: String in game.active.plan.atmosphere.values:
  if key.begins_with("palette/gadget_") and not bound.has(key):
   push_error("No rendered material owns " + key)
   valid = false
 receipt["laboratory_palette"] = bound.keys()
 receipt["verified"] = valid
 var file := FileAccess.open(output+"receipt.json",FileAccess.WRITE)
 file.store_string(JSON.stringify(receipt,"  "))
 file.close()
 print("GADGET_ATMOSPHERE | ",id," | valid=",valid," | frames=",frames.size()," | weather=",motion)
 await fixture.close()
 quit(0 if valid else 1)
