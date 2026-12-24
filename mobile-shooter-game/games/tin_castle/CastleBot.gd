class_name CastleBot
extends RefCounted

# looks who is most dangerous, picks what suits, leads the target and lets go. plays behind the
# title and in tests

# seconds to look, and to pull the string
var reflex := 0.3
var haste := 0.45
# how far off it throws, and how badly it judges where the target will be
var shiver := 0.35
var lead := 0.9
# how often it keeps the wrong load
var muddle := 0.1

# the string right now, and whether it is let go in this step
var pull := Vector2.ZERO
var is_letting_go := false
var wanted := Siege.Load.BOULDER

var _goal := Vector2.ZERO
var _wait := 0.0
var _is_pulling := false


func reset() -> void:
	pull = Vector2.ZERO
	_is_pulling = false
	_wait = 0.5


func think(siege: Siege, delta: float) -> void:
	is_letting_go = false
	_wait -= delta
	if not _is_pulling:
		pull = Vector2.ZERO
		if _wait > 0.0 or siege.reload > haste * 0.5:
			return
		if not _choose(siege):
			_wait = 0.1
			return
		_is_pulling = true
		_wait = haste * randf_range(0.8, 1.3)
	pull = pull.lerp(_goal, 1.0 - exp(-delta * 9.0 / maxf(haste, 0.05)))
	if _wait <= 0.0 and siege.is_ready():
		pull = _goal
		is_letting_go = true
		_is_pulling = false
		_wait = reflex * randf_range(0.7, 1.4)


func _choose(siege: Siege) -> bool:
	var best: Siege.Unit = null
	var most := -INF
	for unit in siege.units:
		if unit.d > Siege.FARTHEST - 1.0:
			continue
		var spec: Dictionary = Siege.SPECS[unit.kind]
		var worth: float = spec.harm / 3.0 - unit.d / (unit.pace * 6.0) - (2.5 if unit.burning > 2.0 else 0.0) + randf() * 0.5
		if siege.shots.any(func(shot: Siege.Shot) -> bool: return shot.target.distance_to(Vector2(unit.x, unit.d)) < 2.0):
			worth -= 2.0
		if worth > most:
			most = worth
			best = unit
	if best == null:
		return false
	var near := siege.units.filter(func(other: Siege.Unit) -> bool:
		return Vector2(other.x, other.d).distance_to(Vector2(best.x, best.d)) < 2.4 and other.kind in [Siege.Kind.SOLDIER, Siege.Kind.RIDER]).size()
	if best.kind in Siege.WOODEN:
		wanted = Siege.Load.BOULDER if best.burning > 0.0 else Siege.Load.POT
	elif best.kind == Siege.Kind.SHIELD:
		wanted = Siege.Load.BOULDER
	else:
		wanted = Siege.Load.PEBBLES if near >= 1 else Siege.Load.BOULDER
	if randf() < muddle:
		wanted = siege.load
	var there := siege.ahead(best, (haste + Siege.flight_time(best.d)) * lead * randf_range(0.9, 1.1))
	_goal = Siege.pull_for(there + Vector2(randfn(0.0, shiver), randfn(0.0, shiver * 1.4)))
	return true
