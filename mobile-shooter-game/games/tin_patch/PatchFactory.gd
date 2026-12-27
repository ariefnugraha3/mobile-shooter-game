class_name PatchFactory
extends RefCounted

# procedural PS1 low-poly meshes for PATCH BOXX: 7 roadside vehicles, workbench, wheel, bolts,
# wrench, vulcanizing patch clamp, air pump, and Indonesian roadside tarp tent

const RUBBER := Color("26282e")
const STEEL := Color("b6bcc4")
const BRASS := Color("dfad38")
const WOOD := Color("7d593a")
const WOOD_DARK := Color("573c26")
const RED := Color("c84232")
const TARP_BLUE := Color("3b6c94")
const TARP_ORANGE := Color("d4782c")
const GLASS := Color("7696a6")
const HEADLIGHT := Color("ece0a2")


# builds one of the 7 vehicles with its own distinct silhouette, facing +x, wheels resting on y = 0
static func vehicle(kind: Vehicles.Kind) -> ArrayMesh:
	var key := "patch_veh_%d" % kind
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var spec: Dictionary = Vehicles.SPECS[kind]
	var body: Color = spec.body
	var trim: Color = spec.trim
	var accent: Color = spec.accent
	var st := MeshFactory.begin()
	match kind:
		Vehicles.Kind.ONTHEL:
			# classic bicycle: two tall thin wheels, diamond frame, handlebars, basket & saddle
			for wx: float in [-0.52, 0.52]:
				_wheel(st, Vector3(wx, 0.34, 0.0), 0.34, 0.10, RUBBER, STEEL)
			MeshFactory.limb(st, Vector3(-0.52, 0.34, 0.0), Vector3(-0.08, 0.72, 0.0), 0.06, body)
			MeshFactory.limb(st, Vector3(0.52, 0.34, 0.0), Vector3(0.32, 0.90, 0.0), 0.06, body)
			MeshFactory.limb(st, Vector3(-0.08, 0.72, 0.0), Vector3(0.36, 0.78, 0.0), 0.06, body)
			MeshFactory.limb(st, Vector3(-0.52, 0.34, 0.0), Vector3(0.02, 0.36, 0.0), 0.06, body)
			MeshFactory.limb(st, Vector3(0.02, 0.36, 0.0), Vector3(0.36, 0.78, 0.0), 0.06, body)
			MeshFactory.box(st, Vector3(-0.14, 0.80, 0.0), Vector3(0.28, 0.09, 0.18), trim)
			MeshFactory.box(st, Vector3(0.30, 0.94, 0.0), Vector3(0.08, 0.07, 0.58), STEEL)
			MeshFactory.box(st, Vector3(0.50, 0.74, 0.0), Vector3(0.26, 0.24, 0.30), accent)
		Vehicles.Kind.MATIC:
			# everyday scooter: compact tires, step-through apron, leg shield, seat & headlamp
			for wx: float in [-0.46, 0.46]:
				_wheel(st, Vector3(wx, 0.24, 0.0), 0.24, 0.16, RUBBER, STEEL)
			MeshFactory.box(st, Vector3(-0.18, 0.42, 0.0), Vector3(0.72, 0.30, 0.38), body)
			MeshFactory.box(st, Vector3(0.36, 0.56, 0.0), Vector3(0.24, 0.54, 0.42), body, Vector2(0.85, 0.88))
			MeshFactory.box(st, Vector3(-0.16, 0.62, 0.0), Vector3(0.62, 0.14, 0.34), trim)
			MeshFactory.box(st, Vector3(0.32, 0.88, 0.0), Vector3(0.16, 0.12, 0.56), trim)
			MeshFactory.box(st, Vector3(0.49, 0.68, 0.0), Vector3(0.08, 0.14, 0.20), HEADLIGHT)
			MeshFactory.box(st, Vector3(-0.56, 0.48, 0.0), Vector3(0.10, 0.12, 0.22), accent)
		Vehicles.Kind.OJOL:
			# green courier bike: scooter body + tall signature delivery box & helmet rider silhouette
			for wx: float in [-0.48, 0.48]:
				_wheel(st, Vector3(wx, 0.25, 0.0), 0.25, 0.16, RUBBER, STEEL)
			MeshFactory.box(st, Vector3(-0.16, 0.42, 0.0), Vector3(0.76, 0.28, 0.38), body)
			MeshFactory.box(st, Vector3(0.38, 0.58, 0.0), Vector3(0.24, 0.56, 0.42), body, Vector2(0.85, 0.88))
			MeshFactory.box(st, Vector3(0.34, 0.90, 0.0), Vector3(0.14, 0.10, 0.56), trim)
			MeshFactory.box(st, Vector3(0.51, 0.70, 0.0), Vector3(0.08, 0.14, 0.20), HEADLIGHT)
			# big rear delivery crate with bright stripe
			MeshFactory.box(st, Vector3(-0.44, 0.82, 0.0), Vector3(0.46, 0.44, 0.44), body.lightened(0.08))
			MeshFactory.box(st, Vector3(-0.44, 0.88, 0.0), Vector3(0.48, 0.10, 0.46), accent)
			# rider helmet & jacket
			MeshFactory.box(st, Vector3(0.02, 0.78, 0.0), Vector3(0.28, 0.34, 0.32), body)
			MeshFactory.box(st, Vector3(0.04, 1.06, 0.0), Vector3(0.26, 0.24, 0.26), body.lightened(0.14), Vector2(0.82, 0.82))
		Vehicles.Kind.SEDAN:
			# family car: 4 wheels, sloped hood/trunk, cabin with glass windows
			for wx: float in [-0.62, 0.62]:
				for wz: float in [-0.42, 0.42]:
					_wheel(st, Vector3(wx, 0.25, wz), 0.25, 0.14, RUBBER, STEEL)
			MeshFactory.box(st, Vector3(0.0, 0.42, 0.0), Vector3(1.86, 0.38, 0.92), body)
			MeshFactory.box(st, Vector3(-0.08, 0.76, 0.0), Vector3(0.96, 0.34, 0.82), body.lightened(0.06), Vector2(0.82, 0.86))
			MeshFactory.box(st, Vector3(-0.08, 0.76, 0.0), Vector3(0.84, 0.22, 0.86), GLASS, Vector2(0.84, 0.90))
			MeshFactory.box(st, Vector3(0.94, 0.42, 0.0), Vector3(0.06, 0.12, 0.72), HEADLIGHT)
			MeshFactory.box(st, Vector3(-0.94, 0.44, 0.0), Vector3(0.06, 0.12, 0.70), RED)
			MeshFactory.box(st, Vector3(0.0, 0.24, 0.0), Vector3(1.94, 0.10, 0.96), trim)
		Vehicles.Kind.ANGKOT:
			# iconic Indonesian cyan minibus: boxy tall van, yellow stripe, roof luggage rack
			for wx: float in [-0.60, 0.60]:
				for wz: float in [-0.44, 0.44]:
					_wheel(st, Vector3(wx, 0.25, wz), 0.25, 0.14, RUBBER, STEEL)
			MeshFactory.box(st, Vector3(0.0, 0.64, 0.0), Vector3(1.74, 0.78, 0.94), body, Vector2(0.95, 0.92))
			MeshFactory.box(st, Vector3(0.0, 0.50, 0.0), Vector3(1.78, 0.12, 0.97), accent)
			MeshFactory.box(st, Vector3(0.10, 0.80, 0.0), Vector3(1.44, 0.26, 0.97), GLASS)
			MeshFactory.box(st, Vector3(-0.08, 1.09, 0.0), Vector3(1.16, 0.10, 0.76), trim)
			MeshFactory.box(st, Vector3(-0.22, 1.20, 0.0), Vector3(0.42, 0.14, 0.44), WOOD)
			MeshFactory.box(st, Vector3(0.89, 0.44, 0.0), Vector3(0.06, 0.14, 0.74), HEADLIGHT)
		Vehicles.Kind.TRUCK:
			# engkel box truck: cab in front + tall cargo container in back
			for wx: float in [-0.74, 0.64]:
				for wz: float in [-0.46, 0.46]:
					_wheel(st, Vector3(wx, 0.29, wz), 0.29, 0.16, RUBBER, STEEL)
			MeshFactory.box(st, Vector3(0.0, 0.34, 0.0), Vector3(2.14, 0.16, 0.92), trim)
			# front cab
			MeshFactory.box(st, Vector3(0.70, 0.74, 0.0), Vector3(0.68, 0.68, 0.94), body, Vector2(0.92, 0.94))
			MeshFactory.box(st, Vector3(0.84, 0.84, 0.0), Vector3(0.42, 0.26, 0.96), GLASS)
			MeshFactory.box(st, Vector3(1.06, 0.50, 0.0), Vector3(0.06, 0.14, 0.76), HEADLIGHT)
			# tall cargo box
			MeshFactory.box(st, Vector3(-0.36, 0.92, 0.0), Vector3(1.36, 0.98, 1.02), accent)
			MeshFactory.box(st, Vector3(-0.36, 0.92, 0.0), Vector3(1.38, 0.14, 1.04), body)
		Vehicles.Kind.VIP:
			# sleek stretch limousine: long low black body, twin gold trim bands, dark tinted cabin
			for wx: float in [-0.76, 0.76]:
				for wz: float in [-0.44, 0.44]:
					_wheel(st, Vector3(wx, 0.24, wz), 0.24, 0.14, RUBBER, accent)
			MeshFactory.box(st, Vector3(0.0, 0.40, 0.0), Vector3(2.24, 0.34, 0.96), body)
			MeshFactory.box(st, Vector3(0.0, 0.38, 0.0), Vector3(2.26, 0.07, 0.99), accent)
			MeshFactory.box(st, Vector3(-0.08, 0.70, 0.0), Vector3(1.32, 0.30, 0.84), body.lightened(0.05), Vector2(0.84, 0.86))
			MeshFactory.box(st, Vector3(-0.08, 0.70, 0.0), Vector3(1.18, 0.18, 0.88), Color("283440"), Vector2(0.86, 0.90))
			# hood ornament & lamps
			MeshFactory.box(st, Vector3(1.04, 0.62, 0.0), Vector3(0.08, 0.12, 0.08), accent)
			MeshFactory.box(st, Vector3(1.13, 0.42, 0.0), Vector3(0.06, 0.12, 0.78), HEADLIGHT)
			MeshFactory.box(st, Vector3(-1.13, 0.42, 0.0), Vector3(0.06, 0.10, 0.76), RED)
	return MeshFactory.store(key, st)


