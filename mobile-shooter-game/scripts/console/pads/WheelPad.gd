class_name WheelPad
extends ControlPad

# steering wheel on the left, two pedals on the right

var wheel := SteeringWheel.new()
var brake := PadButton.pedal(Vector2(112, 146))
var gas := PadButton.pedal(Vector2(112, 200))


func _init() -> void:
	super()
	gas.keys = [KEY_W, KEY_UP]
	brake.keys = [KEY_S, KEY_DOWN, KEY_SPACE]
	parts = [wheel, brake, gas]
	for part in parts:
		add_child(part)
	brake.set_caption("BRAKE")
	gas.set_caption("GAS")
	resized.connect(_arrange)


func paint(skin: Dictionary) -> void:
	wheel.paint(skin.left, skin.move)
	for pedal: PadButton in [brake, gas]:
		pedal.paint(skin.fire, skin.print_side)


func reset() -> void:
	wheel.release()
	gas.release()
	brake.release()


func press(index: int, at: Vector2) -> void:
	if at.x < size.x * 0.5:
		if wheel.touch_index < 0:
			wheel.press(index, at - wheel.position)
	else:
		_step_on(index, at)


# a thumb may slide from one pedal to the other
func drag(index: int, at: Vector2) -> void:
	if wheel.touch_index == index:
		wheel.drag(at - wheel.position)
	elif gas.is_held_by(index) or brake.is_held_by(index):
		_step_on(index, at)


func lift(index: int) -> void:
	if wheel.touch_index == index:
		wheel.release()
	gas.hold(index, false)
	brake.hold(index, false)


func _step_on(index: int, at: Vector2) -> void:
	var is_gas := at.x > (brake.get_rect().end.x + gas.position.x) * 0.5
	gas.hold(index, is_gas)
	brake.hold(index, not is_gas)


func _arrange() -> void:
	wheel.position = Vector2(size.x * 0.25, size.y * 0.5 + 8.0) - wheel.size * 0.5
	var middle := size.x * 0.75
	var floor_y := size.y * 0.5 + 102.0
	brake.position = Vector2(middle - 8.0 - brake.size.x, floor_y - brake.size.y)
	gas.position = Vector2(middle + 8.0, floor_y - gas.size.y)
