class_name PinFactory
extends RefCounted

# tables and what stands on them. the table lies in x and -z, its lower edge at z = 0

enum Toy { SEAL, CART, BARREL, ROCKET, GHOST }
enum Pattern { STRIPES, PLANKS, WAVES, STARS, CHECKS }

const CREAM := Color("efe6ce")
const IRON := Color("33363c")
const STEEL := Color("aeb6bd")
const GOLD := Color("e0b040")
const HOLE := Color("14141c")
const RAIL_HEIGHT := 0.5
const RAIL_WIDTH := 0.24
# the cabinet is a little bigger than the field
const SIDE := 5.75
const TOP := 14.75
const APRON := 1.5
const CELL := 1.0


static func at(spot: Vector2, height := 0.0) -> Vector3:
	return Vector3(spot.x, height, -spot.y)


# painted wood
static func floor_of(theme: int) -> ArrayMesh:
	var key := "pin_floor_%d" % theme
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var entry := PinThemes.ALL[theme]
	var st := MeshFactory.begin()
	var rows := roundi((PinTable.HEIGHT + 1.0) / CELL)
	var columns := roundi(PinTable.HALF * 2.0 / CELL)
	for r in rows:
		for c in columns:
			var middle := Vector2(-PinTable.HALF + (c + 0.5) * CELL, -1.0 + (r + 0.5) * CELL)
			var corners: Array[Vector2] = []
			for k: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				corners.append(middle + k * CELL * 0.5)
			var turn := (r + c) % 2
			for half in 2:
				var a := corners[turn]
				var b := corners[(turn + 1 + half) % 4]
				var d := corners[(turn + 2 + half) % 4]
				MeshFactory.tri(st, at(a), at(b), at(d), _paint(entry, (a + b + d) / 3.0), Vector3.DOWN * 9.0)
	return MeshFactory.store(key, st)


static func _paint(entry: Dictionary, spot: Vector2) -> Color:
	var from := spot - Vector2(PinTable.MIDDLE, 8.6)
	var is_alt := false
	match entry.pattern:
		Pattern.STRIPES:
			is_alt = posmod(floori((spot.x + PinTable.HALF) * 0.5), 2) == 1
		Pattern.PLANKS:
			is_alt = posmod(floori(spot.x) + floori(spot.y / 4.0), 2) == 1
		Pattern.WAVES:
			is_alt = posmod(floori(spot.y * 0.7 + sin(spot.x * 1.1) * 0.7), 2) == 1
		Pattern.STARS:
			is_alt = posmod(floori(from.length() * 0.6), 2) == 1
		Pattern.CHECKS:
			is_alt = posmod(floori((spot.x + PinTable.HALF) * 0.5) + floori((spot.y + 1.0) * 0.5), 2) == 1
	var color: Color = entry.felt_alt if is_alt else entry.felt
	if spot.x > PinTable.LANE:
		color = entry.rail.darkened(0.3)
	return color


