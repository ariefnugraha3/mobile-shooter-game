class_name HatRow
extends Control

# one hat for everybody aboard, hollow once it has blown off

const HAT := [".####.", ".####.", ".####.", "######"]
const LOST := [".####.", ".#..#.", ".#..#.", "######"]
const STEP := 14
const ROW := 11
const DOT := 2

var _worn := -1
var _all := -1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(Train.MAX_WAGONS * Train.SEATS / 2 * STEP, ROW * 2)


func show_hats(worn: int, all: int) -> void:
	if worn != _worn or all != _all:
		_worn = worn
		_all = all
		queue_redraw()


func _draw() -> void:
	for i in _all:
		var rows: Array = HAT if i < _worn else LOST
		var at := Vector2(size.x - (i % 6 + 1) * STEP, i / 6 * ROW)
		for y in rows.size():
			for x in 6:
				if rows[y][x] == "#":
					draw_rect(Rect2(at + Vector2(x, y) * DOT + Vector2.ONE, Vector2.ONE * DOT), UiStyle.BEZEL)
		for y in rows.size():
			for x in 6:
				if rows[y][x] == "#":
					draw_rect(Rect2(at + Vector2(x, y) * DOT, Vector2.ONE * DOT), UiStyle.INK if i < _worn else UiStyle.RED)
