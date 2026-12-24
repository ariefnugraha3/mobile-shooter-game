class_name VaultFactory
extends RefCounted

# safe, burglar, watchman and what stands in his rooms

enum Decor { SHELF, CLOCK, BARREL, PAINTING, PLINTH, PILLAR, WINDOW, SEAT, LUGGAGE, PORTHOLE, LIFEBUOY, GRILLE, PLANT, SACKS }
enum Loot { CHEESE, WHEEL, GOLD }

const IRON := Color("2b2e33")
const STEEL := Color("9aa2aa")
const BRASS := Color("d9a93a")
const CREAM := Color("e6dcc2")
const CHEESE := Color("e8b93c")
const FUR := Color("8f98a3")
const PINK := Color("d98f8a")
const COAT := Color("34466e")
const CAT := Color("c47a34")

const SAFE := Vector3(3.2, 3.3, 2.2)
# of the dial, from the middle of the door's hinge edge and from its lower edge
const DIAL_AT := Vector3(-1.32, 1.55, 0.14)
const DIAL := 0.86


# origin on the floor, its front at z 0
static func safe_body(paint: Color) -> ArrayMesh:
	var key := "vault_safe_%s" % paint.to_html()
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var dark := paint.darkened(0.3)
	var middle := Vector3(0, SAFE.y * 0.5 + 0.2, -SAFE.z * 0.5)
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, middle + Vector3(side * (SAFE.x * 0.5 - 0.14), 0, 0), Vector3(0.28, SAFE.y, SAFE.z), paint)
		MeshFactory.box(st, middle + Vector3(0, side * (SAFE.y * 0.5 - 0.14), 0), Vector3(SAFE.x - 0.5, 0.28, SAFE.z), paint)
		MeshFactory.cone(st, Vector3(side * 1.25, 0, -0.4), 0.16, 0.22, 0.22, 6, IRON)
		MeshFactory.box(st, Vector3(side * (SAFE.x * 0.5 - 0.14), middle.y, 0.02), Vector3(0.12, SAFE.y - 0.5, 0.06), BRASS)
	MeshFactory.box(st, middle + Vector3(0, 0, -SAFE.z * 0.5 + 0.1), Vector3(SAFE.x - 0.5, SAFE.y - 0.5, 0.16), dark)
	MeshFactory.box(st, Vector3(0, 1.2, -SAFE.z * 0.5), Vector3(SAFE.x - 0.5, 0.1, SAFE.z - 0.4), dark.lightened(0.1))
	MeshFactory.box(st, Vector3(0, SAFE.y + 0.28, -SAFE.z * 0.5), Vector3(SAFE.x + 0.14, 0.18, SAFE.z + 0.14), dark)
	return MeshFactory.store(key, st)


# origin on its hinge, on the right, at the lower edge of the door
static func safe_door(paint: Color) -> ArrayMesh:
	var key := "vault_door_%s" % paint.to_html()
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var wide := SAFE.x - 0.56
	var tall := SAFE.y - 0.56
	MeshFactory.box(st, Vector3(-wide * 0.5, tall * 0.5, 0), Vector3(wide, tall, 0.22), paint.lightened(0.1))
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(-wide * 0.5, tall * 0.5 + side * (tall * 0.5 - 0.1), 0.12), Vector3(wide - 0.1, 0.09, 0.06), BRASS)
		MeshFactory.box(st, Vector3(-wide * 0.5 + side * (wide * 0.5 - 0.1), tall * 0.5, 0.12), Vector3(0.09, tall - 0.1, 0.06), BRASS)
		MeshFactory.box(st, Vector3(0.04, tall * 0.5 + side * 0.85, 0.06), Vector3(0.2, 0.4, 0.26), IRON)
	# the mark the dial is read against
	MeshFactory.box(st, DIAL_AT + Vector3(0, DIAL + 0.15, 0.0), Vector3(0.24, 0.2, 0.08), Color("d8412f"), Vector2(0.2, 1.0), Basis(Vector3.BACK, PI))
	MeshFactory.box(st, Vector3(-wide * 0.5, 0.34, 0.14), Vector3(0.9, 0.13, 0.1), STEEL)
	return MeshFactory.store(key, st)


