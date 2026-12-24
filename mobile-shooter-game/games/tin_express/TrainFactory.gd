class_name TrainFactory
extends RefCounted

# engine, wagons, riders, stations and what stands on the rails. everything faces -z,
# trains have their origin on the ground between the rails

enum Beast { COW, SHEEP, DUCKS }
enum Look { BOWLER, TOP_HAT, SUN_HAT, CAP, BOBBLE, BONNET }

const ENGINE_LENGTH := 4.4
const WAGON_LENGTH := 3.3
const COUPLING := 0.35
const GAUGE := 0.62
const RAIL_TOP := 0.2
const SEAT_Y := 0.92
const PLATFORM_LENGTH := 22.0
const PLATFORM_Y := 0.85
const PLATFORM_X := 1.45

const BRASS := Color("e2b23c")
const IRON := Color("2b2e33")
const CREAM := Color("efe6ce")
const RED := Color("b5432f")
const WAGONS := [Color("3d86c6"), Color("d8922c"), Color("5da850"), Color("a5589c")]
# coat and hat
const LOOKS := {
	Look.BOWLER: [Color("5b6470"), Color("2d2b30")],
	Look.TOP_HAT: [Color("8f372c"), Color("3a2f52")],
	Look.SUN_HAT: [Color("d86f8f"), Color("e8cf83")],
	Look.CAP: [Color("3f7f6c"), Color("3d6aa8")],
	Look.BOBBLE: [Color("d0a03a"), Color("c8442f")],
	Look.BONNET: [Color("7f64ad"), Color("e9e2d0")],
}


static func engine() -> ArrayMesh:
	var mesh := MeshFactory.cached("express_engine")
	if mesh != null:
		return mesh
	var paint := Color("3f7d4f")
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0.72, 0.15), Vector3(1.4, 0.24, 3.9), IRON)
	drum(st, Vector3(0, 1.42, -0.55), 0.6, 2.3, paint, [])
	drum(st, Vector3(0, 1.42, -1.82), 0.64, 0.36, IRON)
	drum(st, Vector3(0, 1.42, -2.02), 0.4, 0.08, BRASS)
	for z: float in [-1.0, 0.1]:
		drum(st, Vector3(0, 1.42, z), 0.63, 0.1, BRASS, [])
	# funnel, dome, bell and lamp
	MeshFactory.cone(st, Vector3(0, 1.95, -1.72), 0.17, 0.2, 0.55, 6, IRON)
	MeshFactory.cone(st, Vector3(0, 2.45, -1.72), 0.2, 0.36, 0.26, 6, RED)
	MeshFactory.cone(st, Vector3(0, 1.95, -0.85), 0.26, 0.14, 0.36, 6, BRASS)
	MeshFactory.box(st, Vector3(0, 2.14, -1.98), Vector3(0.3, 0.3, 0.24), CREAM)
	# cab and coal
	MeshFactory.box(st, Vector3(0, 1.6, 1.05), Vector3(1.6, 1.6, 1.1), RED)
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.8, 1.95, 1.05), Vector3(0.06, 0.6, 0.66), Color("27313a"))
	MeshFactory.box(st, Vector3(0, 1.95, 0.5), Vector3(1.2, 0.5, 0.06), Color("27313a"))
	MeshFactory.box(st, Vector3(0, 2.48, 1.1), Vector3(1.86, 0.14, 1.6), CREAM.darkened(0.1), Vector2(0.86, 0.94))
	MeshFactory.box(st, Vector3(0, 1.2, 1.95), Vector3(1.5, 0.84, 0.7), paint)
	MeshFactory.box(st, Vector3(0, 1.62, 1.92), Vector3(1.24, 0.26, 0.56), Color("1d1e21"), Vector2(0.7, 0.6))
	# cowcatcher
	for i in 5:
		var x := (i - 2) * 0.3
		MeshFactory.limb(st, Vector3(x, 0.72, -1.85), Vector3(x * 1.25, 0.26, -2.3 + absf(x) * 0.3), 0.1, RED)
	for side: float in [-1.0, 1.0]:
		wheel(st, Vector3(side * GAUGE, 0.62, -0.95), 0.44)
		wheel(st, Vector3(side * GAUGE, 0.62, 0.05), 0.44)
		wheel(st, Vector3(side * GAUGE, 0.62, 1.05), 0.44)
		MeshFactory.box(st, Vector3(side * 0.74, 0.66, -1.75), Vector3(0.24, 0.34, 0.6), BRASS)
	return MeshFactory.store("express_engine", st)


# coupling rod, moves around with the wheels
static func rod() -> ArrayMesh:
	var mesh := MeshFactory.cached("express_rod")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0, 0), Vector3(0.09, 0.12, 2.2), Color("b9bec4"))
	return MeshFactory.store("express_rod", st)


