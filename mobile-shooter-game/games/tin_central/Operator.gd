class_name Operator
extends Node3D

# the octopus in its tub on wheels. every cord that is free is held up by one of its arms

const STAND := Vector3(0, -1.6, -0.9)
const TUB := 1.0
const WHEELS := [Vector3(-1.05, 0.36, 0.68), Vector3(1.05, 0.36, 0.68)]
const SEATS := [Vector3(-0.66, 0, 0.12), Vector3(-0.36, 0, -0.36), Vector3(0.36, 0, -0.36), Vector3(0.66, 0, 0.12)]
const LEANS := [0.95, 0.36, -0.36, -0.95]

var _wheels: Array[MeshInstance3D] = []
var _arms: Array[MeshInstance3D] = []
var _lifts: Array[float] = []
var _body: MeshInstance3D
var _time := 0.0
var _joy := 0.0


func build() -> void:
	position = STAND
	_add(CentralFactory.cart(), Vector3.ZERO)
	for at: Vector3 in WHEELS:
		var wheel := _add(KiteFactory.wheel(), at)
		wheel.scale = Vector3.ONE * 0.8
		_wheels.append(wheel)
	_body = _add(CentralFactory.octopus(), Vector3(0, TUB, 0))
	for i in Exchange.CORDS:
		var arm := _add(CentralFactory.arm(JackPad.COLORS[i], true), Vector3(0, TUB, 0) + SEATS[i])
		_arms.append(arm)
		_lifts.append(1.0)


func cheer() -> void:
	_joy = 1.0


func show_cords(exchange: Exchange, distance: float, speed: float, delta: float) -> void:
	_time += delta
	_joy = maxf(_joy - delta * 1.8, 0.0)
	for i in _arms.size():
		var is_free := not exchange.houses.any(func(one: Exchange.House) -> bool: return one.cord == i)
		_lifts[i] = move_toward(_lifts[i], float(is_free), delta * 5.0)
		_arms[i].mesh = CentralFactory.arm(JackPad.COLORS[i], _lifts[i] > 0.5)
		_arms[i].scale = Vector3(1.0 if i < 2 else -1.0, lerpf(0.55, 1.0, _lifts[i]), 1.0)
		_arms[i].rotation.z = LEANS[i] * lerpf(1.5, 1.0, _lifts[i]) + sin(_time * (3.0 + _joy * 14.0) + i * 1.7) * (0.07 + _joy * 0.16)
	_body.rotation.z = sin(_time * 1.6) * 0.04 + sin(_time * 17.0) * 0.07 * _joy
	_body.scale = Vector3.ONE * (1.0 + 0.02 * sin(_time * 2.6))
	for wheel in _wheels:
		wheel.rotation.z = -distance / 0.36
	position.y = STAND.y + absf(sin(distance * 1.7)) * 0.05 * minf(speed * 0.2, 1.0)


func _add(mesh: ArrayMesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = MaterialFactory.lit()
	node.position = at
	add_child(node)
	return node
