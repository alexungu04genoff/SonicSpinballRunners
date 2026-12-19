extends RefCounted
## Sweep closed water contours through pose anchors. All parts share one depth-writing
## surface, so changing the order of the limbs never changes the refracted view.

# Every pose has the same topology. Reuse connectivity across frames.
static var strips := {}
var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var indices := PackedInt32Array()
var gameplay := false


func sweep(path: Array, radii: Array, axis := Vector3.RIGHT, aspect := 1.0, sides := 12) -> void:
    # Cut the corners of long contours once. Keep the pointed fingertips sharp.
    if gameplay:
        # Keep every authored joint and reserve the broadest sections for the torso.
        sides = 8 if sides >= 14 else (6 if sides >= 12 else 4)
    elif path.size() >= 6:
        var curve := [path.front()]
        var widths := [radii.front()]
        for i in range(1, path.size()-1):
            for neighbor: int in [i-1,i+1]:
                curve.append(path[i].lerp(path[neighbor],.23))
                widths.append(lerpf(radii[i],radii[neighbor],.23))
        curve.append(path.back())
        widths.append(radii.back())
        path = curve
        radii = widths
    var start := vertices.size()
    var across := axis
    for i in path.size():
        var tangent: Vector3 = (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
        var depth := tangent.cross(across).normalized()
        if depth.is_zero_approx():
            depth = tangent.cross(Vector3.UP if absf(tangent.y) < .9 else Vector3.BACK).normalized()
        across = depth.cross(tangent)
        var radius: float = radii[i]
        for j in sides:
            var a := TAU * j / sides
            vertices.append(path[i] + radius * (across * cos(a) + depth * sin(a) * aspect))
    _connect(start, path.size(), sides)


func crown(head: Transform3D, bend: float, flick: float) -> void:
    # Each ring stores height, half-width, half-depth and forward offset.
    var rings := [
        Vector4(-.161,0,0,.131), Vector4(-.143,.087,.088,.093),
        Vector4(-.089,.168,.161,.053), Vector4(-.021,.218,.193,.025),
        Vector4(.048,.236,.214,.027), Vector4(.081,.251,.237,.029),
        Vector4(.124,.244,.232,.030), Vector4(.184,.213,.209,.029),
        Vector4(.255,.172,.177,.024), Vector4(.319,.144,.142,.019),
        Vector4(.383,.115,.119,.021), Vector4(.489,.085,.092,.032),
        Vector4(.609,.061,.071,.044), Vector4(.64,.046,.054,.044),
        Vector4(.653,0,0,.044)]
    var start := vertices.size()
    var sides := 12 if gameplay else 28
    for ring: Vector4 in rings:
        var lean := smoothstep(.19,.65,ring.x)
        var brow := exp(-pow((ring.x-.08)/.09,2))
        for j in sides:
            var a := TAU*j/sides
            var point := Vector3(ring.y*cos(a) + flick*lean, ring.x, ring.w - ring.z*sin(a) + bend*lean)
            point.y -= .102*brow*pow(maxf(0,-sin(a)),5.0)
            vertices.append(head * point)
    _connect(start,rings.size(),sides)


func pool(radius: float, phase: float, lift: float) -> void:
    var start := vertices.size()
    var sides := 48
    for ring in 12:
        var r := 1.0 if ring == 0 else .987 * (1.0 - (ring-1) * .1)
        for j in sides:
            var a := TAU * j / sides
            var wave := sin(5.0 * a + phase) + .55 * sin(3.0 * a - phase)
            var distance := radius * r * (1.0 + .071 * wave * r)
            var y := .009 + .065 * (1.0 - r * r) + .018 * sin(16.0 * r - phase * 3.0) * r
            y += lift * pow(1.0 - r * r, 5) + .012 * wave * r
            var level := .007 if ring == 0 else maxf(.024, y)
            vertices.append(Vector3(cos(a) * distance, level, -sin(a) * distance * .84))
    _connect(start, 12, sides)
    # A thin underside keeps the pool visible when orbiting below the floor.
    var bottom := vertices.size()
    vertices.append(Vector3(0,.007,0))
    normals.append(Vector3.DOWN)
    for j in sides:
        indices.append_array(PackedInt32Array([bottom,start+j,start+(j+1)%sides]))


func _connect(start: int, count: int, sides: int) -> void:
    var key := Vector3i(start,count,sides)
    if not strips.has(key):
        var strip := PackedInt32Array()
        for i in count-1:
            var base := start + sides * i
            for j in sides:
                var a := base + j
                var b := base + (j + 1) % sides
                strip.append_array(PackedInt32Array([a,a+sides,b,b,a+sides,b+sides]))
        strips[key] = strip
    indices.append_array(strips[key])
    for i in count:
        var ring := start + sides * i
        for j in sides:
            var a := ring + j
            var b := ring + (j + 1) % sides
            var along := vertices[a if i == count - 1 else a + sides] - vertices[a if i == 0 else a - sides]
            var around := vertices[b] - vertices[ring + (j + sides - 1) % sides]
            if around.is_zero_approx():
                var shift := sides if i == 0 else -sides
                around = vertices[b + shift] - vertices[ring + (j + sides - 1) % sides + shift]
            normals.append(around.cross(along).normalized())


func bake() -> ArrayMesh:
    var arrays := []
    arrays.resize(Mesh.ARRAY_MAX)
    arrays[Mesh.ARRAY_VERTEX] = vertices
    arrays[Mesh.ARRAY_NORMAL] = normals
    arrays[Mesh.ARRAY_INDEX] = indices
    var mesh := ArrayMesh.new()
    mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
    return mesh
