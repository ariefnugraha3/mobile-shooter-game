class_name BoxerBot
extends RefCounted

# boxes the way a person does: sees a blow late, sometimes takes it for another one, and hits a bit
# faster than it looks. plays behind the title and in tests

# seconds until it reacts, and between two punches of its own
var reflex := 0.3
var pace := 0.3
# how often it reads a blow wrong, punches at the covered cheek, or gets greedy
var slip := 0.06
var blind := 0.12
var greed := 0.04

var guard := 0
# -1 or 1 in the step in which it punches
var punch := 0

var _seen := 0
var _age := 0.0
var _wait := 0.0
var _mood := Bout.Mood.COMING
var _cover := 1
var _cover_age := 0.0
var _clock := 0.0


func reset() -> void:
	guard = 0
	punch = 0
	_age = 0.0
	_wait = 0.0


func think(bout: Bout, delta: float) -> void:
	punch = 0
	_age += delta
	_wait -= delta
	_cover_age += delta
	# something new to look at
	if bout.mood != _mood or bout.side != _seen or bout.clock < _clock:
		_mood = bout.mood
		_seen = bout.side
		_age = 0.0
		_wait = reflex * randf_range(0.8, 1.3)
	_clock = bout.clock
	if bout.cover != _cover:
		_cover = bout.cover
		_cover_age = 0.0
	match bout.mood:
		Bout.Mood.AIMING:
			if _wait <= 0.0 and _wait > -delta * 1.5:
				guard = bout.side if randf() > slip else [-1, 0, 1].pick_random()
			if randf() < greed * delta:
				punch = 1
		Bout.Mood.OPEN:
			if _wait <= 0.0 and bout.length - bout.clock > 0.12:
				_wait = pace * randf_range(0.85, 1.25)
				var is_known := _cover_age > reflex * 0.6
				punch = -bout.cover if is_known and randf() > blind else (1 if randf() < 0.5 else -1)
