class_name MeshFactory
extends RefCounted

enum Kind { PLAYER, GRUNT, STRAFER, RUSHER, BURST, ARMORED, COMMANDER }
enum Prop {
	PINE, ROCK, BUSH, SANDBAGS, HEDGEHOG, SIGNPOST, CRATER, OAK, DEAD_TREE, STUMP, COTTAGE, FENCE, HAY,
	SNOW_PINE, SNOW_ROCK, CABIN, TRACKS, REEDS, LILIES, RAIL, DECK_JOINT, TOWER, SHOP, RUIN, LAMP, RUBBLE,
	ROAD_LINE, PALM, BOAT, CACTUS, MESA, SANDSTONE, COLUMN,
	HARBOR_CRANE, CONTAINERS, LIGHTHOUSE, ICEBERG, BUOY, TRAWLER, WINDMILL,
}

const TEXELS_PER_UNIT := 14.0
const UV_SCALE := TEXELS_PER_UNIT / MaterialFactory.GRAIN_SIZE
const BOX_FACES := [[0, 2, 6, 4], [1, 3, 7, 5], [0, 1, 5, 4], [2, 3, 7, 6], [0, 1, 3, 2], [4, 5, 7, 6]]

const UNIFORMS := {
	Kind.PLAYER: [Color("3d86c6"), Color("245078"), Color("7fd0f0")],
	Kind.GRUNT: [Color("b04a3a"), Color("6e2b24"), Color("d06a50")],
	Kind.STRAFER: [Color("d0922c"), Color("7d5416"), Color("f0bd58")],
	Kind.RUSHER: [Color("ddd2b0"), Color("8f2f2a"), Color("e8402c")],
	Kind.BURST: [Color("8a56b4"), Color("4c2d68"), Color("b98ade")],
	Kind.ARMORED: [Color("6f7c8a"), Color("3e4852"), Color("a4b2c0")],
	Kind.COMMANDER: [Color("2c2c38"), Color("8c1f28"), Color("e8b83a")],
}
const SKIN := Color("d8a47c")
const GUN := Color("22241f")

static var _cache: Dictionary = {}


static func clear() -> void:
	_cache.clear()


# frees cartridge-specific procedural meshes between game swaps so RAM stays flat on 2GB phones
# while keeping Home shelf, shared props, and core primitive meshes warm for fast game swaps
static func trim_for_cartridge() -> void:
	if _cache.size() <= 140:
		return
	var keep: Dictionary = {}
	for key: String in _cache:
		if key.begins_with("cartridge_") or key.begins_with("cabinet_") or key.begins_with("prop_") \
				or key.begins_with("cube_") or key.begins_with("disc_") \
				or key == "padlock" or key == "toy_stand" or key == "letter_blocks" or key == "laser":
			keep[key] = _cache[key]
	_cache = keep


# for models that live with their game. null means: build it and store() it
static func cached(key: String) -> ArrayMesh:
	return _cache.get(key)


static func accent(kind: Kind) -> Color:
	return UNIFORMS[kind][2]


# cloth instead of accent, some accents look like an enemy bullet
static func debris(kind: Kind) -> Color:
	return UNIFORMS[kind][0]


