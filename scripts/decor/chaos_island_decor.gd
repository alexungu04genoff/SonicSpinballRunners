extends "res://scripts/decor/decor_skin.gd"
## Scale 1 is one authored cell. All three placement hints share the role order.
const Stone := preload("res://scripts/decor/chaos_island_mesh.gd")
const SLOTS := {
 "small": ["broken_vault_key", "fumarole_bud", "cipher_shard"],
 "medium": ["sulfur_chimneys", "capped_waystone", "rail_anchors", "cycloop_seal"],
 "large": ["basalt_organ", "corkscrew_platform", "fallen_bridge_ribs"],
 "landmark": ["red_eye_vault", "fractured_gateway", "hot_spring_terrace"]}
const COLORS := {
 "ash":"615966", "basalt":"454152", "strata":"726876", "obsidian":"302e40",
 "stone":"99968e", "light_stone":"bcb9a9", "weathered":"78796f", "cut":"4a4b50",
 "ceramic":"333247", "metal":"545462", "silver":"9b9ba8", "signal":"dc436e",
 "core":"ffb3af", "circuit":"62c9d1", "sulfur":"b7ae52", "chalk":"d2c890",
 "spring_deep":"447e82", "water":"72a9a0", "sinter":"ded2b1", "lava":"ee6e33", "fire":"ffb74c",
 "smoke":"aca8b6", "plume_light":"c8c0be", "sea":"67798c", "range":"686977"}
const TINT_GROUPS := {
 "basalt_tint":["ash","basalt","strata","obsidian"], "masonry_tint":["stone","light_stone","weathered","cut"],
 "sulfur_tint":["sulfur","sinter"], "spring_tint":["water","spring_deep"]}
const SIGNAL_COLORS := {"signal":"vault_tint", "core":"vault_core", "circuit":"circuit_color",
 "lava":"magma_tint", "fire":"magma_core", "range":"range_color", "chalk":"mineral_tip"}
const Atmosphere := preload("res://scripts/themes/theme_atmosphere.gd")
var finishes := {}
var meshes := {}

func _init() -> void:
 skin_id = "chaos_island"
 for tier: String in SLOTS:
  pools[tier] = {"surface":SLOTS[tier], "edge":SLOTS[tier], "either":SLOTS[tier]}
 factory = model
 var patina := load("res://assets/textures/chaos_island/weathered_stone.png") as Texture2D
 for key: String in COLORS:
  var mat := StandardMaterial3D.new()
  mat.resource_name = "Chaos Island " + key.capitalize()
  mat.albedo_color = Color(COLORS[key])
  mat.roughness = .88
  if key in ["basalt","ash","strata","stone","weathered","light_stone","chalk","sulfur","range"]:
   mat.albedo_texture = patina
   mat.uv1_triplanar = true
   mat.uv1_scale = Vector3.ONE*1.35
   mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  if key in ["ceramic","metal","silver"]:
   mat.metallic = .35
   mat.roughness = .51
  if key in ["water","spring_deep"]: mat.roughness = .34
  if key in ["signal","core","circuit","lava","fire"]:
   mat.emission_enabled = true
   mat.emission = mat.albedo_color
   mat.emission_energy_multiplier = .70 if key in ["signal","circuit"] else 1.18
  finishes[key] = mat
 for key: String in ["sea","smoke","plume_light"]:
  var haze := ShaderMaterial.new()
  haze.resource_name = "Chaos Island "+key.capitalize()
  haze.shader = preload("res://scripts/themes/chaos_island_haze.gdshader")
  if key!="sea":
   haze.set_shader_parameter("plume",true)
   haze.set_shader_parameter("shadow_tint",Color("8d899b"))
   haze.set_shader_parameter("light_tint",Color("ddd4ce"))
  finishes[key] = haze
 for control: String in TINT_GROUPS:
  for key: String in TINT_GROUPS[control]:
   Atmosphere.color(finishes[key],control,"tint")
 for key: String in SIGNAL_COLORS:
  Atmosphere.color(finishes[key],SIGNAL_COLORS[key])
 for key: String in ["basalt","ash"]:
  var slope: StandardMaterial3D = finishes[key].duplicate()
  slope.resource_name = "Chaos Island cone "+key
  Atmosphere.color(slope,"cone_tint","tint")
  finishes["cone_"+key] = slope
 for key: String in ["sea","smoke","plume_light"]:
  var haze: ShaderMaterial = finishes[key]
  if key=="sea":
   haze.set_shader_parameter("shadow_tint",Color(.53,.57,.65))
   haze.set_shader_parameter("light_tint",Color(.76,.77,.79))
  Atmosphere.tag(haze,"shadow_tint","sea_shadow" if key=="sea" else "plume_shadow","direct",{"shader":true})
  Atmosphere.tag(haze,"light_tint","sea_highlight" if key=="sea" else "plume_light","direct",{"shader":true})

