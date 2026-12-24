class_name FireFactory
extends RefCounted

# houses that are put together from a ground floor, as many floors as needed and a roof, and
# everything that goes on in their windows. fronts face +z

enum Style { COTTAGE, SHOPHOUSE, MILL, STORE, TOWER }

const GAP := 1.5
# from the street to the middle of the first windows
const FIRST := 2.05
const GROUND := 1.28
const DEEP := 3.0
const IRON := Color("2b2e33")
const STEEL := Color("9aa1a8")
const CREAM := Color("e2d8be")
const BRASS := Color("c99a35")
const RED := Color("c23b2c")
const WATER := Color("a8dcf0")
const LOOKS := {
	Style.COTTAGE: {"wall": Color("a5916c"), "trim": Color("6b4a35"), "glass": Color("51626b"), "roof": Color("7c4a3b")},
	Style.SHOPHOUSE: {"wall": Color("6f948a"), "trim": Color("cdbf9d"), "glass": Color("4b5a60"), "roof": Color("86503f")},
	Style.MILL: {"wall": Color("8a5747"), "trim": Color("5f5a55"), "glass": Color("5c6a6c"), "roof": Color("55585c")},
	Style.STORE: {"wall": Color("66808e"), "trim": Color("3f4d57"), "glass": Color("3f4a50"), "roof": Color("4f5a60")},
	Style.TOWER: {"wall": Color("565a70"), "trim": Color("3a3d4e"), "glass": Color("8d8562"), "roof": Color("3a3d4e")},
}


static func width(columns: int) -> float:
	return columns * GAP + 0.6


static func height(floors: int) -> float:
	return GROUND + floors * GAP


# where a window is, with the house standing at the origin
static func window_at(column: float, floor_number: float, columns: int) -> Vector3:
	return Vector3((column - (columns - 1) * 0.5) * GAP, FIRST + floor_number * GAP, 0.0)


static func ground_floor(style: Style, columns: int) -> ArrayMesh:
	var key := "fire_ground_%d_%d" % [style, columns]
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var look: Dictionary = LOOKS[style]
	var wide := width(columns)
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, GROUND * 0.5, -DEEP * 0.5), Vector3(wide, GROUND, DEEP), look.wall.darkened(0.16))
	MeshFactory.box(st, Vector3(0, 0.1, 0.05), Vector3(wide + 0.2, 0.2, 0.2), look.trim)
	MeshFactory.box(st, Vector3(0, GROUND - 0.05, 0.05), Vector3(wide + 0.1, 0.12, 0.16), look.trim)
	_pane(st, Vector3(0, 0.62, 0.02), Vector2(0.86, 1.04), look.trim.darkened(0.3))
	MeshFactory.box(st, Vector3(0.28, 0.6, 0.05), Vector3(0.08, 0.08, 0.06), BRASS)
	for side: float in [-1.0, 1.0]:
		for i in (columns - 1) / 2 if columns % 2 else columns / 2 - 1:
			_pane(st, Vector3(side * (i * GAP + 1.4), 0.66, 0.02), Vector2(1.0, 0.7), look.glass.darkened(0.15))
	if style == Style.SHOPHOUSE:
		for i in 6:
			var x := (i - 2.5) * wide / 6.0
			MeshFactory.box(st, Vector3(x, GROUND - 0.14, 0.36), Vector3(wide / 6.0, 0.08, 0.7), RED.darkened(0.2) if i % 2 else CREAM, Vector2.ONE, Basis(Vector3.RIGHT, 0.35))
	return MeshFactory.store(key, st)


