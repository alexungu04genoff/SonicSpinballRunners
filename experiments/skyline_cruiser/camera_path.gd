extends RefCounted
## Demo Skyline runs along Z. Looking across the board from +X puts smaller rows on the right.
const PERIOD := 150.0
const ARRIVE := 29.0
const DEPART := 39.0
const TURN := 82.0
const LEFT := 31.35
const RIGHT := 4.8
const FOV := 35.124725

# Integrate a smoothstep speed curve. Most of each leg travels at a steady
# speed, with zero speed and acceleration where the camera changes direction.
static func _leg(elapsed: float, duration: float) -> float:
 const EASE := 6.0
 var edge := minf(elapsed, duration - elapsed)
 var u := edge / EASE
 var travel := edge - EASE * 0.5
 if edge < EASE:
  travel = EASE * u * u * u * (1.0 - 0.5 * u)
 var progress := travel / (duration - EASE)
 return progress if elapsed < duration * 0.5 else 1.0 - progress

static func apply(camera: Camera3D, seconds: float, spot: Vector3, froggy: bool) -> void:
 var t := fposmod(seconds, PERIOD)
 var z := spot.z
 if t < ARRIVE:
  z = lerpf(LEFT, spot.z, _leg(t, ARRIVE))
 elif t >= TURN:
  z = lerpf(RIGHT, LEFT, _leg(t - TURN, PERIOD - TURN))
 elif t > DEPART:
  z = lerpf(spot.z, RIGHT, _leg(t - DEPART, TURN - DEPART))

 var phase := TAU * t / PERIOD
 var wide := sin(PI * (t - TURN) / (PERIOD - TURN)) if t > TURN else 0.0
 wide *= wide
 var terrace := exp(-pow((z - 12.38) / 1.6, 2.0))
 var target := Vector3(3.55, 1.10 + 0.045 * sin(phase * 3.0) - 0.10 * terrace, z)
 var distance := 4.81 + 0.38 * terrace + 0.42 * wide
 var yaw := 4.58 + 2.8 * sin(phase * 2.0) - 7.0 * wide
 var pitch := 12.0 + 0.65 * sin(phase * 3.0) + 1.1 * wide

 # Dolly to the fishing ledge only on the outward pass. Keep drifting during
 # the ten-second hold, leaving space on the left for the rod and its float.
 var focus := smoothstep(ARRIVE - 8.0, ARRIVE, t) * (1.0 - smoothstep(DEPART, DEPART + 8.0, t))
 var drift := smoothstep(ARRIVE - 4.0, DEPART + 4.0, t)
 var close := spot + Vector3(0, 0.34, 0.17)
 if not froggy:
  close += Vector3(0, 0.17, -0.45)
 target = target.lerp(close, focus)
 distance = lerpf(distance, (2.24 if froggy else 2.65) - 0.18 * drift, focus)
 yaw = lerpf(yaw, 18.5 + 6.0 * drift, focus)
 pitch = lerpf(pitch, 8.5 if froggy else 4.0, focus)
 var direction := Vector3.RIGHT.rotated(Vector3.BACK, deg_to_rad(pitch)).rotated(Vector3.DOWN, deg_to_rad(yaw))
 camera.fov = FOV
 camera.position = target + direction * distance
 camera.look_at(target)
 # Keep the approved baseline framing, with the subject at 57% screen height.
 camera.position += camera.basis.y * (0.14 * distance * tan(deg_to_rad(FOV * 0.5)))
