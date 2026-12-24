class_name CastleFactory
extends RefCounted

# the castle on wheels, its catapult and the wind-up army. the army faces +z

const TIN := Color("9aa3ab")
const DARK := Color("33373d")
const WOOD := Color("84613f")
const BRASS := Color("c99a35")
const STONE := Color("a89c84")
const RED := Color("a8402f")
const BLUE := Color("4a5f94")
const PLUM := Color("7c4a7a")
const HIDE := Color("8a5a3a")
const LEAD := {Siege.Load.BOULDER: Color("e8e4d8"), Siege.Load.PEBBLES: Color("f0c040"), Siege.Load.POT: Color("f07030")}
const RING_SIDES := 24


static func unit(kind: Siege.Kind) -> ArrayMesh:
	var key := "castle_unit_%d" % kind
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	match kind:
		Siege.Kind.SOLDIER:
			_knight(st, 0.0, 0.0, RED)
			MeshFactory.box(st, Vector3(0.44, 0.78, 0.24), Vector3(0.07, 0.72, 0.1), Color("d5dbe0"), Vector2(0.4, 1.0))
			MeshFactory.box(st, Vector3(0.44, 0.44, 0.24), Vector3(0.24, 0.07, 0.12), BRASS)
		Siege.Kind.RIDER:
			# a toy horse on a board with wheels
			MeshFactory.box(st, Vector3(0, 0.14, 0), Vector3(0.42, 0.08, 1.3), Color("c4a052"))
			for x: float in [-0.24, 0.24]:
				for z: float in [-0.46, 0.46]:
					MeshFactory.box(st, Vector3(x, 0.12, z), Vector3(0.08, 0.24, 0.24), DARK)
			for x: float in [-0.13, 0.13]:
				for z: float in [-0.34, 0.34]:
					MeshFactory.box(st, Vector3(x, 0.34, z), Vector3(0.11, 0.36, 0.12), HIDE.darkened(0.15))
			MeshFactory.box(st, Vector3(0, 0.66, 0), Vector3(0.4, 0.36, 0.96), HIDE)
			MeshFactory.box(st, Vector3(0, 0.95, 0.5), Vector3(0.22, 0.5, 0.26), HIDE, Vector2.ONE, Basis(Vector3.RIGHT, 0.5))
			MeshFactory.box(st, Vector3(0, 1.12, 0.74), Vector3(0.22, 0.2, 0.42), HIDE.lightened(0.08))
			MeshFactory.box(st, Vector3(0, 1.08, 0.42), Vector3(0.07, 0.4, 0.2), Color("e8d8b0"))
			_knight(st, 0.5, -0.1, Color("d9a62e"))
			MeshFactory.limb(st, Vector3(0.32, 0.98, -0.3), Vector3(0.24, 1.0, 1.3), 0.08, Color("e6e0cc"))
		Siege.Kind.SHIELD:
			_knight(st, 0.0, -0.18, BLUE)
			_board(st, Vector3(0, 0.62, 0.34))
		Siege.Kind.RAM:
			for x: float in [-0.72, 0.72]:
				for z: float in [-0.8, 0.0, 0.8]:
					_wheel(st, Vector3(x, 0.3, z), 0.3)
				for z: float in [-0.95, 0.95]:
					MeshFactory.box(st, Vector3(x * 0.8, 0.85, z), Vector3(0.12, 1.0, 0.12), WOOD.darkened(0.2))
			MeshFactory.box(st, Vector3(0, 0.42, 0), Vector3(1.2, 0.14, 2.2), WOOD.darkened(0.25))
			for side: float in [-1.0, 1.0]:
				for i in 4:
					var z := (i - 1.5) * 0.58
					var tone := RED if i % 2 else RED.darkened(0.22)
					var inside := Vector3(0, 0.6, z)
					MeshFactory.tri(st, Vector3(side * 0.92, 1.18, z - 0.29), Vector3(side * 0.92, 1.18, z + 0.29), Vector3(0, 1.82, z + 0.29), tone, inside)
					MeshFactory.tri(st, Vector3(side * 0.92, 1.18, z - 0.29), Vector3(0, 1.82, z + 0.29), Vector3(0, 1.82, z - 0.29), tone, inside)
			for z: float in [-1.16, 1.16]:
				MeshFactory.tri(st, Vector3(-0.9, 1.18, z), Vector3(0.9, 1.18, z), Vector3(0, 1.8, z), WOOD, Vector3(0, 1.4, 0))
		_:
			for x: float in [-0.86, 0.86]:
				for z: float in [-0.62, 0.62]:
					_wheel(st, Vector3(x, 0.36, z), 0.36)
			MeshFactory.box(st, Vector3(0, 0.42, 0), Vector3(1.6, 0.18, 1.8), WOOD.darkened(0.3))
			for i in 3:
				var wide := 1.56 - i * 0.16
				MeshFactory.box(st, Vector3(0, 0.98 + i * 0.98, 0), Vector3(wide, 0.92, wide), WOOD if i % 2 == 0 else WOOD.lightened(0.1), Vector2(0.95, 0.95))
				MeshFactory.box(st, Vector3(0, 1.45 + i * 0.98, 0), Vector3(wide + 0.1, 0.1, wide + 0.1), WOOD.darkened(0.35))
				if i < 2:
					MeshFactory.box(st, Vector3(0, 1.0 + i * 0.98, wide * 0.5 - 0.01), Vector3(0.34, 0.36, 0.05), DARK)
			MeshFactory.box(st, Vector3(0, 2.98, 0.72), Vector3(1.1, 1.0, 0.1), PLUM, Vector2(0.9, 1.0), Basis(Vector3.RIGHT, -0.12))
			MeshFactory.box(st, Vector3(0, 2.98, 0.79), Vector3(0.34, 0.34, 0.04), BRASS, Vector2.ONE, Basis(Vector3.BACK, PI * 0.25))
			for x: float in [-0.52, 0.52]:
				MeshFactory.box(st, Vector3(x, 3.7, -0.4), Vector3(0.08, 0.7, 0.08), WOOD.darkened(0.3))
				MeshFactory.box(st, Vector3(x + 0.2, 3.9, -0.4), Vector3(0.4, 0.26, 0.04), PLUM)
	return MeshFactory.store(key, st)


