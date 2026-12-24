class_name CopterFactory
extends RefCounted

# the helicopter, the people and what they stand on. roofs have their origin where people stand and
# go down below the water, so that they sink by moving down

enum Form { HIP, SHED, FLAT }
enum Tower { WINDMILL, CRANE, PINE, CHURCH, MAST }
enum Pose { STAND, WAVE, HANG, SWIM }

const PAINT := Color("d98a26")
const TRIM := Color("b03c2e")
const CREAM := Color("efe6ce")
const GLASS := Color("4f8796")
const IRON := Color("2b2e33")
const BRASS := Color("d9a93a")
const ROPE := Color("c9b483")
const JACKETS := [Color("c4473a"), Color("3f7fb0"), Color("d8b23c"), Color("8a56a6"), Color("4d9a62")]
const HATS := [Color("efe6ce"), Color("d98a26"), Color("4a5a8a"), Color("d8b23c"), Color("b03c2e")]
# walls reach this far down
const DEPTH := 8.0
const TALL := 0.95
const STEP := 0.5


# faces -z, origin in the middle, skids at -Airlift.BELLY
static func body() -> ArrayMesh:
	var mesh := MeshFactory.cached("copter_body")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.cone(st, Vector3(0, -0.46, 0), 0.36, 0.66, 0.26, 8, TRIM)
	MeshFactory.cone(st, Vector3(0, -0.2, 0), 0.66, 0.68, 0.14, 8, CREAM)
	MeshFactory.cone(st, Vector3(0, -0.06, 0), 0.68, 0.62, 0.24, 8, PAINT)
	MeshFactory.cone(st, Vector3(0, 0.18, 0), 0.62, 0.3, 0.26, 8, PAINT.lightened(0.08))
	# windscreen
	MeshFactory.box(st, Vector3(0, 0.1, -0.5), Vector3(0.78, 0.36, 0.34), GLASS, Vector2(0.7, 0.4))
	MeshFactory.box(st, Vector3(0, 0.1, -0.52), Vector3(0.06, 0.38, 0.34), CREAM, Vector2(1.0, 0.4))
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.6, 0.1, 0.05), Vector3(0.1, 0.24, 0.36), GLASS)
		MeshFactory.box(st, Vector3(side * 0.42, -0.67, -0.02), Vector3(0.1, 0.08, 1.35), IRON)
		for z: float in [-0.32, 0.3]:
			MeshFactory.limb(st, Vector3(side * 0.42, -0.66, z), Vector3(side * 0.28, -0.4, z), 0.07, IRON)
	MeshFactory.cone(st, Vector3(0, 0.42, 0), 0.1, 0.08, 0.24, 5, IRON)
	# tail
	MeshFactory.limb(st, Vector3(0, 0.08, 0.5), Vector3(0, 0.24, 1.5), 0.22, PAINT.darkened(0.1))
	MeshFactory.box(st, Vector3(0, 0.46, 1.52), Vector3(0.09, 0.62, 0.36), TRIM, Vector2(1.0, 0.6))
	MeshFactory.box(st, Vector3(0, 0.2, 1.28), Vector3(0.8, 0.06, 0.24), CREAM)
	# the key that winds it up
	MeshFactory.box(st, Vector3(0, 0.36, 0.78), Vector3(0.07, 0.3, 0.07), BRASS)
	MeshFactory.box(st, Vector3(-0.13, 0.6, 0.78), Vector3(0.2, 0.24, 0.07), BRASS)
	MeshFactory.box(st, Vector3(0.13, 0.6, 0.78), Vector3(0.2, 0.24, 0.07), BRASS)
	return MeshFactory.store("copter_body", st)


static func rotor() -> ArrayMesh:
	var mesh := MeshFactory.cached("copter_rotor")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.cone(st, Vector3(0, -0.05, 0), 0.16, 0.12, 0.14, 6, TRIM)
	for i in 3:
		var turned := Basis(Vector3.UP, TAU * i / 3.0)
		MeshFactory.box(st, turned * Vector3(0.75, 0, 0), Vector3(1.3, 0.04, 0.18), CREAM, Vector2.ONE, turned)
		MeshFactory.box(st, turned * Vector3(1.5, 0, 0), Vector3(0.24, 0.045, 0.18), TRIM, Vector2.ONE, turned)
	return MeshFactory.store("copter_rotor", st)


# turns around x
static func tail_rotor() -> ArrayMesh:
	var mesh := MeshFactory.cached("copter_tail")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3.ZERO, Vector3(0.05, 0.84, 0.1), CREAM)
	MeshFactory.box(st, Vector3.ZERO, Vector3(0.05, 0.1, 0.84), CREAM)
	return MeshFactory.store("copter_tail", st)


