extends "res://experiments/visual_lab/emerl/source/shell.gd"
## Emerl faces +Z. One unit is about one tenth of the standing silhouette.
const FRONT := Vector3.BACK
const PITCH := Vector3.RIGHT
const FORWARD_DISC := Basis(PITCH, PI/2)
const SHOULDER := Vector3(1.015, 1.54, 0)
const HIP := Vector3(.76, 0, 0)
const UPPER_ARM := 1.32
const FOREARM := 1.53
const THIGH := 1.37
const SHIN := 1.63
const ANKLE := 1.03

var hips: Node3D
var chest: Node3D
var head: Node3D
var shutters: Array[Node3D] = []
var arms: Array[Node3D] = []
var elbows: Array[Node3D] = []
var hands: Array[Node3D] = []
var thighs: Array[Node3D] = []
var knees: Array[Node3D] = []
var feet: Array[Node3D] = []
var fingers: Array = []

func build(root: Node3D) -> void:
 _body(root)
 _helmet()
 for side in [-1, 1]:
  var suffix := "R" if side < 0 else "L"
  _arm(side, suffix)
  _leg(side, suffix)

func _skull(angle: float, lat: float, lift := 0.0) -> Vector3:
 return Vector3(sin(angle)*cos(lat)*(1.47+lift), sin(lat)*(1.35+lift),
     cos(angle)*cos(lat)*(1.39+lift))

func _helmet() -> void:
 var dome := []
 for latitude in [-1.57,-1.23,-.88,-.54,-.39,-.22,-.18,.39,.78,1.19,1.57]:
  var row := PackedVector3Array()
  for i in 24:
   var theta := i*TAU/24
   # Enter the outside of the lens, then climb to the slotted ear housing.
   var lat := float(latitude)
   if lat == -.22 or lat == -.18:
    lat += .23*smoothstep(1.035,1.61,absf(wrapf(theta,-PI,PI)))
   row.append(_skull(theta,lat))
  dome.append(row)
 skin(dome,[PALE,PALE,PALE,PALE,PALE,DARK,PALE])
 for sign_x in [-1,1]:
  # The ivory jaw wraps under both lenses and stops at the center seam.
  var jaw := []
  for lat in [-1.54,-1.15,-.84,-.58,-.38]:
   var row := PackedVector3Array()
   for i in 6:
    var angle := lerpf(.018, .77, i / 5.0 if sign_x == 1 else 1.0-i/5.0)
    row.append(_skull(angle*sign_x,lat,.055))
   jaw.append(row)
  skin(jaw,[BONE],false)
  _lens(sign_x)
  var axis := Basis(Vector3(0,0,1),-sign_x*PI/2)
  var ear := Vector3(1.405*sign_x,.09,-.09)
  loft([[-.17,.54,.54],[0,.58,.58],[.09,.56,.56],[.16,.49,.49],
      [.16,.40,.40],[.115,.34,.34],[.11,.32,.32]],
      [DARK,HONEY,GOLD,BEVEL,SEAM,HONEY],10,ear,axis)
  loft([[-.07,.05,.33],[.07,.047,.33]], [DARK],6,ear+axis.y*.15,
      axis*Basis(Vector3.UP,1.04*sign_x),.48)
 # The leading edge continues to a point between the eyes. The back edge
 # comes out of the crown and sweeps behind it, keeping the side profile thin.
 loft([[-.852,.038,.045,1.125],[-.68,.28,.18,1.116],[-.39,.50,.23,1.187],
     [.02,.783,.47,1.017],[.59,.743,.58,.80],[1.025,.665,.74,.46],
     [1.32,.56,.84,.12],[1.72,.47,.74,-.18],[2.12,.36,.56,-.56],
     [2.52,.23,.36,-1.04],[2.78,.108,.16,-1.46],[2.87,.038,.047,-1.66]],
     [GOLD],12,Vector3.ZERO,Basis.IDENTITY,.65)
 var brow := Vector3(0,.35,1.455)
 var tilt := Basis(PITCH,-.165)
 var face := tilt * FORWARD_DISC
 loft([[-.14,.37,.605],[.005,.367,.60],[.075,.317,.55],[.115,.302,.52]],
     [HONEY,SEAM,DARK],12,brow,face)
 loft([[.08,.27,.478],[.15,.262,.438],[.20,.20,.34],[.222,.05,.075]],
     [GLASS],12,brow,face)
 head = finish(chest,"Head", Vector3(0,3.23,.04))
 for half: int in [-1,1]:
  var cover := []
  for level in [0.0,.52,1.0]:
   var row := PackedVector3Array()
   for i in 9:
    var t := (i - 4) * PI / 8.0 * half
    var a := Vector3(.313*sin(t),half*(.003+.516*level*maxf(.002,cos(t))),0)
    a.z = .118 + .195 * cos(t)*cos(level*PI/2.0)
    row.append(a)
   cover.append(row)
  skin(cover,[PALE],false)
  var shutter := finish(head,"ShutterTop" if half > 0 else "ShutterBase",brow)
  shutter.basis = tilt
  shutters.append(shutter)

