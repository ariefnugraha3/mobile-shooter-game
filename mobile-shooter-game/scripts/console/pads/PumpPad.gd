class_name PumpPad
extends ControlPad

# a lever that turns the nozzle, and two pedals side by side to pump with

signal pumped(side: int)

const PEDAL := Vector2(140, 206)
const PEDAL_GAP := 152.0

var lever := SlideLever.new()
var left := PadButton.pedal(PEDAL)
var right := PadButton.pedal(PEDAL)

var _captions: Array[Label] = []


func _init() -> void:
	super()
	left.keys = [KEY_J, KEY_Z]
	right.keys = [KEY_K, KEY_X]
	left.tapped.connect(func() -> void: pumped.emit(-1))
	right.tapped.connect(func() -> void: pumped.emit(1))
	parts = [lever, left, right]
	for part in parts:
		add_child(part)
	var aim := ControlPad.print_label("AIM")
	aim.size.x = 160.0
	aim.position = Vector2((lever.size.x - 160.0) * 0.5, lever.size.y + 6.0)
	lever.add_child(aim)
	var pump := ControlPad.print_label("PUMP")
	pump.size.x = 260.0
	pump.position = Vector2((PEDAL.x + PEDAL_GAP - 260.0) * 0.5, PEDAL.y + 2.0)
	left.add_child(pump)
	_captions = [aim, pump]
	resized.connect(_arrange)


func is_held() -> bool:
	return left.is_held or right.is_held


func paint(skin: Dictionary) -> void:
	lever.paint(skin.left, skin.move)
	for pedal: PadButton in [left, right]:
		pedal.paint(skin.fire, skin.print_side)
	for label in _captions:
		label.add_theme_color_override("font_color", skin.print_side)


func reset() -> void:
	lever.release()
	left.release()
	right.release()


func press(index: int, at: Vector2) -> void:
	if at.x >= size.x * 0.5:
		_step_on(index, at)
	elif lever.touch_index < 0:
		lever.press(index, at.x - lever.position.x)


# a thumb may roll from one pedal to the other
func drag(index: int, at: Vector2) -> void:
	if lever.touch_index == index:
		lever.drag(at.x - lever.position.x)
	elif left.is_held_by(index) or right.is_held_by(index):
		_step_on(index, at)


func lift(index: int) -> void:
	if lever.touch_index == index:
		lever.release()
	left.hold(index, false)
	right.hold(index, false)


func _step_on(index: int, at: Vector2) -> void:
	var is_left := at.x < right.position.x - (PEDAL_GAP - PEDAL.x) * 0.5
	left.hold(index, is_left)
	right.hold(index, not is_left)


func _arrange() -> void:
	lever.position = Vector2(left_x(0.25), size.y * 0.5 + 4.0) - lever.size * 0.5
	var middle := Vector2(right_x(0.75), size.y * 0.5 + 10.0)
	left.position = middle + Vector2(-PEDAL_GAP * 0.5, 0) - PEDAL * 0.5
	right.position = middle + Vector2(PEDAL_GAP * 0.5, 0) - PEDAL * 0.5
