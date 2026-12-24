class_name TiltGauge
extends Control

# how far she leans. amber is a warning, in the red she goes over

const HALF := 52
const HIGH := 9

var _needle := 0
var _is_lit := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(HALF * 2 + 1, HIGH + 4)


func show_tilt(tilt: float, is_lit: bool) -> void:
	var needle := clampi(roundi(tilt / TinCargo.LIMIT * (HALF - 6)), -HALF + 1, HALF - 1)
	if needle != _needle or is_lit != _is_lit:
		_needle = needle
		_is_lit = is_lit
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, HALF * 2 + 1, HIGH), UiStyle.BEZEL)
	draw_rect(Rect2(1, 1, HALF * 2 - 1, HIGH - 2), UiStyle.RECESS)
	var warn := roundi(TinCargo.WARN / TinCargo.LIMIT * (HALF - 6))
	for side: int in [-1, 1]:
		_zone(side, warn, HALF - 7, UiStyle.AMBER if _is_lit else UiStyle.AMBER.darkened(0.45))
		_zone(side, HALF - 6, HALF - 1, UiStyle.RED if _is_lit else UiStyle.RED.darkened(0.35))
	draw_rect(Rect2(HALF, 1, 1, HIGH - 2), UiStyle.INK_DIM)
	draw_rect(Rect2(HALF + _needle - 2, -2, 5, HIGH + 4), UiStyle.BEZEL)
	draw_rect(Rect2(HALF + _needle - 1, -1, 3, HIGH + 2), UiStyle.INK)


func _zone(side: int, from: int, to: int, color: Color) -> void:
	var left := HALF + (from if side > 0 else -to)
	draw_rect(Rect2(left, 1, to - from + 1, HIGH - 2), color)
