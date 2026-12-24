class_name StampIcon
extends Control

# the front of a crate in picture pixels

const CELL := 3
const EDGE := 3

var stamp := -1:
	set(value):
		if stamp != value:
			stamp = value
			queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2.ONE * (CELL * 7 + EDGE * 2)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func _draw() -> void:
	if stamp < 0:
		return
	var paint: Color = CargoPlaces.ALL[stamp].stamp
	draw_rect(Rect2(Vector2.ZERO, custom_minimum_size), paint)
	draw_rect(Rect2(Vector2.ONE, custom_minimum_size - Vector2.ONE * 2.0), UiStyle.INK)
	var rows: Array = CargoPlaces.SYMBOLS[stamp]
	for y in rows.size():
		for x in 7:
			if rows[y][x] == "#":
				draw_rect(Rect2(EDGE + x * CELL, EDGE + y * CELL, CELL, CELL), paint.darkened(0.5))
