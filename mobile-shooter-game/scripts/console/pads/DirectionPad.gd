class_name DirectionPad
extends Control

signal tapped(direction: Vector2i)

const RADIUS := 112.0
const DEADZONE := 15.0

const CrossShader := preload("res://shaders/dpad.gdshader")
const SocketShader := preload("res://shaders/socket.gdshader")

var direction := Vector2i.ZERO
var touch_index := -1
var read_keys := true

var _touched := Vector2i.ZERO
var _tilt := Vector2.ZERO
var _socket := BakedRect.new()
var _cross := ColorRect.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2.ONE * RADIUS * 2.0
	_socket.shader = SocketShader
	_socket.size = size
	_socket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_socket)
	_cross.size = size
	_cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cross.material = MaterialFactory.shader(CrossShader, {&"size": size.x, &"reach": RADIUS * 0.75})
	add_child(_cross)


func _process(delta: float) -> void:
	if read_keys:
		var keys := Vector2i(
				int(ControlPad.axis(KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT)),
				int(ControlPad.axis(KEY_W, KEY_UP, KEY_S, KEY_DOWN)))
		_point(keys if _touched == Vector2i.ZERO else _touched)
	if _tilt != Vector2(direction):
		_tilt = _tilt.move_toward(direction, delta * PadButton.TRAVEL_SPEED)
		(_cross.material as ShaderMaterial).set_shader_parameter(&"tilt", _tilt)


func paint(shell: Color, cross: Color) -> void:
	_socket.set_uniforms({&"shell": shell, &"arrows": true})
	(_cross.material as ShaderMaterial).set_shader_parameter(&"color", cross)


# at is measured on this control. four directions, the thumb may roll between them
func press(index: int, at: Vector2) -> void:
	touch_index = index
	var from := at - size * 0.5
	if from.length() < DEADZONE:
		_touched = Vector2i.ZERO
	elif absf(from.x) > absf(from.y):
		_touched = Vector2i(int(signf(from.x)), 0)
	else:
		_touched = Vector2i(0, int(signf(from.y)))
	_point(_touched)


func release() -> void:
	touch_index = -1
	_touched = Vector2i.ZERO
	_point(_touched)


func _point(to: Vector2i) -> void:
	if to == direction:
		return
	direction = to
	if to != Vector2i.ZERO:
		tapped.emit(to)
