extends SceneTree
## Scenery must survive close framing without changing the gameplay camera.

func _initialize() -> void:
 run.call_deferred()

func run() -> void:
 var layer = preload("res://scripts/endless/zone_backdrop.gd").new()
 layer.view = SubViewport.new()
 layer.add_child(layer.view)
 layer.camera = Camera3D.new()
 layer.view.add_child(layer.camera)
 layer.scenery = Node3D.new()
 layer.view.add_child(layer.scenery)
 root.add_child(layer)
 var source := Camera3D.new()
 root.add_child(source)
 for distance: float in [28.0, 180.0, 300.0]:
  source.far = distance
  layer.follow(source, Vector2i(1920, 1200), 1.0)
  if layer.camera.far != maxf(distance, 180.0) or source.far != distance:
   push_error("Backdrop clipped at gameplay draw distance: " + str(distance))
   quit(1)
   return
 print("BACKDROP_CAMERA_VALID | close framing retains scenery | larger ranges preserved | gameplay camera unchanged")
 layer.queue_free()
 source.queue_free()
 await process_frame
 quit(0)