# side walls with bulbs, the arch and everything else that is the same on every table
static func cabinet(theme: int) -> ArrayMesh:
	var key := "pin_cabinet_%d" % theme
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var entry := PinThemes.ALL[theme]
	var st := MeshFactory.begin()
	var wood: Color = entry.rail
	_rail(st, Vector2(PinTable.LANE, 0), Vector2(PinTable.LANE, PinTable.LANE_TOP), STEEL.darkened(0.2), 0.12, RAIL_HEIGHT)
	# fills the corners of the arch
	for side: float in [-1.0, 1.0]:
		var outer := Vector2(side * PinTable.HALF, PinTable.HEIGHT)
		var middle := Vector2(side * (PinTable.HALF - PinTable.CORNER), PinTable.HEIGHT - PinTable.CORNER)
		for i in 6:
			var from := Vector2.from_angle(PI * 0.5 * i / 6.0) * PinTable.CORNER
			var to := Vector2.from_angle(PI * 0.5 * (i + 1) / 6.0) * PinTable.CORNER
			from.x *= side
			to.x *= side
			var lift := RAIL_HEIGHT - 0.04
			MeshFactory.tri(st, at(middle + from, lift), at(middle + to, lift), at(outer, lift), entry.paint.darkened(0.25), Vector3.DOWN * 9.0)
			MeshFactory.tri(st, at(middle + from, lift), at(middle + to, lift), at(middle + to), STEEL.darkened(0.25), at(outer))
			MeshFactory.tri(st, at(middle + from, lift), at(middle + to), at(middle + from), STEEL.darkened(0.25), at(outer))
		var x := side * (PinTable.HALF + SIDE) * 0.5
		MeshFactory.box(st, Vector3(x, -0.6, -(TOP - APRON) * 0.5), Vector3(SIDE - PinTable.HALF, 2.4, TOP + APRON), wood)
		for i in 8:
			MeshFactory.box(st, Vector3(x, 0.66, -0.4 - i * 1.95), Vector3(0.26, 0.2, 0.26), entry.glow if i % 2 else CREAM)
	MeshFactory.box(st, Vector3(0, -0.6, -(PinTable.HEIGHT + TOP) * 0.5), Vector3(PinTable.HALF * 2.0, 2.4, TOP - PinTable.HEIGHT), wood)
	# a sign at the back
	MeshFactory.box(st, Vector3(0, 0.95, -TOP + 0.1), Vector3(5.4, 0.9, 0.24), entry.paint)
	for i in 6:
		MeshFactory.box(st, Vector3(-2.2 + i * 0.88, 1.0, -TOP + 0.26), Vector3(0.24, 0.24, 0.12), CREAM if i % 2 else entry.glow)
	# the apron, the readings lie over it
	MeshFactory.box(st, Vector3(0, -0.7, APRON * 0.5 + 0.35), Vector3(PinTable.HALF * 2.0, 1.4, APRON - 0.7), wood.darkened(0.35))
	return MeshFactory.store(key, st)


# guides, slings and walls that belong to this table alone
static func inner(table: PinTable) -> ArrayMesh:
	var entry := PinThemes.ALL[table.theme]
	var st := MeshFactory.begin()
	for side: float in [-1.0, 1.0]:
		var hinge := table.pivot(side)
		var wall := Vector2(-PinTable.HALF if side < 0.0 else PinTable.LANE, PinTable.GUIDE_Y)
		var low := Vector2(wall.x, 0.0)
		var foot := Vector2(hinge.x + side * 0.05, 0.0)
		var end := hinge + Vector2(side * 0.05, 0.12)
		# solid from the guide down to the edge
		_plate(st, [wall, end, foot, low], entry.paint.darkened(0.12), entry.rail.darkened(0.2))
		var x := PinTable.MIDDLE + side * 3.5
		_plate(st, [Vector2(x, 6.0), Vector2(PinTable.MIDDLE + side * 2.55, 4.0), Vector2(x, 4.75)], entry.paint, entry.rail)
	for part in table.parts:
		if part.kind == PinTable.Kind.POST:
			MeshFactory.cone(st, at(part.a), 0.16, 0.13, 0.5, 6, entry.glow)
			MeshFactory.cone(st, at(part.a, 0.5), 0.2, 0.08, 0.12, 6, CREAM)
		elif part.kind == PinTable.Kind.GATE:
			_rail(st, part.a, part.b, GOLD, 0.08, 0.3)
	for line: Array in entry.walls:
		for i in line.size() - 1:
			_rail(st, table.place(line[i]), table.place(line[i + 1]), entry.paint, 0.16, RAIL_HEIGHT)
	return st.commit()


static func _rail(st: SurfaceTool, a: Vector2, b: Vector2, color: Color, width: float, height: float) -> void:
	var span := b - a
	MeshFactory.box(st, at((a + b) * 0.5, height * 0.5), Vector3(span.length() + width * 0.5, height, width), color, Vector2.ONE, Basis(Vector3.UP, span.angle()))


