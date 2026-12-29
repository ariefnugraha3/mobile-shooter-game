class_name Airlift
extends RefCounted

# flight, ladder, passengers and fuel, without nodes. one passenger weighs exactly one notch of
# the lever: with n of them aboard the copter hovers at notch HOVER + n

signal boarded(person: RoofTown.Person)
signal delivered(person: RoofTown.Person, number: int)
signal bumped(force: float, is_water: bool)
signal dropped(person: RoofTown.Person)

const NOTCHES := 9
const HOVER := 3
const SEATS := 5
# units a second for every notch above or below hovering, and direct UP/DOWN climb speed
const CLIMB := 1.25
const DIRECT_CLIMB := 4.4
const BOUNCE_TIME := 0.16
const SPEED := 6.5
# lost at full load
const HEAVY := 0.25
const LEAN := 2.1
const EDGE := 7.6
const CEILING := 9.0
# from the middle of the copter down to its skids, and from there to the end of the ladder
const BELLY := 0.7
const GIRTH := 0.75
const LADDER := 3.0
# how far the end of the ladder may be above the ground, and how much of it may lie there
const REACH := 0.55
const SLACK := 2.3
const GRAB := 0.5
const BOARD_TIME := 0.5
const LEAVE_TIME := 0.34

const TANK := 36.0
const BURN := 0.95
const BURN_NOTCH := 0.12
# seconds of fuel for each person brought home. half of it is left after so many people, and it
# goes on shrinking, so that every run ends
const GAIN := 5.5
const GAIN_HALF := 110.0
const BUMP_COST := 10.0
const BUMP_REST := 1.1

const WIND_FROM := 2
const WIND_MORE := 0.45
const WIND_MOST := 4.2

var town := RoofTown.new()
var x := 0.0
var y := 0.0
var s := 0.0
var velocity := Vector2.ZERO
var lift := 0.0
var notch := HOVER
# end of the ladder, seen from where it would hang at rest
var swing := Vector2.ZERO
var riders: Array[RoofTown.Person] = []
var fuel := TANK
var saved := 0
var leg := 1
# sideways push, and the one that is coming
var wind := 0.0
var gust := 0.0
var is_falling := false
var burn_scale := 1.0
var gain_scale := 1.0
var bump_cost := BUMP_COST
var wind_from := WIND_FROM
var wind_scale := 1.0
var calm_scale := 1.0
var board_time := BOARD_TIME

var _swing_speed := Vector2.ZERO
var _busy := 0.0
var _visit := 0
var _bump_rest := 0.0
var _bounce_left := 0.0
var _gust_left := 0.0
var _calm_left := 5.0


func apply_difficulty(level: Difficulty.Level) -> void:
	burn_scale = float(Difficulty.pick(level, 0.82, 1.0, 1.25))
	gain_scale = float(Difficulty.pick(level, 1.2, 1.0, 0.82))
	bump_cost = float(Difficulty.pick(level, 7.0, BUMP_COST, 14.0))
	wind_from = int(Difficulty.pick(level, 4, WIND_FROM, 1))
	wind_scale = float(Difficulty.pick(level, 0.7, 1.0, 1.2))
	calm_scale = float(Difficulty.pick(level, 1.3, 1.0, 0.75))
	board_time = float(Difficulty.pick(level, 0.38, BOARD_TIME, 0.62))
	town.flood_scale = float(Difficulty.pick(level, 0.72, 1.0, 1.35))
	town.current_scale = float(Difficulty.pick(level, 0.75, 1.0, 1.3))


func reset(from: float) -> void:
	town.reset(from)
	x = 0.0
	s = from
	y = 4.6
	velocity = Vector2.ZERO
	lift = 0.0
	swing = Vector2.ZERO
	_swing_speed = Vector2.ZERO
	riders.clear()
	fuel = TANK
	saved = 0
	leg = 1
	wind = 0.0
	gust = 0.0
	is_falling = false
	_busy = 0.0
	_visit = 0
	_bump_rest = 0.0
	_bounce_left = 0.0
	_gust_left = 0.0
	_calm_left = 5.0


# the notch at which it keeps its height
func hover() -> int:
	return HOVER + riders.size()


