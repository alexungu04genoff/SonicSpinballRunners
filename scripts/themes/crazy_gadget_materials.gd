extends RefCounted
## Painted structural panels. All maps use the same chart, including slope stations.
const DIR := "res://assets/textures/crazy_gadget/"
const Surface := preload("res://scripts/themes/crazy_gadget_surface.gdshader")
const Palette := preload("res://scripts/themes/theme_atmosphere.gd")
const ENAMELS := {
 "red": "dc452f", "yellow": "f4b638", "blue": "416ad9", "green": "4ab467", "purple": "8850ac",
}
var finishes := {}
const PANELS := {
 "deck":"769788", "upper":"9db5a8", "sill":"77ab7c", "ledge":"cd5039",
 "bulkhead":"587868", "tread":"91aa99", "guard":"8dc49b",
}

func _init() -> void:
 for key: String in ENAMELS:
  var enamel := tile("module", 4)
  enamel.set_shader_parameter("enamel", Color(ENAMELS[key]))
  Palette.tag(enamel,"enamel","gadget_" + key,"direct",{"shader":true})
  enamel.set_shader_parameter("block_glow",0.0)
  Palette.tag(enamel,"block_glow","gadget_block_glow","direct",{"shader":true})
  finishes[key] = enamel
 finishes["gravity"] = tile("module",4)
 finishes.gravity.set_shader_parameter("enamel",Color(ENAMELS.red))
 Palette.tag(finishes.gravity,"enamel","gadget_gravity","direct",{"shader":true})
 finishes["shell"] = tile("upper", 4)
 Palette.tag(finishes.shell,"enamel","gadget_shell","tint",{"shader":true})
 for pair: Array in [["alloy","a9bbb0"],["graphite","30453a"],["ceramic","d6dfcd"],
                     ["green_field","69de77"],["core","b8ffbd"],["signal","ff6944"],["hull","536f61"]]:
  var m := StandardMaterial3D.new()
  m.albedo_color = Color(pair[1])
  m.roughness = .68
  if pair[0] == "alloy": m.metallic = .48
  if pair[0] in ["core","green_field","signal"]:
   m.emission_enabled = true
   m.emission = m.albedo_color
   m.emission_energy_multiplier = .38 if pair[0] == "core" else .23
  if pair[0] in ["core","green_field"]:
   Palette.color(m,"gadget_field","direct")
   Palette.tag(m,"emission","gadget_field_light","direct")
  if pair[0] == "alloy": Palette.color(m,"gadget_shell","tint")
  if pair[0] == "hull": Palette.color(m,"gadget_station","direct")
  finishes[pair[0]] = m
 # Cartridges and well cores have their own editable lamp circuit.
 for pair: Array in [["cell","green_field"],["cell_core","core"]]:
  var lamp: StandardMaterial3D = finishes[pair[1]].duplicate()
  Palette.color(lamp,"gadget_cell","direct")
  Palette.tag(lamp,"emission","gadget_cell_light","direct")
  finishes[pair[0]] = lamp

func tile(id: String, chart: int, period := Vector2.ONE) -> ShaderMaterial:
 var m := ShaderMaterial.new()
 m.resource_name = "Crazy Gadget " + id
 m.shader = Surface
 m.set_meta("preserve_baked_normal",true)
 m.set_shader_parameter("albedo_texture",load(DIR + id + ".png"))
 m.set_shader_parameter("relief_normal",load(DIR + id + "_normal.png"))
 m.set_shader_parameter("response_texture",load(DIR + id + "_response.png"))
 m.set_shader_parameter("relief_strength",.32 if chart == 0 else .58)
 m.set_shader_parameter("period",period)
 m.set_shader_parameter("chart",chart)
 m.set_shader_parameter("enamel",Color.WHITE)
 m.set_shader_parameter("emission_scale",1.0)
 if PANELS.has(id) and chart != 4:
  var paint := Color(PANELS[id])
  m.set_shader_parameter("panel_reference",paint)
  m.set_shader_parameter("panel_color",paint)
  Palette.tag(m,"panel_color","gadget_" + id,"direct",{"shader":true})
  if id in ["bulkhead","tread"]:
   var insert := Color("b9402a") if id == "tread" else Color("b7462a")
   m.set_shader_parameter("red_inserts",true)
   m.set_shader_parameter("insert_reference",insert)
   m.set_shader_parameter("insert_color",insert)
   Palette.tag(m,"insert_color","gadget_inserts","direct",{"shader":true})
 return m
