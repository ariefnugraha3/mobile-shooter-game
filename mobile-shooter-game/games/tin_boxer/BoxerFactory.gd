class_name BoxerFactory
extends RefCounted

# boxers made of household tin, the ring on its wagon, and our own gear.
# boxers face +z, the origin of their body is the hip

const IRON := Color("2b2e33")
const STEEL := Color("a2a9b0")
const CREAM := Color("e6dcc2")
const BRASS := Color("c99a35")
const OURS := Color("d8412f")
const LAMP_ON := Color("ffd45e")
const LAMP_OFF := Color("4a3a20")
const PAINTS := {
	Foes.Look.KETTLE: Color("4a7d9c"), Foes.Look.TOASTER: Color("a8553f"), Foes.Look.ALARM: Color("3f8a7c"),
	Foes.Look.LANTERN: Color("6d7a3c"), Foes.Look.HORN: Color("7d5a8f"), Foes.Look.IRON: Color("7d868f"),
}
# where the eyes sit, and how far out
const EYES := {
	Foes.Look.KETTLE: Vector3(0, 1.0, 1.02), Foes.Look.TOASTER: Vector3(0, 0.98, 0.66), Foes.Look.ALARM: Vector3(0, 1.42, 0.42),
	Foes.Look.LANTERN: Vector3(0, 1.2, 0.72), Foes.Look.HORN: Vector3(0, 0.62, 0.72), Foes.Look.IRON: Vector3(0, 1.2, 0.42),
}
const SHOULDER := Vector3(1.08, 0.75, 0.1)