# end of the ladder. it can't go below what is under it
func hook() -> Vector3:
	return Vector3(x + swing.x, y - BELLY - LADDER, s + swing.y)


func fuel_ratio() -> float:
	return fuel / TANK


static func gain(saved_before: int) -> float:
	return GAIN / (1.0 + saved_before / GAIN_HALF)


# stick: x to the right, y forwards; direct_dir: +1 UP, -1 DOWN, 0 hold/notch trim
func step(delta: float, stick: Vector2, lever: int, direct_dir := 0) -> void:
	notch = lever
	leg = town.next_barge(s).leg
	_blow(delta)
	var load := riders.size() / float(SEATS)
	var wish := stick.limit_length(1.0) * SPEED * (1.0 - HEAVY * load)
	var climb := (lever - hover()) * CLIMB
	if is_falling:
		wish *= 0.3
		climb = -5.0
	elif direct_dir != 0:
		climb = float(direct_dir) * DIRECT_CLIMB * (1.0 - 0.15 * load)
		_bounce_left = 0.0
	var before := velocity
	velocity = velocity.lerp(wish + Vector2(wind, 0.0), 1.0 - exp(-LEAN * delta))
	if is_falling:
		lift = move_toward(lift, climb, 12.0 * delta)
	elif _bounce_left > 0.0:
		_bounce_left = maxf(_bounce_left - delta, 0.0)
		lift = move_toward(lift, climb, 18.0 * delta)
	else:
		# instant vertical response with zero lag
		lift = climb
	x += velocity.x * delta
	s += velocity.y * delta
	y += lift * delta
	if absf(x) > EDGE:
		x = signf(x) * EDGE
		velocity.x = 0.0
	if y > CEILING:
		y = CEILING
		lift = minf(lift, 0.0)
	_bump_rest = maxf(_bump_rest - delta, 0.0)
	_collide()
	_swing_speed += (-swing * 5.5 - _swing_speed * 1.5 - (velocity - before) / maxf(delta, 0.001) * 0.32) * delta
	swing = (swing + _swing_speed * delta).limit_length(1.5)
	town.step(delta, s, leg)
	_hang()
	if not is_falling:
		_busy = maxf(_busy - delta, 0.0)
		_deliver()
		_fetch(delta)
		fuel = maxf(fuel - (BURN + BURN_NOTCH * lever) * burn_scale * delta, 0.0)


# the roof or barge the ladder reaches, null over open water
func block_below() -> RoofTown.Block:
	var end := hook()
	for block in town.blocks:
		if block.top > 0.0 and block.holds(end.x, end.z, 0.35):
			return block
	return null


# whether the ladder has anything to do here
func is_wanted() -> bool:
	var below := block_below()
	if below != null and below.size == RoofTown.Size.BARGE:
		return not riders.is_empty()
	if riders.size() >= SEATS:
		return false
	var end := hook()
	for person in town.people:
		if person.mode == RoofTown.Mode.WAITING and person.block == below:
			return true
		if person.mode == RoofTown.Mode.SWIMMING and Vector2(person.x - end.x, person.s - end.z).length() < 1.6:
			return true
	return false


# whether somebody could take hold of the ladder at this height
func reaches(ground: float) -> bool:
	var above := y - BELLY - LADDER - ground
	return above < REACH and above > -SLACK


func _blow(delta: float) -> void:
	if _gust_left > 0.0:
		_gust_left -= delta
		if _gust_left <= 0.0:
			gust = 0.0
			_calm_left = randf_range(3.0, 6.5) * calm_scale
	elif leg > wind_from:
		_calm_left -= delta
		if _calm_left <= 0.0:
			_gust_left = randf_range(2.0, 3.5)
			gust = minf((0.8 + WIND_MORE * (leg - wind_from)) * wind_scale, minf(WIND_MOST * wind_scale, 4.5)) * (1.0 if randf() < 0.5 else -1.0)
	# it builds up, so that there is time to lean against it
	wind = move_toward(wind, gust, delta * 2.6)


