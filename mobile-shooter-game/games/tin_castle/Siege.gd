class_name Siege
extends RefCounted

# everything that happens in front of the gate, without nodes. x runs to the right, d is how far
# away from the wall something is

signal wave_began(number: int)
signal wave_ended(number: int)
signal flung(shot: Shot)
signal landed(shot: Shot, felled: int)
signal felled(unit: Unit)
signal bounced(unit: Unit)
signal struck(harm: float, unit: Unit)
signal broken

enum Kind { SOLDIER, RIDER, SHIELD, RAM, TOWER }
enum Load { BOULDER, PEBBLES, POT }

class Unit:
	var kind := Kind.SOLDIER
	var x := 0.0
	var d := 0.0
	# where in the field it walks before it turns to the gate
	var lane := 0.0
	var health := 1.0
	var most := 1.0
	var pace := 1.0
	# seconds it goes on burning
	var burning := 0.0
	var is_at_gate := false
	var slot := 0
	var clock := 0.0
	var swing := 0.0
	var hurt := 0.0

class Shot:
	var load := Load.BOULDER
	var target := Vector2.ZERO
	var clock := 0.0
	var time := 1.0

class Fire:
	var at := Vector2.ZERO
	var left := 0.0

# health, pace, cost in a wave, first wave, harm to the gate a second (or a blow), points
const SPECS := {
	Kind.SOLDIER: {"health": 1.0, "pace": 1.0, "cost": 1.0, "from": 0, "harm": 2.4, "points": 10},
	Kind.RIDER: {"health": 1.0, "pace": 2.0, "cost": 0.9, "from": 1, "harm": 1.8, "points": 15},
	Kind.SHIELD: {"health": 2.0, "pace": 0.85, "cost": 1.8, "from": 2, "harm": 3.0, "points": 20},
	Kind.RAM: {"health": 17.0, "pace": 0.85, "cost": 5.0, "from": 3, "harm": 14.0, "points": 60},
	Kind.TOWER: {"health": 27.0, "pace": 0.68, "cost": 8.0, "from": 5, "harm": 34.0, "points": 100},
}
const LOADS := {
	Load.BOULDER: {"radius": 1.5, "harm": 7.0, "reload": 1.35},
	Load.PEBBLES: {"radius": 2.6, "harm": 1.1, "reload": 1.0},
	Load.POT: {"radius": 1.8, "harm": 0.6, "reload": 2.1},
}
const WOODEN := [Kind.RAM, Kind.TOWER]
const START := 24.0
const NEAREST := 1.2
const FARTHEST := 22.0
# how far to the side a full pull throws
const ACROSS := 6.0
const LANES := 4.6
# from here on everybody walks to the gate
const TURN_IN := 11.0
# a shot that comes this close to somebody still hits, thumbs are not that exact
const ASSIST := 0.7
const FLIGHT := Vector2(0.55, 0.026)
const GATE := 100.0
const REPAIR := 26.0
const REST := 2.6
const FIRE_TIME := 4.5
const FIRE_HARM := 1.5
const BURN_TIME := 5.0
const BURN_HARM := 2.0
const RAM_SWING := 1.5
const FIRST_WAVE := 6.0
const EACH_WAVE := 2.1
# everybody walks faster and wood gets thicker with every wave, without end
const FASTER := 0.03
const THICKER := 0.06
# every shot in a row that hits somebody winds the catapult a bit faster
const QUICKER := 0.045
const STREAK := 12

var wave := 0
var gate := GATE
var units: Array[Unit] = []
var shots: Array[Shot] = []
var fires: Array[Fire] = []
var load := Load.BOULDER
# seconds until the catapult is ready again
var reload := 0.0
var reload_time := 1.0
var streak := 0
var is_resting := true
var rest := REST
# nothing new comes while the castle rolls
var is_held := false
var is_over := false
var speed_scale := 1.0
var harm_scale := 1.0
var budget_scale := 1.0
var repair := REPAIR
var reload_scale := 1.0
var assist := ASSIST
var thicker_scale := 1.0

var _queue: Array[Dictionary] = []
var _mustered := 1
var _next := 0.0


func apply_difficulty(level: Difficulty.Level) -> void:
	speed_scale = float(Difficulty.pick(level, 0.8, 1.0, 1.25))
	harm_scale = float(Difficulty.pick(level, 0.7, 1.0, 1.35))
	budget_scale = float(Difficulty.pick(level, 0.82, 1.0, 1.2))
	repair = float(Difficulty.pick(level, 40.0, REPAIR, 14.0))
	reload_scale = float(Difficulty.pick(level, 0.85, 1.0, 1.15))
	assist = float(Difficulty.pick(level, 1.0, ASSIST, 0.35))
	thicker_scale = float(Difficulty.pick(level, 0.65, 1.0, 1.4))


