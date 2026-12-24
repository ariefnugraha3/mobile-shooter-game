class_name KiteFactory
extends RefCounted

# kites of painted tin with a key in the middle, the becak and everybody who holds a string.
# kites lie flat, their nose towards +y and their face towards +z

const TIN := Color("aab3ba")
const DARK := Color("2f3238")
const BRASS := Color("cf9f38")
const WOOD := Color("7d5838")
const CREAM := Color("e9dfc4")
const SKIN := Color("c98f63")
const MINE := Color("e2452f")
const COATS := [Color("3c78b8"), Color("3f8f55"), Color("8a4f9a"), Color("c07a2c")]
const FACES := {
	KiteDuel.Kind.DIAMOND: [Color("3c78b8"), Color("e9dfc4")],
	KiteDuel.Kind.FISH: [Color("2f9a86"), Color("f0b43a")],
	KiteDuel.Kind.MOTH: [Color("8a4f9a"), Color("e8a8b8")],
	KiteDuel.Kind.DRAGON: [Color("3f8f3f"), Color("e9d24a")],
}


static func mine() -> ArrayMesh:
	var mesh := MeshFactory.cached("kite_mine")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	_diamond(st, MINE, Color("f2c23c"), 1.0)
	return MeshFactory.store("kite_mine", st)


static func rival(kind: KiteDuel.Kind) -> ArrayMesh:
	var key := "kite_rival_%d" % kind
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var paint: Color = FACES[kind][0]
	var light: Color = FACES[kind][1]
	var st := MeshFactory.begin()
	match kind:
		KiteDuel.Kind.DIAMOND:
			_diamond(st, paint, light, 0.94)
		KiteDuel.Kind.FISH:
			_sail(st, [Vector2(0, 0.95), Vector2(0.42, 0.45), Vector2(0.36, -0.2), Vector2(0.12, -0.55), Vector2(-0.12, -0.55), Vector2(-0.36, -0.2), Vector2(-0.42, 0.45)], 0.0, paint)
			_sail(st, [Vector2(0.1, -0.45), Vector2(0.55, -1.05), Vector2(0, -0.8), Vector2(-0.55, -1.05), Vector2(-0.1, -0.45)], 0.02, light)
			_sail(st, [Vector2(0.4, 0.3), Vector2(0.78, -0.12), Vector2(0.34, -0.1)], 0.01, light)
			_sail(st, [Vector2(-0.4, 0.3), Vector2(-0.34, -0.1), Vector2(-0.78, -0.12)], 0.01, light)
			for i in 2:
				_sail(st, [Vector2(-0.34, 0.1 - i * 0.24), Vector2(0, 0.22 - i * 0.24), Vector2(0.34, 0.1 - i * 0.24), Vector2(0, 0.06 - i * 0.24)], 0.03, light)
			_eyes(st, 0.2, 0.52)
		KiteDuel.Kind.MOTH:
			for side: float in [-1.0, 1.0]:
				_sail(st, [Vector2(0, 0.35), Vector2(side * 0.55, 0.85), Vector2(side * 1.15, 0.7), Vector2(side * 0.95, 0.1), Vector2(0, -0.05)], 0.0, paint)
				_sail(st, [Vector2(0, 0.0), Vector2(side * 0.85, 0.0), Vector2(side * 0.7, -0.62), Vector2(side * 0.3, -0.72), Vector2(0, -0.3)], 0.01, paint.darkened(0.2))
				_sail(st, _ring(Vector2(side * 0.72, 0.45), 0.2), 0.03, light)
				_sail(st, _ring(Vector2(side * 0.5, -0.32), 0.14), 0.03, light)
				_spar(st, Vector2(0, 0.55), Vector2(side * 0.28, 1.05))
			MeshFactory.box(st, Vector3(0, 0.05, 0.05), Vector3(0.17, 1.15, 0.12), DARK, Vector2(0.7, 1.0))
		_:
			_sail(st, _ring(Vector2(0, 0.35), 0.82, 8), 0.0, paint)
			_sail(st, _ring(Vector2(0, 0.35), 0.6, 8), 0.02, light)
			_sail(st, [Vector2(-0.4, -0.02), Vector2(0.4, -0.02), Vector2(0.26, -0.3), Vector2(-0.26, -0.3)], 0.04, Color("c2352c"))
			for i in 4:
				MeshFactory.box(st, Vector3((i - 1.5) * 0.18, -0.08, 0.06), Vector3(0.1, 0.12, 0.03), CREAM)
			for side: float in [-1.0, 1.0]:
				_sail(st, [Vector2(side * 0.4, 0.95), Vector2(side * 0.95, 1.45), Vector2(side * 0.72, 0.8)], 0.01, BRASS)
				_sail(st, [Vector2(side * 0.78, 0.3), Vector2(side * 1.35, 0.1), Vector2(side * 0.72, -0.1)], 0.0, Color("c2352c"))
			_eyes(st, 0.3, 0.55, 1.6)
	_key(st)
	return MeshFactory.store(key, st)


