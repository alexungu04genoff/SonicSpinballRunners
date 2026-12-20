extends "res://experiments/visual_lab/emerl/source/shell.gd"
## Marine faces +Z. Conformal patches follow the curvature of her head and muzzle.
const FUR := Color("fc8c17")
const ORANGE := Color("d85a12")
const COCOA := Color("743b25")
const CREAM := Color("ffdb88")
const MILK := Color("fff9ee")
const WHITE := Color("ffffff")
const INK := Color("241527")
const LIME := Color("92cf20")
const LEAF := Color("599f19")
const SOLE := Color("464053")
const SHORTS := Color("322d40")
const SUN := Color("ffd42b")
const BLUE := Color("1764b8")
const SKY := Color("39dafa")
const LIP := Color("691d37")
const PINK := Color("ff8293")
const SIZE := Vector3(1.82,1.745,1.66)
const IRIS := Vector2(.281,-.214)
const NOSE := Vector2(0,-.498)
const RIGHT := Vector3.RIGHT
const UP := Vector3.UP
const FRONT := Vector3.BACK

var head: Node3D
var eyes: Array[Node3D] = []
var pupils: Array[Node3D] = []
var lids: Array[Node3D] = []
var mouths: Array[Node3D] = []
var field := false

func oval(at: Vector3, size: Vector3, tint: Color, sides := 12, steps := 7, axes := Basis.IDENTITY) -> void:
 var profile := []
 for j in steps+1:
  var a := lerpf(-1.55,1.55,float(j)/steps)
  profile.append([size.y*sin(a),size.x*cos(a),size.z*cos(a)])
 loft(profile,[tint],sides,at,axes)

# Sweep a round section through successive control points.
func sweep(path: Array, radii: Array, colors: Array, sides := 9, normal := FRONT) -> void:
 var rows := []
 var z := normal
 for j in path.size():
  var along: Vector3 = (path[mini(j+1,path.size()-1)]-path[maxi(0,j-1)]).normalized()
  var x := along.cross(z).normalized()
  z = x.cross(along).normalized()
  var row := PackedVector3Array()
  for i in sides:
   var a := i*TAU/sides
   row.append(path[j]+(x*sin(a)+z*cos(a))*radii[j])
  rows.append(row)
 skin(rows,colors)

func _face(p: Vector2, height: float, muzzle: bool) -> Vector3:
 var v := Vector3(sin(p.x)*cos(p.y),sin(p.y),cos(p.x)*cos(p.y))
 var point := v*(SIZE+Vector3.ONE*height)
 point.x *= 1.0-.101*smoothstep(.03,.81,-v.y)
 if muzzle:
  # Carry the smile on the same rounded surface as the nose and lower lip.
  # The cheek tapers into the mask before it reaches the side of the skull.
  var cheek := exp(-1.65*p.x*p.x)
  var bridge := exp(-pow((p.y+.61)*2.3,2.0))
  var chin := exp(-pow((p.y+1.02)*3.1,2.0))
  point.z += cheek*(.245*bridge+.202*chin)
 return point

func _oval_points(center: Vector2, radius: Vector2, slant := 0.0, count := 20) -> Array:
 var outline := []
 for i in count:
  var a := TAU*i/count
  var x := radius.x*cos(a)
  outline.append(center+Vector2(x,-radius.y*sin(a)+slant*x))
 return outline

# Sample a patch from its center toward the rim. Each band can carry a
# separate color, allowing thin painted edges without transparent overlays.
func _patch(center: Vector2, outline: Array, height: float, color: Color, side := 1,
    muzzle := false, dome := 0.0, steps := 4) -> void:
 var rows := []
 for j in steps+1:
  var f := maxf(.001,float(j)/steps)
  var row := PackedVector3Array()
  for point: Vector2 in outline:
   var uv := center.lerp(point,f)*Vector2(side,1)
   row.append(_face(uv,height+dome*(1.0-f*f),muzzle))
  if side < 0: row.reverse()
  rows.append(row)
 skin(rows,[color])
 # Roll the cheek back into the skull and seat the eyes in the mask.
 # Closing the outer rim keeps the layers joined in a true side view.
 if muzzle and color==MILK:
  var lip := PackedVector3Array()
  var inner := PackedVector3Array()
  for point: Vector2 in outline:
   var p := center.lerp(point,1.047)
   var v := _face(p,.052,true)
   lip.append(v.lerp(_face(p,0,false),.32))
   inner.append(_face(p,-.062,false))
  skin([rows.back(),lip,inner],[MILK])
 elif color==INK or (not muzzle and height>.12):
  var edge := PackedVector3Array()
  for point: Vector2 in outline:
   edge.append(_face(point*Vector2(side,1),height-.06,muzzle))
  if side<0: edge.reverse()
  skin([rows.back(),edge],[color])

