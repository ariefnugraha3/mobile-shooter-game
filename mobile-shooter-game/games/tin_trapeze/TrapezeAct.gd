class_name TrapezeAct
extends RefCounted

# swinging, letting go, flying and catching, without anything drawn.
# x runs to the right along the way, y is up from the street. the hands are what is followed

signal caught(rig: Rig, turns: int, is_clean: bool)
signal let_go
signal grasped(is_too_early: bool)
signal hooped
signal fell
signal slipped
signal landed
signal back_up
signal silent

enum Mode { HANG, FLY, FALL }
enum Kind { BAR, SHORT, TROLLEY, PARTNER }

const PIVOT_Y := 9.7
const NET := 0.6
const GRAVITY := 14.0
const FLY_GRAVITY := 10.0
# automatic pumping while hanging builds a reliable launch swing
const AUTO_PUMP := 1.45
const TARGET_SWING := 1.15
const DRAG := 0.08
const WIDEST := 1.32
const KICK := 1.12
# how much of the flight goes on into the next swing
const CARRY := 0.5
# how near the bar has to be, and what counts as clean
const REACH := 1.4
const CLEAN := 0.72
# hands stay ready this long after tapping grab (or while held)
const CLOSE := 0.9
const TURN_TIME := 0.62

const CHEER_START := 0.8
const DRAIN := 0.018
const DRAIN_MORE := 0.0003
const CATCH_CHEER := 0.16
const TURN_CHEER := 0.035
const CLEAN_CHEER := 0.05
const HOOP_CHEER := 0.05
const FALL_COST := 0.24
const CLIMB_TIME := 1.5
const MAX_LIVES := 3
const RECOVER_STREAK := 8
# max seconds allowed on one bar before the monkey loses its grip
const HANG_TIME := 6.0
const HANG_MIN := 3.2
const HANG_TIGHTEN := 0.04

const GAP_FROM := 4.8
const GAP_TO := 5.85
const LENGTHS := {Kind.BAR: 3.2, Kind.SHORT: 2.5, Kind.TROLLEY: 3.2, Kind.PARTNER: 3.0}


class Rig:
	var kind := Kind.BAR
	var number := 0
	var x := 0.0
	var length := 3.2
	# to the right is positive
	var angle := 0.0
	var speed := 0.0
	# how it swings while nobody hangs on it
	var wide := 0.0
	var phase := 0.0
	# a trolley rolls to and fro
	var roll := 0.0
	# height of a hoop in the gap before it, NAN without one
	var hoop := NAN
	var hoop_x := 0.0
	var is_hoop_done := false

	func pace() -> float:
		return sqrt(GRAVITY / length)

	func pivot(time: float) -> Vector2:
		return Vector2(x + sin(time * 0.9 + number) * roll, PIVOT_Y)

	func bar(time: float) -> Vector2:
		return pivot(time) + Vector2(sin(angle), -cos(angle)) * length

	# where it will be if nobody touches it
	func idle_bar(time: float) -> Vector2:
		var there := wide * sin(phase + time * pace())
		return pivot(time) + Vector2(sin(there), -cos(there)) * length


var rigs: Array[Rig] = []
var mode := Mode.HANG
var at := Vector2.ZERO
var velocity := Vector2.ZERO
var on := 0
var lean := 0.0
var turns := 0
var turned := 0.0
var time := 0.0
var cheer := CHEER_START
var catches := 0
var streak := 0
var lives := MAX_LIVES
var max_lives := MAX_LIVES
var hang_left := HANG_TIME
var hang_limit := HANG_TIME
var out_of_lives := false
var is_over := false
# seconds the hands stay closed, and whether they are still down
var closing := 0.0
var is_held := true
var cheer_start := CHEER_START
var drain_base := DRAIN
var drain_more := DRAIN_MORE
var catch_cheer := CATCH_CHEER
var fall_cost := FALL_COST
var reach := REACH
var close_time := CLOSE
var sway_scale := 1.0

var _fall_left := 0.0
var _flown := 0.0
var _catching := false


func apply_difficulty(level: Difficulty.Level) -> void:
	cheer_start = float(Difficulty.pick(level, 0.9, CHEER_START, 0.7))
	drain_base = float(Difficulty.pick(level, 0.012, DRAIN, 0.026))
	drain_more = float(Difficulty.pick(level, 0.00018, DRAIN_MORE, 0.00048))
	catch_cheer = float(Difficulty.pick(level, 0.2, CATCH_CHEER, 0.12))
	fall_cost = float(Difficulty.pick(level, 0.18, FALL_COST, 0.32))
	reach = float(Difficulty.pick(level, 1.65, REACH, 1.1))
	close_time = float(Difficulty.pick(level, 1.15, CLOSE, 0.65))
	sway_scale = float(Difficulty.pick(level, 0.55, 1.0, 1.35))
	max_lives = int(Difficulty.pick(level, 4, MAX_LIVES, 2))
	hang_limit = float(Difficulty.pick(level, 7.5, HANG_TIME, 4.5))