# origin at the hip, facing -z
static func infantry_upper(kind: Kind) -> ArrayMesh:
	var key := "upper_%d" % kind
	if _cache.has(key):
		return _cache[key]
	var st := begin()
	var cloth: Color = UNIFORMS[kind][0]
	var gear: Color = UNIFORMS[kind][1]
	var helm: Color = UNIFORMS[kind][2]

	box(st, Vector3(0, 0.28, 0), Vector3(0.5, 0.56, 0.3), cloth, Vector2(1.1, 1.0))
	box(st, Vector3(0, 0.26, -0.01), Vector3(0.54, 0.28, 0.38), gear)
	box(st, Vector3(0, 0.68, 0), Vector3(0.24, 0.24, 0.26), SKIN)

	if kind == Kind.COMMANDER:
		box(st, Vector3(0, 0.86, 0), Vector3(0.42, 0.16, 0.44), cloth, Vector2(1.25, 1.25))
		box(st, Vector3(0, 0.79, -0.24), Vector3(0.34, 0.05, 0.16), helm)
		box(st, Vector3(0, 0.965, 0), Vector3(0.2, 0.05, 0.2), gear)
		for side: float in [-1.0, 1.0]:
			box(st, Vector3(side * 0.31, 0.58, 0), Vector3(0.2, 0.07, 0.28), helm)
		box(st, Vector3(0, 0.12, 0.24), Vector3(0.56, 0.85, 0.06), gear, Vector2(0.8, 1.0))
	elif kind == Kind.RUSHER:
		box(st, Vector3(0, 0.8, 0), Vector3(0.29, 0.1, 0.31), helm)
		box(st, Vector3(0, 0.88, 0), Vector3(0.25, 0.08, 0.27), Color("4a3a2a"), Vector2(0.7, 0.7))
	elif kind == Kind.STRAFER:
		cone(st, Vector3(0, 0.76, 0), 0.46, 0.4, 0.06, 6, helm.darkened(0.2))
		box(st, Vector3(0, 0.9, 0), Vector3(0.34, 0.18, 0.36), helm, Vector2(0.7, 0.8))
	else:
		box(st, Vector3(0, 0.78, 0), Vector3(0.44, 0.07, 0.48), helm.darkened(0.2))
		box(st, Vector3(0, 0.88, 0), Vector3(0.38, 0.17, 0.42), helm, Vector2(0.6, 0.6))

	if kind == Kind.RUSHER:
		limb(st, Vector3(0.3, 0.46, 0), Vector3(0.26, 0.5, -0.5), 0.14, cloth)
		limb(st, Vector3(-0.3, 0.46, 0), Vector3(-0.26, 0.5, -0.5), 0.14, cloth)
		box(st, Vector3(0, 0.5, -0.6), Vector3(0.6, 0.14, 0.14), GUN)
		box(st, Vector3(0, 0.5, -0.76), Vector3(0.08, 0.08, 0.24), helm)
	else:
		limb(st, Vector3(0.3, 0.46, 0), Vector3(0.1, 0.26, -0.3), 0.15, cloth)
		limb(st, Vector3(-0.3, 0.46, 0), Vector3(0.0, 0.26, -0.55), 0.15, cloth)
		box(st, Vector3(0.04, 0.3, -0.5), Vector3(0.09, 0.12, 0.8), GUN)
		box(st, Vector3(0.04, 0.32, -0.98), Vector3(0.05, 0.05, 0.22), GUN)
		box(st, Vector3(0.04, 0.18, -0.52), Vector3(0.07, 0.2, 0.12), GUN)

	if kind == Kind.PLAYER:
		box(st, Vector3(0, 0.34, 0.26), Vector3(0.38, 0.4, 0.2), Color("8a7446"))
		box(st, Vector3(0, 0.59, 0.26), Vector3(0.44, 0.12, 0.14), Color("b39a62"))
	elif kind == Kind.BURST:
		box(st, Vector3(0.04, 0.32, -0.62), Vector3(0.17, 0.17, 0.9), GUN)
		box(st, Vector3(-0.16, 0.28, -0.55), Vector3(0.26, 0.24, 0.24), helm)
		for side: float in [-1.0, 1.0]:
			box(st, Vector3(side * 0.24, 0.3, 0.27), Vector3(0.3, 0.44, 0.24), gear)
			box(st, Vector3(side * 0.24, 0.54, 0.27), Vector3(0.24, 0.05, 0.18), helm)
	elif kind == Kind.ARMORED:
		box(st, Vector3(-0.26, 0.2, -0.42), Vector3(0.5, 0.86, 0.07), helm)
		box(st, Vector3(-0.26, 0.3, -0.47), Vector3(0.3, 0.1, 0.04), GUN)
	return store(key, st)


# origin at the hip joint
static func infantry_leg(kind: Kind) -> ArrayMesh:
	var key := "leg_%d" % kind
	if _cache.has(key):
		return _cache[key]
	var st := begin()
	var cloth: Color = UNIFORMS[kind][0]
	box(st, Vector3(0, -0.24, 0), Vector3(0.18, 0.5, 0.2), cloth.darkened(0.25), Vector2(1.2, 1.2))
	box(st, Vector3(0, -0.54, -0.05), Vector3(0.21, 0.15, 0.36), GUN)
	return store(key, st)


