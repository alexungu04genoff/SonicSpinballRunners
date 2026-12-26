extends RefCounted
## Staging for the side camera only. All positions are in the live Act's 3D space.
## Z runs along the shore. Keep the centre of the fishing sightline open.
const Presentation = preload("res://scripts/themes/themed_presentation.gd")

static func build(p: Presentation) -> void:
 var root := p.scenery_root
 var theme := p.theme_definition
 var backdrop := Node3D.new()
 backdrop.name = "Skyline"
 backdrop.set_meta("atmosphere_scenery", "far")
 root.add_child(backdrop)
 # A tall foreground prop at the fishing ledge can cut through the rod.
 # Scale the closest accents down, leaving their planted feet fixed.
 if theme.theme_id != "green_hill":
  for prop: Node3D in p.decor_root.get_children():
   if prop.position.z > 21.7 and prop.position.z < 22.25 and prop.position.x < 2.5:
    prop.scale *= 0.48
 match theme.theme_id:
  "green_hill", "emerald_coast":
   _islands(root, backdrop, theme.theme_id == "green_hill")
  "rooftop_run":
   # Keep the near canal roofs below the fishing line in the close-up.
   for block in root.get_children():
    if block is Node3D and block != backdrop: block.position.y -= 1.15
   _rooftops(theme, backdrop)
  "ice_cap":
   var ridges := root.get_node("TwilightGlacier/LayeredGlacierRanges") as Node3D
   ridges.position += Vector3(-2.2, 1.1, 0)
   _copy(ridges, backdrop, Vector3(-32, 4.4, 4.0), Vector3(1.0, 1.28, 1.4))
  "egg_fleet":
   var fleet := root.get_node("DistantEggFleet")
   var banks := fleet.get_node("CloudBanks") as Node3D
   _copy(banks, backdrop, Vector3(-68, 10.1, 20), Vector3(0.95, 1.0, 1.0))
   for child in fleet.get_children():
    if str(child.name).begins_with("Fleet_Port"):
     child.position += Vector3(-3.5, 2.45, 0)
   for i in 6:
    var ship: Node3D = theme._decor.build_variant("carrier_ship" if i in [1, 4] else "escort_ship", true)
    backdrop.add_child(ship)
    ship.position = Vector3(-17.0 - i % 3 * 3.0, [0.2, 2.0, -0.75, 1.2, 2.35, 0.6][i], -7 + i * 9)
    ship.rotation = Vector3(0, -0.28 + i * 0.12, sin(i * 1.8) * 0.16)
  "casino_night":
   var street := root.get_node("CasinoEntertainmentDistrict") as Node3D
   street.position += Vector3(-3, 1.4, 0)
   _copy(street, backdrop, Vector3(-28, 2.45, -1), Vector3(1, 1.4, 1.2))
  "aquarium_park":
   var park := root.get_node("AquariumPark") as Node3D
   park.position += Vector3(-3.5, 1.7, 0)
   var terraces := park.get_node("TerracesAndPavilions") as Node3D
   _copy(terraces, backdrop, Vector3(-27, 2.75, 4), Vector3(1, 1.26, 1.34))
  "stardust_speedway":
   root.get_node("OrganDistrict").position += Vector3(-3.0, 2.1, 0)
   _landmarks(p, backdrop, -16.0, -2.35, ["organ_spire", "tower", "octave_gantry", "tower"])
  "meridian_garden":
   root.get_node("MeridianObservatoryPark").position += Vector3(-26, 2.7, 0)
   _landmarks(p, backdrop, -15.0, -2.55, ["water_clock", "root_pillar", "sighting_arch", "garden_terrace"])
  "prism_foundry":
   root.get_node("CoolingCanalDistrict").position += Vector3(-28, 1.15, 0)
   _landmarks(p, backdrop, -16.0, -2.1, ["glasshouse", "annealing_tower", "furnace", "crucible_hoist"])
  "amber_archive":
   root.get_node("ArchiveExcavation").position += Vector3(-32, -0.5, 0)
   _landmarks(p, backdrop, -17.0, -2.47, ["amber_monolith", "rib_corridor", "archive_hall", "quarry_hoist"])
  "tapestry_heights":
   root.get_node("WeaversValley").position += Vector3(-18, 2.25, 0)
   for z in [2.0, 22.0, 35.0]:
    var mill: Node3D = theme._valley.local_terrace("sail_mill")
    backdrop.add_child(mill)
    mill.position = Vector3(-14.0, -0.25, z)
    mill.scale = Vector3.ONE * 1.4
    mill.rotation.y = 1.32
  "cryptic_castle":
   for name in ["CrypticCastleOuterCourt", "OuterWardGallery"]:
    var keep := root.get_node(name) as Node3D
    keep.position += Vector3(-17, 3.0, -3.0)
    if name == "CrypticCastleOuterCourt":
     _copy(keep, backdrop, Vector3(-16.5, -3.7, 6), Vector3.ONE * 1.6).rotation.y = 0.54
  "chaos_island":
   var caldera := root.get_node("CalderaArchipelago") as Node3D
   var volcano := caldera.get_node("SmokingCalderaAndAirborneViaduct") as Node3D
   var peak := _copy(volcano, backdrop, Vector3(-27, 0, 34), Vector3.ONE)
   peak.rotation.y = PI * 0.5
   caldera.position += Vector3(-2.0, 1.2, 0)
  "crazy_gadget":
   var station := root.get_node("OrbitalTestRange") as Node3D
   station.position += Vector3(-1.0, 1.35, 0)
   _copy(station, backdrop, Vector3(-37, 3.9, 23), Vector3.ONE).rotation.z = 0.10
  "crisis_city":
   var city := root.get_node("BurnedFinancialDistrict") as Node3D
   city.position += Vector3(-3.6, -0.9, 0)
   _landmarks(p, backdrop, -12.0, -6.2, ["fractured_office_tower", "severed_expressway", "ruined_transit_rotunda", "fractured_office_tower"])
 for mesh: GeometryInstance3D in backdrop.find_children("*", "GeometryInstance3D", true, false):
  mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static func _copy(source: Node3D, parent: Node3D, at: Vector3, size: Vector3) -> Node3D:
 var copy := source.duplicate(0) as Node3D
 parent.add_child(copy)
 copy.position = at
 copy.scale = size
 return copy

