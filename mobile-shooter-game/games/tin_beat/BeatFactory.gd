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
# round, square, pointed and standing on its corner, as on the drums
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
			MeshFactory.cone(st, Vector3.ZERO, 0.36, 0.33, 0.2, 10, color)
			MeshFactory.cone(st, Vector3(0, 0.2, 0), 0.2, 0.17, 0.06, 10, CREAM)
		1:
			MeshFactory.box(st, Vector3(0, 0.1, 0), Vector3(0.62, 0.2, 0.62), color, Vector2(0.92, 0.92))
			MeshFactory.box(st, Vector3(0, 0.22, 0), Vector3(0.3, 0.06, 0.3), CREAM)
		2:
			for part: Array in [[0.46, 0.0, 0.2, color], [0.22, 0.2, 0.06, CREAM]]:
				_wedge(st, part[0], part[1], part[2], part[3])
		_:
			MeshFactory.box(st, Vector3(0, 0.1, 0), Vector3(0.52, 0.2, 0.52), color, Vector2(0.92, 0.92), Basis(Vector3.UP, PI * 0.25))
			MeshFactory.box(st, Vector3(0, 0.22, 0), Vector3(0.25, 0.06, 0.25), CREAM, Vector2.ONE, Basis(Vector3.UP, PI * 0.25))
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
			MeshFactory.cone(st, Vector3(0, 0, 0.38), 0.2, 0.2, 0.05, 10, COLORS[column])
		1:
			MeshFactory.box(st, Vector3(0, 0.02, 0.38), Vector3(0.34, 0.06, 0.34), COLORS[column])
		2:
			_wedge(st, 0.25, 0.0, 0.05, COLORS[column], Vector3(0, 0, 0.38))
		_:
			MeshFactory.box(st, Vector3(0, 0.02, 0.38), Vector3(0.29, 0.06, 0.29), COLORS[column], Vector2.ONE, Basis(Vector3.UP, PI * 0.25))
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


# a flat three-cornered block, its point towards -z
static func _wedge(st: SurfaceTool, wide: float, low: float, high: float, color: Color, at := Vector3.ZERO) -> void:
	var points: Array[Vector3] = []
	for i in 3:
		points.append(at + Vector3(sin(TAU * i / 3.0), 0, -cos(TAU * i / 3.0)) * wide + Vector3(0, low, wide * 0.18))
	var up := Vector3(0, high, 0)
	var inside := at + Vector3(0, low + high * 0.5, wide * 0.18)
	MeshFactory.tri(st, points[0] + up, points[1] + up, points[2] + up, color, inside)
	for i in 3:
		var a := points[i]
		var b := points[(i + 1) % 3]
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
