class_name Cockpit
extends RefCounted

# five gauges that will not stay where they should, each with a control of its own. without
# anything drawn. a gauge runs from 0 to 1 and wants to be in the middle

signal woke(system: System)
signal reddened(system: System)
signal knocked(system: System)
signal vented(was_worth_it: bool)
signal streaked(times: int)
signal broken

enum System { THRUST, HEAT, TILT, AIR, STEAM }

const COUNT := 5
# green and red, measured from the middle
const GREEN := 0.2
const RED := 0.38
# when each of them wakes up, in the order they do
const WAKES := {System.THRUST: 0.0, System.AIR: 8.0, System.TILT: 22.0, System.STEAM: 42.0, System.HEAT: 66.0}

const FASTER := 0.0076
const THRUST_GAIN := 0.21
const HEAT_DRIFT := 0.05
const HEAT_TURN := 1.15
const TILT_PACE := 0.066
const AIR_LEAK := 0.053
const AIR_PUMP := 0.46
const STEAM_RISE := 0.042
const STEAM_VENT := 0.46
const VENT_TIME := 0.22

const WEAR := 0.062
const REPAIR := 0.008
const KNOCKS_FROM := 55.0
const KNOCK_WARN := 1.2
const KNOCK := 0.36
const STREAK_TIME := 6.0
const MOST_TIMES := 5
const POINTS := 6.0


class Gauge:
	var value := 0.5
	var is_awake := false
	var was_red := false
	# seconds until something hits it, below 0 is never
	var knock := -1.0


var gauges: Array[Gauge] = []
var hull := 1.0
var time := 0.0
var points := 0.0
# how fast it climbs, 1 is with everything in the green
var speed := 0.0
var calm_time := 0.0
var is_over := false

# where the controls stand
var lever := 0.0
var side := 0
var is_pumping := false
var base_pace := 1.0
var faster := FASTER
var wake_scale := 1.0
var wear := WEAR
var repair := REPAIR
var knocks_from := KNOCKS_FROM
var knock_warn := KNOCK_WARN
var knock_hit := KNOCK
var knock_span := Vector2(13.0, 20.0)

var _need := 0.5
var _need_goal := 0.5
var _need_left := 0.0
var _drift := 1.0
var _drift_left := 0.0
var _vent_left := 0.0
var _knock_in := 0.0


func apply_difficulty(level: Difficulty.Level) -> void:
	base_pace = float(Difficulty.pick(level, 0.78, 1.05, 1.35))
	faster = float(Difficulty.pick(level, 0.006, FASTER, 0.012))
	wake_scale = float(Difficulty.pick(level, 1.35, 1.0, 0.65))
	wear = float(Difficulty.pick(level, 0.04, WEAR, 0.088))
	repair = float(Difficulty.pick(level, 0.012, REPAIR, 0.004))
	knocks_from = float(Difficulty.pick(level, 95.0, KNOCKS_FROM, 35.0))
	knock_warn = float(Difficulty.pick(level, 1.6, KNOCK_WARN, 0.85))
	knock_hit = float(Difficulty.pick(level, 0.28, KNOCK, 0.44))
	knock_span = Difficulty.pick(level, Vector2(16.0, 24.0), Vector2(13.0, 20.0), Vector2(9.0, 15.0))


func reset() -> void:
	gauges.clear()
	for i in COUNT:
		gauges.append(Gauge.new())
	hull = 1.0
	time = 0.0
	points = 0.0
	speed = 0.0
	calm_time = 0.0
	is_over = false
	is_pumping = false
	_need = 0.4
	_need_goal = 0.4
	_need_left = 6.0
	_drift_left = 0.0
	_vent_left = 0.0
	_knock_in = 6.0
	gauges[System.THRUST].is_awake = true
	gauges[System.THRUST].value = 0.3