func reset() -> void:
	rigs.clear()
	mode = Mode.HANG
	on = 0
	lean = 0.0
	time = 0.0
	cheer = cheer_start
	catches = 0
	streak = 0
	lives = max_lives
	hang_left = hang_limit_now()
	out_of_lives = false
	is_over = false
	is_held = false
	closing = 0.0
	_catching = false
	turned = 0.0
	turns = 0
	var first := Rig.new()
	first.angle = -0.55
	rigs.append(first)
	while rigs.size() < 5:
		_hang_next()
	at = first.bar(0.0)
	velocity = Vector2.ZERO


# one-button flow: tap to jump when hanging, tap or hold to catch while flying
func step(delta: float, holds: bool) -> void:
	time += delta
	var is_new := holds and not is_held
	is_held = holds
	for rig in rigs:
		if mode != Mode.HANG or rig != rigs[on]:
			rig.angle = rig.wide * sin(rig.phase + time * rig.pace())
			rig.speed = rig.wide * rig.pace() * cos(rig.phase + time * rig.pace())
	match mode:
		Mode.HANG:
			_swing(rigs[on], delta)
			if not is_over:
				if is_new:
					_let_go()
				else:
					hang_left = maxf(hang_left - delta, 0.0)
					if hang_left <= 0.0:
						_trigger_fall(true)
		Mode.FLY:
			if is_new:
				_catching = true
				closing = close_time
			elif _catching and holds:
				closing = maxf(closing, 0.15)
			else:
				closing = maxf(closing - delta, 0.0)
				if closing <= 0.0:
					_catching = false
			_fly(delta, is_new)
		Mode.FALL:
			_drop(delta)
	if not is_over:
		_quieten(delta)


func rig() -> Rig:
	return rigs[on]


func next_rig() -> Rig:
	return rigs[on + 1]


# where one would be some time after letting go right now
func path(after: float) -> Vector2:
	var from := at
	var way := velocity
	if mode == Mode.HANG:
		way = _launch()
	return from + way * after + Vector2(0, -0.5 * FLY_GRAVITY * after * after)


# seconds until the path meets the next bar and how far it misses it: Vector2(when, by)
func meeting() -> Vector2:
	var target := next_rig()
	var best := Vector2(0, INF)
	for i in range(4, 40):
		var after := i * 0.04
		var miss := path(after).distance_to(target.idle_bar(time + after))
		if miss < best.y:
			best = Vector2(after, miss)
	return best


func drain() -> float:
	return drain_base + catches * drain_more


func hang_limit_now() -> float:
	return maxf(hang_limit - catches * HANG_TIGHTEN, HANG_MIN)


func hang_ratio() -> float:
	return clampf(hang_left / maxf(hang_limit_now(), 0.1), 0.0, 1.0)


func times() -> int:
	return mini(1 + streak / 4, 5)


func _launch() -> Vector2:
	var one := rigs[on]
	return Vector2(cos(one.angle), sin(one.angle)) * one.speed * one.length * KICK


func _swing(one: Rig, delta: float) -> void:
	var energy := 0.5 * one.speed * one.speed + (GRAVITY / one.length) * (1.0 - cos(one.angle))
	var target := (GRAVITY / one.length) * (1.0 - cos(TARGET_SWING))
	var way := 1.0 if one.speed >= 0.0 else -1.0
	if absf(one.speed) < 0.05:
		way = -1.0 if one.angle > 0.0 else 1.0
	var wants_pump := energy < target
	lean = lerpf(lean, way if wants_pump else 0.0, 1.0 - exp(-delta * 10.0))
	var drive := AUTO_PUMP * way if wants_pump else 0.0
	one.speed += (-GRAVITY / one.length * sin(one.angle) + drive - DRAG * one.speed) * delta
	one.angle += one.speed * delta
	if absf(one.angle) > WIDEST:
		one.angle = clampf(one.angle, -WIDEST, WIDEST)
		one.speed = 0.0
	var before := at
	at = one.bar(time)
	velocity = (at - before) / delta


func _let_go() -> void:
	velocity = _launch()
	var hit := meeting()
	if hit.x > 0.15 and hit.y < reach * 0.85:
		var goal := next_rig().idle_bar(time + hit.x)
		var aimed := (goal - at - Vector2(0.0, -0.5 * FLY_GRAVITY * hit.x * hit.x)) / hit.x
		velocity = velocity.lerp(aimed, 0.45)
	mode = Mode.FLY
	turned = 0.0
	turns = 0
	_flown = 0.0
	closing = 0.0
	_catching = false
	let_go.emit()


