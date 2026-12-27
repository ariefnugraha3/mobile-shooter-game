class_name LineMap
extends Control

# the line ahead, the train is at the lower end. red stretches are too fast to take like this

const WIDE := 14
const HIGH := 196
# units shown
const SPAN := 150.0
const CELL := 4
const LEFT := 4
# bends to watch out for
const SLOW := 14.0
const COW := ["#...#", "#####", ".###.", ".###."]
const HOUSE := ["..#..", ".###.", "#####", "##.##"]
const ENGINE := ["..#..", ".###.", "#####", "#####"]

var _game: TinExpress
var _last_s := -1
var _last_speed := -1
var _last_brake := -1
var _last_stop := -1
var _last_beasts := -1


func _init(game: TinExpress) -> void:
	_game = game
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDE + 14, HIGH + 2)


func _process(_delta: float) -> void:
	if not is_visible_in_tree() or _game.paused:
		return
	var q_s := roundi(_game.s * 4.0)
	var q_speed := roundi(_game.speed * 4.0)
	var q_brake := roundi(_game.brake * 20.0)
	var q_stop := roundi(_game.next_stop())
	var beast_mask := 0
	for i in _game.beasts.size():
		var b := _game.beasts[i]
		if b.is_out and b.nerve > 0.0 and b.toss == Vector3.ZERO and b.s > _game.s:
			beast_mask |= 1 << i
	if q_s != _last_s or q_speed != _last_speed or q_brake != _last_brake \
			or q_stop != _last_stop or beast_mask != _last_beasts:
		_last_s = q_s
		_last_speed = q_speed
		_last_brake = q_brake
		_last_stop = q_stop
		_last_beasts = beast_mask
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, WIDE, HIGH), UiStyle.BEZEL)
	draw_rect(Rect2(1, 1, WIDE - 2, HIGH - 2), UiStyle.RECESS)
	for y in range(CELL, HIGH - 2, CELL):
		var top := _game.limit(_game.s + y * SPAN / HIGH)
		var color := UiStyle.EDGE
		if _game.speed > top:
			color = UiStyle.RED
		elif top < SLOW:
			color = Color("b98a2c")
		draw_rect(Rect2(LEFT, HIGH - y - CELL, 6, CELL - 1), color)
	var stop := _y(_game.next_stop())
	if stop > 0:
		draw_rect(Rect2(1, stop - 2, WIDE - 2, 5), Color("5a9c42"))
		_glyph(HOUSE, Vector2(WIDE + 2, stop - 4), Color("8fd05a"))
	for one in _game.beasts:
		if one.is_out and one.nerve > 0.0 and one.toss == Vector3.ZERO and one.s > _game.s:
			var y := _y(one.s)
			if y > 0:
				draw_rect(Rect2(2, y - 1, WIDE - 4, 3), UiStyle.INK)
				_glyph(COW, Vector2(WIDE + 2, y - 4), UiStyle.INK)
	if _game.speed > 0.6:
		var rest_s := _game.shown_stop()
		var rest := maxi(_y(rest_s), 1)
		var off := rest_s - _game.next_stop()
		var mark_col := UiStyle.INK
		if _game.brake > _game.soft_lever() * 1.05 or off > TinExpress.GOOD_AT:
			mark_col = UiStyle.RED
		elif absf(off) <= TinExpress.GOOD_AT:
			mark_col = Color("6cf06a")
		elif _game.brake > 0.08:
			mark_col = UiStyle.AMBER
		draw_rect(Rect2(0, rest - 1, WIDE, 3), UiStyle.BEZEL)
		draw_rect(Rect2(0, rest, WIDE, 1), mark_col)
		draw_rect(Rect2(-4, rest - 1, 3, 3), mark_col)
	_glyph(ENGINE, Vector2(2, HIGH - 9), UiStyle.AMBER)


# below zero when it is still too far off
func _y(at: float) -> int:
	return HIGH - 5 - roundi((at - _game.s) / SPAN * HIGH)


func _glyph(rows: Array, at: Vector2, color: Color) -> void:
	for y in rows.size():
		for x in 5:
			if rows[y][x] == "#":
				draw_rect(Rect2(at + Vector2(x, y) * 2.0, Vector2.ONE * 2.0), color)
