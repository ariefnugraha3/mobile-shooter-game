class_name PatchFactory
extends RefCounted

# procedural PS1 low-poly meshes for PATCH BOXX: 7 regular + 10 absurd special vehicles,
# spinning attachments, workbench, tools, special repair props, and Indonesian roadside tarp tent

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
const ALIEN_GREEN := Color("62d876")
const WATER := Color("4ea8d6")
const CEMENT := Color("94989c")


# builds one of the 17 vehicles with its own distinct silhouette (< 500 tris), facing +x, resting on y = 0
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
			for wx: float in [-0.46, 0.46]:
				_wheel(st, Vector3(wx, 0.24, 0.0), 0.24, 0.16, RUBBER, STEEL)
			MeshFactory.box(st, Vector3(-0.18, 0.42, 0.0), Vector3(0.72, 0.30, 0.38), body)
			MeshFactory.box(st, Vector3(0.36, 0.56, 0.0), Vector3(0.24, 0.54, 0.42), body, Vector2(0.85, 0.88))
			MeshFactory.box(st, Vector3(-0.16, 0.62, 0.0), Vector3(0.62, 0.14, 0.34), trim)
			MeshFactory.box(st, Vector3(0.32, 0.88, 0.0), Vector3(0.16, 0.12, 0.56), trim)
			MeshFactory.box(st, Vector3(0.49, 0.68, 0.0), Vector3(0.08, 0.14, 0.20), HEADLIGHT)
			MeshFactory.box(st, Vector3(-0.56, 0.48, 0.0), Vector3(0.10, 0.12, 0.22), accent)
		Vehicles.Kind.OJOL:
			for wx: float in [-0.48, 0.48]:
				_wheel(st, Vector3(wx, 0.25, 0.0), 0.25, 0.16, RUBBER, STEEL)
			MeshFactory.box(st, Vector3(-0.16, 0.42, 0.0), Vector3(0.76, 0.28, 0.38), body)
			MeshFactory.box(st, Vector3(0.38, 0.58, 0.0), Vector3(0.24, 0.56, 0.42), body, Vector2(0.85, 0.88))
			MeshFactory.box(st, Vector3(0.34, 0.90, 0.0), Vector3(0.14, 0.10, 0.56), trim)
			MeshFactory.box(st, Vector3(0.51, 0.70, 0.0), Vector3(0.08, 0.14, 0.20), HEADLIGHT)
			MeshFactory.box(st, Vector3(-0.44, 0.82, 0.0), Vector3(0.46, 0.44, 0.44), body.lightened(0.08))
			MeshFactory.box(st, Vector3(-0.44, 0.88, 0.0), Vector3(0.48, 0.10, 0.46), accent)
			MeshFactory.box(st, Vector3(0.02, 0.78, 0.0), Vector3(0.28, 0.34, 0.32), body)
			MeshFactory.box(st, Vector3(0.04, 1.06, 0.0), Vector3(0.26, 0.24, 0.26), body.lightened(0.14), Vector2(0.82, 0.82))
		Vehicles.Kind.SEDAN:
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
			for wx: float in [-0.74, 0.64]:
				for wz: float in [-0.46, 0.46]:
					_wheel(st, Vector3(wx, 0.29, wz), 0.29, 0.16, RUBBER, STEEL)
			MeshFactory.box(st, Vector3(0.0, 0.34, 0.0), Vector3(2.14, 0.16, 0.92), trim)
			MeshFactory.box(st, Vector3(0.70, 0.74, 0.0), Vector3(0.68, 0.68, 0.94), body, Vector2(0.92, 0.94))
			MeshFactory.box(st, Vector3(0.84, 0.84, 0.0), Vector3(0.42, 0.26, 0.96), GLASS)
			MeshFactory.box(st, Vector3(1.06, 0.50, 0.0), Vector3(0.06, 0.14, 0.76), HEADLIGHT)
			MeshFactory.box(st, Vector3(-0.36, 0.92, 0.0), Vector3(1.36, 0.98, 1.02), accent)
			MeshFactory.box(st, Vector3(-0.36, 0.92, 0.0), Vector3(1.38, 0.14, 1.04), body)
		Vehicles.Kind.VIP:
			for wx: float in [-0.76, 0.76]:
				for wz: float in [-0.44, 0.44]:
					_wheel(st, Vector3(wx, 0.24, wz), 0.24, 0.14, RUBBER, accent)
			MeshFactory.box(st, Vector3(0.0, 0.40, 0.0), Vector3(2.24, 0.34, 0.96), body)
			MeshFactory.box(st, Vector3(0.0, 0.38, 0.0), Vector3(2.26, 0.07, 0.99), accent)
			MeshFactory.box(st, Vector3(-0.08, 0.70, 0.0), Vector3(1.32, 0.30, 0.84), body.lightened(0.05), Vector2(0.84, 0.86))
			MeshFactory.box(st, Vector3(-0.08, 0.70, 0.0), Vector3(1.18, 0.18, 0.88), Color("283440"), Vector2(0.86, 0.90))
			MeshFactory.box(st, Vector3(1.04, 0.62, 0.0), Vector3(0.08, 0.12, 0.08), accent)
			MeshFactory.box(st, Vector3(1.13, 0.42, 0.0), Vector3(0.06, 0.12, 0.78), HEADLIGHT)
			MeshFactory.box(st, Vector3(-1.13, 0.42, 0.0), Vector3(0.06, 0.10, 0.76), RED)

		# --- 10 ABSURD SPECIAL VEHICLES ---
		Vehicles.Kind.TRAIN:
			# steam locomotive on wooden rail sleepers: cowcatcher, boiler, tall stack, rear cab & 6 iron wheels
			MeshFactory.box(st, Vector3(0.0, 0.04, 0.0), Vector3(2.40, 0.08, 0.96), WOOD_DARK)
			for wx: float in [-0.66, 0.0, 0.66]:
				for wz: float in [-0.44, 0.44]:
					_wheel(st, Vector3(wx, 0.28, wz), 0.24, 0.10, trim, accent)
			MeshFactory.box(st, Vector3(0.0, 0.44, 0.0), Vector3(2.05, 0.20, 0.86), trim)
			# cylindrical boiler lying along +x
			MeshFactory.box(st, Vector3(0.28, 0.80, 0.0), Vector3(1.28, 0.56, 0.72), body, Vector2(0.92, 0.92))
			MeshFactory.box(st, Vector3(0.94, 0.80, 0.0), Vector3(0.10, 0.46, 0.58), trim)
			MeshFactory.box(st, Vector3(0.98, 0.88, 0.0), Vector3(0.08, 0.16, 0.16), HEADLIGHT)
			# tall funnel + brass dome + cowcatcher
			MeshFactory.cone(st, Vector3(0.68, 1.06, 0.0), 0.14, 0.22, 0.44, 6, trim)
			MeshFactory.cone(st, Vector3(0.22, 1.06, 0.0), 0.16, 0.12, 0.22, 6, accent)
			MeshFactory.box(st, Vector3(1.12, 0.24, 0.0), Vector3(0.32, 0.26, 0.74), accent, Vector2(0.35, 0.70))
			# rear engineer cab + roof
			MeshFactory.box(st, Vector3(-0.62, 0.92, 0.0), Vector3(0.70, 0.76, 0.88), body)
			MeshFactory.box(st, Vector3(-0.62, 1.02, 0.0), Vector3(0.42, 0.26, 0.91), GLASS)
			MeshFactory.box(st, Vector3(-0.62, 1.35, 0.0), Vector3(0.84, 0.10, 0.96), trim)
		Vehicles.Kind.HELI:
			# boss helicopter: skids, chubby golden cabin, glass canopy, long tail boom & vertical fin
			for sz: float in [-0.40, 0.40]:
				MeshFactory.box(st, Vector3(0.08, 0.06, sz), Vector3(1.26, 0.08, 0.09), trim)
				MeshFactory.box(st, Vector3(-0.22, 0.22, sz), Vector3(0.08, 0.28, 0.08), trim)
				MeshFactory.box(st, Vector3(0.38, 0.22, sz), Vector3(0.08, 0.28, 0.08), trim)
			MeshFactory.box(st, Vector3(0.18, 0.62, 0.0), Vector3(1.24, 0.62, 0.76), body, Vector2(0.88, 0.90))
			MeshFactory.box(st, Vector3(0.56, 0.66, 0.0), Vector3(0.54, 0.40, 0.72), GLASS, Vector2(0.74, 0.88))
			MeshFactory.box(st, Vector3(0.12, 0.46, 0.0), Vector3(1.28, 0.10, 0.80), accent)
			MeshFactory.box(st, Vector3(-0.88, 0.66, 0.0), Vector3(1.06, 0.20, 0.22), body, Vector2(0.80, 0.75))
			MeshFactory.box(st, Vector3(-1.36, 0.82, 0.0), Vector3(0.24, 0.44, 0.10), accent, Vector2(0.70, 1.0))
			MeshFactory.cone(st, Vector3(0.16, 0.92, 0.0), 0.14, 0.10, 0.22, 6, trim)
		Vehicles.Kind.DRONE:
			# COD delivery quadcopter: sleek green hub, 4 outstretched arms + guards, dangling taped parcel box
			MeshFactory.box(st, Vector3(0.0, 0.74, 0.0), Vector3(0.68, 0.24, 0.56), body, Vector2(0.84, 0.84))
			MeshFactory.box(st, Vector3(0.36, 0.74, 0.0), Vector3(0.10, 0.12, 0.26), GLASS)
			for ax: float in [-0.62, 0.62]:
				for az: float in [-0.52, 0.52]:
					MeshFactory.limb(st, Vector3(0.0, 0.76, 0.0), Vector3(ax, 0.82, az), 0.07, trim)
					MeshFactory.cone(st, Vector3(ax, 0.78, az), 0.24, 0.24, 0.08, 6, trim)
			# hanging COD cardboard parcel with bright tape stripe
			MeshFactory.box(st, Vector3(-0.18, 0.48, 0.0), Vector3(0.05, 0.28, 0.05), STEEL)
			MeshFactory.box(st, Vector3(0.18, 0.48, 0.0), Vector3(0.05, 0.28, 0.05), STEEL)
			MeshFactory.box(st, Vector3(0.0, 0.22, 0.0), Vector3(0.64, 0.42, 0.52), accent)
			MeshFactory.box(st, Vector3(0.0, 0.22, 0.0), Vector3(0.66, 0.10, 0.54), HEADLIGHT)
		Vehicles.Kind.PLANE:
			# playful prop airplane: tapered fuselage, wide wing, twin tail fins, cockpit dome & nose cowling
			MeshFactory.box(st, Vector3(0.0, 0.52, 0.0), Vector3(1.88, 0.46, 0.52), body, Vector2(0.84, 0.88))
			MeshFactory.box(st, Vector3(0.94, 0.52, 0.0), Vector3(0.24, 0.42, 0.44), trim, Vector2(0.76, 0.76))
			MeshFactory.box(st, Vector3(0.14, 0.82, 0.0), Vector3(0.62, 0.24, 0.42), GLASS, Vector2(0.76, 0.80))
			# wide main wings + stripe
			MeshFactory.box(st, Vector3(0.16, 0.50, 0.0), Vector3(0.54, 0.10, 2.08), trim)
			MeshFactory.box(st, Vector3(0.16, 0.54, 0.0), Vector3(0.16, 0.06, 2.02), accent)
			# tail stabilizer & rudder
			MeshFactory.box(st, Vector3(-0.88, 0.58, 0.0), Vector3(0.32, 0.08, 0.84), trim)
			MeshFactory.box(st, Vector3(-0.88, 0.86, 0.0), Vector3(0.34, 0.48, 0.10), accent, Vector2(0.72, 1.0))
			# landing wheels underneath
			for wz: float in [-0.28, 0.28]:
				_wheel(st, Vector3(0.38, 0.16, wz), 0.16, 0.09, RUBBER, STEEL)
		Vehicles.Kind.SHIP:
			# stray tugboat/ship: red keel, blue hull, white bridge, cabin glass & striped smokestack
			MeshFactory.box(st, Vector3(0.0, 0.16, 0.0), Vector3(1.94, 0.24, 0.86), trim, Vector2(1.08, 1.06))
			MeshFactory.box(st, Vector3(0.04, 0.40, 0.0), Vector3(2.14, 0.28, 0.94), body, Vector2(1.04, 1.04))
			MeshFactory.box(st, Vector3(1.16, 0.34, 0.0), Vector3(0.28, 0.38, 0.62), body, Vector2(0.35, 0.45))
			# white deckhouse & bridge
			MeshFactory.box(st, Vector3(-0.18, 0.72, 0.0), Vector3(1.04, 0.40, 0.76), accent)
			MeshFactory.box(st, Vector3(-0.08, 0.98, 0.0), Vector3(0.66, 0.28, 0.62), accent)
			MeshFactory.box(st, Vector3(0.02, 0.98, 0.0), Vector3(0.56, 0.16, 0.65), GLASS)
			# tall funnel smokestack
			MeshFactory.cone(st, Vector3(-0.46, 0.90, 0.0), 0.16, 0.14, 0.56, 6, trim)
			MeshFactory.cone(st, Vector3(-0.46, 1.32, 0.0), 0.15, 0.15, 0.14, 6, RUBBER)
		Vehicles.Kind.TANK:
			# olive tank with twin armored treads, sloped hull, turret & cannon stuffed with a RED CORK!
			for sz: float in [-0.48, 0.48]:
				MeshFactory.box(st, Vector3(0.0, 0.24, sz), Vector3(1.86, 0.42, 0.28), trim, Vector2(0.88, 1.0))
				for wx: float in [-0.62, 0.0, 0.62]:
					_wheel(st, Vector3(wx, 0.20, sz * 1.12), 0.15, 0.08, RUBBER, STEEL)
			MeshFactory.box(st, Vector3(0.0, 0.52, 0.0), Vector3(1.76, 0.34, 0.88), body, Vector2(0.88, 0.90))
			MeshFactory.box(st, Vector3(-0.08, 0.86, 0.0), Vector3(0.96, 0.40, 0.74), body.lightened(0.06), Vector2(0.84, 0.84))
			MeshFactory.box(st, Vector3(-0.16, 1.10, 0.0), Vector3(0.36, 0.10, 0.36), trim)
			# cannon barrel extending forward + giant comical red cork jammed in the muzzle!
			MeshFactory.box(st, Vector3(0.84, 0.88, 0.0), Vector3(0.98, 0.16, 0.16), body.darkened(0.10))
			MeshFactory.box(st, Vector3(1.36, 0.88, 0.0), Vector3(0.24, 0.26, 0.26), accent, Vector2(1.15, 1.15))
		Vehicles.Kind.DOZER:
			# yellow bulldozer: chunky tracks, engine hood, roll-cage cab, beacon & giant front steel blade
			for sz: float in [-0.46, 0.46]:
				MeshFactory.box(st, Vector3(-0.10, 0.24, sz), Vector3(1.48, 0.42, 0.26), trim, Vector2(0.88, 1.0))
			MeshFactory.box(st, Vector3(0.18, 0.62, 0.0), Vector3(0.96, 0.46, 0.78), body)
			MeshFactory.box(st, Vector3(-0.44, 0.84, 0.0), Vector3(0.68, 0.70, 0.80), body.lightened(0.05))
			MeshFactory.box(st, Vector3(-0.44, 0.92, 0.0), Vector3(0.56, 0.34, 0.83), GLASS)
			MeshFactory.box(st, Vector3(-0.44, 1.24, 0.0), Vector3(0.76, 0.08, 0.84), trim)
			MeshFactory.box(st, Vector3(-0.44, 1.35, 0.0), Vector3(0.18, 0.16, 0.18), HEADLIGHT)
			# push arms + giant curved blade + mud patch
			for sz: float in [-0.42, 0.42]:
				MeshFactory.box(st, Vector3(0.68, 0.28, sz), Vector3(0.64, 0.12, 0.10), trim)
			MeshFactory.box(st, Vector3(1.02, 0.44, 0.0), Vector3(0.20, 0.64, 1.24), STEEL, Vector2(0.86, 1.0))
			MeshFactory.box(st, Vector3(1.12, 0.34, 0.14), Vector3(0.10, 0.28, 0.64), accent)
		Vehicles.Kind.FORKLIFT:
			# compact warehouse forklift: counterweight rear, tall front mast & pallet of crates
			for wx: float in [-0.46, 0.34]:
				for wz: float in [-0.40, 0.40]:
					_wheel(st, Vector3(wx, 0.20, wz), 0.20, 0.14, RUBBER, STEEL)
			MeshFactory.box(st, Vector3(-0.18, 0.44, 0.0), Vector3(1.06, 0.42, 0.82), body)
			MeshFactory.box(st, Vector3(-0.56, 0.56, 0.0), Vector3(0.34, 0.44, 0.84), trim)
			# overhead guard cage
			for px: float in [-0.46, 0.18]:
				for pz: float in [-0.34, 0.34]:
					MeshFactory.box(st, Vector3(px, 0.92, pz), Vector3(0.08, 0.62, 0.08), trim)
			MeshFactory.box(st, Vector3(-0.14, 1.24, 0.0), Vector3(0.76, 0.08, 0.78), trim)
			# tall twin front mast rails + forks + cardboard crates
			for pz: float in [-0.26, 0.26]:
				MeshFactory.box(st, Vector3(0.46, 0.82, pz), Vector3(0.10, 1.38, 0.10), trim)
				MeshFactory.box(st, Vector3(0.82, 0.24, pz), Vector3(0.68, 0.07, 0.10), STEEL)
			MeshFactory.box(st, Vector3(0.82, 0.54, 0.0), Vector3(0.56, 0.48, 0.62), accent)
			MeshFactory.box(st, Vector3(0.84, 0.96, 0.0), Vector3(0.44, 0.36, 0.48), accent.lightened(0.08))
		Vehicles.Kind.BARROW:
			# classic construction wheelbarrow: single fat front wheel, steel cement tub, wooden handles & legs
			_wheel(st, Vector3(0.68, 0.26, 0.0), 0.26, 0.20, RUBBER, STEEL)
			MeshFactory.box(st, Vector3(0.08, 0.54, 0.0), Vector3(1.06, 0.44, 0.76), body, Vector2(1.24, 1.18))
			MeshFactory.box(st, Vector3(0.08, 0.74, 0.0), Vector3(0.96, 0.12, 0.68), CEMENT)
			for sz: float in [-0.26, 0.26]:
				MeshFactory.limb(st, Vector3(-0.88, 0.50, sz), Vector3(0.68, 0.28, sz * 0.45), 0.07, trim)
				MeshFactory.box(st, Vector3(-0.34, 0.24, sz), Vector3(0.09, 0.46, 0.09), trim)
		Vehicles.Kind.UFO:
			# flying saucer: double 8-sided metallic disc + glowing dome + cute alien silhouette inside
			MeshFactory.cone(st, Vector3(0.0, 0.36, 0.0), 1.08, 0.56, 0.28, 8, body)
			MeshFactory.cone(st, Vector3(0.0, 0.14, 0.0), 0.58, 1.08, 0.22, 8, trim)
			MeshFactory.cone(st, Vector3(0.0, 0.62, 0.0), 0.54, 0.26, 0.42, 8, GLASS)
			# little green alien head peeking inside dome
			MeshFactory.box(st, Vector3(0.0, 0.76, 0.0), Vector3(0.24, 0.26, 0.24), accent, Vector2(0.85, 0.85))
			# three landing pods underneath
			for i in 3:
				var a := TAU * float(i) / 3.0
				MeshFactory.box(st, Vector3(cos(a) * 0.54, 0.07, sin(a) * 0.54), Vector3(0.14, 0.14, 0.14), trim)
	return MeshFactory.store(key, st)


