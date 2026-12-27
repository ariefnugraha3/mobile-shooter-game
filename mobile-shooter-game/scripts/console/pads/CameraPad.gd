class_name CameraPad
extends ControlPad

# the back of a camera: a pane to point it with, a wheel to zoom and the shutter

const PANE := Vector2(334, 226)
const WHEEL := Vector2(92, 196)
const BUTTON_RADIUS := 62.0
# how far a thumb pushes the wheel from one end to the other, and how much a rib is
const ZOOM_STROKE := 230.0
const RIB := 24.0
const KEY_SPEED := 1.5

const FocusShader := preload("res://shaders/focus.gdshader")
const RollerShader := preload("res://shaders/roller.gdshader")

# 0 is wide, 1 is close
var zoom := 0.0
var shutter := PadButton.round_button("", BUTTON_RADIUS)

var _pane := ColorRect.new()
var _wheel := ColorRect.new()
var _prints: Array[Label] = [ControlPad.print_label("ZOOM"), ControlPad.print_label("SHUTTER")]
var _pointer := -1
var _roller := -1
var _at := Vector2.ZERO
var _roll := 0.0
var _slide := Vector2.ZERO
var _taken := Vector2.ZERO
var _push := Vector2.ZERO


func _init() -> void:
	super()
	takes_corner = true
	parts = [_pane, _wheel, shutter]
	for area: Array in [[_pane, PANE, FocusShader], [_wheel, WHEEL, RollerShader]]:
		var part: ColorRect = area[0]
		part.size = area[1]
		part.pivot_offset = part.size * 0.5
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.material = MaterialFactory.shader(area[2], {&"size": area[1]})
		add_child(part)
	shutter.keys = [KEY_SPACE]
	shutter.pivot_offset = shutter.size * 0.5
	add_child(shutter)
	for label in _prints:
		label.size.x = 140.0
		add_child(label)
	resized.connect(_arrange)


func _process(delta: float) -> void:
	var keys := Vector2(ControlPad.axis(KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D), ControlPad.axis(KEY_DOWN, KEY_S, KEY_UP, KEY_W))
	if keys != Vector2.ZERO:
		_taken += keys * KEY_SPEED * delta
	var closer := ControlPad.axis(KEY_Q, KEY_PAGEDOWN, KEY_E, KEY_PAGEUP)
	if closer != 0.0:
		_zoom_by(closer * delta * 0.9)
	var target := Vector2(float(_pointer >= 0), float(_roller >= 0))
	if _push != target:
		_push = _push.move_toward(target, delta * 9.0)
		_tint(_pane, &"push", _push.x)
		_tint(_wheel, &"push", _push.y)


func paint(skin: Dictionary) -> void:
	var accent: Color = skin.fire if skin.fire.get_luminance() > 0.24 else skin.right
	_tint(_pane, &"field", skin.left)
	_tint(_wheel, &"field", skin.mid)
	_tint(_wheel, &"color", accent)
	shutter.paint(accent, skin.print_side)
	for label in _prints:
		label.add_theme_color_override("font_color", skin.print_side)


func reset() -> void:
	_pointer = -1
	_roller = -1
	_taken = Vector2.ZERO
	shutter.release()


# how far the camera was turned since the last call, 1 is half a pane. to the right and up are
# positive
func take() -> Vector2:
	var by := _taken
	_taken = Vector2.ZERO
	return by


func press(index: int, at: Vector2) -> void:
	var zoom_split := (_pane.position.x + PANE.x + _wheel.position.x) * 0.5
	if at.x > shutter.position.x + 8.0:
		shutter.hold(index, true)
	elif at.x > zoom_split:
		if _roller < 0:
			_roller = index
			_roll = at.y
	elif _pointer < 0:
		_pointer = index
		_at = at
		_tint(_pane, &"thumb", at - _pane.position - PANE * 0.5)


func drag(index: int, at: Vector2) -> void:
	if index == _pointer:
		# the thumb takes the camera along, not the picture
		var by := at - _at
		_at = at
		_taken += Vector2(by.x, -by.y) / (PANE.y * 0.5)
		_slide += by
		_tint(_pane, &"slide", _slide)
		_tint(_pane, &"thumb", at - _pane.position - PANE * 0.5)
	elif index == _roller:
		_zoom_by((_roll - at.y) / ZOOM_STROKE)
		_roll = at.y


func lift(index: int) -> void:
	if index == _pointer:
		_pointer = -1
	elif index == _roller:
		_roller = -1
	else:
		shutter.hold(index, false)


func _zoom_by(amount: float) -> void:
	zoom = clampf(zoom + amount, 0.0, 1.0)
	_tint(_wheel, &"turn", zoom * ZOOM_STROKE / RIB)


func _tint(part: ColorRect, key: StringName, value: Variant) -> void:
	(part.material as ShaderMaterial).set_shader_parameter(key, value)


func _arrange() -> void:
	var middle := 46.0 + (size.y - 46.0) * 0.5
	_pane.position = Vector2(18.0, middle - PANE.y * 0.5 - 1.0)
	_wheel.position = Vector2(right_x(0.5) + 24.0, middle - WHEEL.y * 0.5 - 14.0)
	shutter.position = Vector2(size.x - 24.0 - shutter.size.x, middle - 26.0 - shutter.size.y * 0.5)
	_prints[0].position = Vector2(_wheel.position.x + WHEEL.x * 0.5 - 70.0, _wheel.position.y + WHEEL.y + 2.0)
	_prints[1].position = Vector2(shutter.position.x + shutter.size.x * 0.5 - 70.0, shutter.position.y + shutter.size.y - 8.0)