# faces +z and turns about it
static func dial() -> ArrayMesh:
	var mesh := MeshFactory.cached("vault_dial")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var turned := Basis(Vector3.RIGHT, PI * 0.5)
	_disc(st, 0.0, DIAL, 0.1, IRON, turned)
	for i in SafeLock.MARKS:
		var is_long := i % 4 == 0
		var long := 0.2 if is_long else 0.11
		var angle := TAU * i / SafeLock.MARKS
		var out := Vector3(sin(angle), cos(angle), 0)
		var across := Vector3(cos(angle), -sin(angle), 0) * (0.045 if is_long else 0.026)
		var tone := Color("f2ead6") if i > 0 else Color("ff6a4a")
		var from := out * (DIAL - 0.05) + Vector3(0, 0, 0.115)
		var to := out * (DIAL - 0.05 - long * (1.5 if i == 0 else 1.0)) + Vector3(0, 0, 0.115)
		MeshFactory.tri(st, from - across, from + across, to + across, tone, Vector3.ZERO)
		MeshFactory.tri(st, from - across, to + across, to - across, tone, Vector3.ZERO)
	_disc(st, 0.1, 0.5, 0.12, STEEL, turned)
	_disc(st, 0.2, 0.34, 0.16, STEEL.lightened(0.15), turned)
	MeshFactory.box(st, Vector3(0, 0.0, 0.38), Vector3(0.14, 0.6, 0.12), IRON)
	return MeshFactory.store("vault_dial", st)


static func loot(kind: Loot) -> ArrayMesh:
	var key := "vault_loot_%d" % kind
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	match kind:
		Loot.CHEESE:
			_wedge(st, CHEESE)
		Loot.WHEEL:
			MeshFactory.cone(st, Vector3.ZERO, 0.62, 0.62, 0.5, 10, Color("c8503a"))
			MeshFactory.cone(st, Vector3(0, 0.5, 0), 0.5, 0.5, 0.03, 10, CHEESE)
		Loot.GOLD:
			_wedge(st, Color("ffe27a"))
			MeshFactory.cone(st, Vector3(0, -0.02, 0), 0.8, 0.8, 0.06, 8, BRASS)
	return MeshFactory.store(key, st)


# facing -z, towards the safe, without head and tail
static func mouse_body() -> ArrayMesh:
	var mesh := MeshFactory.cached("vault_mouse")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.cone(st, Vector3(0, 0.12, 0), 0.44, 0.56, 0.4, 8, FUR.darkened(0.12))
	MeshFactory.cone(st, Vector3(0, 0.52, 0), 0.56, 0.3, 0.58, 8, FUR)
	# striped jersey
	for i in 2:
		MeshFactory.cone(st, Vector3(0, 0.42 + i * 0.24, 0), 0.585 - i * 0.07, 0.565 - i * 0.09, 0.12, 8, IRON)
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.24, 0.08, -0.12), Vector3(0.26, 0.16, 0.5), PINK)
		MeshFactory.limb(st, Vector3(side * 0.4, 0.86, 0), Vector3(side * 0.42, 0.96, -0.5), 0.15, FUR)
		MeshFactory.box(st, Vector3(side * 0.42, 0.97, -0.56), Vector3(0.18, 0.16, 0.14), PINK)
	MeshFactory.limb(st, Vector3(0, 0.25, 0.45), Vector3(0.3, 0.12, 0.95), 0.09, PINK)
	MeshFactory.limb(st, Vector3(0.3, 0.12, 0.95), Vector3(0.75, 0.3, 1.15), 0.07, PINK)
	return MeshFactory.store("vault_mouse", st)


