class_name PullCord
extends ColorRect

# a handle on a cord. any touch pulls it, further down pulls harder

const AREA := Vector2(130, 200)
const HANG := 78.0
const FIRST_PULL := 34.0
const REACH := 74.0
const EASE := 18.0

const CordShader := preload("res://shaders/cord.gdshader")

var touch_index := -1
var is_key_held := false
var is_pulled: bool:
	get:
		return touch_index >= 0 or is_key_held

var _from := 0.0
var _pull := 0.0
var _shown := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = AREA
	material = MaterialFactory.shader(CordShader, {&"size": AREA, &"handle_y": HANG})


func _process(delta: float) -> void:
	is_key_held = Input.is_physical_key_pressed(KEY_H)
	var target := (_pull if touch_index >= 0 else FIRST_PULL) if is_pulled else 0.0
	if _shown == target:
		return
	_shown = lerpf(_shown, target, 1.0 - exp(-delta * EASE))
	if absf(_shown - target) < 0.2:
		_shown = target
	(material as ShaderMaterial).set_shader_parameter(&"handle_y", HANG + _shown)


func paint(handle: Color) -> void:
	(material as ShaderMaterial).set_shader_parameter(&"color", handle)


func press(index: int, y: float) -> void:
	touch_index = index
	_from = y
	_pull = FIRST_PULL


func drag(y: float) -> void:
	_pull = clampf(FIRST_PULL + y - _from, FIRST_PULL * 0.6, REACH)


func release() -> void:
	touch_index = -1
