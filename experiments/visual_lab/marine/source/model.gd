extends "res://experiments/visual_lab/marine/source/face.gd"
## Joint units are tenths of a studio unit. Hands and shoes keep their volume.
const HIP := .433
const THIGH := 1.07
const SHIN := 1.24
const ANKLE := 1.086
const SLEEVE := 1.336
const WRIST := 1.287
const SECTION := .81
const STRIPES := 6

var hips: Node3D
var chest: Node3D
var tail: Array[Node3D] = []
var ties: Array[Node3D] = []
var tips: Array[Node3D] = []
var thighs: Array[Node3D] = []
var knees: Array[Node3D] = []
var shoes: Array[Node3D] = []
var arms: Array[Node3D] = []
var elbows: Array[Node3D] = []
var hands: Array[Node3D] = []
var gloves := preload("res://experiments/visual_lab/marine/source/gloves.gd").new()

func build(root: Node3D) -> void:
 loft([[-.322,.14,.208],[-.265,.497,.412],[-.15,.693,.537],
     [.14,.717,.54],[.441,.531,.404]],[SHORTS],14)
 hips = finish(root,"Hips")
 # Flaring hem and folded collar.
 loft([[-.175,.974,.744],[-.105,.999,.767],[-.042,.966,.743],[.45,.771,.595],
     [.83,.661,.505],[1.115,.632,.519],[1.186,.689,.583],[1.363,.673,.563],
     [1.462,.574,.51],[1.476,.399,.348],[1.695,.32,.324]],
     [LEAF,LIME,LIME,LIME,LIME,MILK,WHITE,MILK,MILK,FUR],15)
 chest = finish(hips,"Spine1",Vector3(0,.307,0))
 # Seat the skull inside the collar, even with the forward lean on a boost.
 make_head(chest,Vector3(0,3.25,-.064))
 for i in 2:
  var s := i*2-1
  var suffix := "R" if i==0 else "L"
  _tuft(s,suffix)
  _sneaker(s,suffix)
  _arm_mesh(s,suffix)
 _tail()
 make_props()

func _tuft(s: int, suffix: String) -> void:
 oval(Vector3.ZERO,Vector3(.279,.336,.292),COCOA)
 var axes := Basis(FRONT,.41*s)
 loft([[-.22,.338,.331],[-.175,.423,.409],[.073,.416,.403],[.155,.346,.34]],
     [GOLD,SUN,Color("ffef77")],12,Vector3(.021*s,-.133,0),axes)
 sweep([Vector3.ZERO,Vector3(.171*s,-.336,0),Vector3(.303*s,-.653,.015),
     Vector3(.481*s,-1.03,.026),Vector3(.695*s,-1.318,.038)],
     [.186,.211,.241,.273,.247],[FUR],10)
 var tie := finish(head,"Pigtail_"+suffix,Vector3(1.006*s,-1.24,-.704))
 ties.append(tie)
 sweep([Vector3(-.26*s,.28,0),Vector3(-.199*s,.089,0),Vector3(.015*s,0,0),
     Vector3(.365*s,.118,-.09),Vector3(.722*s,.324,-.19),Vector3(1.226*s,.672,-.302),
     Vector3(1.532*s,.924,-.386),Vector3(1.62*s,.99,-.42)],
     [.243,.303,.402,.41,.335,.207,.086,.008],[FUR,FUR,FUR,FUR,COCOA,COCOA,COCOA],11)
 tips.append(finish(tie,"Tip_"+suffix,Vector3(.668*s,-1.226,0)))

func _tail() -> void:
 # A single sleeve blends between the six animated centers. The stripes
 # share positions and normals across every color boundary.
 var profile := [.202,.316,.436,.521,.627,.655,.749,.785,.807,.753,.615,.399,.012]
 var rings := []
 for j in profile.size():
  var row := PackedVector3Array()
  for i in 14:
   var a := TAU*i/14.0
   row.append(Vector3(sin(a)*profile[j],cos(a)*profile[j],-.5*j*SECTION))
  rings.append(row)
 skin(rings,[FUR,FUR,COCOA,COCOA,FUR,FUR,COCOA,COCOA,FUR,FUR,COCOA,COCOA])
 tail.append(finish(hips,"Tail1",Vector3(0,-.041,-.486)))
 for i in range(1,STRIPES):
  var joint := Node3D.new()
  joint.name = "Tail%d"%(i+1)
  tail.back().add_child(joint)
  joint.position = Vector3.FORWARD*SECTION
  tail.append(joint)