# one bow of a tail
static func bow(color: Color) -> ArrayMesh:
	var key := "kite_bow_%s" % color.to_html()
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	_sail(st, [Vector2(0, 0), Vector2(0.2, 0.13), Vector2(0.2, -0.13)], 0.0, color)
	_sail(st, [Vector2(0, 0), Vector2(-0.2, -0.13), Vector2(-0.2, 0.13)], 0.0, color)
	return MeshFactory.store(key, st)


# a link of the dragon
static func link(is_odd: bool) -> ArrayMesh:
	var key := "kite_link_%d" % int(is_odd)
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	_sail(st, _ring(Vector2.ZERO, 0.36, 8), 0.0, FACES[KiteDuel.Kind.DRAGON][int(is_odd)])
	_sail(st, [Vector2(0.3, 0.1), Vector2(0.62, 0.0), Vector2(0.3, -0.1)], 0.0, Color("c2352c"))
	_sail(st, [Vector2(-0.3, 0.1), Vector2(-0.3, -0.1), Vector2(-0.62, 0.0)], 0.0, Color("c2352c"))
	return MeshFactory.store(key, st)


# drives to the right, without its wheels. the bench is at the front
static func becak() -> ArrayMesh:
	var mesh := MeshFactory.cached("kite_becak")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var paint := Color("2f7f8f")
	MeshFactory.box(st, Vector3(0.62, 0.52, 0), Vector3(1.15, 0.12, 1.3), WOOD)
	MeshFactory.box(st, Vector3(0.62, 0.7, 0), Vector3(0.9, 0.24, 1.16), Color("b4402f"))
	MeshFactory.box(st, Vector3(0.1, 1.02, 0), Vector3(0.14, 0.86, 1.2), Color("b4402f"), Vector2.ONE, Basis(Vector3.BACK, 0.12))
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(0.6, 0.86, side * 0.64), Vector3(1.0, 0.42, 0.07), paint)
		MeshFactory.box(st, Vector3(0.6, 0.9, side * 0.69), Vector3(0.5, 0.2, 0.03), Color("f0bc34"))
		MeshFactory.box(st, Vector3(0.62, 0.42, side * 0.5), Vector3(0.1, 0.24, 0.08), DARK)
	MeshFactory.box(st, Vector3(1.22, 0.44, 0), Vector3(0.3, 0.07, 1.1), DARK)
	# frame, saddle and handlebar behind it
	MeshFactory.limb(st, Vector3(0.1, 0.55, 0), Vector3(-1.05, 0.5, 0), 0.09, paint)
	MeshFactory.limb(st, Vector3(-0.62, 0.52, 0), Vector3(-0.8, 1.12, 0), 0.08, paint)
	MeshFactory.box(st, Vector3(-0.8, 1.17, 0), Vector3(0.4, 0.09, 0.24), DARK)
	MeshFactory.box(st, Vector3(-0.08, 1.4, 0), Vector3(0.07, 0.07, 0.9), TIN)
	return MeshFactory.store("kite_becak", st)


# spins about z
static func wheel() -> ArrayMesh:
	var mesh := MeshFactory.cached("kite_wheel")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for i in 10:
		var a := TAU * i / 10.0
		var b := TAU * (i + 1) / 10.0
		var p := Vector2(cos(a), sin(a))
		var q := Vector2(cos(b), sin(b))
		for z: float in [-0.045, 0.045]:
			_quad(st, p * 0.36, p * 0.45, q * 0.45, q * 0.36, z, DARK)
		var middle := Vector3(0, 0, 0)
		MeshFactory.tri(st, Vector3(p.x * 0.45, p.y * 0.45, -0.045), Vector3(p.x * 0.45, p.y * 0.45, 0.045), Vector3(q.x * 0.45, q.y * 0.45, 0.045), DARK, middle)
		MeshFactory.tri(st, Vector3(p.x * 0.45, p.y * 0.45, -0.045), Vector3(q.x * 0.45, q.y * 0.45, 0.045), Vector3(q.x * 0.45, q.y * 0.45, -0.045), DARK, middle)
	for i in 3:
		MeshFactory.box(st, Vector3.ZERO, Vector3(0.76, 0.05, 0.03), TIN, Vector2.ONE, Basis(Vector3.BACK, PI * i / 3.0))
	return MeshFactory.store("kite_wheel", st)


