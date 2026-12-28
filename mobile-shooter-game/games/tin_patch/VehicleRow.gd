class_name VehicleRow
extends Node3D

# fixed-pool renderer for the 3-slot roadside queue and departing vehicles (regular + 10 absurd
# specials with hovering, spinning rotors/propellers, and UFO neon rings; zero mid-run allocations)

const POOL_SIZE := 6
const ROAD_Z := -4.3
const SLOT_X := [1.85, -0.45, -2.65]
const ENTER_X := -6.8
const EXIT_X := 7.2

var _pool: Array[Node3D] = []
var _assigned: Dictionary[TireShop.Customer, Node3D] = {}
var _time := 0.0


func _init() -> void:
	for i in POOL_SIZE:
		var holder := Node3D.new()
		var body := MeshInstance3D.new()
		body.name = &"Body"
		body.material_override = MaterialFactory.lit()
		holder.add_child(body)

		# pre-allocated spinning attachments toggled per special vehicle kind
		var rotor := MeshInstance3D.new()
		rotor.name = &"Rotor"
		rotor.mesh = PatchFactory.rotor_blades()
		rotor.material_override = MaterialFactory.lit()
		rotor.visible = false
		body.add_child(rotor)

		var prop := MeshInstance3D.new()
		prop.name = &"Prop"
		prop.mesh = PatchFactory.prop_blade()
		prop.material_override = MaterialFactory.lit()
		prop.visible = false
		body.add_child(prop)

		var ufo_ring := MeshInstance3D.new()
		ufo_ring.name = &"UfoRing"
		ufo_ring.mesh = PatchFactory.ufo_ring()
		ufo_ring.material_override = MaterialFactory.unshaded_vertex()
		ufo_ring.visible = false
		body.add_child(ufo_ring)

		var shadow := MeshInstance3D.new()
		shadow.name = &"Shadow"
		shadow.mesh = MeshFactory.disc(0.95)
		shadow.material_override = MaterialFactory.unshaded(Color(0.05, 0.05, 0.07, 0.35))
		shadow.position.y = 0.03
		holder.add_child(shadow)

		holder.visible = false
		add_child(holder)
		_pool.append(holder)


func reset() -> void:
	_assigned.clear()
	for holder in _pool:
		holder.visible = false
	_time = 0.0


func show_shop(shop: TireShop, delta: float) -> void:
	_time += delta
	var keep: Dictionary[TireShop.Customer, bool] = {}
	for c in shop.customers:
		if c != null:
			keep[c] = true
			_sync_customer(c, delta, false)
	for c in shop.leaving:
		keep[c] = true
		_sync_customer(c, delta, true)

	var stale: Array[TireShop.Customer] = []
	for c: TireShop.Customer in _assigned:
		if not keep.has(c):
			stale.append(c)
	for c in stale:
		var holder := _assigned[c]
		holder.visible = false
		_assigned.erase(c)


func world_head(c: TireShop.Customer) -> Vector3:
	var hover: float = float(Vehicles.SPECS[c.kind].hover_y)
	if not _assigned.has(c):
		return Vector3(SLOT_X[clampi(c.slot, 0, SLOT_X.size() - 1)], Street.GROUND_Y + hover + 1.55, ROAD_Z)
	return _assigned[c].position + Vector3(0.0, hover + 1.50, 0.0)


func _acquire() -> Node3D:
	for holder in _pool:
		if not holder.visible:
			return holder
	return _pool[0]


