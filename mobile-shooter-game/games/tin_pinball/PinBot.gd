class_name PinBot
extends RefCounted

# plays the way a person does: waits until the ball has rolled far enough down the flipper, then
# hits it. plays behind the title and in tests

# how far from the right moment it presses, in seconds, and how often it doesn't press at all
var jitter := 0.03
var miss := 0.08
# seconds it looks ahead when the ball comes in fast
var ahead := 0.06
var hold := 0.16

var left := false
var right := false
# pull of the plunger, let go when it falls back to 0
var pulling := 0.0

var _holds := [0.0, 0.0]
var _waits := [-1.0, -1.0]
var _was_near := [false, false]
var _shares := [0.7, 0.7]
var _is_blind := [false, false]
var _pull_for := 0.0
var _pull_goal := 0.9


func think(run: PinRun, delta: float) -> void:
	_pull(run, delta)
	for side in 2:
		_holds[side] = maxf(_holds[side] - delta, 0.0)
		if _waits[side] >= 0.0:
			_waits[side] -= delta
			if _waits[side] < 0.0:
				_holds[side] = hold
		_watch(run, side)
	left = _holds[0] > 0.0
	right = _holds[1] > 0.0


func _pull(run: PinRun, delta: float) -> void:
	if not run.is_waiting:
		pulling = 0.0
		_pull_for = 0.0
		return
	if _pull_for == 0.0:
		_pull_goal = randf_range(0.78, 1.0)
	_pull_for += delta
	pulling = clampf((_pull_for - 0.5) * 1.6, 0.0, _pull_goal) if _pull_for < 1.5 else 0.0
	if _pull_for >= 1.5:
		_pull_for = 0.0


func _watch(run: PinRun, side: int) -> void:
	var from := run.hinge(side)
	var way := run.flipper_way(side)
	var soon := run.ball + run.velocity * ahead + Vector2(0, -0.5 * run.pull * ahead * ahead)
	var along := (soon - from).dot(way) / PinRun.LENGTH
	var above := (soon - from).dot(Vector2(-way.y, way.x) * (1.0 if side == 0 else -1.0))
	var is_near := along > 0.0 and along < 1.12 and above < 0.62 and above > -0.35 and not run.is_waiting and not run.in_lane
	if is_near and not _was_near[side]:
		_shares[side] = randf_range(0.45, 0.88)
		_is_blind[side] = randf() < miss
	_was_near[side] = is_near
	if is_near and not _is_blind[side] and _holds[side] <= 0.0 and _waits[side] < 0.0 and along > _shares[side]:
		_waits[side] = maxf(randfn(0.0, jitter), 0.0)
