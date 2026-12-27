class_name Watchman
extends RefCounted

# the watchman's rounds, without nodes. he walks past the safe from one side to the other, now and
# then he stops or turns round. x is where his torch shines, the mouse sits at 0

enum Mode { AWAY, WALKING, STANDING }

# out of sight
const EDGE := 10.0
# half of the lit patch, and what is added for the length of the mouse
const WIDE := 1.7
# seconds between rounds and pace, at first and in the long run
const REST := Vector2(9.0, 3.2)
const PACE := Vector2(3.0, 6.0)
const EASE_SAFES := 12.0
const TRICK_FROM := 3
const TRICK_CHANCE := 0.45

var mode := Mode.AWAY
var x := -EDGE
var way := 1.0
var pace := 3.0
var is_open := true
# whether he has already seen the mouse on this round
var has_seen := false
var rest := 6.0
var rest_scale := 1.0
var pace_scale := 1.0
var trick_from := TRICK_FROM
var trick_chance := TRICK_CHANCE

var _stand := 0.0
# where he stops or turns, INF for a plain round
var _trick_at := INF
var _is_turning := false
var _is_staying := false


func apply_difficulty(level: Difficulty.Level) -> void:
	rest_scale = float(Difficulty.pick(level, 1.3, 1.0, 0.78))
	pace_scale = float(Difficulty.pick(level, 0.85, 1.0, 1.18))
	trick_from = int(Difficulty.pick(level, 5, TRICK_FROM, 1))
	trick_chance = float(Difficulty.pick(level, 0.25, TRICK_CHANCE, 0.65))


func reset() -> void:
	mode = Mode.AWAY
	rest = REST.x * rest_scale
	x = -EDGE
	has_seen = false
	_is_staying = false


func step(delta: float, after: int) -> void:
	match mode:
		Mode.AWAY:
			if not is_open:
				return
			rest -= delta
			if rest <= 0.0:
				_set_out(after)
		Mode.WALKING:
			var before := x
			x += way * pace * delta
			if _trick_at != INF and (before - _trick_at) * (x - _trick_at) <= 0.0:
				_trick_at = INF
				mode = Mode.STANDING
				_stand = INF if _is_staying else randf_range(0.5, 1.1)
			elif absf(x) > EDGE and signf(x) == way:
				mode = Mode.AWAY
				rest = lerpf(REST.y, REST.x, exp(-after / EASE_SAFES)) * rest_scale * randf_range(0.7, 1.3)
		Mode.STANDING:
			_stand -= delta
			if _stand <= 0.0:
				mode = Mode.WALKING
				if _is_turning:
					way = -way


# comes to pick up what has run down
func fetch() -> void:
	way = -1.0 if mode != Mode.AWAY and x > 0.0 else 1.0
	mode = Mode.WALKING
	x = -way * maxf(absf(x), 4.5)
	pace = 3.4
	has_seen = true
	_trick_at = -way * 0.2
	_is_turning = false
	_is_staying = true


func is_lit() -> bool:
	return mode != Mode.AWAY and absf(x) < WIDE


# seconds until the light reaches the mouse, INF when it is moving away or not there
func arrives_in() -> float:
	if mode == Mode.AWAY or is_lit() or signf(x) == way:
		return INF
	return (absf(x) - WIDE) / pace


# 0 to 1, how near the light is
func nearness() -> float:
	return 0.0 if mode == Mode.AWAY else 1.0 - clampf((absf(x) - WIDE) / (EDGE - WIDE), 0.0, 1.0)


func _set_out(after: int) -> void:
	mode = Mode.WALKING
	way = 1.0 if randi() % 2 else -1.0
	x = -way * EDGE
	has_seen = false
	pace = lerpf(PACE.y, PACE.x, exp(-after / EASE_SAFES)) * pace_scale * randf_range(0.88, 1.12)
	_trick_at = INF
	if after >= trick_from and randf() < trick_chance:
		_is_turning = randf() < 0.5
		# he turns just past the mouse, and stops on either side of it
		_trick_at = way * randf_range(2.2, 3.4) if _is_turning or randf() < 0.5 else -way * randf_range(2.2, 3.4)
