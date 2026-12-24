class_name SlingShot
extends ColorRect

# a pouch on two rubber bands. the pull starts where the thumb lands, so that it need not look

signal let_go(pull: Vector2)

const AREA := Vector2(356, 234)
const REST := Vector2(178, 42)
const REACH := Vector2(132, 154)
# less than this is a change of mind
const LEAST := 0.05
const SNAP := 26.0
const KEY_SPEED := 0.75

const SlingShader := preload("res://shaders/sling.gdshader")

var touch_index := -1
# x to the side, y down, both as a share of the reach
var pull := Vector2.ZERO
var is_pulled: bool:
	get:
		return (touch_index >= 0 or _is_key_down) and pull.y >= LEAST

var _from := Vector2.ZERO
var _shown := Vector2.ZERO
var _is_key_down := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = AREA
	pivot_offset = AREA * 0.5
	material = MaterialFactory.shader(SlingShader, {&"size": AREA, &"rest": REST, &"pouch": REST})


func _process(delta: float) -> void:
	_read_keys(delta)
	if _shown == pull:
		return
	_shown = _shown.lerp(pull, 1.0 - exp(-delta * (SNAP if touch_index < 0 else 40.0)))
	if _shown.distance_to(pull) < 0.004:
		_shown = pull
	(material as ShaderMaterial).set_shader_parameter(&"pouch", REST + _shown * REACH)


func paint(field: Color, pouch: Color) -> void:
	(material as ShaderMaterial).set_shader_parameter(&"field", field)
	(material as ShaderMaterial).set_shader_parameter(&"color", pouch)


# at is measured on the sling
func press(index: int, at: Vector2) -> void:
	touch_index = index
	# there has to be room for a full pull below
	_from = Vector2(clampf(at.x, REACH.x * 0.7, AREA.x - REACH.x * 0.7), clampf(at.y, 0.0, AREA.y - 10.0 - REACH.y))
	drag(at)
	_hold(true)


func drag(at: Vector2) -> void:
	var way := (at - _from) / REACH
	pull = Vector2(clampf(way.x, -1.0, 1.0), clampf(way.y, 0.0, 1.0))


func lift() -> void:
	touch_index = -1
	_loose()


# without a shot
func release() -> void:
	touch_index = -1
	_is_key_down = false
	pull = Vector2.ZERO
	_hold(false)


func _loose() -> void:
	var last := pull
	release()
	if last.y >= LEAST:
		let_go.emit(last)


func _hold(is_held: bool) -> void:
	(material as ShaderMaterial).set_shader_parameter(&"held", float(is_held))


# holding the key pulls further and further, the arrows aim
func _read_keys(delta: float) -> void:
	var is_down := Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_DOWN)
	if is_down:
		_is_key_down = true
		var side := ControlPad.axis(KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D)
		pull = Vector2(clampf(pull.x - side * KEY_SPEED * 1.4 * delta, -1.0, 1.0), minf(pull.y + KEY_SPEED * delta, 1.0))
	elif _is_key_down:
		_is_key_down = false
		_loose()