# long axis on z
static func bullet(from_player: bool) -> ArrayMesh:
	var key := "bullet_%s" % from_player
	if _cache.has(key):
		return _cache[key]
	var st := begin()
	if from_player:
		box(st, Vector3.ZERO, Vector3(0.1, 0.1, 0.62), Color("ffe640"))
		box(st, Vector3(0, 0.03, -0.14), Vector3(0.06, 0.1, 0.36), Color("fffbd0"))
	else:
		box(st, Vector3.ZERO, Vector3(0.24, 0.18, 0.44), Color("ff3a1a"))
		box(st, Vector3(0, 0.06, -0.02), Vector3(0.12, 0.16, 0.26), Color("ffd27a"))
	return store(key, st)


static func cube(size: float) -> ArrayMesh:
	var key := "cube_%.3f" % size
	if _cache.has(key):
		return _cache[key]
	var st := begin()
	box(st, Vector3.ZERO, Vector3.ONE * size, Color.WHITE)
	return store(key, st)


# unit length from the origin towards -z
static func laser() -> ArrayMesh:
	if _cache.has("laser"):
		return _cache["laser"]
	var st := begin()
	box(st, Vector3(0, 0, -0.5), Vector3(0.05, 0.05, 1.0), Color.WHITE)
	return store("laser", st)


static func disc(radius: float) -> ArrayMesh:
	var key := "disc_%.2f" % radius
	if _cache.has(key):
		return _cache[key]
	var st := begin()
	for i in 8:
		var a := TAU * i / 8.0
		var b := TAU * (i + 1) / 8.0
		tri(st, Vector3.ZERO, Vector3(cos(a), 0, sin(a)) * radius,
				Vector3(cos(b), 0, sin(b)) * radius, Color.WHITE, Vector3.DOWN)
	return store(key, st)