func _lens(side: int) -> void:
 # Unequal upper and lower arcs give the lenses their pinched inner corners.
 var contour := [Vector2(-.414,-.13),Vector2(-.367,-.205),Vector2(-.214,-.264),
     Vector2(.025,-.286),Vector2(.23,-.224),Vector2(.379,-.105),Vector2(.441,.055),
     Vector2(.401,.191),Vector2(.306,.282),Vector2(.156,.318),Vector2(-.01,.286),
     Vector2(-.193,.186),Vector2(-.345,.052)]
 if side < 0: contour.reverse()
 var lens := []
 for band: Vector2 in [Vector2(1.06,.02),Vector2(1.025,.093),Vector2(.92,.112),
     Vector2(.62,.201),Vector2(.31,.244),Vector2(.001,.27)]:
  var row := PackedVector3Array()
  for v: Vector2 in contour:
   var p := v * band.x
   row.append(_skull(side*(.651+p.x),-.302+1.085*p.y,band.y))
  lens.append(row)
 skin(lens,[SEAM,SEAM,GLASS])

func _body(root: Node3D) -> void:
 loft([[-.366,.53,.42],[-.317,.72,.48],[-.064,.70,.50],[-.035,.702,.504],
     [.24,.76,.53],[.33,.68,.46],[.50,.51,.43]],
     [HONEY,PALE,DARK,PALE,BEVEL,LINK],12,Vector3.ZERO,Basis.IDENTITY,.65)
 hips = finish(root,"Hips")
 loft([[-.09,.55,.44],[.08,.71,.56],[.44,.78,.62],[.67,.88,.68],
     [1.32,1.012,.73],[1.56,.923,.66],[1.72,.59,.498],[1.73,.46,.39],
     [1.92,.427,.38],[2.12,.36,.33]],
     [DARK,LINK,DARK,PALE,PALE,PALE,HONEY,DARK,LINK],12,Vector3.ZERO,Basis.IDENTITY,.79)
 # Pointed breastplate with cutaways beneath the shoulder joints.
 var breast := []
 for band in [0,.08,.64,1.0]:
  var row := PackedVector3Array()
  for i in range(-5,6):
   var angle := i*PI/10
   var hem := .35+.49*pow(absf(sin(angle)),1.6)
   row.append(Vector3(sin(angle)*lerpf(.88,1.028,band),lerpf(hem,1.385,band),
      cos(angle)*lerpf(.739,.773,band)))
  breast.append(row)
 skin(breast,[HONEY,PALE],false)
 for stud: Vector2 in [Vector2(0,1.16),Vector2(-.268,.816),Vector2(.268,.816)]:
  disc(Vector3(stud.x,stud.y,.762-absf(stud.x)*.18),Vector3(stud.x,-.08,1),.182,.105,BONE,9)
 # Small service hatch and three recessed heat vents on the back.
 loft([[-.14,.55,.51],[.04,.57,.53],[.13,.50,.47]], [DARK,BEVEL],
     10,Vector3(0,.993,-.65),Basis(PITCH,-PI/2),.6)
 for i in range(-1,2):
  loft([[-.05,.34,.044],[.015,.34,.04]], [DARK],5,Vector3(0,.99+i*.193,-.78),
      Basis(PITCH,-PI/2),.55)
 chest = finish(hips,"Spine1",Vector3(0,.29,0))

