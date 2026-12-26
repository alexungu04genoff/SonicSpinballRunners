extends Node3D
## A single live decoration follows the active Act. It never enters a terrain
## bake, so the same cached table supports every runner and Buddy loadout.
const Slots = preload("res://scripts/act_editor/decor_slots.gd")
const Scatter = preload("res://scripts/act_editor/decor_scatter.gd")
const Visitor = preload("res://scripts/decor/fishing_visitor.gd")
const Themed = preload("res://scripts/themes/themed_presentation.gd")
const StreamPresenter = preload("res://scripts/endless/template_presenter.gd")
const Clearance = preload("res://scripts/authored_act/terrain_clearance.gd")
const Dimensions = preload("res://scripts/act_dimensions.gd")

var visitor: Visitor
var medium: Node3D
var _as_frog := false

func enter(document: Resource, runtime: Dictionary, offset: Vector2, theme: RefCounted, froggy: bool, big_player: bool) -> void:
 if is_instance_valid(medium):
  medium.free()
  medium = null
 if is_instance_valid(visitor):
  visitor.hide()
  visitor.set_process(false)
 if document.big_spot == null and document.placements.is_empty(): return
 var local: Vector2 = document.big_spot if document.big_spot is Vector2 else Scatter.suggest_big_spot(document)
 var slot := Slots.big_slot(local, document.big_spot_rotation_degrees)
 var cell := float(document.cell_size)
 var world := local + offset
 var raised := Slots.supported_by_terrain(world, runtime.terrain, cell)
 var height := 0.0
 if raised:
  var cuts: Array[Dictionary] = []
  if runtime.has("mechanics"):
   cuts = Clearance.crossings(runtime.mechanics.items, Dimensions.BALL_RADIUS_CELLS * cell)
  height = Clearance.top_at(world, cuts) * TablePresentation.SCALE
 position = TablePresentation.map_point(world, height)
 scale = Vector3.ONE * cell * TablePresentation.SCALE
 if froggy:
  if is_instance_valid(visitor) and _as_frog != big_player: visitor.free()
  if not is_instance_valid(visitor):
   _as_frog = big_player
   visitor = Visitor.new()
   visitor.name = "Froggy" if big_player else "BigTheCat"
   add_child(visitor)
   visitor.setup(big_player)
   visitor.scale = Vector3.ONE * (0.25 if big_player else 0.40)
  if document.big_spot_rotation_degrees != null:
   visitor.rotation.y = -deg_to_rad(float(slot.rotation_degrees if big_player else document.big_spot_rotation_degrees))
  else:
   visitor.rotation.y = -0.46 if local.x > document.terrain_bounds().get_center().x else 0.08
  visitor.show()
  visitor.set_process(true)
  return
 # Use the same theme factory and deterministic variant as the editor preview.
 # A streamed Act supplies a cached theme. Skip creating Green Hill in that case.
 var factory := StreamPresenter.new() if theme != null else Themed.new()
 factory.set_theme_definition(theme if theme != null else factory.theme_definition)
 medium = factory.decor_skin.instantiate_slot(document.decor_identity(), slot)
 factory.free()
 if medium != null:
  if document.big_spot_rotation_degrees != null: medium.rotation.y = -deg_to_rad(slot.rotation_degrees)
  add_child(medium)
