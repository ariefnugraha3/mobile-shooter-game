class_name SafariFactory
extends RefCounted

# wind-up animals in three kinds of parts: a body, a head that nods and legs that swing. they
# stand on y 0 and look towards +x. also the jeep and what floats above whoever sings or sleeps

const DARK := Color("2f3238")
const BRASS := Color("d2a03a")
const CREAM := Color("e2d8be")
const WOOD := Color("7d5838")
const PAINT := {
	Safari.Kind.ELEPHANT: Color("8391a0"), Safari.Kind.GIRAFFE: Color("d9a545"), Safari.Kind.LION: Color("cf9a48"), Safari.Kind.CAMEL: Color("b98a5c"),
	Safari.Kind.CROCODILE: Color("4f8f4a"), Safari.Kind.PENGUIN: Color("3a4a66"), Safari.Kind.BEAR: Color("a4745a"), Safari.Kind.TOUCAN: Color("33363f"),
	Safari.Kind.OWL: Color("93714c"), Safari.Kind.FOX: Color("cc6430"),
}
# where the head turns, where the legs hang and where the key sticks out
const NECK := {
	Safari.Kind.ELEPHANT: Vector3(0.75, 1.5, 0), Safari.Kind.GIRAFFE: Vector3(0.4, 1.95, 0), Safari.Kind.LION: Vector3(0.55, 1.1, 0), Safari.Kind.CAMEL: Vector3(0.6, 1.4, 0),
	Safari.Kind.CROCODILE: Vector3(0.55, 0.42, 0), Safari.Kind.PENGUIN: Vector3(0, 1.08, 0), Safari.Kind.BEAR: Vector3(0.62, 1.12, 0), Safari.Kind.TOUCAN: Vector3(0.12, 0.95, 0),
	Safari.Kind.OWL: Vector3(0, 0.92, 0), Safari.Kind.FOX: Vector3(0.46, 0.72, 0),
}
const HIPS := {
	Safari.Kind.ELEPHANT: Vector3(0.5, 0.8, 0.3), Safari.Kind.GIRAFFE: Vector3(0.36, 1.55, 0.18), Safari.Kind.LION: Vector3(0.42, 0.68, 0.2), Safari.Kind.CAMEL: Vector3(0.44, 1.05, 0.2),
	Safari.Kind.CROCODILE: Vector3(0.5, 0.26, 0.3), Safari.Kind.PENGUIN: Vector3(0, 0.12, 0.16), Safari.Kind.BEAR: Vector3(0.45, 0.7, 0.26), Safari.Kind.TOUCAN: Vector3(0, 0.3, 0.12),
	Safari.Kind.OWL: Vector3(0, 0.14, 0.17), Safari.Kind.FOX: Vector3(0.34, 0.46, 0.14),
}
const KEYS := {
	Safari.Kind.ELEPHANT: Vector3(-0.15, 1.85, 0), Safari.Kind.GIRAFFE: Vector3(-0.2, 2.1, 0), Safari.Kind.LION: Vector3(-0.2, 1.16, 0), Safari.Kind.CAMEL: Vector3(-0.02, 1.58, 0),
	Safari.Kind.CROCODILE: Vector3(-0.1, 0.62, 0), Safari.Kind.PENGUIN: Vector3(-0.36, 0.7, 0), Safari.Kind.BEAR: Vector3(-0.15, 1.34, 0), Safari.Kind.TOUCAN: Vector3(-0.3, 0.72, 0),
	Safari.Kind.OWL: Vector3(-0.4, 0.62, 0), Safari.Kind.FOX: Vector3(-0.1, 0.86, 0),
}
# two of them stand upright
const BIPEDS := [Safari.Kind.PENGUIN, Safari.Kind.TOUCAN, Safari.Kind.OWL]