# tall ones only show their roof and the side facing the camera
static func prop(kind: Prop) -> ArrayMesh:
	var key := "prop_%d" % kind
	if _cache.has(key):
		return _cache[key]
	var st := begin()
	match kind:
		Prop.PINE:
			_pine(st, Color("3b4f2a"), Color("4a6133"))
		Prop.SNOW_PINE:
			_pine(st, Color("36493a"), Color("a9afb4"))
		Prop.ROCK:
			_boulders(st, Color("6c6a60"), Color("5a584f"))
		Prop.SNOW_ROCK:
			_boulders(st, Color("a3a9ae"), Color("6a7079"))
		Prop.SANDSTONE:
			_boulders(st, Color("94744e"), Color("7f6243"))
		Prop.RUBBLE:
			_boulders(st, Color("77736b"), Color("625e58"))
			box(st, Vector3(-0.42, 0.08, 0.16), Vector3(0.36, 0.16, 0.24), Color("7d5a49"), Vector2.ONE, Basis(Vector3.UP, 0.5))
			box(st, Vector3(0.1, 0.07, 0.5), Vector3(0.3, 0.14, 0.2), Color("6d6a64"), Vector2.ONE, Basis(Vector3.UP, -0.7))
		Prop.BUSH:
			cone(st, Vector3.ZERO, 0.46, 0.3, 0.3, 6, Color("48592e"))
			cone(st, Vector3(0.3, 0, 0.26), 0.32, 0.14, 0.26, 6, Color("566a37"))
		Prop.SANDBAGS:
			for i in 3:
				box(st, Vector3((i - 1) * 0.46, 0.12, 0), Vector3(0.44, 0.24, 0.3), Color("8b7c55"), Vector2(0.85, 0.8))
			for i in 2:
				box(st, Vector3((i - 0.5) * 0.46, 0.34, 0), Vector3(0.42, 0.22, 0.28), Color("9a8a62"), Vector2(0.85, 0.8))
		Prop.HEDGEHOG:
			for tilt: float in [-0.8, 0.8]:
				box(st, Vector3(0, 0.36, 0), Vector3(0.12, 1.0, 0.12), Color("5c4a35"), Vector2.ONE,
						Basis(Vector3.BACK, tilt))
			box(st, Vector3(0, 0.36, 0), Vector3(0.12, 0.12, 1.1), Color("4b3b2a"))
		Prop.SIGNPOST:
			box(st, Vector3(0, 0.6, 0), Vector3(0.13, 1.2, 0.13), Color("5a4732"))
			box(st, Vector3(0, 1.05, 0), Vector3(0.7, 0.1, 0.09), Color("6b563d"))
		Prop.CRATER:
			_crater(st)
		Prop.OAK:
			cone(st, Vector3.ZERO, 0.15, 0.12, 0.7, 5, Color("4b3826"))
			cone(st, Vector3(0, 0.55, 0), 0.62, 0.98, 0.5, 6, Color("3a4c26"))
			cone(st, Vector3(0, 1.05, 0), 0.98, 0.35, 0.65, 6, Color("4d6430"))
		Prop.DEAD_TREE:
			cone(st, Vector3.ZERO, 0.17, 0.08, 1.5, 5, Color("4f4436"))
			limb(st, Vector3(0, 0.9, 0), Vector3(0.6, 1.45, 0.1), 0.08, Color("5a4e3e"))
			limb(st, Vector3(0, 1.1, 0), Vector3(-0.5, 1.6, 0.25), 0.07, Color("5a4e3e"))
			limb(st, Vector3(0, 0.7, 0), Vector3(-0.1, 1.1, -0.55), 0.07, Color("463c30"))
		Prop.STUMP:
			cone(st, Vector3.ZERO, 0.26, 0.2, 0.3, 6, Color("5b4833"))
			box(st, Vector3(0.55, 0.13, 0.3), Vector3(0.26, 0.24, 1.2), Color("4d3d2b"), Vector2(0.7, 1.0), Basis(Vector3.UP, 0.4))
		Prop.COTTAGE:
			_house(st, Color("8f8168"), Color("74493a"), Color("4a3a2c"))
		Prop.CABIN:
			_house(st, Color("5e4a37"), Color("98a4b1"), Color("3c3026"))
		Prop.FENCE:
			for i in 3:
				box(st, Vector3(0, 0.3, i - 1.0), Vector3(0.1, 0.6, 0.1), Color("6b573d"))
			box(st, Vector3(0, 0.46, 0), Vector3(0.06, 0.09, 2.4), Color("7a6448"))
			box(st, Vector3(0, 0.24, 0), Vector3(0.06, 0.09, 2.4), Color("6b573d"))
		Prop.HAY:
			cone(st, Vector3.ZERO, 0.52, 0.46, 0.62, 7, Color("937b45"))
		Prop.TRACKS:
			for x: float in [-0.8, 0.8]:
				strip(st, Vector3(x, 0, 0), Vector2(0.26, 2.5), Color("63696f"))
		Prop.REEDS:
			for i in 6:
				var at := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * (0.12 + i * 0.05)
				cone(st, at, 0.05, 0.0, 0.6 + (i % 3) * 0.16, 3, Color("6c7040") if i % 2 else Color("59633a"))
		Prop.LILIES:
			for i in 3:
				var middle := Vector3(cos(i * 2.2) * 0.42, 0.09, sin(i * 2.2) * 0.42)
				for k in 5:
					tri(st, middle, middle + Vector3(cos(k), 0, sin(k)) * 0.24,
							middle + Vector3(cos(k + 1.0), 0, sin(k + 1.0)) * 0.24, Color("566b3a"), middle + Vector3.DOWN)
		Prop.RAIL:
			box(st, Vector3(0, -0.55, 0), Vector3(0.34, 1.4, 2.5), Color("7a766e"))
			for z: float in [-0.75, 0.75]:
				box(st, Vector3(0, 0.38, z), Vector3(0.14, 0.5, 0.14), Color("585f63"))
			box(st, Vector3(0, 0.62, 0), Vector3(0.12, 0.1, 2.5), Color("6b7377"))
		Prop.DECK_JOINT:
			strip(st, Vector3.ZERO, Vector2(9.6, 0.13), Color("4b4946"))
		Prop.TOWER:
			_block(st, Vector3(2.6, 2.7, 1.9), Color("7a7064"), Color("5d5850"))
			box(st, Vector3(0.6, 2.85, -0.3), Vector3(0.5, 0.4, 0.5), Color("6b6860"))
		Prop.SHOP:
			_block(st, Vector3(2.4, 1.4, 1.9), Color("80604f"), Color("605148"))
			box(st, Vector3(0, 0.75, 1.05), Vector3(2.0, 0.08, 0.36), Color("4f6f69"))
		Prop.RUIN:
			box(st, Vector3(-1.1, 0.8, 0), Vector3(0.2, 1.6, 1.8), Color("77695c"))
			box(st, Vector3(1.1, 0.45, 0.2), Vector3(0.2, 0.9, 1.4), Color("77695c"))
			box(st, Vector3(-0.5, 0.95, -0.8), Vector3(1.0, 1.9, 0.2), Color("6b5e52"))
			box(st, Vector3(0.55, 0.35, -0.8), Vector3(1.1, 0.7, 0.2), Color("6b5e52"))
			box(st, Vector3(0.1, 0.1, 0.1), Vector3(1.9, 0.2, 1.5), Color("4c4843"))
			cone(st, Vector3(0.3, 0.1, 0.3), 0.5, 0.2, 0.35, 5, Color("6d655c"))
		Prop.LAMP:
			box(st, Vector3(0, 0.9, 0), Vector3(0.09, 1.8, 0.09), Color("3c4043"))
			box(st, Vector3(0, 1.8, 0.16), Vector3(0.09, 0.07, 0.42), Color("3c4043"))
			box(st, Vector3(0, 1.75, 0.34), Vector3(0.18, 0.09, 0.2), Color("a39a76"))
		Prop.ROAD_LINE:
			strip(st, Vector3.ZERO, Vector2(0.16, 1.3), Color("85837b"))
		Prop.PALM:
			limb(st, Vector3.ZERO, Vector3(0.12, 0.8, 0), 0.17, Color("6a5640"))
			limb(st, Vector3(0.12, 0.75, 0), Vector3(0.34, 1.6, 0), 0.13, Color("75604a"))
			for i in 6:
				var out := Vector3(cos(i * TAU / 6.0), 0, sin(i * TAU / 6.0))
				var wide := Vector3(-out.z, 0, out.x) * 0.17
				var top := Vector3(0.34, 1.65, 0)
				var bend := top + out * 0.55 + Vector3.UP * 0.12
				var tip := top + out * 1.1 - Vector3.UP * 0.25
				var leaf := Color("536b35") if i % 2 else Color("465c2e")
				tri(st, top, bend - wide, bend + wide, leaf, top + out * 0.4 + Vector3.DOWN)
				tri(st, bend - wide, tip, bend + wide, leaf, top + out * 0.8 + Vector3.DOWN)
		Prop.BOAT:
			box(st, Vector3(0, 0.14, 0), Vector3(0.7, 0.28, 1.5), Color("6a5138"), Vector2(1.25, 1.1))
			box(st, Vector3(0, 0.27, 0), Vector3(0.62, 0.06, 1.34), Color("43352a"))
			for z: float in [-0.35, 0.35]:
				box(st, Vector3(0, 0.31, z), Vector3(0.72, 0.05, 0.18), Color("7d6346"))
		Prop.CACTUS:
			cone(st, Vector3.ZERO, 0.17, 0.13, 1.2, 6, Color("4f6b3c"))
			box(st, Vector3(0.24, 0.6, 0), Vector3(0.3, 0.14, 0.14), Color("456036"))
			box(st, Vector3(0.36, 0.78, 0), Vector3(0.14, 0.42, 0.14), Color("4f6b3c"))
			box(st, Vector3(-0.22, 0.42, 0), Vector3(0.28, 0.13, 0.13), Color("456036"))
			box(st, Vector3(-0.32, 0.56, 0), Vector3(0.13, 0.32, 0.13), Color("4f6b3c"))
		Prop.MESA:
			cone(st, Vector3.ZERO, 1.15, 0.95, 0.7, 6, Color("86603f"))
			cone(st, Vector3(0.05, 0.7, 0), 0.9, 0.72, 0.6, 6, Color("9a7450"))
		Prop.HARBOR_CRANE:
			var steel := Color("8a6a3c")
			for x: float in [-0.42, 0.42]:
				box(st, Vector3(x, 1.0, 0), Vector3(0.13, 2.0, 0.5), steel, Vector2(0.8, 0.4))
			box(st, Vector3(0, 1.25, 0), Vector3(0.9, 0.1, 0.12), steel.darkened(0.2))
			box(st, Vector3(0.5, 2.05, 0), Vector3(3.0, 0.14, 0.2), steel)
			box(st, Vector3(-0.5, 2.05, 0), Vector3(0.5, 0.34, 0.36), Color("5a5f63"))
			limb(st, Vector3(0, 2.75, 0), Vector3(1.9, 2.1, 0), 0.06, steel.darkened(0.2))
			box(st, Vector3(0, 2.42, 0), Vector3(0.12, 0.7, 0.12), steel)
			box(st, Vector3(1.4, 1.65, 0), Vector3(0.04, 0.7, 0.04), Color("33383c"))
		Prop.CONTAINERS:
			for i in 5:
				var tone: Color = [Color("7a4a3c"), Color("4c6672"), Color("7d7350"), Color("54684a"), Color("6d6a64")][i]
				var spot := Vector3((i % 3 - 1) * 1.02 if i < 3 else (i - 3.5) * 1.02, 0.24 if i < 3 else 0.7, 0)
				box(st, spot, Vector3(0.96, 0.44, 0.5), tone)
		Prop.LIGHTHOUSE:
			cone(st, Vector3.ZERO, 0.75, 0.6, 0.3, 6, Color("6c6a60"))
			for i in 3:
				cone(st, Vector3(0, 0.3 + i * 0.67, 0), 0.4 - i * 0.06, 0.34 - i * 0.06, 0.67, 6,
						Color("8c4438") if i % 2 else Color("a5a294"))
			cone(st, Vector3(0, 2.3, 0), 0.32, 0.32, 0.07, 6, Color("4b4d52"))
			cone(st, Vector3(0, 2.37, 0), 0.16, 0.16, 0.24, 5, Color("a59a62"))
			cone(st, Vector3(0, 2.61, 0), 0.25, 0.0, 0.2, 6, Color("8c4438"))
		Prop.ICEBERG:
			cone(st, Vector3(0, -0.1, 0), 1.0, 0.55, 0.7, 5, Color("9ba6ac"))
			cone(st, Vector3(-0.16, 0.6, 0), 0.52, 0.12, 0.8, 5, Color("a4adb2"))
			cone(st, Vector3(0.75, -0.1, 0.3), 0.5, 0.2, 0.5, 5, Color("8d9aa2"))
		Prop.BUOY:
			cone(st, Vector3(0, -0.1, 0), 0.34, 0.3, 0.3, 6, Color("8c4438"))
			cone(st, Vector3(0, 0.2, 0), 0.18, 0.08, 0.6, 4, Color("8c4438"))
			box(st, Vector3(0, 0.88, 0), Vector3(0.14, 0.14, 0.14), Color("a59a62"))
		Prop.TRAWLER:
			box(st, Vector3(0, 0.16, 0), Vector3(2.0, 0.5, 0.7), Color("5a4a44"), Vector2(1.18, 1.15))
			box(st, Vector3(0, 0.42, 0), Vector3(2.3, 0.06, 0.78), Color("7d7360"))
			box(st, Vector3(-0.45, 0.78, 0), Vector3(0.66, 0.68, 0.5), Color("a09c8c"))
			box(st, Vector3(-0.45, 0.92, 0.26), Vector3(0.5, 0.16, 0.02), Color("33383c"))
			box(st, Vector3(-0.45, 1.16, 0), Vector3(0.78, 0.08, 0.6), Color("6b4a3f"))
			box(st, Vector3(0.5, 1.0, 0), Vector3(0.07, 1.2, 0.07), Color("4b3826"))
			limb(st, Vector3(0.5, 1.5, 0), Vector3(1.15, 0.6, 0), 0.05, Color("4b3826"))
		Prop.WINDMILL:
			cone(st, Vector3.ZERO, 0.8, 0.5, 1.9, 6, Color("8f8168"))
			cone(st, Vector3(0, 1.9, 0), 0.62, 0.0, 0.6, 6, Color("74493a"))
			box(st, Vector3(0, 0.34, 0.72), Vector3(0.34, 0.68, 0.1), Color("4a3a2c"))
			for i in 4:
				var turned := Basis(Vector3.BACK, 0.4 + i * PI * 0.5)
				box(st, Vector3(0, 1.8, 0.72) + turned * Vector3(0, 0.75, 0), Vector3(0.3, 1.2, 0.04), Color("a59a80"), Vector2.ONE, turned)
		_:
			box(st, Vector3(0, 0.12, 0), Vector3(0.62, 0.24, 0.62), Color("9a8764"))
			cone(st, Vector3(0, 0.24, 0), 0.22, 0.19, 1.1, 7, Color("a5926d"))
			box(st, Vector3(0.75, 0.16, 0.3), Vector3(0.36, 0.34, 0.8), Color("8d7a59"), Vector2(0.8, 1.0), Basis(Vector3.UP, 0.6))
	return store(key, st)


