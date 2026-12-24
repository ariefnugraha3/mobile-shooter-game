class_name DinerFactory
extends RefCounted

# food, guests and the counter. guests face +z, towards the cook, with their origin on the ground

const LAYER := 0.36
const PLATE_Y := 0.1
const HEAD_Y := 2.55
const IRON := Color("2b2e33")
const CREAM := Color("efe6ce")
const BRASS := Color("d9a93a")
const PAINTS := [Color("3d8f96"), Color("b5533c"), Color("c08a2c"), Color("7d5aa8"), Color("58749c")]
const GOLD := Color("f0c040")


# origin at its lower side
static func part(kind: Parts.Kind) -> ArrayMesh:
	var key := "diner_part_%d" % kind
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var paint: Color = Parts.COLORS[kind]
	match kind:
		Parts.Kind.NUT:
			MeshFactory.cone(st, Vector3.ZERO, 0.66, 0.78, 0.09, 6, paint.darkened(0.1))
			MeshFactory.cone(st, Vector3(0, 0.09, 0), 0.78, 0.78, 0.18, 6, paint)
			MeshFactory.cone(st, Vector3(0, 0.27, 0), 0.78, 0.66, 0.08, 6, paint.lightened(0.1))
			MeshFactory.cone(st, Vector3(0, 0.345, 0), 0.34, 0.34, 0.01, 6, Parts.DARK)
		Parts.Kind.GEAR:
			MeshFactory.cone(st, Vector3(0, 0.03, 0), 0.68, 0.68, 0.28, 8, paint.darkened(0.12))
			for i in 8:
				var turned := Basis(Vector3.UP, TAU * i / 8.0)
				MeshFactory.box(st, turned * Vector3(0, 0.17, 0.72), Vector3(0.24, 0.32, 0.24), paint, Vector2.ONE, turned)
			MeshFactory.cone(st, Vector3(0, 0.31, 0), 0.24, 0.24, 0.03, 6, Parts.DARK)
		Parts.Kind.SPRING:
			for i in 3:
				var x := 0.09 if i % 2 else -0.09
				MeshFactory.cone(st, Vector3(x, i * 0.12 + 0.01, 0), 0.68, 0.68, 0.075, 8, paint if i % 2 else paint.lightened(0.12))
			MeshFactory.cone(st, Vector3(0, 0.0, 0), 0.46, 0.46, 0.34, 6, paint.darkened(0.5))
		Parts.Kind.BATTERY:
			_rod(st, Vector3(-0.1, 0.18, 0), 0.18, 1.1, paint)
			_rod(st, Vector3(-0.68, 0.18, 0), 0.185, 0.24, Parts.DARK)
			_rod(st, Vector3(0.54, 0.18, 0), 0.16, 0.14, Parts.LIGHT)
			_rod(st, Vector3(0.68, 0.18, 0), 0.09, 0.14, Parts.LIGHT)
		Parts.Kind.MAGNET:
			MeshFactory.box(st, Vector3(0, 0.25, 0), Vector3(1.0, 0.2, 0.42), paint)
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(side * 0.62, 0.18, 0), Vector3(0.28, 0.35, 0.42), Parts.LIGHT)
				MeshFactory.box(st, Vector3(side * 0.44, 0.25, 0), Vector3(0.12, 0.21, 0.43), paint.darkened(0.15))
		Parts.Kind.BULB:
			MeshFactory.cone(st, Vector3.ZERO, 0.34, 0.34, 0.1, 6, Parts.DARK)
			MeshFactory.cone(st, Vector3(0, 0.08, 0), 0.5, 0.74, 0.1, 8, paint)
			MeshFactory.cone(st, Vector3(0, 0.18, 0), 0.74, 0.46, 0.17, 8, paint.lightened(0.2))
	return MeshFactory.store(key, st)


static func plate() -> ArrayMesh:
	var mesh := MeshFactory.cached("diner_plate")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.cone(st, Vector3.ZERO, 0.62, 1.05, 0.08, 10, CREAM)
	MeshFactory.cone(st, Vector3(0, 0.081, 0), 0.8, 0.8, 0.01, 10, Color("8fb3b8"))
	return MeshFactory.store("diner_plate", st)


