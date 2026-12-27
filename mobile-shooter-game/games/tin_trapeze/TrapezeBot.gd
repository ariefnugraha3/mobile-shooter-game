class_name TrapezeBot
extends RefCounted

# taps JUMP when the auto-swing lines up with the next bar, then taps GRAB in the air.
# plays behind the title and in tests

var care := 0.75
var jitter := 0.04
var lapse := 0.02

var is_held := false

var _jump_in := INF
var _grab_in := INF
var _dream := 0.0


func reset() -> void:
	is_held = false
	_jump_in = INF
	_grab_in = INF
	_dream = 0.0


func think(act: TrapezeAct, delta: float) -> void:
	_dream -= delta
	if randf() < lapse * delta:
		_dream = randf_range(0.3, 0.8)
	match act.mode:
		TrapezeAct.Mode.HANG:
			is_held = false
			_grab_in = INF
			if _jump_in == INF and act.rig().speed > 0.35 and act.rig().angle > 0.05 and _dream <= 0.0:
				var meeting := act.meeting()
				if meeting.y < care and meeting.x > 0.2:
					_jump_in = maxf(randfn(0.0, jitter), 0.0)
			_jump_in -= delta
			if _jump_in <= 0.0:
				is_held = true
				_jump_in = INF
		TrapezeAct.Mode.FLY:
			_jump_in = INF
			if is_held and act.closing <= 0.0:
				is_held = false
			elif _grab_in == INF:
				var off := act.at.distance_to(act.next_rig().bar(act.time))
				if off < act.reach + 1.5 and _dream <= 0.0:
					_grab_in = maxf(act.meeting().x * 0.4 + randfn(0.0, jitter), 0.0)
			_grab_in -= delta
			if _grab_in <= 0.0:
				is_held = true
		_:
			is_held = false
			_grab_in = INF
			_jump_in = INF
