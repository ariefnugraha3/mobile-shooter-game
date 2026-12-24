class_name CrateFactory
extends RefCounted

# crates, the ship and her crane. a crate's origin is the middle of its lower edge

# how often a width is listed is how often it comes
const WIDTHS: Array[float] = [1.0, 1.0, 1.5, 1.5, 2.0, 2.0, 3.0]
const GAP := 0.05
const DEPTH := 1.2
const FRONT := DEPTH * 0.5
const PIXEL := 0.085

const STEEL := Color("4a5058")
const YELLOW := Color("b98a2c")
const HULL := Color("33475c")
const BOOT := Color("7c3a32")
const CREAM := Color("cfc6a6")
const DARK := Color("27313a")


# painted in the colour of its port, with the symbol on the front. steel ones weigh double
static func crate(stamp: int, width: float, is_heavy: bool) -> ArrayMesh:
	var key := "crate_%d_%.1f_%s" % [stamp, width, is_heavy]
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var paint: Color = CargoPlaces.ALL[stamp].stamp
	var body := STEEL if is_heavy else paint
	var frame := paint if is_heavy else paint.darkened(0.36)
	var half := width * 0.5 - GAP * 0.5
	var high := CargoDeck.HEIGHT - GAP
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, high * 0.5, 0), Vector3(half * 2.0, high, DEPTH), body)
	for y: float in [0.06, high - 0.06]:
		_face(st, Vector2(0, y), Vector2(half * 2.0, 0.12), frame)
	for side: float in [-1.0, 1.0]:
		_face(st, Vector2(side * (half - 0.06), high * 0.5), Vector2(0.12, high), frame, 0.015)
		if is_heavy:
			for y: float in [0.2, high - 0.2]:
				_face(st, Vector2(side * (half - 0.2), y), Vector2(0.1, 0.1), CREAM, 0.02)
		elif width > 1.2:
			_face(st, Vector2(side * (half * 0.5 + 0.22), high * 0.5), Vector2(0.07, high), frame, 0.015)
	_face(st, Vector2(0, high * 0.5), Vector2.ONE * 0.74, Color("efe6ce"), 0.03)
	_symbol(st, stamp, Vector2(0, high * 0.5), paint.darkened(0.5), 0.045)
	return MeshFactory.store(key, st)


# shows on the picture where two crates belong together
static func clip() -> ArrayMesh:
	var mesh := MeshFactory.cached("cargo_clip")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3.ZERO, Vector3(0.44, 0.2, 0.1), Color("fff6d8"))
	MeshFactory.box(st, Vector3(0, 0, 0.05), Vector3(0.3, 0.08, 0.06), DARK)
	return MeshFactory.store("cargo_clip", st)


static func hook() -> ArrayMesh:
	var mesh := MeshFactory.cached("cargo_hook")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0.3, 0), Vector3(0.44, 0.32, 0.34), Color("efb53a"), Vector2(0.7, 0.8))
	MeshFactory.box(st, Vector3(0, 0.07, 0), Vector3(0.7, 0.12, 0.3), STEEL)
	return MeshFactory.store("cargo_hook", st)


# for trimming the ship at sea
static func weight() -> ArrayMesh:
	var mesh := MeshFactory.cached("cargo_weight")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0.5, 0), Vector3(1.5, 1.0, 1.0), Color("3c4043"), Vector2(0.72, 0.8))
	for i in 3:
		_face(st, Vector2((i - 1) * 0.42, 0.18), Vector2(0.21, 0.26), Color("cf9a30"), 0.02)
	return MeshFactory.store("cargo_weight", st)


static func trolley() -> ArrayMesh:
	var mesh := MeshFactory.cached("cargo_trolley")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3.ZERO, Vector3(1.5, 0.5, 0.9), YELLOW)
	MeshFactory.box(st, Vector3(-0.4, 0.05, 0.47), Vector3(0.44, 0.26, 0.04), DARK)
	for x: float in [0.12, 0.42]:
		MeshFactory.box(st, Vector3(x, 0, 0.47), Vector3(0.12, 0.4, 0.04), Color("2c2c30"))
	return MeshFactory.store("cargo_trolley", st)