# without head, shoulders at about 1.7
static func body(look: int, is_vip: bool) -> ArrayMesh:
	var key := "diner_body_%d_%d" % [look, int(is_vip)]
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var paint: Color = GOLD if is_vip else PAINTS[look]
	var dark := paint.darkened(0.28)
	var st := MeshFactory.begin()
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.3, 0.3, 0), Vector3(0.3, 0.6, 0.4), IRON)
	match look:
		0:
			MeshFactory.box(st, Vector3(0, 1.2, 0), Vector3(1.3, 1.3, 0.8), paint)
			MeshFactory.box(st, Vector3(0, 1.3, 0.41), Vector3(0.8, 0.7, 0.05), CREAM)
			for i in 3:
				MeshFactory.box(st, Vector3((i - 1) * 0.24, 1.42, 0.45), Vector3(0.14, 0.14, 0.05), [Color("d8412f"), BRASS, Color("4da04a")][i])
		1:
			for i in 4:
				MeshFactory.cone(st, Vector3(0, 0.55 + i * 0.32, 0), 0.62 if i % 2 else 0.68, 0.62 if i % 2 else 0.68, 0.32, 8, dark if i % 2 else paint)
		2:
			MeshFactory.cone(st, Vector3(0, 0.5, 0), 0.5, 0.86, 0.6, 8, dark)
			MeshFactory.cone(st, Vector3(0, 1.1, 0), 0.86, 0.5, 0.7, 8, paint)
			MeshFactory.box(st, Vector3(0, 1.15, 0.8), Vector3(0.36, 0.36, 0.1), CREAM)
		3:
			MeshFactory.box(st, Vector3(0, 1.15, 0), Vector3(1.0, 1.2, 0.7), paint, Vector2(1.45, 1.2))
			for i in 4:
				MeshFactory.box(st, Vector3(0, 0.9 + i * 0.2, 0.42), Vector3(0.8, 0.08, 0.05), IRON)
		_:
			MeshFactory.cone(st, Vector3(0, 0.55, 0), 0.8, 0.46, 1.2, 6, paint)
			MeshFactory.cone(st, Vector3(0, 0.95, 0), 0.7, 0.64, 0.16, 6, CREAM)
	for side: float in [-1.0, 1.0]:
		MeshFactory.limb(st, Vector3(side * 0.78, 1.6, 0), Vector3(side * 0.98, 1.5, 0.75), 0.2, dark)
		MeshFactory.box(st, Vector3(side * 0.98, 1.52, 0.86), Vector3(0.3, 0.26, 0.26), IRON)
	return MeshFactory.store(key, st)


# origin at the neck
static func head(look: int, is_vip: bool) -> ArrayMesh:
	var key := "diner_head_%d_%d" % [look, int(is_vip)]
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var paint: Color = (GOLD if is_vip else PAINTS[look]).lightened(0.08)
	var dark := paint.darkened(0.3)
	var st := MeshFactory.begin()
	MeshFactory.cone(st, Vector3(0, -0.2, 0), 0.2, 0.2, 0.3, 6, IRON)
	var top := 0.9
	match look:
		0:
			MeshFactory.box(st, Vector3(0, 0.45, 0), Vector3(1.0, 0.8, 0.8), paint)
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(side * 0.56, 0.45, 0), Vector3(0.14, 0.34, 0.34), dark)
			MeshFactory.box(st, Vector3(0, 1.05, 0), Vector3(0.07, 0.4, 0.07), IRON)
			MeshFactory.box(st, Vector3(0, 1.3, 0), Vector3(0.2, 0.2, 0.2), Color("d8412f"))
		1:
			MeshFactory.cone(st, Vector3(0, 0.05, 0), 0.52, 0.52, 0.5, 8, paint)
			MeshFactory.cone(st, Vector3(0, 0.55, 0), 0.56, 0.22, 0.34, 8, dark)
			MeshFactory.cone(st, Vector3(0, 0.89, 0), 0.1, 0.1, 0.12, 6, BRASS)
		2:
			MeshFactory.cone(st, Vector3(0, 0.05, 0), 0.44, 0.6, 0.35, 8, paint)
			MeshFactory.cone(st, Vector3(0, 0.4, 0), 0.6, 0.36, 0.36, 8, paint)
			MeshFactory.cone(st, Vector3(0, 0.76, 0), 0.12, 0.16, 0.14, 6, IRON)
			MeshFactory.limb(st, Vector3(0.5, 0.3, 0.1), Vector3(1.02, 0.72, 0.2), 0.2, dark)
			MeshFactory.limb(st, Vector3(-0.5, 0.62, 0), Vector3(-0.86, 0.5, 0), 0.12, IRON)
			MeshFactory.limb(st, Vector3(-0.86, 0.52, 0), Vector3(-0.56, 0.16, 0), 0.12, IRON)
		3:
			MeshFactory.box(st, Vector3(0, 0.38, 0), Vector3(1.4, 0.66, 0.6), paint)
			MeshFactory.box(st, Vector3(0, 0.74, 0), Vector3(1.2, 0.08, 0.5), dark)
			for side: float in [-1.0, 1.0]:
				MeshFactory.limb(st, Vector3(side * 0.2, 0.75, 0), Vector3(side * 0.6, 1.4, 0), 0.06, Color("c9ced4"))
		_:
			MeshFactory.cone(st, Vector3(0, 0.05, 0), 0.46, 0.5, 0.5, 6, paint)
			MeshFactory.cone(st, Vector3(0, 0.55, 0), 0.5, 0.0, 0.85, 6, Color("d8412f"))
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(side * 0.6, 0.3, 0), Vector3(0.2, 0.6, 0.1), dark, Vector2(0.4, 1.0))
			top = 1.3
	# a mouth plate in front of every head, the eyes sit above it
	MeshFactory.box(st, Vector3(0, 0.18, 0.5), Vector3(0.5, 0.12, 0.08), IRON)
	if is_vip:
		for i in 5:
			var out := Vector3(sin(TAU * i / 5.0), 0, cos(TAU * i / 5.0)) * 0.34
			MeshFactory.box(st, out + Vector3(0, top + 0.12, 0), Vector3(0.18, 0.42, 0.12), Color("ffe27a"), Vector2(0.2, 1.0))
	return MeshFactory.store(key, st)