# spinning cross rotor blades for BOSS HELI
static func rotor_blades() -> ArrayMesh:
	var mesh := MeshFactory.cached("patch_rotor_blades")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3.ZERO, Vector3(2.15, 0.05, 0.14), RUBBER)
	MeshFactory.box(st, Vector3.ZERO, Vector3(0.14, 0.05, 2.15), RUBBER)
	MeshFactory.box(st, Vector3.ZERO, Vector3(0.22, 0.10, 0.22), BRASS)
	return MeshFactory.store("patch_rotor_blades", st)


# spinning nose propeller for STUCK PLANE (and scaled for COD DRONE)
static func prop_blade() -> ArrayMesh:
	var mesh := MeshFactory.cached("patch_prop_blade")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3.ZERO, Vector3(0.06, 0.76, 0.11), WOOD)
	MeshFactory.box(st, Vector3.ZERO, Vector3(0.06, 0.11, 0.76), WOOD)
	MeshFactory.box(st, Vector3(0.04, 0.0, 0.0), Vector3(0.14, 0.14, 0.14), RED)
	return MeshFactory.store("patch_prop_blade", st)


# glowing neon rim lights for STRAY UFO (unshaded vertex colors)
static func ufo_ring() -> ArrayMesh:
	var mesh := MeshFactory.cached("patch_ufo_ring")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	var colors := [ALIEN_GREEN, UiStyle.AMBER, WATER, RED]
	for i in 8:
		var a := TAU * float(i) / 8.0
		MeshFactory.box(st, Vector3(cos(a) * 1.02, 0.0, sin(a) * 1.02), Vector3(0.15, 0.12, 0.15), colors[i % colors.size()])
	return MeshFactory.store("patch_ufo_ring", st)


