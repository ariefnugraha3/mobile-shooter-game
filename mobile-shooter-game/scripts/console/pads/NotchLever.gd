class_name NotchLever
extends Control

# upright lever. one kind clicks into notches and stays there, more is further up.
# the other is pulled down against a spring and goes back when the thumb leaves it

const SLOT := Vector2(104, 206)
const GRIP := Vector2(128, 60)
const SHADOW := 26.0
const TRAVEL := 66.0
const PUSH_SPEED := 14.0
const SPRING_SPEED := 7.0
const EASE := 22.0
# how much of the way to the next notch the grip gives before it clicks
const GIVE := 0.3

const RailShader := preload("res://shaders/rail.gdshader")
const LeverShader := preload("res://shaders/lever.gdshader")

var touch_index := -1
# how far the thumb goes for each step of the grip, for levers with many notches
var gear := 1.0
# 0 for the spring kind
var notches := 0
var notch: int:
	get:
		return roundi(value * notches)
	set(to):
		value = clampf(float(to) / notches, 0.0, 1.0)
# 0 to 1
var value := 0.0

var _last := 0.0
var _shown := 0.0
var _push := 0.0
var _slot := BakedRect.new()
var _grip := ColorRect.new()


func _init(notch_count: int) -> void:
	notches = notch_count
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(GRIP.x, SLOT.y)
	_slot.shader = RailShader
	_slot.size = SLOT
	_slot.position.x = (GRIP.x - SLOT.x) * 0.5
	_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_slot)
	_grip.size = GRIP + Vector2.ONE * SHADOW * 2.0
	_grip.position.x = -SHADOW
	_grip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grip.material = MaterialFactory.shader(LeverShader, {&"size": _grip.size, &"grip": GRIP, &"upright": true})
	add_child(_grip)
	_place()


func _process(delta: float) -> void:
	var target := value
	if notches > 0:
		target = lerpf(float(notch) / notches, value, GIVE)
	elif touch_index < 0:
		value = move_toward(value, 0.0, delta * SPRING_SPEED)
	if _shown != target:
		_shown = lerpf(_shown, target, 1.0 - exp(-delta * EASE))
		if absf(_shown - target) < 0.002:
			_shown = target
		_place()
	var push := float(touch_index >= 0)
	if _push != push:
		_push = move_toward(_push, push, delta * PUSH_SPEED)
		(_grip.material as ShaderMaterial).set_shader_parameter(&"push", _push)


func paint(shell: Color, grip: Color) -> void:
	_slot.set_uniforms({&"shell": shell, &"upright": true, &"middle_tick": notches % 2 == 0,
			&"tick_gap": TRAVEL * 2.0 / notches if notches > 0 else TRAVEL / 3.0})
	(_grip.material as ShaderMaterial).set_shader_parameter(&"color", grip)


# the grip follows the thumb from wherever it was put down, y is measured on this control
func press(index: int, y: float) -> void:
	touch_index = index
	_last = y


func drag(y: float) -> void:
	var moved := (y - _last) / (TRAVEL * 2.0 * gear)
	_last = y
	# past the end nothing adds up, so going back works at once
	value = clampf(value + (-moved if notches > 0 else moved), 0.0, 1.0)


func release() -> void:
	touch_index = -1
	if notches > 0:
		value = float(notch) / notches


func _place() -> void:
	var down := _shown * 2.0 - 1.0
	_grip.position.y = (size.y - _grip.size.y) * 0.5 + (-down if notches > 0 else down) * TRAVEL