func _mark(center: Vector2, radius: Vector2, height: float, color: Color, side: int,
    skew := 0.0, steps := 2) -> void:
 _patch(center,_oval_points(center,radius,skew),height,color,side,false,0,steps)

func make_head(parent: Node3D, at: Vector3) -> void:
 var skull := []
 for j in 21:
  var ring := PackedVector3Array()
  for i in 36:
   var uv := Vector2(i*TAU/36.0,lerpf(-1.5707,1.5707,j/20.0))
   # Recess the hidden skull below the mask so a long cheek triangle
   # cannot expose orange fur during a wink.
   var x := absf(wrapf(uv.x,-PI,PI))
   # Follow the same steep brow as the mask. A straight diagonal left the
   # crown intersecting the cheek once the gameplay mesh was simplified.
   var under_mask := x > .10 and x < 1.26 and uv.y > -.87 and uv.y < _brow(x / 1.29) + .04
   var under_cheek := x<.81 and uv.y<-.63 and uv.y> -1.11
   ring.append(_face(uv,-.16 if field and (under_mask or under_cheek) else 0.0,false))
  skull.append(ring)
 skin(skull,[FUR])
 for s in [-1,1]:
  _ear(s)
  # The upper edge of the mask drops into a sharp orange widow's peak.
  var mask := []
  for j in 10:
   var row := PackedVector3Array()
   for i in 23:
    var u := i/22.0
    var x := 1.29*u
    var brow := _brow(u)
    var cut := minf(brow-.001,-.288+.139*smoothstep(.12,.62,u)+.044*sin(u*PI))
    var lower := -.93+.51*pow(u,4)
    var y := lerpf(lower,cut,j*.2) if j<=5 else lerpf(cut,brow,(j-5)*.25)
    # Tuck the simplified mask under the muzzle along the cheek seam.
    var depth := .06-.13*smoothstep(.55,.73,-y) if field else .033
    row.append(_face(Vector2(x*s,y),depth,false))
   if s<0: row.reverse()
   mask.append(row)
  skin(mask,[COCOA,COCOA,COCOA,COCOA,COCOA,CREAM],false)
 head = finish(parent,"Head",at)
 # Keep an explicit, symmetric contour in the reduced model. One continuous
 # cheek surface joins the two halves under the nose and rolls into the chin.
 var outline := []
 var count := 20 if field else 48
 for i in count:
  var a := i*TAU/count
  var x := 1.015*cos(a)
  var y := -.853-.432*sin(a)+.198*pow(cos(a),2)
  y -= smoothstep(0,.54,-sin(a))*.103*exp(-pow((absf(x)-.51)/.32,2))
  outline.append(Vector2(x,y))
 _patch(Vector2(0,-.814),outline,.063,MILK,1,true,.012,3 if field else 12)
 var nose := _face(NOSE,.085,true)
 if field:
  oval(nose,Vector3(.139,.102,.107),INK,7,3)
 else:
  oval(nose,Vector3(.138,.097,.106),INK,14)
  oval(nose+Vector3(-.04,.04,.083),Vector3(.031,.016,.018),WHITE,8,4)
 finish(head,"Muzzle")
 _eye(-1,"R")
 _eye(1,"L")
 _smiles()

func _brow(u: float) -> float:
 return -.345 + .96*smoothstep(.0,.45,u) - .576*pow(u,6)