static func _pine(st: SurfaceTool, low: Color, high: Color) -> void:
	cone(st, Vector3.ZERO, 0.14, 0.12, 0.6, 5, Color("4b3826"))
	cone(st, Vector3(0, 0.45, 0), 0.85, 0.3, 0.75, 6, low)
	cone(st, Vector3(0, 1.05, 0), 0.62, 0.0, 0.95, 6, high)


static func _boulders(st: SurfaceTool, big: Color, small: Color) -> void:
	cone(st, Vector3.ZERO, 0.5, 0.28, 0.42, 5, big)
	cone(st, Vector3(0.42, 0, 0.2), 0.26, 0.12, 0.24, 5, small)


static func _house(st: SurfaceTool, wall: Color, roof: Color, trim: Color) -> void:
	box(st, Vector3(0, 0.55, 0), Vector3(2.0, 1.1, 1.5), wall)
	box(st, Vector3(0.62, 1.55, -0.25), Vector3(0.24, 0.7, 0.24), Color("6d645a"))
	_window(st, Vector3(0, 0.42, 0.76), Vector2(0.36, 0.84), trim)
	for x: float in [-0.62, 0.62]:
		_window(st, Vector3(x, 0.6, 0.76), Vector2(0.34, 0.34), trim)
	var eave := [Vector3(-1.15, 1.02, 0.95), Vector3(1.15, 1.02, 0.95), Vector3(1.15, 1.02, -0.95), Vector3(-1.15, 1.02, -0.95)]
	var ridge := [Vector3(-1.15, 1.72, 0), Vector3(1.15, 1.72, 0)]
	var inside := Vector3(0, 1.1, 0)
	tri(st, eave[0], eave[1], ridge[1], roof, inside)
	tri(st, eave[0], ridge[1], ridge[0], roof, inside)
	tri(st, eave[3], eave[2], ridge[1], roof.darkened(0.12), inside)
	tri(st, eave[3], ridge[1], ridge[0], roof.darkened(0.12), inside)
	tri(st, eave[0], eave[3], ridge[0], wall, inside)
	tri(st, eave[1], eave[2], ridge[1], wall, inside)


