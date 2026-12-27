class_name Bout
extends RefCounted

# one fight, without nodes. the other one is wound up for a series of blows, block them and its
# spring has run down: then it stands open, but it still covers one cheek.
# sides are those of the picture: -1 left, 0 middle, 1 right

signal wound(blows: int)
signal aimed(side: int)
signal feinted(side: int)
signal blocked(side: int, is_sharp: bool)
signal struck(side: int)
signal opened(seconds: float)
signal hit(side: int, streak: int)
signal clanked(side: int)
signal closed
signal floored

enum Mood { COMING, RESTING, AIMING, STRIKING, OPEN, FLOORED }

const COME_TIME := 1.0
const STRIKE_TIME := 0.13
# between the blows of one series
const GAP := 0.2
# the glove is out and back again, no guard meanwhile
const PUNCH_TIME := 0.22
const PUNCH_LANDS := 0.07
# the guard went up at the last moment
const SHARP := 0.24
# seconds it draws back, stands open and rests, at first and in the long run
const TELL := Vector2(1.25, 0.52)
const OPEN := Vector2(2.9, 1.6)
const REST := Vector2(1.1, 0.45)
const EASE := 9.0
# and all of that gets shorter with every one, without end
const FASTER := 0.028
const TOUGH := 8.0
const TOUGHER := 0.8
# a feint shows up at this share of the time, and then leaves so much of it
const TURN_AT := 0.5
const TURN_LEFT := 0.8

var number := 0
var foe: Dictionary = Foes.ALL[0]
var mood := Mood.COMING
var clock := 0.0
var length := COME_TIME
# still to come in this series
var series: Array[int] = []
var side := 0
var health := 1.0
var most_health := 1.0
var guard := 0
# which cheek it covers while it stands open
var cover := 1
var streak := 0
# seconds since each of our gloves went out, left first
var gloves: Array[float] = [9.0, 9.0]
var flinch := 0.0
# blows in this series, and whether it is being wound up for them right now
var count := 0
var is_winding := false
var tell_scale := 1.0
var open_scale := 1.0
var rest_scale := 1.0
var faster_scale := 1.0
var tough_scale := 1.0
var feint_scale := 1.0
var clank_cost := 0.3

var _landed: Array[bool] = [true, true]
var _guard_age := 9.0
var _good := 0
var _will_feint := false


func apply_difficulty(level: Difficulty.Level) -> void:
	tell_scale = float(Difficulty.pick(level, 1.25, 1.0, 0.82))
	open_scale = float(Difficulty.pick(level, 1.25, 1.0, 0.82))
	rest_scale = float(Difficulty.pick(level, 1.2, 1.0, 0.85))
	faster_scale = float(Difficulty.pick(level, 0.7, 1.0, 1.35))
	tough_scale = float(Difficulty.pick(level, 0.8, 1.0, 1.25))
	feint_scale = float(Difficulty.pick(level, 0.5, 1.0, 1.35))
	clank_cost = float(Difficulty.pick(level, 0.15, 0.3, 0.45))


func setup(which: int) -> void:
	number = which
	foe = Foes.at(which)
	most_health = maxf(roundf((TOUGH + which * TOUGHER) * foe.tough * tough_scale), 3.0)
	health = most_health
	mood = Mood.COMING
	clock = 0.0
	length = COME_TIME
	series.clear()
	streak = 0
	flinch = 0.0
	gloves = [9.0, 9.0]
	_landed = [true, true]


func pressure(span: Vector2) -> float:
	return lerpf(span.y, span.x, exp(-number / EASE)) / (1.0 + number * FASTER * faster_scale)


func tell_time() -> float:
	return pressure(TELL) * foe.tell * tell_scale


# 0 to 1 through the mood it is in
func share() -> float:
	return clampf(clock / length, 0.0, 1.0)


# blows of this series that have not come yet
func to_come() -> int:
	return series.size() + int(mood == Mood.AIMING)


func is_guard_up() -> bool:
	return gloves[0] > PUNCH_TIME and gloves[1] > PUNCH_TIME


func set_guard(to: int) -> void:
	if to != guard:
		guard = to
		_guard_age = 0.0


# our glove on this side goes out
func punch(which: int) -> void:
	var i := 0 if which < 0 else 1
	if gloves[i] < PUNCH_TIME or mood == Mood.FLOORED or mood == Mood.COMING:
		return
	gloves[i] = 0.0
	_landed[i] = false


func step(delta: float) -> void:
	clock += delta
	_guard_age += delta
	flinch = maxf(flinch - delta, 0.0)
	for i in 2:
		gloves[i] += delta
		if not _landed[i] and gloves[i] >= PUNCH_LANDS:
			_landed[i] = true
			_land(-1 if i == 0 else 1)
	match mood:
		Mood.COMING:
			if clock >= length:
				_rest(0.5)
		Mood.RESTING:
			if clock >= length:
				_aim()
		Mood.AIMING:
			if _will_feint and clock >= length * TURN_AT:
				_will_feint = false
				side = _other(side)
				length = maxf(length * TURN_LEFT, 0.32 if tell_scale < 1.0 else 0.38)
				clock = 0.0
				feinted.emit(side)
			elif clock >= length:
				_enter(Mood.STRIKING, STRIKE_TIME)
		Mood.STRIKING:
			if clock >= length:
				_arrive()
		Mood.OPEN:
			if clock >= length:
				closed.emit()
				streak = 0
				_rest(1.0)


func _enter(next: Mood, seconds: float) -> void:
	mood = next
	clock = 0.0
	length = seconds


func _rest(times: float) -> void:
	_enter(Mood.RESTING, pressure(REST) * rest_scale * times)
	is_winding = true
	_wind_up()


func _wind_up() -> void:
	var span: Vector2i = foe.punches
	count = randi_range(span.x, span.y) + mini(Foes.lap(number), 2)
	_good = 0
	for i in count:
		if randf() < foe.middle:
			series.append(0)
		else:
			series.append(1 if randf() < 0.5 else -1)
	wound.emit(count)


func _aim() -> void:
	side = series.pop_front()
	is_winding = false
	# within a series the next one comes sooner
	_enter(Mood.AIMING, tell_time() * (1.0 if series.size() == count - 1 else 0.82))
	_will_feint = randf() < minf(foe.feint * feint_scale, 0.85)
	aimed.emit(side)


func _other(than: int) -> int:
	return 0 if than != 0 and randf() < foe.middle else (-than if than != 0 else (1 if randf() < 0.5 else -1))


func _arrive() -> void:
	if guard == side and is_guard_up():
		_good += 1
		blocked.emit(side, _guard_age < SHARP)
	else:
		struck.emit(side)
	if not series.is_empty():
		_enter(Mood.RESTING, GAP)
	elif _good == 0:
		_rest(1.0)
	else:
		# the more were blocked, the longer it stands there
		cover = 1 if randf() < 0.5 else -1
		streak = 0
		_enter(Mood.OPEN, pressure(OPEN) * open_scale * lerpf(0.45, 1.0, float(_good) / count))
		opened.emit(length)


func _land(which: int) -> void:
	if mood != Mood.OPEN or which == cover:
		# it takes a moment off when it was open
		if mood == Mood.OPEN:
			clock += clank_cost
			streak = 0
		clanked.emit(which)
		return
	streak += 1
	health -= 1.0
	flinch = 0.16
	if randf() < 0.6:
		cover = -cover
	hit.emit(which, streak)
	if health <= 0.0:
		_enter(Mood.FLOORED, 1.6)
		floored.emit()
