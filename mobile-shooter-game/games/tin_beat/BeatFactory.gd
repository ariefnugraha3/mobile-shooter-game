class_name BeatFactory
extends RefCounted

# the barrel of a music box with its pins, the steel comb, and tin musicians. they look towards +z

enum Player { TRUMPET, CYMBALS, FLAG, TUBA }

const RADIUS := 2.6
const LANE := 1.3
# the barrel turns once in four bars, so its beat lines fit
const BEATS_AROUND := 16
const SIDES := 32
const STEEL := Color("b9c1c8")
const DARK := Color("2c2e34")
const BRASS := Color("c99a35")
const WOOD := Color("6d4a34")
const CREAM := Color("e8dfc6")
# star, twin bars, chevron and bowtie, as on the drums
const COLORS := [Color("dc4a38"), Color("3f86d8"), Color("f0bc34"), Color("46ab5c")]
const COATS := [Color("b03a34"), Color("3b5a94"), Color("3f7a52"), Color("8a4a80")]


# lies along x
static func barrel() -> ArrayMesh:
	var mesh := MeshFactory.cached("beat_barrel")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for i in SIDES:
		var a := TAU * i / SIDES
		var b := TAU * (i + 1) / SIDES
		for lane in Drumline.COLUMNS:
			var x := (lane - Drumline.COLUMNS * 0.5) * LANE
			var tone: Color = WOOD.lerp(COLORS[lane], 0.16).darkened(0.1 if i % 2 else 0.0)
			_strip(st, x, x + LANE, a, b, RADIUS, tone)
		for line in Drumline.COLUMNS + 1:
			var x := (line - Drumline.COLUMNS * 0.5) * LANE
			_strip(st, x - 0.04, x + 0.04, a, b, RADIUS + 0.03, BRASS.darkened(0.15))
		if i % 2 == 0:
			var is_bar := i % 8 == 0
			var wide := 0.035 if is_bar else 0.014
			_strip(st, -LANE * 2.0, LANE * 2.0, a - wide, a + wide, RADIUS + 0.02, CREAM if is_bar else WOOD.lightened(0.2))
	for side: float in [-1.0, 1.0]:
		# a rim with cogs
		var x := side * (LANE * 2.0 + 0.12)
		for i in SIDES:
			var a := TAU * i / SIDES
			_strip(st, x - 0.1, x + 0.1, a, a + TAU / SIDES, RADIUS + (0.26 if i % 2 else 0.12), BRASS if i % 2 else BRASS.darkened(0.3))
	return MeshFactory.store("beat_barrel", st)


# foot at the origin, stands out along +y
static func pin(column: int) -> ArrayMesh:
	var key := "beat_pin_%d" % column
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var color: Color = COLORS[column]
	var st := MeshFactory.begin()
	match column:
		0:
			_star(st, 0.44, 0.21, 0.0, 0.2, color)
			_star(st, 0.22, 0.11, 0.2, 0.06, CREAM)
		1:
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(0, 0.1, side * 0.18), Vector3(0.66, 0.2, 0.21), color, Vector2(0.92, 0.92))
				MeshFactory.box(st, Vector3(0, 0.22, side * 0.18), Vector3(0.38, 0.06, 0.09), CREAM)
		2:
			_chevron(st, 0.42, 0.24, 0.0, 0.2, color)
			_chevron(st, 0.25, 0.12, 0.2, 0.06, CREAM, Vector3(0, 0, 0.04))
		_:
			_bowtie(st, 0.38, 0.28, 0.0, 0.2, color)
			MeshFactory.box(st, Vector3(0, 0.22, 0), Vector3(0.22, 0.07, 0.22), CREAM)
	return MeshFactory.store(key, st)


# one tooth of the comb, its tip at the origin, with the sign of its drum
static func tooth(column: int) -> ArrayMesh:
	var key := "beat_tooth_%d" % column
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, -0.04, 0.34), Vector3(1.02, 0.1, 0.72), STEEL, Vector2(0.96, 0.96))
	MeshFactory.box(st, Vector3(0, 0.02, 0.0), Vector3(1.08, 0.08, 0.1), COLORS[column])
	match column:
		0:
			_star(st, 0.25, 0.12, 0.0, 0.05, COLORS[column], Vector3(0, 0, 0.38))
		1:
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(0, 0.02, 0.38 + side * 0.14), Vector3(0.42, 0.06, 0.09), COLORS[column])
		2:
			_chevron(st, 0.24, 0.13, 0.0, 0.05, COLORS[column], Vector3(0, 0, 0.38))
		_:
			_bowtie(st, 0.22, 0.16, 0.0, 0.05, COLORS[column], Vector3(0, 0, 0.38))
	return MeshFactory.store(key, st)