# a flat block with this outline
static func _plate(st: SurfaceTool, outline: Array, top: Color, edge: Color) -> void:
	var middle := Vector2.ZERO
	for spot: Vector2 in outline:
		middle += spot / outline.size()
	var inside := at(middle, 0.2)
	for i in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		MeshFactory.tri(st, at(a, RAIL_HEIGHT), at(b, RAIL_HEIGHT), at(middle, RAIL_HEIGHT), top, inside)
		MeshFactory.tri(st, at(a, RAIL_HEIGHT), at(b, RAIL_HEIGHT), at(b), edge, inside)
		MeshFactory.tri(st, at(a, RAIL_HEIGHT), at(b), at(a), edge, inside)


static func bumper(theme: int, is_hot: bool) -> ArrayMesh:
	var key := "pin_bumper_%d_%d" % [theme, int(is_hot)]
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var entry := PinThemes.ALL[theme]
	var glow: Color = entry.glow.lightened(0.45) if is_hot else entry.glow
	var st := MeshFactory.begin()
	MeshFactory.cone(st, Vector3.ZERO, 0.5, 0.36, 0.24, 8, CREAM)
	MeshFactory.cone(st, Vector3(0, 0.24, 0), 0.34, 0.34, 0.2, 8, entry.paint)
	MeshFactory.cone(st, Vector3(0, 0.42, 0), 0.52, 0.6, 0.12, 8, glow)
	MeshFactory.cone(st, Vector3(0, 0.54, 0), 0.6, 0.3, 0.16, 8, glow)
	MeshFactory.cone(st, Vector3(0, 0.7, 0), 0.22, 0.14, 0.06, 6, CREAM)
	return MeshFactory.store(key, st)


