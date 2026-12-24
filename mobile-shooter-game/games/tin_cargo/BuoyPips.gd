class_name BuoyPips
extends Control

# one ring per crate that may still go overboard

const RING := ["..###..", ".#o#o#.", "#o...o#", "##...##", "#o...o#", ".#o#o#.", "..###.."]
const CELL := 2
const STEP := 17

var count := -1:
	set(value):
		if count != value:
			count = value
			queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(STEP * TinCargo.MAX_BUOYS - 3, 7 * CELL)


func _draw() -> void:
	for i in TinCargo.MAX_BUOYS:
		for y in RING.size():
			for x in 7:
				var pixel: String = RING[y][x]
				if pixel == ".":
					continue
				var color := UiStyle.KNOB
				if i < count:
					color = UiStyle.RED if pixel == "#" else UiStyle.INK
				draw_rect(Rect2(i * STEP + x * CELL, y * CELL, CELL, CELL), color)
