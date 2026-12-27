class_name SteeringWheel
extends Control

const RADIUS := 110.0
const SHADOW := 26.0
# how far it turns to each side
const LOCK := deg_to_rad(105.0)
const RETURN_SPEED := 7.0
const KEY_SPEED := 3.4

const WheelShader := preload("res://shaders/wheel.gdshader")
const SocketShader := preload("res://shaders/socket.gdshader")

var touch_index := -1
# -1 full left, 1 full right
var value: float:
	get:
		return _angle / LOCK

var _angle := 0.0
var _last := Vector2.ZERO
var _socket := BakedRect.new()
var _wheel := ColorRect.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2.ONE * RADIUS * 2.0
	_socket.shader = SocketShader
	_socket.size = size
	_socket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_socket)
	_wheel.size = size + Vector2.ONE * SHADOW * 2.0
	_wheel.position = -Vector2.ONE * SHADOW
	_wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wheel.material = MaterialFactory.shader(WheelShader, {&"size": _wheel.size.x, &"radius": RADIUS - 5.0})
	add_child(_wheel)


func _process(delta: float) -> void:
	if touch_index < 0:
		var keys := ControlPad.axis(KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT)
		_turn_to(move_toward(_angle, keys * LOCK, delta * LOCK * (RETURN_SPEED if keys == 0.0 else KEY_SPEED)))


func paint(shell: Color, rim: Color) -> void:
	_socket.set_uniforms({&"shell": shell, &"arrows": false})
	(_wheel.material as ShaderMaterial).set_shader_parameter(&"color", rim)


# at is measured on this control. the rim follows the thumb from wherever it was grabbed
func press(index: int, at: Vector2) -> void:
	touch_index = index
	_last = at - size * 0.5


func drag(at: Vector2) -> void:
	var now := at - size * 0.5
	var turned: float
	if minf(now.length(), _last.length()) > RADIUS * 0.4:
		turned = _last.angle_to(now)
	else:
		# too close to the hub for an angle, use the sideways part of the stroke
		turned = (now.x - _last.x) / RADIUS
	_last = now
	# past the lock nothing adds up, so turning back works at once
	_turn_to(clampf(_angle + turned, -LOCK, LOCK))


func release() -> void:
	touch_index = -1


func _turn_to(angle: float) -> void:
	if angle == _angle:
		return
	_angle = angle
	(_wheel.material as ShaderMaterial).set_shader_parameter(&"angle", angle)
