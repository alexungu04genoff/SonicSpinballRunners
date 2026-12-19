extends "res://experiments/visual_lab/marine/source/face.gd"
## Joint units are tenths of a studio unit. Hands and shoes keep their volume.
const HIP := .433
const THIGH := 1.295
const SHIN := 1.46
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
var fingers := [[],[]]

func build(root: Node3D) -> void:
 loft([[-.322,.14,.208],[-.265,.497,.412],[-.15,.693,.537],
     [.14,.717,.54],[.441,.531,.404]],[SHORTS],14)
 hips = finish(root,"Hips")
 # Flaring hem and folded collar.
 loft([[-.175,.954,.702],[-.129,.993,.735],[-.042,.931,.716],[.45,.683,.531],
     [.83,.593,.46],[1.24,.551,.421],[1.426,.511,.404],
     [1.476,.399,.348],[1.695,.32,.324]], [LEAF,LIME,LIME,LIME,LIME,LIME,FUR,FUR],15)
 loft([[1.17,.57,.491],[1.259,.595,.508],[1.413,.575,.498],[1.488,.496,.432]],
     [MILK,WHITE,MILK],14)
 chest = finish(hips,"Spine1",Vector3(0,.307,0))
 make_head(chest,Vector3(0,3.363,.034))
 for i in 2:
  var s := i*2-1
  var suffix := "R" if i==0 else "L"
  _tuft(s,suffix)
  _sneaker(s,suffix)
  _glove(i,s,suffix)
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
 var tie := finish(head,"Pigtail_"+suffix,Vector3(1.102*s,-1.209,-.557))
 ties.append(tie)
 sweep([Vector3(-.26*s,.28,0),Vector3(-.199*s,.089,0),Vector3(.015*s,0,0),
     Vector3(.334*s,.114,0),Vector3(.654*s,.308,0),Vector3(1.16*s,.667,0),
     Vector3(1.418*s,.918,0),Vector3(1.491*s,1.005,0)],
     [.243,.281,.365,.36,.298,.188,.072,.008],[FUR,FUR,FUR,FUR,COCOA,COCOA,COCOA],11)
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
 loft([[-1.385,.219,.205],[-1.309,.244,.24],[-1.242,.266,.262],
     [-1.128,.237,.235],[-.34,.286,.292],[.052,.318,.316],[.19,.281,.266]],
     [SOLE,SHORTS,SHORTS,SHORTS,SHORTS,SHORTS],10)
 thighs.append(finish(hips,"Thigh_"+suffix,Vector3(s*HIP,0,0)))
 if field:
  # Continue the shorts across the knee when the shin folds up into a curl.
  loft([[-SHIN,.223,.213],[-1.16,.22,.209],[-.12,.18,.17],[.159,.166,.16]],[FUR,FUR,SHORTS],10)
 else:
  loft([[-SHIN,.223,.213],[-1.16,.22,.209],[-.071,.177,.172],[.159,.174,.17]],[FUR],10)
 knees.append(finish(thighs.back(),"Calf_"+suffix,Vector3.DOWN*THIGH))
 loft([[-ANKLE,.631,1.145,.431],[-1.03,.714,1.22,.433],
     [-.901,.733,1.24,.442],[-.838,.745,1.241,.445],[-.788,.754,1.254,.451],
     [-.452,.771,1.24,.442],[-.277,.676,1.119,.346],[-.225,.624,1.014,.229],
     [-.132,.607,.91,.154],[.109,.563,.689,.051],[.22,.427,.515]],
     [SHORTS,SOLE,MILK,LEAF,LIME,LIME,LIME,LEAF,FUR,FUR],16,Vector3.ZERO,Basis.IDENTITY,.712)
 loft([[-.307,.388,.884,.315],[-.218,.391,.873,.31],[.128,.344,.695,.157]],
     [LIME,LIME],12,Vector3.ZERO,Basis.IDENTITY,.565)
 loft([[.005,.452,.511],[.095,.529,.548],[.226,.551,.572],[.403,.486,.497],
     [.456,.387,.417],[.435,.284,.297]],[MILK,WHITE,WHITE,MILK,MILK],13)
 # Shallow, angular piping runs over the center of the toe.
 sweep([Vector3(0,-.839,1.692),Vector3(0,-.766,1.716),Vector3(-.052,-.648,1.707),
     Vector3(.052,-.58,1.699),Vector3(0,-.511,1.695),Vector3(0,-.452,1.691),
     Vector3(0,-.277,1.474),Vector3(0,-.226,1.247)],
     [.004,.013,.012,.014,.013,.014,.011,.002],[LEAF],6,RIGHT)
 shoes.append(finish(knees.back(),"Foot_"+suffix,Vector3.DOWN*SHIN))