# open, so that everybody can be seen
static func wagon(index: int) -> ArrayMesh:
	var key := "express_wagon_%d" % index
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var paint: Color = WAGONS[index]
	var half := WAGON_LENGTH * 0.5
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0.74, 0), Vector3(1.5, 0.16, WAGON_LENGTH), IRON)
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.74, 1.08, 0), Vector3(0.1, 0.56, WAGON_LENGTH), paint)
		MeshFactory.box(st, Vector3(side * 0.74, 1.38, 0), Vector3(0.16, 0.08, WAGON_LENGTH + 0.04), CREAM)
		MeshFactory.box(st, Vector3(0, 1.08, side * (half - 0.05)), Vector3(1.4, 0.56, 0.1), paint.darkened(0.12))
		for z: float in [-0.95, 0.95]:
			wheel(st, Vector3(side * GAUGE, 0.48, z), 0.3)
	for i in 3:
		MeshFactory.box(st, Vector3(0, 0.88, (i - 1) * 1.0 + 0.24), Vector3(1.3, 0.14, 0.34), Color("8a5a34"))
	MeshFactory.box(st, Vector3(0, 0.74, half + COUPLING * 0.5), Vector3(0.14, 0.1, COUPLING), Color("8d9297"))
	return MeshFactory.store(key, st)


# origin at the seat, about one unit high with the hat on
static func rider(look: Look, has_hat: bool) -> ArrayMesh:
	var key := "express_rider_%d_%d" % [look, int(has_hat)]
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var coat: Color = LOOKS[look][0]
	var st := MeshFactory.begin()
	MeshFactory.cone(st, Vector3.ZERO, 0.3, 0.17, 0.56, 6, coat)
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.27, 0.32, -0.08), Vector3(0.12, 0.34, 0.14), coat.darkened(0.2))
	MeshFactory.box(st, Vector3(0, 0.7, 0), Vector3(0.28, 0.28, 0.28), MeshFactory.SKIN)
	if has_hat:
		_hat(st, look, 0.82)
	else:
		MeshFactory.box(st, Vector3(0, 0.85, 0.03), Vector3(0.24, 0.05, 0.22), Color("5a4030"))
	return MeshFactory.store(key, st)


static func hat(look: Look) -> ArrayMesh:
	var key := "express_hat_%d" % look
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	_hat(st, look, 0.0)
	return MeshFactory.store(key, st)


static func _hat(st: SurfaceTool, look: Look, y: float) -> void:
	var color: Color = LOOKS[look][1]
	match look:
		Look.BOWLER:
			MeshFactory.cone(st, Vector3(0, y, 0), 0.29, 0.29, 0.04, 6, color)
			MeshFactory.cone(st, Vector3(0, y + 0.03, 0), 0.19, 0.12, 0.17, 6, color)
		Look.TOP_HAT:
			MeshFactory.cone(st, Vector3(0, y, 0), 0.28, 0.28, 0.04, 6, color)
			MeshFactory.cone(st, Vector3(0, y + 0.03, 0), 0.17, 0.2, 0.36, 6, color)
		Look.SUN_HAT:
			MeshFactory.cone(st, Vector3(0, y, 0), 0.44, 0.36, 0.05, 7, color)
			MeshFactory.cone(st, Vector3(0, y + 0.04, 0), 0.2, 0.13, 0.12, 6, color.darkened(0.12))
		Look.CAP:
			MeshFactory.box(st, Vector3(0, y + 0.06, 0), Vector3(0.32, 0.12, 0.32), color, Vector2(0.85, 0.85))
			MeshFactory.box(st, Vector3(0, y + 0.02, -0.22), Vector3(0.28, 0.04, 0.16), IRON)
		Look.BOBBLE:
			MeshFactory.cone(st, Vector3(0, y - 0.03, 0), 0.2, 0.08, 0.24, 6, color)
			MeshFactory.box(st, Vector3(0, y + 0.26, 0), Vector3(0.14, 0.14, 0.14), CREAM)
		Look.BONNET:
			MeshFactory.box(st, Vector3(0, y - 0.04, 0.06), Vector3(0.36, 0.24, 0.26), color, Vector2(0.8, 0.8))
			MeshFactory.box(st, Vector3(0, y + 0.04, -0.12), Vector3(0.42, 0.06, 0.16), color.darkened(0.15))


