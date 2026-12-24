class_name MarbleFactory
extends RefCounted

# marbles, the way they roll on and what floats beside it

enum Scene { GARDEN, GROVE, TOWER, TANK, CRYSTAL, ICICLE, GEAR, CHIMNEY, HOUSE, MOON }

const GLASS := Color("3f86c8")
const SWIRL := Color("f2ead2")
const LITTLE: Array[Color] = [Color("e0b23c"), Color("d5553f"), Color("56a862"), Color("9a62b8")]
const IRON := Color("33363d")
const BRASS := Color("d9a93a")
const WARN := Color("d8603a")
const THICK := 0.42
const RIM := 0.26
const POST := 13.0


# a ball of flat panels, the swirl shows that it turns
static func orb(key: String, radius: float, sides: int, rings: int, glass: Color, swirl: Color) -> ArrayMesh:
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for r in rings:
		for i in sides:
			var points: Array[Vector3] = []
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var down := PI * (r + corner.y) / rings
				var round := TAU * (i + corner.x) / sides
				points.append(Vector3(sin(down) * cos(round), cos(down), sin(down) * sin(round)) * radius)
			var tone := swirl if (i + r) % (sides / 2) < 1 or r == 0 else glass.darkened(0.12 * (r % 2))
			if r < rings - 1:
				MeshFactory.tri(st, points[0], points[2], points[3], tone, Vector3.ZERO)
			if r > 0:
				MeshFactory.tri(st, points[0], points[1], points[2], tone, Vector3.ZERO)
	return MeshFactory.store(key, st)


static func marble() -> ArrayMesh:
	return orb("marble", Marble.RADIUS, 10, 7, GLASS, SWIRL)


static func little(look: int) -> ArrayMesh:
	return orb("marble_little_%d" % look, Marble.SMALL, 6, 4, LITTLE[look], LITTLE[look].lightened(0.5))


# one piece of the way. its origin is the middle of its back end, it goes on towards -z.
# paint(share) gives plank, plank_alt, trim and under at that share of its length
static func slab(on: Course.Slab, paint: Callable) -> ArrayMesh:
	var st := MeshFactory.begin()
	var length := on.to - on.from
	var is_mover := on.kind == Course.Kind.MOVER
	var rows := maxi(roundi(length / 1.1), 2)
	var columns := maxi(roundi(on.half * 2.0 / 1.4), 2)
	var edge := 0.13
	var spots: Array[float] = [-on.half, -on.half + edge]
	for i in range(1, columns):
		spots.append(lerpf(-on.half + edge, on.half - edge, float(i) / columns))
	spots.append_array([on.half - edge, on.half])
	var top := func(x: float, share: float) -> Vector3:
		return Vector3(x, lerpf(0.0, on.high - on.low, share) + on.tilt * x, -share * length)
	for r in rows:
		var near := float(r) / rows
		var far := float(r + 1) / rows
		var tones: Array = paint.call((near + far) * 0.5)
		for i in spots.size() - 1:
			var is_trim := i == 0 or i == spots.size() - 2
			var tone: Color = tones[2] if is_trim else tones[(r + i) % 2]
			if is_trim and is_mover:
				tone = BRASS
			if on.kind == Course.Kind.GATE and not is_trim:
				tone = tones[2] if (r + i) % 2 else tones[1]
			var a: Vector3 = top.call(spots[i], near)
			var b: Vector3 = top.call(spots[i + 1], near)
			var c: Vector3 = top.call(spots[i + 1], far)
			var d: Vector3 = top.call(spots[i], far)
			var under := (a + c) * 0.5 + Vector3.DOWN
			MeshFactory.tri(st, a, b, c, tone, under)
			MeshFactory.tri(st, a, c, d, tone, under)
	var tones: Array = paint.call(0.5)
	var side: Color = tones[3]
	var inside := Vector3(0, (on.high - on.low) * 0.5 - THICK * 0.5, -length * 0.5)
	var corners: Array[Vector3] = [top.call(-on.half, 0.0), top.call(on.half, 0.0), top.call(on.half, 1.0), top.call(-on.half, 1.0)]
	for i in 4:
		var a := corners[i]
		var b := corners[(i + 1) % 4]
		var tone := side.lightened(0.08) if i == 0 else side
		MeshFactory.tri(st, a, b, b + Vector3.DOWN * THICK, tone, inside)
		MeshFactory.tri(st, a, b + Vector3.DOWN * THICK, a + Vector3.DOWN * THICK, tone, inside)
	if on.has_rims:
		_rims(st, on, top, tones[2])
	if is_mover:
		for way: float in [-1.0, 1.0]:
			var tip := Vector3(way * (on.half - 0.3), 0.02, -length * 0.5)
			MeshFactory.tri(st, tip, tip + Vector3(-way * 0.45, 0, 0.42), tip + Vector3(-way * 0.45, 0, -0.42), BRASS, tip + Vector3.DOWN)
		# what drives it
		MeshFactory.cone(st, Vector3(0, -THICK - 0.5, -length * 0.5), 0.2, 0.5, 0.5, 6, IRON)
		MeshFactory.box(st, Vector3(0, -THICK - 0.62, -length * 0.5), Vector3(1.9, 0.06, 0.24), BRASS)
	elif on.kind != Course.Kind.POCKET and length > 2.6:
		MeshFactory.cone(st, Vector3(0, inside.y - POST, -length * 0.5), 0.16, 0.24, POST - THICK * 0.4, 5, side.darkened(0.12))
		MeshFactory.box(st, Vector3(0, inside.y - THICK * 0.9, -length * 0.5), Vector3(on.half * 1.2, 0.3, 0.5), side.darkened(0.12), Vector2.ONE)
	return st.commit()


