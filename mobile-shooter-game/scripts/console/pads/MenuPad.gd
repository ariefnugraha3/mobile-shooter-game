class_name MenuPad
extends ControlPad

# tactile menu controller shown whenever a minigame menu or modal is open:
# 4-way D-pad (UP / DOWN / LEFT / RIGHT) on the left, OK and CANCEL / BATAL buttons on the right

signal moved(dir: Vector2i)

const ACTION_RADIUS := 56.0
const REPEAT_AFTER := 0.38
const REPEAT_EVERY := 0.14

var cross := DirectionPad.new()
var ok := PadButton.round_button("OK", ACTION_RADIUS, 28)
var cancel := PadButton.round_button("CANCEL", ACTION_RADIUS, 19)

var _held_time := 0.0


func _init() -> void:
	super()
	cross.read_keys = false
	cross.tapped.connect(_on_cross_tapped)
	parts = [cross, ok, cancel]
	for part: Control in parts:
		add_child(part)
	resized.connect(_arrange)


func _process(delta: float) -> void:
	if cross.direction == Vector2i.ZERO:
		_held_time = 0.0
		return
	_held_time += delta
	if _held_time > REPEAT_AFTER:
		_held_time -= REPEAT_EVERY
		moved.emit(cross.direction)


func paint(skin: Dictionary) -> void:
	cross.paint(skin.left, skin.move)
	ok.paint(skin.fire, skin.print_side)
	cancel.paint(skin.fire, skin.print_side)


func reset() -> void:
	_held_time = 0.0
	cross.release()
	ok.release()
	cancel.release()


func press(index: int, at: Vector2) -> void:
	if at.x < size.x * 0.5:
		if cross.touch_index < 0:
			cross.press(index, at - cross.position)
	else:
		_nearest_action(at).hold(index, true)


func drag(index: int, at: Vector2) -> void:
	if cross.touch_index == index:
		cross.press(index, at - cross.position)


func lift(index: int) -> void:
	if cross.touch_index == index:
		cross.release()
		_held_time = 0.0
	ok.hold(index, false)
	cancel.hold(index, false)


func _on_cross_tapped(dir: Vector2i) -> void:
	_held_time = 0.0
	if dir != Vector2i.ZERO:
		moved.emit(dir)


func _nearest_action(at: Vector2) -> PadButton:
	return ok if at.distance_to(ok.get_rect().get_center()) < at.distance_to(cancel.get_rect().get_center()) else cancel


func _arrange() -> void:
	var middle := Vector2(left_x(0.25), size.y * 0.5 + 12.0)
	cross.position = middle - cross.size * 0.5
	var right_mid := Vector2(right_x(0.75), size.y * 0.5 + 12.0)
	ok.position = right_mid + Vector2(64, -26) - ok.size * 0.5
	cancel.position = right_mid + Vector2(-64, 28) - cancel.size * 0.5
