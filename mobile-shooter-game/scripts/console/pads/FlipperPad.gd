class_name FlipperPad
extends ControlPad

# one big button for each flipper, and a plunger to pull down and let go

const BUTTON_RADIUS := 92.0
const SHARE := 0.38
const KEY_PULL_SPEED := 0.9

var left := PadButton.round_button("", BUTTON_RADIUS)
var right := PadButton.round_button("", BUTTON_RADIUS)
var plunger := NotchLever.new(0, 128.0)

var _marks: Array[FlipMark] = []
var _caption := ControlPad.print_label("PULL")
var _is_key_down := false


# a flipper, the hinge at the outer side
class FlipMark extends Control:
	var side := 1.0
	var color := Color.WHITE:
		set(value):
			if color != value:
				color = value
				queue_redraw()

	func _init(which: float) -> void:
		side = which
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var middle := size * 0.5
		var hinge := middle + Vector2(-side * 30.0, 14.0)
		var tip := middle + Vector2(side * 32.0, -16.0)
		draw_polyline(PackedVector2Array([hinge, tip]), color, 15.0, true)
		draw_circle(hinge, 13.0, color, true, -1.0, true)
		draw_circle(tip, 7.5, color, true, -1.0, true)


func _init() -> void:
	super()
	left.keys = [KEY_A, KEY_LEFT]
	right.keys = [KEY_D, KEY_RIGHT]
	left.set_caption("LEFT")
	right.set_caption("RIGHT")
	for entry: Array in [[left, 1.0], [right, -1.0]]:
		var mark := FlipMark.new(entry[1])
		entry[0].add_child(mark)
		_marks.append(mark)
	_caption.size.x = 160.0
	_caption.position = Vector2((plunger.size.x - 160.0) * 0.5, NotchLever.SLOT.y + 5.0)
	plunger.add_child(_caption)
	parts = [left, plunger, right]
	for part in parts:
		add_child(part)
	resized.connect(_arrange)


func _process(delta: float) -> void:
	_is_key_down = Input.is_physical_key_pressed(KEY_SPACE) or Input.is_physical_key_pressed(KEY_DOWN)
	plunger.set_key_state(0, _is_key_down)
	if _is_key_down and plunger.touch_index < 0:
		plunger.value = clampf(plunger.value + delta * KEY_PULL_SPEED, 0.0, 1.0)


func paint(skin: Dictionary) -> void:
	left.paint(skin.move, skin.print_side)
	right.paint(skin.fire, skin.print_side)
	_marks[0].color = PadButton.ink_on(skin.move)
	_marks[1].color = PadButton.ink_on(skin.fire)
	plunger.paint(skin.mid, skin.fire)
	_caption.add_theme_color_override("font_color", skin.print_mid if skin.grip < 0.5 else skin.print_side)


func reset() -> void:
	left.release()
	right.release()
	plunger.release()
	plunger.value = 0.0


# whether somebody holds the plunger, letting go shoots
func is_pulling() -> bool:
	return plunger.touch_index >= 0 or _is_key_down


func press(index: int, at: Vector2) -> void:
	if at.x < size.x * SHARE:
		left.hold(index, true)
	elif at.x > size.x * (1.0 - SHARE):
		right.hold(index, true)
	elif plunger.touch_index < 0:
		plunger.press(index, at.y - plunger.position.y)


func drag(index: int, at: Vector2) -> void:
	if plunger.touch_index == index:
		plunger.drag(at.y - plunger.position.y)


func lift(index: int) -> void:
	left.hold(index, false)
	right.hold(index, false)
	if plunger.touch_index == index:
		plunger.release()


func _arrange() -> void:
	left.position = Vector2(left_x(0.2), size.y * 0.5 + 12.0) - left.size * 0.5
	right.position = Vector2(right_x(0.8), size.y * 0.5 + 12.0) - right.size * 0.5
	plunger.position = Vector2((size.x - plunger.size.x) * 0.5, size.y * 0.5 - NotchLever.SLOT.y * 0.5 + 6.0)
