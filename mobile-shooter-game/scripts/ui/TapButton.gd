class_name TapButton
extends Button

# touches and clicks are read directly. only the first finger is emulated as a
# mouse, and Button ignores clicks inside the picture because it never sees a hover

signal tapped

# widens the touch target without changing the drawn size
var touch_margin := 0.0


func covers(at: Vector2) -> bool:
	return is_visible_in_tree() and get_global_rect().grow(touch_margin).has_point(at)


func _input(event: InputEvent) -> void:
	var is_click: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT \
			and event.device != InputEvent.DEVICE_ID_EMULATION
	if disabled or not (is_click or event is InputEventScreenTouch) or not event.pressed:
		return
	if covers(event.position):
		get_viewport().set_input_as_handled()
		tapped.emit()
