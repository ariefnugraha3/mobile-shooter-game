class_name Patrol
extends Node3D

# draws the watchman, a tin cat with a torch, and the light he throws

const LANE_Z := 4.5
const POOL_Z := 1.5
const DEEP := 1.5
# he walks this far behind his light
const BEHIND := 2.3
const TORCH := Vector3(1.1, 1.2, -0.57)
const SIZE := 1.1
# his face is turned a little to the camera
const TURN := 0.42
const LIGHT := Color(1.0, 0.95, 0.62, 0.34)
const BEAM := Color(1.0, 0.95, 0.7, 0.13)

var _rig := Node3D.new()
var _legs: Array[MeshInstance3D] = []
var _pool := MeshInstance3D.new()
var _beam := MeshInstance3D.new()
var _torch := Basis(Vector3.UP, -TURN) * TORCH
var _stride := 0.0
var _side := 1.0


func _init() -> void:
	var body := MeshInstance3D.new()
	body.rotation.y = -TURN
	body.mesh = VaultFactory.cat()
	body.material_override = MaterialFactory.lit()
	_rig.add_child(body)
	for side: float in [-1.0, 1.0]:
		var leg := MeshInstance3D.new()
		leg.mesh = VaultFactory.cat_leg()
		leg.material_override = MaterialFactory.lit()
		leg.position = Vector3(0, 0.58, side * 0.24)
		_rig.add_child(leg)
		_legs.append(leg)
	_rig.scale = Vector3.ONE * SIZE
	add_child(_rig)
	_pool.mesh = VaultFactory.pool(Watchman.WIDE, DEEP)
	_pool.material_override = MaterialFactory.unshaded(LIGHT)
	_pool.position = Vector3(0, 0.03, POOL_Z)
	add_child(_pool)
	var to := Vector3(BEHIND, 0.03, POOL_Z - LANE_Z) - _torch * SIZE
	_beam.mesh = VaultFactory.beam(to, Watchman.WIDE, DEEP)
	_beam.material_override = MaterialFactory.unshaded(BEAM)
	add_child(_beam)


# middle is where the mouse stands. returns true on every step he takes
func show_watch(watch: Watchman, middle: float, delta: float) -> bool:
	visible = watch.mode != Watchman.Mode.AWAY
	if not visible:
		return false
	var is_walking := watch.mode == Watchman.Mode.WALKING
	_side = watch.way
	var light := middle + watch.x
	_rig.position = Vector3(light - _side * BEHIND, absf(sin(_stride)) * 0.08, LANE_Z)
	# mirrored rather than turned, so that the torch stays on the far side
	_rig.scale = Vector3(_side, 1.0, 1.0) * SIZE
	_beam.position = _rig.position * Vector3(1, 0, 1) + Vector3(_side * _torch.x, _torch.y, _torch.z) * SIZE
	_beam.scale = Vector3(_side, 1.0, 1.0)
	_pool.position.x = light
	var before := sin(_stride)
	if is_walking:
		_stride += delta * watch.pace * 1.9
	for i in 2:
		_legs[i].rotation.z = sin(_stride + PI * i) * 0.6 if is_walking else 0.0
	return is_walking and signf(sin(_stride)) != signf(before)