# seen from the side, bow to the right, with the gantry on her deck
static func freighter() -> ArrayMesh:
	var mesh := MeshFactory.cached("cargo_freighter")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	# hull, wide at the deck and narrow at the keel
	for part: Array in [[-0.62, -0.12, HULL, 6.1, 6.7], [-1.5, -0.6, HULL.darkened(0.14), 5.95, 6.35], [-3.2, -1.48, BOOT, 5.6, 5.95]]:
		_plank(st, part[0], part[1], part[2], part[3], part[4])
	MeshFactory.box(st, Vector3(0.1, -0.13, 0), Vector3(12.9, 0.14, 3.3), CREAM)
	for i in 12:
		MeshFactory.box(st, Vector3((i - 5.5) * 0.8, -0.05, 0), Vector3(0.8, 0.1, 2.6), Color("6a5a48") if i % 2 else Color("74634f"))
	for i in 5:
		MeshFactory.box(st, Vector3((i - 2) * 1.9 + 0.4, -0.72, 1.62), Vector3(0.34, 0.3, 0.06), DARK)
	# bulwark behind the cargo, wheelhouse and funnel at the stern
	MeshFactory.box(st, Vector3(0.4, 0.3, -1.4), Vector3(11.4, 0.6, 0.12), HULL.lightened(0.08))
	MeshFactory.box(st, Vector3(-5.95, 0.75, -0.5), Vector3(1.1, 1.5, 1.7), CREAM)
	MeshFactory.box(st, Vector3(-5.95, 1.72, -0.5), Vector3(0.95, 0.5, 1.4), Color("efe6ce"))
	MeshFactory.box(st, Vector3(-5.9, 1.74, 0.21), Vector3(0.7, 0.24, 0.04), DARK)
	MeshFactory.box(st, Vector3(-5.95, 2.02, -0.5), Vector3(1.2, 0.12, 1.7), Color("245078"))
	MeshFactory.cone(st, Vector3(-6.2, 2.05, -0.8), 0.24, 0.22, 0.8, 6, Color("d8562f"))
	MeshFactory.box(st, Vector3(6.0, 0.85, 0), Vector3(0.1, 1.7, 0.1), CREAM)
	# gantry behind the crates, so that they never touch it
	for side: float in [-1.0, 1.0]:
		var x := side * 5.2
		for i in 5:
			MeshFactory.box(st, Vector3(x, i * 2.2 + 1.1, -1.0), Vector3(0.36, 2.22, 0.4), YELLOW.darkened(0.1 * (i % 2)))
		MeshFactory.limb(st, Vector3(x, 9.0, -1.0), Vector3(x - side * 1.3, CargoShip.BEAM_Y, -1.0), 0.2, YELLOW.darkened(0.15))
		# as high as she may be loaded
		MeshFactory.box(st, Vector3(x - side * 0.35, TinCargo.MAX_TOP, -0.74), Vector3(0.9, 0.16, 0.2), Color("bd3a34"))
	MeshFactory.box(st, Vector3(0, CargoShip.BEAM_Y, -1.0), Vector3(11.4, 0.42, 0.5), YELLOW)
	for i in 9:
		MeshFactory.box(st, Vector3((i - 4) * 1.2, CargoShip.BEAM_Y, -0.73), Vector3(0.12, 0.42, 0.06), Color("7d5c1e"))
	return MeshFactory.store("cargo_freighter", st)


