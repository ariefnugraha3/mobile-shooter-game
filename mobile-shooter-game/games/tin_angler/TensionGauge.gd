class_name TensionGauge
extends Control

# pull on the line. on the far left the hook slips out, on the far right the line breaks

const WIDTH := 120
const HIGH := 9
const FULL := 1.1

var _needle := 0
var _is_lit := false
var _spring := 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDTH, HIGH + 8)


# spring is what the fish has left
func show_pull(tension: float, spring: float, is_lit: bool) -> void:
	var needle := clampi(roundi(tension / FULL * WIDTH), 1, WIDTH - 2)
	var left := roundi(spring * (WIDTH - 2))
	if needle != _needle or left != _spring or is_lit != _is_lit:
		_needle = needle
		_spring = left
		_is_lit = is_lit
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, WIDTH, HIGH), UiStyle.BEZEL)
	draw_rect(Rect2(1, 1, WIDTH - 2, HIGH - 2), UiStyle.RECESS)
	_zone(0.0, Tussle.SLACK, Color("4a8cb5"))
	_zone(0.45, 0.78, Color("5a8c42"))
	_zone(0.78, 0.95, UiStyle.AMBER)
	_zone(0.95, FULL, UiStyle.RED)
	draw_rect(Rect2(_needle - 2, -2, 5, HIGH + 4), UiStyle.BEZEL)
	draw_rect(Rect2(_needle - 1, -1, 3, HIGH + 2), UiStyle.INK)
	draw_rect(Rect2(0, HIGH + 3, WIDTH, 4), UiStyle.BEZEL)
	draw_rect(Rect2(1, HIGH + 4, _spring, 2), FishFactory.BRASS)


func _zone(from: float, to: float, color: Color) -> void:
	var left := maxi(roundi(from / FULL * WIDTH), 1)
	var right := mini(roundi(to / FULL * WIDTH), WIDTH - 1)
	draw_rect(Rect2(left, 1, right - left, HIGH - 2), color if _is_lit else color.darkened(0.4))