static func _block(st: SurfaceTool, size: Vector3, wall: Color, roof: Color) -> void:
	box(st, Vector3(0, size.y * 0.5, 0), size, wall)
	box(st, Vector3(0, size.y + 0.05, 0), Vector3(size.x + 0.08, 0.14, size.z + 0.08), wall.lightened(0.08))
	box(st, Vector3(0, size.y + 0.09, 0), Vector3(size.x - 0.24, 0.1, size.z - 0.24), roof)
	for floor_y: float in range(0, int(size.y / 0.85)):
		for i in 3:
			_window(st, Vector3((i - 1) * size.x * 0.29, 0.5 + floor_y * 0.82, size.z * 0.5 + 0.01), Vector2(0.4, 0.44), Color("33383c"))


static func _crater(st: SurfaceTool) -> void:
	for i in 9:
		var a := TAU * i / 9.0
		var b := TAU * (i + 1) / 9.0
		var dir_a := Vector3(cos(a), 0, sin(a)) * (0.95 if i % 2 else 1.1)
		var dir_b := Vector3(cos(b), 0, sin(b)) * (0.95 if (i + 1) % 9 % 2 else 1.1)
		var lift := Vector3.UP * 0.01
		tri(st, Vector3.ZERO, dir_a * 0.62, dir_b * 0.62, Color("3f382e"), Vector3.DOWN)
		tri(st, dir_a * 0.62, dir_a - lift, dir_b - lift, Color("574d3f"), Vector3.DOWN)
		tri(st, dir_a * 0.62, dir_b - lift, dir_b * 0.62, Color("574d3f"), Vector3.DOWN)


