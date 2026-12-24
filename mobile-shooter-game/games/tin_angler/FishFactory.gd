class_name FishFactory
extends RefCounted

# clockwork fish, the boat and the angler. fish swim towards -z around their middle

const F := FishBook.Kind

# body, back and fins
const COLORS := {
	F.MINNOW: [Color("a9c4cf"), Color("5f8aa0"), Color("d6e2e2")],
	F.PERCH: [Color("8fae3f"), Color("4c6a2a"), Color("e0662f")],
	F.TROUT: [Color("d08a6a"), Color("7f5a4a"), Color("efc09a")],
	F.CARP: [Color("d99a2e"), Color("96601c"), Color("f2c75c")],
	F.PIKE: [Color("5d8f5a"), Color("35593c"), Color("a9c46a")],
	F.EEL: [Color("6a5a8c"), Color("3f3660"), Color("9a86c0")],
	F.CATFISH: [Color("8a6f66"), Color("54423e"), Color("bf9f8f")],
	F.SWORDFISH: [Color("4a78b8"), Color("2a4a80"), Color("9cc0e6")],
}
const BRASS := Color("e2b23c")
const INK := Color("1c2026")
const WOOD := Color("8a5a34")
const COAT := Color("e0b02e")


static func fish(kind: FishBook.Kind) -> ArrayMesh:
	var key := "fish_%d" % kind
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var body: Color = COLORS[kind][0]
	var back: Color = COLORS[kind][1]
	var fin: Color = COLORS[kind][2]
	var st := MeshFactory.begin()
	match kind:
		F.MINNOW:
			_hull(st, [[-0.6, 0.1, 0.14], [-0.25, 0.26, 0.3], [0.2, 0.2, 0.24], [0.42, 0.06, 0.1]], body, back)
			_tail(st, 0.42, 0.3, 0.34, fin)
		F.PERCH:
			_hull(st, [[-0.75, 0.12, 0.2], [-0.3, 0.42, 0.58], [0.25, 0.3, 0.42], [0.5, 0.08, 0.14]], body, back)
			_tail(st, 0.5, 0.36, 0.5, fin)
			_back_fin(st, -0.4, 0.3, 0.28, 0.34, fin)
			_side_fins(st, -0.25, 0.2, 0.3, fin)
		F.TROUT:
			_hull(st, [[-0.9, 0.12, 0.18], [-0.45, 0.36, 0.44], [0.35, 0.28, 0.34], [0.62, 0.08, 0.14]], body, back)
			_tail(st, 0.62, 0.34, 0.56, fin)
			_back_fin(st, -0.1, 0.24, 0.22, 0.24, back)
			_side_fins(st, -0.35, 0.17, 0.26, fin)
		F.CARP:
			_hull(st, [[-1.0, 0.2, 0.26], [-0.45, 0.66, 0.76], [0.25, 0.6, 0.66], [0.66, 0.12, 0.2]], body, back)
			_tail(st, 0.66, 0.42, 0.72, fin)
			_back_fin(st, -0.35, 0.66, 0.4, 0.26, back)
			_side_fins(st, -0.4, 0.32, 0.36, fin)
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(side * 0.16, -0.12, -1.02), Vector3(0.05, 0.05, 0.22), fin)
		F.PIKE:
			_hull(st, [[-1.35, 0.16, 0.1], [-0.85, 0.3, 0.3], [0.5, 0.34, 0.4], [0.95, 0.1, 0.16]], body, back)
			_tail(st, 0.95, 0.36, 0.56, fin)
			_back_fin(st, 0.45, 0.4, 0.22, 0.3, fin)
			_side_fins(st, 0.5, 0.18, 0.24, fin)
			_side_fins(st, -0.6, 0.15, 0.2, fin)
		F.EEL:
			for i in 5:
				var x := sin(i * 1.5) * 0.18
				MeshFactory.box(st, Vector3(x, 0, -1.05 + i * 0.5), Vector3(0.28 - i * 0.03, 0.28 - i * 0.03, 0.6), body if i % 2 else back,
						Vector2(0.7, 1.0), Basis(Vector3.UP, cos(i * 1.5) * -0.4))
			MeshFactory.box(st, Vector3(0, 0.0, -1.38), Vector3(0.2, 0.16, 0.2), fin)
			_eyes(st, -1.2, 0.15)
		F.CATFISH:
			_hull(st, [[-1.35, 0.62, 0.26], [-0.8, 0.86, 0.5], [0.2, 0.46, 0.46], [1.0, 0.1, 0.2]], body, back)
			_tail(st, 1.0, 0.4, 0.5, fin)
			_back_fin(st, -0.5, 0.26, 0.34, 0.3, back)
			_side_fins(st, -0.6, 0.42, 0.42, fin)
			for side: float in [-1.0, 1.0]:
				MeshFactory.limb(st, Vector3(side * 0.28, 0, -1.3), Vector3(side * 0.95, 0.02, -1.75), 0.06, fin)
				MeshFactory.limb(st, Vector3(side * 0.12, -0.05, -1.35), Vector3(side * 0.34, -0.02, -1.95), 0.06, fin)
		F.SWORDFISH:
			_hull(st, [[-1.05, 0.14, 0.18], [-0.5, 0.5, 0.6], [0.5, 0.42, 0.48], [1.25, 0.1, 0.16]], body, back)
			MeshFactory.box(st, Vector3(0, 0, -1.55), Vector3(0.07, 0.07, 1.1), fin)
			_tail(st, 1.25, 0.34, 1.1, back)
			_back_fin(st, -0.25, 0.5, 0.72, 0.34, back)
			_side_fins(st, -0.3, 0.26, 0.42, back)
	return MeshFactory.store(key, st)


