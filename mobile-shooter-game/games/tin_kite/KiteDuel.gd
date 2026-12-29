class_name KiteDuel
extends RefCounted

# the sky with its kites and the lines they hang on, without anything drawn.
# a kite flies where its nose points while the line is held and turns while it is loose. where two
# lines cross, the one that runs cuts the one that stands still

signal cut(rival: Kite)
signal lost
signal caught(rival: Kite)
signal warned(rival: Kite)
signal struck(rival: Kite)
signal scraped

enum Kind { DIAMOND, FISH, MOTH, DRAGON }
enum Mood { ARRIVE, DRIFT, STALK, WARN, PULL, REST, FALLING }

const WIDTH := 4.2
const FLOOR := 2.5
const CEILING := 10.4
const HAND := Vector2(0.25, 0.75)

# radians a second when steering left or right
const TURN_SPEED := 3.4
const GLIDE := 2.0
const PULL_SPEED := 7.8
const SINK := 0.12
const GUST := 0.35

# what a line that runs does to the other one, a second
const BITE := 0.95
const REST_BITE := 0.08
const HARM := 0.40
const COVER := 0.85
const SCRAPE := 0.08
const SHARPER := 0.014
const TOUGHER := 0.02
# thread won back with a kite that was caught
const HEAL := 0.12
const CATCH := 1.55
# it has to fall for a moment first
const LOOSE_TIME := 0.55

const WARN_TIME := 1.15
const WARN_LEAST := 0.65
const REST_TIME := 1.85
const REST_LEAST := 0.95
const HOMES := [3.7, -3.7, 2.5]
const SPECS := {
	Kind.DIAMOND: {"pace": 2.0, "tough": 1.0, "pull": 1.0, "points": 100},
	Kind.FISH: {"pace": 3.4, "tough": 0.75, "pull": 0.7, "points": 120},
	Kind.MOTH: {"pace": 1.6, "tough": 1.25, "pull": 1.7, "points": 150},
	Kind.DRAGON: {"pace": 1.5, "tough": 2.1, "pull": 1.2, "points": 300},
}


class Kite:
	var kind := Kind.DIAMOND
	var number := 0
	var hand := Vector2.ZERO
	var at := Vector2.ZERO
	var velocity := Vector2.ZERO
	# 0 is up, clockwise is positive
	var nose := 0.0
	# how fast the line runs, 1 is as fast as it can
	var rate := 0.0
	var wear := 0.0
	var is_loose := false
	# where the two lines touch
	var touch := Vector2.INF
	var mood := Mood.ARRIVE
	var left := 0.0
	var home := 0.0
	var goal := Vector2.ZERO
	var is_gone := false


var mine := Kite.new()
var rivals: Array[Kite] = []
var wind := 0.0
var met := 0
var cuts := 0
var time := 0.0
# nobody new comes, as between two places
var is_calm := false
var is_over := false
var bite := BITE
var harm := HARM
var scrape := SCRAPE
var heal := HEAL
var sharper := SHARPER
var tougher := TOUGHER
var warn_time := WARN_TIME
var warn_least := WARN_LEAST
var rest_time := REST_TIME
var rest_least := REST_LEAST
var two_from := 8
var three_from := 34

var _next_in := 0.0
var _scraped := 0.0


func apply_difficulty(level: Difficulty.Level) -> void:
	bite = float(Difficulty.pick(level, 1.2, BITE, 0.65))
	harm = float(Difficulty.pick(level, 0.28, HARM, 0.56))
	scrape = float(Difficulty.pick(level, 0.05, SCRAPE, 0.14))
	heal = float(Difficulty.pick(level, 0.18, HEAL, 0.07))
	sharper = float(Difficulty.pick(level, 0.009, SHARPER, 0.02))
	tougher = float(Difficulty.pick(level, 0.012, TOUGHER, 0.03))
	warn_time = float(Difficulty.pick(level, 1.5, WARN_TIME, 0.85))
	warn_least = float(Difficulty.pick(level, 0.85, WARN_LEAST, 0.45))
	rest_time = float(Difficulty.pick(level, 2.3, REST_TIME, 1.35))
	rest_least = float(Difficulty.pick(level, 1.2, REST_LEAST, 0.6))
	two_from = int(Difficulty.pick(level, 12, 8, 4))
	three_from = int(Difficulty.pick(level, 50, 34, 18))


func reset() -> void:
	mine = Kite.new()
	mine.hand = HAND
	mine.at = Vector2(0, 5.0)
	rivals.clear()
	met = 0
	cuts = 0
	time = 0.0
	wind = 0.0
	is_calm = false
	is_over = false
	_next_in = 2.5
	_scraped = 0.0


