extends "res://experiments/visual_lab/marine/source/face.gd"
## Joint units are tenths of a studio unit. Hands and shoes keep their volume.
const HIP := .433
const THIGH := 1.07
const SHIN := 1.24
const ANKLE := 1.086
const SLEEVE := 1.144
const WRIST := 1.104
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
 _shoe_shell()
 loft([[.105,.438,.46],[.183,.557,.57],[.338,.603,.617],[.523,.551,.565],
     [.618,.443,.463],[.647,.349,.365],[.573,.269,.273]],[MILK,WHITE,WHITE,WHITE,MILK,MILK],14)
 shoes.append(finish(knees.back(),"Foot_"+suffix,Vector3.DOWN*SHIN))

# Trace the outside from the center of the toe to the center of the heel.
# The two seams meet the sole at points 4 and 8 and narrow toward the cuff.
func _shoe_shell() -> void:
 var edge := [
     Vector3(0,-.877,1.839),Vector3(.437,-.881,1.805),Vector3(.649,-.89,1.608),
     Vector3(.666,-.896,1.302),Vector3(.598,-.894,.794),Vector3(.575,-.872,.286),
     Vector3(.562,-.833,-.237),Vector3(.462,-.808,-.597),Vector3(.22,-.799,-.762),
     Vector3(0,-.798,-.799)]
 var welt := [
     Vector3(0,-.733,1.914),Vector3(.443,-.736,1.86),Vector3(.688,-.739,1.641),
     Vector3(.741,-.741,1.288),Vector3(.689,-.735,.827),Vector3(.643,-.705,.272),
     Vector3(.619,-.681,-.241),Vector3(.506,-.666,-.617),Vector3(.237,-.66,-.814),
     Vector3(0,-.66,-.857)]
 var body := [
     Vector3(0,-.551,1.922),Vector3(.442,-.558,1.854),Vector3(.707,-.555,1.649),
     Vector3(.762,-.556,1.286),Vector3(.695,-.541,.855),Vector3(.67,-.51,.272),
     Vector3(.663,-.477,-.241),Vector3(.533,-.452,-.641),Vector3(.24,-.447,-.84),
     Vector3(0,-.446,-.89)]
 var curve := [
     Vector3(0,-.396,1.871),Vector3(.419,-.401,1.811),Vector3(.678,-.401,1.609),
     Vector3(.738,-.402,1.271),Vector3(.671,-.389,.89),Vector3(.657,-.331,.271),
     Vector3(.646,-.304,-.237),Vector3(.518,-.289,-.629),Vector3(.239,-.282,-.829),
     Vector3(0,-.28,-.871)]
 var shoulder := [
     Vector3(0,-.264,1.761),Vector3(.357,-.268,1.697),Vector3(.593,-.273,1.521),
     Vector3(.66,-.272,1.24),Vector3(.607,-.251,.93),Vector3(.607,-.157,.262),
     Vector3(.591,-.133,-.226),Vector3(.473,-.121,-.578),Vector3(.233,-.115,-.773),
     Vector3(0,-.114,-.817)]
 var crown := [
     Vector3(0,-.063,1.327),Vector3(.185,-.076,1.286),Vector3(.314,-.087,1.194),
     Vector3(.366,-.094,1.065),Vector3(.307,-.068,.959),Vector3(.471,.079,.29),
     Vector3(.455,.092,-.198),Vector3(.38,.086,-.445),Vector3(.209,.077,-.63),
     Vector3(0,.077,-.694)]
 var instep := [
     Vector3(0,-.017,.899),Vector3(.068,-.018,.886),Vector3(.145,-.024,.88),
     Vector3(.214,-.036,.873),Vector3(.272,-.058,.855),Vector3(.383,.164,.26),
     Vector3(.391,.186,-.154),Vector3(.34,.168,-.36),Vector3(.194,.16,-.512),
     Vector3(0,.153,-.566)]
 var collar := [
     Vector3(0,.268,.495),Vector3(.061,.266,.489),Vector3(.12,.263,.479),
     Vector3(.18,.257,.465),Vector3(.24,.25,.441),Vector3(.384,.27,.198),
     Vector3(.379,.271,-.139),Vector3(.294,.268,-.33),Vector3(.172,.264,-.428),
     Vector3(0,.263,-.47)]
 # One continuous surface. Start at the heel seam so the toe stays smooth.
 var strips := []
 var colors := []
 var bottom := PackedVector3Array()
 var bevel := PackedVector3Array()
 var lip := PackedVector3Array()
 var rim := PackedVector3Array()
 var count := 2*(edge.size()-1)
 for j in count+1:
  var k := (j+8)%count
  var index := mini(k,count-k)
  var mirror := Vector3(1 if k<=count/2 else -1,1,1)
  var strip := PackedVector3Array()
  for row in [collar,instep,crown,shoulder,curve,body,welt,edge]:
   strip.append(row[index]*mirror)
  strips.append(strip)
  if j==count: break
  var panel := mini(k,count-1-k)
  colors.append(ORANGE if panel>=4 and panel<8 else LIME)
  var point: Vector3 = edge[index]*mirror
  var flare := Vector3(point.x*.055,0,(point.z-.5)*.021)
  rim.append(point)
  lip.append(point+flare+Vector3.DOWN*.026)
  bevel.append(Vector3(point.x,-ANKLE+.044,point.z)+flare)
  bottom.append(Vector3(point.x,-ANKLE,point.z)-flare)
 skin(strips,colors,false)
 skin([bottom,bevel,lip,rim],[SOLE])
 for i in range(1,bottom.size()-1):
  _vertex(bottom[0],Vector3.DOWN,SHORTS)
  _vertex(bottom[i],Vector3.DOWN,SHORTS)
  _vertex(bottom[i+1],Vector3.DOWN,SHORTS)

func _arm_mesh(s: int, suffix: String) -> void:
 oval(Vector3.ZERO,Vector3(.155,.161,.155),FUR,9,5)
 loft([[-SLEEVE-.05,.157,.154],[-.542,.155,.152],[.014,.154,.153]],[FUR],9)
 arms.append(finish(chest,"UpperArm_"+suffix,Vector3(.556*s,1.17,0)))
 oval(Vector3.ZERO,Vector3(.16,.166,.158),FUR,9,5)
 loft([[-WRIST+.085,.166,.164],[0,.157,.155]],[FUR],9)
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
