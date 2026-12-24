class_name ControlPad
extends Control

# the controls on the deck. every cartridge brings the set that fits its game.
# touches are read directly because only the first finger is emulated as a mouse

const MOUSE := 1000
const SWAP_TIME := 0.2

# SELECT and START reach into the deck, touches on them are theirs
var pills: Array[PillButton] = []
# what sinks into the shell and rises out of it when cartridges change
var parts: Array[Control] = []
# the lower left corner is needed for keys, so the speaker holes there stay away
var takes_corner := false

var _tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _enter_tree() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func paint(_skin: Dictionary) -> void:
	pass


# lets go of everything
func reset() -> void:
	pass


# at is measured on the pad
func press(_index: int, _at: Vector2) -> void:
	pass


func drag(_index: int, _at: Vector2) -> void:
	pass


func lift(_index: int) -> void:
	pass


func enter() -> void:
	_scale_parts(Vector2.ZERO, Vector2.ONE, Tween.EASE_OUT)


func leave() -> void:
	set_process_input(false)
	reset()
	_scale_parts(Vector2.ONE, Vector2.ZERO, Tween.EASE_IN)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_touch(event.index, event.position, event.pressed and not event.canceled)
	elif event is InputEventScreenDrag:
		drag(event.index, event.position - global_position)
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_touch(MOUSE, event.position, event.pressed)
		elif event is InputEventMouseMotion:
			drag(MOUSE, event.position - global_position)


func _touch(index: int, at: Vector2, pressed: bool) -> void:
	if not pressed:
		lift(index)
	elif get_global_rect().has_point(at) and not pills.any(func(pill: PillButton) -> bool: return pill.covers(at)):
		press(index, at - global_position)


func _scale_parts(from: Vector2, to: Vector2, ease_type: Tween.EaseType) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(ease_type)
	for i in parts.size():
		parts[i].scale = from
		_tween.tween_property(parts[i], "scale", to, SWAP_TIME).set_delay(i * 0.05)


# prints on the shell next to a control
static func print_label(text: String, font_size := 17) -> Label:
	var label := Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", UiStyle.print_font(0.0, 2))
	label.add_theme_font_size_override("font_size", font_size)
	return label


static func axis(negative: Key, negative_alt: Key, positive: Key, positive_alt: Key) -> float:
	var result := 0.0
	if Input.is_physical_key_pressed(negative) or Input.is_physical_key_pressed(negative_alt):
		result -= 1.0
	if Input.is_physical_key_pressed(positive) or Input.is_physical_key_pressed(positive_alt):
		result += 1.0
	return result
