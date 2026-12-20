extends "res://experiments/visual_lab/paint_atlas.gd"
## Local paint for the hinged plates, bearings and sensors. Mirrored panels
## share one swatch. Reflections follow each lens in the same direction.
const Shell = preload("res://experiments/visual_lab/emerl/source/shell.gd")

func map(part: String, color: Color, p: Vector3, n: Vector3) -> Vector2:
 var curved := Vector2(.5+n.x*.5,.5-n.y*.5)
 if color==Shell.GLASS:
  if absf(p.x)<.33: return tile(_glass,Vector2(.5+p.x*1.77,.5-(p.y-.35)*1.03))
  return tile(_glass,Vector2(.5+(p.x-.91*signf(p.x))*.87,.5-(p.y+.46)*1.09))
 if part=="Head":
  if color==Shell.GOLD and absf(p.x)<1.0:
   return tile(_crest,Vector2(.5+p.x*.636,(2.87-p.y)/3.72))
  if color==Shell.PALE: return tile(_dome,Vector2(.5+p.x*.34,.5-p.y*.37))
  if color==Shell.BONE: return tile(_jaw,Vector2(.5+p.x*.48,(-p.y-.5)*1.1))
 if part.begins_with("Shutter"):
  return tile(_shutter,Vector2(.5+p.x*1.59,.5-p.y*.95))
 if part=="Spine1":
  if color==Shell.PALE: return tile(_chest,Vector2(.5+p.x*.48,(1.72-p.y)*.72))
  if color==Shell.BONE: return tile(_stud,curved)
 if part.begins_with("Foot_"):
  var arc := atan2(p.z-.54,absf(p.x)*1.59)/PI+.5
  if color==Shell.PALE: return tile(_toe,Vector2(arc,(.12-p.y)*1.42))
  if color==Shell.GOLD: return tile(_sole,Vector2(arc,(-p.y-.671)*3.42))
 if part.begins_with("ForeArm_") and color==Shell.PALE:
  return tile(_bracer,Vector2(atan2(absf(p.x),p.z)/PI,-p.y-.21))
 if part.begins_with("Calf_"):
  if color==Shell.PALE: return tile(_shin,Vector2(atan2(absf(p.x),p.z)/PI,(-p.y-.12)*.78))
  if color==Shell.BONE: return tile(_enamel,Vector2(.5+p.x*1.35,.5-(p.y+.173)*1.35))
 if color==Shell.PALE: return tile(_enamel,curved)
 if color==Shell.GOLD: return tile(_brass,curved)
 if color==Shell.LINK: return tile(_joint,curved)
 if color==Shell.DARK: return tile(_socket,curved)
 if color==Shell.HONEY: return tile(_bronze,curved)
 return tile(color)

func _glass(p: Vector2) -> Color:
 var edge := (p-Vector2(.5,.5)).length()
 var shade := .82-p.y*.65-.72*pow(edge,2)
 var glass := tones(Color("143570"),Color("119dea"),Color("87f9ff"),shade)
 glass = glass.lerp(Color("49e6ff"),.9*spot(p,Vector2(.56,.762),Vector2(.231,.063)))
 var flash := spot(p,Vector2(.391,.318),Vector2(.132,.126))
 var glint := spot(p,Vector2(.585,.286),Vector2(.04,.044))
 return glass.lerp(Color("f0ffff"),flash+glint)

func _crest(p: Vector2) -> Color:
 var x := absf(2*p.x-1)
 var shade := .78-.47*x-.35*p.y+.18*spot(p,Vector2(.42,.34),Vector2(.073,.34))
 var paint := tones(Color("9b4017"),Color("ef7908"),Color("ffce46"),shade)
 var edge := x-.09-.84*p.y
 paint = paint.darkened(.17*smoothstep(.03,.07,edge))
 return paint.lightened(.19*(1-smoothstep(.0,.058,absf(edge))))

func _dome(p: Vector2) -> Color:
 var x := absf(2*p.x-1)
 var shade := 1.07-.43*x-.69*p.y-.29*smoothstep(.57,.77,p.y)
 return tones(Color("9e4719"),Color("e7a743"),Color("ffdf8a"),shade)

