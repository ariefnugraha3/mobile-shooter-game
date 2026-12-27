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
const ARROW_LEFT := ["...#", "..##", ".###", "####", ".###", "..##", "...#"]
const ARROW_RIGHT := ["#...", "##..", "###.", "####", "###.", "##..", "#..."]

var _needle := 0.0
var _shown := -10.0
var _has_state := false
var _count := 0
var _done := 0
var _held := 0
var _is_on := false
var _way := 0
var _is_awake := false
var _blink := false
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
	var count := lock.numbers.size()
	var done := lock.done
	var held := ceili(lock.held * PIN)
	var is_on := level >= 1.0
	var blink := fmod(_time, 0.6) < 0.4
	var shown := snappedf(_needle + shake, 0.01)
	if not _has_state or shown != _shown or count != _count or done != _done \
			or held != _held or is_on != _is_on or way != _way or is_awake != _is_awake or blink != _blink:
		_has_state = true
		_shown = shown
		_count = count
		_done = done
		_held = held
		_is_on = is_on
		_way = way
		_is_awake = is_awake
		_blink = blink
		queue_redraw()


func _draw() -> void:
	if not _has_state:
		return
	draw_rect(Rect2(0, 0, WIDE, TALL), UiStyle.EDGE)
	draw_rect(Rect2(2, 2, WIDE - 4, TALL - 4), UiStyle.BEZEL)
	draw_rect(Rect2(4, 4, WIDE - 8, TALL - 8), Color("d8cfb4") if _is_awake else Color("8a8676"))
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
		_dot(HUB + _out(clampf(_shown, -0.03, 1.02)) * LONG * i / 22.0, 3.0, UiStyle.BEZEL if not _is_on else Color("2c7a38"))
	_dot(HUB, 9.0, UiStyle.BEZEL)
	_dot(HUB, 5.0, GREEN if _is_on else UiStyle.RED)
	var step := PIN + 5
	var left := roundf((WIDE - _count * step + 5) * 0.5)
	for i in _count:
		var cell := Rect2(left + i * step, TALL + 4, PIN, PIN)
		draw_rect(cell.grow(2), UiStyle.BEZEL)
		draw_rect(cell, GREEN if i < _done else UiStyle.KNOB)
		if i == _done and _held > 0:
			draw_rect(Rect2(cell.position + Vector2(0, PIN - _held), Vector2(PIN, _held)), UiStyle.AMBER)
	if _way != 0 and _is_awake and _blink:
		var rows := ARROW_LEFT if _way < 0 else ARROW_RIGHT
		PipRow.stamp(self, rows, Vector2(-26 if _way < 0 else WIDE + 10, 18), 4, {"#": UiStyle.AMBER}, Vector2(2, 2))


static func _out(share: float) -> Vector2:
	var angle := lerpf(-SPREAD, SPREAD, share)
	return Vector2(sin(angle), -cos(angle))


func _dot(at: Vector2, wide: float, color: Color) -> void:
	draw_rect(Rect2((at - Vector2.ONE * wide * 0.5).round(), Vector2.ONE * wide), color)