# the front of the wagon below the comb
static func board() -> ArrayMesh:
	var mesh := MeshFactory.cached("beat_board")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	# dark, because the hud writes on it
	MeshFactory.box(st, Vector3(0, -0.2, 0), Vector3(6.4, 0.1, 0.3), Color("4a3432"))
	MeshFactory.box(st, Vector3(0, -0.5, 0.0), Vector3(6.4, 0.5, 0.24), Color("3c2a2c"))
	MeshFactory.box(st, Vector3(0, -2.3, -0.06), Vector3(6.4, 4.0, 0.2), Color("7c3f3a"))
	for i in 9:
		var x := (i - 4) * 0.72
		MeshFactory.tri(st, Vector3(x - 0.34, -0.76, 0.1), Vector3(x + 0.34, -0.76, 0.1), Vector3(x, -1.3, 0.1), COLORS[i % 4].darkened(0.12) if i % 2 else CREAM.darkened(0.1), Vector3(x, -0.9, -1))
	return MeshFactory.store("beat_board", st)


# without legs, 1.75 high
static func musician(kind: Player) -> ArrayMesh:
	var key := "beat_musician_%d" % kind
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var coat: Color = COATS[kind]
	var st := MeshFactory.begin()
	MeshFactory.cone(st, Vector3(0, 0.42, 0), 0.3, 0.25, 0.56, 8, coat)
	MeshFactory.cone(st, Vector3(0, 0.5, 0), 0.31, 0.3, 0.07, 8, BRASS)
	MeshFactory.box(st, Vector3(0, 0.8, 0.22), Vector3(0.09, 0.34, 0.06), BRASS)
	MeshFactory.box(st, Vector3(0, 1.13, 0), Vector3(0.34, 0.3, 0.32), Color("e0b48c"))
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.08, 1.16, 0.165), Vector3(0.06, 0.08, 0.02), DARK)
	MeshFactory.cone(st, Vector3(0, 1.26, 0), 0.24, 0.25, 0.36, 8, coat.darkened(0.15))
	MeshFactory.box(st, Vector3(0, 1.28, 0.2), Vector3(0.36, 0.04, 0.16), DARK)
	match kind:
		Player.TRUMPET:
			_arms(st, Vector3(0.1, 1.02, 0.36), Vector3(-0.1, 1.02, 0.36), coat)
			MeshFactory.limb(st, Vector3(0, 1.04, 0.2), Vector3(0, 1.14, 0.78), 0.07, BRASS)
			_horn(st, Vector3(0, 1.14, 0.74), Vector3(0, 1.18, 1.0), 0.17)
			MeshFactory.box(st, Vector3(0, 1.75, 0), Vector3(0.08, 0.26, 0.08), CREAM)
		Player.CYMBALS:
			_arms(st, Vector3(0.24, 0.98, 0.42), Vector3(-0.24, 0.98, 0.42), coat)
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(side * 0.24, 1.0, 0.46), Vector3(0.05, 0.56, 0.56), BRASS.lightened(0.15))
				MeshFactory.box(st, Vector3(side * 0.24, 1.0, 0.46), Vector3(0.05, 0.56, 0.56), BRASS.lightened(0.15), Vector2.ONE, Basis(Vector3.RIGHT, PI * 0.25))
			MeshFactory.box(st, Vector3(0, 1.7, 0), Vector3(0.3, 0.16, 0.08), CREAM)
		Player.FLAG:
			_arms(st, Vector3(0.26, 1.0, 0.24), Vector3(0.24, 0.74, 0.28), coat)
			MeshFactory.box(st, Vector3(0.28, 1.5, 0.28), Vector3(0.06, 2.1, 0.06), WOOD)
			MeshFactory.box(st, Vector3(-0.1, 2.26, 0.28), Vector3(0.7, 0.5, 0.04), COLORS[2])
			MeshFactory.box(st, Vector3(-0.1, 2.26, 0.3), Vector3(0.7, 0.14, 0.04), COLORS[0])
		_:
			_arms(st, Vector3(0.2, 0.82, 0.4), Vector3(-0.2, 0.7, 0.4), coat)
			MeshFactory.box(st, Vector3(0, 0.76, 0.42), Vector3(0.52, 0.46, 0.24), BRASS)
			MeshFactory.limb(st, Vector3(0.2, 0.9, 0.42), Vector3(0.3, 1.5, 0.3), 0.15, BRASS)
			_horn(st, Vector3(0.29, 1.46, 0.31), Vector3(0.36, 1.8, 0.24), 0.36)
	return MeshFactory.store(key, st)


# hangs from the origin
static func leg() -> ArrayMesh:
	var mesh := MeshFactory.cached("beat_leg")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, -0.2, 0), Vector3(0.17, 0.4, 0.18), CREAM)
	MeshFactory.box(st, Vector3(0, -0.4, 0.04), Vector3(0.18, 0.1, 0.28), DARK)
	return MeshFactory.store("beat_leg", st)


