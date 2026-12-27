class_name ReelPad
extends ControlPad

# the crank of a fishing reel, and one big button that moves the rod

const BUTTON_RADIUS := 88.0

var crank := ReelCrank.new()
var rod := PadButton.round_button("", BUTTON_RADIUS)

var _caption := ControlPad.print_label("REEL")
var _mark := HookMark.new()


class HookMark extends Control:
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
		draw_arc(middle + Vector2(12, -27), 6.0, 0.0, TAU, 20, color, 5.0, true)
		draw_polyline(PackedVector2Array([middle + Vector2(12, -20), middle + Vector2(12, 12)]), color, 8.0, true)
		draw_arc(middle + Vector2(-5, 12), 17.0, 0.0, PI, 24, color, 8.0, true)
		draw_colored_polygon([middle + Vector2(-34, 13), middle + Vector2(-12, 13), middle + Vector2(-20, -9)], color)


func _init() -> void:
	super()
	rod.keys = [KEY_SPACE]
	rod.add_child(_mark)
	rod.set_caption("CAST+PULL")
	_caption.size.x = 160.0
	_caption.position = Vector2((crank.size.x - 160.0) * 0.5, crank.size.y + 4.0)
	crank.add_child(_caption)
	parts = [crank, rod]
	for part in parts:
		add_child(part)
	resized.connect(_arrange)


func paint(skin: Dictionary) -> void:
	crank.paint(skin.left, skin.move, skin.fire)
	_caption.add_theme_color_override("font_color", skin.print_side)
	rod.paint(skin.fire, skin.print_side)
	_mark.color = PadButton.ink_on(skin.fire)


func reset() -> void:
	crank.release()
	crank.take()
	rod.release()


func press(index: int, at: Vector2) -> void:
	if at.x >= size.x * 0.5:
		rod.hold(index, true)
	elif crank.touch_index < 0:
		crank.press(index, at - crank.position)


func drag(index: int, at: Vector2) -> void:
	if crank.touch_index == index:
		crank.drag(at - crank.position)


func lift(index: int) -> void:
	if crank.touch_index == index:
		crank.release()
	rod.hold(index, false)


func _arrange() -> void:
	crank.position = Vector2(left_x(0.25), size.y * 0.5 + 8.0) - crank.size * 0.5
	rod.position = Vector2(right_x(0.75), size.y * 0.5 + 10.0) - rod.size * 0.5
