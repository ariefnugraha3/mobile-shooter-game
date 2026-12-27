class_name GuardPad
extends ControlPad

# a punch button for each thumb, and a slide with three places for the guard between them

const BUTTON_RADIUS := 82.0
const SHARE := 0.285

var left := PadButton.round_button("", BUTTON_RADIUS)
var right := PadButton.round_button("", BUTTON_RADIUS)
var guard := GuardSlide.new()

var _marks: Array[FistMark] = []
var _caption := ControlPad.print_label("GUARD")


# a boxing glove, thumb on the inner side
class FistMark extends Control:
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
		var middle := size * 0.5 + Vector2(-side * 3.0, 0)
		draw_circle(middle + Vector2(0, -9), 25.0, color, true, -1.0, true)
		draw_circle(middle + Vector2(side * 24.0, 0), 11.0, color, true, -1.0, true)
		draw_rect(Rect2(middle + Vector2(-19, -4), Vector2(38, 20)), color)
		draw_rect(Rect2(middle + Vector2(-19, 21), Vector2(38, 11)), color)


func _init() -> void:
	super()
	left.keys = [KEY_LEFT, KEY_J]
	right.keys = [KEY_RIGHT, KEY_K]
	left.set_caption("PUNCH")
	right.set_caption("PUNCH")
	for entry: Array in [[left, 1.0], [right, -1.0]]:
		var mark := FistMark.new(entry[1])
		entry[0].add_child(mark)
		_marks.append(mark)
	_caption.size.x = 160.0
	_caption.position = Vector2((guard.size.x - 160.0) * 0.5, guard.size.y + 6.0)
	guard.add_child(_caption)
	parts = [left, guard, right]
	for part in parts:
		add_child(part)
	resized.connect(_arrange)


func paint(skin: Dictionary) -> void:
	left.paint(skin.fire, skin.print_side)
	right.paint(skin.fire, skin.print_side)
	for mark in _marks:
		mark.color = PadButton.ink_on(skin.fire)
	guard.paint(skin.mid, skin.move)
	_caption.add_theme_color_override("font_color", skin.print_mid if skin.grip < 0.5 else skin.print_side)


func reset() -> void:
	left.release()
	right.release()
	guard.release()


func press(index: int, at: Vector2) -> void:
	if at.x < size.x * SHARE:
		left.hold(index, true)
	elif at.x > size.x * (1.0 - SHARE):
		right.hold(index, true)
	elif guard.touch_index < 0:
		guard.press(index, at.x - guard.position.x)


func drag(index: int, at: Vector2) -> void:
	if guard.touch_index == index:
		guard.drag(at.x - guard.position.x)


func lift(index: int) -> void:
	left.hold(index, false)
	right.hold(index, false)
	if guard.touch_index == index:
		guard.release()


func _arrange() -> void:
	left.position = Vector2(left_x(0.143), size.y * 0.5 + 12.0) - left.size * 0.5
	right.position = Vector2(right_x(0.857), size.y * 0.5 + 12.0) - right.size * 0.5
	guard.position = (size - guard.size) * 0.5 + Vector2(0, 4.0)