static func _rims(st: SurfaceTool, on: Course.Slab, top: Callable, tone: Color) -> void:
	for way: float in [-1.0, 1.0]:
		var a: Vector3 = top.call(way * (on.half - 0.07), 0.0)
		var b: Vector3 = top.call(way * (on.half - 0.07), 1.0)
		_rail(st, a, b, tone)
	# a cross piece is closed where nothing goes on
	for end: Array in [[0.0, on.enter - on.x], [1.0, on.leave - on.x]]:
		for way: float in [-1.0, 1.0]:
			var from: float = end[1] + way * on.door
			var to := way * on.half
			if (to - from) * way > 0.25:
				_rail(st, top.call(from, end[0]), top.call(to, end[0]), tone)


static func _rail(st: SurfaceTool, a: Vector3, b: Vector3, tone: Color) -> void:
	var span := b - a
	MeshFactory.box(st, (a + b) * 0.5 + Vector3.UP * RIM * 0.5, Vector3(0.14, RIM, span.length()), tone, Vector2.ONE,
			Basis.looking_at(span.normalized(), Vector3.UP))


# swings from side to side, the origin is where it hangs
static func hammer(drop: float) -> ArrayMesh:
	var key := "marble_hammer_%d" % roundi(drop * 10.0)
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, -drop * 0.5, 0), Vector3(0.1, drop, 0.1), IRON)
	MeshFactory.box(st, Vector3(0, -drop, 0), Vector3(0.84, 0.62, 0.62), WARN)
	for way: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(way * 0.44, -drop, 0), Vector3(0.12, 0.74, 0.74), SWIRL)
	return MeshFactory.store(key, st)


# what the hammer hangs from
static func gallows(half: float, high: float) -> ArrayMesh:
	var key := "marble_gallows_%d_%d" % [roundi(half * 10.0), roundi(high * 10.0)]
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for way: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(way * half, high * 0.5 - 1.0, 0), Vector3(0.2, high + 2.0, 0.24), IRON)
	MeshFactory.box(st, Vector3(0, high, 0), Vector3(half * 2.0 + 0.4, 0.2, 0.3), IRON)
	MeshFactory.box(st, Vector3(0, high, 0), Vector3(0.36, 0.36, 0.4), BRASS)
	return MeshFactory.store(key, st)


