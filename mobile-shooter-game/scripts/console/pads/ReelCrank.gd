class_name ReelCrank
extends Control

# a crank without an end stop. games take the turns made since they last asked

const RADIUS := 110.0
const SHADOW := 26.0
# this close to the hub a stroke says little about the angle
const HUB := 34.0
const KEY_SPEED := 2.0
const PUSH_SPEED := 14.0
# how fast the knob slides under the thumb after a grab
const CATCH_UP := 16.0

const CrankShader := preload("res://shaders/crank.gdshader")
const SocketShader := preload("res://shaders/socket.gdshader")

var touch_index := -1

var _turns := 0.0
var _angle := 0.0
var _last := Vector2.ZERO
var _key_speed := 0.0
var _push := 0.0
var _socket := BakedRect.new()
var _crank := ColorRect.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2.ONE * RADIUS * 2.0
	_socket.shader = SocketShader
	_socket.size = size
	_socket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_socket)
	_crank.size = size + Vector2.ONE * SHADOW * 2.0
	_crank.position = -Vector2.ONE * SHADOW
	_crank.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crank.material = MaterialFactory.shader(CrankShader, {&"size": _crank.size.x, &"radius": RADIUS - 7.0, &"orbit": RADIUS * 0.56})
	add_child(_crank)


func _process(delta: float) -> void:
	var keys := ControlPad.axis(KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT) if touch_index < 0 else 0.0
	_key_speed = move_toward(_key_speed, keys * KEY_SPEED, delta * KEY_SPEED * 6.0)
	if _key_speed != 0.0:
		turn(_key_speed * delta)
	elif touch_index >= 0 and _last.length() > HUB:
		_show(lerp_angle(_angle, _last.angle() + PI * 0.5, 1.0 - exp(-delta * CATCH_UP)))
	var target := float(touch_index >= 0)
	if _push != target:
		_push = move_toward(_push, target, delta * PUSH_SPEED)
		(_crank.material as ShaderMaterial).set_shader_parameter(&"push", _push)


func paint(shell: Color, disc: Color, grip: Color) -> void:
	_socket.set_uniforms({&"shell": shell, &"arrows": false})
	(_crank.material as ShaderMaterial).set_shader_parameter(&"color", disc)
	(_crank.material as ShaderMaterial).set_shader_parameter(&"grip", grip)


# at is measured on this control. it turns with the thumb from wherever it was grabbed
func press(index: int, at: Vector2) -> void:
	touch_index = index
	_last = at - size * 0.5


func drag(at: Vector2) -> void:
	var now := at - size * 0.5
	if minf(now.length(), _last.length()) > HUB:
		turn(_last.angle_to(now) / TAU)
	else:
		turn(_last.cross(now) / (HUB * HUB) / TAU)
	_last = now


func release() -> void:
	touch_index = -1


# whole turns, clockwise is positive
func turn(turns: float) -> void:
	_turns += turns
	_show(_angle + turns * TAU)


func take() -> float:
	var taken := _turns
	_turns = 0.0
	return taken


func _show(angle: float) -> void:
	_angle = fposmod(angle, TAU)
	(_crank.material as ShaderMaterial).set_shader_parameter(&"angle", _angle)
