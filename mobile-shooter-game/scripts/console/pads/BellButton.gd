class_name BellButton
extends Control

# the bell on the counter, rung by the knob on top

signal tapped

const DOME := 172.0
const KNOB := 62.0
const RISE := 9.0
const TRAVEL_SPEED := 9.0

const BellShader := preload("res://shaders/bell.gdshader")

var key := KEY_SPACE

var _holders: Dictionary = {}
var _push := 0.0
var _was_down := false
var _dome := BakedRect.new()
var _knob := BakedRect.new()
var _caption := ControlPad.print_label("RING")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2.ONE * DOME
	pivot_offset = size * 0.5
	for layer: BakedRect in [_dome, _knob]:
		layer.shader = BellShader
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(layer)
	_dome.size = size
	_knob.size = Vector2.ONE * KNOB
	_knob.set_uniforms({&"is_knob": true})
	_caption.size.x = DOME
	_caption.position.y = DOME + 4.0
	add_child(_caption)
	_sink()


func _process(delta: float) -> void:
	var is_down := Input.is_physical_key_pressed(key)
	if is_down != _was_down:
		_was_down = is_down
		hold(PadButton.KEYBOARD, is_down)
	var target := float(not _holders.is_empty())
	if _push != target:
		_push = move_toward(_push, target, delta * TRAVEL_SPEED)
		_sink()


func paint(shell: Color, cap: Color, ink: Color) -> void:
	_dome.set_uniforms({&"shell": shell, &"color": cap})
	_caption.add_theme_color_override("font_color", ink)


func hold(index: int, held: bool) -> void:
	if held and not _holders.has(index):
		_holders[index] = true
		_push = 1.0
		_sink()
		tapped.emit()
	elif not held:
		_holders.erase(index)


func release() -> void:
	_holders.clear()


func _sink() -> void:
	_knob.position = (size - _knob.size) * 0.5 - Vector2(0, RISE * (1.0 - _push))