# flat on the ground
static func strip(st: SurfaceTool, center: Vector3, size: Vector2, color: Color) -> void:
	var x := Vector3(size.x * 0.5, 0, 0)
	var z := Vector3(0, 0, size.y * 0.5)
	tri(st, center - x - z, center + x - z, center + x + z, color, center + Vector3.DOWN)
	tri(st, center - x - z, center + x + z, center - x + z, color, center + Vector3.DOWN)


# upright, facing the camera
static func _window(st: SurfaceTool, center: Vector3, size: Vector2, color: Color) -> void:
	var x := Vector3(size.x * 0.5, 0, 0)
	var y := Vector3(0, size.y * 0.5, 0)
	tri(st, center - x - y, center + x - y, center + x + y, color, center + Vector3.FORWARD)
	tri(st, center - x - y, center + x + y, center - x + y, color, center + Vector3.FORWARD)


static func begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func store(key: String, st: SurfaceTool) -> ArrayMesh:
	var mesh := st.commit()
	_cache[key] = mesh
	return mesh


# used by TerrainPatch too. winding is picked so the face points away from `inside`
static func tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, color: Color, inside: Vector3) -> void:
	var normal := (c - a).cross(b - a)
	if normal.dot((a + b + c) * (1.0 / 3.0) - inside) < 0.0:
		var swap := b
		b = c
		c = swap
		normal = -normal
	normal = normal.normalized()
	var axis := normal.abs().max_axis_index()
	st.set_color(color)
	st.set_normal(normal)
	if axis == Vector3.AXIS_X:
		st.set_uv(Vector2(a.z, a.y) * UV_SCALE)
		st.add_vertex(a)
		st.set_uv(Vector2(b.z, b.y) * UV_SCALE)
		st.add_vertex(b)
		st.set_uv(Vector2(c.z, c.y) * UV_SCALE)
		st.add_vertex(c)
	elif axis == Vector3.AXIS_Z:
		st.set_uv(Vector2(a.x, a.y) * UV_SCALE)
		st.add_vertex(a)
		st.set_uv(Vector2(b.x, b.y) * UV_SCALE)
		st.add_vertex(b)
		st.set_uv(Vector2(c.x, c.y) * UV_SCALE)
		st.add_vertex(c)
	else:
		st.set_uv(Vector2(a.x, a.z) * UV_SCALE)
		st.add_vertex(a)
		st.set_uv(Vector2(b.x, b.z) * UV_SCALE)
		st.add_vertex(b)
		st.set_uv(Vector2(c.x, c.z) * UV_SCALE)
		st.add_vertex(c)


