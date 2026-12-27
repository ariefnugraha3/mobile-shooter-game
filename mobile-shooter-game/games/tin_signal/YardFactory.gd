class_name YardFactory
extends RefCounted

# wagons with their toys, engines and everything that stands at the switches.
# what rolls faces +z, the way it goes, and has its origin on the ground between the rails

const RAIL_TOP := 0.14
const GAUGE := 0.4
const FLOOR := 0.52
const WAGON_LENGTH := 1.36
const ENGINE_LENGTH := 1.7
# from the ground to the line of sight. signs and flat toys lean back this far
const SIGHT := 0.977
const SIGN := Vector2(1.56, 1.3)
const ICON_CELL := 0.12
const DIGIT_CELL := 0.1

const IRON := Color("2b2e33")
const CREAM := Color("efe6ce")
const BRASS := Color("d9a93a")
const BOARD := Color("17181f")
# the way a switch lies. none of the goods has this colour
const LEAD := Color("7ff0df")


static func wagon(kind: Goods.Kind) -> ArrayMesh:
	var key := "signal_wagon_%d" % kind
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0.42, 0), Vector3(1.12, 0.2, WAGON_LENGTH), Color("6a5138"))
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.5, 0.5, 0), Vector3(0.12, 0.12, WAGON_LENGTH), Color("8f7352"))
		for z: float in [-0.42, 0.42]:
			MeshFactory.box(st, Vector3(side * GAUGE, 0.28, z), Vector3(0.12, 0.28, 0.34), IRON)
	MeshFactory.box(st, Vector3(0, 0.38, WAGON_LENGTH * 0.5 + 0.1), Vector3(0.14, 0.1, 0.22), IRON)
	_toy(st, kind)
	return MeshFactory.store(key, st)


# on the back of a wagon in a hurry, turns about its own z
static func key() -> ArrayMesh:
	var mesh := MeshFactory.cached("signal_key")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0, -0.1), Vector3(0.1, 0.1, 0.3), BRASS.darkened(0.2))
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.28, 0, -0.3), Vector3(0.4, 0.36, 0.12), BRASS)
	MeshFactory.box(st, Vector3(0, 0, -0.3), Vector3(0.2, 0.14, 0.12), BRASS)
	return MeshFactory.store("signal_key", st)


# a small tank engine
static func engine() -> ArrayMesh:
	var mesh := MeshFactory.cached("signal_engine")
	if mesh != null:
		return mesh
	var paint := Color("56707a")
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0.44, 0), Vector3(1.16, 0.24, ENGINE_LENGTH), IRON)
	_drum(st, Vector3(0, 0.92, 0.28), 0.4, 1.06, paint)
	_drum(st, Vector3(0, 0.92, 0.84), 0.32, 0.08, BRASS)
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.47, 0.76, 0.16), Vector3(0.22, 0.46, 0.78), paint.darkened(0.15))
		MeshFactory.box(st, Vector3(side * 0.36, 0.48, ENGINE_LENGTH * 0.5 + 0.04), Vector3(0.2, 0.2, 0.12), CREAM)
		for z: float in [-0.5, 0.0, 0.5]:
			MeshFactory.box(st, Vector3(side * GAUGE, 0.28, z), Vector3(0.12, 0.3, 0.36), Color("a8483a"))
	MeshFactory.cone(st, Vector3(0, 1.26, 0.6), 0.13, 0.2, 0.4, 6, IRON)
	MeshFactory.cone(st, Vector3(0, 1.26, 0.12), 0.18, 0.08, 0.24, 6, BRASS)
	MeshFactory.box(st, Vector3(0, 1.06, -0.54), Vector3(1.06, 1.04, 0.56), paint)
	MeshFactory.box(st, Vector3(0, 1.24, -0.25), Vector3(0.8, 0.34, 0.04), Color("27313a"))
	MeshFactory.box(st, Vector3(0, 1.62, -0.54), Vector3(1.22, 0.1, 0.78), CREAM.darkened(0.12), Vector2(0.86, 0.9))
	return MeshFactory.store("signal_engine", st)


