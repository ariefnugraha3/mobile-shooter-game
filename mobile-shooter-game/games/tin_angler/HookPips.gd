class_name HookPips
extends Control

# one per fish that may still get away

const HOOK := ["...##", "...##", "....#", "....#", "#...#", "##..#", "#...#", ".###."]
const CELL := 2
const STEP := 14

var total := TinAngler.MAX_HOOKS:
	set(value):
		if total != value and value > 0:
			total = value
			custom_minimum_size = Vector2(STEP * total - 4, HOOK.size() * CELL)
			queue_redraw()

var count := -1:
	set(value):
		if count != value:
			count = value
			queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(STEP * total - 4, HOOK.size() * CELL)


func _draw() -> void:
	var left := maxf(size.x - (STEP * total - 4), 0.0)
	for i in total:
		for y in HOOK.size():
			for x in 5:
				if HOOK[y][x] == "#":
					var at := Vector2(left + i * STEP + x * CELL, y * CELL)
					draw_rect(Rect2(at + Vector2.ONE, Vector2.ONE * CELL), UiStyle.BEZEL)
					draw_rect(Rect2(at, Vector2.ONE * CELL), UiStyle.INK if i < count else UiStyle.KNOB)
