class_name ThrottlePad
extends ControlPad

# the cab of a steam engine: throttle on the left, brake on the right, whistle in between

const NOTCHES := 3
# how much of the deck belongs to each lever
const LEVER_SHARE := 0.38
# the brake key pulls slowly, so that it can be let go in time
const KEY_BRAKE_FROM := 0.3
const KEY_BRAKE_SPEED := 0.45

var throttle := NotchLever.new(NOTCHES, 148.0)
var brake := NotchLever.new(0, 148.0)
var cord := PullCord.new()

var _captions: Array[Label] = []
var _was_up := false
var _was_down := false


func _init() -> void:
	super()
	brake.hold_start = 0.28
	brake.hold_speed = 0.52
	parts = [throttle, cord, brake]
	for part in parts:
		add_child(part)
	for entry: Array in [[throttle, "THROTTLE"], [cord, "WHISTLE"], [brake, "BRAKE"]]:
		var label := ControlPad.print_label(entry[1])
		label.size.x = 160.0
		label.position = Vector2((entry[0].size.x - 160.0) * 0.5, NotchLever.SLOT.y + 5.0)
		entry[0].add_child(label)
		_captions.append(label)
	resized.connect(_arrange)


func _process(delta: float) -> void:
	var up := Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)
	var down := Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)
	if up and not _was_up:
		throttle.notch += 1
	if down and not _was_down:
		throttle.notch -= 1
	throttle.set_key_state(int(up) - int(down))
	_was_up = up
	_was_down = down
	var key_brake := Input.is_physical_key_pressed(KEY_SPACE)
	brake.set_key_state(0, key_brake)
	if key_brake and brake.touch_index < 0:
		brake.value = clampf(maxf(brake.value, KEY_BRAKE_FROM) + delta * KEY_BRAKE_SPEED, 0.0, 1.0)


func paint(skin: Dictionary) -> void:
	throttle.paint(skin.left, skin.move)
	brake.paint(skin.right, skin.fire)
	cord.paint(skin.fire)
	for label in _captions:
		label.add_theme_color_override("font_color", skin.print_side)
	_captions[1].add_theme_color_override("font_color", skin.print_mid if skin.grip < 0.5 else skin.print_side)


func reset() -> void:
	throttle.release()
	brake.release()
	brake.value = 0.0
	cord.release()


func press(index: int, at: Vector2) -> void:
	if at.x < size.x * LEVER_SHARE:
		if throttle.touch_index < 0:
			throttle.press(index, at.y - throttle.position.y)
	elif at.x > size.x * (1.0 - LEVER_SHARE):
		if brake.touch_index < 0:
			brake.press(index, at.y - brake.position.y)
	elif cord.touch_index < 0:
		cord.press(index, at.y)


func drag(index: int, at: Vector2) -> void:
	if throttle.touch_index == index:
		throttle.drag(at.y - throttle.position.y)
	elif brake.touch_index == index:
		brake.drag(at.y - brake.position.y)
	elif cord.touch_index == index:
		cord.drag(at.y)


func lift(index: int) -> void:
	for part: Control in parts:
		if part.touch_index == index:
			part.release()


func _arrange() -> void:
	var top := size.y * 0.5 - NotchLever.SLOT.y * 0.5 + 4.0
	throttle.position = Vector2(left_x(0.225) - throttle.size.x * 0.5, top)
	brake.position = Vector2(right_x(0.775) - brake.size.x * 0.5, top)
	cord.position = Vector2((size.x - cord.size.x) * 0.5, top)
