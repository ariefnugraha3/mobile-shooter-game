class_name CarFactory
extends RefCounted

# every vehicle and roadside sign of Tin Rally. origin on the ground, facing -z

enum Kind { SEDAN, PICKUP, LORRY, TRACTOR }

const GLASS := Color("27313a")
const TRIM := Color("2b2c2e")
const LAMP := Color("9c2f22")
const CREAM := Color("efe6ce")
const WHEEL_RADIUS := 0.38

# half: half width and half length, used for collisions too
const SPECS := {
	Kind.SEDAN: {"half": Vector2(0.92, 2.1), "speed": 22.0},
	Kind.PICKUP: {"half": Vector2(1.0, 2.35), "speed": 19.0},
	Kind.LORRY: {"half": Vector2(1.2, 3.9), "speed": 16.0},
	Kind.TRACTOR: {"half": Vector2(1.05, 1.7), "speed": 10.0},
}
const PLAYER_HALF := Vector2(0.95, 2.0)


static func player() -> ArrayMesh:
	var mesh := MeshFactory.cached("rally_player")
	if mesh != null:
		return mesh
	var paint := Color("3d86c6")
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0.56, 0), Vector3(1.8, 0.46, 3.9), paint, Vector2(0.95, 0.97))
	MeshFactory.box(st, Vector3(0, 0.4, 0), Vector3(1.86, 0.2, 3.98), Color("245078"))
	MeshFactory.box(st, Vector3(0, 0.99, 0.42), Vector3(1.56, 0.46, 2.3), GLASS, Vector2(0.8, 0.72))
	MeshFactory.box(st, Vector3(0, 1.25, 0.42), Vector3(1.3, 0.09, 1.66), paint)
	MeshFactory.box(st, Vector3(0, 1.31, 0.42), Vector3(0.44, 0.04, 1.6), CREAM)
	MeshFactory.box(st, Vector3(0, 0.8, -1.2), Vector3(0.44, 0.04, 1.3), CREAM)
	MeshFactory.box(st, Vector3(0, 1.3, 1.62), Vector3(1.66, 0.07, 0.42), Color("efb53a"))
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.72, 1.06, 1.66), Vector3(0.08, 0.44, 0.22), TRIM)
		MeshFactory.box(st, Vector3(side * 0.66, 0.62, 1.95), Vector3(0.36, 0.17, 0.08), LAMP)
		MeshFactory.box(st, Vector3(side * 0.62, 0.6, -1.95), Vector3(0.34, 0.18, 0.08), Color("d9d2b4"))
		MeshFactory.box(st, Vector3(side * 0.96, 0.92, -0.42), Vector3(0.2, 0.14, 0.12), paint)
	MeshFactory.box(st, Vector3(0, 0.56, 1.96), Vector3(0.52, 0.16, 0.06), CREAM)
	MeshFactory.box(st, Vector3(-0.5, 0.28, 2.0), Vector3(0.16, 0.12, 0.2), Color("77797c"))
	return MeshFactory.store("rally_player", st)


# lit separately while braking
static func brake_lights() -> ArrayMesh:
	var mesh := MeshFactory.cached("rally_brake")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.66, 0.62, 1.98), Vector3(0.4, 0.2, 0.08), Color.WHITE)
	return MeshFactory.store("rally_brake", st)


static func traffic(kind: Kind) -> ArrayMesh:
	var key := "rally_traffic_%d" % kind
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	match kind:
		Kind.SEDAN:
			_car(st, Color("b0803a"), 1.8, 4.1)
		Kind.PICKUP:
			var paint := Color("a5523f")
			MeshFactory.box(st, Vector3(0, 0.62, 0), Vector3(1.96, 0.4, 4.6), paint)
			MeshFactory.box(st, Vector3(0, 1.12, -0.75), Vector3(1.76, 0.66, 1.5), GLASS, Vector2(0.84, 0.7))
			MeshFactory.box(st, Vector3(0, 1.48, -0.75), Vector3(1.5, 0.08, 1.08), paint)
			MeshFactory.box(st, Vector3(0, 0.84, 1.15), Vector3(1.6, 0.06, 2.0), Color("3a332c"))
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(side * 0.9, 1.0, 1.15), Vector3(0.14, 0.4, 2.2), paint)
				MeshFactory.box(st, Vector3(side * 0.76, 0.66, 2.3), Vector3(0.24, 0.24, 0.08), LAMP)
			MeshFactory.box(st, Vector3(0, 0.98, 2.22), Vector3(1.9, 0.36, 0.12), paint.darkened(0.15))
			MeshFactory.box(st, Vector3(0.2, 1.05, 1.0), Vector3(0.8, 0.4, 0.9), Color("93794c"))
			_wheels(st, 0.86, 1.5)
		Kind.LORRY:
			MeshFactory.box(st, Vector3(0, 1.95, 0.9), Vector3(2.4, 2.5, 5.9), Color("a39c8a"))
			MeshFactory.box(st, Vector3(0, 1.95, 3.86), Vector3(2.1, 2.2, 0.06), Color("8b8474"))
			MeshFactory.box(st, Vector3(0, 1.95, 3.9), Vector3(0.08, 2.2, 0.06), Color("5d584e"))
			MeshFactory.box(st, Vector3(0, 0.62, 0.6), Vector3(1.9, 0.24, 6.4), TRIM)
			MeshFactory.box(st, Vector3(0, 1.4, -3.0), Vector3(2.2, 1.7, 1.5), Color("4d6b62"), Vector2(0.95, 0.8))
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(side * 0.9, 0.66, 3.84), Vector3(0.36, 0.2, 0.08), LAMP)
			_wheels(st, 1.02, 2.7)
		Kind.TRACTOR:
			MeshFactory.box(st, Vector3(0, 0.95, -0.5), Vector3(0.84, 0.6, 1.9), Color("5f7d3c"))
			MeshFactory.box(st, Vector3(0, 0.98, 0.75), Vector3(1.0, 0.5, 0.9), Color("4a632f"))
			MeshFactory.box(st, Vector3(0, 1.95, 0.7), Vector3(1.3, 0.1, 1.3), Color("5f7d3c"))
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(side * 0.56, 1.55, 0.7), Vector3(0.08, 0.8, 1.1), TRIM)
				MeshFactory.box(st, Vector3(side * 0.4, 1.2, 1.22), Vector3(0.16, 0.16, 0.08), LAMP)
				_wheel(st, Vector3(side * 0.84, 0.78, 0.8), 0.78, 0.4)
				_wheel(st, Vector3(side * 0.62, 0.42, -1.2), 0.42, 0.26)
			MeshFactory.box(st, Vector3(0.26, 1.6, -0.9), Vector3(0.1, 0.8, 0.1), TRIM)
	return MeshFactory.store(key, st)


