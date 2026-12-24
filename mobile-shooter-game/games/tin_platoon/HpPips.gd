class_name HpPips
extends Control

const PER_ROW := 10
# more than this no longer fits as separate pips, so it turns into a bar with a number
const MAX_PIPS := 40

var _hp := 0
var _max_hp := 0


func set_hp(hp: int, max_hp: int) -> void:
	if hp == _hp and max_hp == _max_hp:
		return
	_hp = hp
	_max_hp = max_hp
	queue_redraw()


func _draw() -> void:
	if _max_hp <= 0:
		return
	var fill := UiStyle.RED if _hp <= 3 else UiStyle.AMBER
	if _max_hp > MAX_PIPS:
		draw_string(PixelFont.get_font(), Vector2(0, PixelFont.ASCENT), "%d/%d" % [_hp, _max_hp],
				HORIZONTAL_ALIGNMENT_LEFT, -1, PixelFont.SIZE, UiStyle.INK)
		var bar := Rect2(0, PixelFont.SIZE + 1, size.x, size.y - PixelFont.SIZE - 1)
		draw_rect(bar, UiStyle.RECESS)
		bar.size.x = ceilf(size.x * _hp / _max_hp)
		draw_rect(bar, fill)
		return
	var columns := maxi(PER_ROW, ceili(_max_hp / 2.0))
	var rows := ceili(float(_max_hp) / columns)
	var cell := Vector2(floorf(size.x / columns), floorf(size.y / rows))
	for i in _max_hp:
		var at := Vector2(i % columns, i / columns) * cell
		draw_rect(Rect2(at, cell - Vector2.ONE), fill if i < _hp else UiStyle.RECESS)