# sticks out of the water on every one of them. turns while the fish still has strength
static func winder() -> ArrayMesh:
	var mesh := MeshFactory.cached("fish_key")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0.18, 0), Vector3(0.1, 0.4, 0.1), BRASS.darkened(0.3))
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.24, 0.5, 0), Vector3(0.34, 0.42, 0.1), BRASS, Vector2(0.8, 1.0))
		MeshFactory.box(st, Vector3(side * 0.24, 0.5, 0), Vector3(0.12, 0.16, 0.12), INK)
	MeshFactory.box(st, Vector3(0, 0.42, 0), Vector3(0.18, 0.16, 0.12), BRASS.lightened(0.2))
	return MeshFactory.store("fish_key", st)


static func boat() -> ArrayMesh:
	var mesh := MeshFactory.cached("angler_boat")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var ribs := [[-2.5, 0.12, 0.3], [-1.6, 0.8, 0.12], [-0.4, 1.12, 0.0], [1.4, 1.12, 0.0], [2.6, 0.92, 0.06]]
	for i in ribs.size() - 1:
		var a: Array = ribs[i]
		var b: Array = ribs[i + 1]
		for side: float in [-1.0, 1.0]:
			var top := [Vector3(side * a[1], 0.68 + a[2], a[0]), Vector3(side * b[1], 0.68 + b[2], b[0])]
			var low := [Vector3(side * a[1] * 0.72, -0.25, a[0]), Vector3(side * b[1] * 0.72, -0.25, b[0])]
			for wall: Array in [[1.0, Color("b5483a")], [0.86, WOOD.darkened(0.25)]]:
				var by: float = wall[0]
				var inside := Vector3(0, 0, (a[0] + b[0]) * 0.5) if by == 1.0 else Vector3(side * 6.0, 0.5, (a[0] + b[0]) * 0.5)
				var quad := [top[0], top[1], low[1], low[0]].map(func(at: Vector3) -> Vector3: return Vector3(at.x * by, at.y, at.z))
				MeshFactory.tri(st, quad[0], quad[1], quad[2], wall[1], inside)
				MeshFactory.tri(st, quad[0], quad[2], quad[3], wall[1], inside)
			MeshFactory.limb(st, top[0], top[1], 0.13, Color("efe6ce"))
	MeshFactory.box(st, Vector3(0, 0.3, 0.45), Vector3(1.8, 0.1, 4.3), WOOD.darkened(0.1), Vector2(1.0, 0.9))
	for z: float in [0.9, 2.0]:
		MeshFactory.box(st, Vector3(0, 0.58, z), Vector3(1.9, 0.1, 0.42), WOOD.lightened(0.12))
	MeshFactory.box(st, Vector3(0, 0.55, 2.62), Vector3(1.7, 0.8, 0.12), Color("8f372c"))
	# outboard motor, its crank is the one on the deck of the console
	MeshFactory.box(st, Vector3(0, 0.98, 2.92), Vector3(0.52, 0.5, 0.62), Color("3d86c6"), Vector2(0.8, 0.8))
	MeshFactory.box(st, Vector3(0, 0.3, 2.95), Vector3(0.16, 1.0, 0.2), Color("4a5058"))
	# tackle box and a bucket
	MeshFactory.box(st, Vector3(0.45, 0.79, 1.98), Vector3(0.6, 0.32, 0.36), Color("5da850"))
	MeshFactory.cone(st, Vector3(-0.5, 0.34, 1.4), 0.22, 0.3, 0.42, 6, Color("a9b0bb"))
	return MeshFactory.store("angler_boat", st)


