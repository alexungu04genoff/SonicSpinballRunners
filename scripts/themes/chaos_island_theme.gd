extends "res://scripts/themes/theme_definition.gd"
## Sonic Frontiers' ash islands, translated into the shared Saturn-era table.
const Decor := preload("res://scripts/decor/chaos_island_decor.gd")
const Landscape := preload("res://scripts/decor/chaos_island_landscape.gd")
const Contour := preload("res://scripts/themes/egg_fleet_selected_materials.gd")
const ART := "res://assets/textures/chaos_island/"
const WALL_PERIOD := .98
const SURFACE_SWATCHES := {
 "rope_basalt":["ground_color","57585c"], "vault_paving":["upper_color","7f807f"],
 "cut_masonry":["masonry_tint","ffffff"], "ledge_coping":["masonry_tint","ffffff"],
 "column_face":["basalt_tint","ffffff"], "ash_binding":["basalt_tint","ffffff"]}
enum Chart { GROUND, STRIP, WALL, DECK, FACADE }
var library := Decor.new()
var landscape := Landscape.new(library)
var rails := {}
var loop_skin := {}

func _init() -> void:
 theme_id = "chaos_island"
 display_name = "Chaos Island"
 edge_trim_color = Color("9d9c99")
 floor_material = _surface("rope_basalt", Chart.GROUND, Vector2(3.24,3.24))
 top_material = _surface("vault_paving", Chart.GROUND, Vector2(1.62,1.62))
 side_material = _surface("cut_masonry", Chart.WALL, Vector2(WALL_PERIOD,.62))
 cliff_material = _surface("column_face", Chart.FACADE, Vector2(2.7,1.8))
 floor_border_material = _surface("ash_binding", Chart.STRIP, Vector2(1.4,1.))
 top_border_material = _surface("ledge_coping", Chart.STRIP, Vector2(1.25,1.))
 floor_border_width = 7.
 top_border_width = 5.
 var deck := _surface("rail_ceramic", Chart.DECK, Vector2(1.,1.35),true)
 var guard := _surface("contact_guard", Chart.STRIP, Vector2(1.35,1.),true)
 guard.set_meta("route_strip_uv",true)
 deck.set_meta("atmosphere_hue","ramps")
 guard.set_meta("atmosphere_hue","terrain_borders")
 var wall := _surface("cut_masonry", Chart.STRIP, Vector2(.92,.56))
 rails = {"deck":deck,"edge":guard,"border":guard,"fascia":guard,"support":library.finishes.metal,"accent":library.finishes.circuit}
 loop_skin = {"profile":&"bridge","track":deck,"crown":deck,"wall":wall,"trim":guard,"ramp_wall":wall,"support":library.finishes.metal}

func _surface(id: String, chart: Chart, period: Vector2, has_inlays := false) -> ShaderMaterial:
 var mat := ShaderMaterial.new()
 mat.resource_name = "Chaos Island "+id
 mat.shader = preload("res://scripts/themes/chaos_island_surface.gdshader")
 mat.set_meta("preserve_baked_relief",true)
 mat.set_shader_parameter("chart",chart)
 mat.set_shader_parameter("period",period)
 mat.set_shader_parameter("albedo_texture",load(ART+id+".png"))
 mat.set_shader_parameter("relief_normal",load(ART+id+"_normal.png"))
 mat.set_shader_parameter("relief_strength",.34 if chart == Chart.GROUND else .62)
 mat.set_shader_parameter("has_inlays",has_inlays)
 if SURFACE_SWATCHES.has(id):
  var swatch: Array = SURFACE_SWATCHES[id]
  mat.set_shader_parameter("source_swatch",Color(swatch[1]))
  mat.set_shader_parameter("surface_swatch",Color(swatch[1]))
  preload("res://scripts/themes/theme_atmosphere.gd").tag(mat,"surface_swatch",swatch[0],"direct",{"shader":true})
 if has_inlays: mat.set_shader_parameter("inlays",load(ART+id+"_response.png"))
 return mat

func wrap_wall_mesh(mesh: ArrayMesh, outline: PackedVector2Array) -> ArrayMesh:
 return Contour.wrap_contour(mesh,outline,1,WALL_PERIOD)

func create_decor(_p: Node3D) -> RefCounted:
 return library

func ramp_materials() -> Dictionary:
 return rails.duplicate()

func terrain_track_style() -> Dictionary:
 return loop_skin.duplicate()

func configure_environment(p: Node3D) -> void:
 var env: Environment = p._world_environment.environment
 env.background_mode = Environment.BG_SKY
 var sky_material := ShaderMaterial.new()
 sky_material.shader = preload("res://scripts/themes/chaos_island_sky.gdshader")
 var sky := Sky.new()
 sky.radiance_size = Sky.RADIANCE_SIZE_32
 sky.sky_material = sky_material
 env.sky = sky
 env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color = Color("d0cfdf")
 env.ambient_light_energy = .66
 env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
 env.fog_enabled = true
 env.fog_light_color = Color("a4acbf")
 env.fog_light_energy = .77
 env.fog_density = .014
 env.fog_sky_affect = .13
 p._key_light.rotation_degrees = Vector3(-47,-38,0)
 p._key_light.light_color = Color("ffdfc3")
 p._key_light.light_energy = 1.13

func build_edges(p: Node3D) -> void:
 var layout := scenery_layout(p)
 var stations := [{"side":-1,"at":.15,"kind":0},{"side":1,"at":.36,"kind":1},
  {"side":-1,"at":.62,"kind":2},{"side":1,"at":.85,"kind":3}]
 for plan: Dictionary in layout.plans(stations):
  var yaw: float = plan.side*layout.varied("yaw/"+str(plan.id),.26,.24)
  var group := landscape.near_group(plan.kind)
  group.rotation.y = yaw
  p.scenery_root.add_child(group)
  if layout.place_group(p,group,plan.side,plan.at,27.,-.48): continue
  group.free()
  # On short Acts the extra geothermal shelf can lose its pool but keep the vents.
  if plan.id == layout.primary_count and layout.density > 1.5 and layout.density <= 2.5:
   var vent := landscape.vent_shelf()
   vent.rotation.y = yaw
   p.scenery_root.add_child(vent)
   if not layout.place_group(p,vent,plan.side,plan.at,27.,-.48): vent.free()
 p.scenery_group_count = layout.occupied.size()

func build_background(p: Node3D) -> void:
 landscape.build(p)