static func body(kind: Safari.Kind) -> ArrayMesh:
	var key := "safari_body_%d" % kind
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var c: Color = PAINT[kind]
	var low := c.darkened(0.22)
	var st := MeshFactory.begin()
	match kind:
		Safari.Kind.ELEPHANT:
			MeshFactory.box(st, Vector3(-0.08, 1.26, 0), Vector3(1.7, 1.05, 1.0), c, Vector2(0.8, 0.72))
			MeshFactory.box(st, Vector3(-0.08, 0.78, 0), Vector3(1.5, 0.2, 0.84), low)
			MeshFactory.box(st, Vector3(-0.16, 1.44, 0), Vector3(0.62, 0.74, 1.02), Color("b4402f"), Vector2(1.0, 0.8))
			MeshFactory.box(st, Vector3(-0.98, 1.2, 0), Vector3(0.07, 0.5, 0.07), low, Vector2.ONE, Basis(Vector3.BACK, -0.3))
		Safari.Kind.GIRAFFE:
			MeshFactory.box(st, Vector3(-0.05, 1.76, 0), Vector3(1.05, 0.56, 0.5), c, Vector2(0.86, 0.8), Basis(Vector3.BACK, 0.12))
			for i in 5:
				MeshFactory.box(st, Vector3(-0.42 + (i % 3) * 0.32, 1.68 + (i / 3) * 0.16, 0), Vector3(0.18, 0.14, 0.52), Color("8a5a2c"), Vector2.ONE, Basis(Vector3.BACK, i * 0.7))
			MeshFactory.box(st, Vector3(-0.6, 1.5, 0), Vector3(0.06, 0.5, 0.06), low)
			MeshFactory.box(st, Vector3(-0.6, 1.24, 0), Vector3(0.12, 0.16, 0.12), DARK)
		Safari.Kind.LION:
			MeshFactory.box(st, Vector3(-0.1, 0.9, 0), Vector3(1.15, 0.5, 0.48), c, Vector2(0.92, 0.84))
			MeshFactory.limb(st, Vector3(-0.64, 1.0, 0), Vector3(-1.0, 1.3, 0), 0.08, low)
			MeshFactory.box(st, Vector3(-1.02, 1.36, 0), Vector3(0.2, 0.22, 0.2), Color("7a4524"))
		Safari.Kind.CAMEL:
			MeshFactory.box(st, Vector3(-0.05, 1.24, 0), Vector3(1.24, 0.52, 0.54), c, Vector2(0.92, 0.84))
			for x: float in [-0.36, 0.3]:
				MeshFactory.cone(st, Vector3(x, 1.44, 0), 0.28, 0.12, 0.44, 7, c.lightened(0.08))
			MeshFactory.box(st, Vector3(-0.03, 1.34, 0), Vector3(0.3, 0.44, 0.58), Color("2f7f86"))
			MeshFactory.box(st, Vector3(-0.7, 1.16, 0), Vector3(0.06, 0.44, 0.06), low)
		Safari.Kind.CROCODILE:
			MeshFactory.box(st, Vector3(-0.05, 0.36, 0), Vector3(1.3, 0.34, 0.62), c, Vector2(0.94, 0.8))
			MeshFactory.box(st, Vector3(-0.05, 0.21, 0), Vector3(1.24, 0.1, 0.56), Color("c4bd84"))
			for i in 3:
				var wide := 0.44 - i * 0.12
				MeshFactory.box(st, Vector3(-0.84 - i * 0.34, 0.33 - i * 0.03, 0), Vector3(0.38, 0.3 - i * 0.07, wide), c.darkened(i * 0.08))
			for i in 6:
				MeshFactory.box(st, Vector3(0.42 - i * 0.28, 0.57 - maxf(i - 3.0, 0.0) * 0.07, 0), Vector3(0.16, 0.14, 0.12), low, Vector2(0.2, 0.6))
		Safari.Kind.PENGUIN:
			MeshFactory.cone(st, Vector3(0, 0.12, 0), 0.4, 0.42, 0.5, 8, c)
			MeshFactory.cone(st, Vector3(0, 0.62, 0), 0.42, 0.26, 0.5, 8, c)
			MeshFactory.box(st, Vector3(0.22, 0.56, 0), Vector3(0.44, 0.82, 0.46), CREAM, Vector2(0.62, 0.7))
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(-0.02, 0.68, side * 0.44), Vector3(0.26, 0.58, 0.08), low, Vector2(0.8, 1.0), Basis(Vector3.RIGHT, -side * 0.3))
		Safari.Kind.BEAR:
			MeshFactory.box(st, Vector3(-0.08, 0.98, 0), Vector3(1.4, 0.72, 0.72), c, Vector2(0.86, 0.8))
			MeshFactory.box(st, Vector3(0.36, 1.18, 0), Vector3(0.52, 0.5, 0.62), c.lightened(0.07), Vector2(0.8, 0.8))
			MeshFactory.box(st, Vector3(-0.8, 1.12, 0), Vector3(0.14, 0.16, 0.16), low)
		Safari.Kind.TOUCAN:
			MeshFactory.box(st, Vector3(-0.06, 0.62, 0), Vector3(0.5, 0.68, 0.46), c, Vector2(0.86, 0.8), Basis(Vector3.BACK, 0.35))
			MeshFactory.box(st, Vector3(0.16, 0.78, 0), Vector3(0.24, 0.4, 0.38), CREAM, Vector2(0.9, 0.8), Basis(Vector3.BACK, 0.35))
			MeshFactory.box(st, Vector3(-0.42, 0.26, 0), Vector3(0.44, 0.12, 0.26), c.lightened(0.08), Vector2.ONE, Basis(Vector3.BACK, 0.7))
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(-0.12, 0.62, side * 0.25), Vector3(0.38, 0.46, 0.08), Color("2f6f9a"), Vector2(0.7, 1.0), Basis(Vector3.BACK, 0.35))
		Safari.Kind.OWL:
			MeshFactory.cone(st, Vector3(0, 0.14, 0), 0.34, 0.44, 0.42, 8, c)
			MeshFactory.cone(st, Vector3(0, 0.56, 0), 0.44, 0.38, 0.38, 8, c)
			MeshFactory.box(st, Vector3(0.26, 0.5, 0), Vector3(0.34, 0.6, 0.48), CREAM.darkened(0.1), Vector2(0.9, 0.9))
			for i in 3:
				MeshFactory.box(st, Vector3(0.44, 0.34 + i * 0.16, (i % 2 - 0.5) * 0.18), Vector3(0.04, 0.06, 0.12), low)
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(-0.04, 0.54, side * 0.44), Vector3(0.44, 0.6, 0.1), low, Vector2(0.8, 1.0))
		_:
			MeshFactory.box(st, Vector3(-0.04, 0.64, 0), Vector3(0.92, 0.38, 0.36), c, Vector2(0.92, 0.84))
			MeshFactory.box(st, Vector3(0.3, 0.58, 0), Vector3(0.28, 0.32, 0.3), CREAM)
			MeshFactory.box(st, Vector3(-0.68, 0.84, 0), Vector3(0.5, 0.28, 0.28), c.lightened(0.06), Vector2(0.9, 0.9), Basis(Vector3.BACK, -0.7))
			MeshFactory.box(st, Vector3(-0.9, 1.06, 0), Vector3(0.24, 0.2, 0.2), CREAM, Vector2(0.7, 0.7), Basis(Vector3.BACK, -0.7))
	return MeshFactory.store(key, st)