# origin at the neck
static func mouse_head() -> ArrayMesh:
	var mesh := MeshFactory.cached("vault_mouse_head")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0.28, 0), Vector3(0.62, 0.52, 0.56), FUR, Vector2(0.8, 0.8))
	MeshFactory.box(st, Vector3(0, 0.2, -0.42), Vector3(0.3, 0.26, 0.4), FUR.lightened(0.1), Vector2(0.7, 0.7))
	MeshFactory.box(st, Vector3(0, 0.24, -0.66), Vector3(0.12, 0.12, 0.1), PINK)
	# mask
	MeshFactory.box(st, Vector3(0, 0.36, -0.2), Vector3(0.66, 0.16, 0.24), IRON)
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.18, 0.37, -0.32), Vector3(0.1, 0.1, 0.06), Color.WHITE)
		_ear(st, Vector3(side * 0.4, 0.66, 0.06))
	return MeshFactory.store("vault_mouse_head", st)


# in the back, turns about z
static func key() -> ArrayMesh:
	var mesh := MeshFactory.cached("vault_key")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0, 0.14), Vector3(0.09, 0.09, 0.32), BRASS.darkened(0.2))
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.22, 0, 0.36), Vector3(0.3, 0.34, 0.1), BRASS)
	MeshFactory.box(st, Vector3(0, 0, 0.36), Vector3(0.16, 0.13, 0.1), BRASS)
	return MeshFactory.store("vault_key", st)


# what the mouse hides under, open below
static func can() -> ArrayMesh:
	var mesh := MeshFactory.cached("vault_can")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for band: Array in [[0.0, 0.12, STEEL], [0.12, 0.4, Color("c23f34")], [0.52, 0.36, CREAM], [0.88, 0.28, Color("c23f34")], [1.16, 0.12, STEEL]]:
		MeshFactory.cone(st, Vector3(0, band[0], 0), 0.74, 0.74, band[1], 8, band[2])
	MeshFactory.cone(st, Vector3(0, 1.26, 0), 0.64, 0.64, 0.03, 8, STEEL.darkened(0.25))
	return MeshFactory.store("vault_can", st)


# walks towards +x, without legs. holds the torch forward
static func cat() -> ArrayMesh:
	var mesh := MeshFactory.cached("vault_cat")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.cone(st, Vector3(0, 0.55, 0), 0.62, 0.42, 1.05, 8, COAT)
	MeshFactory.cone(st, Vector3(0, 0.78, 0), 0.62, 0.58, 0.14, 8, IRON)
	for i in 3:
		MeshFactory.box(st, Vector3(0.52 - i * 0.05, 0.98 + i * 0.2, 0.12), Vector3(0.08, 0.09, 0.09), BRASS)
	MeshFactory.box(st, Vector3(0.05, 1.98, 0), Vector3(0.84, 0.74, 0.92), CAT, Vector2(0.86, 0.86))
	MeshFactory.box(st, Vector3(0.5, 1.84, 0), Vector3(0.24, 0.3, 0.46), CREAM)
	MeshFactory.box(st, Vector3(0.63, 1.94, 0), Vector3(0.08, 0.1, 0.14), PINK)
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(0.44, 2.1, side * 0.24), Vector3(0.1, 0.2, 0.19), Color("c8f06a"))
		MeshFactory.box(st, Vector3(0.49, 2.1, side * 0.2), Vector3(0.05, 0.18, 0.06), IRON)
		MeshFactory.box(st, Vector3(0.0, 2.46, side * 0.36), Vector3(0.26, 0.34, 0.24), CAT, Vector2(0.1, 0.1))
		MeshFactory.box(st, Vector3(0.62, 1.82, side * 0.34), Vector3(0.05, 0.04, 0.34), CREAM)
	# cap
	MeshFactory.cone(st, Vector3(0.02, 2.36, 0), 0.4, 0.52, 0.26, 8, COAT.darkened(0.15))
	MeshFactory.box(st, Vector3(0.46, 2.36, 0), Vector3(0.36, 0.06, 0.6), IRON)
	MeshFactory.box(st, Vector3(0.44, 2.5, 0), Vector3(0.08, 0.16, 0.16), BRASS)
	MeshFactory.limb(st, Vector3(0, 1.4, -0.44), Vector3(0.66, 1.2, -0.5), 0.2, COAT)
	MeshFactory.limb(st, Vector3(0.6, 1.2, -0.5), Vector3(1.0, 1.2, -0.56), 0.16, IRON)
	MeshFactory.box(st, Vector3(1.06, 1.2, -0.57), Vector3(0.12, 0.26, 0.26), Color("fff2b0"))
	MeshFactory.limb(st, Vector3(0, 1.4, 0.44), Vector3(0.1, 0.86, 0.6), 0.2, COAT)
	MeshFactory.limb(st, Vector3(-0.5, 0.7, 0), Vector3(-1.0, 1.0, 0), 0.14, CAT)
	MeshFactory.limb(st, Vector3(-1.0, 1.0, 0), Vector3(-1.05, 1.55, 0), 0.13, CAT.darkened(0.2))
	return MeshFactory.store("vault_cat", st)


