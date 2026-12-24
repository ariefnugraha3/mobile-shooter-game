class_name Burglar
extends Node3D

# the clockwork mouse at the safe. the can beside it hops over it when it hides

const SPOT := Vector3(-1.72, 0, 0.95)
const SIZE := 1.12
# where the can stands while it isn't needed, and how it is carried
const BESIDE := Vector3(-1.2, 0, 0.3)
const HAT := Vector3(0, 1.62, 0.16)
const DROP_SPEED := 9.0

var _body := MeshInstance3D.new()
var _head := MeshInstance3D.new()
var _key := MeshInstance3D.new()
var _can := MeshInstance3D.new()
# 1 is under the can
var _hidden := 0.0
var _turn := 0.0
var _time := 0.0
var _slump := 0.0
var _carried := 0.0


func _init() -> void:
	for node: MeshInstance3D in [_body, _head, _key, _can]:
		node.material_override = MaterialFactory.lit()
	_body.mesh = VaultFactory.mouse_body()
	_head.mesh = VaultFactory.mouse_head()
	_key.mesh = VaultFactory.key()
	_can.mesh = VaultFactory.can()
	add_child(_body)
	_body.add_child(_head)
	_body.add_child(_key)
	add_child(_can)
	_head.position = Vector3(0, 1.02, 0)
	_key.position = Vector3(0, 0.62, 0.42)
	position = SPOT
	scale = Vector3.ONE * SIZE


# spring 0 to 1. returns true when the can has just hit the floor
func step(delta: float, is_hiding: bool, is_running: bool, turning: float, spring: float, fright: float) -> bool:
	_time += delta
	var before := _hidden
	_hidden = move_toward(_hidden, float(is_hiding), delta * DROP_SPEED * (1.0 if is_hiding else 0.6))
	_turn += delta * (0.4 + 7.0 * spring) * float(spring > 0.0)
	_key.rotation.z = _turn
	_slump = move_toward(_slump, float(spring <= 0.0), delta * 2.0)
	var hop := absf(sin(_time * 11.0)) * 0.22 if is_running else 0.0
	hop += absf(sin(fright * 9.0)) * fright * 0.7
	# towards the way it runs, otherwise with one ear on the door
	var facing := -PI * 0.5 if is_running else -0.62
	_body.rotation.y = lerp_angle(_body.rotation.y, facing, 1.0 - exp(-delta * 10.0))
	_body.rotation.x = -0.1 - _slump * 0.28
	_body.position.y = hop
	_head.rotation = Vector3(-_slump * 0.5 + 0.05 * sin(_time * 3.0), 0, (0.28 if not is_running else 0.0) + clampf(turning * 0.02, -0.2, 0.2))
	_carried = move_toward(_carried, float(is_running), delta * 5.0)
	_can.position = BESIDE.lerp(HAT + Vector3.UP * hop, _carried).lerp(Vector3.ZERO, _hidden)
	_can.position.y += (sin(_hidden * PI) * 1.7 + sin(_carried * PI) * 1.2)
	_can.rotation = Vector3(0.24, 0, 0.12) * _carried
	_can.rotation.z += sin(_hidden * PI) * 0.5
	# it ducks to fit
	_body.scale = Vector3(1.0, 1.0 - 0.3 * _hidden, 1.0 - 0.12 * _hidden)
	return _hidden == 1.0 and before < 1.0
