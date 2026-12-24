class_name RocketFactory
extends RefCounted

# the rocket, its pilot and what floats by

enum Scene { BALLOON, PLANE, ISLE, WHALE, LIGHTHOUSE, SATELLITE, TEAPOT, STATION, ROCK, LANDER, MOON, BEADS, RINGED, STAR, COMET, CRYSTAL }

const CREAM := Color("e4d8b8")
const RED := Color("c8452f")
const TEAL := Color("3f7f88")
const BRASS := Color("d9a93a")
const IRON := Color("33363d")
const DUCK := Color("e0b030")
const BEAK := Color("d8702c")
# cold, fresh, warm, hot, glowing
const NOSES: Array[Color] = [Color("7fa6c4"), Color("a85a50"), Color("c8452f"), Color("e8702a"), Color("ffc24a")]
# out of breath, short of it, fresh, too much of it
const PANES: Array[Color] = [Color("5a4a5e"), Color("54687c"), Color("5f9fae"), Color("9cc8c4")]
const FLAMES: Array[Color] = [Color("e8622a"), Color("ffd25a")]
# from the middle of the rocket down to its nozzle, and up to the foot of its nose
const TAIL := 1.62
const NECK := 1.02
const WINDOW := Vector3(0, 0.42, 0.52)


# upright, the middle at the origin, the window faces +z
static func hull() -> ArrayMesh:
	var mesh := MeshFactory.cached("rocket_hull")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.cone(st, Vector3(0, -TAIL, 0), 0.42, 0.26, 0.3, 8, IRON)
	MeshFactory.cone(st, Vector3(0, -1.34, 0), 0.4, 0.58, 0.4, 10, RED.darkened(0.1))
	MeshFactory.cone(st, Vector3(0, -0.94, 0), 0.58, 0.66, 0.7, 10, CREAM)
	MeshFactory.cone(st, Vector3(0, -0.24, 0), 0.69, 0.69, 0.14, 10, BRASS)
	MeshFactory.cone(st, Vector3(0, -0.1, 0), 0.66, 0.62, 0.74, 10, CREAM.lightened(0.05))
	MeshFactory.cone(st, Vector3(0, 0.64, 0), 0.62, 0.5, 0.3, 10, CREAM)
	MeshFactory.cone(st, Vector3(0, 0.94, 0), 0.53, 0.51, 0.08, 10, BRASS)
	# checks around the belly
	for i in 10:
		var turned := Basis(Vector3.UP, TAU * i / 10.0)
		if i % 2:
			MeshFactory.box(st, turned * Vector3(0, -0.5, 0.61), Vector3(0.3, 0.2, 0.06), TEAL, Vector2.ONE, turned)
	for i in 4:
		var turned := Basis(Vector3.UP, TAU * (i + 0.5) / 4.0)
		var fin: Array[Vector3] = [Vector3(0.5, -0.62, 0), Vector3(1.12, -1.36, 0), Vector3(1.12, -1.78, 0), Vector3(0.38, -1.3, 0)]
		_plate(st, fin, 0.12, RED, turned)
	# the rim of the window
	for i in 8:
		var turned := Basis(Vector3.BACK, TAU * i / 8.0)
		MeshFactory.box(st, WINDOW + Vector3(0, 0, 0.1) + turned * Vector3(0, 0.37, 0), Vector3(0.34, 0.1, 0.16), BRASS, Vector2.ONE, turned)
	# pipes the steam leaves by
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.72, 0.12, 0), Vector3(0.24, 0.12, 0.12), IRON)
		MeshFactory.box(st, Vector3(side * 0.84, 0.2, 0), Vector3(0.16, 0.22, 0.16), IRON)
	return MeshFactory.store("rocket_hull", st)