# origin at the hip
static func cat_leg() -> ArrayMesh:
	var mesh := MeshFactory.cached("vault_cat_leg")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, -0.24, 0), Vector3(0.24, 0.5, 0.24), COAT.darkened(0.25))
	MeshFactory.box(st, Vector3(0.1, -0.5, 0), Vector3(0.46, 0.16, 0.28), IRON)
	return MeshFactory.store("vault_cat_leg", st)


# lit patch on the floor
static func pool(wide: float, deep: float) -> ArrayMesh:
	var mesh := MeshFactory.cached("vault_pool")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for i in 12:
		var a := Vector3(cos(TAU * i / 12.0) * wide, 0, sin(TAU * i / 12.0) * deep)
		var b := Vector3(cos(TAU * (i + 1) / 12.0) * wide, 0, sin(TAU * (i + 1) / 12.0) * deep)
		MeshFactory.tri(st, Vector3.ZERO, a, b, Color.WHITE, Vector3.DOWN)
	return MeshFactory.store("vault_pool", st)


# from the torch at the origin to the patch
static func beam(to: Vector3, wide: float, deep: float) -> ArrayMesh:
	var mesh := MeshFactory.cached("vault_beam")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for i in 12:
		var a := to + Vector3(cos(TAU * i / 12.0) * wide, 0, sin(TAU * i / 12.0) * deep)
		var b := to + Vector3(cos(TAU * (i + 1) / 12.0) * wide, 0, sin(TAU * (i + 1) / 12.0) * deep)
		MeshFactory.tri(st, Vector3.ZERO, a, b, Color.WHITE, to * 0.6)
	return MeshFactory.store("vault_beam", st)


