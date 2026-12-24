class_name ExpressBot
extends RefCounted

# drives the way a person does: looks up every now and then and moves one thing at a time.
# plays behind the title screen and in tests

# seconds between two looks, how far off it judges the stop, and how hard it plans to brake
var reflex := 0.2
var miss := 0.7
var nerve := 0.85
# share of the speed a bend allows, how often it notices an animal, how often it dozes off
var heed := 0.92
var ears := 0.97
var lapse := 0.02

# its hands
var notch := 0
var brake := 0.0
var is_whistling := false

var _wait := 0.0
var _goal := 0.0
var _off := 0.0
var _beast: TinExpress.Standing
var _is_heard := false


func drive(game: TinExpress, delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = reflex * randf_range(0.7, 1.3) + (randf_range(0.8, 2.0) if randf() < lapse else 0.0)
	if game.phase != TinExpress.Phase.RUNNING and game.phase != TinExpress.Phase.STALLED:
		notch = 0
		brake = 0.0
		is_whistling = false
		return
	if _goal != game.next_stop():
		_goal = game.next_stop()
		_off = randf_range(-miss, miss)
	_look_out(game)
	var left := _goal + _off - game.s
	var soft := game.soft_lever() * nerve
	var need := _lever_for(game, left, 0.0)
	if left < 0.0 or left < 0.4 and game.speed < 1.0:
		notch = 0
		brake = 1.0 if game.speed > 2.0 else 0.6
		return
	# the next bend that is too fast for the present speed
	var slow := 0.0
	for i in 16:
		var ahead := i * 4.0 + 1.0
		var top := game.limit(game.s + ahead) * heed
		if game.speed > top:
			slow = maxf(slow, _lever_for(game, maxf(ahead - 3.0, 1.0), top))
	if need >= soft or (brake > 0.05 and need > soft * 0.45):
		notch = 0
		brake = clampf(need, 0.0, 1.0)
	elif slow > soft * 0.7 or (brake > 0.05 and slow > 0.1):
		notch = 0
		brake = clampf(slow, 0.0, 1.0)
	else:
		brake = 0.0
		var top := game.limit(game.s + 10.0) * heed
		notch = 3 if game.speed < top - 1.5 else (2 if game.speed < top - 0.5 else 0)
		if left < 30.0:
			# creeping up to the mark
			notch = 1 if game.speed < clampf(left * 0.5, 1.2, 6.0) else 0


func _look_out(game: TinExpress) -> void:
	var next := game.next_beast()
	if next != _beast:
		_beast = next
		_is_heard = randf() < ears
	is_whistling = _is_heard and next != null and next.s - game.s < TinExpress.WHISTLE_REACH - 4.0


# the lever that brings the speed down to `to` within the distance
func _lever_for(game: TinExpress, distance: float, to: float) -> float:
	if game.speed <= to:
		return 0.0
	var need := (game.speed * game.speed - to * to) / (2.0 * maxf(distance, 0.2))
	return (need - TinExpress.DRAG - game.line.grade(game.s + distance * 0.5) * TinExpress.GRAVITY) / game._grip(game.s)