static func beast(kind: Beast) -> ArrayMesh:
	var key := "express_beast_%d" % kind
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	# they stand across the rails, facing the right
	match kind:
		Beast.COW:
			MeshFactory.box(st, Vector3(0, 0.95, 0), Vector3(1.7, 0.8, 0.8), CREAM)
			MeshFactory.box(st, Vector3(-0.3, 1.16, 0), Vector3(0.6, 0.44, 0.84), IRON)
			MeshFactory.box(st, Vector3(0.5, 0.8, 0), Vector3(0.36, 0.4, 0.84), IRON)
			MeshFactory.box(st, Vector3(1.05, 1.32, 0), Vector3(0.52, 0.48, 0.46), CREAM)
			MeshFactory.box(st, Vector3(1.34, 1.22, 0), Vector3(0.16, 0.26, 0.4), Color("d99a8c"))
			MeshFactory.box(st, Vector3(1.0, 1.6, 0), Vector3(0.12, 0.14, 0.8), Color("cdbb8a"))
			for x: float in [-0.66, 0.66]:
				for z: float in [-0.26, 0.26]:
					MeshFactory.box(st, Vector3(x, 0.28, z), Vector3(0.2, 0.56, 0.2), CREAM.darkened(0.12))
		Beast.SHEEP:
			MeshFactory.cone(st, Vector3(0, 0.4, 0), 0.5, 0.62, 0.34, 7, CREAM)
			MeshFactory.cone(st, Vector3(0, 0.74, 0), 0.62, 0.36, 0.34, 7, CREAM)
			MeshFactory.box(st, Vector3(0.66, 0.92, 0), Vector3(0.42, 0.36, 0.3), IRON)
			MeshFactory.box(st, Vector3(0.6, 1.1, 0), Vector3(0.1, 0.08, 0.6), IRON)
			for x: float in [-0.28, 0.28]:
				for z: float in [-0.22, 0.22]:
					MeshFactory.box(st, Vector3(x, 0.2, z), Vector3(0.13, 0.44, 0.13), IRON)
		Beast.DUCKS:
			for i in 4:
				var big := 1.5 if i == 0 else 0.85
				var at := Vector3(0.75 - i * 0.55 - (0.1 if i else 0.0), 0.2, 0)
				var down := Color("efe9d6") if i == 0 else Color("e8c43c")
				MeshFactory.box(st, at + Vector3(0, 0.16, 0) * big, Vector3(0.4, 0.26, 0.28) * big, down, Vector2(0.9, 0.8))
				MeshFactory.box(st, at + Vector3(0.16, 0.42, 0) * big, Vector3(0.2, 0.24, 0.2) * big, down)
				MeshFactory.box(st, at + Vector3(0.31, 0.4, 0) * big, Vector3(0.14, 0.07, 0.16) * big, Color("d8702c"))
	return MeshFactory.store(key, st)


# to the right of the rails. z runs from the stopping line back along the train
static func platform() -> ArrayMesh:
	var mesh := MeshFactory.cached("express_platform")
	if mesh != null:
		return mesh
	var stone := Color("8d877b")
	var st := MeshFactory.begin()
	var middle := PLATFORM_LENGTH * 0.5 - 2.0
	var wide := 3.7
	var x := PLATFORM_X + wide * 0.5
	MeshFactory.box(st, Vector3(x, PLATFORM_Y * 0.5 - 0.5, middle), Vector3(wide, PLATFORM_Y + 1.0, PLATFORM_LENGTH), stone)
	MeshFactory.box(st, Vector3(PLATFORM_X + 0.16, PLATFORM_Y + 0.02, middle), Vector3(0.32, 0.06, PLATFORM_LENGTH), CREAM)
	# waiting room with a roof over the platform
	MeshFactory.box(st, Vector3(x + 1.0, PLATFORM_Y + 0.95, 9.0), Vector3(1.7, 1.9, 5.2), Color("b09a72"))
	for z: float in [7.5, 10.5]:
		MeshFactory.box(st, Vector3(x + 0.13, PLATFORM_Y + 1.05, z), Vector3(0.06, 0.8, 0.9), Color("27313a"))
	MeshFactory.box(st, Vector3(x + 0.13, PLATFORM_Y + 0.72, 9.0), Vector3(0.06, 1.4, 0.8), Color("4f6f69"))
	MeshFactory.box(st, Vector3(x + 0.55, PLATFORM_Y + 2.15, 9.0), Vector3(3.0, 0.5, 6.4), RED, Vector2(0.55, 0.86))
	MeshFactory.box(st, Vector3(x + 0.55, PLATFORM_Y + 2.62, 9.0), Vector3(0.5, 0.5, 0.5), CREAM)
	for z: float in [6.2, 11.8]:
		MeshFactory.box(st, Vector3(x - 0.8, PLATFORM_Y + 1.0, z), Vector3(0.1, 2.0, 0.1), IRON)
	for z: float in [0.6, 17.6]:
		MeshFactory.box(st, Vector3(x + 1.2, PLATFORM_Y + 1.1, z), Vector3(0.12, 2.2, 0.12), IRON)
		MeshFactory.box(st, Vector3(x + 1.2, PLATFORM_Y + 2.3, z), Vector3(0.34, 0.4, 0.34), Color("e8d9a0"))
	MeshFactory.box(st, Vector3(x + 1.0, PLATFORM_Y + 0.4, 14.4), Vector3(0.5, 0.1, 1.8), Color("8a5a34"))
	MeshFactory.box(st, Vector3(x + 0.9, PLATFORM_Y + 0.3, 3.6), Vector3(0.7, 0.6, 1.0), Color("74593c"))
	return MeshFactory.store("express_platform", st)


