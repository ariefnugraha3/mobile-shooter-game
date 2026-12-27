class_name CranePad
extends ControlPad

# a lever that drives the crane, and one big button that lets go of what hangs on it

const BUTTON_RADIUS := 88.0

var lever := SlideLever.new()
var drop := PadButton.round_button("", BUTTON_RADIUS)

var _caption := ControlPad.print_label("CRANE")
var _mark := DropMark.new()


# an arrow down onto a line
class DropMark extends Control:
	var color := Color.WHITE:
		set(value):
			if color != value:
				color = value
				queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var middle := size * 0.5
		draw_rect(Rect2(middle + Vector2(-6, -32), Vector2(12, 26)), color)
		draw_colored_polygon([middle + Vector2(-24, -8), middle + Vector2(24, -8), middle + Vector2(0, 18)], color)
		draw_rect(Rect2(middle + Vector2(-24, 24), Vector2(48, 8)), color)


func _init() -> void:
	super()
	drop.keys = [KEY_SPACE]
	drop.add_child(_mark)
	drop.set_caption("DROP")
	_caption.size.x = 160.0
	_caption.position = Vector2((lever.size.x - 160.0) * 0.5, lever.size.y + 6.0)
	lever.add_child(_caption)
	parts = [lever, drop]
	for part in parts:
		add_child(part)
	resized.connect(_arrange)


func paint(skin: Dictionary) -> void:
	lever.paint(skin.left, skin.move)
	_caption.add_theme_color_override("font_color", skin.print_side)
	drop.paint(skin.fire, skin.print_side)
	_mark.color = PadButton.ink_on(skin.fire)


func reset() -> void:
	lever.release()
	drop.release()


func press(index: int, at: Vector2) -> void:
	if at.x >= size.x * 0.5:
		drop.hold(index, true)
	elif lever.touch_index < 0:
		lever.press(index, at.x - lever.position.x)


func drag(index: int, at: Vector2) -> void:
	if lever.touch_index == index:
		lever.drag(at.x - lever.position.x)


func lift(index: int) -> void:
	if lever.touch_index == index:
		lever.release()
	drop.hold(index, false)


func _arrange() -> void:
	lever.position = Vector2(left_x(0.25), size.y * 0.5 + 4.0) - lever.size * 0.5
	drop.position = Vector2(right_x(0.75), size.y * 0.5 + 10.0) - drop.size * 0.5
