class_name TrapezeBot
extends RefCounted

# leans with the swing, lets go when the way leads to the next bar and closes the hands in time.
# plays behind the title and in tests

# seconds it lags behind the swing
var reflex := 0.12
# how far the way may miss the bar before it lets go
var care := 0.45
# spread of the moment in which it lets go and grabs, in seconds
var jitter := 0.05
var lapse := 0.03

var is_held := true
var lean := 0.0

var _wanted := 0.0
var _lag := 0.0
var _let_go_in := INF
var _grab_in := INF
var _patience := 0.0
var _dream := 0.0


func reset() -> void:
	is_held = true
	lean = 0.0
	_let_go_in = INF
	_grab_in = INF
	_patience = 0.0
	_dream = 0.0


func think(act: TrapezeAct, delta: float) -> void:
	_dream -= delta
	if randf() < lapse * delta:
		_dream = randf_range(0.4, 1.0)
	match act.mode:
		TrapezeAct.Mode.HANG:
			is_held = true
			_grab_in = INF
			_patience += delta
			var way := signf(act.rig().speed)
			if way != _wanted:
				_lag -= delta
				if _lag <= 0.0:
					_wanted = way
			else:
				_lag = reflex * randf_range(0.7, 1.4)
			lean = lerpf(lean, 0.0 if _dream > 0.0 else _wanted, 1.0 - exp(-delta * 12.0))
			if _let_go_in == INF and act.rig().speed > 0.4 and act.rig().angle > 0.1 and _dream <= 0.0:
				var meeting := act.meeting()
				if meeting.y < care and meeting.x > 0.25:
					_let_go_in = maxf(randfn(0.0, jitter), 0.0)
			_let_go_in -= delta
			if _let_go_in <= 0.0:
				is_held = false
				_let_go_in = INF
				_patience = 0.0
		TrapezeAct.Mode.FLY:
			lean = 0.0
			if _grab_in == INF:
				var off := act.at.distance_to(act.next_rig().bar(act.time))
				if off < TrapezeAct.REACH + 1.3 and _dream <= 0.0:
					_grab_in = maxf(act.meeting().x * 0.6 + randfn(0.0, jitter * 1.6), 0.0)
			_grab_in -= delta
			if _grab_in <= 0.0:
				is_held = true
		_:
			is_held = false
			_grab_in = INF
			_let_go_in = INF
