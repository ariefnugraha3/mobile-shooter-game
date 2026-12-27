class_name PipRow
extends Control

# a row of small pixel pictures of which some are used up, for lives and the like

const DOT := 2

var _icon: Array
var _count: int
var _inks: Dictionary
var _spent: Dictionary
var _lit := -1


# inks and spent give a colour for each letter of the picture, letters without one stay empty
func _init(icon: Array, count: int, inks: Dictionary, spent: Dictionary) -> void:
	_icon = icon
	_count = count
	_inks = inks
	_spent = spent
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(_step() * count, (icon.size() + 1) * DOT)


func show_lit(lit: int, total := -1) -> void:
	var changed := false
	if total > 0 and total != _count:
		_count = total
		custom_minimum_size = Vector2(_step() * _count, (_icon.size() + 1) * DOT)
		changed = true
	if lit != _lit:
		_lit = lit
		changed = true
	if changed:
		queue_redraw()


func _step() -> int:
	return (_icon[0].length() + 2) * DOT


func _draw() -> void:
	for i in _count:
		stamp(self, _icon, Vector2(i * _step(), 0), DOT, _inks if i < _lit else _spent, Vector2.ONE * DOT)


# draws letters as squares, with a hard shadow or a dark rim if wanted
static func stamp(on: CanvasItem, rows: Array, at: Vector2, dot: float, inks: Dictionary, shadow := Vector2.ZERO, rim := 0.0) -> void:
	var is_backed := shadow != Vector2.ZERO or rim > 0.0
	for layer in 2 if is_backed else 1:
		var is_back := is_backed and layer == 0
		for y in rows.size():
			var row: String = rows[y]
			var x := 0
			while x < row.length():
				# neighbours of one colour in a single rectangle
				var end := x + 1
				while end < row.length() and row[end] == row[x]:
					end += 1
				if inks.has(row[x]):
					var cell := Rect2(at + Vector2(x, y) * dot, Vector2(end - x, 1) * dot)
					if is_back:
						cell = Rect2(cell.position + shadow, cell.size).grow(rim)
					on.draw_rect(cell, UiStyle.BEZEL if is_back else inks[row[x]])
				x = end