# one step of the rope ladder, hangs down from its origin
static func rung() -> ArrayMesh:
	var mesh := MeshFactory.cached("copter_rung")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.19, -STEP * 0.5, 0), Vector3(0.05, STEP, 0.05), ROPE)
	MeshFactory.box(st, Vector3(0, -STEP + 0.03, 0), Vector3(0.46, 0.08, 0.09), Color("8a6238"))
	return MeshFactory.store("copter_rung", st)


# where the end of the ladder will come down
static func ring() -> ArrayMesh:
	var mesh := MeshFactory.cached("copter_ring")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for i in 8:
		var turned := Basis(Vector3.UP, TAU * i / 8.0)
		MeshFactory.box(st, turned * Vector3(0, 0, 0.62), Vector3(0.32, 0.03, 0.11), Color.WHITE, Vector2.ONE, turned)
	return MeshFactory.store("copter_ring", st)


# stands on its origin. HANG holds on to its origin with both hands, SWIM floats around it. faces +z
static func person(look: int, pose: Pose) -> ArrayMesh:
	var key := "copter_person_%d_%d" % [look, pose]
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var jacket: Color = JACKETS[look]
	var foot := 0.0
	match pose:
		Pose.HANG:
			foot = -TALL - 0.12
		Pose.SWIM:
			foot = -0.38
			for i in 8:
				var turned := Basis(Vector3.UP, TAU * i / 8.0)
				MeshFactory.box(st, turned * Vector3(0, 0.05, 0.36), Vector3(0.32, 0.18, 0.18), CREAM if i % 2 else Color("cc4b34"), Vector2.ONE, turned)
	if pose != Pose.SWIM:
		for side: float in [-1.0, 1.0]:
			MeshFactory.box(st, Vector3(side * 0.09, foot + 0.13, 0), Vector3(0.13, 0.26, 0.16), Color("3a4456"))
	MeshFactory.cone(st, Vector3(0, foot + 0.24, 0), 0.23, 0.15, 0.34, 6, jacket)
	MeshFactory.box(st, Vector3(0, foot + 0.7, 0), Vector3(0.26, 0.24, 0.25), MeshFactory.SKIN)
	MeshFactory.box(st, Vector3(0, foot + 0.83, 0), Vector3(0.34, 0.05, 0.34), HATS[look])
	MeshFactory.box(st, Vector3(0, foot + 0.89, 0), Vector3(0.22, 0.12, 0.22), HATS[look])
	for side: float in [-1.0, 1.0]:
		var shoulder := Vector3(side * 0.16, foot + 0.52, 0)
		var hand := shoulder + Vector3(side * 0.14, -0.24, 0.05)
		if pose == Pose.WAVE or pose == Pose.SWIM:
			hand = shoulder + Vector3(side * 0.24, 0.36, 0.05)
		elif pose == Pose.HANG:
			hand = Vector3(side * 0.12, 0.0, 0)
		MeshFactory.limb(st, shoulder, hand, 0.1, jacket.darkened(0.12))
	return MeshFactory.store(key, st)


static func barge() -> ArrayMesh:
	var mesh := MeshFactory.cached("copter_barge")
	if mesh != null:
		return mesh
	var half: Vector2 = RoofTown.HALVES[RoofTown.Size.BARGE]
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, -0.75, 0), Vector3(half.x * 2.0 - 0.3, 1.2, half.y * 2.0 - 0.3), Color("a03e30"), Vector2(1.06, 1.06))
	MeshFactory.box(st, Vector3(0, -0.08, 0), Vector3(half.x * 2.0, 0.16, half.y * 2.0), Color("56707a"))
	for side: float in [-1.0, 1.0]:
		# H
		MeshFactory.strip(st, Vector3(side * 0.62, 0.03, 0), Vector2(0.4, 2.0), CREAM)
		for z: float in [-1.0, 1.0]:
			MeshFactory.box(st, Vector3(side * (half.x - 0.12), 0.28, z * (half.y - 0.12)), Vector3(0.14, 0.56, 0.14), IRON)
			MeshFactory.box(st, Vector3(side * (half.x - 0.12), 0.62, z * (half.y - 0.12)), Vector3(0.24, 0.2, 0.24), Color("e0b64a"))
	MeshFactory.strip(st, Vector3(0, 0.03, 0), Vector2(0.9, 0.4), CREAM)
	for i in 12:
		var a := TAU * i / 12.0
		var b := TAU * (i + 0.62) / 12.0
		var from := Vector3(cos(a), 0, sin(a))
		var to := Vector3(cos(b), 0, sin(b))
		var lift := Vector3.UP * 0.03
		MeshFactory.tri(st, from * 1.55 + lift, to * 1.55 + lift, to * 1.8 + lift, BRASS, Vector3.DOWN)
		MeshFactory.tri(st, from * 1.55 + lift, to * 1.8 + lift, from * 1.8 + lift, BRASS, Vector3.DOWN)
	return MeshFactory.store("copter_barge", st)