static func body(look: Foes.Look) -> ArrayMesh:
	var key := "boxer_body_%d" % look
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var paint: Color = PAINTS[look]
	var dark := paint.darkened(0.28)
	match look:
		Foes.Look.KETTLE:
			MeshFactory.cone(st, Vector3(0, 0.0, 0), 0.92, 1.1, 0.7, 12, paint)
			MeshFactory.cone(st, Vector3(0, 0.7, 0), 1.1, 0.96, 0.5, 12, paint.lightened(0.06))
			MeshFactory.cone(st, Vector3(0, 1.2, 0), 0.96, 0.56, 0.42, 12, paint)
			MeshFactory.cone(st, Vector3(0, 1.62, 0), 0.6, 0.6, 0.08, 10, CREAM)
			MeshFactory.cone(st, Vector3(0, 1.7, 0), 0.54, 0.2, 0.16, 10, dark)
			MeshFactory.cone(st, Vector3(0, 1.86, 0), 0.1, 0.15, 0.18, 6, IRON)
			MeshFactory.limb(st, Vector3(0.95, 0.62, 0), Vector3(1.5, 1.2, 0.1), 0.36, dark)
			MeshFactory.limb(st, Vector3(1.46, 1.1, 0.1), Vector3(1.72, 1.66, 0.14), 0.26, paint)
			for side: float in [-1.0, 1.0]:
				MeshFactory.limb(st, Vector3(side * 0.86, 1.34, 0), Vector3(side * 0.74, 2.3, 0), 0.12, IRON)
			MeshFactory.box(st, Vector3(0, 2.36, 0), Vector3(1.6, 0.22, 0.24), Color("8a5a34"))
		Foes.Look.TOASTER:
			MeshFactory.box(st, Vector3(0, 0.75, 0), Vector3(2.3, 1.5, 1.2), paint, Vector2(0.94, 0.9))
			MeshFactory.box(st, Vector3(0, 0.08, 0), Vector3(2.44, 0.2, 1.34), IRON)
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(side * 1.13, 0.8, 0), Vector3(0.1, 1.2, 0.94), CREAM)
			MeshFactory.box(st, Vector3(-1.26, 1.0, 0.1), Vector3(0.24, 0.14, 0.3), IRON)
			MeshFactory.box(st, Vector3(0, 1.505, 0), Vector3(1.8, 0.02, 0.9), IRON)
			for k in 2:
				var z := -0.22 + k * 0.44
				MeshFactory.box(st, Vector3(k * 0.1 - 0.05, 1.82, z), Vector3(1.36, 0.7, 0.2), Color("b98a52") if k else Color("a87a45"))
				MeshFactory.box(st, Vector3(k * 0.1 - 0.05, 2.2, z), Vector3(1.6, 0.26, 0.21), Color("7d5530"), Vector2(0.84, 1.0))
		Foes.Look.ALARM:
			_drum(st, Vector3(0, 1.15, 0), 1.18, 0.7, paint, CREAM, 14)
			for i in 12:
				var out := Vector3(sin(TAU * i / 12.0), cos(TAU * i / 12.0), 0) * 0.9
				if i != 0:
					MeshFactory.box(st, Vector3(0, 1.15, 0.37) + out, Vector3(0.1, 0.1, 0.04), IRON)
			MeshFactory.limb(st, Vector3(0, 0.95, 0.39), Vector3(0.42, 0.56, 0.39), 0.08, IRON)
			MeshFactory.limb(st, Vector3(0, 0.95, 0.39), Vector3(-0.2, 0.5, 0.39), 0.1, IRON)
			for side: float in [-1.0, 1.0]:
				MeshFactory.limb(st, Vector3(side * 0.6, 2.1, 0), Vector3(side * 0.72, 2.34, 0), 0.12, IRON)
				MeshFactory.cone(st, Vector3(side * 0.72, 2.3, 0), 0.46, 0.4, 0.16, 8, BRASS)
				MeshFactory.cone(st, Vector3(side * 0.72, 2.46, 0), 0.4, 0.12, 0.22, 8, BRASS.lightened(0.12))
			MeshFactory.box(st, Vector3(0, 2.5, 0), Vector3(0.09, 0.5, 0.09), IRON)
			MeshFactory.box(st, Vector3(0, 2.78, 0), Vector3(0.36, 0.18, 0.2), STEEL)
		Foes.Look.LANTERN:
			MeshFactory.cone(st, Vector3(0, 0.0, 0), 0.95, 0.72, 0.42, 8, paint)
			MeshFactory.cone(st, Vector3(0, 0.42, 0), 0.78, 0.78, 0.1, 8, dark)
			MeshFactory.cone(st, Vector3(0, 0.52, 0), 0.6, 0.72, 0.6, 8, Color("d9b25a"))
			MeshFactory.cone(st, Vector3(0, 1.12, 0), 0.72, 0.5, 0.6, 8, Color("e3c06a"))
			for i in 4:
				var out := Vector3(sin(TAU * (i + 0.5) / 4.0), 0, cos(TAU * (i + 0.5) / 4.0)) * 0.82
				MeshFactory.limb(st, out + Vector3(0, 0.5, 0), out * 0.92 + Vector3(0, 1.76, 0), 0.1, IRON)
			MeshFactory.cone(st, Vector3(0, 1.72, 0), 0.9, 0.86, 0.1, 8, dark)
			MeshFactory.cone(st, Vector3(0, 1.82, 0), 0.84, 0.3, 0.46, 8, paint)
			MeshFactory.cone(st, Vector3(0, 2.28, 0), 0.38, 0.38, 0.14, 8, IRON)
			for side: float in [-1.0, 1.0]:
				MeshFactory.limb(st, Vector3(side * 0.3, 2.4, 0), Vector3(side * 0.42, 2.8, 0), 0.08, IRON)
			MeshFactory.box(st, Vector3(0, 2.84, 0), Vector3(0.92, 0.09, 0.09), IRON)
		Foes.Look.HORN:
			MeshFactory.box(st, Vector3(0, 0.55, 0), Vector3(1.9, 1.1, 1.3), Color("7a4f30"), Vector2(0.92, 0.92))
			MeshFactory.box(st, Vector3(0, 0.08, 0), Vector3(2.1, 0.18, 1.5), Color("5a3a24"))
			MeshFactory.box(st, Vector3(0, 1.12, 0), Vector3(1.94, 0.12, 1.36), Color("5a3a24"))
			MeshFactory.cone(st, Vector3(0, 1.18, 0), 0.74, 0.74, 0.08, 12, IRON)
			MeshFactory.limb(st, Vector3(0, 1.2, -0.3), Vector3(0, 2.05, -0.5), 0.2, BRASS)
			_funnel(st, Vector3(0, 2.12, -0.5), 0.16, 0.5, 0.6, paint, 10)
			_funnel(st, Vector3(0, 2.12, 0.1), 0.5, 1.16, 0.44, paint.lightened(0.1), 10)
			MeshFactory.limb(st, Vector3(0.96, 0.5, 0), Vector3(1.24, 0.5, 0), 0.08, STEEL)
			MeshFactory.box(st, Vector3(1.26, 0.36, 0), Vector3(0.08, 0.4, 0.1), STEEL)
		Foes.Look.IRON:
			var edge: Array[Vector2] = [
				Vector2(-0.95, 0.0), Vector2(-1.06, 1.0), Vector2(-0.74, 1.86), Vector2(0, 2.72),
				Vector2(0.74, 1.86), Vector2(1.06, 1.0), Vector2(0.95, 0.0)]
			_slab(st, edge, -0.02, 0.3, paint.lightened(0.12))
			_slab(st, edge.map(func(at: Vector2) -> Vector2: return at * Vector2(0.88, 0.9) + Vector2(0, 0.06)), -0.5, 0.0, Color("9c4436"))
			for i in 7:
				var angle := PI * i / 6.0
				var at := Vector3(cos(angle) * 0.76, 1.05 + sin(angle) * 0.92, 0.31)
				MeshFactory.box(st, at, Vector3(0.12, 0.12, 0.03), IRON)
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(side * 0.6, 0.3, 0.31), Vector3(0.12, 0.12, 0.03), IRON)
			MeshFactory.limb(st, Vector3(0.7, 1.5, -0.4), Vector3(1.24, 1.9, -0.4), 0.16, IRON)
			MeshFactory.box(st, Vector3(1.3, 1.42, -0.4), Vector3(0.24, 1.1, 0.24), Color("6e4527"))
	# a champion's belt, the lamps on it are nodes of their own
	MeshFactory.box(st, Vector3(0, -0.06, 0.0), Vector3(1.9, 0.34, 1.4), Color("5a3324"))
	return MeshFactory.store(key, st)