# one row of windows, origin at its lower edge
static func storey(style: Style, columns: int) -> ArrayMesh:
	var key := "fire_floor_%d_%d" % [style, columns]
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var look: Dictionary = LOOKS[style]
	var wide := width(columns)
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, GAP * 0.5, -DEEP * 0.5), Vector3(wide, GAP, DEEP), look.wall)
	var middle := FIRST - GROUND
	for i in columns:
		var at := Vector3((i - (columns - 1) * 0.5) * GAP, middle, 0)
		_pane(st, at + Vector3(0, 0, 0.02), Vector2(1.0, 1.1), look.trim)
		for side: float in [-1.0, 1.0]:
			_pane(st, at + Vector3(side * 0.21, 0, 0.04), Vector2(0.36, 0.9), look.glass)
		MeshFactory.box(st, at + Vector3(0, -0.6, 0.1), Vector3(1.12, 0.1, 0.24), look.trim.lightened(0.12))
	match style:
		Style.COTTAGE:
			for side: float in [-1.0, 1.0]:
				_pane(st, Vector3(side * (wide * 0.5 - 0.1), GAP * 0.5, 0.03), Vector2(0.2, GAP), look.trim)
			_pane(st, Vector3(0, 0.06, 0.03), Vector2(wide, 0.12), look.trim)
		Style.SHOPHOUSE:
			for i in columns + 1:
				_pane(st, Vector3((i - columns * 0.5) * GAP, GAP * 0.5, 0.03), Vector2(0.14, GAP), look.trim)
		Style.MILL:
			_pane(st, Vector3(0, 0.05, 0.03), Vector2(wide, 0.1), look.wall.darkened(0.3))
			for i in columns + 1:
				MeshFactory.box(st, Vector3((i - columns * 0.5) * GAP, GAP * 0.5, 0.05), Vector3(0.18, GAP, 0.12), look.wall.darkened(0.14))
		Style.STORE:
			for i in columns * 2 + 1:
				_pane(st, Vector3((i - columns) * GAP * 0.5, GAP * 0.94, 0.03), Vector2(0.08, 0.16), look.trim)
		Style.TOWER:
			_pane(st, Vector3(0, 0.04, 0.03), Vector2(wide, 0.08), look.trim.lightened(0.15))
	return MeshFactory.store(key, st)