func _collide() -> void:
	var floor_y := y - BELLY
	for block in town.blocks:
		if floor_y >= block.top or not block.holds(x, s, GIRTH):
			continue
		if floor_y > block.top - 0.45:
			_bump(absf(lift), false)
			y = block.top + BELLY
			lift = 0.0 if is_falling else 2.4
			_bounce_left = 0.0 if is_falling else BOUNCE_TIME
		else:
			# out through the nearest side
			var out := Vector2(x - block.x, s - block.s)
			var room := block.half + Vector2.ONE * GIRTH - out.abs()
			if room.x < room.y:
				x = block.x + signf(out.x) * (block.half.x + GIRTH)
				_bump(absf(velocity.x), false)
				velocity.x = signf(out.x) * maxf(absf(velocity.x) * 0.5, 1.6)
			else:
				s = block.s + signf(out.y) * (block.half.y + GIRTH)
				_bump(absf(velocity.y), false)
				velocity.y = signf(out.y) * maxf(absf(velocity.y) * 0.5, 1.6)
		floor_y = y - BELLY
	if is_falling:
		# afloat on its skids
		if floor_y < -0.25:
			y = BELLY - 0.25
			lift = 0.0
			velocity *= 0.95
	elif floor_y < 0.0:
		_bump(absf(lift), true)
		y = BELLY
		lift = 3.0
		_bounce_left = BOUNCE_TIME


func _bump(force: float, is_water: bool) -> void:
	if _bump_rest > 0.0 or is_falling:
		return
	_bump_rest = BUMP_REST
	fuel = maxf(fuel - bump_cost * clampf(force / 3.0, 0.6, 1.5), 0.0)
	bumped.emit(force, is_water)
	if not riders.is_empty():
		_busy = BUMP_REST
		var person: RoofTown.Person = riders.pop_back()
		person.mode = RoofTown.Mode.SWIMMING
		person.since = 0.0
		person.leg = leg
		dropped.emit(person)


func _hang() -> void:
	for person in riders:
		var down := (person.rung + 0.8) / (SEATS + 0.6)
		person.x = x + swing.x * down
		person.s = s + swing.y * down
		person.y = y - BELLY - LADDER * down


func _deliver() -> void:
	var below := block_below()
	if below == null or below.size != RoofTown.Size.BARGE:
		_visit = 0
		return
	if riders.is_empty() or _busy > 0.0 or not reaches(below.top):
		return
	_busy = LEAVE_TIME
	var person: RoofTown.Person = riders.pop_back()
	person.mode = RoofTown.Mode.SAFE
	person.since = 0.0
	person.block = below
	person.x = clampf(person.x, below.x - below.half.x + 0.4, below.x + below.half.x - 0.4)
	person.s = clampf(person.s, below.s - below.half.y + 0.4, below.s + below.half.y - 0.4)
	fuel = minf(fuel + gain(saved) * gain_scale, TANK)
	saved += 1
	_visit += 1
	delivered.emit(person, _visit)


# whoever stands on the roof under the ladder comes to it
func _fetch(delta: float) -> void:
	var end := hook()
	var below := block_below()
	for person in town.people:
		person.is_walking = false
		if person.mode != RoofTown.Mode.WAITING and person.mode != RoofTown.Mode.SWIMMING:
			continue
		var away := Vector2(end.x - person.x, end.z - person.s)
		if person.mode == RoofTown.Mode.WAITING:
			if person.block != below or riders.size() >= SEATS:
				continue
			var room := below.half - Vector2.ONE * 0.25
			var goal := Vector2(clampf(end.x, below.x - room.x, below.x + room.x), clampf(end.z, below.s - room.y, below.s + room.y))
			var spot := Vector2(person.x, person.s).move_toward(goal, RoofTown.WALK * delta)
			person.is_walking = away.length() > GRAB
			person.x = spot.x
			person.s = spot.y
		elif away.length() < 2.0:
			var paddled := Vector2(person.x, person.s).move_toward(Vector2(end.x, end.z), 0.9 * delta)
			person.x = paddled.x
			person.s = paddled.y
		if riders.size() < SEATS and _busy <= 0.0 and away.length() < GRAB + 0.1 and reaches(person.y):
			_busy = board_time
			person.mode = RoofTown.Mode.HANGING
			person.since = 0.0
			person.rung = riders.size()
			riders.append(person)
			boarded.emit(person)
