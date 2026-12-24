class_name CentralFactory
extends RefCounted

# toy houses with a picture on the front, the same pictures in speech bubbles, and the octopus who
# runs the exchange

const DARK := Color("2f3238")
const CREAM := Color("ece4cc")
const BRASS := Color("cf9f38")
const WOOD := Color("7d5838")
const TIN := Color("9aa4ac")
const SKIN := Color("d2604f")
const SKIN_LOW := Color("a8453c")
const ALARM := Color("e8553c")
const WAITING := Color("f2c23c")

const SIGN_COLORS := {
	Exchange.Sign.STAR: Color("e9b02a"), Exchange.Sign.MOON: Color("4a5fc0"), Exchange.Sign.HEART: Color("d8382f"),
	Exchange.Sign.KEY: Color("5d6b74"), Exchange.Sign.FISH: Color("1f97a0"), Exchange.Sign.CUP: Color("b8641f"),
	Exchange.Sign.TREE: Color("3b8a3a"), Exchange.Sign.UMBRELLA: Color("8d45a6"),
}
# how high the picture hangs, and the roof ends
const SIGN_AT := Vector3(0, 0.86, 0.7)
const ROOF := 2.05


# stands on y 0, the front towards +z
static func house(kind: CentralPlaces.House, look: int) -> ArrayMesh:
	var key := "central_house_%d_%d" % [kind, look]
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	match kind:
		CentralPlaces.House.GABLE:
			var wall: Color = [Color("c9a86c"), Color("a9785a")][look]
			MeshFactory.box(st, Vector3(0, 0.7, 0), Vector3(1.66, 1.4, 1.2), wall)
			_roof(st, Vector3(0, 1.36, 0), Vector3(1.94, 0.68, 1.5), [Color("a8483a"), Color("7c4a3c")][look])
			MeshFactory.box(st, Vector3(0.5, 1.85, -0.3), Vector3(0.22, 0.5, 0.22), Color("6d645a"))
		CentralPlaces.House.DOME:
			MeshFactory.box(st, Vector3(0, 0.7, 0), Vector3(1.7, 1.4, 1.2), Color("bfb9a8") if look == 0 else Color("b3ab98"))
			MeshFactory.box(st, Vector3(0, 1.43, 0), Vector3(1.78, 0.12, 1.28), Color("a49c88"))
			MeshFactory.cone(st, Vector3(0, 1.48, 0), 0.6, 0.42, 0.3, 8, Color("3c74a8"))
			MeshFactory.cone(st, Vector3(0, 1.78, 0), 0.42, 0.0, 0.24, 8, Color("4a82b4"))
		CentralPlaces.House.TOADSTOOL:
			MeshFactory.cone(st, Vector3.ZERO, 0.66, 0.6, 1.34, 8, Color("c4b494"))
			MeshFactory.box(st, Vector3(0, 0.7, 0.3), Vector3(1.32, 1.4, 0.66), Color("b8a888"), Vector2(0.92, 1.0))
			var cap: Color = [Color("b4402f"), Color("b87a2c")][look]
			MeshFactory.cone(st, Vector3(0, 1.3, 0), 1.06, 0.78, 0.36, 9, cap)
			MeshFactory.cone(st, Vector3(0, 1.66, 0), 0.78, 0.14, 0.4, 9, cap.lightened(0.08))
			for i in 2:
				var way := Vector2.from_angle(PI * (0.36 + i * 0.28)) * 0.9
				MeshFactory.box(st, Vector3(way.x, 1.52, way.y), Vector3(0.22, 0.18, 0.14), CREAM, Vector2.ONE, Basis(Vector3.UP, PI * 0.5 - way.angle()))
		CentralPlaces.House.CHALET:
			MeshFactory.box(st, Vector3(0, 0.7, 0), Vector3(1.6, 1.4, 1.2), [Color("8a5f3c"), Color("70503a")][look])
			for i in 3:
				MeshFactory.box(st, Vector3(0, 0.3 + i * 0.44, 0.0), Vector3(1.68, 0.07, 1.26), Color("5a4030"))
			_roof(st, Vector3(0, 1.32, 0), Vector3(2.1, 0.8, 1.6), Color("b4bcc4"))
		_:
			var brick: Color = [Color("7d5a66"), Color("5c6480")][look]
			MeshFactory.box(st, Vector3(0, 0.86, 0), Vector3(1.62, 1.72, 1.2), brick)
			MeshFactory.box(st, Vector3(0, 1.76, 0), Vector3(1.76, 0.12, 1.32), brick.lightened(0.18))
			if look == 0:
				MeshFactory.cone(st, Vector3(0.42, 1.8, -0.2), 0.24, 0.24, 0.24, 6, WOOD)
				MeshFactory.cone(st, Vector3(0.42, 2.04, -0.2), 0.3, 0.0, 0.18, 6, DARK)
			else:
				MeshFactory.box(st, Vector3(-0.4, 1.95, -0.2), Vector3(0.3, 0.34, 0.3), Color("6b5a5a"))
	# the board the picture hangs on
	MeshFactory.box(st, SIGN_AT + Vector3(0, 0, -0.06), Vector3(1.1, 1.06, 0.08), DARK)
	MeshFactory.box(st, SIGN_AT + Vector3(0, 0, -0.02), Vector3(1.0, 0.96, 0.06), CREAM)
	return MeshFactory.store(key, st)


