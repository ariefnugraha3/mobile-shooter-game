class_name DualStickInput
extends Node

# the sticks, plus keyboard and mouse on a desktop

const MOVE_DEADZONE := 0.12
const FIRE_DEADZONE := 0.2

@onready var _pad: TwinStickPad = (owner as Cartridge).console.pad
@onready var _screen: PsxScreen = (owner as Cartridge).console.screen
@onready var _camera: Camera3D = %Camera3D


func reset() -> void:
	_pad.reset()


func move_vector() -> Vector2:
	var keys := Vector2(
			ControlPad.axis(KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT),
			ControlPad.axis(KEY_W, KEY_UP, KEY_S, KEY_DOWN))
	if keys != Vector2.ZERO:
		return keys.normalized()
	return _pad.left.value if _pad.left.value.length() >= MOVE_DEADZONE else Vector2.ZERO


func aim_vector(player_position: Vector3) -> Vector2:
	if _stick_firing():
		return _pad.right.value.normalized()
	if not _mouse_active():
		return Vector2.ZERO
	var origin := _camera.project_ray_origin(_screen.pointer)
	var ray := _camera.project_ray_normal(_screen.pointer)
	var hit := origin + ray * ((TinPlatoon.COMBAT_HEIGHT - origin.y) / ray.y)
	var aim := Vector2(hit.x - player_position.x, hit.z - player_position.z)
	return aim.normalized() if aim.length() > 0.2 else Vector2.ZERO


func is_firing() -> bool:
	return _stick_firing() or (_mouse_active() and _screen.pointer_down)


func _stick_firing() -> bool:
	return _pad.right.value.length() >= FIRE_DEADZONE


func _mouse_active() -> bool:
	return _pad.right.touch_index < 0 and _pad.left.touch_index < 0 and _screen.pointer != Vector2.INF