# the arm reaches this far to both sides
static func spinner(reach: float) -> ArrayMesh:
	var key := "marble_spinner"
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.cone(st, Vector3.ZERO, 0.36, 0.26, 0.62, 7, BRASS)
	for i in 6:
		var x := (i - 2.5) * reach / 3.0
		MeshFactory.box(st, Vector3(x, 0.36, 0), Vector3(reach / 3.0, 0.32, 0.34), WARN if i % 2 else SWIRL)
	return MeshFactory.store(key, st)


# two posts and a beam over the way, the bell hangs in the middle
static func gate() -> ArrayMesh:
	var mesh := MeshFactory.cached("marble_gate")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var half := Course.GATE_HALF + 0.05
	for way: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(way * half, 1.2, 0), Vector3(0.26, 3.2, 0.3), WARN)
		MeshFactory.box(st, Vector3(way * half, 0.5, 0), Vector3(0.28, 0.34, 0.32), SWIRL)
		MeshFactory.box(st, Vector3(way * half, 1.5, 0), Vector3(0.28, 0.34, 0.32), SWIRL)
	MeshFactory.box(st, Vector3(0, 2.8, 0), Vector3(half * 2.0 + 0.7, 0.3, 0.36), BRASS)
	for i in 6:
		var x := (i - 2.5) * 0.66
		MeshFactory.tri(st, Vector3(x - 0.3, 2.66, 0.2), Vector3(x + 0.3, 2.66, 0.2), Vector3(x, 2.24, 0.2), WARN if i % 2 else SWIRL, Vector3(x, 2.5, -1))
	return MeshFactory.store("marble_gate", st)


# hangs down from its origin
static func bell() -> ArrayMesh:
	var mesh := MeshFactory.cached("marble_bell")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.cone(st, Vector3(0, -0.86, 0), 0.46, 0.34, 0.2, 8, BRASS.darkened(0.15))
	MeshFactory.cone(st, Vector3(0, -0.66, 0), 0.34, 0.16, 0.5, 8, BRASS)
	MeshFactory.box(st, Vector3(0, -0.08, 0), Vector3(0.08, 0.24, 0.08), IRON)
	MeshFactory.box(st, Vector3(0, -0.92, 0), Vector3(0.16, 0.16, 0.16), IRON)
	return MeshFactory.store("marble_bell", st)


static func cloud() -> ArrayMesh:
	var mesh := MeshFactory.cached("marble_cloud")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	# drawn without light, so the shade is painted on
	for lump: Array in [[Vector3.ZERO, 1.0], [Vector3(1.1, -0.1, 0.2), 0.72], [Vector3(-1.05, -0.12, -0.1), 0.66]]:
		var big: float = lump[1]
		MeshFactory.cone(st, lump[0], big, big * 0.9, big * 0.3, 8, Color(0.86, 0.87, 0.9))
		MeshFactory.cone(st, lump[0] + Vector3.UP * big * 0.3, big * 0.9, big * 0.55, big * 0.3, 8, Color(0.94, 0.95, 0.97))
		MeshFactory.cone(st, lump[0] + Vector3.UP * big * 0.6, big * 0.55, big * 0.5, 0.02, 8, Color.WHITE)
	return MeshFactory.store("marble_cloud", st)