static func head(kind: Safari.Kind) -> ArrayMesh:
	var key := "safari_head_%d" % kind
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var c: Color = PAINT[kind]
	var low := c.darkened(0.22)
	var st := MeshFactory.begin()
	match kind:
		Safari.Kind.ELEPHANT:
			MeshFactory.box(st, Vector3(0.26, 0.12, 0), Vector3(0.64, 0.72, 0.66), c, Vector2(0.8, 0.8))
			for i in 3:
				MeshFactory.box(st, Vector3(0.64 + i * 0.07, -0.16 - i * 0.32, 0), Vector3(0.28 - i * 0.05, 0.36, 0.26 - i * 0.05), c.darkened(0.05 + i * 0.05))
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(0.02, 0.12, side * 0.5), Vector3(0.6, 0.78, 0.09), c.darkened(0.36), Vector2(1.1, 1.0), Basis(Vector3.UP, side * 0.35))
				MeshFactory.box(st, Vector3(0.7, -0.3, side * 0.24), Vector3(0.38, 0.09, 0.09), CREAM, Vector2.ONE, Basis(Vector3.BACK, 0.35))
			_eyes(st, Vector3(0.5, 0.2, 0.3), 0.1)
		Safari.Kind.GIRAFFE:
			MeshFactory.limb(st, Vector3(-0.02, -0.1, 0), Vector3(0.38, 1.24, 0), 0.26, c)
			for i in 3:
				MeshFactory.box(st, Vector3(0.1 + i * 0.1, 0.24 + i * 0.32, 0), Vector3(0.13, 0.15, 0.29), Color("8a5a2c"), Vector2.ONE, Basis(Vector3.BACK, i * 0.6))
			MeshFactory.box(st, Vector3(0.52, 1.32, 0), Vector3(0.6, 0.28, 0.28), c.lightened(0.05), Vector2(0.9, 0.9))
			MeshFactory.box(st, Vector3(0.8, 1.26, 0), Vector3(0.16, 0.2, 0.24), CREAM)
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(0.36, 1.56, side * 0.08), Vector3(0.05, 0.24, 0.05), DARK)
				MeshFactory.box(st, Vector3(0.26, 1.42, side * 0.2), Vector3(0.1, 0.12, 0.2), low)
			_eyes(st, Vector3(0.52, 1.38, 0.15), 0.09)
		Safari.Kind.LION:
			var mane := Color("8a4a22")
			for i in 2:
				MeshFactory.box(st, Vector3(0.02 + i * 0.12, 0.1, 0), Vector3(0.24, 0.92 - i * 0.12, 0.88 - i * 0.12), mane.lightened(i * 0.08), Vector2.ONE, Basis(Vector3.RIGHT, i * PI * 0.25))
			MeshFactory.box(st, Vector3(0.3, 0.1, 0), Vector3(0.36, 0.44, 0.44), c.lightened(0.08))
			MeshFactory.box(st, Vector3(0.52, 0.02, 0), Vector3(0.18, 0.22, 0.28), CREAM)
			MeshFactory.box(st, Vector3(0.6, 0.11, 0), Vector3(0.08, 0.08, 0.13), DARK)
			_eyes(st, Vector3(0.44, 0.2, 0.15), 0.09)
		Safari.Kind.CAMEL:
			MeshFactory.limb(st, Vector3(-0.05, -0.24, 0), Vector3(0.38, 0.06, 0), 0.26, c)
			MeshFactory.box(st, Vector3(0.44, 0.34, 0), Vector3(0.22, 0.7, 0.23), c, Vector2(0.9, 0.9))
			MeshFactory.box(st, Vector3(0.62, 0.72, 0), Vector3(0.56, 0.27, 0.27), c.lightened(0.06))
			MeshFactory.box(st, Vector3(0.88, 0.66, 0), Vector3(0.14, 0.2, 0.24), CREAM)
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(0.42, 0.9, side * 0.12), Vector3(0.09, 0.13, 0.06), low)
			_eyes(st, Vector3(0.62, 0.79, 0.14), 0.09)
		Safari.Kind.CROCODILE:
			MeshFactory.box(st, Vector3(0.18, 0.02, 0), Vector3(0.42, 0.3, 0.5), c.lightened(0.05))
			MeshFactory.box(st, Vector3(0.62, 0.02, 0), Vector3(0.62, 0.13, 0.36), c, Vector2(0.96, 0.9))
			MeshFactory.box(st, Vector3(0.58, -0.14, 0), Vector3(0.6, 0.08, 0.34), low)
			for i in 4:
				MeshFactory.box(st, Vector3(0.42 + i * 0.15, -0.075, 0), Vector3(0.06, 0.07, 0.38), CREAM)
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(0.2, 0.22, side * 0.15), Vector3(0.16, 0.16, 0.14), Color("e6c93c"))
				MeshFactory.box(st, Vector3(0.24, 0.23, side * 0.2), Vector3(0.06, 0.1, 0.06), DARK)
		Safari.Kind.PENGUIN:
			MeshFactory.box(st, Vector3(0.0, 0.18, 0), Vector3(0.44, 0.38, 0.42), c, Vector2(0.8, 0.8))
			MeshFactory.box(st, Vector3(0.13, 0.14, 0), Vector3(0.24, 0.2, 0.36), CREAM)
			MeshFactory.box(st, Vector3(0.34, 0.12, 0), Vector3(0.26, 0.1, 0.13), Color("e29a2c"), Vector2(0.9, 0.7))
			_eyes(st, Vector3(0.18, 0.18, 0.17), 0.07)
		Safari.Kind.BEAR:
			MeshFactory.box(st, Vector3(0.2, 0.08, 0), Vector3(0.5, 0.5, 0.54), c.lightened(0.05), Vector2(0.86, 0.86))
			MeshFactory.box(st, Vector3(0.5, -0.03, 0), Vector3(0.26, 0.24, 0.28), CREAM.darkened(0.12))
			MeshFactory.box(st, Vector3(0.62, 0.05, 0), Vector3(0.07, 0.09, 0.13), DARK)
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(0.08, 0.38, side * 0.2), Vector3(0.12, 0.2, 0.18), low)
			_eyes(st, Vector3(0.38, 0.17, 0.2), 0.08)
		Safari.Kind.TOUCAN:
			MeshFactory.box(st, Vector3(0.02, 0.14, 0), Vector3(0.38, 0.36, 0.34), c.lightened(0.05), Vector2(0.84, 0.84))
			MeshFactory.box(st, Vector3(0.4, 0.16, 0), Vector3(0.48, 0.26, 0.17), Color("e88a26"), Vector2(0.86, 0.8))
			MeshFactory.box(st, Vector3(0.68, 0.1, 0), Vector3(0.18, 0.24, 0.15), Color("c23c2a"), Vector2(0.7, 0.8))
			MeshFactory.box(st, Vector3(0.36, 0.03, 0), Vector3(0.4, 0.05, 0.14), Color("e6c93c"))
			_eyes(st, Vector3(0.1, 0.2, 0.16), 0.11)
		Safari.Kind.OWL:
			MeshFactory.box(st, Vector3(0.02, 0.2, 0), Vector3(0.6, 0.44, 0.74), c.lightened(0.05), Vector2(0.84, 0.92))
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(0.06, 0.5, side * 0.27), Vector3(0.16, 0.26, 0.14), low, Vector2(0.3, 0.3))
				MeshFactory.box(st, Vector3(0.31, 0.2, side * 0.17), Vector3(0.08, 0.28, 0.28), CREAM)
				MeshFactory.box(st, Vector3(0.36, 0.2, side * 0.16), Vector3(0.05, 0.15, 0.15), DARK)
			MeshFactory.box(st, Vector3(0.38, 0.06, 0), Vector3(0.14, 0.14, 0.1), Color("e29a2c"), Vector2(1.0, 1.0))
		_:
			MeshFactory.box(st, Vector3(0.14, 0.1, 0), Vector3(0.38, 0.36, 0.4), c, Vector2(0.84, 0.86))
			MeshFactory.box(st, Vector3(0.42, 0.02, 0), Vector3(0.32, 0.17, 0.2), CREAM, Vector2(0.9, 0.7))
			MeshFactory.box(st, Vector3(0.59, 0.06, 0), Vector3(0.07, 0.08, 0.09), DARK)
			for side: float in [-1.0, 1.0]:
				MeshFactory.box(st, Vector3(0.08, 0.36, side * 0.13), Vector3(0.12, 0.26, 0.14), c.darkened(0.1), Vector2(0.4, 0.25))
			_eyes(st, Vector3(0.3, 0.16, 0.16), 0.08)
	return MeshFactory.store(key, st)