# turns about z at its middle
static func key() -> ArrayMesh:
	var mesh := MeshFactory.cached("castle_key")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0, 0.12), Vector3(0.09, 0.09, 0.26), BRASS.darkened(0.25))
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.24, 0, -0.04), Vector3(0.32, 0.34, 0.09), BRASS)
	return MeshFactory.store("castle_key", st)


# swings on two ropes under the roof of the ram
static func log_mesh() -> ArrayMesh:
	var mesh := MeshFactory.cached("castle_log")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.limb(st, Vector3(0, 0, -1.0), Vector3(0, 0, 1.35), 0.34, Color("6e4c30"))
	MeshFactory.limb(st, Vector3(0, 0, 1.3), Vector3(0, 0, 1.72), 0.42, TIN)
	return MeshFactory.store("castle_log", st)


static func shot(load: Siege.Load) -> ArrayMesh:
	var key := "castle_shot_%d" % load
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	match load:
		Siege.Load.BOULDER:
			MeshFactory.cone(st, Vector3(0, -0.4, 0), 0.26, 0.46, 0.34, 7, Color("77726a"))
			MeshFactory.cone(st, Vector3(0, -0.06, 0), 0.46, 0.2, 0.42, 7, Color("8f8a80"))
		Siege.Load.PEBBLES:
			for i in 7:
				var turn := TAU * i / 6.0
				var at := Vector3(cos(turn) * 0.32, sin(i * 2.1) * 0.14, sin(turn) * 0.32) if i < 6 else Vector3(0, 0.16, 0)
				MeshFactory.box(st, at, Vector3.ONE * (0.2 + i % 3 * 0.03), Color("d3ae52") if i % 2 else Color("b8924a"), Vector2(0.7, 0.7), Basis(Vector3.UP, turn))
		_:
			MeshFactory.cone(st, Vector3(0, -0.32, 0), 0.2, 0.36, 0.3, 8, Color("a5522e"))
			MeshFactory.cone(st, Vector3(0, -0.02, 0), 0.36, 0.2, 0.26, 8, Color("b8613a"))
			MeshFactory.cone(st, Vector3(0, 0.22, 0), 0.22, 0.22, 0.08, 8, Color("7c3c22"))
			MeshFactory.cone(st, Vector3(0, 0.28, 0), 0.17, 0.0, 0.42, 5, Color("ffa52e"))
	return MeshFactory.store(key, st)


# lies on the ground where a shot will come down
static func ring(load: Siege.Load) -> ArrayMesh:
	var key := "castle_ring_%d" % load
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var radius: float = Siege.LOADS[load].radius
	for i in RING_SIDES:
		if i % 4 == 3:
			continue
		var a := Vector3(cos(TAU * i / RING_SIDES), 0, sin(TAU * i / RING_SIDES))
		var b := Vector3(cos(TAU * (i + 1) / RING_SIDES), 0, sin(TAU * (i + 1) / RING_SIDES))
		for part: Array in [[radius - 0.2, radius, LEAD[load]], [radius, radius + 0.07, DARK]]:
			MeshFactory.tri(st, a * part[0], b * part[0], b * part[1], part[2], Vector3.DOWN)
			MeshFactory.tri(st, a * part[0], b * part[1], a * part[1], part[2], Vector3.DOWN)
	for turn: float in [0.0, PI * 0.5]:
		MeshFactory.box(st, Vector3.ZERO, Vector3(0.66, 0.02, 0.14), LEAD[load], Vector2.ONE, Basis(Vector3.UP, turn))
	return MeshFactory.store(key, st)