static func box(st: SurfaceTool, center: Vector3, size: Vector3, color: Color,
		top_scale := Vector2.ONE, basis := Basis.IDENTITY) -> void:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var tx := hx * top_scale.x
	var tz := hz * top_scale.y
	var p0 := center + basis * Vector3(-hx, -hy, -hz)
	var p1 := center + basis * Vector3(hx, -hy, -hz)
	var p2 := center + basis * Vector3(-tx, hy, -tz)
	var p3 := center + basis * Vector3(tx, hy, -tz)
	var p4 := center + basis * Vector3(-hx, -hy, hz)
	var p5 := center + basis * Vector3(hx, -hy, hz)
	var p6 := center + basis * Vector3(-tx, hy, tz)
	var p7 := center + basis * Vector3(tx, hy, tz)
	tri(st, p0, p2, p6, color, center)
	tri(st, p0, p6, p4, color, center)
	tri(st, p1, p3, p7, color, center)
	tri(st, p1, p7, p5, color, center)
	tri(st, p0, p1, p5, color, center)
	tri(st, p0, p5, p4, color, center)
	tri(st, p2, p3, p7, color, center)
	tri(st, p2, p7, p6, color, center)
	tri(st, p0, p1, p3, color, center)
	tri(st, p0, p3, p2, color, center)
	tri(st, p4, p5, p7, color, center)
	tri(st, p4, p7, p6, color, center)


static func limb(st: SurfaceTool, from: Vector3, to: Vector3, thickness: float, color: Color) -> void:
	var span := to - from
	box(st, (from + to) * 0.5, Vector3(thickness, thickness, span.length()), color,
			Vector2.ONE, Basis.looking_at(span.normalized(), Vector3.UP))


static func cone(st: SurfaceTool, base: Vector3, radius: float, top_radius: float, height: float,
		sides: int, color: Color) -> void:
	var inside := base + Vector3.UP * height * 0.5
	var top := base + Vector3.UP * height
	for i in sides:
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var dir_a := Vector3(cos(a), 0, sin(a))
		var dir_b := Vector3(cos(b), 0, sin(b))
		tri(st, base + dir_a * radius, base + dir_b * radius, top + dir_a * top_radius, color, inside)
		if top_radius > 0.0:
			tri(st, base + dir_b * radius, top + dir_b * top_radius, top + dir_a * top_radius, color, inside)
			tri(st, top, top + dir_a * top_radius, top + dir_b * top_radius, color.lightened(0.08), inside)
