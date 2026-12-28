class_name PadButton
extends ColorRect

# a button or pedal on the deck. any number of fingers may rest on it, a key counts as one

signal tapped

const KEYBOARD := 2000
const TRAVEL_SPEED := 14.0

const CapShader := preload("res://shaders/button_cap.gdshader")
const PedalShader := preload("res://shaders/pedal.gdshader")

var is_held: bool:
	get:
		return not _holders.is_empty()
var keys: Array[Key] = []

var _holders: Dictionary = {}
var _push := 0.0
var _caption: Label
var _letter: Label


static func round_button(letter: String, radius: float, font_size := 34) -> PadButton:
	var button := PadButton.new()
	button.size = Vector2.ONE * (radius + 18.0) * 2.0
	button.material = MaterialFactory.shader(CapShader, {&"size": button.size.x, &"radius": radius})
	button._letter = ControlPad.print_label(letter, font_size)
	button._letter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button._letter.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	button.add_child(button._letter)
	return button


static func pedal(area: Vector2) -> PadButton:
	var button := PadButton.new()
	button.size = area
	button.material = MaterialFactory.shader(PedalShader, {&"size": area})
	return button


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if not keys.is_empty():
		var key_down := false
		for key in keys:
			if Input.is_physical_key_pressed(key):
				key_down = true
				break
		hold(KEYBOARD, key_down)
	var target := float(is_held)
	if _push != target:
		_push = move_toward(_push, target, delta * TRAVEL_SPEED)
		(material as ShaderMaterial).set_shader_parameter(&"push", _push)


# what the button does in this game, printed below it
func set_caption(text: String) -> void:
	if _caption == null:
		_caption = ControlPad.print_label("")
		add_child(_caption)
	ControlPad.set_print_text(_caption, text)
	_caption.size.x = 160.0
	_caption.position = Vector2((size.x - 160.0) * 0.5, size.y - (12.0 if _letter else -4.0))


func paint(color: Color, ink: Color) -> void:
	(material as ShaderMaterial).set_shader_parameter(&"color", color)
	if _letter:
		_letter.add_theme_color_override("font_color", ink_on(color))
	if _caption:
		_caption.add_theme_color_override("font_color", ink)


# for what is written on a button of this colour
static func ink_on(color: Color) -> Color:
	return color.lightened(0.45) if color.get_luminance() < 0.6 else color.darkened(0.55)


func hold(index: int, held: bool) -> void:
	if held == _holders.has(index):
		return
	if held:
		var was_held := is_held
		_holders[index] = true
		if not was_held:
			tapped.emit()
	else:
		_holders.erase(index)


func is_held_by(index: int) -> bool:
	return _holders.has(index)


func release() -> void:
	_holders.clear()