# paper lanterns on a string between two poles
static func lanterns() -> ArrayMesh:
	var mesh := MeshFactory.cached("beat_lanterns")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(-1.1, 1.3, 0), Vector3(0.09, 2.6, 0.09), WOOD)
	MeshFactory.box(st, Vector3(0, 2.52, 0), Vector3(2.3, 0.05, 0.05), WOOD.darkened(0.2))
	for i in 3:
		var at := Vector3((i - 1) * 0.72, 2.02 - (i % 2) * 0.12, 0)
		var tone: Color = [Color("f2763a"), Color("ffd06a"), Color("f05a4a")][i]
		MeshFactory.cone(st, at, 0.13, 0.24, 0.18, 5, tone)
		MeshFactory.cone(st, at + Vector3(0, 0.18, 0), 0.24, 0.13, 0.18, 5, tone.lightened(0.1))
	return MeshFactory.store("beat_lanterns", st)


static func _strip(st: SurfaceTool, from: float, to: float, a: float, b: float, radius: float, color: Color) -> void:
	var low := Vector3(0, sin(a), cos(a)) * radius
	var high := Vector3(0, sin(b), cos(b)) * radius
	var x := Vector3(from, 0, 0)
	var y := Vector3(to, 0, 0)
	MeshFactory.tri(st, low + x, low + y, high + y, color, Vector3((from + to) * 0.5, 0, 0))
	MeshFactory.tri(st, low + x, high + y, high + x, color, Vector3((from + to) * 0.5, 0, 0))


# a flat five-pointed star prism, top point towards -z
static func _star(st: SurfaceTool, outer: float, inner: float, low: float, high: float, color: Color, at := Vector3.ZERO) -> void:
	var center := at + Vector3(0, low, outer * 0.06)
	var up := Vector3(0, high, 0)
	var inside := center + up * 0.5
	var rim: Array[Vector3] = []
	for i in 10:
		var angle := TAU * i / 10.0
		var r := outer if i % 2 == 0 else inner
		rim.append(center + Vector3(sin(angle), 0, -cos(angle)) * r)
	for i in 10:
		var a := rim[i]
		var b := rim[(i + 1) % 10]
		MeshFactory.tri(st, center + up, a + up, b + up, color, inside)
		MeshFactory.tri(st, a, b, b + up, color.darkened(0.12), inside)
		MeshFactory.tri(st, a, b + up, a + up, color.darkened(0.12), inside)


# a parade chevron prism pointing towards -z, built from two convex arms
static func _chevron(st: SurfaceTool, span: float, thick: float, low: float, high: float, color: Color, at := Vector3.ZERO) -> void:
	var top := at + Vector3(0, low, -span * 0.72)
	var inner_top := top + Vector3(0, 0, thick)
	var outer_z := at.z + span * 0.22
	var inner_z := outer_z + thick
	for side: float in [-1.0, 1.0]:
		var wing_out := Vector3(at.x + side * span * 0.9, at.y + low, outer_z)
		var wing_in := Vector3(at.x + side * span * 0.9, at.y + low, inner_z)
		_prism(st, [top, wing_out, wing_in, inner_top], high, color)


# two opposing triangular wings meeting at a center knot
static func _bowtie(st: SurfaceTool, half_x: float, half_z: float, low: float, high: float, color: Color, at := Vector3.ZERO) -> void:
	var mid := at + Vector3(0, low, 0)
	for side: float in [-1.0, 1.0]:
		var a := mid + Vector3(side * half_x, 0, -half_z)
		var b := mid + Vector3(side * half_x, 0, half_z)
		_prism(st, [mid, a, b], high, color)
	MeshFactory.cone(st, mid, half_z * 0.44, half_z * 0.44, high, 8, color.lightened(0.05))


# extrudes a convex polygon lying in the xz plane upward by `high`
static func _prism(st: SurfaceTool, points: Array[Vector3], high: float, color: Color) -> void:
	var up := Vector3(0, high, 0)
	var inside := Vector3.ZERO
	for p in points:
		inside += p
	inside = inside / float(points.size()) + up * 0.5
	for i in range(1, points.size() - 1):
		MeshFactory.tri(st, points[0] + up, points[i] + up, points[i + 1] + up, color, inside)
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		MeshFactory.tri(st, a, b, b + up, color.darkened(0.12), inside)
		MeshFactory.tri(st, a, b + up, a + up, color.darkened(0.12), inside)


static func _arms(st: SurfaceTool, left: Vector3, right: Vector3, coat: Color) -> void:
	MeshFactory.limb(st, Vector3(0.28, 0.88, 0), left, 0.13, coat.lightened(0.08))
	MeshFactory.limb(st, Vector3(-0.28, 0.88, 0), right, 0.13, coat.lightened(0.08))


static func _horn(st: SurfaceTool, from: Vector3, to: Vector3, wide: float) -> void:
	var way := (to - from).normalized()
	var side := way.cross(Vector3.RIGHT if absf(way.x) < 0.9 else Vector3.UP).normalized()
	var other := way.cross(side)
	for i in 8:
		var a := side * cos(TAU * i / 8.0) + other * sin(TAU * i / 8.0)
		var b := side * cos(TAU * (i + 1) / 8.0) + other * sin(TAU * (i + 1) / 8.0)
		MeshFactory.tri(st, from, to + a * wide, to + b * wide, BRASS, (from + to) * 0.5 - way * 0.02)
		MeshFactory.tri(st, to, to + a * wide, to + b * wide, BRASS.darkened(0.45), from)