func step(delta: float) -> void:
	if is_over:
		return
	time += delta
	for system: System in WAKES:
		if not gauges[system].is_awake and time >= WAKES[system] * wake_scale:
			gauges[system].is_awake = true
			gauges[system].value = 0.5
			woke.emit(system)
	_run_gauges(delta * pace())
	_knock(delta)
	if _vent_left > 0.0:
		var part := minf(delta, _vent_left)
		_vent_left -= part
		gauges[System.STEAM].value -= STEAM_VENT * part / VENT_TIME
	var awake := 0
	var green := 0
	var red := 0
	for i in COUNT:
		var one := gauges[i]
		if not one.is_awake:
			continue
		one.value = clampf(one.value, 0.0, 1.0)
		awake += 1
		green += int(is_green(i))
		var is_red_now := is_red(i)
		red += int(is_red_now)
		if is_red_now and not one.was_red:
			reddened.emit(i)
		one.was_red = is_red_now
	speed = move_toward(speed, 0.35 + 0.65 * green / awake - 0.2 * mini(red, 1), delta * 0.8)
	var before := times()
	calm_time = 0.0 if red > 0 else calm_time + delta * float(green) / awake
	if times() > before:
		streaked.emit(times())
	points += POINTS * green * times() * delta
	hull = clampf(hull + (repair if red == 0 else -wear * red) * delta, 0.0, 1.0)
	if hull <= 0.0:
		is_over = true
		broken.emit()


func pace() -> float:
	return base_pace + time * faster


func times() -> int:
	return mini(1 + int(calm_time / STREAK_TIME), MOST_TIMES)


func is_green(system: System) -> bool:
	return absf(gauges[system].value - 0.5) <= GREEN


func is_red(system: System) -> bool:
	return absf(gauges[system].value - 0.5) >= RED


# turns of the dial, clockwise cools down
func turn(turns: float) -> void:
	if gauges[System.HEAT].is_awake:
		gauges[System.HEAT].value = clampf(gauges[System.HEAT].value - turns * HEAT_TURN, 0.0, 1.0)


# one pull at the cord lets steam off, however little there is
func vent() -> void:
	if not gauges[System.STEAM].is_awake or _vent_left > 0.0:
		return
	_vent_left = VENT_TIME
	vented.emit(gauges[System.STEAM].value > 0.55)


func _run_gauges(delta: float) -> void:
	_need_left -= delta
	if _need_left <= 0.0:
		_need_left = randf_range(5.0, 9.0)
		_need_goal = clampf(_need_goal + randf_range(0.25, 0.5) * (-1.0 if _need_goal > randf_range(0.3, 0.7) else 1.0), 0.15, 0.85)
	_need = move_toward(_need, _need_goal, delta * 0.14)
	_drift_left -= delta
	if _drift_left <= 0.0:
		_drift_left = randf_range(3.5, 7.0)
		_drift = randf_range(0.7, 1.2) * (-1.0 if randf() < 0.35 else 1.0)
	for i in COUNT:
		if not gauges[i].is_awake:
			continue
		match i:
			System.THRUST:
				gauges[i].value += (lever - _need) * THRUST_GAIN * delta
			System.HEAT:
				gauges[i].value += _drift * HEAT_DRIFT * delta
			System.TILT:
				gauges[i].value += (1.0 if side == 1 else -1.0) * TILT_PACE * delta
			System.AIR:
				gauges[i].value += -AIR_LEAK * delta + (AIR_PUMP * delta / pace() if is_pumping else 0.0)
			System.STEAM:
				gauges[i].value += STEAM_RISE * delta


# stones hit one of the gauges, which blinks for a moment before
func _knock(delta: float) -> void:
	for i in COUNT:
		var one := gauges[i]
		if one.knock >= 0.0:
			one.knock -= delta
			if one.knock < 0.0:
				one.value += knock_hit * (1.0 if one.value > 0.5 else -1.0)
				knocked.emit(i)
	if time < knocks_from:
		return
	_knock_in -= delta * pace()
	if _knock_in <= 0.0:
		_knock_in = randf_range(knock_span.x, knock_span.y)
		gauges[randi() % COUNT].knock = knock_warn