# a plate standing on the x axis, four corners in order
static func _plate(st: SurfaceTool, corners: Array[Vector3], thick: float, color: Color, turned: Basis) -> void:
	var half := Vector3(0, 0, thick * 0.5)
	var inside := Vector3.ZERO
	for corner in corners:
		inside += corner / 4.0
	inside = turned * inside
	for way: float in [-1.0, 1.0]:
		MeshFactory.tri(st, turned * (corners[0] + half * way), turned * (corners[1] + half * way), turned * (corners[2] + half * way), color, inside)
		MeshFactory.tri(st, turned * (corners[0] + half * way), turned * (corners[2] + half * way), turned * (corners[3] + half * way), color, inside)
	for i in 4:
		var a := corners[i]
		var b := corners[(i + 1) % 4]
		MeshFactory.tri(st, turned * (a + half), turned * (b + half), turned * (b - half), color.darkened(0.2), inside)
		MeshFactory.tri(st, turned * (a + half), turned * (b - half), turned * (a - half), color.darkened(0.2), inside)


# glows the more the hotter it gets
static func nose(heat: int) -> ArrayMesh:
	var key := "rocket_nose_%d" % heat
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var tone := NOSES[heat]
	MeshFactory.cone(st, Vector3.ZERO, 0.5, 0.34, 0.42, 10, tone)
	MeshFactory.cone(st, Vector3(0, 0.42, 0), 0.34, 0.08, 0.42, 10, tone.lightened(0.08))
	MeshFactory.cone(st, Vector3(0, 0.84, 0), 0.06, 0.05, 0.26, 5, IRON)
	MeshFactory.cone(st, Vector3(0, 1.08, 0), 0.1, 0.1, 0.16, 6, BRASS)
	return MeshFactory.store(key, st)


static func pane(air: int) -> ArrayMesh:
	var key := "rocket_pane_%d" % air
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for i in 8:
		var a := Vector3(cos(TAU * i / 8.0), sin(TAU * i / 8.0), 0) * 0.36
		var b := Vector3(cos(TAU * (i + 1) / 8.0), sin(TAU * (i + 1) / 8.0), 0) * 0.36
		MeshFactory.tri(st, Vector3.ZERO, a, b, PANES[air], Vector3.FORWARD)
	return MeshFactory.store(key, st)


# only the head, it looks out of the window. gasps when the air is short
static func pilot(is_gasping: bool) -> ArrayMesh:
	var key := "rocket_pilot_%s" % is_gasping
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var tone := DUCK.lerp(Color("7a8ab0"), 0.5) if is_gasping else DUCK
	MeshFactory.box(st, Vector3(0, 0.02, 0), Vector3(0.4, 0.36, 0.26), tone, Vector2(0.8, 0.8))
	MeshFactory.box(st, Vector3(0, 0.21, 0), Vector3(0.36, 0.1, 0.24), RED.darkened(0.15), Vector2(0.7, 0.7))
	MeshFactory.box(st, Vector3(0, -0.06, 0.18), Vector3(0.22, 0.05, 0.16), BEAK, Vector2(0.8, 0.8))
	MeshFactory.box(st, Vector3(0, -0.17 if is_gasping else -0.115, 0.16), Vector3(0.2, 0.05, 0.13), BEAK.darkened(0.2))
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.1, 0.07, 0.13), Vector3(0.1, 0.12, 0.04), Color("f2ead2"))
		MeshFactory.box(st, Vector3(side * 0.1, 0.06, 0.155), Vector3(0.05, 0.07, 0.02), IRON)
	return MeshFactory.store(key, st)