# a lamp at each side of the picture, lit while somebody talks
static func lamps() -> ArrayMesh:
	var mesh := MeshFactory.cached("central_lamps")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.69, 0.95, 0.63), Vector3(0.18, 0.42, 0.1), Color.WHITE)
	return MeshFactory.store("central_lamps", st)


# about one unit across, seen from the front. bright ones are for bubbles
static func sign(kind: Exchange.Sign) -> ArrayMesh:
	var key := "central_sign_%d" % kind
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var color: Color = SIGN_COLORS[kind]
	var low := color.darkened(0.3)
	var st := MeshFactory.begin()
	match kind:
		Exchange.Sign.STAR:
			var points: Array[Vector2] = []
			for i in 10:
				points.append(Vector2.from_angle(PI * 0.5 + TAU * i / 10.0) * (0.46 if i % 2 == 0 else 0.2))
			_fan(st, points, 0.0, color)
			_fan(st, _scaled(points, 0.5), 0.01, color.lightened(0.25))
		Exchange.Sign.MOON:
			for i in 7:
				var a := lerpf(0.25, 1.75, i / 7.0) * PI
				var b := lerpf(0.25, 1.75, (i + 1) / 7.0) * PI
				var bite := func(angle: float, t: float) -> Vector2: return Vector2.from_angle(angle) * lerpf(0.44, 0.14, sin(t * PI)) + Vector2(0.0, 0.0)
				_quad(st, Vector2.from_angle(a) * 0.45, Vector2.from_angle(b) * 0.45, bite.call(b, (i + 1) / 7.0), bite.call(a, i / 7.0), 0.0, color)
		Exchange.Sign.HEART:
			var points: Array[Vector2] = [Vector2(0, -0.44), Vector2(0.32, -0.12), Vector2(0.45, 0.14), Vector2(0.36, 0.36), Vector2(0.17, 0.38), Vector2(0, 0.2)]
			for i in range(4, 0, -1):
				points.append(Vector2(-points[i].x, points[i].y))
			_fan(st, points, 0.0, color)
			_quad(st, Vector2(-0.3, 0.12), Vector2(-0.18, 0.06), Vector2(-0.14, 0.24), Vector2(-0.26, 0.28), 0.01, color.lightened(0.4))
		Exchange.Sign.KEY:
			for i in 8:
				var a := Vector2.from_angle(TAU * i / 8.0)
				var b := Vector2.from_angle(TAU * (i + 1) / 8.0)
				_quad(st, a * 0.24 + Vector2(0, 0.24), b * 0.24 + Vector2(0, 0.24), b * 0.11 + Vector2(0, 0.24), a * 0.11 + Vector2(0, 0.24), 0.0, color)
			_plate(st, Vector2(0, -0.2), Vector2(0.13, 0.5), 0.0, color)
			_plate(st, Vector2(0.14, -0.38), Vector2(0.2, 0.1), 0.0, color)
			_plate(st, Vector2(0.12, -0.2), Vector2(0.15, 0.1), 0.0, color)
		Exchange.Sign.FISH:
			var body: Array[Vector2] = []
			for i in 9:
				body.append(Vector2(cos(TAU * i / 9.0) * 0.34 - 0.1, sin(TAU * i / 9.0) * 0.25))
			_fan(st, body, 0.0, color)
			_fan(st, [Vector2(0.18, 0.0), Vector2(0.48, 0.28), Vector2(0.4, 0.0), Vector2(0.48, -0.28)], 0.01, low)
			_plate(st, Vector2(-0.26, 0.07), Vector2(0.1, 0.1), 0.02, CREAM)
			_quad(st, Vector2(-0.08, 0.2), Vector2(-0.02, 0.2), Vector2(0.02, -0.18), Vector2(-0.08, -0.18), 0.02, color.lightened(0.3))
		Exchange.Sign.CUP:
			_quad(st, Vector2(-0.36, 0.12), Vector2(0.24, 0.12), Vector2(0.14, -0.38), Vector2(-0.26, -0.38), 0.0, color)
			_plate(st, Vector2(0.33, -0.02), Vector2(0.2, 0.08), 0.0, color)
			_plate(st, Vector2(0.39, -0.12), Vector2(0.08, 0.2), 0.0, color)
			_plate(st, Vector2(0.3, -0.24), Vector2(0.22, 0.08), 0.0, color)
			_plate(st, Vector2(-0.06, 0.1), Vector2(0.62, 0.08), 0.01, low)
			for i in 2:
				_plate(st, Vector2(-0.18 + i * 0.24, 0.32), Vector2(0.07, 0.22), 0.0, TIN)
		Exchange.Sign.TREE:
			_plate(st, Vector2(0, -0.36), Vector2(0.14, 0.2), 0.0, WOOD)
			_fan(st, [Vector2(-0.42, -0.28), Vector2(0.42, -0.28), Vector2(0, 0.2)], 0.01, low)
			_fan(st, [Vector2(-0.32, -0.02), Vector2(0.32, -0.02), Vector2(0, 0.46)], 0.02, color)
		_:
			var points: Array[Vector2] = []
			for i in 8:
				points.append(Vector2.from_angle(PI * i / 7.0) * Vector2(0.47, 0.42) + Vector2(0, 0.02))
			_fan(st, points, 0.0, color)
			_quad(st, Vector2(-0.16, 0.02), Vector2(0.16, 0.02), Vector2(0.06, 0.42), Vector2(-0.06, 0.42), 0.01, color.lightened(0.35))
			_plate(st, Vector2(0, -0.18), Vector2(0.07, 0.42), 0.0, DARK)
			_plate(st, Vector2(0.09, -0.4), Vector2(0.22, 0.07), 0.0, DARK)
			_plate(st, Vector2(0.17, -0.34), Vector2(0.07, 0.12), 0.0, DARK)
	return MeshFactory.store(key, st)