static func _islands(root: Node3D, row: Node3D, hill: bool) -> void:
 var islands: Array[Node3D] = []
 var level := -2.2 if hill else -1.42
 for child in root.get_children():
  if child is Node3D and is_equal_approx(child.position.y, level) and child.get_child_count() > 0:
   islands.append(child)
 if islands.is_empty(): return
 # Existing outcrops at two distances frame the open water behind the float.
 var reefs := [Vector3(-19, level, -7), Vector3(-13, level, 1), Vector3(-23, level, 6),
  Vector3(-10, level, 8), Vector3(-25, level, 23), Vector3(-14, level, 26),
  Vector3(-20, level, 34), Vector3(-10, level, 37), Vector3(-27, level, 44)]
 for i in reefs.size():
  var source := islands[[2, 0, 3, 4, 1, 5, 2, 3, 0][i] % islands.size()]
  var scale: float = [2.15, 1.42, 2.05, 0.94, 2.15, 1.73, 1.41, 1.2, 2.2][i]
  var island := _copy(source, row, reefs[i], Vector3.ONE * scale)
  island.rotation.y += i * 0.71

static func _landmarks(p: Presentation, row: Node3D, depth: float, base: float, motifs: Array) -> void:
 # Normalize the actual model silhouettes to the skyline. No stretch or new materials.
 for i in 7:
  var model: Node3D = p.decor_skin.factory.call(motifs[i % motifs.size()])
  row.add_child(model)
  var bounds := AABB()
  if model is MeshInstance3D: bounds = model.global_transform * model.get_aabb()
  for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
   var box: AABB = mesh.global_transform * mesh.get_aabb()
   bounds = bounds.merge(box) if bounds.has_volume() else box
  assert(bounds.has_volume(), "Missing scenery for " + str(motifs[i % motifs.size()]))
  var height: float = [1.50, 2.85, 0.85, 0.30, 2.65, 1.45, 3.20][i] - base
  var factor := minf(height / maxf(0.1, bounds.size.y), 7.6 / maxf(0.1, maxf(bounds.size.x, bounds.size.z)))
  model.scale *= factor
  model.rotation.y += PI * 0.5 + 0.38 * sin(i * 1.8)
  model.position = Vector3(depth - (i % 3) * 2.5, base - bounds.position.y * factor, -8 + 8.5 * i)

static func _rooftops(zone: RefCounted, city: Node3D) -> void:
 var kit = zone._library
 var rng := RandomNumberGenerator.new()
 rng.seed = 160
 # The native district faces down the table. These façades face across it.
 for row in 3:
  for i in 19:
   var z := -10.0 + i * 3.25 + 1.5 * (row % 2) + rng.randf_range(-0.2, 0.2)
   var x := -12.8 - 3.65 * row + rng.randf_range(-0.35, 0.35)
   var h := rng.randf_range(3.2, 5.3) + row * 0.54
   if absf(z - 13.0) < 4.5: h -= 1.2
   zone._house(city, Vector3(x, zone.STREET_LEVEL, z), Vector3(rng.randf_range(2.15, 2.8), h, 2.4), i + row)
   city.get_child(-1).rotation.y = PI * 0.5 + rng.randf_range(-0.22, 0.22)
   if row == 1 and i in [3, 10, 14]:
    var tower: Node3D = kit.build_variant("clock_tower", false)
    city.add_child(tower)
    tower.rotation.y = PI * 0.5
    tower.position = Vector3(x, zone.STREET_LEVEL + h - 0.25, z)
 for i in 13:
  var hill: MeshInstance3D = kit.piece(city, "sphere", "shutter", Vector3(-30, -3.0, -14 + i * 5.4), Vector3(4.0, 5.3 + 1.65 * cos(i * 2.2), 5.7))
  hill.rotation.x = sin(i * 1.65) * 0.3
  hill.material_override = zone._haze_material(Color("5780a0"))
 for entry in [[-13, 2.45, 4, 0.52, 1], [-20, 3.2, 9.5, 0.38, 0], [-9, 1.85, 18.5, 0.38, 2], [-15, 2.9, 26.0, 0.6, 1], [-19, 2.2, 33, 0.44, 0]]:
  kit.balloon(city, Vector3(entry[0], entry[1], entry[2]), entry[3], entry[4])
 zone._batch_city(city)
