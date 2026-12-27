class_name SignalBot
extends RefCounted

# works the switches the way a person does: looks for the cut that is closest to a switch lying
# wrong, and throws one at a time. plays behind the title screen and in tests

# seconds until it has seen something, between two throws, and how far ahead it plans
var reflex := 0.3
var pause := 0.3
var sight := 2.2
# how often it reaches for the wrong switch, and how often it dozes off
var slip := 0.02
var lapse := 0.01

var wanted: Array[int] = [0, 0, 0, 0]

var _wait := 0.0
var _seen := {}


func think(traffic: Traffic, delta: float) -> void:
	_wait -= delta
	var best := INF
	var pick := []
	# the next one through each switch has it
	var busy := {}
	var turns := []
	for cut in traffic.cuts:
		if not _seen.has(cut):
			_seen[cut] = reflex * randf_range(0.7, 1.5)
		_seen[cut] -= delta
		for turn: Array in traffic.turns_ahead(cut):
			turns.append([turn[2] / cut.speed, turn[0], turn[1], cut])
	turns.sort_custom(_cmp_turn_asc)
	for turn: Array in turns:
		if busy.has(turn[1]):
			continue
		busy[turn[1]] = true
		if wanted[turn[1]] != turn[2] and turn[0] < sight and turn[0] < best and _seen[turn[3]] <= 0.0:
			best = turn[0]
			pick = turn
	if pick.is_empty() or _wait > 0.0:
		return
	_wait = pause * randf_range(0.7, 1.4) + (randf_range(0.8, 2.2) if randf() < lapse else 0.0)
	var max_switch := maxi(traffic.plan.switch_count - 1, 0)
	var i: int = pick[1] if randf() >= slip else clampi(pick[1] + (1 if randf() < 0.5 else -1), 0, max_switch)
	wanted[i] = 1 - wanted[i]
	if _seen.size() > 60:
		_seen.clear()


static func _cmp_turn_asc(a: Array, b: Array) -> bool:
	return a[0] < b[0]