static func roof(place: int, size: RoofTown.Size, look: int) -> ArrayMesh:
	var key := "copter_roof_%d_%d_%d" % [place, size, look]
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var entry: Dictionary = CopterPlaces.ALL[place]
	var half: Vector2 = RoofTown.HALVES[size]
	var wall: Color = entry.walls[look % 2]
	var tile: Color = entry.roofs[(look / 2) % 2]
	var wide := half * 2.0
	var st := MeshFactory.begin()
	match entry.form:
		Form.HIP:
			MeshFactory.box(st, Vector3(0, -DEPTH * 0.5 - 0.5, 0), Vector3(wide.x - 0.1, DEPTH, wide.y - 0.1), wall)
			MeshFactory.box(st, Vector3(0, -0.33, 0), Vector3(wide.x + 0.5, 0.62, wide.y + 0.5), tile, Vector2(wide.x / (wide.x + 0.5), wide.y / (wide.y + 0.5)))
			MeshFactory.strip(st, Vector3(0, 0.0, 0), Vector2(wide.x - 0.16, wide.y - 0.16), tile.lightened(0.16))
		Form.SHED:
			MeshFactory.box(st, Vector3(0, -DEPTH * 0.5 - 0.1, 0), Vector3(wide.x, DEPTH, wide.y), wall)
			MeshFactory.box(st, Vector3(0, -0.07, 0), Vector3(wide.x + 0.24, 0.14, wide.y + 0.24), tile)
			# corrugated
			var ribs := roundi(wide.x / 0.5)
			for i in ribs:
				MeshFactory.strip(st, Vector3((i + 0.5) * wide.x / ribs - half.x, 0.015, 0), Vector2(0.13, wide.y + 0.1), tile.darkened(0.14))
		Form.FLAT:
			MeshFactory.box(st, Vector3(0, -DEPTH * 0.5 - 0.02, 0), Vector3(wide.x, DEPTH, wide.y), wall)
			MeshFactory.strip(st, Vector3(0, 0.0, 0), Vector2(wide.x - 0.2, wide.y - 0.2), tile)
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(side * (half.x - 0.06), 0.08, 0), Vector3(0.14, 0.2, wide.y), wall.lightened(0.14))
				MeshFactory.box(st, Vector3(0, 0.08, side * (half.y - 0.06)), Vector3(wide.x, 0.2, 0.14), wall.lightened(0.14))
	var columns: int = [3, 2, 1][size]
	for row in 3:
		for i in columns:
			var x := ((i + 0.5) / columns - 0.5) * wide.x * 0.94
			var is_lit: bool = (i + row * 2 + look) % 3 > 0 or entry.form != Form.FLAT
			_pane(st, Vector3(x, -1.3 - row * 1.35, half.y + 0.015), Vector2(0.44, 0.62), entry.glass if is_lit else Color("2c3040"))
	_top_up(st, half, wall, look)
	return MeshFactory.store(key, st)


# something at the back edge that tells the roofs apart
static func _top_up(st: SurfaceTool, half: Vector2, wall: Color, look: int) -> void:
	var corner := Vector3(half.x - 0.3, 0, -half.y + 0.26)
	match look:
		0:
			MeshFactory.box(st, corner + Vector3(0, 0.3, 0), Vector3(0.34, 0.75, 0.3), wall.darkened(0.2))
			MeshFactory.box(st, corner + Vector3(0, 0.7, 0), Vector3(0.42, 0.1, 0.38), wall.darkened(0.35))
		1:
			corner.x = -corner.x
			MeshFactory.box(st, corner + Vector3(0, 0.45, 0), Vector3(0.06, 0.95, 0.06), IRON)
			MeshFactory.box(st, corner + Vector3(0, 0.85, 0), Vector3(0.6, 0.05, 0.05), IRON)
			MeshFactory.box(st, corner + Vector3(0, 0.66, 0), Vector3(0.42, 0.05, 0.05), IRON)
		2:
			corner.x = -corner.x
			MeshFactory.box(st, corner + Vector3(0, 0.14, 0), Vector3(0.4, 0.3, 0.34), wall.lightened(0.1), Vector2(1.0, 0.3))