static func dot() -> ArrayMesh:
	var mesh := MeshFactory.cached("castle_dot")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3.ZERO, Vector3.ONE * 0.16, Color("f4f0e2"))
	return MeshFactory.store("castle_dot", st)


# burns on the ground, one unit across
static func fire() -> ArrayMesh:
	var mesh := MeshFactory.cached("castle_fire")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for i in 8:
		var turn := TAU * i / 7.0
		var at := Vector3(cos(turn), 0, sin(turn)) * (0.36 if i < 7 else 0.0)
		var high := 0.5 + (i * 5 % 4) * 0.12 + (0.3 if i == 7 else 0.0)
		MeshFactory.cone(st, at, 0.13, 0.19, high * 0.25, 5, Color("e8481c"))
		MeshFactory.cone(st, at + Vector3(0, high * 0.25, 0), 0.19, 0.0, high * 0.75, 5, Color("ff9a2a") if i % 2 else Color("f2641e"))
	return MeshFactory.store("castle_fire", st)


# deck, towers at the corners and the frame below. its front is at z = Rampart.FRONT
static func castle(wide: float, front: float, back: float, top: float) -> ArrayMesh:
	var mesh := MeshFactory.cached("castle_body")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var middle := (front + back) * 0.5
	var deep := back - front
	MeshFactory.box(st, Vector3(0, 0.36, middle), Vector3(wide * 2.0 + 0.3, 0.26, deep), WOOD.darkened(0.4))
	MeshFactory.box(st, Vector3(0, (top + 0.4) * 0.5, middle), Vector3(wide * 2.0, top - 0.4, deep), STONE.darkened(0.12))
	for i in 9:
		for k in 4:
			MeshFactory.box(st, Vector3((i - 4) * wide * 2.0 / 9.0, top - 0.03, front + (k + 0.5) * deep / 4.0), Vector3(wide * 2.0 / 9.0 - 0.05, 0.1, deep / 4.0 - 0.05),
					STONE if (i + k) % 2 else STONE.darkened(0.1))
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * (wide + 0.1), 0.4, front + 0.35)
		MeshFactory.cone(st, at, 0.72, 0.66, top + 0.7, 8, STONE.darkened(0.06))
		MeshFactory.cone(st, at + Vector3(0, top + 0.7, 0), 0.82, 0.82, 0.24, 8, STONE.lightened(0.08))
		MeshFactory.cone(st, at + Vector3(0, top + 0.94, 0), 0.78, 0.0, 1.05, 8, Color("4f7a4a"))
	return MeshFactory.store("castle_body", st)


# one of the ten blocks along the edge, they fall as the wall weakens
static func merlon() -> ArrayMesh:
	var mesh := MeshFactory.cached("castle_merlon")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0.26, 0), Vector3(0.46, 0.52, 0.36), STONE.lightened(0.14))
	MeshFactory.box(st, Vector3(0, 0.56, 0), Vector3(0.52, 0.12, 0.42), Color("4f7a4a").lightened(0.05))
	return MeshFactory.store("castle_merlon", st)


static func big_wheel() -> ArrayMesh:
	var mesh := MeshFactory.cached("castle_wheel")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	_wheel(st, Vector3.ZERO, 0.62)
	return MeshFactory.store("castle_wheel", st)


# stands on the deck and turns with the aim. shoots towards -z
static func frame() -> ArrayMesh:
	var mesh := MeshFactory.cached("castle_frame")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.5, 0.16, 0), Vector3(0.18, 0.22, 2.3), WOOD)
		MeshFactory.limb(st, Vector3(side * 0.5, 0.2, 0.5), Vector3(side * 0.5, 1.4, -0.4), 0.14, WOOD.darkened(0.15))
		MeshFactory.limb(st, Vector3(side * 0.5, 0.2, -1.0), Vector3(side * 0.5, 1.4, -0.4), 0.14, WOOD.darkened(0.15))
	for z: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(0, 0.16, z), Vector3(1.1, 0.18, 0.18), WOOD.darkened(0.2))
	MeshFactory.box(st, Vector3(0, 1.42, -0.42), Vector3(1.24, 0.2, 0.22), RED)
	MeshFactory.box(st, Vector3(0, 0.36, 0.1), Vector3(1.2, 0.2, 0.24), TIN)
	return MeshFactory.store("castle_frame", st)


