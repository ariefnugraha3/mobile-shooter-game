class_name MarbleClock
extends RefCounted

# the time that is left. every gate gives as much as a certain pace would need for the next leg, and
# that pace rises without end

const START := 22.0
const MOST := 38.0
const PACE := 2.4
const FASTER := 0.2
const FALL_COST := 6.5
const EACH := 0.45

var left := START
var start_time := START
var fall_cost := FALL_COST
var pace_scale := 1.0
var each_scale := 1.0


func apply_difficulty(level: Difficulty.Level) -> void:
	start_time = float(Difficulty.pick(level, 28.0, START, 17.0))
	fall_cost = float(Difficulty.pick(level, 4.5, FALL_COST, 8.5))
	pace_scale = float(Difficulty.pick(level, 0.88, 1.0, 1.2))
	each_scale = float(Difficulty.pick(level, 1.2, 1.0, 0.75))


func reset() -> void:
	left = start_time


static func pace(leg: int) -> float:
	return PACE + leg * FASTER


static func for_leg(length: float, leg: int) -> float:
	return length / pace(leg)


static func for_little(count: int, leg: int) -> float:
	return count * EACH / (1.0 + leg * 0.06)


func leg_gain(length: float, leg: int) -> float:
	return for_leg(length, leg) / pace_scale


func little_gain(count: int, leg: int) -> float:
	return for_little(count, leg) * each_scale


func add(seconds: float) -> void:
	left = minf(left + seconds, MOST)


func step(delta: float) -> void:
	left = maxf(left - delta, 0.0)
