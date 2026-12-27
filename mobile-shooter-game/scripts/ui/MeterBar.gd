class_name MeterBar
extends Control

var fill := UiStyle.AMBER:
	set(value):
		if fill != value:
			fill = value
			queue_redraw()

var _ratio := -1.0


func set_ratio(ratio: float) -> void:
	ratio = clampf(ratio, 0.0, 1.0)
	if is_equal_approx(ratio, _ratio):
		return
	_ratio = ratio
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UiStyle.RECESS)
	draw_rect(Rect2(Vector2.ZERO, Vector2(roundf(size.x * maxf(_ratio, 0.0)), size.y)), fill)
