extends RefCounted
## Offline albedo atlas for the two joint-built rigs. Keep a single material
## and pad each painted tile with its edge colors for bilinear filtering.
const SIZE := 256
const BORDER := 3
var image := Image.create_empty(SIZE,SIZE,false,Image.FORMAT_RGB8)
var cells := {}
var columns: int
var side: int

func _init(count: int) -> void:
 columns = count
 side = SIZE / columns

# Give each brush (or solid pigment) one tile, reused by both sides of the rig.
func tile(brush: Variant, uv := Vector2(.5,.5)) -> Vector2:
 var span := side-2*BORDER-1
 if not cells.has(brush):
  var index := cells.size()
  assert(index < columns*columns, "Out of paint tiles")
  var corner := Vector2i(index%columns,index/columns)*side
  cells[brush] = Vector2(corner)+Vector2.ONE*(BORDER+.5)
  if brush is Color:
   image.fill_rect(Rect2i(corner,Vector2i.ONE*side),brush)
  else:
   for y in side:
    for x in side:
     var point := Vector2(x-BORDER,y-BORDER)/span
     image.set_pixelv(corner+Vector2i(x,y),brush.call(point.clampf(0,1)))
 return (cells[brush]+uv.clampf(0,1)*span)/SIZE

# Broad steps in the painted shadows survive a small portrait and a moving ball.
func tones(shadow: Color, base: Color, light: Color, value: float) -> Color:
 var t := snappedf(clampf(value,0,1),.125)
 return shadow.lerp(base,2*t) if t<.5 else base.lerp(light,2*t-1)

func spot(p: Vector2, center: Vector2, radius: Vector2) -> float:
 return 1.0-smoothstep(.72,1.0,((p-center)/radius).length())