func model(id: String) -> MeshInstance3D:
 if not meshes.has(id):
  var b := Stone.new(finishes)
  match id:
   "broken_vault_key": _vault_key(b)
   "fumarole_bud": _vent(b)
   "cipher_shard": _shard(b)
   "sulfur_chimneys": chimneys(b,Vector3.ZERO,1.)
   "capped_waystone": pillar(b,Vector3.ZERO,.76)
   "rail_anchors": _anchors(b)
   "cycloop_seal": _seal(b)
   "basalt_organ": organ(b,Vector3.ZERO,1.)
   "corkscrew_platform": _screw(b)
   "fallen_bridge_ribs": ribs(b,Vector3.ZERO,1.)
   "red_eye_vault": _vault(b)
   "fractured_gateway": _gateway(b)
   "hot_spring_terrace": _terrace(b)
   _: return null
  meshes[id] = b.finish(id)
 var piece := MeshInstance3D.new()
 piece.name = id.to_pascal_case()
 piece.mesh = meshes[id]
 return piece

func _vault_key(b: Stone) -> void:
 b.block("basalt",Vector3(.026,.034,0),Vector3(.36,.068,.23),Basis(Vector3.UP,-.22))
 var socket := Vector3(-.085,.15,-.012)
 var plane := Basis(Vector3.RIGHT,-.41)*Basis(Vector3.BACK,-.33)
 b.band("silver",socket,.103,.057,.044,plane,8)
 # Inlay the circuit on the solid rim without filling the key's opening.
 var inset := socket+plane.z*.024
 for i in 8:
  var a := plane*Vector3(cos(i*PI*.25),sin(i*PI*.25),0)
  var c := plane*Vector3(cos((i+1)*PI*.25),sin((i+1)*PI*.25),0)
  b.face("circuit",inset+a*.078,inset+c*.078,inset+c*.062,inset+a*.062,plane.z)
 var end := socket+plane*Vector3(.257,0,0)
 b.beam("metal",socket+plane.x*.083,end,.044,.055)
 for offset: float in [.175,.232]:
  var notch := socket+plane.x*offset
  b.beam("silver",notch,notch-plane.y*.060,.036,.048)

func _vent(b: Stone) -> void:
 b.cylinder("basalt",Vector3.ZERO,Vector3.UP*.085,.196,.163,7,.80)
 b.cylinder("strata",Vector3.UP*.085,Vector3(.024,.18,0),.163,.098,7,.80)
 b.band("lava",Vector3(.024,.18,0),.084,.055,.016,Basis(Vector3.RIGHT,PI*.5),9)
 b.cylinder("obsidian",Vector3(.024,.176,0),Vector3(.024,.181,0),.054,.054,8)
 # A low basalt lip on the windward side leaves the hot opening exposed.
 b.cylinder("basalt",Vector3(-.128,0,.048),Vector3(-.103,.122,.042),.075,.055,5,.79)
 b.cylinder("sulfur",Vector3(-.103,.119,.042),Vector3(-.076,.204,.044),.053,.016,5,.79)

func _shard(b: Stone) -> void:
 b.block("weathered",Vector3.UP*.032,Vector3(.35,.064,.26))
 var tilt := Basis(Vector3.BACK,-.28)
 b.block("ceramic",Vector3(0,.17,0),Vector3(.12,.29,.12),tilt)
 b.block("stone",Vector3(-.059,.15,0),Vector3(.055,.20,.14),tilt)
 var mark := Vector3(0,.17,.063)
 for rect: Rect2 in [Rect2(.005,-.028,.025,.12), Rect2(.030,.068,.032,.024)]:
  var a := mark+tilt.x*rect.position.x+tilt.y*rect.position.y
  var u := tilt.x*rect.size.x
  var v := tilt.y*rect.size.y
  b.face("circuit",a,a+u,a+u+v,a+v,tilt.z)
 var corner := mark+tilt.x*.062+tilt.y*.068
 b.face("circuit",corner,corner+tilt.y*.024,corner+tilt.y*.024-tilt.z*.126,corner-tilt.z*.126,tilt.x)
 var splinter := Basis(Vector3.BACK,.47)
 b.block("ceramic",Vector3(-.122,.094,.035),Vector3(.052,.13,.062),splinter)

func chimneys(b: Stone, at: Vector3, size: float) -> void:
 for chimney: Vector3 in [Vector3(-.14,.50,.02),Vector3(.054,.65,-.07),Vector3(.19,.28,.092),Vector3(-.012,.23,.14)]:
  var base := at+Vector3(chimney.x,0,chimney.z)*size
  var h := chimney.y*size
  var bend := base+Vector3(chimney.x*.20*size,h*.65,0)
  b.cylinder("sulfur",base,bend,h*.27,h*.17,6,.83)
  var lip := base+Vector3(-.027*size,h,0)
  b.cylinder("chalk",bend,lip,h*.17,h*.081,6,.83)
  b.cylinder("obsidian",lip,lip+Vector3.UP*h*.009,h*.056,h*.056,6,.83)