# on the right, mirrored for the left
static func blinker(kind: Kind) -> ArrayMesh:
	var key := "rally_blinker_%d" % kind
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var half: Vector2 = SPECS[kind].half
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(half.x - 0.1, 0.94, half.y + 0.04), Vector3(0.36, 0.3, 0.1), Color.WHITE)
	return MeshFactory.store(key, st)


static func wheel() -> ArrayMesh:
	var mesh := MeshFactory.cached("rally_wheel")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	_wheel(st, Vector3.ZERO, WHEEL_RADIUS, 0.28)
	return MeshFactory.store("rally_wheel", st)


# stands on the outside of a bend, pointing into it: 1 is right
static func chevron(direction: float) -> ArrayMesh:
	var key := "rally_chevron_%d" % direction
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for x: float in [-0.7, 0.7]:
		MeshFactory.box(st, Vector3(x, 0.5, 0), Vector3(0.12, 1.0, 0.12), TRIM)
	MeshFactory.box(st, Vector3(0, 1.3, 0), Vector3(2.0, 1.0, 0.1), Color("b8923c"))
	for i in 2:
		var tip := Vector3((0.1 + i * 0.75) * direction, 1.3, 0.09)
		for side: float in [-1.0, 1.0]:
			var tail := tip + Vector3(-0.45 * direction, side * 0.4, 0)
			var wide := Vector3(-0.36 * direction, 0, 0)
			MeshFactory.tri(st, tip, tip + wide, tail + wide, TRIM, tip + Vector3.FORWARD)
			MeshFactory.tri(st, tip, tail + wide, tail, TRIM, tip + Vector3.FORWARD)
	return MeshFactory.store(key, st)


# checkpoint arch across the road
static func gate(half_width: float) -> ArrayMesh:
	var mesh := MeshFactory.cached("rally_gate")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * (half_width + 1.4), 2.7, 0), Vector3(0.7, 5.4, 0.7), Color("a5523f"))
	var squares := 12
	var width := (half_width + 1.4) * 2.0 / squares
	for i in squares:
		for row in 2:
			MeshFactory.box(st, Vector3((i - (squares - 1) * 0.5) * width, 4.7 + row * 0.9, 0), Vector3(width, 0.9, 0.5),
					CREAM.darkened(0.12) if (i + row) % 2 else TRIM)
	return MeshFactory.store("rally_gate", st)


static func _car(st: SurfaceTool, paint: Color, width: float, length: float) -> void:
	var rear := length * 0.5
	MeshFactory.box(st, Vector3(0, 0.6, 0), Vector3(width, 0.5, length), paint, Vector2(0.94, 0.97))
	MeshFactory.box(st, Vector3(0, 1.06, 0.1), Vector3(width * 0.86, 0.46, length * 0.48), GLASS, Vector2(0.8, 0.66))
	MeshFactory.box(st, Vector3(0, 1.31, 0.1), Vector3(width * 0.68, 0.07, length * 0.32), paint)
	MeshFactory.box(st, Vector3(0, 0.44, rear), Vector3(width, 0.18, 0.12), Color("85837d"))
	MeshFactory.box(st, Vector3(0, 0.66, rear), Vector3(0.5, 0.16, 0.06), CREAM.darkened(0.2))
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * width * 0.38, 0.7, rear - 0.02), Vector3(0.32, 0.16, 0.08), LAMP)
	_wheels(st, width * 0.5 - 0.1, length * 0.31)


static func _wheels(st: SurfaceTool, x: float, z: float) -> void:
	for side: float in [-1.0, 1.0]:
		for end: float in [-1.0, 1.0]:
			_wheel(st, Vector3(side * x, WHEEL_RADIUS, end * z), WHEEL_RADIUS, 0.26)


# axle along x
static func _wheel(st: SurfaceTool, center: Vector3, radius: float, width: float) -> void:
	var out := Vector3(width * 0.5, 0, 0)
	for i in 8:
		var a := Vector3(0, cos(TAU * i / 8.0), sin(TAU * i / 8.0)) * radius
		var b := Vector3(0, cos(TAU * (i + 1) / 8.0), sin(TAU * (i + 1) / 8.0)) * radius
		var tread := Color("232323") if i % 2 else Color("2e2e2d")
		MeshFactory.tri(st, center + a - out, center + b - out, center + b + out, tread, center)
		MeshFactory.tri(st, center + a - out, center + b + out, center + a + out, tread, center)
		for side: float in [-1.0, 1.0]:
			MeshFactory.tri(st, center + out * side, center + a + out * side, center + b + out * side,
					Color("8d8f90") if i % 2 else Color("6b6d6f"), center)
