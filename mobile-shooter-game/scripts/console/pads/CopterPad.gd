class_name CopterPad
extends ControlPad

# the lever for the power stays where it is left, the stick leans the helicopter

var power := NotchLever.new(Airlift.NOTCHES, 152.0)
var stick := TouchStick.new("LEAN")

var _caption := ControlPad.print_label("POWER")
var _was_up := false
var _was_down := false


func _init() -> void:
	super()
	power.gear = 1.5
	stick.side = 1
	stick.anchor_left = 0.5
	stick.anchor_right = 1.0
	stick.anchor_bottom = 1.0
	parts = [power, stick]
	for part in parts:
		add_child(part)
	_caption.size.x = 160.0
	_caption.position = Vector2((power.size.x - 160.0) * 0.5, NotchLever.SLOT.y + 5.0)
	power.add_child(_caption)
	resized.connect(_arrange)


func _process(_delta: float) -> void:
	var up := Input.is_physical_key_pressed(KEY_W)
	var down := Input.is_physical_key_pressed(KEY_S)
	if up and not _was_up:
		power.notch += 1
	if down and not _was_down:
		power.notch -= 1
	power.set_key_state(int(up) - int(down))
	_was_up = up
	_was_down = down


func paint(skin: Dictionary) -> void:
	power.paint(skin.left, skin.move)
	stick.paint(skin.right, skin.fire, skin.print_side)
	_caption.add_theme_color_override("font_color", skin.print_side)


func reset() -> void:
	power.release()
	stick.release()


# x to the right, y forwards
func lean() -> Vector2:
	if stick.touch_index >= 0:
		return Vector2(stick.value.x, -stick.value.y)
	return Vector2(ControlPad.axis(KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D), ControlPad.axis(KEY_DOWN, KEY_DOWN, KEY_UP, KEY_UP)).limit_length(1.0)


func press(index: int, at: Vector2) -> void:
	if at.x < size.x * 0.5:
		if power.touch_index < 0:
			power.press(index, at.y - power.position.y)
	elif stick.touch_index < 0:
		stick.press(index, at - stick.position)


func drag(index: int, at: Vector2) -> void:
	if power.touch_index == index:
		power.drag(at.y - power.position.y)
	elif stick.touch_index == index:
		stick.drag(at - stick.position)


func lift(index: int) -> void:
	for part: Control in parts:
		if part.touch_index == index:
			part.release()


func _arrange() -> void:
	power.position = Vector2(left_x(0.24) - power.size.x * 0.5, size.y * 0.5 - NotchLever.SLOT.y * 0.5 + 6.0)