func pillar(b: Stone, at: Vector3, height: float) -> void:
 b.block("weathered",at+Vector3.UP*.10*height,Vector3(.54,.20,.46)*height)
 b.block("stone",at+Vector3.UP*.51*height,Vector3(.35,.66,.33)*height)
 b.block("light_stone",at+Vector3.UP*.90*height,Vector3(.56,.20,.42)*height)
 b.block("cut",at+Vector3.UP*.763*height,Vector3(.42,.047,.39)*height)
 b.block("weathered",at+Vector3.UP*.808*height,Vector3(.48,.068,.40)*height)
 for s: int in [-1,1]:
  b.beam("cut",at+Vector3(-.08,.24,s*.16)*height,at+Vector3(.07,.41,s*.16)*height,.042*height,.029*height)
  b.beam("cut",at+Vector3(.07,.41,s*.16)*height,at+Vector3(.07,.78,s*.16)*height,.04*height,.028*height)

func _anchors(b: Stone) -> void:
 for s: int in [-1,1]:
  b.block("stone",Vector3(s*.28,.058,0),Vector3(.20,.116,.22))
  b.block("metal",Vector3(s*.28,.21,0),Vector3(.11,.23,.115))
  b.block("silver",Vector3(s*.28,.325,0),Vector3(.15,.06,.14))
  b.beam("ceramic",Vector3(s*.28,.31,0),Vector3(s*.13,.245,0),.042,.055)
  b.beam("ceramic",Vector3(s*.13,.245,0),Vector3(0,.23,0),.042,.055)

func _seal(b: Stone) -> void:
 var flat := Basis(Vector3.RIGHT,PI*.5)
 b.cylinder("weathered",Vector3.ZERO,Vector3.UP*.102,.35,.29,8)
 b.band("ceramic",Vector3.UP*.114,.26,.15,.035,flat,8)
 b.band("circuit",Vector3.UP*.14,.16,.135,.022,flat,8)
 b.block("stone",Vector3(-.11,.22,-.13),Vector3(.11,.24,.14),Basis(Vector3.BACK,.13))

func organ(b: Stone, at: Vector3, size: float) -> void:
 var columns := [Vector3(-.34,.62,.06),Vector3(-.20,1.08,-.13),Vector3(.035,1.30,-.11),
  Vector3(.25,.91,-.06),Vector3(.36,.61,.09),Vector3(.12,.52,.19),Vector3(-.19,.40,.22)]
 for i in columns.size():
  var c: Vector3 = columns[i]
  var foot := at+Vector3(c.x,0,c.z)*size
  var tip := foot+Vector3(c.x*.20,c.y,-.06)*size
  var radius := (.14+.022*(i%3))*size
  b.cylinder("basalt" if i%2==0 else "strata",foot,tip,radius,radius*.79,6,1.,.20)
  if i in [1,4]:
   b.beam("lava",foot+Vector3(0,.04*size,radius*.87),foot+Vector3(.015*size,c.y*.55*size,radius*.77),.032*size,.019*size)

func _screw(b: Stone) -> void:
 b.cylinder("basalt",Vector3.ZERO,Vector3.UP*.20,.40,.24,8,.80)
 b.cylinder("metal",Vector3.UP*.18,Vector3.UP*1.04,.066,.072,6)
 for i in 18:
  var ends := PackedVector3Array()
  for j in [i,i+1]:
   var t := float(j)/18.
   var a := TAU*1.55*t
   ends.append(Vector3(cos(a)*(.085+.33*t),.23+.82*t,sin(a)*(.085+.33*t)))
  b.cylinder("metal",ends[0],ends[1],.061,.061,4,.83,PI*.25)
  var lip := PackedVector3Array()
  for p: Vector3 in ends:
   lip.append(p+Vector3(p.x,0,p.z).normalized()*.029+Vector3.UP*.031)
  b.cylinder("light_stone",lip[0],lip[1],.024,.024,4,1.,PI*.25)
 # The last turn levels off into a broken landing with a gap at the front.
 var last := Vector3(-.395,1.05,-.128)
 for i in range(1,11):
  var a := TAU*(1.55+i/16.0)
  var end := Vector3(.394*cos(a),1.05+i*.009,.394*sin(a))
  b.cylinder("ceramic",last,end,.086,.086,4,1.,PI*.25)
  b.cylinder("silver",last+Vector3.UP*.059,end+Vector3.UP*.059,.030,.030,4,1.,PI*.25)
  last = end
 b.block("light_stone",last,Vector3(.155,.14,.12),Basis(Vector3.UP,-.48),.61)