static func eyes() -> ArrayMesh:
	var mesh := MeshFactory.cached("diner_eyes")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.23, 0.46, 0.55), Vector3(0.22, 0.24, 0.08), Color.WHITE)
	return MeshFactory.store("diner_eyes", st)


# in the back, turns about x
static func key() -> ArrayMesh:
	var mesh := MeshFactory.cached("diner_key")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0.18, 0, 0), Vector3(0.4, 0.1, 0.1), BRASS.darkened(0.2))
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(0.46, side * 0.24, 0), Vector3(0.12, 0.34, 0.36), BRASS)
	MeshFactory.box(st, Vector3(0.46, 0, 0), Vector3(0.12, 0.18, 0.14), BRASS)
	return MeshFactory.store("diner_key", st)


# top at y 0, its front edge at z 0
static func counter() -> ArrayMesh:
	var mesh := MeshFactory.cached("diner_counter")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for i in 8:
		var x := (i - 3.5) * 1.5
		for k in 3:
			var tone := Color("a24a3a") if (i + k) % 2 else Color("cbbf9f")
			MeshFactory.box(st, Vector3(x, -0.1, -0.75 - k * 1.5), Vector3(1.5, 0.2, 1.5), tone)
		MeshFactory.box(st, Vector3(x, -1.0, -0.12), Vector3(1.44, 1.6, 0.2), Color("4f6f69") if i % 2 else Color("5a7d76"))
	MeshFactory.box(st, Vector3(0, -0.1, 0.06), Vector3(12.0, 0.26, 0.14), Color("b9bec4"))
	MeshFactory.box(st, Vector3(0, -0.1, -4.56), Vector3(12.0, 0.26, 0.14), Color("b9bec4"))
	return MeshFactory.store("diner_counter", st)


# for the night fair: a string of lamps along the kerb, one chunk of the street long
static func garland(width: float) -> ArrayMesh:
	var mesh := MeshFactory.cached("diner_garland")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 2.6, 0), Vector3(0.12, 5.2, 0.12), Color("4a4350"))
	for i in 6:
		var t := i / 6.0
		var next := (i + 1) / 6.0
		var a := Vector3(t * width, 5.1 - sin(t * PI) * 0.9, 0)
		var b := Vector3(next * width, 5.1 - sin(next * PI) * 0.9, 0)
		MeshFactory.limb(st, a, b, 0.05, Color("4a4350"))
	return MeshFactory.store("diner_garland", st)


