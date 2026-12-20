extends "res://experiments/visual_lab/paint_atlas.gd"
## Paint in joint-local coordinates. The artwork follows the hands, face
## and shoes through the whole clip library, including the reduced mesh.
const Model = preload("res://experiments/visual_lab/marine/source/model.gd")

func map(part: String, color: Color, p: Vector3, n: Vector3) -> Vector2:
 var curved := Vector2(.5+.5*n.x,.5-.5*n.y)
 if part=="Muzzle" and color==Model.MILK:
  return tile(_cheek,Vector2(.5+p.x*.34,(-p.y-.75)*.94))
 if part=="Head":
  if color==Model.FUR: return tile(_coat,Vector2(.5+p.x*.274,.5-p.y*.286))
  if color==Model.CREAM:
   if p.z<.5: return tile(_ear,Vector2((absf(p.x)-1.2)*1.24,2.1-p.y))
   return tile(_brow,Vector2(absf(p.x)*.51,.85-p.y*.7))
  if color==Model.COCOA: return tile(_mask,Vector2(.5+p.x*.23,.5-p.y*.28))
 if part.begins_with("Eye_") and color==Model.WHITE:
  return tile(_eye,Vector2((absf(p.x)-.16)*.86,.36-p.y*.62))
 if part.begins_with("Iris_") and color==Model.SKY:
  return tile(_iris,Vector2((absf(p.x)-.34)*2.5,.043-p.y))
 if part=="Spine1" and color==Model.LIME:
  return tile(_shirt,Vector2(.5+p.x*.462,(1.24-p.y)*.75))
 if part.begins_with("Foot_"):
  if color==Model.LIME:
   # Unfold the toe over its crown. Keep the rear stripe clear of the seam.
   var u := .5+clampf(p.x*.958,-.49,.49) if p.z>0 else .282+.16*absf(p.x)
   var v := (.09-p.y+.496*(p.z-1.023))*.718 if p.z>0 else .2-p.y
   return tile(_shoe,Vector2(u,v))
  if color==Model.ORANGE:
   return tile(_fur,Vector2(.521-.422*p.z,.039-.91*p.y))
  if color==Model.SOLE:
   return tile(_fold,Vector2(.063,.87-.139*n.y))
  if color==Model.SHORTS: return tile(_tread,Vector2(.5+p.x*.64,(p.z+.87)*.376))
 if color==Model.WHITE or color==Model.MILK:
  if part=="Muzzle" or part.begins_with("Iris_"): return tile(color)
  return tile(_fold,curved)
 if color==Model.FUR:
  if part=="Tail1": return tile(_coat,curved)
  return tile(_fur,curved)
 if color==Model.COCOA: return tile(_mask,curved)
 if color==Model.SHORTS: return tile(_shorts,curved)
 if color==Model.SUN or color==Model.GOLD: return tile(_gold,curved)
 if color==Model.LEAF: return tile(Color("256139"))
 return tile(color)

func _coat(p: Vector2) -> Color:
 var u := absf(p.x-.5)
 return tones(Color("bf4517"),Color("ec751b"),Color("ff9f32"),.94-.69*p.y-1.24*u*u)

func _fur(p: Vector2) -> Color:
 return tones(Color("b44317"),Color("e9761d"),Color("ff9c2b"),.84-p.y*.54-1.17*pow(p.x-.5,2))

func _mask(p: Vector2) -> Color:
 return tones(Color("381722"),Color("602b1f"),Color("893e24"),.87-.7*p.y-.61*pow(p.x-.5,2))

func _brow(p: Vector2) -> Color:
 return tones(Color("b06031"),Color("efa754"),Color("ffcf7e"),.96-.42*p.y-.45*pow(p.x,4))

func _ear(p: Vector2) -> Color:
 var t := 1.0-((p-Vector2(.39,.66))*Vector2(1.63,1.06)).length()
 return tones(Color("a24938"),Color("ec9557"),Color("ffd07b"),t)

func _cheek(p: Vector2) -> Color:
 var edge := pow(2*p.x-1,2)
 var shade := .94-.84*p.y-.42*edge-.25*spot(p,Vector2(.5,.086),Vector2(.089,.12))
 return tones(Color("a59b94"),Color("e7e1d8"),Color("fffaec"),shade)

func _eye(p: Vector2) -> Color:
 var edge := ((p-Vector2(.32,.43))*Vector2(1.14,1.56)).length()
 return tones(Color("a0a0a6"),Color("cacacb"),Color("e0dfdd"),.86-.65*edge)

func _iris(p: Vector2) -> Color:
 return tones(Color("11387b"),Color("087cca"),Color("47e7fa"),p.y)

func _shirt(p: Vector2) -> Color:
 var x := absf(p.x-.5)*2
 var shade := .74-.41*x-.23*smoothstep(.57,.98,p.y)-.47*(1-smoothstep(.04,.31,p.y))
 var fold := absf(x-.34-.27*p.y)
 shade -= .19*(1-smoothstep(.012,.091,fold))*smoothstep(.42,.88,p.y)
 var green := tones(Color("23632c"),Color("66ac25"),Color("a7db38"),shade)
 if p.y>.89: return green.darkened(.21)
 if p.y>.845: return green.lightened(.13)
 return green

func _shorts(p: Vector2) -> Color:
 return tones(Color("151424"),Color("282a3e"),Color("45465e"),.91-.63*p.y-1.43*pow(p.x-.5,2))

func _fold(p: Vector2) -> Color:
 var shade := .84-.6*p.y-.69*pow(p.x-.5,2)
 return tones(Color("878491"),Color("c8c8c9"),Color("ecebe7"),shade)

func _gold(p: Vector2) -> Color:
 return tones(Color("ad4b12"),Color("ed9114"),Color("ffe451"),.85-.56*p.y-1.35*pow(p.x-.48,2))

# The toe seam crosses the center just once between each pair of stitches.
const STITCH := [Vector2(.5,.188),Vector2(.5,.389),Vector2(.441,.437),
    Vector2(.558,.521),Vector2(.441,.605),Vector2(.558,.689),Vector2(.5,.737),Vector2(.5,1.03)]

func _shoe(p: Vector2) -> Color:
 var shade := .844-.237*p.y-.736*pow(p.x-.5,2)-.16*smoothstep(.78,1.0,p.y)
 shade -= .235*(1-smoothstep(0,.151,p.y))
 var paint := tones(Color("2e671d"),Color("76b620"),Color("afe52e"),shade)
 # Measure across the line so diagonal segments stay connected after filtering.
 var distance := 1.0
 for i in STITCH.size()-1:
  var nearest := Geometry2D.get_closest_point_to_segment(p,STITCH[i],STITCH[i+1])
  distance = minf(distance,p.distance_to(nearest))
 return paint.darkened(.86*(1.0-smoothstep(.002,.025,distance)))

func _tread(p: Vector2) -> Color:
 var tread := fposmod(p.y-.29*absf(p.x-.5),.2)
 return Color("252236") if tread<.064 else Color("423e50")