# steer: -1 left, +1 right; is_pulling: hold PULL to fly fast and slice strings
func step(delta: float, steer: float, is_pulling: bool) -> void:
	time += delta
	wind = sin(time * 0.31) * 0.6 + sin(time * 0.83 + 1.0) * 0.4
	_fly(delta, steer, is_pulling)
	for rival in rivals:
		_move(rival, delta)
	_rub(delta)
	rivals = rivals.filter(func(rival: Kite) -> bool: return not rival.is_gone)
	_next_in -= delta
	if not is_calm and not is_over and _next_in <= 0.0 and rivals.filter(func(one: Kite) -> bool: return one.mood != Mood.FALLING).size() < crowd():
		_invite()


func crowd() -> int:
	return 1 if met < two_from else (2 if met < three_from else 3)


func sharpness() -> float:
	return 0.75 + met * sharper


# nobody left but those who fall
func is_clear() -> bool:
	return rivals.all(func(rival: Kite) -> bool: return rival.mood == Mood.FALLING)


static func way(nose: float) -> Vector2:
	return Vector2(sin(nose), cos(nose))


# INF when they do not touch
static func crossing(a: Kite, b: Kite) -> Vector2:
	var point: Variant = Geometry2D.segment_intersects_segment(a.hand, a.at, b.hand, b.at)
	return Vector2.INF if point == null else point as Vector2


func _fly(delta: float, steer: float, is_pulling: bool) -> void:
	if is_over:
		_tumble(mine, delta)
		return
	mine.nose = fposmod(mine.nose + clampf(steer, -1.0, 1.0) * TURN_SPEED * delta, TAU)
	mine.is_loose = not is_pulling
	var target_rate := 1.0 if is_pulling else 0.15
	mine.rate = lerpf(mine.rate, target_rate, 1.0 - exp(-delta * 14.0))
	var goal := way(mine.nose) * (PULL_SPEED if is_pulling else GLIDE)
	if not is_pulling:
		goal += Vector2(wind * GUST, -SINK)
	mine.velocity = mine.velocity.lerp(goal, 1.0 - exp(-delta * (10.0 if is_pulling else 6.0)))
	mine.at += mine.velocity * delta
	mine.at = Vector2(clampf(mine.at.x, -WIDTH, WIDTH), minf(mine.at.y, CEILING))
	_scraped -= delta
	if mine.at.y < FLOOR:
		mine.at.y = FLOOR
		mine.nose = 0.0
		mine.velocity = Vector2(0, 3.0)
		if _scraped <= 0.0:
			_scraped = 1.0
			scraped.emit()
			_fray(scrape)


func _move(rival: Kite, delta: float) -> void:
	var spec: Dictionary = SPECS[rival.kind]
	if rival.mood != Mood.FALLING:
		rival.left -= delta
	var pace: float = spec.pace
	var rate := 0.06
	match rival.mood:
		Mood.FALLING:
			_tumble(rival, delta)
			if not is_over and rival.left > LOOSE_TIME and rival.at.distance_to(mine.at) < CATCH:
				rival.is_gone = true
				mine.wear = maxf(mine.wear - heal, 0.0)
				caught.emit(rival)
			return
		Mood.ARRIVE:
			rival.hand.x = move_toward(rival.hand.x, rival.home, delta * 4.0)
			if rival.left <= 0.0 and is_equal_approx(rival.hand.x, rival.home) and absf(rival.at.x) < WIDTH:
				_set_mood(rival, Mood.DRIFT, randf_range(0.8, 1.8))
		Mood.DRIFT:
			if rival.goal.distance_to(rival.at) < 0.5:
				rival.goal = _own_sky(rival)
			if rival.touch != Vector2.INF:
				_set_mood(rival, Mood.WARN, _warn_time() + randf_range(0.2, 0.6))
			elif rival.left <= 0.0:
				_set_mood(rival, Mood.STALK, 4.0)
		Mood.STALK:
			# across the other line, on the far side of it
			var on_line := mine.hand.lerp(mine.at, 0.72)
			rival.goal = Vector2(clampf(on_line.x - signf(rival.home) * 1.3, -WIDTH, WIDTH), clampf(on_line.y + 1.4, FLOOR + 1.5, CEILING - 0.4))
			if rival.touch != Vector2.INF:
				_set_mood(rival, Mood.WARN, _warn_time())
			elif rival.left <= 0.0:
				_set_mood(rival, Mood.DRIFT, randf_range(1.0, 2.0))
		Mood.WARN:
			pace *= 0.35
			if rival.left <= 0.0:
				_set_mood(rival, Mood.PULL, spec.pull * randf_range(0.9, 1.2))
				rival.goal = Vector2(rival.at.x + signf(rival.home) * 0.8, CEILING - 0.3)
				struck.emit(rival)
		Mood.PULL:
			rate = 1.0
			pace *= 1.2
			if rival.left <= 0.0:
				_set_mood(rival, Mood.REST, maxf(rest_time - met * 0.022, rest_least) * randf_range(0.9, 1.2))
				rival.goal = rival.at + Vector2(0, -0.8)
		Mood.REST:
			pace *= 0.25
			if rival.left <= 0.0:
				_set_mood(rival, Mood.DRIFT, randf_range(0.5, 1.4))
				rival.goal = _own_sky(rival)
	rival.is_loose = rival.mood == Mood.REST
	rival.rate = lerpf(rival.rate, rate, 1.0 - exp(-delta * 10.0))
	var to_goal := rival.goal - rival.at
	var wanted := to_goal.normalized() * minf(pace, to_goal.length() * 2.5)
	rival.velocity = rival.velocity.lerp(wanted, 1.0 - exp(-delta * 3.5))
	rival.at += rival.velocity * delta
	var heading := atan2(rival.velocity.x, maxf(rival.velocity.y + 1.6, 0.2)) + sin(time * 2.3 + rival.number) * 0.14
	rival.nose = lerp_angle(rival.nose, heading if not rival.is_loose else heading + sin(time * 5.0) * 0.5, 1.0 - exp(-delta * 5.0))


