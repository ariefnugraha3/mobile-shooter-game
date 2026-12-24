class_name GripBar
extends ColorRect

# a trapeze to hold on to. it leans the way the thumb slides, from wherever it was put down

const AREA := Vector2(560, 176)
const REACH := 96.0
const SNAP := 20.0

const GripShader := preload("res://shaders/grip.gdshader")

var touch_index := -1
# -1 all the way to the left, 1 to the right
var value := 0.0
var is_held: bool:
	get:
		return touch_index >= 0 or _is_key_down

var _from := 0.0
var _shown := 0.0
var _push := 0.0
var _is_key_down := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = AREA
	pivot_offset = AREA * 0.5
	material = MaterialFactory.shader(GripShader, {&"size": AREA})


func _process(delta: float) -> void:
	if touch_index < 0:
		var way := ControlPad.axis(KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D)
		_is_key_down = way != 0.0 or Input.is_physical_key_pressed(KEY_SPACE)
		value = way
	var paint: ShaderMaterial = material
	if _shown != value:
		_shown = lerpf(_shown, value, 1.0 - exp(-delta * SNAP))
		if absf(_shown - value) < 0.003:
			_shown = value
		paint.set_shader_parameter(&"lean", _shown)
	var target := float(is_held)
	if _push != target:
		_push = move_toward(_push, target, delta * 10.0)
		paint.set_shader_parameter(&"push", _push)


func paint(field: Color, tape: Color) -> void:
	(material as ShaderMaterial).set_shader_parameter(&"field", field)
	(material as ShaderMaterial).set_shader_parameter(&"color", tape)


func press(index: int, x: float) -> void:
	touch_index = index
	_from = x
	value = 0.0


# past the end nothing adds up, so going back works at once
func drag(x: float) -> void:
	_from = clampf(_from, x - REACH, x + REACH)
	value = (x - _from) / REACH


func release() -> void:
	touch_index = -1
	_is_key_down = false
	value = 0.0