func _ear(s: int) -> void:
 var shape := [Vector2(.86,1.32),Vector2(1.15,1.68),Vector2(1.74,2.087),
     Vector2(2.14,2.25),Vector2(2.262,2.217),Vector2(2.308,2.09),
     Vector2(2.275,1.65),Vector2(2.185,1.098),Vector2(1.94,.533),Vector2(1.40,.87)]
 var rows := []
 for band in [Vector2(.001,-.56),Vector2(.73,-.348),Vector2(1,-.027),
     Vector2(.98,.127),Vector2(.89,.224),Vector2(.765,.268),Vector2(.703,.219),
     Vector2(.58,.152),Vector2(.001,.079)]:
  var row := PackedVector3Array()
  for p: Vector2 in shape:
   var v := Vector2(1.738,1.518).lerp(p,band.x)
   row.append(Vector3(s*v.x*.907,v.y*1.037,band.y+.17*(2-v.x)))
  if s>0: row.reverse()
  rows.append(row)
 skin(rows,[COCOA,COCOA,COCOA,COCOA,COCOA,INK,CREAM,CREAM])

# On the field the colored rings share edges. This prevents thin layers of
# white, liner and iris from breaking through one another on a small face.
func _bands(center: Vector2, outline: Array, widths: Array, colors: Array, height: float, side: int, muzzle := false) -> void:
 var rows := []
 for width: float in widths:
  var row := PackedVector3Array()
  for point: Vector2 in outline:
   var uv := center.lerp(point,width)*Vector2(side,1)
   row.append(_face(uv,height+.024*(1.0-width*width),muzzle))
  if side < 0: row.reverse()
  rows.append(row)
 # Return the ink rim to the underlying surface. The profile of a running
 # character would otherwise show daylight under the eye, iris or nose.
 if colors.back()==INK:
  var inner := PackedVector3Array()
  for point: Vector2 in outline:
   var uv := center.lerp(point,widths.back())*Vector2(side,1)
   inner.append(_face(uv,height-.105,muzzle))
  if side < 0: inner.reverse()
  rows.append(inner)
 skin(rows,colors)

func _field_eye(s: int, suffix: String, center: Vector2, rim: Array) -> void:
 var edge := []
 for i in [0,2,4,5,6,7,9,11,13,15,17,18]:
  edge.append(rim[i])
 _bands(center,edge,[.001,.49,.93,1.05],[WHITE,WHITE,INK],.116,s)
 var lash := _face(Vector2(.69*s,.033),.112,false)
 sweep([lash,lash+Vector3(.45*s,.023,-.25),lash+Vector3(.976*s,.247,-.57)],[.059,.04,.003],[INK],4)
 eyes.append(finish(head,"Eye_"+suffix))
 _bands(IRIS,_oval_points(IRIS,Vector2(.09,.239),-.06,10),[.001,.57,.83,1.0],[INK,SKY,INK],.163,s)
 var light := IRIS+Vector2(-.025*s,.107)
 _bands(light,_oval_points(light,Vector2(.024,.046),0,6),[.001,1.0],[WHITE],.195,s)
 pupils.append(finish(head,"Iris_"+suffix))
 var lid := []
 for i in 5:
  var t := i*.25
  lid.append(_face(Vector2((.131+.583*t)*s,-.259+.168*sin(PI*t)+.06*t),.103,false))
 lid.append(lid.back()+Vector3(.32*s,.14,-.095))
 sweep(lid,[.015,.057,.073,.057,.026,.002],[INK],4)
 lids.append(finish(head,"Wink_"+suffix))