# the pilot from top to toe, hanging below the cloth
static func jumper() -> ArrayMesh:
	var mesh := MeshFactory.cached("rocket_jumper")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var tones: Array[Color] = [RED, CREAM]
	for i in 8:
		var a := TAU * i / 8.0
		var b := TAU * (i + 1) / 8.0
		var low := [Vector3(cos(a) * 1.25, 2.0, sin(a) * 1.25), Vector3(cos(b) * 1.25, 2.0, sin(b) * 1.25)]
		var mid := [Vector3(cos(a) * 0.86, 2.55, sin(a) * 0.86), Vector3(cos(b) * 0.86, 2.55, sin(b) * 0.86)]
		var top := Vector3(0, 2.8, 0)
		var inside := Vector3(0, 1.6, 0)
		MeshFactory.tri(st, low[0], low[1], mid[1], tones[i % 2], inside)
		MeshFactory.tri(st, low[0], mid[1], mid[0], tones[i % 2], inside)
		MeshFactory.tri(st, mid[0], mid[1], top, tones[i % 2], inside)
		if i % 2:
			MeshFactory.limb(st, Vector3(0, 0.5, 0), low[0], 0.03, IRON)
	MeshFactory.box(st, Vector3(0, 0.0, 0), Vector3(0.5, 0.6, 0.46), DUCK, Vector2(0.75, 0.75))
	MeshFactory.box(st, Vector3(0, 0.48, 0.02), Vector3(0.4, 0.38, 0.36), DUCK, Vector2(0.85, 0.85))
	MeshFactory.box(st, Vector3(0, 0.68, 0.02), Vector3(0.38, 0.1, 0.34), RED.darkened(0.15), Vector2(0.7, 0.7))
	MeshFactory.box(st, Vector3(0, 0.42, 0.28), Vector3(0.24, 0.07, 0.2), BEAK, Vector2(0.8, 0.8))
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.1, 0.54, 0.2), Vector3(0.09, 0.11, 0.05), Color("f2ead2"))
		MeshFactory.box(st, Vector3(side * 0.1, 0.53, 0.23), Vector3(0.05, 0.06, 0.02), IRON)
		MeshFactory.box(st, Vector3(side * 0.3, 0.1, 0), Vector3(0.1, 0.34, 0.26), DUCK.darkened(0.1))
		MeshFactory.box(st, Vector3(side * 0.13, -0.38, 0.05), Vector3(0.16, 0.12, 0.26), BEAK)
	return MeshFactory.store("rocket_jumper", st)


# hangs down from the nozzle, one unit long. drawn without light
static func flame(is_core: bool) -> ArrayMesh:
	var key := "rocket_flame_%s" % is_core
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var wide := 0.2 if is_core else 0.34
	var tone := FLAMES[int(is_core)]
	MeshFactory.cone(st, Vector3(0, -0.3, 0), wide, wide * 0.8, 0.3, 7, tone)
	MeshFactory.cone(st, Vector3(0, -1.0, 0), 0.0, wide, 0.7, 7, tone.darkened(0.06))
	return MeshFactory.store(key, st)


# an island with a tower to hold the rocket, whose nozzle is at the origin
static func gantry() -> ArrayMesh:
	var mesh := MeshFactory.cached("rocket_gantry")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.cone(st, Vector3(0, -0.74, 0), 2.7, 2.6, 0.4, 9, Color("6c7f45"))
	MeshFactory.cone(st, Vector3(0, -3.4, 0), 0.4, 2.5, 2.66, 7, Color("7a6248"))
	MeshFactory.cone(st, Vector3(0, -0.34, 0), 1.2, 1.05, 0.24, 8, Color("6d7076"))
	for i in 4:
		var turned := Basis(Vector3.UP, TAU * i / 4.0)
		MeshFactory.box(st, turned * Vector3(0.62, -0.1, 0), Vector3(0.2, 0.3, 0.2), BRASS, Vector2.ONE, turned)
	for x: float in [-1.75, -1.3]:
		for z: float in [-0.6, -0.15]:
			MeshFactory.box(st, Vector3(x, 1.5, z), Vector3(0.09, 3.7, 0.09), RED)
	for i in 5:
		MeshFactory.box(st, Vector3(-1.525, 0.1 + i * 0.8, -0.375), Vector3(0.56, 0.08, 0.56), RED.darkened(0.15))
	MeshFactory.box(st, Vector3(-1.05, 2.5, -0.3), Vector3(0.7, 0.12, 0.2), BRASS)
	MeshFactory.box(st, Vector3(-1.05, 0.9, -0.3), Vector3(0.7, 0.12, 0.2), BRASS)
	MeshFactory.cone(st, Vector3(-1.525, 3.4, -0.375), 0.14, 0.14, 0.2, 6, Color("f0c850"))
	# a hut to watch from
	MeshFactory.box(st, Vector3(1.6, 0.0, -0.5), Vector3(0.9, 0.7, 0.8), CREAM.darkened(0.12))
	MeshFactory.box(st, Vector3(1.6, 0.48, -0.5), Vector3(1.1, 0.34, 1.0), TEAL, Vector2(0.2, 1.0))
	MeshFactory.box(st, Vector3(1.45, 0.04, -0.08), Vector3(0.3, 0.26, 0.04), Color("3d4a52"))
	return MeshFactory.store("rocket_gantry", st)