static func legs(look: Foes.Look) -> ArrayMesh:
	var key := "boxer_legs_%d" % look
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var paint: Color = PAINTS[look]
	MeshFactory.box(st, Vector3(0, 0.76, 0), Vector3(1.5, 0.34, 0.9), paint.darkened(0.4))
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.44, 0.5, 0), Vector3(0.34, 0.6, 0.4), STEEL.darkened(0.25))
		MeshFactory.box(st, Vector3(side * 0.5, 0.14, 0.1), Vector3(0.6, 0.28, 0.86), IRON)
	return MeshFactory.store(key, st)


# shows left and right eye in the colour of its mood
static func eyes() -> ArrayMesh:
	return _eyes("boxer_eyes", func(st: SurfaceTool, at: Vector3) -> void:
		MeshFactory.box(st, at, Vector3(0.26, 0.3, 0.08), Color.WHITE))


# while it stands there dizzy
static func crossed_eyes() -> ArrayMesh:
	return _eyes("boxer_crossed_eyes", func(st: SurfaceTool, at: Vector3) -> void:
		for turn: float in [-0.78, 0.78]:
			MeshFactory.box(st, at, Vector3(0.1, 0.44, 0.08), Color.WHITE, Vector2.ONE, Basis(Vector3.BACK, turn)))