static func _pane(st: SurfaceTool, center: Vector3, size: Vector2, color: Color) -> void:
	var x := Vector3(size.x * 0.5, 0, 0)
	var y := Vector3(0, size.y * 0.5, 0)
	MeshFactory.tri(st, center - x - y, center + x - y, center + x + y, color, center + Vector3.FORWARD)
	MeshFactory.tri(st, center - x - y, center + x + y, center - x + y, color, center + Vector3.FORWARD)


# origin at the very top
static func tower(kind: Tower) -> ArrayMesh:
	var key := "copter_tower_%d" % kind
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	match kind:
		Tower.WINDMILL:
			MeshFactory.cone(st, Vector3(0, -12.0, 0), 1.5, 0.62, 11.1, 7, Color("a3967c"))
			MeshFactory.cone(st, Vector3(0, -0.95, 0), 0.78, 0.0, 0.95, 7, Color("8a4a38"))
			for i in 4:
				var turned := Basis(Vector3.BACK, 0.5 + i * PI * 0.5)
				MeshFactory.box(st, Vector3(0, -1.1, 0.85) + turned * Vector3(0, 0.8, 0), Vector3(0.34, 1.3, 0.05), CREAM.darkened(0.2), Vector2.ONE, turned)
			MeshFactory.box(st, Vector3(0, -1.1, 0.8), Vector3(0.2, 0.2, 0.24), IRON)
		Tower.CRANE:
			for x: float in [-0.5, 0.5]:
				for z: float in [-0.4, 0.4]:
					MeshFactory.box(st, Vector3(x, -6.5, z), Vector3(0.16, 11.0, 0.16), Color("b08a34"))
			for i in 3:
				MeshFactory.box(st, Vector3(0, -1.6 - i * 1.3, 0.42), Vector3(1.0, 0.12, 0.08), Color("96742c"))
			MeshFactory.box(st, Vector3(0, -0.72, 0), Vector3(1.3, 0.6, 1.1), Color("8c5a44"))
			MeshFactory.box(st, Vector3(0, -0.2, 0.3), Vector3(0.24, 0.24, 2.6), Color("b08a34"))
			MeshFactory.box(st, Vector3(0, -0.05, 0), Vector3(0.3, 0.1, 0.3), TRIM)
		Tower.PINE:
			MeshFactory.cone(st, Vector3(0, -12.0, 0), 0.4, 0.26, 9.0, 5, Color("5b4430"))
			for i in 3:
				MeshFactory.cone(st, Vector3(0, -3.9 + i * 1.15, 0), 1.35 - i * 0.28, 0.1, 1.7, 7, [Color("3f5636"), Color("496340"), Color("55704a")][i])
		Tower.CHURCH:
			MeshFactory.box(st, Vector3(0, -7.2, 0), Vector3(1.6, 10.0, 1.6), Color("a08a70"))
			MeshFactory.box(st, Vector3(0, -2.2, 0), Vector3(1.8, 0.16, 1.8), Color("bda684"))
			MeshFactory.cone(st, Vector3(0, -2.12, 0), 1.1, 0.0, 2.0, 4, Color("6d5048"))
			_pane(st, Vector3(0, -3.0, 0.82), Vector2(0.7, 0.9), Color("3c3a40"))
			MeshFactory.box(st, Vector3(0, -3.05, 0.84), Vector3(0.4, 0.44, 0.1), BRASS, Vector2(0.6, 1.0))
			MeshFactory.box(st, Vector3(0, -0.12, 0), Vector3(0.1, 0.3, 0.1), BRASS)
		Tower.MAST:
			MeshFactory.box(st, Vector3(0, -8.0, 0), Vector3(1.5, 10.0, 1.5), Color("4e5464"))
			for row in 3:
				for i in 2:
					_pane(st, Vector3(i * 0.6 - 0.3, -3.7 - row * 1.2, 0.77), Vector2(0.34, 0.5), Color("d0b35e") if (row + i) % 2 else Color("2c3040"))
			MeshFactory.cone(st, Vector3(0, -3.0, 0), 0.14, 0.05, 2.8, 4, Color("8a8f9c"))
			for i in 2:
				MeshFactory.box(st, Vector3(0, -2.0 + i * 0.7, 0), Vector3(0.8 - i * 0.3, 0.06, 0.06), Color("8a8f9c"))
			MeshFactory.box(st, Vector3(0, -0.12, 0), Vector3(0.22, 0.24, 0.22), Color("e0503a"))
	return MeshFactory.store(key, st)