func reset() -> void:
	wave = 0
	gate = GATE
	units.clear()
	shots.clear()
	fires.clear()
	_queue.clear()
	load = Load.BOULDER
	reload = 0.0
	streak = 0
	is_resting = true
	rest = REST
	is_held = false
	is_over = false


# pull: x to the side, y down, both as a share of the longest pull. it flies the other way
static func target_of(pull: Vector2) -> Vector2:
	return Vector2(-pull.x * ACROSS, lerpf(NEAREST, FARTHEST, clampf(pull.y, 0.0, 1.0)))


static func pull_for(target: Vector2) -> Vector2:
	return Vector2(clampf(-target.x / ACROSS, -1.0, 1.0), clampf(inverse_lerp(NEAREST, FARTHEST, target.y), 0.0, 1.0))


static func flight_time(d: float) -> float:
	return FLIGHT.x + d * FLIGHT.y


static func first_wave_of(kind: Kind) -> int:
	return SPECS[kind].from


# how much of this wave is done with
func progress() -> float:
	return 0.0 if is_resting else 1.0 - float(_queue.size() + units.size()) / _mustered


func speed() -> float:
	return (1.0 + wave * FASTER) * speed_scale


func is_ready() -> bool:
	return reload <= 0.0 and not is_over


func next_load() -> void:
	load = ((load + 1) % Load.size()) as Load


func fling(pull: Vector2) -> bool:
	if not is_ready():
		return false
	var shot := Shot.new()
	shot.load = load
	shot.target = target_of(pull)
	shot.time = flight_time(shot.target.y)
	_nudge(shot)
	shots.append(shot)
	reload_time = LOADS[load].reload * reload_scale * (1.0 - mini(streak, STREAK) * QUICKER)
	reload = reload_time
	flung.emit(shot)
	return true


func step(delta: float) -> void:
	reload = maxf(reload - delta, 0.0)
	if not is_over:
		_send(delta)
	for unit: Unit in units.duplicate():
		_walk(unit, delta)
	for shot: Shot in shots.duplicate():
		shot.clock += delta
		if shot.clock >= shot.time:
			shots.erase(shot)
			_land(shot)
	for fire: Fire in fires.duplicate():
		fire.left -= delta
		if fire.left <= 0.0:
			fires.erase(fire)
	if gate <= 0.0 and not is_over:
		gate = 0.0
		is_over = true
		broken.emit()


func _send(delta: float) -> void:
	if is_resting:
		if is_held:
			return
		rest -= delta
		if rest <= 0.0:
			is_resting = false
			_muster()
			wave_began.emit(wave)
		return
	if not _queue.is_empty():
		_next -= delta
		if _next <= 0.0:
			var entry: Dictionary = _queue.pop_front()
			_enter(entry.kind, entry.lane)
			_next = entry.pause / speed()
	elif units.is_empty():
		is_resting = true
		rest = REST
		gate = minf(gate + repair, GATE)
		wave += 1
		wave_ended.emit(wave - 1)


# who comes in this wave, and when
func _muster() -> void:
	_queue.clear()
	_next = 0.0
	var budget := (FIRST_WAVE + wave * EACH_WAVE) * budget_scale
	var kinds := SPECS.keys().filter(func(kind: Kind) -> bool: return SPECS[kind].from <= wave)
	var newest: Kind = kinds.back()
	var is_first: bool = SPECS[newest].from == wave
	while budget > 0.0:
		var kind: Kind = newest if is_first else kinds.pick_random()
		is_first = false
		if SPECS[kind].cost > budget + 1.0:
			kind = Kind.SOLDIER
		var lane := randf_range(-LANES, LANES)
		var count := 1
		if kind == Kind.RIDER:
			count = 3
		elif kind == Kind.SOLDIER:
			count = randi_range(1, 3)
		for i in count:
			budget -= SPECS[kind].cost
			var is_last := i == count - 1
			_queue.append({"kind": kind, "lane": clampf(lane + (i - (count - 1) * 0.5) * 1.1, -LANES, LANES),
					"pause": (2.6 if kind in WOODEN else 1.9) if is_last else 0.25})
	_mustered = maxi(_queue.size(), 1)


func _enter(kind: Kind, lane: float) -> void:
	var unit := Unit.new()
	unit.kind = kind
	unit.lane = lane
	unit.x = lane
	unit.d = START
	unit.pace = SPECS[kind].pace * randf_range(0.92, 1.08)
	unit.most = SPECS[kind].health * (1.0 + wave * THICKER * thicker_scale if kind in WOODEN else 1.0)
	unit.health = unit.most
	unit.clock = randf() * 3.0
	units.append(unit)