# pedals, looks to the right. straw hat
static func driver() -> ArrayMesh:
	var mesh := MeshFactory.cached("kite_driver")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.cone(st, Vector3(0, 0, 0), 0.23, 0.19, 0.56, 7, Color("d8d2c0"))
	MeshFactory.box(st, Vector3(0, 0.72, 0), Vector3(0.3, 0.3, 0.3), SKIN)
	MeshFactory.box(st, Vector3(0.155, 0.75, 0.08), Vector3(0.02, 0.07, 0.05), DARK)
	MeshFactory.box(st, Vector3(0.155, 0.75, -0.08), Vector3(0.02, 0.07, 0.05), DARK)
	MeshFactory.cone(st, Vector3(0, 0.84, 0), 0.42, 0.0, 0.26, 9, Color("d3ac5e"))
	for side: float in [-1.0, 1.0]:
		MeshFactory.limb(st, Vector3(0.05, 0.44, side * 0.22), Vector3(0.68, 0.24, side * 0.34), 0.1, SKIN)
		MeshFactory.limb(st, Vector3(0.0, 0.0, side * 0.13), Vector3(0.36, -0.3, side * 0.13), 0.13, Color("3a4a66"))
		MeshFactory.limb(st, Vector3(0.36, -0.3, side * 0.13), Vector3(0.2, -0.66, side * 0.13), 0.1, SKIN)
	return MeshFactory.store("kite_driver", st)


# somebody with a string, 1.6 high, looks up at the sky. the arms come extra
static func flier(look: int) -> ArrayMesh:
	var key := "kite_flier_%d" % look
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var coat: Color = MINE if look < 0 else COATS[look % COATS.size()]
	var st := MeshFactory.begin()
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.12, 0.24, 0), Vector3(0.15, 0.48, 0.17), Color("3b4356"))
		MeshFactory.box(st, Vector3(side * 0.12, 0.05, 0.05), Vector3(0.17, 0.1, 0.27), DARK)
	MeshFactory.cone(st, Vector3(0, 0.44, 0), 0.27, 0.21, 0.52, 8, coat)
	MeshFactory.box(st, Vector3(0, 0.62, 0), Vector3(0.44, 0.09, 0.44), CREAM, Vector2(0.94, 0.94))
	var tilt := Basis(Vector3.RIGHT, 0.35)
	MeshFactory.box(st, Vector3(0, 1.13, 0.0), Vector3(0.34, 0.32, 0.32), SKIN, Vector2.ONE, tilt)
	if look < 0:
		MeshFactory.box(st, Vector3(0, 1.31, 0.05), Vector3(0.38, 0.14, 0.36), Color("f0bc34"), Vector2(0.85, 0.85), tilt)
		MeshFactory.box(st, Vector3(0, 1.21, -0.24), Vector3(0.3, 0.05, 0.2), Color("f0bc34"), Vector2.ONE, tilt)
	else:
		MeshFactory.box(st, Vector3(0, 1.31, 0.03), Vector3(0.38, 0.13, 0.36), DARK, Vector2(0.8, 0.8), tilt)
	# the key on the back
	MeshFactory.box(st, Vector3(0, 0.72, 0.28), Vector3(0.05, 0.05, 0.14), BRASS)
	MeshFactory.box(st, Vector3(0, 0.72, 0.37), Vector3(0.3, 0.16, 0.04), BRASS)
	return MeshFactory.store(key, st)


