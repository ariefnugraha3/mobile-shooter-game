class_name ButtonPad
extends ControlPad

# cross on the left, two buttons on the right

const BUTTON_RADIUS := 42.0

var cross := DirectionPad.new()
var a := PadButton.round_button("A", BUTTON_RADIUS)
var b := PadButton.round_button("B", BUTTON_RADIUS)


func _init() -> void:
	super()
	a.keys = [KEY_ENTER, KEY_SPACE, KEY_Z]
	b.keys = [KEY_X, KEY_BACKSPACE]
	parts = [cross, a, b]
	for part in parts:
		add_child(part)
	resized.connect(_arrange)


func paint(skin: Dictionary) -> void:
	cross.paint(skin.left, skin.move)
	for button: PadButton in [a, b]:
		button.paint(skin.fire, skin.print_side)


func reset() -> void:
	cross.release()
	a.release()
	b.release()


func press(index: int, at: Vector2) -> void:
	if at.x < size.x * 0.5:
		if cross.touch_index < 0:
			cross.press(index, at - cross.position)
	else:
		_nearest(at).hold(index, true)


func drag(index: int, at: Vector2) -> void:
	if cross.touch_index == index:
		cross.press(index, at - cross.position)


func lift(index: int) -> void:
	if cross.touch_index == index:
		cross.release()
	a.hold(index, false)
	b.hold(index, false)


func _nearest(at: Vector2) -> PadButton:
	return a if at.distance_to(a.get_rect().get_center()) < at.distance_to(b.get_rect().get_center()) else b


func _arrange() -> void:
	var middle := Vector2(size.x * 0.25, size.y * 0.5 + 8.0)
	cross.position = middle - cross.size * 0.5
	middle.x = size.x * 0.75
	a.position = middle + Vector2(56, -30) - a.size * 0.5
	b.position = middle + Vector2(-56, 24) - b.size * 0.5