# origin at its lower edge
static func roof(style: Style, columns: int) -> ArrayMesh:
	var key := "fire_roof_%d_%d" % [style, columns]
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var look: Dictionary = LOOKS[style]
	var wide := width(columns)
	var half := wide * 0.5
	var st := MeshFactory.begin()
	match style:
		Style.COTTAGE:
			var out := half + 0.35
			for z: float in [0.3, -DEEP]:
				MeshFactory.tri(st, Vector3(-half, -0.12, z - 0.28 * signf(z)), Vector3(half, -0.12, z - 0.28 * signf(z)), Vector3(0, 1.5, z - 0.28 * signf(z)), look.wall.lightened(0.05), Vector3(0, 0.5, -1.5))
			for side: float in [-1.0, 1.0]:
				var inside := Vector3(0, -1.0, -DEEP * 0.5)
				MeshFactory.tri(st, Vector3(side * out, -0.1, 0.34), Vector3(side * out, -0.1, -DEEP), Vector3(0, 1.72, -DEEP), look.roof, inside)
				MeshFactory.tri(st, Vector3(side * out, -0.1, 0.34), Vector3(0, 1.72, -DEEP), Vector3(0, 1.72, 0.34), look.roof, inside)
				MeshFactory.limb(st, Vector3(side * out, -0.12, 0.34), Vector3(0, 1.7, 0.34), 0.16, look.trim)
			MeshFactory.box(st, Vector3(half * 0.55, 1.2, -1.2), Vector3(0.5, 1.3, 0.5), Color("7d6a5c"))
			_pane(st, Vector3(0, 0.62, 0.05), Vector2(0.5, 0.5), look.trim)
		Style.SHOPHOUSE:
			MeshFactory.box(st, Vector3(0, 0.25, -DEEP * 0.5), Vector3(wide + 0.2, 0.5, DEEP + 0.2), look.trim)
			MeshFactory.box(st, Vector3(0, 0.8, 0.0), Vector3(wide * 0.62, 0.8, 0.2), look.wall.lightened(0.08), Vector2(0.7, 1.0))
			MeshFactory.box(st, Vector3(0, 0.66, 0.12), Vector3(wide * 0.36, 0.3, 0.06), look.roof)
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(side * half * 0.92, 0.75, 0), Vector3(0.24, 0.5, 0.24), look.trim, Vector2(0.4, 0.4))
		Style.MILL:
			MeshFactory.box(st, Vector3(0, 0.1, -DEEP * 0.5), Vector3(wide + 0.16, 0.2, DEEP + 0.16), look.trim)
			for i in columns:
				var x := (i - columns * 0.5) * GAP
				var inside := Vector3(x + GAP * 0.5, 0.3, -1.0)
				MeshFactory.tri(st, Vector3(x, 0.2, 0), Vector3(x + GAP, 0.2, 0), Vector3(x, 1.0, 0), look.wall.darkened(0.08), inside)
				for face: Array in [[Vector3(x, 1.0, 0), Vector3(x + GAP, 0.2, 0), Vector3(x + GAP, 0.2, -DEEP)], [Vector3(x, 1.0, 0), Vector3(x + GAP, 0.2, -DEEP), Vector3(x, 1.0, -DEEP)]]:
					MeshFactory.tri(st, face[0], face[1], face[2], look.roof, inside)
			MeshFactory.cone(st, Vector3(half * 0.6, 0.2, -1.9), 0.46, 0.34, 2.1, 8, look.wall.darkened(0.1))
			MeshFactory.cone(st, Vector3(half * 0.6, 2.0, -1.9), 0.42, 0.42, 0.18, 8, look.trim)
		Style.STORE:
			for i in 5:
				var a := PI * i / 5.0
				var b := PI * (i + 1) / 5.0
				var from := Vector2(cos(a) * half * 1.04, sin(a) * 1.3)
				var to := Vector2(cos(b) * half * 1.04, sin(b) * 1.3)
				var inside := Vector3(0, 0, -1.0)
				MeshFactory.tri(st, Vector3(from.x, from.y, 0.1), Vector3(to.x, to.y, 0.1), Vector3(to.x, to.y, -DEEP), look.roof.darkened(0.08 * (i % 2)), inside)
				MeshFactory.tri(st, Vector3(from.x, from.y, 0.1), Vector3(to.x, to.y, -DEEP), Vector3(from.x, from.y, -DEEP), look.roof.darkened(0.08 * (i % 2)), inside)
				MeshFactory.tri(st, Vector3(0, 0, 0.0), Vector3(from.x, from.y, 0.0), Vector3(to.x, to.y, 0.0), look.wall.lightened(0.05), Vector3(0, 0.3, -1.0))
			MeshFactory.box(st, Vector3(0, 0.62, 0.4), Vector3(0.14, 0.14, 1.0), BRASS)
			MeshFactory.box(st, Vector3(0, 0.36, 0.8), Vector3(0.05, 0.5, 0.05), IRON)
		_:
			MeshFactory.box(st, Vector3(0, 0.2, -DEEP * 0.5), Vector3(wide + 0.1, 0.4, DEEP + 0.1), look.trim)
			MeshFactory.box(st, Vector3(-half * 0.5, 0.8, -1.4), Vector3(1.3, 0.8, 1.2), look.wall.darkened(0.12))
			MeshFactory.box(st, Vector3(half * 0.5, 1.2, -1.2), Vector3(0.09, 1.8, 0.09), STEEL)
			MeshFactory.box(st, Vector3(half * 0.5, 1.5, -1.2), Vector3(0.7, 0.07, 0.07), STEEL)
			MeshFactory.box(st, Vector3(half * 0.5, 2.14, -1.2), Vector3(0.16, 0.16, 0.16), RED)
	return MeshFactory.store(key, st)


# three tongues, one behind the other. its foot is at the origin, one unit wide
static func flame() -> ArrayMesh:
	var mesh := MeshFactory.cached("fire_flame")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for part: Array in [
			[Vector3(0, 0, 0), 0.44, 1.25, Color("f0541e")], [Vector3(-0.28, 0, 0.04), 0.26, 0.8, Color("f0541e")],
			[Vector3(0.3, 0, 0.04), 0.24, 0.92, Color("e8431a")], [Vector3(0.03, 0, 0.24), 0.3, 0.82, Color("ff9a2a")],
			[Vector3(0.0, 0, 0.36), 0.18, 0.5, Color("ffe07a")]]:
		MeshFactory.cone(st, part[0], part[1] * 0.7, part[1], part[2] * 0.28, 5, part[3])
		MeshFactory.cone(st, part[0] + Vector3(0, part[2] * 0.28, 0), part[1], 0.0, part[2] * 0.72, 5, part[3])
	return MeshFactory.store("fire_flame", st)


