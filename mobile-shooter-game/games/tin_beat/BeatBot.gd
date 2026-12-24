class_name BeatBot
extends RefCounted

# strikes each pin a bit too early or too late. plays behind the title and in tests

# how unsteady the hands are, in seconds
var jitter := 0.03
# how often it overlooks a pin
var blind := 0.02
# seconds one hand needs from stroke to stroke, below that it begins to miss
var hand := 0.2
# how many pins a second it can still read
var reading := 5.0

# the drums struck in this step
var strokes: Array[int] = []

var _plans: Dictionary = {}
var _last := [-9.0, -9.0]


func reset() -> void:
	_plans.clear()
	_last = [-9.0, -9.0]


func think(line: Drumline, _delta: float) -> void:
	strokes.clear()
	for pin in line.pins:
		if pin.is_done or pin.time > line.time + 0.4:
			continue
		if not _plans.has(pin):
			_plans[pin] = _plan(line, pin)
		if line.time >= _plans[pin]:
			_plans[pin] = INF
			strokes.append(pin.column)
	for pin: Drumline.Pin in _plans.keys():
		if pin.is_done:
			_plans.erase(pin)


func _plan(line: Drumline, pin: Drumline.Pin) -> float:
	var side := int(pin.column >= Drumline.COLUMNS / 2)
	var since: float = pin.time - _last[side]
	_last[side] = pin.time
	var crowd := line.pins.filter(func(other: Drumline.Pin) -> bool: return absf(other.time - pin.time) < 1.0).size() * 0.5
	var trouble := blind + clampf(1.0 - since / hand, 0.0, 1.0) + clampf((crowd - reading) / reading, 0.0, 1.0) * 0.8
	if randf() < trouble:
		return INF
	return pin.time + randfn(0.0, jitter * (1.0 + clampf(crowd / reading - 0.6, 0.0, 1.0)))