func _arm(side: int, suffix: String) -> void:
 bearing(Vector3.ZERO,.364)
 loft([[-1.28,.157,.157],[-1.15,.202,.202],[-.23,.22,.22]],
     [DARK,LINK],7)
 var arm := finish(chest,"UpperArm_"+suffix,Vector3(side*SHOULDER.x,SHOULDER.y,0))
 arms.append(arm)
 bearing(Vector3.ZERO,.272)
 loft([[-1.57,.356,.356],[-1.505,.495,.495],[-1.27,.564,.564],
     [-1.245,.562,.562],[-.47,.486,.486],[-.211,.368,.368],
     [-.155,.306,.306]], [DARK,GOLD,SEAM,PALE,PALE,BEVEL],9)
 var elbow := finish(arm,"ForeArm_"+suffix,Vector3.DOWN*UPPER_ARM)
 elbows.append(elbow)
 bearing(Vector3.ZERO,.275,DARK,6)
 loft([[-.63,.18,.38],[-.533,.242,.46],[-.252,.273,.43],[-.092,.218,.323]],
     [DARK,LINK,LINK],8,Vector3.ZERO,Basis.IDENTITY,.58)
 var hand := finish(elbow,"Hand_"+suffix,Vector3.DOWN*FOREARM)
 hands.append(hand)
 var digits := []
 for i in 5:
  var is_thumb := i == 4
  var root := Vector3(0,-.52,(1.5-i)*.212)
  if is_thumb: root = Vector3(-side*.147,-.214,.318)
  var parent: Node3D = hand
  var chain := []
  var reach: float = [.98,1.045,.978,.82,1.06][i]
  for j in (2 if is_thumb else 3):
   var length := (.327 if is_thumb else .225) * reach
   var width := .141 if is_thumb else .105*sqrt(reach)
   loft([[-length-.04,width*.64,width*.64],[-.63*length,width,width],[.034,width*.86,width*.86]],
       [LINK,LINK],5)
   var link := finish(parent,"%s%d_%s" % [["Index","Middle","Ring","Pinky","Thumb"][i],j+1,suffix],root)
   chain.append(link)
   parent = link
   root = Vector3.DOWN*length
  digits.append(chain)
 fingers.append(digits)

func _leg(side: int, suffix: String) -> void:
 bearing(Vector3.ZERO,.39)
 loft([[-1.32,.236,.236],[-1.19,.25,.25],[-.32,.25,.25]],
     [DARK,LINK],7)
 var thigh := finish(hips,"Thigh_"+suffix,Vector3(side*HIP.x,0,0))
 thighs.append(thigh)
 bearing(Vector3.ZERO,.355)
 # The shin guard flares at the ankle, with a split up its front.
 for half: int in [-1,1]:
  var shin := []
  for profile in [[-1.446,.616],[-1.388,.676],[-.205,.488],[-.119,.417]]:
   var row := PackedVector3Array()
   for i in 6:
    var angle := half * lerpf(.026,PI-.022,i/5.0 if half > 0 else 1.0-i/5.0)
    var y := float(profile[0])
    if y < -1: y += .22 * pow(absf(cos(angle)),6)
    row.append(Vector3(sin(angle)*profile[1],y,cos(angle)*profile[1]))
   shin.append(row)
  skin(shin,[BEVEL,PALE,HONEY],false)
 loft([[-1.65,.39,.39],[-1.34,.57,.57],[-.19,.44,.44],[-.10,.37,.37]], [LINK,DARK,GOLD],8)
 loft([[-.18,.365,.36],[.05,.398,.39],[.168,.348,.336],[.22,.276,.26]],
     [DARK,BEVEL,BONE],8,Vector3(0,-.173,.392),FORWARD_DISC)
 var knee := finish(thigh,"Calf_"+suffix,Vector3.DOWN*THIGH)
 knees.append(knee)
 bearing(Vector3.ZERO,.435,LINK)
 loft([[-ANKLE,.692,1.17,.54],[-.963,.78,1.24,.54],[-.671,.796,1.265,.54],
     [-.612,.769,1.234,.54],[-.58,.751,1.208,.54],[-.34,.704,1.118,.483],
     [-.07,.615,.83,.26],[.115,.45,.57,.101]],
     [DARK,GOLD,BEVEL,SEAM,PALE,PALE,PALE],12,Vector3.ZERO,Basis.IDENTITY,.68)
 # Inset sole tread, visible during the high kick.
 for i in 3:
  loft([[-.017,.51,.093],[.012,.55,.102]], [LINK],4,Vector3(0,-1.013,.29+.39*i),Basis.IDENTITY,.57)
 feet.append(finish(knee,"Foot_"+suffix,Vector3.DOWN*SHIN))