# hung ones have their middle at the origin, the others stand on it. all face +z
static func decor(kind: Decor) -> ArrayMesh:
	var key := "vault_decor_%d" % kind
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	match kind:
		Decor.SHELF:
			for i in 2:
				MeshFactory.box(st, Vector3(0, i * 0.95 - 0.5, 0.25), Vector3(2.3, 0.1, 0.5), Color("8a6440"))
				for k in 3:
					var tone: Color = [Color("b5533c"), Color("4f7f8a"), Color("b8963e"), Color("6f8a4f"), Color("8a6a94"), Color("a8a294")][(i * 3 + k)]
					var tall := 0.5 - 0.09 * ((i + k) % 3)
					MeshFactory.box(st, Vector3(k * 0.72 - 0.72, i * 0.95 - 0.45 + tall * 0.5, 0.26), Vector3(0.46, tall, 0.34), tone, Vector2.ONE * (1.0 if (i + k) % 2 else 0.4))
		Decor.CLOCK:
			MeshFactory.box(st, Vector3(0, 1.3, 0), Vector3(0.9, 2.6, 0.5), Color("6b4630"))
			MeshFactory.box(st, Vector3(0, 2.8, 0), Vector3(1.1, 0.6, 0.6), Color("7d5439"), Vector2(0.5, 0.8))
			MeshFactory.box(st, Vector3(0, 2.1, 0.27), Vector3(0.6, 0.6, 0.06), CREAM)
			MeshFactory.box(st, Vector3(0, 2.2, 0.31), Vector3(0.05, 0.26, 0.03), IRON)
			MeshFactory.box(st, Vector3(0.09, 2.08, 0.31), Vector3(0.2, 0.05, 0.03), IRON)
			MeshFactory.box(st, Vector3(0, 1.1, 0.27), Vector3(0.4, 1.0, 0.04), IRON)
			MeshFactory.box(st, Vector3(0.05, 0.9, 0.3), Vector3(0.18, 0.18, 0.04), BRASS)
		Decor.BARREL:
			MeshFactory.cone(st, Vector3.ZERO, 0.44, 0.58, 0.6, 8, Color("7c5a3a"))
			MeshFactory.cone(st, Vector3(0, 0.6, 0), 0.58, 0.44, 0.6, 8, Color("876340"))
			MeshFactory.cone(st, Vector3(0, 0.54, 0), 0.61, 0.61, 0.12, 8, IRON)
		Decor.PAINTING:
			MeshFactory.box(st, Vector3(0, 0, 0.06), Vector3(1.9, 1.4, 0.12), BRASS.darkened(0.15))
			MeshFactory.box(st, Vector3(0, 0.22, 0.13), Vector3(1.6, 0.66, 0.02), Color("7f9aa8"))
			MeshFactory.box(st, Vector3(0, -0.32, 0.13), Vector3(1.6, 0.44, 0.02), Color("6f7a4a"))
			MeshFactory.box(st, Vector3(-0.3, 0.0, 0.14), Vector3(0.7, 0.5, 0.02), Color("8a7a6a"), Vector2(0.2, 1.0))
			MeshFactory.box(st, Vector3(0.5, 0.32, 0.14), Vector3(0.22, 0.22, 0.02), Color("d9b45a"))
		Decor.PLINTH:
			MeshFactory.box(st, Vector3(0, 0.55, 0), Vector3(0.9, 1.1, 0.8), Color("9a9488"))
			MeshFactory.box(st, Vector3(0, 1.13, 0), Vector3(1.05, 0.1, 0.95), Color("aba599"))
			MeshFactory.cone(st, Vector3(0, 1.18, 0), 0.2, 0.42, 0.45, 8, Color("a8553c"))
			MeshFactory.cone(st, Vector3(0, 1.63, 0), 0.42, 0.18, 0.35, 8, Color("a8553c"))
			MeshFactory.cone(st, Vector3(0, 1.58, 0), 0.44, 0.44, 0.09, 8, IRON)
			MeshFactory.cone(st, Vector3(0, 1.98, 0), 0.18, 0.28, 0.14, 8, Color("a8553c"))
		Decor.PILLAR:
			MeshFactory.box(st, Vector3(0, 0.15, 0), Vector3(1.1, 0.3, 1.0), Color("9a9488"))
			MeshFactory.cone(st, Vector3(0, 0.3, 0), 0.42, 0.36, 7.0, 8, Color("a8a296"))
		Decor.WINDOW:
			MeshFactory.box(st, Vector3(0, 0, 0.05), Vector3(2.2, 1.7, 0.1), Color("8a6236"))
			MeshFactory.box(st, Vector3(0, 0, 0.11), Vector3(1.9, 1.4, 0.02), Color("1f2a48"))
			MeshFactory.box(st, Vector3(0, -0.52, 0.12), Vector3(1.9, 0.36, 0.02), Color("18221f"))
			MeshFactory.box(st, Vector3(0.5, 0.36, 0.12), Vector3(0.26, 0.26, 0.02), Color("d8d3b0"))
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(side * 0.86, 0.05, 0.16), Vector3(0.34, 1.5, 0.08), Color("8f3f3a"), Vector2(1.5, 1.0))
		Decor.SEAT:
			MeshFactory.box(st, Vector3(0, 0.45, 0.1), Vector3(1.9, 0.5, 1.0), Color("4f6a52"))
			MeshFactory.box(st, Vector3(0, 1.2, -0.3), Vector3(1.9, 1.2, 0.26), Color("587559"))
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(side * 1.0, 0.6, 0.05), Vector3(0.14, 0.9, 1.1), Color("6b4630"))
		Decor.LUGGAGE:
			MeshFactory.box(st, Vector3(0, 0.35, 0), Vector3(1.5, 0.7, 0.6), Color("7d5439"))
			MeshFactory.box(st, Vector3(-0.1, 0.95, 0), Vector3(1.1, 0.5, 0.5), Color("5a7078"))
			MeshFactory.box(st, Vector3(0.05, 1.36, 0), Vector3(0.6, 0.32, 0.4), Color("a8553c"))
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(side * 0.4, 0.36, 0.01), Vector3(0.12, 0.73, 0.62), BRASS.darkened(0.3))
		Decor.PORTHOLE:
			_ring(st, 0.72, 0.5, 0.14, BRASS.darkened(0.1), BRASS.darkened(0.1), 12)
			MeshFactory.box(st, Vector3(0, 0.08, 0.03), Vector3(0.86, 0.6, 0.02), Color("24365a"))
			MeshFactory.box(st, Vector3(0, -0.24, 0.035), Vector3(0.7, 0.26, 0.02), Color("28505e"))
		Decor.LIFEBUOY:
			_ring(st, 0.7, 0.4, 0.2, Color("c8503a"), CREAM, 12)
		Decor.GRILLE:
			MeshFactory.box(st, Vector3(0, 0, 0.05), Vector3(2.1, 1.8, 0.1), Color("6b4630"))
			MeshFactory.box(st, Vector3(0, 0, 0.11), Vector3(1.7, 1.4, 0.02), Color("22261f"))
			for i in 6:
				MeshFactory.box(st, Vector3((i - 2.5) * 0.3, 0, 0.16), Vector3(0.07, 1.4, 0.06), BRASS)
			MeshFactory.box(st, Vector3(0, -0.86, 0.25), Vector3(2.2, 0.12, 0.5), Color("7d5439"))
		Decor.PLANT:
			MeshFactory.cone(st, Vector3.ZERO, 0.32, 0.46, 0.6, 8, Color("a8553c"))
			for i in 6:
				var out := Vector3(cos(TAU * i / 6.0), 0, sin(TAU * i / 6.0))
				MeshFactory.limb(st, Vector3(0, 0.55, 0), out * 0.6 + Vector3(0, 1.35 + 0.25 * (i % 2), 0), 0.16, Color("4f7a45") if i % 2 else Color("5f8a4f"))
		Decor.SACKS:
			for spot: Array in [[Vector3(-0.45, 0, 0), 1.0], [Vector3(0.45, 0, 0.1), 0.9], [Vector3(0, 0.62, 0), 0.85]]:
				MeshFactory.cone(st, spot[0], 0.46 * spot[1], 0.5 * spot[1], 0.4 * spot[1], 5, Color("a3906a"))
				MeshFactory.cone(st, spot[0] + Vector3(0, 0.4 * spot[1], 0), 0.5 * spot[1], 0.14 * spot[1], 0.34 * spot[1], 5, Color("ad9a73"))
			MeshFactory.box(st, Vector3(-0.45, 0.36, 0.46), Vector3(0.22, 0.26, 0.08), Color("4a5a3a"))
			MeshFactory.box(st, Vector3(0.45, 0.32, 0.52), Vector3(0.2, 0.24, 0.08), Color("4a5a3a"))
	return MeshFactory.store(key, st)