# frame of a sign, over the way into a siding
static func gantry() -> ArrayMesh:
	var mesh := MeshFactory.cached("signal_gantry")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.92, 0.85, 0), Vector3(0.12, 1.7, 0.12), Color("4a4f55"))
		MeshFactory.box(st, Vector3(side * 0.92, 0.08, 0), Vector3(0.26, 0.16, 0.26), Color("6b6f73"))
	MeshFactory.box(st, Vector3(0, 1.66, 0), Vector3(1.96, 0.12, 0.12), Color("4a4f55"))
	return MeshFactory.store("signal_gantry", st)


# origin at its lower edge, unshaded so that it can be read at night
static func board(kind: Goods.Kind) -> ArrayMesh:
	var key := "signal_board_%d" % kind
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var middle := Vector3(0, SIGN.y * 0.5, 0)
	MeshFactory.box(st, middle, Vector3(SIGN.x, SIGN.y, 0.08), CREAM.darkened(0.12))
	MeshFactory.box(st, middle + Vector3(0, 0, 0.02), Vector3(SIGN.x - 0.12, SIGN.y - 0.12, 0.08), BOARD)
	_cells(st, Goods.ICONS[kind], ICON_CELL, middle + Vector3(0, 0, 0.08), Goods.COLORS[kind])
	return MeshFactory.store(key, st)


# kerbs along a siding in the colour of what it waits for
static func bay(kind: Goods.Kind) -> ArrayMesh:
	var key := "signal_bay_%d" % kind
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var from := YardPlan.GATE + 0.9
	var long := YardPlan.END + 0.6 - from
	var paint: Color = Goods.COLORS[kind]
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.86, 0.08, from + long * 0.5), Vector3(0.2, 0.18, long), paint.darkened(0.12))
	return MeshFactory.store(key, st)


# number plate of a switch
static func post(number: int) -> ArrayMesh:
	var key := "signal_post_%d" % number
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var lean := Basis(Vector3.RIGHT, SIGHT - PI * 0.5)
	MeshFactory.box(st, Vector3(0, 0.2, 0), Vector3(0.14, 0.4, 0.14), IRON)
	var at := Vector3(0, 0.62, 0)
	MeshFactory.box(st, at, Vector3(0.86, 0.96, 0.1), IRON, Vector2.ONE, lean)
	MeshFactory.box(st, at + lean * Vector3(0, 0, 0.03), Vector3(0.76, 0.86, 0.1), CREAM, Vector2.ONE, lean)
	_cells(st, PixelFont.GLYPHS[str(number)].split("/"), DIGIT_CELL, at + lean * Vector3(0, 0, 0.1), IRON, lean)
	return MeshFactory.store(key, st)


# lies between the rails and points where the switch leads
static func lead(plan: YardPlan, track: int) -> ArrayMesh:
	var key := "signal_lead_%s_%d" % [plan.cache_key, track]
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var way := plan.tracks[track]
	var start := plan.switch_at(track / 2)
	var st := MeshFactory.begin()
	var ends: Array[Vector3] = []
	var sides: Array[Vector3] = []
	for i in 7:
		var z := way.z_at(0.1 + i * 0.32)
		var heading := way.heading(z)
		ends.append(Vector3(way.x_at(z) - start.x, 0.0, z - start.y))
		sides.append(Vector3(cos(heading), 0, -sin(heading)))
	for i in 5:
		var a := ends[i] - sides[i] * 0.2
		var b := ends[i] + sides[i] * 0.2
		var c := ends[i + 1] + sides[i + 1] * 0.2
		var d := ends[i + 1] - sides[i + 1] * 0.2
		MeshFactory.tri(st, a, b, c, Color.WHITE, Vector3.DOWN * 9.0)
		MeshFactory.tri(st, a, c, d, Color.WHITE, Vector3.DOWN * 9.0)
	var ahead := (ends[6] - ends[5]).normalized()
	MeshFactory.tri(st, ends[5] - sides[5] * 0.52, ends[5] + sides[5] * 0.52, ends[5] + ahead * 0.8, Color.WHITE, Vector3.DOWN * 9.0)
	return MeshFactory.store(key, st)