static func scene(kind: Scene) -> ArrayMesh:
	var key := "marble_scene_%d" % kind
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	match kind:
		Scene.GARDEN:
			_island(st, 2.2, Color("5f7a3e"))
			MeshFactory.cone(st, Vector3(-0.5, 0, 0), 0.2, 0.14, 1.0, 5, Color("5e4730"))
			MeshFactory.cone(st, Vector3(-0.5, 0.8, 0), 0.9, 0.7, 0.8, 6, Color("4f7040"))
			MeshFactory.cone(st, Vector3(-0.5, 1.6, 0), 0.7, 0.2, 0.5, 6, Color("5b7d48"))
			for i in 4:
				MeshFactory.box(st, Vector3(0.5 + (i % 2) * 0.6, 0.14, -0.5 + i * 0.4), Vector3(0.24, 0.28, 0.24), [Color("b0604c"), Color("c2a24e")][i % 2])
		Scene.GROVE:
			_island(st, 1.8, Color("587040"))
			for i in 3:
				var at := Vector3([-0.8, 0.5, 0.1][i], 0, [0.2, -0.6, 0.7][i])
				var tall: float = [1.0, 1.25, 0.8][i]
				MeshFactory.cone(st, at, 0.62 * tall, 0.36 * tall, 0.9 * tall, 5, Color("41603a"))
				MeshFactory.cone(st, at + Vector3.UP * 0.8 * tall, 0.46 * tall, 0.0, 1.1 * tall, 5, Color("4c6c42"))
		Scene.TOWER:
			MeshFactory.box(st, Vector3(0, -7.0, 0), Vector3(3.0, 14.0, 3.0), Color("8a6a5c"))
			MeshFactory.box(st, Vector3(0, 0.1, 0), Vector3(3.3, 0.3, 3.3), Color("6c544c"))
			for y in 3:
				for x in 3:
					_pane(st, Vector3((x - 1) * 0.9, -1.4 - y * 1.7, 1.52), Vector2(0.5, 0.9), Color("cfa75e") if (x + y) % 3 == 0 else Color("4b4650"))
			MeshFactory.box(st, Vector3(0.7, 0.7, -0.5), Vector3(0.7, 1.1, 0.7), Color("7a5a50"))
		Scene.TANK:
			MeshFactory.box(st, Vector3(0, -7.6, 0), Vector3(2.4, 14.0, 2.4), Color("76707a"))
			for x: float in [-0.6, 0.6]:
				for z: float in [-0.6, 0.6]:
					MeshFactory.box(st, Vector3(x, -0.2, z), Vector3(0.12, 0.9, 0.12), IRON)
			MeshFactory.cone(st, Vector3(0, 0.2, 0), 0.95, 0.95, 1.2, 8, Color("8c6a48"))
			MeshFactory.cone(st, Vector3(0, 1.4, 0), 1.05, 0.0, 0.6, 8, Color("6a4c44"))
		Scene.CRYSTAL:
			_island(st, 1.7, Color("87a2b0"))
			for i in 5:
				var lean := Basis.from_euler(Vector3([0.0, 0.4, -0.35, 0.1, -0.2][i], 0, [0.05, -0.35, 0.3, 0.5, -0.5][i]))
				var tall: float = [2.8, 1.7, 1.9, 1.3, 1.5][i]
				MeshFactory.box(st, lean * Vector3(0, tall * 0.5, 0), Vector3(0.5, tall, 0.5), [Color("a3bcc8"), Color("8fb0c0"), Color("7d9fb4")][i % 3], Vector2(0.25, 0.25), lean)
		Scene.ICICLE:
			for i in 4:
				var at := Vector3([0.0, 0.9, -0.8, 0.2][i], 6.0, [0.0, 0.4, 0.3, -0.8][i])
				var long: float = [5.4, 3.6, 4.2, 3.0][i]
				MeshFactory.cone(st, at + Vector3.DOWN * long, 0.02, 0.5, long, 5, [Color("8fb0c0"), Color("a3bcc8")][i % 2])
			MeshFactory.cone(st, Vector3(0, 6.0, 0), 1.7, 2.2, 0.8, 6, Color("6d8898"))
		Scene.GEAR:
			_gear(st)
		Scene.CHIMNEY:
			MeshFactory.cone(st, Vector3(0, -12.0, 0), 1.2, 0.8, 13.2, 7, Color("8a5a48"))
			MeshFactory.cone(st, Vector3(0, 0.3, 0), 0.92, 0.92, 0.3, 7, Color("c2b08a"))
			MeshFactory.cone(st, Vector3(0, 1.2, 0), 0.98, 0.98, 0.26, 7, Color("6b463a"))
			MeshFactory.cone(st, Vector3(1.4, -12.0, 0.5), 0.6, 0.5, 11.6, 6, Color("6f6a62"))
		Scene.HOUSE:
			_island(st, 1.9, Color("56608a"))
			MeshFactory.box(st, Vector3(0, 0.6, 0), Vector3(1.7, 1.2, 1.4), Color("7a7296"))
			MeshFactory.box(st, Vector3(0, 1.62, 0), Vector3(2.0, 0.9, 1.7), Color("4a4672"), Vector2(1.0, 0.05))
			for x: float in [-0.45, 0.45]:
				_pane(st, Vector3(x, 0.66, 0.71), Vector2(0.4, 0.44), Color("d8b860"))
			MeshFactory.box(st, Vector3(0.55, 2.0, 0), Vector3(0.26, 0.7, 0.26), Color("5c567e"))
		Scene.MOON:
			# a paper moon, two sides
			for i in 9:
				var a := lerpf(-1.9, 1.9, i / 9.0)
				var b := lerpf(-1.9, 1.9, (i + 1) / 9.0)
				var outer := [Vector3(-cos(a), sin(a), 0) * 1.8, Vector3(-cos(b), sin(b), 0) * 1.8]
				var inner := [Vector3(0.7 - cos(a) * 1.5, sin(a) * 1.55, 0), Vector3(0.7 - cos(b) * 1.5, sin(b) * 1.55, 0)]
				var back := (outer[0] as Vector3) + Vector3.FORWARD * 5.0
				MeshFactory.tri(st, outer[0], outer[1], inner[1], Color("c9bd8c"), back)
				MeshFactory.tri(st, outer[0], inner[1], inner[0], Color("c9bd8c"), back)
			MeshFactory.box(st, Vector3(-0.4, 4.0, 0), Vector3(0.04, 4.6, 0.04), Color("8b88a8"))
	return MeshFactory.store(key, st)


