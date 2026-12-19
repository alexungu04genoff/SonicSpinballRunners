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
const SIZE := Vector3(1.916,1.788,1.742)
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
  var bump := exp(-p.x*p.x*2.35-pow((p.y+.565)*2.12,2.0))
  point.z += .436*bump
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
   var p := center.lerp(point,1.055)
   var v := _face(p,.043,true)
   lip.append(v.lerp(_face(p,0,false),.225))
   inner.append(_face(p,-.04,false))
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
   var uv := Vector2(i*TAU/36.0,lerpf(-1.557,1.557,j/20.0))
   # Recess the hidden skull below the mask so a long cheek triangle
   # cannot expose orange fur during a wink.
   var x := absf(wrapf(uv.x,-PI,PI))
   # Follow the same steep brow as the mask. A straight diagonal left the
   # crown intersecting the cheek once the gameplay mesh was simplified.
   var under_mask := x > .10 and x < 1.22 and uv.y > -.8 and uv.y < _brow(x / 1.24) + .04
   ring.append(_face(uv,-.16 if field and under_mask else 0.0,false))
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
    var x := 1.24*u
    var brow := _brow(u)
    var cut := minf(brow-.001,-.07+.148*smoothstep(.09,.59,u)+.05*sin(u*PI))
    var lower := -.827+.486*pow(u,4)
    var y := lerpf(lower,cut,j*.2) if j<=5 else lerpf(cut,brow,(j-5)*.25)
    row.append(_face(Vector2(x*s,y),.060 if field else .033,false))
   if s<0: row.reverse()
   mask.append(row)
  skin(mask,[COCOA,COCOA,COCOA,COCOA,COCOA,CREAM],false)
 # One continuous white cheek surface joins the two halves under the nose.
 var outline := []
 for i in 48:
  var a := i*TAU/48
  var x := 1.222*cos(a)
  var y := -.822-.668*sin(a)
  if sin(a)<0: y -= .113*exp(-pow((absf(x)-.505)/.247,2))+.08
  outline.append(Vector2(x,y))
 _patch(Vector2(0,-.8),outline,.062,MILK,1,true,.012,12)
 var nose := _face(Vector2(0,-.288),.127,true)
 if field:
  # A single broad ink patch cannot lose a detached highlight or leave
  # a triangular gap where a tiny sphere intersects the muzzle.
  var center := Vector2(0,-.294)
  _bands(center, _oval_points(center, Vector2(.088,.064), 0.0, 10), [.001,.68,1.0], [INK], .154, 1, true)
 else:
  oval(nose,Vector3(.143,.094,.12),INK,14)
  oval(nose+Vector3(-.033,.042,.089),Vector3(.046,.021,.022),WHITE,8,4)
 head = finish(parent,"Head",at)
 _eye(-1,"R")
 _eye(1,"L")
 _smiles()

func _brow(u: float) -> float:
 return -.118 + .863*smoothstep(.0,.54,u) - .579*pow(u,7)

func _ear(s: int) -> void:
 var shape := [Vector2(.86,1.32),Vector2(1.15,1.68),Vector2(1.74,2.087),
     Vector2(2.14,2.25),Vector2(2.262,2.217),Vector2(2.308,2.09),
     Vector2(2.275,1.65),Vector2(2.185,1.098),Vector2(1.94,.533),Vector2(1.40,.87)]
 var rows := []
 for band in [Vector2(.01,-.56),Vector2(.73,-.348),Vector2(1,-.027),
     Vector2(.98,.127),Vector2(.89,.224),Vector2(.67,.268),Vector2(.598,.219),
     Vector2(.50,.152),Vector2(.01,.079)]:
  var row := PackedVector3Array()
  for p: Vector2 in shape:
   var v := Vector2(1.738,1.518).lerp(p,band.x)
   row.append(Vector3(s*v.x*.897,v.y*1.044,band.y+.17*(2-v.x)))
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
 skin(rows,colors)

func _field_eye(s: int, suffix: String, center: Vector2, rim: Array) -> void:
 var edge := []
 for i in [0,2,4,5,6,7,9,11,13,15,17,18]:
  edge.append(rim[i])
 _bands(center,edge,[.001,.49,.93,1.05],[WHITE,WHITE,INK],.116,s)
 var lash := _face(Vector2(.73*s,.28),.112,false)
 sweep([lash,lash+Vector3(.34*s,.046,-.25),lash+Vector3(.73*s,.32,-.57)],[.052,.037,.002],[INK],4)
 eyes.append(finish(head,"Eye_"+suffix))
 var dot := Vector2(.337,-.086)
 _bands(dot,_oval_points(dot,Vector2(.115,.292),-.115,10),[.001,.57,.80,1.0],[INK,SKY,INK],.163,s)
 var light := dot+Vector2(-.031*s,.107)
 _bands(light,_oval_points(light,Vector2(.037,.082),0,6),[.001,1.0],[WHITE],.195,s)
 pupils.append(finish(head,"Iris_"+suffix))
 var lid := []
 for i in 5:
  var t := i*.25
  lid.append(_face(Vector2((.147+.63*t)*s,-.128+.168*sin(PI*t)+.06*t),.103,false))
 lid.append(lid.back()+Vector3(.32*s,.14,-.095))
 sweep(lid,[.015,.057,.073,.057,.026,.002],[INK],4)
 lids.append(finish(head,"Wink_"+suffix))