# the thumb is on the inner side, which is +x
static func glove(is_ours: bool) -> ArrayMesh:
	var key := "boxer_glove_%d" % int(is_ours)
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var paint := OURS if is_ours else Color("c9742f")
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0.02, 0.06), Vector3(0.62, 0.56, 0.52), paint)
	MeshFactory.box(st, Vector3(0, 0.02, 0.36), Vector3(0.5, 0.44, 0.12), paint.lightened(0.1))
	MeshFactory.box(st, Vector3(0, 0.34, 0.02), Vector3(0.5, 0.1, 0.42), paint.lightened(0.14))
	MeshFactory.box(st, Vector3(0.36, 0.04, 0.02), Vector3(0.18, 0.26, 0.34), paint.darkened(0.2))
	MeshFactory.box(st, Vector3(0, 0, -0.28), Vector3(0.46, 0.42, 0.18), CREAM)
	return MeshFactory.store(key, st)


# shears that reach from 0 to 1 along z, stretched by whoever holds them
static func shears() -> ArrayMesh:
	var mesh := MeshFactory.cached("boxer_shears")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var count := 4
	for i in count:
		var from := float(i) / count
		var to := (i + 1.0) / count
		for side: float in [-1.0, 1.0]:
			MeshFactory.limb(st, Vector3(side * 0.5, side * 0.12, from), Vector3(-side * 0.5, side * 0.12, to), 0.16, STEEL if side > 0.0 else STEEL.darkened(0.25))
		MeshFactory.box(st, Vector3(0, 0, (from + to) * 0.5), Vector3(0.2, 0.44, 0.03), BRASS)
	return MeshFactory.store("boxer_shears", st)


# a pot lid, our guard. faces -z
static func lid() -> ArrayMesh:
	var mesh := MeshFactory.cached("boxer_lid")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	_drum(st, Vector3.ZERO, 0.62, 0.1, STEEL, STEEL.lightened(0.06), 14)
	_drum(st, Vector3(0, 0, 0.04), 0.5, 0.12, STEEL.darkened(0.12), STEEL.darkened(0.06), 12)
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.2, 0, 0.16), Vector3(0.08, 0.12, 0.14), IRON)
	MeshFactory.box(st, Vector3(0, 0, 0.24), Vector3(0.52, 0.14, 0.08), Color("6e4527"))
	MeshFactory.box(st, Vector3(0, -0.72, 0.0), Vector3(0.14, 0.5, 0.1), IRON)
	return MeshFactory.store("boxer_lid", st)


# what the lid runs along, with a socket for each of its three places
static func rail(spread: float) -> ArrayMesh:
	var mesh := MeshFactory.cached("boxer_rail")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3.ZERO, Vector3(spread * 2.0 + 1.2, 0.14, 0.2), IRON)
	MeshFactory.box(st, Vector3(0, 0.08, 0), Vector3(spread * 2.0 + 1.1, 0.04, 0.12), STEEL)
	for i in 3:
		MeshFactory.box(st, Vector3((i - 1) * spread, -0.04, 0.1), Vector3(0.4, 0.26, 0.1), Color("6e4527"))
	return MeshFactory.store("boxer_rail", st)


# one shoulder pad or knee pad, falls off when it has taken enough
static func pad(look: Foes.Look) -> ArrayMesh:
	var key := "boxer_pad_%d" % look
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var paint: Color = PAINTS[look].lightened(0.16)
	MeshFactory.box(st, Vector3.ZERO, Vector3(0.56, 0.3, 0.6), paint, Vector2(0.7, 0.7))
	MeshFactory.box(st, Vector3(0, 0, 0.31), Vector3(0.12, 0.12, 0.04), BRASS)
	return MeshFactory.store(key, st)