# hangs down from its hip
static func leg(kind: Safari.Kind) -> ArrayMesh:
	var key := "safari_leg_%d" % kind
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var c: Color = PAINT[kind].darkened(0.14)
	var long: float = HIPS[kind].y
	if kind in BIPEDS:
		var foot := Color("d98a2a")
		MeshFactory.box(st, Vector3(0, -long * 0.5, 0), Vector3(0.09, long, 0.09), foot)
		MeshFactory.box(st, Vector3(0.1, -long + 0.04, 0), Vector3(0.34, 0.08, 0.22), foot.darkened(0.1))
	else:
		var thick: float = {Safari.Kind.ELEPHANT: 0.36, Safari.Kind.GIRAFFE: 0.15, Safari.Kind.CAMEL: 0.17, Safari.Kind.BEAR: 0.28, Safari.Kind.FOX: 0.12}.get(kind, 0.19)
		MeshFactory.box(st, Vector3(0, -long * 0.5, 0), Vector3(thick, long, thick), c, Vector2(1.15, 1.15))
		MeshFactory.box(st, Vector3(0.04, -long + 0.05, 0), Vector3(thick * 1.35, 0.1, thick * 1.2), DARK if kind in [Safari.Kind.GIRAFFE, Safari.Kind.FOX] else c.darkened(0.2))
	return MeshFactory.store(key, st)