static func _disc(st: SurfaceTool, z: float, radius: float, thick: float, color: Color, turned: Basis) -> void:
	var sides := 12
	for i in sides:
		var a := turned * Vector3(cos(TAU * i / sides), 0, sin(TAU * i / sides)) * radius + Vector3(0, 0, z)
		var b := turned * Vector3(cos(TAU * (i + 1) / sides), 0, sin(TAU * (i + 1) / sides)) * radius + Vector3(0, 0, z)
		var up := Vector3(0, 0, thick)
		var middle := Vector3(0, 0, z)
		MeshFactory.tri(st, a, b, b + up, color.darkened(0.15), middle)
		MeshFactory.tri(st, a, b + up, a + up, color.darkened(0.15), middle)
		MeshFactory.tri(st, middle + up, a + up, b + up, color, middle)


# upright, faces +z. every third piece has the second colour
static func _ring(st: SurfaceTool, outer: float, inner: float, thick: float, color: Color, other: Color, sides: int) -> void:
	for i in sides:
		var a := Vector3(cos(TAU * i / sides), sin(TAU * i / sides), 0)
		var b := Vector3(cos(TAU * (i + 1) / sides), sin(TAU * (i + 1) / sides), 0)
		var tone := other if i % 3 == 0 else color
		var up := Vector3(0, 0, thick)
		MeshFactory.tri(st, a * outer + up, b * outer + up, b * inner + up, tone, Vector3.ZERO)
		MeshFactory.tri(st, a * outer + up, b * inner + up, a * inner + up, tone, Vector3.ZERO)
		MeshFactory.tri(st, a * outer, b * outer, b * outer + up, tone.darkened(0.2), Vector3.ZERO)
		MeshFactory.tri(st, a * outer, b * outer + up, a * outer + up, tone.darkened(0.2), Vector3.ZERO)


