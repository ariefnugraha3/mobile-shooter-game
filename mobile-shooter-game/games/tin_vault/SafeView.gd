class_name SafeView
extends Node3D

# draws one safe: its dial, the door that swings open and what is inside

const OPEN_ANGLE := 1.9

# where it stands along the corridor
var s := 0.0

var _body := MeshInstance3D.new()
var _hinge := Node3D.new()
var _door := MeshInstance3D.new()
var _dial := MeshInstance3D.new()
var _loot := MeshInstance3D.new()


func _init() -> void:
	for node: MeshInstance3D in [_body, _door, _dial, _loot]:
		node.material_override = MaterialFactory.lit()
	_dial.mesh = VaultFactory.dial()
	_dial.position = VaultFactory.DIAL_AT
	add_child(_body)
	add_child(_loot)
	add_child(_hinge)
	_hinge.position = Vector3(VaultFactory.SAFE.x * 0.5 - 0.28, 0.48, -0.08)
	_hinge.add_child(_door)
	_door.add_child(_dial)


func close(at: float, paint: Color, loot: VaultFactory.Loot) -> void:
	s = at
	_body.mesh = VaultFactory.safe_body(paint)
	_door.mesh = VaultFactory.safe_door(paint)
	_loot.mesh = VaultFactory.loot(loot)
	_loot.position = Vector3(0, 1.28, -1.0)
	_loot.scale = Vector3.ONE
	_loot.visible = true
	show_open(0.0, Vector3.ZERO)


# the empty one falls shut behind the mouse
func show_shut(amount: float) -> void:
	_hinge.rotation.y = OPEN_ANGLE * (1.0 - clampf(amount, 0.0, 1.0))


# marks the dial has turned
func show_dial(marks: float) -> void:
	_dial.rotation.z = -marks / SafeLock.MARKS * TAU


# 0 to 1. the loot jumps out to the mouse, to is measured from the safe
func show_open(open: float, to: Vector3) -> void:
	_hinge.rotation.y = OPEN_ANGLE * (1.0 - pow(1.0 - clampf(open * 1.7, 0.0, 1.0), 2.0))
	var jump := clampf(open * 2.2 - 1.2, 0.0, 1.0)
	if open > 0.0:
		_loot.position = Vector3(0, 1.28, -1.0).lerp(to, jump) + Vector3.UP * sin(jump * PI) * 1.4
		_loot.rotation.y = jump * 5.0
		_loot.visible = jump < 1.0
	else:
		_loot.rotation.y = 0.4