# faces +z, stands on its origin
static func toy(kind: Toy, is_up: bool) -> ArrayMesh:
	var key := "pin_toy_%d_%d" % [kind, int(is_up)]
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	# toys that have been hit are grey
	var ink := func(color: Color) -> Color:
		return color if is_up else color.lerp(Color(0.32, 0.32, 0.35), 0.75)
	match kind:
		Toy.SEAL:
			var skin: Color = ink.call(Color("6f8796"))
			MeshFactory.cone(st, Vector3.ZERO, 0.4, 0.36, 0.14, 8, ink.call(Color("3f7fb0")))
			MeshFactory.cone(st, Vector3(0, 0.14, 0), 0.3, 0.17, 0.42, 6, skin)
			MeshFactory.box(st, Vector3(0, 0.66, 0.06), Vector3(0.3, 0.26, 0.34), skin.lightened(0.1), Vector2(0.8, 0.7))
			MeshFactory.box(st, Vector3(0, 0.64, 0.26), Vector3(0.08, 0.07, 0.08), IRON)
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(side * 0.32, 0.24, 0.08), Vector3(0.24, 0.05, 0.16), skin.darkened(0.12), Vector2.ONE, Basis(Vector3.BACK, side * 0.5))
			MeshFactory.cone(st, Vector3(0, 0.82, 0.06), 0.1, 0.17, 0.12, 6, ink.call(GOLD))
			MeshFactory.cone(st, Vector3(0, 0.94, 0.06), 0.17, 0.08, 0.12, 6, ink.call(Color("c44a3a")))
		Toy.CART:
			for x: float in [-0.2, 0.2]:
				MeshFactory.box(st, Vector3(x, 0.1, 0.22), Vector3(0.18, 0.18, 0.08), IRON)
			MeshFactory.box(st, Vector3(0, 0.34, 0), Vector3(0.52, 0.36, 0.42), ink.call(Color("7a828c")), Vector2(1.3, 1.25))
			MeshFactory.box(st, Vector3(0, 0.53, 0), Vector3(0.72, 0.06, 0.58), ink.call(Color("9a5a34")))
			for spot: Vector3 in [Vector3(-0.17, 0.6, 0.06), Vector3(0.16, 0.6, 0.1), Vector3(0.0, 0.66, -0.08)]:
				MeshFactory.cone(st, spot - Vector3.UP * 0.08, 0.17, 0.08, 0.24, 5, ink.call(GOLD))
		Toy.BARREL:
			var wood: Color = ink.call(Color("a06a3a"))
			MeshFactory.cone(st, Vector3.ZERO, 0.28, 0.37, 0.36, 8, wood)
			MeshFactory.cone(st, Vector3(0, 0.36, 0), 0.37, 0.28, 0.36, 8, wood.lightened(0.08))
			MeshFactory.cone(st, Vector3(0, 0.31, 0), 0.39, 0.39, 0.1, 8, ink.call(Color("4a4e56")))
			MeshFactory.cone(st, Vector3(0, 0.72, 0), 0.05, 0.05, 0.34, 4, IRON)
			MeshFactory.box(st, Vector3(0.17, 0.94, 0), Vector3(0.32, 0.22, 0.04), ink.call(Color("c44a3a")))
		Toy.ROCKET:
			var hull: Color = ink.call(CREAM)
			for i in 3:
				var turned := Basis(Vector3.UP, TAU * i / 3.0 + PI * 0.5)
				MeshFactory.box(st, turned * Vector3(0.27, 0.18, 0), Vector3(0.22, 0.34, 0.06), ink.call(Color("c44a3a")), Vector2(0.4, 1.0), turned)
			MeshFactory.cone(st, Vector3(0, 0.08, 0), 0.18, 0.25, 0.3, 7, hull)
			MeshFactory.cone(st, Vector3(0, 0.38, 0), 0.25, 0.18, 0.28, 7, hull)
			MeshFactory.cone(st, Vector3(0, 0.66, 0), 0.18, 0.0, 0.32, 7, ink.call(Color("c44a3a")))
			MeshFactory.box(st, Vector3(0, 0.44, 0.22), Vector3(0.16, 0.16, 0.08), ink.call(Color("4f9ab0")))
		Toy.GHOST:
			var sheet: Color = ink.call(Color("e6e8ee"))
			for i in 5:
				var a := TAU * i / 5.0
				MeshFactory.cone(st, Vector3(cos(a), 0, sin(a)) * 0.24 + Vector3.UP * 0.02, 0.04, 0.13, 0.18, 4, sheet.darkened(0.1))
			MeshFactory.cone(st, Vector3(0, 0.16, 0), 0.37, 0.28, 0.4, 7, sheet)
			MeshFactory.cone(st, Vector3(0, 0.56, 0), 0.28, 0.1, 0.26, 7, sheet)
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(side * 0.1, 0.55, 0.26), Vector3(0.1, 0.15, 0.08), HOLE)
			MeshFactory.box(st, Vector3(0, 0.36, 0.33), Vector3(0.12, 0.1, 0.06), HOLE)
	return MeshFactory.store(key, st)


# painted on the table, lights up when the ball has rolled over it
static func star(theme: int, is_lit: bool) -> ArrayMesh:
	var key := "pin_star_%d_%d" % [theme, int(is_lit)]
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var entry := PinThemes.ALL[theme]
	var ink: Color = entry.felt.darkened(0.5)
	var st := MeshFactory.begin()
	for layer in 2:
		var size := 1.0 if layer == 0 else 0.68
		var tone: Color = CREAM if layer == 0 else (GOLD.lightened(0.15) if is_lit else ink)
		for i in 10:
			var a := Vector2.from_angle(PI * 0.5 + TAU * i / 10.0) * (0.5 if i % 2 == 0 else 0.24) * size
			var b := Vector2.from_angle(PI * 0.5 + TAU * (i + 1) / 10.0) * (0.24 if i % 2 == 0 else 0.5) * size
			var lift := 0.02 + layer * 0.03
			MeshFactory.tri(st, at(Vector2.ZERO, lift), at(a, lift), at(b, lift), tone, Vector3.DOWN)
	return MeshFactory.store(key, st)


