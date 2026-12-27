class_name DialPad
extends ControlPad

# the dial of a safe, and a big button to hold while somebody is looking

const BUTTON_RADIUS := 88.0

var dial := DialKnob.new()
var hide_button := PadButton.round_button("", BUTTON_RADIUS)

var _mark := EyeMark.new()


# a crossed out eye
class EyeMark extends Control:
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
		var lid := PackedVector2Array()
		for i in 13:
			lid.append(middle + Vector2(-36.0 + i * 6.0, -20.0 * sin(PI * i / 12.0)))
		for i in 13:
			lid.append(middle + Vector2(36.0 - i * 6.0, 20.0 * sin(PI * i / 12.0)))
		draw_polyline(lid, color, 7.0, true)
		draw_circle(middle, 9.0, color, true, -1.0, true)
		draw_polyline(PackedVector2Array([middle + Vector2(-26, 30), middle + Vector2(26, -30)]), color, 8.0, true)


func _init() -> void:
	super()
	hide_button.keys = [KEY_SPACE]
	hide_button.add_child(_mark)
	hide_button.set_caption("HOLD TO HIDE")
	parts = [dial, hide_button]
	for part in parts:
		add_child(part)
	resized.connect(_arrange)


func paint(skin: Dictionary) -> void:
	dial.paint(skin.left, skin.move, skin.print_side)
	hide_button.paint(skin.fire, skin.print_side)
	_mark.color = PadButton.ink_on(skin.fire)


func reset() -> void:
	dial.release()
	dial.take()
	hide_button.release()


func press(index: int, at: Vector2) -> void:
	if at.x >= size.x * 0.55:
		hide_button.hold(index, true)
	elif dial.touch_index < 0:
		dial.press(index, at - dial.position)


func drag(index: int, at: Vector2) -> void:
	if dial.touch_index == index:
		dial.drag(at - dial.position)


func lift(index: int) -> void:
	if dial.touch_index == index:
		dial.release()
	hide_button.hold(index, false)


func _arrange() -> void:
	dial.position = Vector2(left_x(0.25) + 4.0, size.y * 0.5 + 18.0) - dial.size * 0.5
	hide_button.position = Vector2(right_x(0.75), size.y * 0.5 + 10.0) - hide_button.size * 0.5