func ribs(b: Stone, at: Vector3, size: float) -> void:
 b.block("weathered",at+Vector3.UP*.08*size,Vector3(1.20,.16,.75)*size)
 for i in 3:
  var x := -.39+float(i)*.38
  var h: float = [1.01,.85,.58][i]
  for s: int in [-1,1]:
   var foot := at+Vector3(x,.13,s*.32)*size
   var crown := at+Vector3(x+.14,h,s*.18)*size
   b.beam("light_stone",foot,crown,.14*size,.14*size)
   b.beam("ceramic",foot+Vector3(-.054,0,0)*size,crown+Vector3(-.054,.14,0)*size,.048*size,.07*size)
  b.beam("stone",at+Vector3(x+.14,h-.10,-.18)*size,at+Vector3(x+.14,h-.10,.18)*size,.13*size,.14*size)

func _vault(b: Stone) -> void:
 b.block("weathered",Vector3.UP*.083,Vector3(3,.166,.96))
 b.block("stone",Vector3.UP*.19,Vector3(1.83,.13,.78))
 for s: int in [-1,1]:
  pillar(b,Vector3(s*1.17,.15,0),.62)
  var foot := Vector3(s*.36,.24,0)
  b.beam("stone",foot,Vector3(s*.30,1.15,0),.31,.45)
  b.beam("light_stone",Vector3(s*.30,1.10,0),Vector3(s*.41,1.66,0),.21,.38)
  b.block("weathered",Vector3(s*.40,1.79,0),Vector3(.18,.29,.35))
  b.block("ceramic",Vector3(s*.38,1.96,0),Vector3(.09,.24,.18))
 b.block("cut",Vector3.UP*.79,Vector3(.30,1.14,.30))
 b.band("ceramic",Vector3.UP*1.58,.385,.276,.24)
 b.band("signal",Vector3.UP*1.58,.301,.270,.252)
 b.cylinder("core",Vector3(0,1.58,-.045),Vector3(0,1.58,.045),.069,.069,12)
 # Wrap the recess over the broken left cheek. A narrow, discontinuous
 # arc shows at the side without adding another eye to the vault.
 var arc := [Vector3(-.31,1.75,.137),Vector3(-.49,1.67,.184),Vector3(-.512,1.56,.082),
  Vector3(-.506,1.43,-.055),Vector3(-.445,1.35,-.17),Vector3(-.30,1.39,-.14)]
 for i in arc.size()-1:
  var a: Vector3 = arc[i]
  var c: Vector3 = arc[i+1]
  var offset := Vector3(-.05,0,.03 if i<2 else -.03)
  b.beam("ceramic",a,c,.095,.105)
  b.beam("signal",a+offset,c+offset,.031,.042)
 for s: int in [-1,1]:
  b.beam("signal",Vector3(.01,1.03,s*.155),Vector3(.16,1.23,s*.155),.038,.017)
  b.band("signal",Vector3(0,.96,s*.155),.086,.060,.022,Basis.IDENTITY,10)

func _gateway(b: Stone) -> void:
 b.block("weathered",Vector3.UP*.06,Vector3(2.98,.12,.96))
 for s: int in [-1,1]:
  var x := s*1.09
  b.block("stone",Vector3(x,.25,0),Vector3(.58,.29,.68))
  b.block("weathered",Vector3(x,.53,0),Vector3(.39,.43,.49))
  b.block("light_stone",Vector3(x-.045*s,.78,0),Vector3(.50,.18,.56))
  var knee := Vector3(s*.72,1.20,0)
  b.beam("stone",Vector3(x,.85,0),knee,.32,.46)
  var end := Vector3(s*(.055 if s<0 else .19),1.35,0)
  b.beam("light_stone",knee,end,.24,.44)
  b.beam("ceramic",Vector3(x+s*.11,.57,-.06),Vector3(x+s*.12,1.03,-.06),.091,.23)

func _terrace(b: Stone) -> void:
 var flat := Basis(Vector3.RIGHT,PI*.5)
 b.cylinder("basalt",Vector3.ZERO,Vector3.UP*.116,.80,.78,16)
 b.cylinder("sinter",Vector3.UP*.116,Vector3.UP*.163,.76,.70,16)
 b.cylinder("water",Vector3.UP*.161,Vector3.UP*.17,.65,.65,16)
 b.band("chalk",Vector3.UP*.172,.705,.64,.019,flat)
 b.cylinder("sulfur",Vector3(-.20,.17,-.11),Vector3(-.20,.23,-.11),.28,.25,9)
 chimneys(b,Vector3(-.20,.23,-.11),.95)
 b.cylinder("sinter",Vector3(.32,.17,.13),Vector3(.32,.20,.13),.17,.15,7)
 chimneys(b,Vector3(.31,.20,.13),.45)