# foreground workbench centerpiece prop for each of the 10 special vehicles
static func special_bench(kind: Vehicles.Kind) -> ArrayMesh:
	var key := "patch_sbench_%d" % kind
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var spec: Dictionary = Vehicles.SPECS[kind]
	var body: Color = spec.body
	var trim: Color = spec.trim
	var accent: Color = spec.accent
	var st := MeshFactory.begin()
	match kind:
		Vehicles.Kind.TRAIN:
			# wooden rail tie + iron rail + 3 iron spikes sticking up
			MeshFactory.box(st, Vector3(0.0, 0.10, 0.0), Vector3(1.55, 0.18, 0.56), WOOD_DARK)
			MeshFactory.box(st, Vector3(0.0, 0.24, 0.0), Vector3(1.55, 0.12, 0.22), STEEL)
			for sx: float in [-0.46, 0.0, 0.46]:
				MeshFactory.box(st, Vector3(sx, 0.40, 0.18), Vector3(0.12, 0.28, 0.12), accent)
		Vehicles.Kind.HELI:
			# golden rotor hub + twin stub blades
			MeshFactory.cone(st, Vector3(0.0, 0.04, 0.0), 0.36, 0.28, 0.26, 6, trim)
			MeshFactory.box(st, Vector3(0.0, 0.32, 0.0), Vector3(1.64, 0.09, 0.22), body)
			MeshFactory.box(st, Vector3(0.0, 0.32, 0.0), Vector3(0.22, 0.09, 1.18), body)
			MeshFactory.cone(st, Vector3(0.0, 0.36, 0.0), 0.18, 0.12, 0.16, 6, BRASS)
		Vehicles.Kind.DRONE:
			# COD cardboard parcel box with bright shipping label & tape seam
			MeshFactory.box(st, Vector3(0.0, 0.28, 0.0), Vector3(1.10, 0.52, 0.86), accent)
			MeshFactory.box(st, Vector3(0.0, 0.55, 0.0), Vector3(1.12, 0.05, 0.18), HEADLIGHT)
			MeshFactory.box(st, Vector3(0.26, 0.30, 0.44), Vector3(0.32, 0.20, 0.04), Color("eae6dc"))
		Vehicles.Kind.PLANE:
			# radial engine nose cowling + twin propeller blades
			MeshFactory.cone(st, Vector3(0.0, 0.02, 0.0), 0.52, 0.46, 0.28, 8, body)
			MeshFactory.box(st, Vector3(0.0, 0.34, 0.0), Vector3(1.56, 0.10, 0.20), WOOD)
			MeshFactory.cone(st, Vector3(0.0, 0.38, 0.0), 0.16, 0.08, 0.18, 6, RED)
		Vehicles.Kind.SHIP:
			# hull plank section with 3 bright blue water-leak spouts
			MeshFactory.box(st, Vector3(0.0, 0.16, 0.0), Vector3(1.48, 0.30, 0.82), body)
			MeshFactory.box(st, Vector3(0.0, 0.04, 0.0), Vector3(1.52, 0.10, 0.86), trim)
			for sx: float in [-0.44, 0.0, 0.44]:
				MeshFactory.cone(st, Vector3(sx, 0.30, 0.0), 0.10, 0.18, 0.34, 6, WATER)
		Vehicles.Kind.TANK:
			# armored olive cannon muzzle lying on bench + giant RED CORK stuck in the barrel!
			MeshFactory.box(st, Vector3(-0.28, 0.26, 0.0), Vector3(1.10, 0.42, 0.52), body)
			MeshFactory.box(st, Vector3(0.34, 0.26, 0.0), Vector3(0.32, 0.50, 0.58), trim)
			MeshFactory.cone(st, Vector3(0.56, 0.26, 0.0), 0.20, 0.24, 0.42, 6, accent)
		Vehicles.Kind.DOZER:
			# steel curved dozer blade splattered with mud & jammed rocks
			MeshFactory.box(st, Vector3(0.0, 0.24, 0.0), Vector3(1.58, 0.46, 0.32), STEEL)
			MeshFactory.box(st, Vector3(0.0, 0.10, 0.18), Vector3(1.60, 0.16, 0.26), body)
			for sx: float in [-0.42, 0.06, 0.48]:
				MeshFactory.box(st, Vector3(sx, 0.36, 0.14), Vector3(0.28, 0.24, 0.24), accent)
		Vehicles.Kind.FORKLIFT:
			# wooden pallet with stacked cardboard boxes
			MeshFactory.box(st, Vector3(0.0, 0.08, 0.0), Vector3(1.32, 0.12, 0.92), WOOD_DARK)
			MeshFactory.box(st, Vector3(-0.22, 0.34, 0.0), Vector3(0.62, 0.42, 0.64), accent)
			MeshFactory.box(st, Vector3(0.34, 0.30, 0.04), Vector3(0.50, 0.34, 0.56), accent.darkened(0.08))
		Vehicles.Kind.BARROW:
			# cement tray with 3 bent nails poking up
			MeshFactory.box(st, Vector3(0.0, 0.22, 0.0), Vector3(1.36, 0.38, 0.88), body, Vector2(1.16, 1.14))
			MeshFactory.box(st, Vector3(0.0, 0.40, 0.0), Vector3(1.20, 0.08, 0.74), CEMENT)
			for sx: float in [-0.36, 0.0, 0.36]:
				MeshFactory.box(st, Vector3(sx, 0.52, 0.0), Vector3(0.08, 0.24, 0.08), STEEL)
		Vehicles.Kind.UFO:
			# purple alien console deck (3 glowing SIMON pads are animated separately)
			MeshFactory.cone(st, Vector3(0.0, 0.04, 0.0), 0.84, 0.72, 0.24, 8, body)
			MeshFactory.box(st, Vector3(0.0, 0.28, 0.0), Vector3(1.32, 0.10, 0.54), trim)
		_:
			MeshFactory.box(st, Vector3(0.0, 0.20, 0.0), Vector3(0.90, 0.36, 0.90), STEEL)
	return MeshFactory.store(key, st)