# planks on a wagon, with posts and ropes at the far side
static func ring() -> ArrayMesh:
	var mesh := MeshFactory.cached("boxer_ring")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for i in 10:
		var x := (i - 4.5) * 0.76
		MeshFactory.box(st, Vector3(x, -0.12, 0.6), Vector3(0.76, 0.24, 6.4), Color("a08a63") if i % 2 else Color("94805b"))
	MeshFactory.box(st, Vector3(0, -0.3, 0.6), Vector3(7.7, 0.24, 6.6), Color("7c3a32"))
	MeshFactory.box(st, Vector3(0, -0.7, 0.4), Vector3(7.0, 0.6, 5.6), Color("4a3a30"))
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 3.5, 0.95, -2.3), Vector3(0.3, 1.9, 0.3), Color("8a3a31") if side > 0.0 else Color("35607c"))
		MeshFactory.box(st, Vector3(side * 3.5, 1.98, -2.3), Vector3(0.42, 0.18, 0.42), BRASS)
		for z: float in [-1.6, 1.8]:
			MeshFactory.cone(st, Vector3(side * 3.86, -1.0, z), 0.12, 0.12, 0.2, 6, IRON)
	for i in 3:
		var y := 0.55 + i * 0.55
		var tone: Color = [Color("8a3a31"), CREAM, Color("35607c")][i]
		MeshFactory.box(st, Vector3(0, y, -2.3), Vector3(7.0, 0.08, 0.08), tone)
		for side: float in [-1.0, 1.0]:
			MeshFactory.box(st, Vector3(side * 3.5, y, 0.4), Vector3(0.08, 0.08, 5.4), tone)
	return MeshFactory.store("boxer_ring", st)


# a tin onlooker, only seen from the chest up
static func fan(look: int) -> ArrayMesh:
	var key := "boxer_fan_%d" % look
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var paint: Color = [Color("8a5f4a"), Color("5a7480"), Color("7f7a45"), Color("75607f")][look]
	MeshFactory.cone(st, Vector3.ZERO, 0.42, 0.3, 0.9, 6, paint)
	MeshFactory.box(st, Vector3(0, 1.16, 0), Vector3(0.5, 0.5, 0.46), Color("b9ad94"))
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.12, 1.2, 0.24), Vector3(0.1, 0.12, 0.03), IRON)
	match look:
		0:
			MeshFactory.cone(st, Vector3(0, 1.4, 0), 0.4, 0.0, 0.5, 6, paint.darkened(0.2))
		1:
			MeshFactory.cone(st, Vector3(0, 1.4, 0), 0.46, 0.46, 0.06, 8, IRON)
			MeshFactory.cone(st, Vector3(0, 1.44, 0), 0.28, 0.28, 0.36, 8, IRON)
		2:
			MeshFactory.box(st, Vector3(0, 1.46, 0.06), Vector3(0.56, 0.14, 0.62), paint.darkened(0.2))
		_:
			MeshFactory.box(st, Vector3(0, 1.62, 0), Vector3(0.06, 0.4, 0.06), IRON)
			MeshFactory.box(st, Vector3(0, 1.84, 0), Vector3(0.16, 0.16, 0.16), Color("a8483e"))
	return MeshFactory.store(key, st)


static func floodlight() -> ArrayMesh:
	var mesh := MeshFactory.cached("boxer_floodlight")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 2.2, 0), Vector3(0.18, 4.4, 0.18), Color("5a626a"))
	MeshFactory.box(st, Vector3(0, 4.5, 0), Vector3(1.5, 0.8, 0.2), Color("4a5158"))
	for i in 6:
		MeshFactory.box(st, Vector3((i % 3 - 1) * 0.46, 4.32 + (i / 3) * 0.36, 0.12), Vector3(0.34, 0.26, 0.06), Color("fff3c8"))
	return MeshFactory.store("boxer_floodlight", st)


# a piece of the terraces, full of dots
static func stand() -> ArrayMesh:
	var mesh := MeshFactory.cached("boxer_stand")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for i in 3:
		MeshFactory.box(st, Vector3(0, 0.4 + i * 0.5, -i * 0.7), Vector3(3.2, 0.8 + i * 0.2, 0.7), Color("56606a").darkened(i * 0.05))
		for k in 5:
			if (i + k) % 2 == 0 and i + k < 6:
				var tone: Color = [Color("8f6a4e"), Color("6d7f8a"), Color("8a8354"), Color("80606a")][(i + k * 3) % 4]
				MeshFactory.box(st, Vector3((k - 2) * 0.6 + (i % 2) * 0.2 - 0.1, 1.0 + i * 0.6, -i * 0.7), Vector3(0.28, 0.4, 0.28), tone)
	return MeshFactory.store("boxer_stand", st)