func _sneaker(s: int, suffix: String) -> void:
 loft([[-THIGH-.096,.261,.254],[-THIGH-.045,.296,.294],[-THIGH+.058,.301,.299],
     [-THIGH+.12,.284,.28],[-.34,.318,.319],[.052,.342,.329],[.19,.288,.277]],
     [SOLE,SHORTS,SHORTS,SHORTS,SHORTS,SHORTS],10)
 thighs.append(finish(hips,"Thigh_"+suffix,Vector3(s*HIP,0,0)))
 # Carry the shorts around the knee when the shin folds into a curl.
 loft([[-SHIN,.277,.267],[-.94,.274,.264],[-.11,.233,.231],[.173,.215,.208]],[FUR,FUR,SHORTS],10)
 knees.append(finish(thighs.back(),"Calf_"+suffix,Vector3.DOWN*THIGH))
 loft([[-ANKLE,.729,1.332,.482],[-1.03,.804,1.38,.483],
     [-.93,.829,1.416,.49],[-.817,.839,1.415,.486],[-.771,.829,1.402,.485],
     [-.485,.82,1.38,.485],[-.273,.766,1.276,.436],[-.108,.681,1.115,.328],
     [-.022,.647,.942,.192],[.202,.56,.675,.036],[.263,.467,.537]],
     [SHORTS,SOLE,MILK,LEAF,LIME,LIME,LIME,LIME,FUR,FUR],16,Vector3.ZERO,Basis.IDENTITY,.87)
 loft([[-.211,.419,1.025,.395],[-.067,.421,.988,.35],[.19,.347,.78,.173]],
     [LIME,LIME],12,Vector3.ZERO,Basis.IDENTITY,.565)
 loft([[.104,.498,.533],[.165,.609,.617],[.338,.652,.659],[.537,.587,.594],
     [.631,.451,.481],[.594,.303,.325]],[MILK,WHITE,WHITE,MILK,MILK],13)
 shoes.append(finish(knees.back(),"Foot_"+suffix,Vector3.DOWN*SHIN))

func _arm_mesh(s: int, suffix: String) -> void:
 oval(Vector3.ZERO,Vector3(.181,.187,.18),FUR,9,5)
 loft([[-SLEEVE-.05,.187,.181],[-.542,.182,.176],[.014,.18,.179]],[FUR],9)
 arms.append(finish(chest,"UpperArm_"+suffix,Vector3(.556*s,1.17,0)))
 oval(Vector3.ZERO,Vector3(.19,.198,.186),FUR,9,5)
 loft([[-WRIST+.12,.195,.194],[0,.186,.182]],[FUR],9)
 elbows.append(finish(arms.back(),"ForeArm_"+suffix,Vector3.DOWN*SLEEVE))
 hands.append(gloves.attach(elbows.back(),WRIST,s,suffix))

# The wheel and collapsible spyglass share the body atlas. Each is a single
# bone so the fingers can follow the same rigid transform as its grip.
var wheel: Node3D
var scope: Node3D
const RIM := .985

func make_props() -> void:
 var face := Basis(RIGHT,PI/2)
 var brass := GOLD
 var timber := Color("9c4621")
 var path := []
 var widths := []
 for j in 41:
  var a := TAU*j/40.0
  path.append(Vector3(cos(a),sin(a),0)*RIM)
  widths.append(.106)
 sweep(path,widths,[timber],9)
 for j in 8:
  var axes := Basis(FRONT,TAU*j/8)
  # Only the two side handles need a full hand's width of straight timber.
  var end := 2.49 if j==2 or j==6 else 1.348
  loft([[.19,.107,.107],[.421,.081,.081],[.745,.061,.061],[.864,.116,.116],
      [.92,.137,.137],[1.041,.137,.137],[1.097,.114,.114],[end,.114,.114],
      [end+.034,.148,.148],[end+.13,.14,.14],[end+.18,.038,.038]],
      [brass,timber,timber,brass,brass,brass,timber,brass,timber,timber],9,Vector3.ZERO,axes)
 loft([[-.234,.29,.29],[-.17,.339,.339],[.162,.339,.339],[.218,.298,.298],
     [.228,.203,.203],[.256,.196,.196]],[SUN,timber,brass,SUN,BLUE],14,Vector3.ZERO,face)
 for i in [0,1]:
  var cross := Basis(FRONT,PI*.5*i)*face
  loft([[.255,.147,.034],[.295,.017,.007]],[MILK],4,Vector3.ZERO,cross)
 wheel = finish(hips,"Helm")
 loft([[-.063,.154,.154],[.014,.226,.226],[.138,.231,.231],[.163,.165,.165],
     [.825,.177,.177],[.843,.22,.22],[.975,.227,.227],[.982,.211,.211],
     [1.598,.252,.252],[1.618,.309,.309],[1.722,.306,.306],[1.738,.29,.29],
     [2.229,.324,.324],[2.248,.402,.402],[2.495,.405,.405],[2.544,.359,.359],
     [2.545,.309,.309],[2.484,.297,.297],[2.527,.193,.193]],
     [SHORTS,COCOA,brass,brass,SUN,SUN,LEAF,SHORTS,brass,SUN,brass,SHORTS,
     brass,brass,SUN,brass,INK,BLUE,SKY],16,Vector3.ZERO,face)
 oval(Vector3(-.106,.102,2.539),Vector3(.062,.04,.021),WHITE,8,4)
 scope = finish(hips,"Spyglass")
