class_name TrapezeFactory
extends RefCounted

# a wind-up monkey with a fez, the masts and what hangs from them. the monkey looks towards +x

const FUR := Color("7a5236")
const FACE := Color("d9aa78")
const RED := Color("c23a2e")
const CREAM := Color("e9dfc4")
const BRASS := Color("cf9f38")
const DARK := Color("2c2e34")
const ROPE := Color("cdbb92")
const BLUE := Color("3b6ea8")
# from the hands down to the middle of the body
const ARM := 0.98


# its middle at the origin
static func monkey() -> ArrayMesh:
	var mesh := MeshFactory.cached("trapeze_monkey")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, -0.06, 0), Vector3(0.42, 0.56, 0.44), RED, Vector2(0.86, 0.9))
	MeshFactory.box(st, Vector3(0.2, -0.04, 0), Vector3(0.06, 0.5, 0.2), CREAM)
	for i in 2:
		MeshFactory.box(st, Vector3(0.235, 0.06 - i * 0.2, 0), Vector3(0.04, 0.07, 0.07), BRASS)
	# head with a muzzle, round ears and a fez
	MeshFactory.box(st, Vector3(0.05, 0.46, 0), Vector3(0.44, 0.42, 0.44), FUR, Vector2(0.86, 0.86))
	MeshFactory.box(st, Vector3(0.26, 0.4, 0), Vector3(0.16, 0.24, 0.34), FACE, Vector2(0.8, 0.8))
	MeshFactory.box(st, Vector3(0.35, 0.36, 0), Vector3(0.02, 0.03, 0.22), DARK)
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(0.25, 0.54, side * 0.1), Vector3(0.04, 0.1, 0.09), CREAM)
		MeshFactory.box(st, Vector3(0.275, 0.53, side * 0.1), Vector3(0.03, 0.06, 0.05), DARK)
		MeshFactory.box(st, Vector3(0.02, 0.48, side * 0.27), Vector3(0.17, 0.2, 0.12), FACE)
	MeshFactory.cone(st, Vector3(0.02, 0.66, 0), 0.19, 0.14, 0.22, 8, RED)
	MeshFactory.box(st, Vector3(-0.1, 0.84, 0), Vector3(0.18, 0.04, 0.04), BRASS)
	# key on the back
	MeshFactory.box(st, Vector3(-0.27, 0.04, 0), Vector3(0.16, 0.06, 0.06), BRASS)
	MeshFactory.box(st, Vector3(-0.37, 0.04, 0), Vector3(0.05, 0.3, 0.17), BRASS)
	return MeshFactory.store("trapeze_monkey", st)


# from the shoulders up to the hands
static func arms() -> ArrayMesh:
	var mesh := MeshFactory.cached("trapeze_arms")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(0, 0.14, side * 0.27), Vector3(0.15, 0.3, 0.13), RED.lightened(0.1))
		MeshFactory.box(st, Vector3(0, 0.46, side * 0.27), Vector3(0.12, 0.42, 0.11), FUR)
		MeshFactory.box(st, Vector3(0.02, 0.74, side * 0.27), Vector3(0.18, 0.18, 0.13), FACE)
	return MeshFactory.store("trapeze_arms", st)


# hang from the hips
static func legs() -> ArrayMesh:
	var mesh := MeshFactory.cached("trapeze_legs")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(0, -0.14, side * 0.13), Vector3(0.19, 0.32, 0.17), BLUE)
		MeshFactory.box(st, Vector3(0, -0.42, side * 0.13), Vector3(0.13, 0.3, 0.13), FUR)
		MeshFactory.box(st, Vector3(0.08, -0.6, side * 0.13), Vector3(0.3, 0.1, 0.15), FACE)
	return MeshFactory.store("trapeze_legs", st)


# curls out behind, from its root
static func tail() -> ArrayMesh:
	var mesh := MeshFactory.cached("trapeze_tail")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var points := [Vector3(0, 0, 0), Vector3(-0.28, -0.16, 0), Vector3(-0.56, -0.06, 0), Vector3(-0.66, 0.2, 0), Vector3(-0.52, 0.38, 0)]
	for i in points.size() - 1:
		MeshFactory.limb(st, points[i], points[i + 1], 0.09, FUR.darkened(0.1))
	return MeshFactory.store("trapeze_tail", st)