# single glowing alien signal pad cube for UFO SIMON workbench
static func simon_pad(color: Color, tag: String) -> ArrayMesh:
	var key := "patch_simon_%s" % tag
	var mesh := MeshFactory.cached(key)
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0.0, 0.08, 0.0), Vector3(0.32, 0.16, 0.32), color)
	return MeshFactory.store(key, st)


static func workbench() -> ArrayMesh:
	var mesh := MeshFactory.cached("patch_workbench")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
	MeshFactory.box(st, Vector3(0.0, -0.08, 0.0), Vector3(4.6, 0.16, 1.9), WOOD)
	MeshFactory.box(st, Vector3(0.0, -0.02, 0.94), Vector3(4.64, 0.18, 0.08), WOOD_DARK)
	MeshFactory.box(st, Vector3(0.0, -0.56, 0.0), Vector3(4.2, 0.80, 1.5), WOOD_DARK)
	MeshFactory.box(st, Vector3(-1.55, 0.03, 0.15), Vector3(0.70, 0.07, 0.62), STEEL.darkened(0.25))
	return MeshFactory.store("patch_workbench", st)


static func tire() -> ArrayMesh:
	var mesh := MeshFactory.cached("patch_tire")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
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
	MeshFactory.box(st, Vector3(0, 0.28, 0), Vector3(0.11, 0.56, 0.11), STEEL)
	MeshFactory.box(st, Vector3(0, 0.54, 0), Vector3(0.96, 0.10, 0.10), STEEL.lightened(0.08))
	MeshFactory.box(st, Vector3(0, 0.04, 0), Vector3(0.16, 0.12, 0.16), BRASS)
	return MeshFactory.store("patch_wrench", st)


static func patch_clamp() -> ArrayMesh:
	var mesh := MeshFactory.cached("patch_clamp")
	if mesh != null:
		return mesh
	var st := MeshFactory.begin()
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