# the receiver, for a call that is over
static func receiver() -> ArrayMesh:
	var mesh := MeshFactory.cached("central_receiver")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var turn := Basis(Vector3.BACK, 0.0)
	MeshFactory.box(st, Vector3(0, 0.16, 0), Vector3(0.62, 0.14, 0.05), DARK, Vector2.ONE, turn)
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.31, 0.06, 0), Vector3(0.24, 0.24, 0.06), DARK)
	_fan(st, [Vector2(-0.26, -0.14), Vector2(0.26, -0.14), Vector2(0, -0.42)], 0.02, ALARM)
	return MeshFactory.store("central_receiver", st)


# the tip points down at y 0
static func bubble(color: Color) -> ArrayMesh:
	var key := "central_bubble_%s" % color.to_html()
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for layer in 2:
		var grow := 0.07 * (1 - layer)
		var paint := color if layer else DARK
		var points: Array[Vector2] = []
		for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)]:
			var at := corner * Vector2(0.62 + grow, 0.62 + grow)
			var cut: Array[Vector2] = [at - Vector2(0, corner.y * 0.18), at - Vector2(corner.x * 0.18, 0)]
			if corner.x * corner.y < 0.0:
				cut.reverse()
			points.append_array(cut)
		for i in points.size():
			points[i] += Vector2(0, 0.82)
		var z := layer * 0.02
		_fan(st, points, z, paint)
		_fan(st, [Vector2(-0.2 - grow, 0.24), Vector2(0.2 + grow, 0.24), Vector2(0, -grow)], z, paint)
	return MeshFactory.store(key, st)


