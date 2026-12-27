class_name VehicleRow
extends Node3D

# fixed-pool renderer for the 3-slot roadside queue and departing vehicles (zero allocations mid-run)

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
		var shadow := MeshInstance3D.new()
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
	if not _assigned.has(c):
		return Vector3(SLOT_X[clampi(c.slot, 0, SLOT_X.size() - 1)], Street.GROUND_Y + 1.5, ROAD_Z)
	return _assigned[c].position + Vector3(0.0, 1.45, 0.0)


func _acquire() -> Node3D:
	for holder in _pool:
		if not holder.visible:
			return holder
	return _pool[0]


func _sync_customer(c: TireShop.Customer, delta: float, is_leaving: bool) -> void:
	var holder: Node3D = _assigned.get(c)
	if holder == null:
		holder = _acquire()
		var body := holder.get_node(^"Body") as MeshInstance3D
		body.mesh = PatchFactory.vehicle(c.kind)
		body.position = Vector3.ZERO
		body.rotation = Vector3.ZERO
		holder.position = Vector3(ENTER_X, Street.GROUND_Y, ROAD_Z)
		holder.visible = true
		_assigned[c] = holder

	var body_node := holder.get_node(^"Body") as Node3D
	var target_x: float = EXIT_X if is_leaving else SLOT_X[clampi(c.slot, 0, SLOT_X.size() - 1)]
	var move_speed := 9.5 if is_leaving else 7.2
	holder.position.x = lerpf(holder.position.x, target_x, 1.0 - exp(-delta * move_speed))
	holder.position.z = ROAD_Z

	if is_leaving:
		var hop := absf(sin(_time * 24.0)) * 0.24 if c.mood == TireShop.Mood.ANGRY else absf(sin(_time * 16.0)) * 0.04
		body_node.position.y = hop
		body_node.rotation.z = -0.06 if c.mood == TireShop.Mood.HAPPY else sin(_time * 28.0) * 0.10
	else:
		var urgent := c.patience < 0.30
		var rumble := sin(_time * (28.0 if urgent else 11.0) + c.id * 1.7)
		body_node.position.y = absf(rumble) * (0.07 if urgent else 0.025)
		body_node.rotation.z = (0.07 if c.slot == 0 else 0.03) + (rumble * 0.05 if urgent else 0.0)