func _sync_customer(c: TireShop.Customer, delta: float, is_leaving: bool) -> void:
	var holder: Node3D = _assigned.get(c)
	var hover: float = float(Vehicles.SPECS[c.kind].hover_y)
	if holder == null:
		holder = _acquire()
		var body := holder.get_node(^"Body") as MeshInstance3D
		body.mesh = PatchFactory.vehicle(c.kind)
		body.position = Vector3(0.0, hover, 0.0)
		body.rotation = Vector3.ZERO
		_configure_extras(body, c.kind)
		holder.position = Vector3(ENTER_X, Street.GROUND_Y, ROAD_Z)
		holder.visible = true
		_assigned[c] = holder

	var body_node := holder.get_node(^"Body") as Node3D
	var target_x: float = EXIT_X if is_leaving else SLOT_X[clampi(c.slot, 0, SLOT_X.size() - 1)]
	var move_speed := 9.5 if is_leaving else 7.2
	holder.position.x = lerpf(holder.position.x, target_x, 1.0 - exp(-delta * move_speed))
	holder.position.z = ROAD_Z

	# spin helicopter rotor / plane prop / UFO lights continuously
	var rotor := body_node.get_node(^"Rotor") as Node3D
	if rotor.visible:
		rotor.rotation.y += delta * 22.0
	var prop := body_node.get_node(^"Prop") as Node3D
	if prop.visible:
		prop.rotation.x += delta * 26.0
	var ring := body_node.get_node(^"UfoRing") as Node3D
	if ring.visible:
		ring.rotation.y += delta * 5.5

	if is_leaving:
		var climb := minf(c.since * 3.8, 3.2) if hover > 0.5 else 0.0
		var hop := absf(sin(_time * 24.0)) * 0.24 if c.mood == TireShop.Mood.ANGRY else absf(sin(_time * 16.0)) * 0.04
		body_node.position.y = hover + climb + hop
		body_node.rotation.z = -0.08 if c.mood == TireShop.Mood.HAPPY else sin(_time * 28.0) * 0.11
	else:
		var urgent := c.patience < 0.30
		var rumble := sin(_time * (28.0 if urgent else 11.0) + c.id * 1.7)
		if hover > 0.5:
			# flying/hovering specials bob smoothly in mid-air above their ground shadow
			body_node.position.y = hover + sin(_time * 4.2 + c.id) * 0.14 + (rumble * 0.05 if urgent else 0.0)
			body_node.rotation.z = sin(_time * 2.8 + c.id) * 0.07 + (rumble * 0.05 if urgent else 0.0)
		elif c.kind == Vehicles.Kind.SHIP:
			# boat rocks gently like it is on waves!
			body_node.position.y = hover + sin(_time * 3.4 + c.id) * 0.06
			body_node.rotation.z = sin(_time * 2.6 + c.id) * 0.09
		else:
			body_node.position.y = absf(rumble) * (0.07 if urgent else 0.025)
			body_node.rotation.z = (0.07 if c.slot == 0 else 0.03) + (rumble * 0.05 if urgent else 0.0)

	# shadow shrinks subtly the higher a flying vehicle climbs
	var shadow := holder.get_node(^"Shadow") as Node3D
	var sh_scale := clampf(1.0 - body_node.position.y * 0.16, 0.38, 1.0)
	shadow.scale = Vector3(sh_scale, 1.0, sh_scale)


func _configure_extras(body: Node3D, kind: Vehicles.Kind) -> void:
	var rotor := body.get_node(^"Rotor") as Node3D
	var prop := body.get_node(^"Prop") as Node3D
	var ring := body.get_node(^"UfoRing") as Node3D
	rotor.visible = kind == Vehicles.Kind.HELI or kind == Vehicles.Kind.DRONE
	if kind == Vehicles.Kind.HELI:
		rotor.position = Vector3(0.16, 1.15, 0.0)
		rotor.scale = Vector3.ONE
	elif kind == Vehicles.Kind.DRONE:
		rotor.position = Vector3(0.0, 0.92, 0.0)
		rotor.scale = Vector3(0.76, 1.0, 0.76)

	prop.visible = kind == Vehicles.Kind.PLANE
	if prop.visible:
		prop.position = Vector3(1.10, 0.52, 0.0)

	ring.visible = kind == Vehicles.Kind.UFO
	if ring.visible:
		ring.position = Vector3(0.0, 0.36, 0.0)