func _jaw(p: Vector2) -> Color:
 var shade := 1.02-.67*p.y-.5*absf(p.x-.5)-.38*(1-smoothstep(.06,.32,p.y))
 var panel := tones(Color("915e40"),Color("d9b786"),Color("fff1cb"),shade)
 return panel.darkened(.41*(1.0-smoothstep(.002,.012,absf(p.x-.5))))

func _shutter(p: Vector2) -> Color:
 var t := 1.1-(p-Vector2(.42,.37)).length()*1.42
 return _plate(p,.49,tones(Color("7f3714"),Color("df9331"),Color("ffe07d"),t))

# A recessed cut with a narrow lower lip. Keep the line wide enough to
# survive minification on the selector and in the playfield camera.
func _plate(p: Vector2, height: float, base: Color) -> Color:
 var d := p.y-height
 var groove := base.darkened(.45*(1-smoothstep(.005,.031,absf(d))))
 return groove.lightened(.31*(1-smoothstep(.001,.028,absf(d-.035))))

func _chest(p: Vector2) -> Color:
 var x := absf(2*p.x-1)
 var shade := .98-.56*x-.31*p.y-.48*(1-smoothstep(.06,.32,p.y))
 var plate := tones(Color("913f17"),Color("e79a36"),Color("ffde83"),shade)
 for stud: Vector2 in [Vector2(0,.403),Vector2(.257,.651)]:
  var d := ((Vector2(x,p.y)-stud)*Vector2(1,1.3)).length()
  if d<.174: return plate.darkened(.47)
  if d<.2: return plate.lightened(.32)
 return _plate(p,.895-.39*x,plate)

func _stud(p: Vector2) -> Color:
 return tones(Color("78553d"),Color("d2c19a"),Color("fff4d8"),1.1-(p-Vector2(.39,.36)).length()*1.39)

func _toe(p: Vector2) -> Color:
 var t := .38+.44*p.x-.29*p.y+.24*spot(p,Vector2(.907,.53),Vector2(.176,.138))
 var paint := tones(Color("893818"),Color("de8622"),Color("ffdc75"),t)
 return _plate(p,.91,_plate(Vector2(p.y,p.x),.626+.115*p.y,paint))

func _sole(p: Vector2) -> Color:
 var paint := tones(Color("713218"),Color("c35c0e"),Color("f79d1d"),.75-.55*p.y+.15*p.x)
 if p.y>.45 and absf(p.x-.48)<.078 and absf(p.x-.48)>.025: return paint.darkened(.5)
 return paint

func _bracer(p: Vector2) -> Color:
 var t := .72-.36*absf(2*p.x-1)-.37*pow(2*p.y-1,2)
 var paint := tones(Color("924119"),Color("e39427"),Color("ffdd7d"),t)
 if p.x>.384 and p.x<.61 and absf(p.y-.7)<.105:
  return _plate(p,.633, _plate(p,.729,paint))
 return _plate(p,.81+.13*absf(2*p.x-1),paint)

func _shin(p: Vector2) -> Color:
 var t := .85-.55*p.x-.26*p.y-.34*(1-smoothstep(.03,.38,p.y))
 var paint := tones(Color("953f1d"),Color("e4942a"),Color("ffdb74"),t)
 if p.x<.034: return paint.darkened(.42)
 if p.x<.069: return paint.lightened(.27)
 var rivet := (p-Vector2(.422,.263)).length()
 if rivet<.036: return paint.darkened(.48)
 if rivet<.065: return paint.lightened(.32)
 return _plate(p,.863-.19*absf(2*p.x-1),paint)

func _enamel(p: Vector2) -> Color:
 return tones(Color("97441c"),Color("eba839"),Color("ffdd7d"),.91-.63*p.y-1.11*pow(p.x-.45,2))

func _brass(p: Vector2) -> Color:
 return tones(Color("903615"),Color("e67909"),Color("ffbd39"),1.08-(p-Vector2(.4,.324)).length()*1.33)

func _bronze(p: Vector2) -> Color:
 return tones(Color("652d16"),Color("ad550d"),Color("e9981b"),.87-.65*p.y-.76*pow(p.x-.5,2))

func _joint(p: Vector2) -> Color:
 return tones(Color("211928"),Color("534433"),Color("917852"),.89-.62*p.y-1.51*pow(p.x-.42,2))

func _socket(p: Vector2) -> Color:
 return tones(Color("15111a"),Color("30242a"),Color("604836"),.76-.62*p.y-.81*pow(p.x-.46,2))
