class_name NeedleGauge
extends Control

# how near the next number is. the needle trembles on the way up and stands still when it is there.
# below it one pin for each number, and an arrow for the way to turn

const WIDE := 132
const TALL := 74
const HUB := Vector2(66, 58)
const LONG := 44.0
const SPREAD := 1.12
const GREEN := Color("63d672")
const PIN := 9
const ARROW := ["...#", "..##", ".###", "####", ".###", "..##", "...#"]

var _needle := 0.0
var _shown := -10.0
var _state := []
var _time := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDE, TALL + PIN + 6)


func show_lock(lock: SafeLock, is_awake: bool, delta: float) -> void:
	_time += delta
	var level := lock.level() if is_awake else 0.0
	_needle = lerpf(_needle, level, 1.0 - exp(-delta * 16.0))
	# trembles the more the nearer it gets, and is dead calm on the number
	var shake := sin(_time * 61.0) * 0.05 * _needle * float(level < 1.0)
	var way := int(signf(lock.numbers[lock.done] - lock.at)) if not lock.is_open() and lock.level() < 0.1 else 0
	var state := [lock.numbers.size(), lock.done, ceili(lock.held * PIN), level >= 1.0, way, is_awake, fmod(_time, 0.6) < 0.4]
	var shown := snappedf(_needle + shake, 0.01)
	if shown != _shown or state != _state:
		_shown = shown
		_state = state
		queue_redraw()


func _draw() -> void:
	if _state.is_empty():
		return
	var is_on: bool = _state[3]
	draw_rect(Rect2(0, 0, WIDE, TALL), UiStyle.EDGE)
	draw_rect(Rect2(2, 2, WIDE - 4, TALL - 4), UiStyle.BEZEL)
	draw_rect(Rect2(4, 4, WIDE - 8, TALL - 8), Color("d8cfb4") if _state[5] else Color("8a8676"))
	# the scale, green where it counts
	for i in 23:
		var share := i / 22.0
		var tone := Color("3f8f4a") if share > 0.9 else (Color("b5822a") if share > 0.45 else Color("55524a"))
		var out := _out(share)
		var dot := 4.0 if share > 0.9 else 3.0
		_dot(HUB + out * (LONG + 5.0), dot, tone)
		if i % 11 == 0 or share > 0.9:
			_dot(HUB + out * (LONG + 1.0), dot, tone)
	for i in 23:
		_dot(HUB + _out(clampf(_shown, -0.03, 1.02)) * LONG * i / 22.0, 3.0, UiStyle.BEZEL if not is_on else Color("2c7a38"))
	_dot(HUB, 9.0, UiStyle.BEZEL)
	_dot(HUB, 5.0, GREEN if is_on else UiStyle.RED)
	var count: int = _state[0]
	var step := PIN + 5
	var left := roundf((WIDE - count * step + 5) * 0.5)
	for i in count:
		var cell := Rect2(left + i * step, TALL + 4, PIN, PIN)
		draw_rect(cell.grow(2), UiStyle.BEZEL)
		draw_rect(cell, GREEN if i < _state[1] else UiStyle.KNOB)
		if i == _state[1] and _state[2] > 0:
			draw_rect(Rect2(cell.position + Vector2(0, PIN - _state[2]), Vector2(PIN, _state[2])), UiStyle.AMBER)
	var way: int = _state[4]
	if way != 0 and _state[5] and _state[6]:
		var rows := ARROW if way < 0 else ARROW.map(func(row: String) -> String: return row.reverse())
		PipRow.stamp(self, rows, Vector2(-26 if way < 0 else WIDE + 10, 18), 4, {"#": UiStyle.AMBER}, Vector2(2, 2))


static func _out(share: float) -> Vector2:
	var angle := lerpf(-SPREAD, SPREAD, share)
	return Vector2(sin(angle), -cos(angle))


func _dot(at: Vector2, wide: float, color: Color) -> void:
	draw_rect(Rect2((at - Vector2.ONE * wide * 0.5).round(), Vector2.ONE * wide), color)