static func workbench() -> ArrayMesh:
	var mesh := MeshFactory.cached("patch_workbench")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	# wooden plank top + steel lip + twin bench legs + side tool tray
	MeshFactory.box(st, Vector3(0.0, -0.08, 0.0), Vector3(4.6, 0.16, 1.9), WOOD)
	MeshFactory.box(st, Vector3(0.0, -0.02, 0.94), Vector3(4.64, 0.18, 0.08), WOOD_DARK)
	MeshFactory.box(st, Vector3(0.0, -0.56, 0.0), Vector3(4.2, 0.80, 1.5), WOOD_DARK)
	# metal bolt tray on left side
	MeshFactory.box(st, Vector3(-1.55, 0.03, 0.15), Vector3(0.70, 0.07, 0.62), STEEL.darkened(0.25))
	return MeshFactory.store("patch_workbench", st)


static func tire() -> ArrayMesh:
	var mesh := MeshFactory.cached("patch_tire")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	# chunky 8-segment polygonal tire lying flat on the workbench (y = 0..0.34)
	var segs := 8
	var r := 0.74
	for i in segs:
		var a := TAU * (i + 0.5) / segs
		var pos := Vector3(cos(a) * r, 0.17, sin(a) * r)
		var rot := Basis(Vector3.UP, -a)
		MeshFactory.box(st, pos, Vector3(0.32, 0.34, 0.64), RUBBER, Vector2(0.92, 0.92), rot)
	return MeshFactory.store("patch_tire", st)


