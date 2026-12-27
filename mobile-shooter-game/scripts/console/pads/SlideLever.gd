class_name SlideLever
extends Control

# grip on a rail. stays where it is left, like the lever of a real crane

const RAIL := Vector2(304, 108)
const GRIP := Vector2(78, 128)
const SHADOW := 26.0
const TRAVEL := 100.0
const KEY_SPEED := 2.6
const KEY_START := 0.6
const PUSH_SPEED := 14.0

const RailShader := preload("res://shaders/rail.gdshader")
const LeverShader := preload("res://shaders/lever.gdshader")

var touch_index := -1
# -1 full left, 1 full right
var value := 0.0:
	set(to):
		value = clampf(to, -1.0, 1.0)
		_grip.position.x = (size.x - _grip.size.x) * 0.5 + value * TRAVEL

var _last := 0.0
var _key_speed := 0.0
var _push := 0.0
var _rail := BakedRect.new()
var _grip := ColorRect.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(RAIL.x, GRIP.y)
	_rail.shader = RailShader
	_rail.size = RAIL
	_rail.position.y = (GRIP.y - RAIL.y) * 0.5
	_rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rail)
	_grip.size = GRIP + Vector2.ONE * SHADOW * 2.0
	_grip.position.y = -SHADOW
	_grip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grip.material = MaterialFactory.shader(LeverShader, {&"size": _grip.size, &"grip": GRIP})
	add_child(_grip)
	value = 0.0


func _process(delta: float) -> void:
	var keys := ControlPad.axis(KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT) if touch_index < 0 else 0.0
	# a short tap moves it a little, holding the key goes faster
	_key_speed = minf(maxf(_key_speed, KEY_START) + delta * 6.0, KEY_SPEED) if keys != 0.0 else 0.0
	if keys != 0.0:
		value += keys * _key_speed * delta
	var target := float(touch_index >= 0)
	if _push != target:
		_push = move_toward(_push, target, delta * PUSH_SPEED)
		(_grip.material as ShaderMaterial).set_shader_parameter(&"push", _push)


func paint(shell: Color, grip: Color) -> void:
	_rail.set_uniforms({&"shell": shell})
	(_grip.material as ShaderMaterial).set_shader_parameter(&"color", grip)


# the grip follows the thumb from wherever it was put down, x is measured on this control
func press(index: int, x: float) -> void:
	touch_index = index
	_last = x


func drag(x: float) -> void:
	# past the end nothing adds up, so going back works at once
	value += (x - _last) / TRAVEL
	_last = x


func release() -> void:
	touch_index = -1