# a terrace for four houses, its upper edge on y 0
static func terrace(size: Vector3, color: Color) -> ArrayMesh:
	var key := "central_terrace_%s_%s" % [size, color.to_html()]
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, -size.y * 0.5, 0), size, color, Vector2(0.97, 0.97))
	MeshFactory.box(st, Vector3(0, -0.06, 0), Vector3(size.x, 0.16, size.z + 0.1), color.lightened(0.16))
	# stones that stick out
	for i in 11:
		var at := Vector3((fposmod(i * 0.381, 1.0) - 0.5) * (size.x - 1.2), -size.y * (0.22 + 0.68 * fposmod(i * 0.617, 1.0)), size.z * 0.5 - 0.02)
		MeshFactory.box(st, at, Vector3(0.62, 0.24, 0.1), color.darkened(0.14) if i % 2 else color.lightened(0.07))
	return MeshFactory.store(key, st)


# rolls on four wheels, with a tub for the octopus. the front towards +z
static func cart() -> ArrayMesh:
	var mesh := MeshFactory.cached("central_cart")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0.5, 0), Vector3(3.0, 0.16, 1.2), WOOD)
	MeshFactory.box(st, Vector3(0, 0.4, 0.62), Vector3(3.0, 0.12, 0.06), BRASS)
	_tub(st)
	# a rack of jacks at each side
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 1.18, 0.88, 0.1), Vector3(0.56, 0.62, 0.7), Color("5a4a3c"))
		for i in 4:
			MeshFactory.box(st, Vector3(side * 1.18 + (i % 2 - 0.5) * 0.26, 0.77 + (i / 2) * 0.24, 0.46), Vector3(0.13, 0.13, 0.04), BRASS)
	return MeshFactory.store("central_cart", st)


static func tub() -> ArrayMesh:
	var mesh := MeshFactory.cached("central_tub")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	_tub(st)
	return MeshFactory.store("central_tub", st)


static func _tub(st: SurfaceTool) -> void:
	MeshFactory.cone(st, Vector3(0, 0.56, 0), 0.74, 0.84, 0.62, 10, Color("3f7f94"))
	for y: float in [0.68, 1.04]:
		MeshFactory.cone(st, Vector3(0, y, 0), 0.82 + (y - 0.68) * 0.14, 0.83 + (y - 0.68) * 0.14, 0.08, 10, BRASS)


# sits in its tub, looks at whoever plays
static func octopus() -> ArrayMesh:
	var mesh := MeshFactory.cached("central_octopus")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.cone(st, Vector3(0, 0.0, 0), 0.6, 0.5, 0.34, 9, SKIN_LOW)
	MeshFactory.cone(st, Vector3(0, 0.32, 0), 0.5, 0.68, 0.34, 9, SKIN)
	MeshFactory.cone(st, Vector3(0, 0.66, -0.02), 0.68, 0.62, 0.34, 9, SKIN)
	MeshFactory.cone(st, Vector3(0, 1.0, -0.04), 0.62, 0.3, 0.32, 9, SKIN.lightened(0.06))
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.24, 0.62, 0.58), Vector3(0.28, 0.3, 0.14), CREAM)
		MeshFactory.box(st, Vector3(side * 0.22, 0.6, 0.66), Vector3(0.12, 0.17, 0.04), DARK)
		# headset
		MeshFactory.box(st, Vector3(side * 0.7, 0.72, 0.0), Vector3(0.16, 0.4, 0.4), DARK)
		MeshFactory.box(st, Vector3(side * 0.79, 0.72, 0.0), Vector3(0.05, 0.24, 0.24), BRASS)
		MeshFactory.box(st, Vector3(side * 0.6, 1.1, 0.0), Vector3(0.09, 0.46, 0.16), TIN, Vector2.ONE, Basis(Vector3.BACK, side * 0.5))
	MeshFactory.box(st, Vector3(0, 1.34, 0.0), Vector3(0.86, 0.09, 0.16), TIN)
	MeshFactory.limb(st, Vector3(-0.7, 0.58, 0.14), Vector3(-0.3, 0.34, 0.66), 0.05, TIN)
	MeshFactory.box(st, Vector3(-0.24, 0.33, 0.68), Vector3(0.14, 0.12, 0.12), DARK)
	MeshFactory.box(st, Vector3(0.06, 0.38, 0.55), Vector3(0.2, 0.05, 0.06), SKIN_LOW)
	return MeshFactory.store("central_octopus", st)