# turns about y
static func key() -> ArrayMesh:
	var mesh := MeshFactory.cached("safari_key")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0.14, 0), Vector3(0.09, 0.3, 0.09), BRASS)
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.18, 0.4, 0), Vector3(0.28, 0.3, 0.08), BRASS)
	MeshFactory.box(st, Vector3(0, 0.38, 0), Vector3(0.14, 0.18, 0.1), BRASS.darkened(0.15))
	return MeshFactory.store("safari_key", st)


static func note() -> ArrayMesh:
	var mesh := MeshFactory.cached("safari_note")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(-0.1, 0, 0), Vector3(0.24, 0.18, 0.06), CREAM)
	MeshFactory.box(st, Vector3(0.0, 0.24, 0), Vector3(0.06, 0.5, 0.06), CREAM)
	MeshFactory.box(st, Vector3(0.1, 0.42, 0), Vector3(0.22, 0.12, 0.06), CREAM)
	return MeshFactory.store("safari_note", st)


static func zed() -> ArrayMesh:
	var mesh := MeshFactory.cached("safari_zed")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for y: float in [-0.18, 0.18]:
		MeshFactory.box(st, Vector3(0, y, 0), Vector3(0.44, 0.1, 0.06), CREAM)
	MeshFactory.box(st, Vector3(0, 0, 0), Vector3(0.48, 0.1, 0.06), CREAM, Vector2.ONE, Basis(Vector3.BACK, 0.75))
	return MeshFactory.store("safari_zed", st)