# where the nose of the engine belongs: a painted box over the rails and a round board next to it
static func stop_box(half: float) -> ArrayMesh:
	var mesh := MeshFactory.cached("express_stop")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for end: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(0, 0, end * half), Vector3(2.9, 0.06, 0.24), Color.WHITE)
		MeshFactory.box(st, Vector3(end * 1.35, 0, 0), Vector3(0.24, 0.06, half * 2.0), Color.WHITE)
	return MeshFactory.store("express_stop", st)


static func smoke() -> ArrayMesh:
	var mesh := MeshFactory.cached("express_smoke")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.cone(st, Vector3(0, -0.1, 0), 0.62, 0.34, 0.5, 6, Color("cfd2ce"))
	MeshFactory.cone(st, Vector3(0, -0.5, 0), 0.34, 0.62, 0.4, 6, Color("b1b5b3"))
	MeshFactory.cone(st, Vector3(0, 0.36, 0), 0.36, 0.0, 0.1, 6, Color("dcdeda"))
	return MeshFactory.store("express_smoke", st)


# lies on the rails where the train will stop, with a post at either end to be seen from afar
static func marker() -> ArrayMesh:
	var mesh := MeshFactory.cached("express_marker")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0.05, 0), Vector3(3.6, 0.1, 0.34), Color.WHITE)
	for end: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(end * 1.8, 0.45, 0), Vector3(0.26, 0.9, 0.26), Color.WHITE)
	return MeshFactory.store("express_marker", st)


static func stop_board() -> ArrayMesh:
	var mesh := MeshFactory.cached("express_board")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(-2.3, 1.1, 0), Vector3(0.14, 2.2, 0.14), IRON)
	for i in 2:
		drum(st, Vector3(-2.3, 2.6, 0.02 + i * 0.05), 0.72 - i * 0.3, 0.12, RED if i == 0 else CREAM, [1.0])
	return MeshFactory.store("express_board", st)


# stands on the outside of a bend, pointing into it: 1 is right
static func chevron(direction: float) -> ArrayMesh:
	var key := "express_chevron_%d" % direction
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0.7, 0), Vector3(0.12, 1.4, 0.12), IRON)
	MeshFactory.box(st, Vector3(0, 1.6, 0), Vector3(1.3, 0.8, 0.1), Color("c79a34"))
	for side: float in [-1.0, 1.0]:
		MeshFactory.limb(st, Vector3(-0.2 * direction, 1.6 + side * 0.28, 0.07), Vector3(0.2 * direction, 1.6, 0.07), 0.12, IRON)
	return MeshFactory.store(key, st)


# axle along z
# lies along z, `ends` are the ones that can be seen
static func drum(st: SurfaceTool, center: Vector3, radius: float, length: float, color: Color, ends := [-1.0]) -> void:
	var out := Vector3(0, 0, length * 0.5)
	for i in 8:
		var a := Vector3(cos(TAU * (i + 0.5) / 8.0), sin(TAU * (i + 0.5) / 8.0), 0) * radius
		var b := Vector3(cos(TAU * (i + 1.5) / 8.0), sin(TAU * (i + 1.5) / 8.0), 0) * radius
		MeshFactory.tri(st, center + a - out, center + b - out, center + b + out, color, center)
		MeshFactory.tri(st, center + a - out, center + b + out, center + a + out, color, center)
		for end: float in ends:
			MeshFactory.tri(st, center + out * end, center + a + out * end, center + b + out * end, color, center)


# axle along x, spokes only on the outside
static func wheel(st: SurfaceTool, center: Vector3, radius: float) -> void:
	var side := signf(center.x)
	var out := Vector3(0.09 * side, 0, 0)
	for i in 8:
		var a := Vector3(0, cos(TAU * i / 8.0), sin(TAU * i / 8.0)) * radius
		var b := Vector3(0, cos(TAU * (i + 1) / 8.0), sin(TAU * (i + 1) / 8.0)) * radius
		MeshFactory.tri(st, center + a - out, center + b - out, center + b + out, IRON, center)
		MeshFactory.tri(st, center + a - out, center + b + out, center + a + out, IRON, center)
		MeshFactory.tri(st, center + out, center + a + out, center + b + out, RED if i % 2 else BRASS.darkened(0.2), center)
