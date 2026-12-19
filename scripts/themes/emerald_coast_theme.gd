extends "res://scripts/themes/theme_definition.gd"
## Source-built Emerald Coast. The refinement review uses the same theme and prop factory.
const Decor = preload("res://scripts/decor/emerald_coast_decor.gd")
const SWATCHES := "res://experiments/emerald_coast_texture_choices/swatches/"
const REFINED := "res://experiments/emerald_coast_texture_refined/swatches/"
static var _art := {}
var _decor: RefCounted
var _deck: Material
var _guard: Material
var _rock: StandardMaterial3D
var _water: Material
var _sand: Material
var _sky: Sky

func _init() -> void:
 theme_id = "emerald_coast"
 display_name = "Emerald Coast"
 edge_trim_color = Color("518e91")
 floor_material = surface("1A",Vector2(2.55,2.1))
 top_material = surface("5A",Vector2(1.40,1.40))
 top_material.set_shader_parameter("texture_tint", Color("cbffec"))
 floor_border_width = 6
 top_border_width = 3.5
 floor_border_material = border("2B")
 top_border_material = border("6B")
 _deck = surface("7A",Vector2(.96,1.20),false)
 _deck.set_meta("surface_distance_uv",true)
 _guard = border("8A")
 _guard.set_meta("route_strip_uv",true)
 side_material = ShaderMaterial.new()
 side_material.shader = preload("res://scripts/themes/terrain_facade.gdshader")
 side_material.set_shader_parameter("surface_texture",texture("3A"))
 side_material.set_shader_parameter("repeat_size",Vector2(2.6,1.30))
 side_material.set_shader_parameter("fringe_texture",texture("4A"))
 side_material.set_shader_parameter("show_fringe",true)
 side_material.set_shader_parameter("turf_height",TablePresentation.RAIL_HEIGHT+TablePresentation.RAIL_CAP_HEIGHT)
 cliff_material = side_material.duplicate()
 cliff_material.set_shader_parameter("show_fringe",false)
 _rock = prop_finish("3A",true)
 _rock.uv1_scale = Vector3(.50,1.0,.50)
 _sand = prop_finish("1A",true)
 _decor = Decor.new({"rock":_rock,"grass":prop_finish("5A",true),"deck":prop_finish("7A"),
  "hut":prop_finish("9B"),"frond":prop_finish("11A")})
 _water = surface("10A",Vector2(4.8,2.8))
 for binding: Array in [[_water, "coast_water"], [floor_material, "coast_sand"]]:
  binding[0].set_shader_parameter("texture_tint", Color("bef4ff") if binding[0] == _water else Color("fff0d4"))
  Atmosphere.tag(binding[0], "texture_tint", binding[1], "tint", {"shader":true})
 Atmosphere.color(_sand, "coast_sand", "tint")
 for finish: String in ["rock", "hut", "ivory", "wood", "white"]:
  Atmosphere.color(_decor.finishes[finish], "coast_structures", "tint")
 Atmosphere.foliage(_decor.finishes.frond)
 var sky_material := _shader_material("shader_type sky;
 uniform sampler2D panorama : source_color, filter_linear, repeat_enable;
 uniform vec4 panorama_tint : source_color = vec4(1.0);
 void sky() { COLOR = texture(panorama,vec2(SKY_COORDS.x*3.0,clamp(.905-EYEDIR.y*.92,.002,.998))).rgb * panorama_tint.rgb; }")
 sky_material.set_shader_parameter("panorama",texture("12A"))
 sky_material.set_shader_parameter("panorama_tint", Color.WHITE)
 Atmosphere.tag(sky_material, "panorama_tint", "coast_sky", "tint", {"shader":true})
 _sky = Sky.new()
 _sky.sky_material = sky_material

func texture(id: String) -> Texture2D:
 var path := (REFINED if "--coast-refined" in OS.get_cmdline_user_args() else SWATCHES)+id+".png"
 if not _art.has(path):
  if OS.has_feature("editor"):
   var img := Image.load_from_file(ProjectSettings.globalize_path(path))
   img.generate_mipmaps()
   _art[path] = ImageTexture.create_from_image(img)
  else: _art[path] = load(path)
 return _art[path]

func surface(id: String, size: Vector2, world := true) -> ShaderMaterial:
 var m := ShaderMaterial.new()
 m.shader = preload("res://scripts/themes/texture_surface.gdshader")
 m.set_shader_parameter("surface_texture",texture(id))
 m.set_shader_parameter("repeat_size",size)
 m.set_shader_parameter("world_mapping",world)
 return m

func border(id: String) -> ShaderMaterial:
 var m := ShaderMaterial.new()
 m.shader = preload("res://scripts/themes/terrain_border.gdshader")
 m.set_shader_parameter("border_texture",texture(id))
 return m

func prop_finish(id: String, projected := false) -> StandardMaterial3D:
 var m := StandardMaterial3D.new()
 m.albedo_texture = texture(id)
 m.uv1_triplanar = projected
 m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 m.roughness = .95
 m.cull_mode = BaseMaterial3D.CULL_DISABLED
 return m

func create_decor(_p: Node3D) -> RefCounted:
 return _decor

func configure_environment(p: Node3D) -> void:
 for child: Node in p.get_children():
  if child is WorldEnvironment:
   var world: Environment = child.environment
   world.background_mode = Environment.BG_SKY
   world.sky = _sky
   world.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
   world.ambient_light_color = Color("d3eeff")
   world.ambient_light_energy = .30
   world.tonemap_mode = Environment.TONE_MAPPER_LINEAR
   world.glow_enabled = false
  elif child is DirectionalLight3D:
   child.rotation_degrees = Vector3(-55,-38,0)
   child.light_color = Color("fff2cf")
   child.light_energy = .78
   child.shadow_normal_bias = 2.0

func ramp_materials() -> Dictionary:
 return {"deck":_deck,"edge":_guard,"border":_guard,"fascia":_guard,
  "support":_decor.finishes.wood,"accent":_decor.finishes.teal}

func terrain_track_style() -> Dictionary:
 return {"profile":&"sea_arch","track":_deck,"wall":_rock,"crown":top_material,
  "trim":_guard,"ramp_trim":_guard,"ramp_wall":side_material,"support":_decor.finishes.wood}

func attach(parent: Node3D, id: String, at: Vector3, size: float, yaw := 0.0) -> Node3D:
 var prop: Node3D = _decor.build_variant(id)
 parent.add_child(prop)
 prop.position = at
 prop.scale = Vector3.ONE*size
 prop.rotation.y = yaw
 return prop

func sandbar(group: Node3D, sx: float, sz: float) -> void:
 # Offset successive beach contours to make a sheltered shelf and an exposed point.
 var radii := [1.16,1.09,.99,.84]
 var levels := [.015,.025,.071,.15]
 var colors := [Color("4fb8b8"),Color("b7e0ce"),Color("dac5a0"),Color("f2e1bc")]
 var strips: Array[SurfaceTool] = []
 for k in 4: strips.append(_decor.artist_surface())
 for i in 16:
  var edges: Array = []
  for j: int in [i,i+1]:
   var a := j*TAU/16.0
   var r := 1.0+.12*sin(a*3.0+.67)+.06*cos(a*5.0)
   var edge: Array[Vector3] = []
   for k in 4:
    edge.append(Vector3((cos(a)*r*radii[k]+.045*k)*sx,levels[k],sin(a)*r*radii[k]*sz))
   edges.append(edge)
  for k in 3: _decor.quad(strips[k],edges[0][k],edges[1][k],edges[1][k+1],edges[0][k+1],Vector3.UP)
  _decor.triangle(strips[3],edges[0][3],edges[1][3],Vector3(0,.20,0),Vector3.UP)
 for k in 4:
  var part := MeshInstance3D.new()
  part.mesh = strips[k].commit()
  part.material_override = _sand if k==3 else material(colors[k])
  group.add_child(part)

func build_edges(p: Node3D) -> void:
 var layout := scenery_layout(p)
 var boardwalk := Node3D.new()
 boardwalk.name = "ResortJetty"
 p.scenery_root.add_child(boardwalk)
 attach(boardwalk,"jetty",Vector3.ZERO,1.0,PI*.5)
 attach(boardwalk,"beach_hut",Vector3(0,.40,-.78),.67,-.34)
 attach(boardwalk,"orca",Vector3(1.35,-.61,.70),.98,-.42)
 var wake: SurfaceTool = _decor.artist_surface()
 for ring in 2:
  for step in 22:
   if (step+ring*4)%11 in [4,5,9]: continue
   var corners: Array[Vector3] = []
   for j: int in [step,step+1]:
    var angle := TAU*j/22.0
    var radius := .49+.19*ring+.035*sin(angle*3.0)
    for delta: float in [0,.028]:
     corners.append(Vector3(.68+cos(angle)*(radius+delta),-.75,.44+sin(angle)*(radius+delta)*.63))
   _decor.quad(wake,corners[0],corners[1],corners[3],corners[2],Vector3.UP)
 _decor.piece(boardwalk,wake.commit(),"ivory")
 if not layout.place_group(p,boardwalk,1,.73,14.0,-.65): boardwalk.free()
 var point := Node3D.new()
 point.name = "PalmCove"
 p.scenery_root.add_child(point)
 sandbar(point,1.62,1.22)
 attach(point,"sea_arch",Vector3(-.12,.11,-.16),.78,.39)
 attach(point,"palm",Vector3(-.63,1.32,-.12),.59,.55)
 attach(point,"sunshade",Vector3(.74,.17,.29),.62)
 if not layout.place_group(p,point,-1,.38,24.0,-1.42): point.free()
 p.scenery_group_count = layout.occupied.size()

func build_background(p: Node3D) -> void:
 var center: Vector3 = p.map_point(p.table_bounds.get_center())
 var sea := PlaneMesh.new()
 sea.size = Vector2(240,240)
 var water: MeshInstance3D = p.mesh_node(sea,_water,center+Vector3.DOWN*1.42,p.scenery_root)
 water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var half_width: float = p.table_bounds.size.x*p.SCALE*.5
 var shoal_count := ceili(maxf(p.table_bounds.size.y*p.SCALE,72.0)/10.5)
 for index in shoal_count*2:
  var i: int = [0,2,1,0,2,1,2,0,1,2,0,1,2,1][index%14]
  var side := -1 if index%2==0 else 1
  var row := index/2
  var along := (row-(shoal_count-1)*0.5)*10.5+(2.5 if side>0 else -2.5)
  var key := Node3D.new()
  key.name = "OffshoreShoal%d"%index
  p.scenery_root.add_child(key)
  key.position=center+Vector3(side*(half_width+3.1+i*.86),-1.42,along+1.6*sin(row*1.73))
  key.rotation.y=.37+i*1.74+.28*sin(index*1.53)
  sandbar(key,2.15+i*.43,.92+i*.17)
  if i==1:
   attach(key,"sea_arch",Vector3(-.45,.10,0),1.01)
   attach(key,"palm",Vector3(1.22,.14,-.2),.48,-1.34)
  elif i==0:
   attach(key,"palm",Vector3(.24,.17,0),.85)
   if row%3 == 0: attach(key,"beach_hut",Vector3(-.82,.15,.13),.79,.21)
   else: attach(key,"palm",Vector3(-.52,.17,.09),.60,2.2)
  else:
   attach(key,"sunshade",Vector3(.2,.19,0),.75)
   attach(key,"surfboards",Vector3(-.48,.18,0),.68)