func _glove(i: int, s: int, suffix: String) -> void:
 oval(Vector3.ZERO,Vector3(.159,.168,.161),FUR,9,5)
 var sleeve := .17 if field else .139
 loft([[-SLEEVE-.05,sleeve,sleeve],[-.542,sleeve-.001,sleeve-.006],[.014,.151,.15]],[FUR],9)
 arms.append(finish(chest,"UpperArm_"+suffix,Vector3(.501*s,1.207,0)))
 oval(Vector3.ZERO,Vector3(.142,.153,.143),FUR,9,5)
 loft([[-.896,.161,.166],[0,sleeve-.007,sleeve-.003]],[FUR],9)
 loft([[-1.395,.211,.232],[-1.148,.327,.36],[-1.065,.282,.294],
     [-1.0,.326,.334],[-.711,.407,.409],[-.658,.411,.412],[-.635,.251,.254]],
     [CREAM,CREAM,CREAM,CREAM,CREAM,Color("d3934a")],11)
 elbows.append(finish(arms.back(),"ForeArm_"+suffix,Vector3.DOWN*SLEEVE))
 oval(Vector3(0,-.309,0),Vector3(.232,.458,.444),CREAM,11,7)
 hands.append(finish(elbows.back(),"Hand_"+suffix,Vector3.DOWN*WRIST))
 for j in 5:
  var thumb := j==4
  var offset := Vector3(0,-.607,(1.5-j)*.208)
  if thumb: offset = Vector3(-s*.141,-.176,.252)
  var length: float = [.663,.691,.636,.493,.541][j]
  var w := .148 if thumb else .115
  loft([[-length,.014,.014],[-length+.044,.771*w,.805*w],[-length+.138,w,w],
      [-.127,1.13*w,1.089*w],[.046,.878*w,.92*w]],[CREAM],8)
  fingers[i].append(finish(hands.back(),["Index","Middle","Ring","Pinky","Thumb"][j]+"_"+suffix,offset))

# The wheel and collapsible spyglass share the body atlas. Each is a single
# bone so the fingers can follow the same rigid transform as its grip.
var wheel: Node3D
var scope: Node3D
const RIM := 1.205

func make_props() -> void:
 var face := Basis(RIGHT,PI/2)
 var brass := Color("eba040")
 var timber := Color("9c4621")
 var path := []
 var widths := []
 for j in 41:
  var a := TAU*j/40.0
  path.append(Vector3(cos(a),sin(a),0)*RIM)
  widths.append(.136)
 sweep(path,widths,[timber],9)
 for j in 8:
  var axes := Basis(FRONT,TAU*j/8)
  loft([[.19,.114,.114],[.421,.089,.089],[.856,.066,.066],[1.08,.121,.121],
      [1.124,.16,.16],[1.296,.16,.16],[1.359,.082,.082],[1.598,.106,.106],
      [1.667,.079,.079],[1.7,.016,.016]], [brass,timber,timber,brass,brass,brass,timber,timber,timber],9,Vector3.ZERO,axes)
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