# from the hips up, facing -z. holds the rod in front of the belly
static func angler() -> ArrayMesh:
	var mesh := MeshFactory.cached("angler_body")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0.34, 0), Vector3(0.66, 0.72, 0.42), COAT, Vector2(1.08, 1.0))
	MeshFactory.box(st, Vector3(0, 0.04, 0), Vector3(0.72, 0.14, 0.48), COAT.darkened(0.25))
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.2, 0.42, 0.22), Vector3(0.09, 0.62, 0.03), Color("3d6a94"))
	MeshFactory.box(st, Vector3(0, 0.84, 0), Vector3(0.32, 0.3, 0.32), MeshFactory.SKIN)
	MeshFactory.cone(st, Vector3(0, 0.96, 0), 0.62, 0.52, 0.07, 6, Color("cdb377"))
	MeshFactory.cone(st, Vector3(0, 1.02, 0), 0.32, 0.24, 0.24, 6, Color("dcc48a"))
	MeshFactory.box(st, Vector3(0, 1.06, 0), Vector3(0.6, 0.07, 0.5), Color("b5483a"))
	MeshFactory.limb(st, Vector3(0.4, 0.6, 0), Vector3(0.24, 0.3, -0.5), 0.2, COAT.darkened(0.1))
	MeshFactory.limb(st, Vector3(-0.4, 0.6, 0), Vector3(0.08, 0.42, -0.62), 0.2, COAT.darkened(0.1))
	return MeshFactory.store("angler_body", st)


static func leg() -> ArrayMesh:
	var mesh := MeshFactory.cached("angler_leg")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, -0.3, 0), Vector3(0.26, 0.62, 0.28), Color("3d6a94"))
	MeshFactory.box(st, Vector3(0, -0.62, -0.06), Vector3(0.3, 0.2, 0.44), Color("4b3f36"))
	return MeshFactory.store("angler_leg", st)


# drum and handle, turns with the crank on the console
static func reel() -> ArrayMesh:
	var mesh := MeshFactory.cached("angler_reel")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3.ZERO, Vector3(0.24, 0.34, 0.34), Color("6b7377"))
	MeshFactory.box(st, Vector3(0.18, 0.12, 0), Vector3(0.06, 0.4, 0.09), Color("a9b0bb"))
	MeshFactory.box(st, Vector3(0.27, 0.3, 0), Vector3(0.2, 0.13, 0.13), Color("e65231"))
	return MeshFactory.store("angler_reel", st)


# one piece of the rod, unit length towards -z
static func rod_piece() -> ArrayMesh:
	var mesh := MeshFactory.cached("angler_rod")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0, -0.5), Vector3(1, 1, 1.08), Color("d8702c"))
	MeshFactory.box(st, Vector3(0, 0, -0.98), Vector3(1.4, 1.4, 0.12), Color("efe6ce"))
	return MeshFactory.store("angler_rod", st)