func _rub(delta: float) -> void:
	for rival in rivals:
		rival.touch = Vector2.INF
		if rival.mood == Mood.FALLING or is_over:
			continue
		rival.touch = crossing(mine, rival)
		if rival.touch == Vector2.INF:
			continue
		rival.wear += (REST_BITE + bite * mine.rate) * delta / (float(SPECS[rival.kind].tough) * (1.0 + met * tougher))
		if rival.wear >= 1.0:
			_let_fall(rival)
			cuts += 1
			_next_in = maxf(_next_in, randf_range(1.6, 2.6))
			cut.emit(rival)
			continue
		_fray(harm * rival.rate * (1.0 - COVER * mine.rate) * sharpness() * delta)


func _fray(harm: float) -> void:
	if is_over:
		return
	mine.wear += harm
	if mine.wear >= 1.0:
		mine.wear = 1.0
		is_over = true
		_let_fall(mine)
		lost.emit()


func _invite() -> void:
	var rival := Kite.new()
	rival.number = met
	met += 1
	rival.kind = _pick()
	var taken := rivals.filter(func(one: Kite) -> bool: return one.mood != Mood.FALLING).map(func(one: Kite) -> float: return one.home)
	var free := HOMES.filter(func(x: float) -> bool: return not taken.any(func(other: float) -> bool: return absf(other - x) < 0.1))
	rival.home = free.pick_random() * (-1.0 if taken.is_empty() and randf() < 0.5 else 1.0)
	var side := signf(rival.home)
	rival.hand = Vector2(rival.home + side * 5.0, -0.25)
	rival.at = Vector2(rival.home + side * 5.5, randf_range(5.0, 7.0))
	rival.goal = _own_sky(rival)
	_set_mood(rival, Mood.ARRIVE, 1.6)
	rivals.append(rival)
	_next_in = randf_range(3.0, 5.0)


# the plain ones first, then one kind after the other
func _pick() -> Kind:
	if met % 9 == 0:
		return Kind.DRAGON
	var roll := randf()
	if met > 2 and roll < 0.35:
		return Kind.FISH
	if met > 5 and roll > 0.7:
		return Kind.MOTH
	return Kind.DIAMOND


func _own_sky(rival: Kite) -> Vector2:
	return Vector2(clampf(signf(rival.home) * randf_range(1.6, WIDTH), -WIDTH, WIDTH), randf_range(5.0, CEILING - 1.0))


func _warn_time() -> float:
	return maxf(warn_time - met * 0.014, warn_least)


func _set_mood(rival: Kite, mood: Mood, seconds: float) -> void:
	rival.mood = mood
	rival.left = seconds
	if mood == Mood.WARN:
		warned.emit(rival)


func _let_fall(kite: Kite) -> void:
	kite.mood = Mood.FALLING
	kite.is_loose = true
	kite.touch = Vector2.INF
	kite.rate = 0.0
	kite.left = 0.0


# sways down like a leaf, and is out of sight in the end
func _tumble(kite: Kite, delta: float) -> void:
	kite.left += delta
	var sway := sin(kite.left * 2.4 + kite.number)
	kite.velocity = kite.velocity.lerp(Vector2(sway * 1.5 + wind * 0.6, -1.35), 1.0 - exp(-delta * 2.5))
	kite.at += kite.velocity * delta
	kite.nose += (1.2 + sway) * delta
	if kite != mine:
		kite.at.x = clampf(kite.at.x, -WIDTH, WIDTH)
	kite.is_gone = kite.at.y < 0.2