static func garland_lamps(width: float) -> ArrayMesh:
	var mesh := MeshFactory.cached("diner_garland_lamps")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for i in 6:
		var t := (i + 0.5) / 6.0
		var tone: Color = [Color("ffd45e"), Color("ff7a5a"), Color("7ad7ff")][i % 3]
		MeshFactory.box(st, Vector3(t * width, 4.9 - sin(t * PI) * 0.9, 0), Vector3(0.2, 0.26, 0.2), tone)
	return MeshFactory.store("diner_garland_lamps", st)


# a big wheel with gondolas, turned by the street
static func big_wheel() -> ArrayMesh:
	var mesh := MeshFactory.cached("diner_wheel")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for i in 10:
		var a := Vector3(cos(TAU * i / 10.0), sin(TAU * i / 10.0), 0) * 4.0
		var b := Vector3(cos(TAU * (i + 1) / 10.0), sin(TAU * (i + 1) / 10.0), 0) * 4.0
		MeshFactory.limb(st, a, b, 0.18, Color("d8c070"))
		if i % 2 == 0:
			MeshFactory.limb(st, a * 0.05, a, 0.12, Color("8c8494"))
		MeshFactory.box(st, a * 1.12, Vector3(0.8, 0.8, 0.7), [Color("d8604a"), Color("e0b04a"), Color("4f9fc0")][i % 3])
	return MeshFactory.store("diner_wheel", st)


static func tent() -> ArrayMesh:
	var mesh := MeshFactory.cached("diner_tent")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for i in 10:
		var a := Vector3(cos(TAU * i / 10.0), 0, sin(TAU * i / 10.0))
		var b := Vector3(cos(TAU * (i + 1) / 10.0), 0, sin(TAU * (i + 1) / 10.0))
		var tone := Color("a8483e") if i % 2 else Color("b8ab90")
		MeshFactory.tri(st, a * 2.0, b * 2.0, b * 2.1 + Vector3.UP * 1.4, tone, Vector3.ZERO)
		MeshFactory.tri(st, a * 2.0, b * 2.1 + Vector3.UP * 1.4, a * 2.1 + Vector3.UP * 1.4, tone, Vector3.ZERO)
		MeshFactory.tri(st, a * 2.1 + Vector3.UP * 1.4, b * 2.1 + Vector3.UP * 1.4, Vector3.UP * 3.0, tone.lightened(0.08), Vector3.ZERO)
	MeshFactory.box(st, Vector3(0, 3.3, 0), Vector3(0.1, 0.7, 0.1), Color("4a4350"))
	MeshFactory.box(st, Vector3(0.3, 3.5, 0), Vector3(0.5, 0.3, 0.05), Color("e0b04a"))
	return MeshFactory.store("diner_tent", st)


static func bell() -> ArrayMesh:
	var mesh := MeshFactory.cached("diner_bell")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.cone(st, Vector3.ZERO, 0.6, 0.56, 0.12, 8, IRON)
	MeshFactory.cone(st, Vector3(0, 0.14, 0), 0.52, 0.42, 0.2, 8, BRASS)
	MeshFactory.cone(st, Vector3(0, 0.34, 0), 0.42, 0.12, 0.18, 8, BRASS.lightened(0.15))
	MeshFactory.cone(st, Vector3(0, 0.5, 0), 0.08, 0.1, 0.16, 6, IRON)
	return MeshFactory.store("diner_bell", st)


static func bin() -> ArrayMesh:
	var mesh := MeshFactory.cached("diner_bin")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.cone(st, Vector3.ZERO, 0.5, 0.68, 0.9, 8, Color("6b747c"))
	MeshFactory.cone(st, Vector3(0, 0.88, 0), 0.74, 0.74, 0.08, 8, Color("8d969e"))
	MeshFactory.cone(st, Vector3(0, 0.965, 0), 0.6, 0.6, 0.01, 8, Color("1d1e21"))
	return MeshFactory.store("diner_bin", st)


# lies along x
static func _rod(st: SurfaceTool, center: Vector3, radius: float, long: float, color: Color) -> void:
	var half := Vector3(long * 0.5, 0, 0)
	for i in 8:
		var a := Vector3(0, sin(TAU * i / 8.0), cos(TAU * i / 8.0)) * radius
		var b := Vector3(0, sin(TAU * (i + 1) / 8.0), cos(TAU * (i + 1) / 8.0)) * radius
		MeshFactory.tri(st, center + a - half, center + b - half, center + b + half, color, center)
		MeshFactory.tri(st, center + a - half, center + b + half, center + a + half, color, center)
		MeshFactory.tri(st, center + half, center + a + half, center + b + half, color, center)