# what one sees of the jeep, looking forward over it. the eye is above the origin
static func bonnet() -> ArrayMesh:
	var mesh := MeshFactory.cached("safari_bonnet")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var paint := Color("c98a2e")
	MeshFactory.box(st, Vector3(0, 0.82, -2.0), Vector3(1.7, 0.36, 1.5), paint, Vector2(0.86, 0.9))
	for i in 2:
		MeshFactory.box(st, Vector3((i - 0.5) * 0.62, 1.02, -2.0), Vector3(0.26, 0.05, 1.3), CREAM)
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 1.02, 0.7, -2.1), Vector3(0.44, 0.34, 1.3), paint.darkened(0.2), Vector2(0.8, 0.9))
		MeshFactory.cone(st, Vector3(side * 0.62, 0.98, -2.72), 0.17, 0.17, 0.2, 7, DARK)
	MeshFactory.box(st, Vector3(0, 1.06, -2.68), Vector3(0.08, 0.2, 0.2), BRASS, Vector2(0.4, 0.3))
	return MeshFactory.store("safari_bonnet", st)


# a toy camera on three legs, for the shelf
static func camera() -> ArrayMesh:
	var mesh := MeshFactory.cached("safari_camera")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0, 0), Vector3(1.0, 0.62, 0.42), Color("b4402f"))
	MeshFactory.box(st, Vector3(0, 0.18, 0), Vector3(1.03, 0.16, 0.45), CREAM)
	MeshFactory.box(st, Vector3(0, 0.4, 0), Vector3(0.34, 0.2, 0.3), DARK)
	MeshFactory.box(st, Vector3(0.36, 0.36, 0), Vector3(0.16, 0.1, 0.16), BRASS)
	for i in 3:
		_tube(st, Vector3(0, -0.04, 0.2 + i * 0.13), 0.27 - i * 0.025, 0.14, DARK if i % 2 == 0 else BRASS)
	return MeshFactory.store("safari_camera", st)


static func tripod() -> ArrayMesh:
	var mesh := MeshFactory.cached("safari_tripod")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for i in 3:
		var way := Vector3(cos(TAU * i / 3.0 + 0.5), 0, sin(TAU * i / 3.0 + 0.5))
		MeshFactory.limb(st, way * 0.5, Vector3(0, 1.22, 0) + way * 0.08, 0.08, WOOD)
	return MeshFactory.store("safari_tripod", st)


# a short tube along z
static func _tube(st: SurfaceTool, at: Vector3, radius: float, long: float, color: Color) -> void:
	for i in 9:
		var a := Vector3(cos(TAU * i / 9.0), sin(TAU * i / 9.0), 0) * radius
		var b := Vector3(cos(TAU * (i + 1) / 9.0), sin(TAU * (i + 1) / 9.0), 0) * radius
		var deep := Vector3(0, 0, long)
		MeshFactory.tri(st, at + a, at + b, at + a + deep, color, at)
		MeshFactory.tri(st, at + b, at + b + deep, at + a + deep, color, at)
		MeshFactory.tri(st, at + deep, at + a + deep, at + b + deep, color.lightened(0.1), at)


static func _eyes(st: SurfaceTool, at: Vector3, size: float) -> void:
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(at.x, at.y, at.z * side), Vector3(size, size * 1.3, size * 0.8), DARK)