# both arms, stretched along +y from the shoulders, with the can between the hands
static func arms(look: int) -> ArrayMesh:
	var key := "kite_arms_%d" % look
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var coat: Color = MINE if look < 0 else COATS[look % COATS.size()]
	var st := MeshFactory.begin()
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.2, 0.2, 0), Vector3(0.12, 0.42, 0.13), coat.lightened(0.08))
		MeshFactory.box(st, Vector3(side * 0.17, 0.44, 0), Vector3(0.1, 0.14, 0.11), SKIN)
	MeshFactory.box(st, Vector3(0, 0.46, 0), Vector3(0.24, 0.2, 0.2), CREAM)
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.13, 0.46, 0), Vector3(0.04, 0.26, 0.26), BRASS)
	return MeshFactory.store(key, st)


static func cloud(look: int) -> ArrayMesh:
	var key := "kite_cloud_%d" % look
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for i in 4:
		var wide: float = [2.2, 1.7, 1.3, 1.9][(i + look) % 4]
		var at := Vector3((i - 1.5) * 1.25, wide * 0.24, 0)
		MeshFactory.box(st, at, Vector3(wide, wide * 0.5, 0.8), Color(1.0, 1.0, 1.0) if i % 2 else Color(0.94, 0.95, 0.96), Vector2(0.62, 0.8))
	return MeshFactory.store(key, st)


static func _diamond(st: SurfaceTool, paint: Color, light: Color, size: float) -> void:
	var nose := Vector2(0, 1.0) * size
	var tail := Vector2(0, -0.85) * size
	var wing := Vector2(0.86, 0.2) * size
	var other := Vector2(-wing.x, wing.y)
	_sail(st, [nose, wing, Vector2.ZERO + Vector2(0, 0.2) * size], 0.0, paint)
	_sail(st, [nose, Vector2(0, 0.2) * size, other], 0.0, paint.lightened(0.12))
	_sail(st, [wing, tail, Vector2(0, 0.2) * size], 0.0, light)
	_sail(st, [other, Vector2(0, 0.2) * size, tail], 0.0, light.darkened(0.08))
	# the nose tells where it will fly
	_sail(st, [nose + Vector2(0, 0.1), Vector2(0.24, 0.72) * size, Vector2(-0.24, 0.72) * size], 0.03, CREAM)
	_sail(st, [tail + Vector2(0, 0.16), Vector2(0.24, -1.12) * size, Vector2(-0.24, -1.12) * size], 0.02, paint)
	_eyes(st, 0.2 * size, 0.4 * size)
	_spar(st, wing, other)
	_spar(st, nose, tail)


static func _eyes(st: SurfaceTool, x: float, y: float, size := 1.0) -> void:
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * x, y, 0.05), Vector3(0.17, 0.17, 0.03) * size, CREAM)
		MeshFactory.box(st, Vector3(side * x, y - 0.02, 0.07), Vector3(0.08, 0.1, 0.03) * size, DARK)


static func _key(st: SurfaceTool) -> void:
	MeshFactory.box(st, Vector3(0, 0.12, 0.1), Vector3(0.07, 0.07, 0.16), BRASS)
	MeshFactory.box(st, Vector3(0, 0.12, 0.19), Vector3(0.34, 0.15, 0.05), BRASS)


static func _spar(st: SurfaceTool, from: Vector2, to: Vector2) -> void:
	var span := to - from
	MeshFactory.box(st, Vector3((from.x + to.x) * 0.5, (from.y + to.y) * 0.5, 0.03), Vector3(span.length(), 0.035, 0.03), WOOD,
			Vector2.ONE, Basis(Vector3.BACK, span.angle()))


static func _ring(center: Vector2, radius: float, sides := 6) -> Array:
	var points := []
	for i in sides:
		points.append(center + Vector2.from_angle(TAU * (i + 0.5) / sides) * radius)
	return points


# flat, seen from the front only
static func _sail(st: SurfaceTool, outline: Array, z: float, color: Color) -> void:
	for i in range(1, outline.size() - 1):
		var a: Vector2 = outline[0]
		var b: Vector2 = outline[i]
		var c: Vector2 = outline[i + 1]
		MeshFactory.tri(st, Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(c.x, c.y, z), color, Vector3(0, 0, -9))


static func _quad(st: SurfaceTool, a: Vector2, b: Vector2, c: Vector2, d: Vector2, z: float, color: Color) -> void:
	var inside := Vector3(0, 0, -z)
	MeshFactory.tri(st, Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(c.x, c.y, z), color, inside)
	MeshFactory.tri(st, Vector3(a.x, a.y, z), Vector3(c.x, c.y, z), Vector3(d.x, d.y, z), color, inside)