# from the pivot down, `length` long. the bar lies along z
static func swing(length: float) -> ArrayMesh:
	var key := "trapeze_swing_%.1f" % length
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(0, -length * 0.5, side * 0.52), Vector3(0.055, length, 0.055), ROPE)
		MeshFactory.box(st, Vector3(0, 0.0, side * 0.52), Vector3(0.18, 0.14, 0.12), BRASS)
		MeshFactory.box(st, Vector3(0, -length, side * 0.6), Vector3(0.15, 0.15, 0.1), BRASS)
	MeshFactory.box(st, Vector3(0, -length, 0), Vector3(0.11, 0.11, 1.2), CREAM)
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(0, -length, side * 0.3), Vector3(0.13, 0.13, 0.22), RED)
	return MeshFactory.store(key, st)


# a strong man who hangs by his knees and holds out his hands
static func partner(length: float) -> ArrayMesh:
	var mesh := MeshFactory.cached("trapeze_partner")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var bar := -length + 1.95
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(0, bar * 0.5, side * 0.52), Vector3(0.055, -bar, 0.055), ROPE)
		MeshFactory.box(st, Vector3(-0.12, bar - 0.1, side * 0.15), Vector3(0.34, 0.2, 0.2), DARK)
		MeshFactory.box(st, Vector3(0.02, bar - 0.3, side * 0.15), Vector3(0.2, 0.4, 0.2), Color("4b7a4a"))
		# arms down to the hands
		MeshFactory.box(st, Vector3(0, -length + 0.62, side * 0.36), Vector3(0.17, 0.42, 0.17), FACE)
		MeshFactory.box(st, Vector3(0, -length + 0.24, side * 0.3), Vector3(0.13, 0.42, 0.13), FACE)
		MeshFactory.box(st, Vector3(0, -length + 0.02, side * 0.27), Vector3(0.2, 0.14, 0.16), CREAM)
	MeshFactory.box(st, Vector3(0, bar, 0), Vector3(0.11, 0.11, 1.2), CREAM)
	MeshFactory.box(st, Vector3(0, -length + 1.06, 0), Vector3(0.46, 0.72, 0.6), Color("4b7a4a"), Vector2(0.8, 0.8))
	MeshFactory.box(st, Vector3(0, -length + 1.0, 0), Vector3(0.48, 0.12, 0.62), CREAM)
	MeshFactory.box(st, Vector3(0, -length + 0.52, 0), Vector3(0.32, 0.34, 0.32), FACE)
	MeshFactory.box(st, Vector3(-0.17, -length + 0.62, 0), Vector3(0.05, 0.1, 0.36), DARK)
	MeshFactory.box(st, Vector3(-0.17, -length + 0.48, 0), Vector3(0.03, 0.05, 0.2), DARK)
	return MeshFactory.store("trapeze_partner", st)


# a striped pole behind the bar with an arm that reaches out over it
static func mast(high: float, look: int) -> ArrayMesh:
	var key := "trapeze_mast_%d" % look
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var paint: Color = [RED, BLUE, Color("3f8a5a")][look]
	var st := MeshFactory.begin()
	var count := 9
	for i in count:
		var tall := high / count
		MeshFactory.box(st, Vector3(0, tall * (i + 0.5), -1.45), Vector3(0.24, tall, 0.24), paint if i % 2 else CREAM)
	MeshFactory.box(st, Vector3(0, high + 0.08, -0.45), Vector3(0.2, 0.16, 2.3), paint)
	MeshFactory.box(st, Vector3(0, 0.16, -1.45), Vector3(0.9, 0.32, 0.7), DARK, Vector2(0.6, 0.6))
	MeshFactory.box(st, Vector3(0, high + 0.5, -1.45), Vector3(0.07, 0.9, 0.07), BRASS)
	MeshFactory.tri(st, Vector3(0.03, high + 0.95, -1.45), Vector3(0.03, high + 0.5, -1.45), Vector3(0.75, high + 0.74, -1.45), paint, Vector3(0.2, high + 0.7, -9))
	return MeshFactory.store(key, st)