# the toy on the shelf
static func ship() -> ArrayMesh:
	var mesh := MeshFactory.cached("cargo_ship")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var hull := Color("a8443a")
	MeshFactory.box(st, Vector3(0, 0.22, 0), Vector3(0.62, 0.44, 1.7), hull, Vector2(1.25, 1.1))
	MeshFactory.box(st, Vector3(0, 0.27, -1.02), Vector3(0.4, 0.42, 0.5), hull, Vector2(1.5, 1.35))
	MeshFactory.box(st, Vector3(0, 0.47, -0.08), Vector3(0.8, 0.07, 2.1), Color("efe6ce"))
	MeshFactory.box(st, Vector3(0, 0.74, 0.66), Vector3(0.6, 0.5, 0.42), Color("efe6ce"))
	MeshFactory.box(st, Vector3(0, 0.84, 0.44), Vector3(0.5, 0.14, 0.03), DARK)
	MeshFactory.box(st, Vector3(0, 1.02, 0.66), Vector3(0.7, 0.06, 0.52), Color("245078"))
	MeshFactory.cone(st, Vector3(0, 1.05, 0.74), 0.13, 0.12, 0.34, 6, Color("efb53a"))
	for i in 5:
		var spot := Vector3(-0.17 if i % 2 else 0.17, 0.66, -0.62 + (i / 2) * 0.36)
		if i == 4:
			spot = Vector3(0, 0.98, -0.44)
		MeshFactory.box(st, spot, Vector3.ONE * 0.31, CargoPlaces.ALL[[4, 0, 1, 5, 2][i]].stamp)
	return MeshFactory.store("cargo_ship", st)


# a strip of the hull's side with a raked bow
static func _plank(st: SurfaceTool, low: float, high: float, color: Color, low_half: float, high_half: float) -> void:
	var inside := Vector3(0, (low + high) * 0.5, 0)
	var z := 1.62
	var steps := 6
	for i in steps:
		var a := i / float(steps) * 2.0 - 1.0
		var b := (i + 1) / float(steps) * 2.0 - 1.0
		var points := [Vector3(a * low_half, low, z), Vector3(b * low_half, low, z), Vector3(b * high_half, high, z), Vector3(a * high_half, high, z)]
		MeshFactory.tri(st, points[0], points[1], points[2], color, inside)
		MeshFactory.tri(st, points[0], points[2], points[3], color, inside)
	for side: float in [-1.0, 1.0]:
		var front := [Vector3(side * low_half, low, z), Vector3(side * high_half, high, z), Vector3(side * high_half, high, -z), Vector3(side * low_half, low, -z)]
		MeshFactory.tri(st, front[0], front[1], front[2], color, inside)
		MeshFactory.tri(st, front[0], front[2], front[3], color, inside)


# rows of the symbol that look the same are drawn as one
static func _symbol(st: SurfaceTool, stamp: int, middle: Vector2, color: Color, lift: float) -> void:
	var rows: Array = CargoPlaces.SYMBOLS[stamp]
	var y := 0
	while y < rows.size():
		var high := 1
		while y + high < rows.size() and rows[y + high] == rows[y]:
			high += 1
		var x := 0
		while x < 7:
			var wide := 0
			while x + wide < 7 and rows[y][x + wide] == "#":
				wide += 1
			if wide > 0:
				_face(st, middle + Vector2(x + wide * 0.5 - 3.5, 3.5 - y - high * 0.5) * PIXEL, Vector2(wide, high) * PIXEL, color, lift)
			x += maxi(wide, 1)
		y += high


# flat paint on the front
static func _face(st: SurfaceTool, at: Vector2, size: Vector2, color: Color, lift := 0.01) -> void:
	var middle := Vector3(at.x, at.y, FRONT + lift)
	var right := Vector3(size.x * 0.5, 0, 0)
	var up := Vector3(0, size.y * 0.5, 0)
	var inside := middle + Vector3.FORWARD
	MeshFactory.tri(st, middle - right - up, middle + right - up, middle + right + up, color, inside)
	MeshFactory.tri(st, middle - right - up, middle + right + up, middle - right + up, color, inside)