static func rim() -> ArrayMesh:
	var mesh := MeshFactory.cached("patch_rim")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.cone(st, Vector3(0, 0.04, 0), 0.56, 0.52, 0.24, 8, STEEL)
	MeshFactory.cone(st, Vector3(0, 0.26, 0), 0.20, 0.16, 0.08, 6, STEEL.darkened(0.25))
	return MeshFactory.store("patch_rim", st)


static func bolt() -> ArrayMesh:
	var mesh := MeshFactory.cached("patch_bolt")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.cone(st, Vector3.ZERO, 0.11, 0.11, 0.12, 6, BRASS)
	return MeshFactory.store("patch_bolt", st)


static func wrench() -> ArrayMesh:
	var mesh := MeshFactory.cached("patch_wrench")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	# lug cross-wrench standing over the bolt
	MeshFactory.box(st, Vector3(0, 0.28, 0), Vector3(0.11, 0.56, 0.11), STEEL)
	MeshFactory.box(st, Vector3(0, 0.54, 0), Vector3(0.96, 0.10, 0.10), STEEL.lightened(0.08))
	MeshFactory.box(st, Vector3(0, 0.04, 0), Vector3(0.16, 0.12, 0.16), BRASS)
	return MeshFactory.store("patch_wrench", st)


static func patch_clamp() -> ArrayMesh:
	var mesh := MeshFactory.cached("patch_clamp")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	# red rubber vulcanizer head + vertical press stem
	MeshFactory.box(st, Vector3(0, 0.06, 0), Vector3(0.32, 0.10, 0.28), RED)
	MeshFactory.box(st, Vector3(0, 0.28, 0), Vector3(0.12, 0.36, 0.12), STEEL)
	MeshFactory.box(st, Vector3(0, 0.48, 0), Vector3(0.42, 0.10, 0.14), BRASS)
	return MeshFactory.store("patch_clamp", st)