# turns about x at its foot, points up at rest
static func arm() -> ArrayMesh:
	var mesh := MeshFactory.cached("castle_arm")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0.78, 0), Vector3(0.17, 1.6, 0.17), WOOD.lightened(0.12))
	MeshFactory.box(st, Vector3(0, 0.95, 0), Vector3(0.24, 0.1, 0.24), BRASS)
	MeshFactory.box(st, Vector3(0, 1.72, 0.04), Vector3(0.62, 0.62, 0.12), WOOD.darkened(0.1))
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.31, 1.72, -0.08), Vector3(0.09, 0.66, 0.26), WOOD)
		MeshFactory.box(st, Vector3(0, 1.72 + side * 0.31, -0.08), Vector3(0.66, 0.09, 0.26), WOOD)
	return MeshFactory.store("castle_arm", st)


# the tin gunner, 1.1 high
static func gunner() -> ArrayMesh:
	var mesh := MeshFactory.cached("castle_gunner")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	_knight(st, 0.0, 0.0, Color("4f7a4a"))
	return MeshFactory.store("castle_gunner", st)


# a bucket with a helmet: lift above the ground, z along its way
static func _knight(st: SurfaceTool, lift: float, z: float, coat: Color) -> void:
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.13, lift + 0.1, z), Vector3(0.18, 0.2, 0.26), DARK)
		MeshFactory.box(st, Vector3(side * 0.34, lift + 0.46, z + 0.1), Vector3(0.14, 0.3, 0.16), TIN.darkened(0.12), Vector2.ONE, Basis(Vector3.RIGHT, -0.5))
	MeshFactory.cone(st, Vector3(0, lift + 0.18, z), 0.32, 0.25, 0.5, 8, coat)
	MeshFactory.cone(st, Vector3(0, lift + 0.3, z), 0.32, 0.31, 0.07, 8, BRASS)
	MeshFactory.cone(st, Vector3(0, lift + 0.68, z), 0.25, 0.27, 0.34, 8, TIN)
	MeshFactory.cone(st, Vector3(0, lift + 1.02, z), 0.27, 0.08, 0.14, 8, TIN.lightened(0.12))
	MeshFactory.box(st, Vector3(0, lift + 0.87, z + 0.24), Vector3(0.34, 0.07, 0.08), DARK)
	MeshFactory.box(st, Vector3(0, lift + 1.2, z - 0.04), Vector3(0.08, 0.2, 0.3), coat.lightened(0.12))


# taller than the one who carries it, round at the top
static func _board(st: SurfaceTool, at: Vector3) -> void:
	var points := [Vector2(-0.52, 0.32), Vector2(-0.3, 0.6), Vector2(0.3, 0.6), Vector2(0.52, 0.32), Vector2(0.46, -0.3), Vector2(0, -0.62), Vector2(-0.46, -0.3)]
	for part: Array in [[1.0, 0.0, TIN], [0.84, 0.05, BLUE.lightened(0.06)]]:
		for i in points.size():
			var a: Vector2 = points[i] * part[0]
			var b: Vector2 = points[(i + 1) % points.size()] * part[0]
			MeshFactory.tri(st, at + Vector3(0, 0, part[1] + 0.06), at + Vector3(a.x, a.y, part[1]), at + Vector3(b.x, b.y, part[1]), part[2], at + Vector3.FORWARD)
	MeshFactory.box(st, at + Vector3(0, 0.02, 0.12), Vector3(0.15, 0.84, 0.05), Color("e6dfc8"))
	MeshFactory.box(st, at + Vector3(0, 0.12, 0.12), Vector3(0.68, 0.15, 0.05), Color("e6dfc8"))


# stands upright, turns about x
static func _wheel(st: SurfaceTool, at: Vector3, radius: float) -> void:
	for side: float in [-1.0, 1.0]:
		for i in 8:
			var a := Vector3(0, cos(TAU * i / 8.0), sin(TAU * i / 8.0)) * radius
			var b := Vector3(0, cos(TAU * (i + 1) / 8.0), sin(TAU * (i + 1) / 8.0)) * radius
			var out := Vector3(side * 0.08, 0, 0)
			MeshFactory.tri(st, at + out * 1.3, at + a + out, at + b + out, WOOD.lightened(0.08) if i % 2 else WOOD.darkened(0.12), at)
			if side > 0.0:
				MeshFactory.tri(st, at + a - out, at + a + out, at + b + out, DARK, at)
				MeshFactory.tri(st, at + a - out, at + b + out, at + b - out, DARK, at)