func _walk(unit: Unit, delta: float) -> void:
	unit.clock += delta
	unit.hurt = maxf(unit.hurt - delta, 0.0)
	if unit.burning > 0.0:
		unit.burning -= delta
		_harm(unit, BURN_HARM * delta)
	for fire in fires:
		if Vector2(unit.x, unit.d).distance_to(fire.at) < LOADS[Load.POT].radius:
			_harm(unit, FIRE_HARM * delta)
			if unit.kind in WOODEN:
				unit.burning = BURN_TIME
	if unit.health <= 0.0 or is_over:
		return
	if unit.is_at_gate:
		_batter(unit, delta)
		return
	var stop := 0.9 + (0.85 * (unit.slot / 5) if unit.slot >= 0 else 0.0)
	unit.d -= unit.pace * speed() * delta
	var goal := way(unit, unit.d)
	if unit.kind == Kind.RIDER and unit.d > 3.0:
		goal += sin(unit.clock * 3.0) * 0.7
	unit.x = lerpf(unit.x, goal, 1.0 - exp(-delta * 6.0))
	if unit.d <= stop:
		unit.is_at_gate = true
	elif unit.d < 4.0 and unit.slot == 0 and not unit.kind in WOODEN:
		unit.slot = _free_slot(unit)


# x of its way at this distance
func way(unit: Unit, d: float) -> float:
	if d >= TURN_IN:
		return unit.lane
	var beside := (unit.slot % 5 - 2) * 0.62 if not unit.kind in WOODEN else 0.0
	return lerpf(beside, unit.lane, smoothstep(0.0, 1.0, (d - 1.0) / (TURN_IN - 1.0)))


# where it is going to be
func ahead(unit: Unit, time: float) -> Vector2:
	if unit.is_at_gate:
		return Vector2(unit.x, unit.d)
	var d := maxf(unit.d - unit.pace * speed() * time, minf(unit.d, 1.0))
	return Vector2(way(unit, d), d)


func _nudge(shot: Shot) -> void:
	var nearest := Vector2.INF
	for unit in units:
		var at := ahead(unit, shot.time)
		if at.distance_to(shot.target) < nearest.distance_to(shot.target):
			nearest = at
	var off := nearest.distance_to(shot.target)
	if off > 0.01 and off < LOADS[shot.load].radius + assist:
		shot.target = shot.target.move_toward(nearest, assist)


func _free_slot(unit: Unit) -> int:
	for slot in [2, 1, 3, 0, 4, 7, 6, 8, 5, 9]:
		if not units.any(func(other: Unit) -> bool: return other != unit and other.d < 4.5 and other.slot == slot):
			return slot
	return randi_range(10, 14)


func _batter(unit: Unit, delta: float) -> void:
	unit.swing += delta
	match unit.kind:
		Kind.RAM:
			if unit.swing >= RAM_SWING:
				unit.swing = 0.0
				_strike(SPECS[unit.kind].harm, unit)
		Kind.TOWER:
			if unit.swing >= 1.2:
				_strike(SPECS[unit.kind].harm, unit)
				units.erase(unit)
		_:
			if unit.swing >= 1.0:
				unit.swing = 0.0
				_strike(SPECS[unit.kind].harm, unit)


func _strike(harm: float, unit: Unit) -> void:
	var dealt := harm * harm_scale
	gate -= dealt
	struck.emit(dealt, unit)


func _land(shot: Shot) -> void:
	var spec: Dictionary = LOADS[shot.load]
	var count := 0
	var has_hit := false
	for unit: Unit in units.duplicate():
		var reach: float = spec.radius + (0.5 if unit.kind in WOODEN else 0.0)
		if Vector2(unit.x, unit.d).distance_to(shot.target) > reach:
			continue
		var harm: float = spec.harm
		if shot.load == Load.PEBBLES and unit.kind != Kind.SOLDIER and unit.kind != Kind.RIDER:
			harm = 0.0
			bounced.emit(unit)
		else:
			has_hit = true
		if shot.load == Load.POT and unit.kind in WOODEN:
			unit.burning = BURN_TIME
		if harm > 0.0 and _harm(unit, harm):
			count += 1
	if shot.load == Load.POT:
		var fire := Fire.new()
		fire.at = shot.target
		fire.left = FIRE_TIME
		fires.append(fire)
	streak = streak + 1 if has_hit else 0
	landed.emit(shot, count)


# true if that was the end of it
func _harm(unit: Unit, harm: float) -> bool:
	if unit.health <= 0.0:
		return false
	unit.health -= harm
	if harm > 0.3:
		unit.hurt = 0.15
	if unit.health > 0.0:
		return false
	units.erase(unit)
	felled.emit(unit)
	return true
