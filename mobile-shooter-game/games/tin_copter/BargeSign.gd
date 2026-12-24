class_name BargeSign
extends Control

# H and an arrow at the upper edge, as long as the barge is out of the picture

const LETTER := ["##..##", "##..##", "######", "######", "##..##", "##..##"]
const UP := ["...##...", "..####..", ".######.", "########"]

var _tone := UiStyle.INK


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(24, 34)
	size = custom_minimum_size


func paint(tone: Color) -> void:
	if tone != _tone:
		_tone = tone
		queue_redraw()


func _draw() -> void:
	PipRow.stamp(self, UP, Vector2(4, 2), 2.0, {"#": _tone}, Vector2.ZERO, 1.0)
	draw_rect(Rect2(2, 13, 20, 20), UiStyle.BEZEL)
	PipRow.stamp(self, LETTER, Vector2(6, 17), 2.0, {"#": _tone})