# what hits the rocket now and then
static func stone() -> ArrayMesh:
	var mesh := MeshFactory.cached("rocket_stone")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	_lump(st, Vector3.ZERO, 0.42, Color("8a7a66"))
	return MeshFactory.store("rocket_stone", st)


static func _lump(st: SurfaceTool, at: Vector3, size: float, tone: Color) -> void:
	MeshFactory.cone(st, at + Vector3.DOWN * size * 0.9, size * 0.45, size, size * 0.7, 7, tone.darkened(0.14))
	MeshFactory.cone(st, at + Vector3.DOWN * size * 0.2, size, size * 0.9, size * 0.5, 7, tone)
	MeshFactory.cone(st, at + Vector3.UP * size * 0.3, size * 0.9, size * 0.4, size * 0.55, 7, tone.lightened(0.06))


static func scene(kind: Scene) -> ArrayMesh:
	var key := "rocket_scene_%d" % kind
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	match kind:
		Scene.BALLOON:
			MeshFactory.cone(st, Vector3(0, -0.5, 0), 0.24, 0.86, 0.9, 8, Color("c86a40"))
			MeshFactory.cone(st, Vector3(0, 0.4, 0), 0.86, 0.8, 0.5, 8, Color("d8c488"))
			MeshFactory.cone(st, Vector3(0, 0.9, 0), 0.8, 0.3, 0.46, 8, Color("c86a40"))
			MeshFactory.box(st, Vector3(0, -1.2, 0), Vector3(0.44, 0.36, 0.44), Color("8a6440"))
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(side * 0.19, -0.78, 0), Vector3(0.04, 0.56, 0.04), IRON)
		Scene.PLANE:
			MeshFactory.box(st, Vector3(0, 0, 0), Vector3(1.7, 0.42, 0.42), Color("5f8a62"), Vector2(0.85, 0.7))
			MeshFactory.box(st, Vector3(0.94, 0, 0), Vector3(0.22, 0.46, 0.46), BRASS)
			for y: float in [-0.16, 0.46]:
				MeshFactory.box(st, Vector3(0.3, y, 0), Vector3(0.52, 0.07, 2.4), Color("d2c08c"))
			for z: float in [-0.8, 0.8]:
				MeshFactory.box(st, Vector3(0.3, 0.15, z), Vector3(0.06, 0.6, 0.06), IRON)
			MeshFactory.box(st, Vector3(-0.8, 0.32, 0), Vector3(0.34, 0.5, 0.06), Color("d2c08c"), Vector2(0.6, 1.0))
			MeshFactory.box(st, Vector3(-0.8, 0.08, 0), Vector3(0.32, 0.06, 0.9), Color("d2c08c"))
			MeshFactory.box(st, Vector3(1.1, 0, 0), Vector3(0.05, 1.1, 0.12), IRON)
		Scene.ISLE:
			_island(st, 1.7, Color("6c7f45"))
			MeshFactory.box(st, Vector3(-0.3, 0.45, 0), Vector3(1.0, 0.9, 0.9), Color("c0ac84"))
			MeshFactory.box(st, Vector3(-0.3, 1.2, 0), Vector3(1.3, 0.64, 1.2), Color("a05544"), Vector2(0.1, 1.0))
			MeshFactory.cone(st, Vector3(0.95, 0, 0.1), 0.4, 0.0, 1.5, 5, Color("4f7040"))
		Scene.WHALE:
			MeshFactory.box(st, Vector3(0.2, 0, 0), Vector3(2.2, 1.0, 1.1), Color("5f8496"), Vector2(0.8, 0.7))
			MeshFactory.box(st, Vector3(0.24, -0.52, 0), Vector3(1.9, 0.18, 0.9), Color("bcb8a4"))
			MeshFactory.box(st, Vector3(-1.2, 0.08, 0), Vector3(0.9, 0.46, 0.5), Color("5f8496").darkened(0.08))
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(-1.8, 0.34, side * 0.4), Vector3(0.5, 0.12, 0.62), Color("4d7082"))
				MeshFactory.box(st, Vector3(0.3, -0.3, side * 0.8), Vector3(0.6, 0.1, 0.6), Color("4d7082"))
				MeshFactory.box(st, Vector3(0.95, 0.12, side * 0.52), Vector3(0.16, 0.18, 0.08), IRON)
			MeshFactory.box(st, Vector3(-0.1, 0.72, 0), Vector3(0.1, 0.44, 0.1), BRASS)
			MeshFactory.box(st, Vector3(-0.1, 0.98, 0), Vector3(1.4, 0.05, 0.16), BRASS)
		Scene.LIGHTHOUSE:
			_island(st, 1.3, Color("8d8a80"))
			MeshFactory.cone(st, Vector3.ZERO, 0.62, 0.5, 1.0, 7, Color("cbbfa4"))
			MeshFactory.cone(st, Vector3(0, 1.0, 0), 0.5, 0.42, 0.8, 7, Color("a8523e"))
			MeshFactory.cone(st, Vector3(0, 1.8, 0), 0.42, 0.36, 0.7, 7, Color("cbbfa4"))
			MeshFactory.box(st, Vector3(0, 2.7, 0), Vector3(0.44, 0.4, 0.44), Color("e8c050"))
			MeshFactory.box(st, Vector3(0, 3.02, 0), Vector3(0.66, 0.26, 0.66), Color("a8523e"), Vector2(0.2, 0.2))
		Scene.SATELLITE:
			MeshFactory.box(st, Vector3.ZERO, Vector3(0.6, 0.86, 0.6), Color("b09a5a"))
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(side * 0.42, 0, 0), Vector3(0.3, 0.07, 0.07), IRON)
				for i in 2:
					MeshFactory.box(st, Vector3(side * (0.92 + i * 0.68), 0, 0), Vector3(0.62, 0.9, 0.06), Color("4f6f9c").darkened(0.1 * i))
			MeshFactory.cone(st, Vector3(0, 0.43, 0), 0.05, 0.4, 0.26, 7, Color("c4c0b0"))
			MeshFactory.box(st, Vector3(0, 0.8, 0), Vector3(0.06, 0.4, 0.06), RED)
		Scene.TEAPOT:
			MeshFactory.cone(st, Vector3(0, -0.5, 0), 0.42, 0.66, 0.4, 8, Color("5f8f88"))
			MeshFactory.cone(st, Vector3(0, -0.1, 0), 0.66, 0.4, 0.5, 8, Color("5f8f88").lightened(0.08))
			MeshFactory.box(st, Vector3(0, 0.5, 0), Vector3(0.18, 0.2, 0.18), BRASS)
			MeshFactory.limb(st, Vector3(0.5, -0.2, 0), Vector3(1.05, 0.34, 0), 0.17, Color("5f8f88"))
			MeshFactory.box(st, Vector3(-0.82, 0.22, 0), Vector3(0.4, 0.1, 0.12), IRON)
			MeshFactory.box(st, Vector3(-0.98, -0.04, 0), Vector3(0.1, 0.5, 0.12), IRON)
			MeshFactory.box(st, Vector3(-0.78, -0.28, 0), Vector3(0.4, 0.1, 0.12), IRON)
		Scene.STATION:
			var side_on := Basis(Vector3.BACK, PI * 0.5)
			for i in 8:
				var turned := Basis(Vector3.UP, TAU * i / 8.0)
				MeshFactory.box(st, turned * Vector3(0, 0, 1.7), Vector3(1.44, 0.4, 0.4), Color("a8a89c") if i % 2 else Color("b5654a"), Vector2.ONE, turned)
			MeshFactory.box(st, Vector3.ZERO, Vector3(3.2, 0.14, 0.14), IRON)
			MeshFactory.box(st, Vector3.ZERO, Vector3(0.14, 0.14, 3.2), IRON)
			MeshFactory.cone(st, Vector3(0, -0.8, 0), 0.5, 0.5, 1.6, 7, Color("c8bc9c"))
			MeshFactory.box(st, side_on * Vector3(1.05, 0, 0), Vector3(0.1, 0.6, 0.1), BRASS)
		Scene.ROCK:
			_lump(st, Vector3.ZERO, 0.8, Color("8d8676"))
			MeshFactory.box(st, Vector3(0.3, 0.1, 0.72), Vector3(0.34, 0.3, 0.12), Color("6d6759"))
			MeshFactory.box(st, Vector3(-0.32, -0.26, 0.66), Vector3(0.22, 0.2, 0.12), Color("6d6759"))
		Scene.LANDER:
			MeshFactory.cone(st, Vector3(0, -0.1, 0), 0.7, 0.62, 0.42, 8, BRASS.darkened(0.1))
			MeshFactory.box(st, Vector3(0, 0.6, 0), Vector3(0.8, 0.6, 0.7), Color("b0aca0"), Vector2(0.7, 0.7))
			for i in 4:
				var turned := Basis(Vector3.UP, TAU * (i + 0.5) / 4.0)
				MeshFactory.limb(st, turned * Vector3(0.5, 0, 0), turned * Vector3(1.0, -0.7, 0), 0.08, IRON)
				MeshFactory.box(st, turned * Vector3(1.0, -0.72, 0), Vector3(0.3, 0.06, 0.3), BRASS, Vector2.ONE, turned)
		Scene.MOON:
			_ball(st, 1.5, 9, 6, Color("b5a988"), Color("a2967a"))
			for spot: Array in [[0.5, 0.4, 0.42], [-0.7, -0.1, 0.34], [0.1, -0.7, 0.3]]:
				var out := Vector3(spot[0], spot[1], 0)
				out.z = sqrt(1.5 * 1.5 - out.length_squared())
				var turned := Basis.looking_at(-out.normalized(), Vector3.UP)
				MeshFactory.box(st, out * 0.95, Vector3(spot[2] * 1.8, spot[2] * 1.8, 0.12), Color("877c64"), Vector2.ONE, turned)
		Scene.BEADS:
			var tones: Array[Color] = [Color("b5574a"), Color("c8a04a"), Color("5f8f84"), Color("8a6a9c")]
			for i in 4:
				var at := Vector3((i - 1.5) * 0.92, sin(i * 1.3) * 0.2, 0)
				MeshFactory.cone(st, at + Vector3.DOWN * 0.36, 0.2, 0.4, 0.36, 6, tones[i])
				MeshFactory.cone(st, at, 0.4, 0.2, 0.36, 6, tones[i].lightened(0.1))
		Scene.RINGED:
			_ball(st, 1.2, 8, 5, Color("b57a50"), Color("c49a68"))
			for i in 14:
				var a := TAU * i / 14.0
				var b := TAU * (i + 1) / 14.0
				for way: float in [-1.0, 1.0]:
					var rim: Array[Vector3] = [Vector3(cos(a), 0, sin(a)) * 1.55, Vector3(cos(b), 0, sin(b)) * 1.55, Vector3(cos(b), 0, sin(b)) * 2.3, Vector3(cos(a), 0, sin(a)) * 2.3]
					var tone := Color("cbb68c") if i % 2 else Color("b89f7c")
					MeshFactory.tri(st, rim[0], rim[1], rim[2], tone, Vector3.UP * way)
					MeshFactory.tri(st, rim[0], rim[2], rim[3], tone, Vector3.UP * way)
		Scene.STAR:
			for i in 10:
				var a := TAU * i / 10.0
				var b := TAU * (i + 1) / 10.0
				var from := Vector3(sin(a), cos(a), 0) * (1.1 if i % 2 == 0 else 0.48)
				var to := Vector3(sin(b), cos(b), 0) * (1.1 if i % 2 else 0.48)
				for way: float in [-1.0, 1.0]:
					MeshFactory.tri(st, from, to, Vector3(0, 0, 0.36 * way), Color("d8b04a") if i % 2 else Color("e6c468"), Vector3.ZERO)
		Scene.COMET:
			_lump(st, Vector3.ZERO, 0.6, Color("e0c070"))
			for i in 3:
				var tone: Color = [Color("c87850"), Color("a8648c"), Color("74589c")][i]
				MeshFactory.box(st, Vector3((i - 1) * 0.3, 1.3 + (i % 2) * 0.4, 0), Vector3(0.24, 2.0 + (i % 2) * 0.8, 0.1), tone, Vector2(0.2, 1.0))
		Scene.CRYSTAL:
			for i in 6:
				var lean := Basis.from_euler(Vector3([0.0, 0.7, -0.6, 0.2, 2.8, -2.7][i], 0, [0.05, -0.6, 0.6, 1.3, 0.4, -0.5][i]))
				var tall: float = [2.0, 1.4, 1.5, 1.2, 1.5, 1.2][i]
				MeshFactory.box(st, lean * Vector3(0, tall * 0.5, 0), Vector3(0.5, tall, 0.5), [Color("9a82c4"), Color("b490c0"), Color("7f78bc")][i % 3], Vector2(0.15, 0.15), lean)
	return MeshFactory.store(key, st)


