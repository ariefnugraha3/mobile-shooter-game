class_name FireBot
extends RefCounted

# pumps and aims the way a person does. plays behind the title and in tests

# seconds to look around before it turns to another window, and between two strokes
var reflex := 0.4
var haste := 0.24
# how far off it aims, in columns and floors
var shiver := 0.12
# how well it picks the fire that matters most, 1 always does
var wit := 0.7
# how often it lets the pedal go by mistake
var lapse := 0.03

var lever := 0.0
var is_held := false
# -1 or 1 in the step in which a pedal goes down
var stroke := 0

var _target: Blaze.Pane
var _look := 0.0
var _wait := 0.0
var _side := 1
var _off := Vector2.ZERO
var _slack := 0.0


func reset() -> void:
	_target = null
	_look = 0.0
	is_held = false


func think(blaze: Blaze, hose: Hose, delta: float) -> void:
	stroke = 0
	_look -= delta
	_wait -= delta
	_slack -= delta
	if _look <= 0.0 and (_target == null or _target.heat <= 0.0 or randf() < delta * 0.5):
		_target = _pick(blaze, hose)
		_look = reflex * randf_range(0.7, 1.4)
		_off = Vector2(randfn(0.0, shiver), randfn(0.0, shiver))
	if randf() < lapse * delta:
		_slack = 0.7
	if _target == null:
		is_held = _slack <= 0.0
		return
	var goal := Vector2(_target.column, _target.floor) + _off
	lever = lerpf(lever, hose.lever_for(goal.x, blaze.size.x), 1.0 - exp(-delta * 7.0))
	if hose.pressure < goal.y - 0.5 and _wait <= 0.0:
		_side = -_side
		stroke = _side
		_wait = haste * randf_range(0.85, 1.2)
		is_held = true
	elif hose.pressure > goal.y + 0.5:
		is_held = false
	elif _slack <= 0.0:
		is_held = true
	else:
		is_held = false


func _pick(blaze: Blaze, hose: Hose) -> Blaze.Pane:
	var best: Blaze.Pane = null
	var most := -INF
	for one in blaze.burning():
		var worth: float = one.heat * 1.2 + one.soot * 1.5 + float(one.has_paint) * 0.8 + float(one.has_person) * 0.3 \
				- Vector2(one.column, one.floor).distance_to(hose.hit) * 0.22
		worth = lerpf(randf() * 1.5, worth, wit)
		if worth > most:
			most = worth
			best = one
	return best