static func _island(st: SurfaceTool, radius: float, grass: Color) -> void:
	MeshFactory.cone(st, Vector3(0, -0.3, 0), radius, radius * 0.94, 0.3, 7, grass)
	MeshFactory.cone(st, Vector3(0, -2.4, 0), 0.2, radius * 0.9, 2.1, 6, Color("6d5a46").lerp(grass, 0.25))


# stands upright, turned by the game
static func _gear(st: SurfaceTool) -> void:
	var steel := Color("8b7a52")
	for i in 8:
		var turned := Basis(Vector3.BACK, TAU * i / 8.0)
		MeshFactory.box(st, turned * Vector3(0, 1.95, 0), Vector3(0.62, 0.6, 0.5), steel.darkened(0.12), Vector2(0.7, 1.0), turned)
		MeshFactory.box(st, turned * Vector3(0, 1.45, 0), Vector3(1.3, 0.5, 0.42), steel, Vector2.ONE, turned)
	for i in 3:
		var turned := Basis(Vector3.BACK, PI * i / 3.0)
		MeshFactory.box(st, Vector3.ZERO, Vector3(0.36, 2.6, 0.3), steel.darkened(0.2), Vector2.ONE, turned)


# upright, facing the camera
static func _pane(st: SurfaceTool, center: Vector3, size: Vector2, color: Color) -> void:
	var x := Vector3(size.x * 0.5, 0, 0)
	var y := Vector3(0, size.y * 0.5, 0)
	MeshFactory.tri(st, center - x - y, center + x - y, center + x + y, color, center + Vector3.FORWARD)
	MeshFactory.tri(st, center - x - y, center + x + y, center - x + y, color, center + Vector3.FORWARD)