# soot around a window, grows as it burns
static func soot() -> ArrayMesh:
	var mesh := MeshFactory.cached("fire_soot")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for i in 9:
		var a := TAU * i / 9.0
		var b := TAU * (i + 1) / 9.0
		var far := func(k: int) -> float: return [0.72, 0.6, 0.94, 0.7, 0.86, 0.62, 0.74, 0.58, 0.68][k % 9]
		var from := Vector3(cos(a) * far.call(i) * 0.9, sin(a) * far.call(i) + 0.1, 0)
		var to := Vector3(cos(b) * far.call(i + 1) * 0.9, sin(b) * far.call(i + 1) + 0.1, 0)
		MeshFactory.tri(st, Vector3.ZERO, from, to, Color("1f1b1a"), Vector3(0, 0, -1))
	return MeshFactory.store("fire_soot", st)


# what is left of a window that burnt out
static func boards() -> ArrayMesh:
	var mesh := MeshFactory.cached("fire_boards")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for turn: float in [-0.7, 0.62]:
		MeshFactory.box(st, Vector3(0, 0, 0.04), Vector3(1.15, 0.16, 0.06), Color("5a4636") if turn < 0.0 else Color("6b5542"), Vector2.ONE, Basis(Vector3.BACK, turn))
	return MeshFactory.store("fire_boards", st)


static func drips() -> ArrayMesh:
	var mesh := MeshFactory.cached("fire_drips")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for i in 4:
		MeshFactory.box(st, Vector3((i - 1.5) * 0.28, -0.72 - (i * 7 % 3) * 0.05, 0.16), Vector3(0.08, 0.2 + (i % 2) * 0.12, 0.06), WATER)
	return MeshFactory.store("fire_drips", st)


# leans out of a window, arms up
static func person(look: int) -> ArrayMesh:
	var key := "fire_person_%d" % look
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var paint: Color = [Color("4d7f9c"), Color("a86a3a"), Color("6f8a4a")][look]
	MeshFactory.cone(st, Vector3(0, -0.5, 0.1), 0.24, 0.2, 0.5, 6, paint)
	MeshFactory.box(st, Vector3(0, 0.18, 0.12), Vector3(0.36, 0.34, 0.32), CREAM)
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.08, 0.2, 0.29), Vector3(0.07, 0.09, 0.03), IRON)
		MeshFactory.limb(st, Vector3(side * 0.2, -0.1, 0.12), Vector3(side * 0.42, 0.42, 0.2), 0.1, paint.darkened(0.15))
	match look:
		0:
			MeshFactory.cone(st, Vector3(0, 0.35, 0.12), 0.24, 0.0, 0.26, 6, paint.darkened(0.2))
		1:
			MeshFactory.box(st, Vector3(0, 0.4, 0.12), Vector3(0.42, 0.1, 0.38), Color("5a3a24"))
		_:
			MeshFactory.box(st, Vector3(0, 0.5, 0.12), Vector3(0.05, 0.3, 0.05), IRON)
	return MeshFactory.store(key, st)


# paint tins on the sill, with a warning sign
static func paint_tins() -> ArrayMesh:
	var mesh := MeshFactory.cached("fire_paint")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for i in 3:
		var tone: Color = [Color("4f9fc0"), Color("d8b04a"), Color("9a5fa8")][i]
		MeshFactory.cone(st, Vector3((i - 1) * 0.32, -0.55, 0.16), 0.14, 0.14, 0.3, 6, tone)
		MeshFactory.cone(st, Vector3((i - 1) * 0.32, -0.25, 0.16), 0.15, 0.15, 0.04, 6, STEEL)
	MeshFactory.tri(st, Vector3(-0.32, -0.08, 0.12), Vector3(0.32, -0.08, 0.12), Vector3(0, 0.46, 0.12), Color("e8c23a"), Vector3(0, 0, -1))
	_pane(st, Vector3(0, 0.16, 0.14), Vector2(0.08, 0.2), IRON)
	_pane(st, Vector3(0, 0.0, 0.14), Vector2(0.08, 0.07), IRON)
	return MeshFactory.store("fire_paint", st)


