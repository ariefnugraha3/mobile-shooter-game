class_name VaultBot
extends RefCounted

# opens safes the way a person does: turns until the needle rises, slows down, goes back when it
# has gone too far, and hides when the torch comes near. plays behind the title and in tests

# seconds until it reacts to the needle and to the watchman
var reflex := 0.22
var notice := 0.3
# marks a second while nothing stirs, and near a number
var haste := 14.0
var care := 5.0
# seconds before the light arrives at which it hides
var margin := 0.45
# how often it doesn't see him coming, and how unsteady its hand is
var miss := 0.03
var shiver := 0.15

var turned := 0.0
var is_hiding := false

var _seen: Array[float] = []
var _way := 1.0
var _number := INF
var _first_way := 1.0
var _best := 0.0
var _turns := 0
var _is_fooled := false
var _speed := 0.0
var _danger := 0.0
var _safe_for := 0.0
var _is_blind := false
var _was_away := true


# leaves what it does in turned (marks) and is_hiding
func think(lock: SafeLock, watch: Watchman, delta: float) -> void:
	_watch_out(watch, delta)
	turned = 0.0
	_seen.append(lock.level())
	var late := _seen.size() - maxi(roundi(reflex / delta), 1)
	var level := _seen[maxi(late, 0)]
	if late > 0:
		_seen = _seen.slice(late)
	if lock.is_open() or is_hiding:
		_speed = 0.0
		return
	if lock.numbers[lock.done] != _number:
		_number = lock.numbers[lock.done]
		_way = lock.way()
		_first_way = _way
		_turns = 0
		_is_fooled = false
		_best = 0.0
		_seen.assign([0.0])
		level = 0.0
	# no worn spot lifts the needle this far, so this is the number after all
	if _is_fooled and level > SafeLock.WORN_RISE + 0.1:
		_is_fooled = false
		_best = level
	# nobody turns faster than the needle can be followed
	var wanted := minf(haste, lock.reach / (reflex + 0.05) * 0.7)
	if level >= 1.0:
		wanted = 0.0
	elif level > 0.06:
		wanted = lerpf(minf(care * 1.6, wanted), minf(care * 0.6, lock.gap * 1.5 / (reflex + 0.1)), level)
		# it falls again, the number lies behind
		if _is_fooled:
			wanted = care * 2.0
		elif level < _best - 0.14:
			_turn_back()
			_best = level
		_best = maxf(_best, level)
	else:
		if _best > 0.2 and not _is_fooled:
			_turn_back()
		_best = 0.0
		_is_fooled = false
	if absf(lock.at - lock.numbers[lock.done]) > SafeLock.FARTHEST + 4.0:
		_way = signf(lock.numbers[lock.done] - lock.at)
		_first_way = _way
	_speed = move_toward(_speed, wanted, delta * 90.0)
	turned = _way * _speed * delta * (1.0 + randf_range(-shiver, shiver))


# a worn spot rises and falls without ever getting there. after two tries it goes on
func _turn_back() -> void:
	_way = -_way
	_turns += 1
	if _best < 0.6 and _turns >= 2:
		_is_fooled = true
		_turns = 0
		_way = _first_way


func _watch_out(watch: Watchman, delta: float) -> void:
	if watch.mode == Watchman.Mode.AWAY:
		_was_away = true
	elif _was_away:
		_was_away = false
		_is_blind = randf() < miss
	var is_near := not _is_blind and (watch.is_lit() or watch.arrives_in() < margin + notice or absf(watch.x) < Watchman.WIDE + 1.2 and watch.mode == Watchman.Mode.STANDING)
	if is_near:
		_danger += delta
		_safe_for = 0.0
	else:
		_safe_for += delta
		_danger = 0.0
	if _danger >= notice:
		is_hiding = true
	elif _safe_for >= notice:
		is_hiding = false