static func rail() -> ArrayMesh:
	var mesh := MeshFactory.cached("trapeze_rail")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(0, 0.12, side * 0.52), Vector3(2.4, 0.1, 0.1), DARK)
	for x: float in [-1.2, 1.2]:
		MeshFactory.box(st, Vector3(x, 0.14, 0), Vector3(0.12, 0.2, 1.3), BRASS)
	return MeshFactory.store("trapeze_rail", st)


# little flags on a string, from 0 to `wide` along x
static func bunting(wide: float) -> ArrayMesh:
	var key := "trapeze_bunting_%.0f" % wide
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var last := Vector3.ZERO
	var count := 9
	for i in count:
		var t := (i + 1.0) / count
		var next := Vector3(t * wide, -sin(t * PI) * 0.6, 0)
		MeshFactory.limb(st, last, next, 0.03, ROPE)
		var middle := (last + next) * 0.5
		var tone: Color = [RED, CREAM, BLUE][i % 3]
		MeshFactory.tri(st, middle + Vector3(-0.17, 0, 0), middle + Vector3(0.17, 0, 0), middle + Vector3(0, -0.36, 0), tone, middle + Vector3.FORWARD)
		last = next
	return MeshFactory.store(key, st)


# to jump through, hung on a rope
static func hoop() -> ArrayMesh:
	var mesh := MeshFactory.cached("trapeze_hoop")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for i in 12:
		var a := TAU * i / 12.0
		var b := TAU * (i + 1) / 12.0
		MeshFactory.limb(st, Vector3(0, cos(a), sin(a)) * 1.0, Vector3(0, cos(b), sin(b)) * 1.0, 0.13, BRASS if i % 2 else RED)
	return MeshFactory.store("trapeze_hoop", st)


static func hoop_rope() -> ArrayMesh:
	var mesh := MeshFactory.cached("trapeze_hoop_rope")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0.5, 0), Vector3(0.05, 1.0, 0.05), ROPE)
	return MeshFactory.store("trapeze_hoop_rope", st)


# one piece of the net, `wide` along x, its top at the origin
static func net(wide: float) -> ArrayMesh:
	var mesh := MeshFactory.cached("trapeze_net")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for i in 5:
		MeshFactory.box(st, Vector3(wide * 0.5, 0, -1.4 + i * 0.7), Vector3(wide, 0.04, 0.04), ROPE)
	for i in 6:
		MeshFactory.box(st, Vector3(wide * (i + 0.5) / 6.0, 0, 0), Vector3(0.04, 0.04, 2.8), ROPE.darkened(0.12))
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(0, -1.05, side * 1.4), Vector3(0.12, 2.3, 0.12), DARK)
	return MeshFactory.store("trapeze_net", st)


# faces the camera, marks the bar that can be reached
static func ring() -> ArrayMesh:
	var mesh := MeshFactory.cached("trapeze_ring")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for i in 16:
		if i % 4 == 3:
			continue
		var a := Vector3(cos(TAU * i / 16.0), sin(TAU * i / 16.0), 0)
		var b := Vector3(cos(TAU * (i + 1) / 16.0), sin(TAU * (i + 1) / 16.0), 0)
		MeshFactory.tri(st, a * 0.86, a, b, Color.WHITE, Vector3.FORWARD)
		MeshFactory.tri(st, a * 0.86, b, b * 0.86, Color.WHITE, Vector3.FORWARD)
	return MeshFactory.store("trapeze_ring", st)


# two poles with a bar on top, for the shelf
static func stand() -> ArrayMesh:
	var mesh := MeshFactory.cached("trapeze_stand")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0.07, 0), Vector3(1.9, 0.14, 1.9), BLUE, Vector2(0.94, 0.94))
	for side: float in [-1.0, 1.0]:
		for i in 6:
			MeshFactory.box(st, Vector3(0, 0.3 + i * 0.36, side * 0.78), Vector3(0.14, 0.36, 0.14), RED if i % 2 else CREAM)
	MeshFactory.box(st, Vector3(0, 2.14, 0), Vector3(0.11, 0.11, 1.7), BRASS)
	return MeshFactory.store("trapeze_stand", st)
