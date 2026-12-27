class_name LampPips
extends Control

# signal lamps: green while they last, red once they are lost

const LAMP := ["..#####..", ".#######.", "###...###", "##.....##", "##.....##", "##.....##", "###...###", ".#######.", "..#####.."]
const DOT := 2
const STEP := 21

var _total := TinSignal.LAMPS
var _lit := -1


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(_total * STEP, 18)


func show_lamps(lit: int, total := -1) -> void:
	var changed := false
	if total > 0 and total != _total:
		_total = total
		custom_minimum_size = Vector2(_total * STEP, 18)
		changed = true
	if lit != _lit:
		_lit = lit
		changed = true
	if changed:
		queue_redraw()


func _draw() -> void:
	for i in _total:
		var is_lit := i < _lit
		var at := Vector2(size.x - (_total - i) * STEP, 0)
		for y in LAMP.size():
			for x in LAMP[y].length():
				var cell := Rect2(at + Vector2(x, y) * DOT, Vector2.ONE * DOT)
				if LAMP[y][x] == "#":
					draw_rect(cell, UiStyle.BEZEL)
				elif x > 1 and x < 7 and y > 1 and y < 7:
					draw_rect(cell, Color("63d672") if is_lit else Color("7a2a22"))