static func hatch(is_open: bool) -> ArrayMesh:
	var key := "pin_hatch_%d" % int(is_open)
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.cone(st, Vector3.ZERO, 0.66, 0.6, 0.05, 10, GOLD if is_open else IRON.lightened(0.15))
	MeshFactory.cone(st, Vector3(0, 0.05, 0), 0.5, 0.5, 0.015, 10, HOLE if is_open else STEEL.darkened(0.4))
	if not is_open:
		for side: float in [-1.0, 1.0]:
			MeshFactory.box(st, Vector3(0, 0.08, 0), Vector3(0.8, 0.05, 0.12), IRON, Vector2.ONE, Basis(Vector3.UP, side * PI * 0.25))
	return MeshFactory.store(key, st)


# points down at its origin
static func arrow() -> ArrayMesh:
	var mesh := MeshFactory.cached("pin_arrow")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.cone(st, Vector3.ZERO, 0.0, 0.34, 0.42, 4, Color("7fd069"))
	MeshFactory.box(st, Vector3(0, 0.62, 0), Vector3(0.22, 0.42, 0.22), Color("7fd069"))
	return MeshFactory.store("pin_arrow", st)


# hinge at the origin, points along +x
static func flipper(theme: int) -> ArrayMesh:
	var key := "pin_flipper_%d" % theme
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var length := PinRun.LENGTH
	var glow: Color = PinThemes.ALL[theme].glow
	var outline: Array[Vector2] = [Vector2(-0.16, 0.2), Vector2(-0.24, 0.0), Vector2(-0.16, -0.2), Vector2(length, -0.13), Vector2(length + 0.15, 0.0), Vector2(length, 0.13)]
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var middle := Vector2(length * 0.4, 0)
		MeshFactory.tri(st, at(a, 0.42), at(b, 0.42), at(middle, 0.42), CREAM, at(middle, 0.2))
		MeshFactory.tri(st, at(a, 0.42), at(b, 0.42), at(b, 0.1), glow, at(middle, 0.2))
		MeshFactory.tri(st, at(a, 0.42), at(b, 0.1), at(a, 0.1), glow, at(middle, 0.2))
	MeshFactory.cone(st, Vector3(0, 0.42, 0), 0.13, 0.1, 0.08, 6, glow)
	return MeshFactory.store(key, st)


# rubber of a sling, one unit long along +x
static func rubber(is_hot: bool) -> ArrayMesh:
	var key := "pin_rubber_%d" % int(is_hot)
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0.3, 0), Vector3(1.0, 0.18, 0.12), Color("ffffff") if is_hot else Color("c9543e"))
	return MeshFactory.store(key, st)


static func ball() -> ArrayMesh:
	var mesh := MeshFactory.cached("pin_ball")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var r := PinRun.BALL + 0.02
	var heights := [-1.0, -0.62, 0.0, 0.62, 1.0]
	for i in 4:
		var low: float = heights[i]
		var high: float = heights[i + 1]
		MeshFactory.cone(st, Vector3(0, low * r, 0), sqrt(1.0 - low * low) * r, sqrt(1.0 - high * high) * r, (high - low) * r, 8,
				Color("d6dde2") if i in [0, 3] else Color("f1f4f5"))
	# a stripe shows how it rolls
	MeshFactory.cone(st, Vector3(0, -0.05, 0), r * 1.03, r * 1.03, 0.1, 8, Color("c44a3a"))
	return MeshFactory.store("pin_ball", st)


# knob and spring, moves down the lane when it is pulled
static func plunger() -> ArrayMesh:
	var mesh := MeshFactory.cached("pin_plunger")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0.26, 0), Vector3(0.62, 0.34, 0.16), Color("c44a3a"))
	MeshFactory.box(st, Vector3(0, 0.26, 0.9), Vector3(0.14, 0.14, 1.7), STEEL)
	return MeshFactory.store("pin_plunger", st)


# lies across the drain as long as a lost ball comes back
static func net() -> ArrayMesh:
	var mesh := MeshFactory.cached("pin_net")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for i in 5:
		MeshFactory.box(st, Vector3((i - 2) * 0.24, 0.1, 0), Vector3(0.16, 0.12, 0.3), Color("7fd069") if i % 2 == 0 else CREAM)
	return MeshFactory.store("pin_net", st)