# the old hand pump on wheels, without what moves
static func engine() -> ArrayMesh:
	var mesh := MeshFactory.cached("fire_engine")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0.62, 0), Vector3(2.5, 0.3, 1.3), RED)
	MeshFactory.box(st, Vector3(0, 0.44, 0), Vector3(2.7, 0.1, 1.1), IRON)
	MeshFactory.box(st, Vector3(0, 0.62, 0.66), Vector3(2.5, 0.08, 0.04), BRASS)
	MeshFactory.cone(st, Vector3(0, 0.76, 0), 0.5, 0.5, 0.62, 10, BRASS.darkened(0.1))
	MeshFactory.cone(st, Vector3(0, 1.36, 0), 0.56, 0.5, 0.08, 10, BRASS.lightened(0.1))
	MeshFactory.box(st, Vector3(0, 1.6, 0), Vector3(0.16, 0.5, 0.16), IRON)
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 1.05, 0.86, 0), Vector3(0.5, 0.18, 1.2), RED.darkened(0.25))
	return MeshFactory.store("fire_engine", st)


static func wheel() -> ArrayMesh:
	var mesh := MeshFactory.cached("fire_wheel")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for i in 8:
		# turned a little, a limb must not stand upright
		var a := Vector3(cos(TAU * (i + 0.3) / 8.0), sin(TAU * (i + 0.3) / 8.0), 0) * 0.42
		var b := Vector3(cos(TAU * (i + 1.3) / 8.0), sin(TAU * (i + 1.3) / 8.0), 0) * 0.42
		MeshFactory.limb(st, a, b, 0.12, IRON)
		if i % 2 == 0:
			MeshFactory.limb(st, Vector3.ZERO, a, 0.08, CREAM)
	MeshFactory.box(st, Vector3(0, 0, 0.04), Vector3(0.18, 0.18, 0.16), BRASS)
	return MeshFactory.store("fire_wheel", st)


# the rocker both firemen work, turns about its middle
static func rocker() -> ArrayMesh:
	var mesh := MeshFactory.cached("fire_rocker")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3.ZERO, Vector3(3.3, 0.12, 0.14), STEEL)
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 1.65, 0, 0), Vector3(0.12, 0.12, 0.9), Color("7a5636"))
	return MeshFactory.store("fire_rocker", st)


# a tin fireman without arms, 1.7 high
static func fireman() -> ArrayMesh:
	var mesh := MeshFactory.cached("fire_fireman")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.14, 0.2, 0), Vector3(0.2, 0.4, 0.26), IRON)
	MeshFactory.cone(st, Vector3(0, 0.36, 0), 0.34, 0.26, 0.66, 8, Color("3b4a63"))
	MeshFactory.cone(st, Vector3(0, 0.6, 0), 0.33, 0.32, 0.1, 8, BRASS)
	MeshFactory.box(st, Vector3(0, 1.22, 0), Vector3(0.38, 0.36, 0.34), CREAM)
	MeshFactory.cone(st, Vector3(0, 1.38, 0.0), 0.36, 0.34, 0.06, 8, RED.darkened(0.15))
	MeshFactory.cone(st, Vector3(0, 1.42, 0), 0.24, 0.1, 0.24, 8, RED)
	return MeshFactory.store("fire_fireman", st)


# points along -z
static func nozzle() -> ArrayMesh:
	var mesh := MeshFactory.cached("fire_nozzle")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.limb(st, Vector3(0, 0, 0.2), Vector3(0, 0, -0.6), 0.2, BRASS)
	MeshFactory.limb(st, Vector3(0, 0, -0.56), Vector3(0, 0, -0.8), 0.28, RED)
	return MeshFactory.store("fire_nozzle", st)


static func _pane(st: SurfaceTool, center: Vector3, size: Vector2, color: Color) -> void:
	var x := Vector3(size.x * 0.5, 0, 0)
	var y := Vector3(0, size.y * 0.5, 0)
	MeshFactory.tri(st, center - x - y, center + x - y, center + x + y, color, center + Vector3.FORWARD)
	MeshFactory.tri(st, center - x - y, center + x + y, center - x + y, color, center + Vector3.FORWARD)