func _fly(delta: float, is_new: bool) -> void:
	_flown += delta
	velocity.y -= FLY_GRAVITY * delta
	var before := at
	at += velocity * delta
	# rolls up at once and stretches out again near the bar
	turned += delta / TURN_TIME
	turns = floori(turned + 0.25)
	for i in range(on, rigs.size()):
		var one := rigs[i]
		if not is_nan(one.hoop) and not one.is_hoop_done and before.x < one.hoop_x and at.x >= one.hoop_x:
			one.is_hoop_done = true
			if absf(at.y - 0.6 - one.hoop) < 0.95:
				_please(HOOP_CHEER)
				hooped.emit()
	if closing > 0.0:
		for i in range(maxi(on - 1, 0), rigs.size()):
			if i == on and _flown < 0.4:
				continue
			var off := at.distance_to(rigs[i].bar(time))
			if off < reach:
				_catch(i, off < CLEAN)
				return
	if is_new:
		grasped.emit(true)
	if at.y < NET + 2.2 and velocity.y < 0.0:
		_trigger_fall(false)


func _trigger_fall(from_timeout: bool) -> void:
	mode = Mode.FALL
	_fall_left = CLIMB_TIME
	closing = 0.0
	_catching = false
	if from_timeout:
		velocity = Vector2(velocity.x * 0.25, -1.5)
	streak = 0
	lives = maxi(lives - 1, 0)
	_please(-fall_cost)
	if from_timeout:
		slipped.emit()
	fell.emit()
	if not is_over and (lives <= 0 or cheer <= 0.0):
		out_of_lives = lives <= 0
		cheer = maxf(cheer, 0.0)
		is_over = true
		silent.emit()


func _catch(i: int, is_clean: bool) -> void:
	var one := rigs[i]
	var along := Vector2(cos(one.angle), sin(one.angle))
	one.speed = clampf(velocity.dot(along) / one.length * CARRY, -2.4, 2.4)
	mode = Mode.HANG
	closing = 0.0
	_catching = false
	at = one.bar(time)
	if i > on:
		catches += 1
		streak += 1
		if streak % RECOVER_STREAK == 0 and lives < max_lives:
			lives += 1
		hang_left = hang_limit_now()
		var gain := catch_cheer + TURN_CHEER * turns + (CLEAN_CHEER if is_clean else 0.0)
		_please(gain)
		on = i
		while rigs.size() < on + 5:
			_hang_next()
		caught.emit(one, turns, is_clean)
	else:
		on = i
		# grabbing back onto the same bar never refills the full jump timer
		hang_left = minf(hang_left + 1.0, hang_limit_now())
		grasped.emit(false)


# into the net, up again, and back onto the last bar
func _drop(delta: float) -> void:
	_fall_left -= delta
	velocity.y -= FLY_GRAVITY * delta
	velocity.x *= exp(-delta * 1.5)
	at += velocity * delta
	if at.y < NET + 1.0:
		at.y = NET + 1.0
		if velocity.y < -4.0:
			landed.emit()
		velocity.y = absf(velocity.y) * 0.55 if velocity.y < -1.5 else 0.0
	if _fall_left <= 0.0 and not is_over:
		var one := rigs[on]
		one.angle = -0.6
		one.speed = 0.0
		mode = Mode.HANG
		hang_left = hang_limit_now()
		at = one.bar(time)
		closing = 0.0
		_catching = false
		back_up.emit()


func _please(by: float) -> void:
	cheer = clampf(cheer + by, 0.0, 1.0)


func _quieten(delta: float) -> void:
	cheer -= drain() * delta
	if cheer <= 0.0:
		cheer = 0.0
		is_over = true
		silent.emit()


func _hang_next() -> void:
	var last := rigs[-1]
	var one := Rig.new()
	one.number = last.number + 1
	var hard := 1.0 - exp(-one.number * 0.035)
	if one.number > 5:
		one.kind = [Kind.BAR, Kind.BAR, Kind.SHORT, Kind.TROLLEY, Kind.PARTNER].pick_random()
	elif one.number == 5:
		one.kind = Kind.PARTNER
	one.length = LENGTHS[one.kind]
	one.x = last.x + lerpf(GAP_FROM, GAP_TO, hard) * randf_range(0.95, 1.05)
	one.roll = 0.45 * sway_scale if one.kind == Kind.TROLLEY else 0.0
	one.wide = 0.0 if one.number < 2 else lerpf(0.08, 0.34, hard) * sway_scale * (1.35 if one.kind == Kind.PARTNER else 1.0)
	one.phase = randf() * TAU
	if one.number > 2 and randf() < 0.45:
		one.hoop = PIVOT_Y - randf_range(2.6, 3.6)
		one.hoop_x = lerpf(last.x, one.x, 0.52)
	rigs.append(one)
