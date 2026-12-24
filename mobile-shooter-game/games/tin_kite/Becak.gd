class_name Becak
extends Node3D

# the cart that brings the flier along. pedalled by somebody with a straw hat

# how high whoever stands on it is
const BENCH := 0.82
const WHEELS := [Vector3(0.75, 0.45, 0.78), Vector3(0.75, 0.45, -0.78), Vector3(-1.05, 0.45, 0)]

var _wheels: Array[MeshInstance3D] = []
var _driver: MeshInstance3D


func build() -> void:
	_add(KiteFactory.becak(), Vector3.ZERO)
	for at: Vector3 in WHEELS:
		_wheels.append(_add(KiteFactory.wheel(), at))
	_driver = _add(KiteFactory.driver(), Vector3(-0.78, 1.2, 0))


func roll(distance: float, speed: float) -> void:
	for wheel in _wheels:
		wheel.rotation.z = -distance / 0.45
	position.y = Street.GROUND_Y + absf(sin(distance * 1.7)) * 0.05 * minf(speed * 0.2, 1.0)
	_driver.rotation.z = sin(distance * 1.4) * 0.08 * minf(speed * 0.2, 1.0)


func _add(mesh: ArrayMesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = MaterialFactory.lit()
	node.position = at
	add_child(node)
	return node