# where the player sits
static func tower() -> ArrayMesh:
	var mesh := MeshFactory.cached("signal_tower")
	if mesh != null:
		return mesh
	var wall := Color("9c8a6b")
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0.8, 0), Vector3(1.3, 1.6, 1.3), Color("7d5a4a"))
	MeshFactory.box(st, Vector3(0, 1.95, 0), Vector3(1.7, 0.8, 1.7), wall)
	MeshFactory.box(st, Vector3(0, 2.02, 0.86), Vector3(1.4, 0.46, 0.04), Color("ffd98a"))
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.86, 2.02, 0), Vector3(0.04, 0.46, 1.4), Color("ffd98a"))
	for x: float in [-0.24, 0.24]:
		MeshFactory.box(st, Vector3(x, 2.02, 0.88), Vector3(0.07, 0.46, 0.04), wall.darkened(0.3))
	MeshFactory.box(st, Vector3(0, 2.56, 0), Vector3(2.1, 0.42, 2.1), Color("4f6f69"), Vector2(0.35, 0.35))
	MeshFactory.box(st, Vector3(0, 0.5, 0.68), Vector3(0.46, 1.0, 0.06), Color("4a3a2c"))
	return MeshFactory.store("signal_tower", st)


static func _toy(st: SurfaceTool, kind: Goods.Kind) -> void:
	var paint: Color = Goods.COLORS[kind]
	match kind:
		Goods.Kind.BALL:
			for row in 5:
				for i in 8:
					var points: Array[Vector3] = []
					for down: int in [row, row + 1]:
						for turn: int in [i, i + 1]:
							points.append(Vector3(0, FLOOR + 0.56, 0) + Vector3(sin(PI * down / 5.0) * cos(TAU * turn / 8.0),
									cos(PI * down / 5.0), sin(PI * down / 5.0) * sin(TAU * turn / 8.0)) * 0.58)
					var tone := CREAM if i % 4 == 1 else paint
					var inside := Vector3(0, FLOOR + 0.56, 0)
					if row < 4:
						MeshFactory.tri(st, points[0], points[2], points[3], tone, inside)
					if row > 0:
						MeshFactory.tri(st, points[0], points[3], points[1], tone, inside)
		Goods.Kind.BLOCK:
			MeshFactory.box(st, Vector3(0, FLOOR + 0.47, 0), Vector3(0.94, 0.94, 0.94), paint)
			MeshFactory.box(st, Vector3(0, FLOOR + 0.93, 0), Vector3(0.62, 0.06, 0.62), CREAM)
			MeshFactory.box(st, Vector3(0, FLOOR + 0.94, 0), Vector3(0.34, 0.1, 0.34), paint)
			MeshFactory.box(st, Vector3(0, FLOOR + 0.47, 0.46), Vector3(0.6, 0.6, 0.06), CREAM)
		Goods.Kind.CONE:
			var wide := [0.58, 0.44, 0.34, 0.2, 0.0]
			for i in 4:
				MeshFactory.cone(st, Vector3(0, FLOOR + i * 0.34, 0), wide[i], wide[i + 1], 0.34, 8, CREAM if i == 1 else paint)
		Goods.Kind.STAR:
			var points: PackedVector2Array = []
			for i in 10:
				points.append(Vector2.from_angle(PI * 0.5 + i * TAU / 10.0) * (0.72 if i % 2 == 0 else 0.33))
			_plate(st, points, paint)
		Goods.Kind.MOON:
			var points: PackedVector2Array = []
			for i in 8:
				points.append(Vector2.from_angle(0.9 + i * (TAU - 1.8) / 7.0) * 0.68)
			for i in range(5, 0, -1):
				points.append(Vector2(0.42, 0) + Vector2.from_angle(PI * 0.5 + 0.16 + i * (PI - 0.32) / 6.0) * 0.5)
			_plate(st, points, paint)
		Goods.Kind.RING:
			_stand(st)
			var lean := _lean()
			for i in 8:
				var corners: Array[Vector3] = []
				for turn: float in [i, i + 1]:
					var out := Vector2.from_angle((turn + 0.5) * TAU / 8.0)
					for wide: float in [0.7, 0.32]:
						corners.append(lean * Vector3(out.x * wide, out.y * wide, 0.14))
						corners.append(lean * Vector3(out.x * wide, out.y * wide, -0.14))
				var middle := (corners[0] + corners[3] + corners[4] + corners[7]) * 0.25
				# front, outer rim, inner rim
				for face: Array in [[0, 4, 6, 2], [0, 4, 5, 1], [2, 6, 7, 3]]:
					var up := Vector3(0, FLOOR + 0.66, 0)
					var tone := paint if face[3] == 2 else paint.darkened(0.25)
					MeshFactory.tri(st, up + corners[face[0]], up + corners[face[1]], up + corners[face[2]], tone, up + middle)
					MeshFactory.tri(st, up + corners[face[0]], up + corners[face[2]], up + corners[face[3]], tone, up + middle)


