class_name LiftGauge
extends Control

# the notches of the power lever. the arrow marks the one at which the copter keeps its height,
# it goes up with everybody who climbs aboard

const CELL := Vector2(14, 11)
const GAP := 3.0
const ARROW := ["#....", "##...", "###..", "##...", "#...."]

var _notch := -1
var _hover := -1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(CELL.x + 22.0, Airlift.NOTCHES * (CELL.y + GAP) + 5.0)
	size = custom_minimum_size


func show_power(notch: int, hover: int) -> void:
	if notch == _notch and hover == _hover:
		return
	_notch = notch
	_hover = hover
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(14, 0, CELL.x + 8.0, size.y), UiStyle.BEZEL)
	var tone := CopterView.GOOD if _notch == _hover else (UiStyle.AMBER if _notch > _hover else UiStyle.RED)
	for i in Airlift.NOTCHES:
		var at := Vector2(18, size.y - 4.0 - (i + 1) * (CELL.y + GAP) + GAP)
		draw_rect(Rect2(at, CELL), tone if i < _notch else UiStyle.RECESS)
		if i == _hover - 1:
			PipRow.stamp(self, ARROW, at + Vector2(-16, 0.5), 2.0, {"#": UiStyle.INK}, Vector2.ZERO, 1.0)
			draw_rect(Rect2(at - Vector2.ONE, CELL + Vector2.ONE * 2.0), UiStyle.INK, false, 1.0)