func _eye(s: int, suffix: String) -> void:
 var center := Vector2(.4,-.127)
 # Draw the lashes as tapered sweeps, including the long, lifted outer tip.
 var rim := [Vector2(.087,-.083),Vector2(.107,.034),Vector2(.141,.159),Vector2(.192,.273),
     Vector2(.26,.359),Vector2(.344,.417),Vector2(.44,.436),Vector2(.528,.424),
     Vector2(.607,.374),Vector2(.674,.283),Vector2(.704,.183),Vector2(.714,.06),
     Vector2(.705,-.103),Vector2(.67,-.229),Vector2(.63,-.326),Vector2(.535,-.393),
     Vector2(.338,-.383),Vector2(.198,-.34),Vector2(.103,-.271),Vector2(.082,-.172)]
 for i in rim.size():
  rim[i] = center+(rim[i]-Vector2(.379,-.015))*Vector2(.969,1.054)
 if field:
  _field_eye(s,suffix,center,rim)
  return
 for layer in 3:
  var contour := []
  for v: Vector2 in rim:
   var p := center.lerp(v,[1.063,.962,.94][layer])
   p.y -= [0.0,.025,.048][layer]
   contour.append(p)
  _patch(center,contour,.052+layer*.014,[INK,Color("c4c5dc"),WHITE][layer],s,false,.026,7)
 var path := []
 for v in [Vector2(.69,.045),Vector2(.815,.044),Vector2(1.02,.051),Vector2(1.239,.085)]:
  path.append(_face(Vector2(v.x*s,v.y),.081,false))
 path.append(path[-1]+Vector3(s*.353,.186,-.053))
 sweep(path,[.057,.05,.043,.031,.003],[INK],7)
 eyes.append(finish(head,"Eye_"+suffix))
 _mark(IRIS,Vector2(.09,.239),.121,INK,s,-.06)
 _mark(IRIS,Vector2(.077,.219),.134,BLUE,s,-.06)
 _mark(IRIS-Vector2(0,.048),Vector2(.069,.165),.146,SKY,s,-.06)
 _mark(IRIS+Vector2(-.006,.019),Vector2(.053,.169),.158,INK,s,-.06)
 _mark(IRIS+Vector2(-.026*s,.114),Vector2(.021,.039),.171,WHITE,s,0,2)
 _mark(IRIS+Vector2(.032*s,-.125),Vector2(.009,.015),.17,WHITE,s,0,2)
 pupils.append(finish(head,"Iris_"+suffix))
 var curve := []
 var widths := []
 for j in 15:
  var t := j/14.0
  curve.append(_face(Vector2((.131+.583*t)*s,-.259+.168*sin(PI*t)+.06*t),.081,false))
  widths.append(.015+.056*sin(PI*t))
 curve.append(curve[-1]+Vector3(.32*s,.14,-.095))
 widths.append(.002)
 sweep(curve,widths,[INK],8)
 lids.append(finish(head,"Wink_"+suffix))

func _smiles() -> void:
 var line := []
 for i in 13:
  var t := (i-6)/6.0
  line.append(_face(Vector2(.245*t,-.825+.069*t*t),.091,true))
 if field:
  sweep([line[0],line[3],line[6],line[9],line[12]],[.004,.019,.023,.019,.004],[INK],4)
 else:
  sweep(line,[.001,.008,.013,.017,.019,.02,.021,.02,.019,.017,.013,.008,.001],[INK],7)
 mouths.append(finish(head,"Smirk"))
 var center := Vector2(0,-.856)
 var grin := [Vector2(-.312,-.676),Vector2(-.167,-.716),Vector2(0,-.733),
     Vector2(.167,-.716),Vector2(.312,-.676),Vector2(.313,-.704),Vector2(.285,-.801),
     Vector2(.235,-.918),Vector2(.146,-.998),Vector2(0,-1.035),
     Vector2(-.146,-.998),Vector2(-.235,-.918),Vector2(-.285,-.801),Vector2(-.313,-.704)]
 var tongue := [Vector2(-.221,-.877),Vector2(-.13,-.833),Vector2(0,-.813),
     Vector2(.13,-.833),Vector2(.221,-.877),Vector2(.138,-.963),Vector2(0,-.991),Vector2(-.138,-.963)]
 if field:
  _bands(center,grin,[.001,.55,.84,1.0],[LIP,LIP,INK],.116,1,true)
  _bands(Vector2(0,-.898),tongue,[.001,1.0],[PINK],.15,1,true)
  mouths.append(finish(head,"Laugh"))
  var gasp := Vector2(0,-.834)
  _bands(gasp,_oval_points(gasp,Vector2(.124,.163),0,9),[.001,.79,1.0],[LIP,INK],.147,1,true)
  mouths.append(finish(head,"Gasp"))
  return
 _patch(center,grin,.098,INK,1,true,0,7)
 var inner := []
 for p: Vector2 in grin: inner.append(center.lerp(p,.865))
 _patch(center,inner,.117,LIP,1,true,0,6)
 _patch(Vector2(0,-.898),tongue,.141,PINK,1,true)
 mouths.append(finish(head,"Laugh"))
 var oh := Vector2(0,-.834)
 _patch(oh,_oval_points(oh,Vector2(.124,.163)),.105,INK,1,true)
 _patch(oh,_oval_points(oh,Vector2(.108,.142)),.129,LIP,1,true)
 _patch(oh-Vector2(0,.082),_oval_points(oh-Vector2(0,.082),Vector2(.079,.045)),.147,PINK,1,true)
 mouths.append(finish(head,"Gasp"))