static func _ball(st: SurfaceTool, radius: float, sides: int, rings: int, tone: Color, other: Color) -> void:
	for r in rings:
		var from := PI * r / rings
		var to := PI * (r + 1) / rings
		for i in sides:
			var a := TAU * i / sides
			var b := TAU * (i + 1) / sides
			var points: Array[Vector3] = []
			for corner: Vector2 in [Vector2(from, a), Vector2(from, b), Vector2(to, b), Vector2(to, a)]:
				points.append(Vector3(sin(corner.x) * cos(corner.y), cos(corner.x), sin(corner.x) * sin(corner.y)) * radius)
			var paint := other if r % 2 else tone
			if r > 0:
				MeshFactory.tri(st, points[0], points[1], points[2], paint, Vector3.ZERO)
			if r < rings - 1:
				MeshFactory.tri(st, points[0], points[2], points[3], paint, Vector3.ZERO)


static func _island(st: SurfaceTool, radius: float, grass: Color) -> void:
	MeshFactory.cone(st, Vector3(0, -0.3, 0), radius, radius * 0.94, 0.3, 7, grass)
	MeshFactory.cone(st, Vector3(0, -2.0, 0), 0.2, radius * 0.9, 1.7, 6, Color("6d5a46").lerp(grass, 0.25))