func _eye(s: int, suffix: String) -> void:
 var center := Vector2(.458,.008)
 # Draw the lashes as tapered sweeps, including the long, lifted outer tip.
 var rim := [Vector2(.115,-.072),Vector2(.159,.066),Vector2(.211,.23),Vector2(.276,.382),
     Vector2(.343,.479),Vector2(.433,.54),Vector2(.524,.551),Vector2(.613,.528),
     Vector2(.69,.46),Vector2(.756,.346),Vector2(.788,.225),Vector2(.805,.073),
     Vector2(.801,-.113),Vector2(.77,-.27),Vector2(.718,-.375),Vector2(.59,-.41),
     Vector2(.415,-.38),Vector2(.254,-.33),Vector2(.137,-.254),Vector2(.11,-.155)]
 if field:
  _field_eye(s,suffix,center,rim)
  return
 for layer in 3:
  var contour := []
  for v: Vector2 in rim:
   var p := center.lerp(v,[1.047,.968,.935][layer])
   p.y -= [0.0,.022,.051][layer]
   contour.append(p)
  _patch(center,contour,.052+layer*.014,[INK,Color("c4c5dc"),WHITE][layer],s,false,.026,7)
 var path := []
 for v in [Vector2(.716,.283),Vector2(.828,.279),Vector2(.99,.31),Vector2(1.16,.386)]:
  path.append(_face(Vector2(v.x*s,v.y),.081,false))
 path.append(path[-1]+Vector3(s*.348,.228,-.053))
 sweep(path,[.051,.043,.033,.019,.002],[INK],7)
 eyes.append(finish(head,"Eye_"+suffix))
 var dot := Vector2(.337,-.086)
 _mark(dot,Vector2(.12,.295),.121,INK,s,-.115)
 _mark(dot,Vector2(.099,.274),.134,BLUE,s,-.115)
 _mark(dot-Vector2(0,.044),Vector2(.091,.221),.146,SKY,s,-.115)
 _mark(dot+Vector2(-.009,.008),Vector2(.062,.211),.158,INK,s,-.115)
 _mark(dot+Vector2(-.035*s,.105),Vector2(.034,.079),.171,WHITE,s,0,2)
 _mark(dot+Vector2(.041*s,-.144),Vector2(.017,.027),.17,WHITE,s,0,2)
 pupils.append(finish(head,"Iris_"+suffix))
 var curve := []
 var widths := []
 for j in 15:
  var t := j/14.0
  curve.append(_face(Vector2((.147+.63*t)*s,-.128+.168*sin(PI*t)+.06*t),.081,false))
  widths.append(.015+.056*sin(PI*t))
 curve.append(curve[-1]+Vector3(.32*s,.14,-.095))
 widths.append(.002)
 sweep(curve,widths,[INK],8)
 lids.append(finish(head,"Wink_"+suffix))

func _smiles() -> void:
 var line := []
 for i in 12:
  var t := i/11.0
  line.append(_face(Vector2(-.12+.54*t,-.595+.116*t*t-.046*sin(PI*t)),.104,true))
 if field:
  sweep([line[0],line[3],line[6],line[9],line[11]],[.004,.018,.024,.028,.009],[INK],4)
 else:
  sweep(line,[.002,.01,.014,.017,.02,.021,.022,.023,.024,.027,.028,.009],[INK],7)
 mouths.append(finish(head,"Smirk"))
 var center := Vector2(.116,-.689)
 var grin := [Vector2(-.234,-.545),Vector2(-.079,-.57),Vector2(.092,-.567),
     Vector2(.282,-.525),Vector2(.437,-.466),Vector2(.469,-.489),Vector2(.452,-.557),
     Vector2(.385,-.694),Vector2(.286,-.846),Vector2(.192,-.911),
     Vector2(.103,-.918),Vector2(-.009,-.854),Vector2(-.109,-.694)]
 if field:
  _bands(center,grin,[.001,.55,.84,1.0],[LIP,LIP,INK],.134,1,true)
  _bands(Vector2(.162,-.764),[Vector2(0,-.74),Vector2(.154,-.642),Vector2(.322,-.68),
      Vector2(.185,-.854),Vector2(.063,-.818)],[.001,1.0],[PINK],.194,1,true)
  mouths.append(finish(head,"Laugh"))
  var gasp := Vector2(.067,-.672)
  _bands(gasp,_oval_points(gasp,Vector2(.124,.163),0,9),[.001,.79,1.0],[LIP,INK],.147,1,true)
  mouths.append(finish(head,"Gasp"))
  return
 _patch(center,grin,.098,INK,1,true,0,7)
 var inner := []
 for p: Vector2 in grin: inner.append(center.lerp(p,.865))
 _patch(center,inner,.117,LIP,1,true,0,6)
 _patch(Vector2(.162,-.764),[Vector2(-.014,-.74),Vector2(.057,-.681),
     Vector2(.154,-.642),Vector2(.265,-.634),Vector2(.358,-.656),
     Vector2(.265,-.806),Vector2(.185,-.868),Vector2(.103,-.874),
     Vector2(.018,-.817)],.141,PINK,1,true)
 mouths.append(finish(head,"Laugh"))
 var oh := Vector2(.067,-.672)
 _patch(oh,_oval_points(oh,Vector2(.124,.163)),.105,INK,1,true)
 _patch(oh,_oval_points(oh,Vector2(.108,.142)),.129,LIP,1,true)
 _patch(oh-Vector2(0,.082),_oval_points(oh-Vector2(0,.082),Vector2(.079,.045)),.147,PINK,1,true)
 mouths.append(finish(head,"Gasp"))