static func bobber() -> ArrayMesh:
	var mesh := MeshFactory.cached("angler_float")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.cone(st, Vector3(0, -0.2, 0), 0.1, 0.27, 0.22, 6, Color("efe6ce"))
	MeshFactory.cone(st, Vector3(0, 0.02, 0), 0.27, 0.12, 0.26, 6, Color("e65231"))
	MeshFactory.box(st, Vector3(0, 0.44, 0), Vector3(0.07, 0.36, 0.07), Color("efb53a"))
	return MeshFactory.store("angler_float", st)


# a ring of dashes on the water
static func ring() -> ArrayMesh:
	var mesh := MeshFactory.cached("angler_ring")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for i in 8:
		var turned := Basis(Vector3.UP, i * TAU / 8.0)
		MeshFactory.box(st, turned * Vector3(0.8, 0, 0), Vector3(0.13, 0.03, 0.36), Color.WHITE, Vector2.ONE, turned)
	return MeshFactory.store("angler_ring", st)


# cross sections from nose to tail: where, width, height. the upper half is darker
static func _hull(st: SurfaceTool, ribs: Array, body: Color, back: Color) -> void:
	for i in ribs.size() - 1:
		var a := _rib(ribs[i])
		var b := _rib(ribs[i + 1])
		var inside := Vector3(0, 0, (ribs[i][0] + ribs[i + 1][0]) * 0.5)
		for k in a.size():
			var n := (k + 1) % a.size()
			var color := back if k == 0 or k == a.size() - 1 else body
			MeshFactory.tri(st, a[k], a[n], b[n], color, inside)
			MeshFactory.tri(st, a[k], b[n], b[k], color, inside)
	for end: Array in [ribs[0], ribs[-1]]:
		var rim := _rib(end)
		for k in range(1, rim.size() - 1):
			MeshFactory.tri(st, rim[0], rim[k], rim[k + 1], body, Vector3.ZERO)
	_eyes(st, lerpf(ribs[0][0], ribs[1][0], 0.55), lerpf(ribs[0][1], ribs[1][1], 0.55) * 0.5)


# six corners, starting on top
static func _rib(rib: Array) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for corner: Vector2 in [Vector2(0, 0.5), Vector2(0.5, 0.14), Vector2(0.36, -0.3), Vector2(0, -0.5), Vector2(-0.36, -0.3), Vector2(-0.5, 0.14)]:
		points.append(Vector3(corner.x * rib[1], corner.y * rib[2], rib[0]))
	return points


static func _eyes(st: SurfaceTool, z: float, x: float) -> void:
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * x, 0.08, z), Vector3(0.1, 0.13, 0.13), Color("efe6ce"))
		MeshFactory.box(st, Vector3(side * (x + 0.03), 0.09, z), Vector3(0.08, 0.07, 0.07), INK)


# seen from above and from the side
static func _tail(st: SurfaceTool, z: float, long: float, high: float, color: Color) -> void:
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(0, side * high * 0.28, z + long * 0.5), Vector3(0.09, high * 0.5, long), color, Vector2.ONE, Basis(Vector3.RIGHT, side * -0.4))
		MeshFactory.box(st, Vector3(side * high * 0.18, 0, z + long * 0.5), Vector3(high * 0.32, 0.06, long), color, Vector2.ONE, Basis(Vector3.UP, side * 0.4))


static func _back_fin(st: SurfaceTool, z: float, long: float, high: float, up: float, color: Color) -> void:
	MeshFactory.box(st, Vector3(0, up, z), Vector3(0.08, high, long), color, Vector2(1.0, 0.5), Basis(Vector3.RIGHT, 0.3))


static func _side_fins(st: SurfaceTool, z: float, out: float, long: float, color: Color) -> void:
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * (out + long * 0.4), -0.06, z), Vector3(long, 0.06, long * 0.6), color, Vector2.ONE, Basis(Vector3.UP, side * -0.5))
