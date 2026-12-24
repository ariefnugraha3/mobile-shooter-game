class_name GoodsIcon
extends Control

# what comes next: one icon for each wagon, with a key behind those in a hurry

const DOT := 2
const STEP := 22
const KEY := ["##.##", "##.##", ".###.", "..#..", "..#.."]

var _kind := -1
var _count := 0
var _is_wound := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(STEP * 4, 20)


func show_cut(cut: Traffic.Cut) -> void:
	var kind := -1 if cut == null else int(cut.kind)
	var count := 0 if cut == null else cut.count
	var is_wound := cut != null and cut.is_wound
	if kind != _kind or count != _count or is_wound != _is_wound:
		_kind = kind
		_count = count
		_is_wound = is_wound
		queue_redraw()


func _draw() -> void:
	if _count == 0:
		return
	for i in _count:
		_stamp(Goods.ICONS[_kind], Vector2(i * STEP, 0), Goods.COLORS[_kind])
	if _is_wound:
		_stamp(KEY, Vector2(_count * STEP, 4), UiStyle.AMBER)


func _stamp(rows: Array, at: Vector2, color: Color) -> void:
	for tone: Array in [[UiStyle.BEZEL, Vector2.ONE * DOT], [color, Vector2.ZERO]]:
		for y in rows.size():
			for x in rows[y].length():
				if rows[y][x] == "#":
					draw_rect(Rect2(at + Vector2(x, y) * DOT + tone[1], Vector2.ONE * DOT), tone[0])