static func _wedge(st: SurfaceTool, color: Color) -> void:
	var points := [Vector3(-0.65, 0, 0.1), Vector3(0.55, 0, 0.42), Vector3(0.55, 0, -0.42)]
	var up := Vector3(0, 0.6, 0)
	var inside := Vector3(0.1, 0.3, 0)
	MeshFactory.tri(st, points[0] + up, points[1] + up, points[2] + up, color.lightened(0.15), inside)
	for i in 3:
		var a: Vector3 = points[i]
		var b: Vector3 = points[(i + 1) % 3]
		MeshFactory.tri(st, a, b, b + up, color, inside)
		MeshFactory.tri(st, a, b + up, a + up, color, inside)
	for hole: Array in [[Vector3(-0.1, 0.36, 0.29), 0.16], [Vector3(0.3, 0.18, 0.39), 0.2], [Vector3(0.28, 0.44, 0.38), 0.11]]:
		MeshFactory.box(st, hole[0], Vector3(hole[1], hole[1], 0.05), color.darkened(0.4), Vector2.ONE, Basis(Vector3.UP, -0.26))


static func _ear(st: SurfaceTool, at: Vector3) -> void:
	for layer: Array in [[0.3, FUR, 0.0], [0.19, PINK, -0.045]]:
		var wide: float = layer[0]
		for i in 7:
			var a := Vector3(cos(TAU * i / 7.0), sin(TAU * i / 7.0), 0) * wide
			var b := Vector3(cos(TAU * (i + 1) / 7.0), sin(TAU * (i + 1) / 7.0), 0) * wide
			var front := at + Vector3(0, 0, -0.04 + layer[2])
			MeshFactory.tri(st, front, front + a, front + b, layer[1], at)
			if layer[2] == 0.0:
				MeshFactory.tri(st, at + Vector3(0, 0, 0.04), at + Vector3(0, 0, 0.04) + a, at + Vector3(0, 0, 0.04) + b, FUR.darkened(0.15), at)
