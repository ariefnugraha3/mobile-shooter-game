class_name LineReel
extends ColorRect

# a taut string that comes in from the sky and winds up on a tin can. pulling it down by hand
# brings it in, letting go lets it run. games take the strokes made since they last asked

const AREA := Vector2(270, 236)
# one stroke of the hand
const STROKE := 200.0
const KEY_SPEED := 2.2
const RUN := 90.0

const ReelShader := preload("res://shaders/line_reel.gdshader")

var touch_index := -1
var is_held: bool:
	get:
		return touch_index >= 0 or _is_key_down

var _strokes := 0.0
var _last := 0.0
var _way := 0.0
var _is_key_down := false
var _push := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = AREA
	pivot_offset = AREA * 0.5
	material = MaterialFactory.shader(ReelShader, {&"size": AREA})


func _process(delta: float) -> void:
	_read_keys(delta)
	if not is_held:
		_way = fposmod(_way - RUN * delta, 64.0 * 100.0)
	var paint: ShaderMaterial = material
	paint.set_shader_parameter(&"way", _way)
	var target := float(is_held)
	if _push != target:
		_push = move_toward(_push, target, delta * 10.0)
		paint.set_shader_parameter(&"push", _push)


func paint(field: Color, can: Color) -> void:
	(material as ShaderMaterial).set_shader_parameter(&"field", field)
	(material as ShaderMaterial).set_shader_parameter(&"color", can)


# at is measured on this control
func press(index: int, at: Vector2) -> void:
	touch_index = index
	_last = at.y
	(material as ShaderMaterial).set_shader_parameter(&"thumb", at.y)


func drag(at: Vector2) -> void:
	_pull(at.y - _last)
	_last = at.y
	(material as ShaderMaterial).set_shader_parameter(&"thumb", at.y)


func release() -> void:
	touch_index = -1
	_is_key_down = false
	_strokes = 0.0


func let_go() -> void:
	touch_index = -1


# strokes since the last call, down is positive
func take() -> float:
	var taken := _strokes
	_strokes = 0.0
	return taken


func _pull(by: float) -> void:
	_strokes += by / STROKE
	_way = fposmod(_way + by, 64.0 * 100.0)


# space only holds, the arrows pull and let out
func _read_keys(delta: float) -> void:
	var way := ControlPad.axis(KEY_UP, KEY_W, KEY_DOWN, KEY_S) if touch_index < 0 else 0.0
	_is_key_down = way != 0.0 or Input.is_physical_key_pressed(KEY_SPACE)
	if way != 0.0:
		_pull(way * KEY_SPEED * STROKE * delta)
		(material as ShaderMaterial).set_shader_parameter(&"thumb", AREA.y * 0.42)