# reaches up along +y from the tub and holds a plug
static func arm(color: Color, has_plug: bool) -> ArrayMesh:
	var key := "central_arm_%s_%s" % [color.to_html(), has_plug]
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var at := Vector3.ZERO
	var lean := 0.0
	for i in 4:
		var turn := Basis(Vector3.BACK, lean)
		var wide := 0.25 - i * 0.04
		MeshFactory.box(st, at + turn * Vector3(0, 0.19, 0), Vector3(wide, 0.42, wide), SKIN if i % 2 else SKIN.lightened(0.05), Vector2(0.84, 0.84), turn)
		MeshFactory.box(st, at + turn * Vector3(0, 0.19, wide * 0.5), Vector3(0.09, 0.09, 0.03), CREAM, Vector2.ONE, turn)
		at += turn * Vector3(0, 0.37, 0)
		lean += 0.3
	if has_plug:
		var turn := Basis(Vector3.BACK, lean * 0.4)
		MeshFactory.box(st, at + turn * Vector3(0, 0.12, 0), Vector3(0.26, 0.36, 0.26), color, Vector2(0.8, 0.8), turn)
		MeshFactory.box(st, at + turn * Vector3(0, 0.38, 0), Vector3(0.1, 0.2, 0.1), BRASS, Vector2.ONE, turn)
	return MeshFactory.store(key, st)


static func _roof(st: SurfaceTool, at: Vector3, size: Vector3, color: Color) -> void:
	var x := size.x * 0.5
	var z := size.z * 0.5
	var low := [at + Vector3(-x, 0, z), at + Vector3(x, 0, z), at + Vector3(x, 0, -z), at + Vector3(-x, 0, -z)]
	var high := [at + Vector3(-x * 0.62, size.y, 0), at + Vector3(x * 0.62, size.y, 0)]
	var inside := at + Vector3(0, size.y * 0.2, 0)
	MeshFactory.tri(st, low[0], low[1], high[1], color, inside)
	MeshFactory.tri(st, low[0], high[1], high[0], color, inside)
	MeshFactory.tri(st, low[1], low[2], high[1], color.darkened(0.12), inside)
	MeshFactory.tri(st, low[3], low[0], high[0], color.darkened(0.12), inside)
	MeshFactory.tri(st, low[2], low[3], high[0], color.darkened(0.2), inside)
	MeshFactory.tri(st, low[2], high[0], high[1], color.darkened(0.2), inside)
	MeshFactory.box(st, at, Vector3(size.x, 0.1, size.z), color.darkened(0.25))


# flat, from the front only, around its middle
static func _fan(st: SurfaceTool, points: Array[Vector2], z: float, color: Color) -> void:
	var middle := Vector2.ZERO
	for point in points:
		middle += point / points.size()
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		MeshFactory.tri(st, Vector3(middle.x, middle.y, z), Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), color, Vector3(0, 0, -9))


static func _scaled(points: Array[Vector2], by: float) -> Array[Vector2]:
	var list: Array[Vector2] = []
	for point in points:
		list.append(point * by)
	return list


static func _quad(st: SurfaceTool, a: Vector2, b: Vector2, c: Vector2, d: Vector2, z: float, color: Color) -> void:
	MeshFactory.tri(st, Vector3(a.x, a.y, z), Vector3(b.x, b.y, z), Vector3(c.x, c.y, z), color, Vector3(0, 0, -9))
	MeshFactory.tri(st, Vector3(a.x, a.y, z), Vector3(c.x, c.y, z), Vector3(d.x, d.y, z), color, Vector3(0, 0, -9))


static func _plate(st: SurfaceTool, at: Vector2, size: Vector2, z: float, color: Color) -> void:
	var half := size * 0.5
	_quad(st, at - half, at + Vector2(half.x, -half.y), at + half, at + Vector2(-half.x, half.y), z, color)