static func _lean() -> Basis:
	return Basis(Vector3.RIGHT, SIGHT - PI * 0.5)


static func _stand(st: SurfaceTool) -> void:
	MeshFactory.box(st, Vector3(0, FLOOR + 0.12, -0.1), Vector3(0.6, 0.24, 0.5), Color("4b3d2d"))


# a flat toy cut from thick tin, leaning back so that it can be recognised from above
static func _plate(st: SurfaceTool, outline: PackedVector2Array, color: Color) -> void:
	_stand(st)
	var lean := _lean()
	var up := Vector3(0, FLOOR + 0.66, 0)
	var front := func(at: Vector2, z: float) -> Vector3: return up + lean * Vector3(at.x, at.y, z)
	var faces := Geometry2D.triangulate_polygon(outline)
	for i in range(0, faces.size(), 3):
		MeshFactory.tri(st, front.call(outline[faces[i]], 0.14), front.call(outline[faces[i + 1]], 0.14),
				front.call(outline[faces[i + 2]], 0.14), color, front.call(outline[faces[i]], -1.0))
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var out := (b - a).orthogonal().normalized()
		if Geometry2D.is_point_in_polygon((a + b) * 0.5 + out * 0.02, outline):
			out = -out
		var inside: Vector3 = front.call((a + b) * 0.5 - out, 0.0)
		MeshFactory.tri(st, front.call(a, 0.14), front.call(b, 0.14), front.call(b, -0.14), color.darkened(0.25), inside)
		MeshFactory.tri(st, front.call(a, 0.14), front.call(b, -0.14), front.call(a, -0.14), color.darkened(0.25), inside)


# rows of # turned into flat bars, facing +z of the basis
static func _cells(st: SurfaceTool, rows: Array, cell: float, at: Vector3, color: Color, turned := Basis.IDENTITY) -> void:
	for y in rows.size():
		var row: String = rows[y]
		var x := 0
		while x < row.length():
			if row[x] != "#":
				x += 1
				continue
			var from := x
			while x < row.length() and row[x] == "#":
				x += 1
			var left := (from - row.length() * 0.5) * cell
			var right := (x - row.length() * 0.5) * cell
			var top := (rows.size() * 0.5 - y) * cell
			var corners: Array[Vector3] = []
			for corner: Vector2 in [Vector2(left, top), Vector2(right, top), Vector2(right, top - cell), Vector2(left, top - cell)]:
				corners.append(at + turned * Vector3(corner.x, corner.y, 0))
			var inside := corners[0] - turned.z
			MeshFactory.tri(st, corners[0], corners[1], corners[2], color, inside)
			MeshFactory.tri(st, corners[0], corners[2], corners[3], color, inside)


# lies along z, seen from the front
static func _drum(st: SurfaceTool, center: Vector3, radius: float, long: float, color: Color) -> void:
	var half := Vector3(0, 0, long * 0.5)
	for i in 8:
		var a := Vector3(cos(TAU * i / 8.0), sin(TAU * i / 8.0), 0) * radius
		var b := Vector3(cos(TAU * (i + 1) / 8.0), sin(TAU * (i + 1) / 8.0), 0) * radius
		MeshFactory.tri(st, center + a - half, center + b - half, center + b + half, color, center)
		MeshFactory.tri(st, center + a - half, center + b + half, center + a + half, color, center)
		MeshFactory.tri(st, center + half, center + a + half, center + b + half, color.lightened(0.08), center)