# a water tank as they stand on roofs
static func tank() -> ArrayMesh:
	var mesh := MeshFactory.cached("boxer_tank")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for i in 4:
		var out := Vector3(0.5 if i % 2 else -0.5, 0, 0.5 if i / 2 else -0.5)
		MeshFactory.box(st, out + Vector3(0, 0.6, 0), Vector3(0.12, 1.2, 0.12), Color("4b4440"))
	MeshFactory.cone(st, Vector3(0, 1.2, 0), 0.86, 0.86, 1.3, 8, Color("7d6650"))
	MeshFactory.cone(st, Vector3(0, 1.75, 0), 0.9, 0.9, 0.12, 8, Color("4b4440"))
	MeshFactory.cone(st, Vector3(0, 2.5, 0), 0.96, 0.0, 0.6, 8, Color("5d6a6e"))
	return MeshFactory.store("boxer_tank", st)


static func _eyes(key: String, draw: Callable) -> ArrayMesh:
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for side: float in [-1.0, 1.0]:
		draw.call(st, Vector3(side * 0.3, 0, 0))
	return MeshFactory.store(key, st)


# a cylinder that faces z
static func _drum(st: SurfaceTool, center: Vector3, radius: float, depth: float, paint: Color, face: Color, sides: int) -> void:
	var half := Vector3(0, 0, depth * 0.5)
	for i in sides:
		var a := Vector3(cos(TAU * i / sides), sin(TAU * i / sides), 0) * radius
		var b := Vector3(cos(TAU * (i + 1) / sides), sin(TAU * (i + 1) / sides), 0) * radius
		MeshFactory.tri(st, center + a - half, center + b - half, center + b + half, paint, center)
		MeshFactory.tri(st, center + a - half, center + b + half, center + a + half, paint, center)
		for side: float in [-1.0, 1.0]:
			MeshFactory.tri(st, center + half * side, center + a + half * side, center + b + half * side, face, center)


# opens towards +z, seen from outside and inside
static func _funnel(st: SurfaceTool, from: Vector3, radius: float, wide: float, long: float, paint: Color, sides: int) -> void:
	var to := from + Vector3(0, 0, long)
	for i in sides:
		var a := Vector3(cos(TAU * i / sides), sin(TAU * i / sides), 0)
		var b := Vector3(cos(TAU * (i + 1) / sides), sin(TAU * (i + 1) / sides), 0)
		for is_inner: bool in [false, true]:
			# far off on the axis, so that the winding turns over for the inner face
			var seen_from := (from + to) * 0.5 if not is_inner else ((a + b) * 40.0 + (from + to) * 0.5)
			var tone := paint.darkened(0.45 - 0.25 * float(i % 2)) if is_inner else paint
			MeshFactory.tri(st, from + a * radius, from + b * radius, to + b * wide, tone, seen_from)
			MeshFactory.tri(st, from + a * radius, to + b * wide, to + a * wide, tone, seen_from)


# a flat piece with this outline, from z back to z front. the outline has to be convex
static func _slab(st: SurfaceTool, edge: Array, back: float, front: float, paint: Color) -> void:
	var middle := Vector2.ZERO
	for at: Vector2 in edge:
		middle += at / edge.size()
	var inside := Vector3(middle.x, middle.y, (back + front) * 0.5)
	for i in edge.size():
		var a: Vector2 = edge[i]
		var b: Vector2 = edge[(i + 1) % edge.size()]
		MeshFactory.tri(st, Vector3(a.x, a.y, back), Vector3(b.x, b.y, back), Vector3(b.x, b.y, front), paint.darkened(0.25), inside)
		MeshFactory.tri(st, Vector3(a.x, a.y, back), Vector3(b.x, b.y, front), Vector3(a.x, a.y, front), paint.darkened(0.25), inside)
		MeshFactory.tri(st, Vector3(middle.x, middle.y, front), Vector3(a.x, a.y, front), Vector3(b.x, b.y, front), paint, inside)