static func patch_spot() -> ArrayMesh:
	var mesh := MeshFactory.cached("patch_spot")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0.02, 0), Vector3(0.34, 0.05, 0.28), Color("62c86a"))
	MeshFactory.box(st, Vector3(0, 0.05, 0), Vector3(0.12, 0.04, 0.12), BRASS)
	return MeshFactory.store("patch_spot", st)


static func pump_body() -> ArrayMesh:
	var mesh := MeshFactory.cached("patch_pump_body")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0.04, 0), Vector3(0.56, 0.08, 0.34), Color("2c3038"))
	MeshFactory.cone(st, Vector3(0, 0.08, 0), 0.16, 0.15, 0.72, 6, RED)
	return MeshFactory.store("patch_pump_body", st)


static func pump_handle() -> ArrayMesh:
	var mesh := MeshFactory.cached("patch_pump_handle")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0, 0.22, 0), Vector3(0.07, 0.46, 0.07), STEEL)
	MeshFactory.box(st, Vector3(0, 0.46, 0), Vector3(0.52, 0.10, 0.10), WOOD)
	return MeshFactory.store("patch_pump_handle", st)


# roadside Indonesian tambal ban tarp canopy prop (< 120 triangles)
static func tent() -> ArrayMesh:
	var mesh := MeshFactory.cached("patch_tent")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	for sx: float in [-0.72, 0.72]:
		for sz: float in [-0.55, 0.55]:
			MeshFactory.box(st, Vector3(sx, 0.75, sz), Vector3(0.09, 1.5, 0.09), WOOD_DARK)
	MeshFactory.box(st, Vector3(0.0, 1.56, 0.0), Vector3(1.75, 0.20, 1.38), TARP_BLUE, Vector2(0.86, 0.86))
	MeshFactory.box(st, Vector3(0.0, 1.46, 0.66), Vector3(1.75, 0.18, 0.06), TARP_ORANGE)
	return MeshFactory.store("patch_tent", st)


# simple roadside light garland for NIGHT STALL
static func garland(width: float) -> ArrayMesh:
	var key := "patch_garland_%d" % roundi(width * 10.0)
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(-width * 0.5, 2.2, 0.0), Vector3(0.12, 4.4, 0.12), WOOD_DARK)
	MeshFactory.box(st, Vector3(0.0, 4.1, 0.0), Vector3(width, 0.06, 0.06), Color("24262c"))
	return MeshFactory.store(key, st)


static func garland_lamps(width: float) -> ArrayMesh:
	var key := "patch_garland_lamps_%d" % roundi(width * 10.0)
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var colors := [UiStyle.AMBER, Color("f08844"), Color("f0e2a8")]
	for i in 4:
		var x := -width * 0.5 + (i + 0.5) * width / 4.0
		MeshFactory.box(st, Vector3(x, 3.96, 0.0), Vector3(0.18, 0.18, 0.18), colors[i % colors.size()])
	return MeshFactory.store(key, st)


static func _wheel(st: SurfaceTool, at: Vector3, r: float, w: float, rubber: Color, hub: Color) -> void:
	var rot := Basis(Vector3.RIGHT, PI * 0.5)
	MeshFactory.box(st, at, Vector3(r * 1.9, r * 1.9, w), rubber, Vector2.ONE, Basis.IDENTITY)
	MeshFactory.box(st, at, Vector3(r * 0.9, r * 0.9, w + 0.03), hub, Vector2.ONE, rot)
