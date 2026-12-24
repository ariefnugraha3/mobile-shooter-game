class_name MarbleClock
extends RefCounted

# the time that is left. every gate gives as much as a certain pace would need for the next leg, and
# that pace rises without end

const START := 36.0
const MOST := 60.0
const PACE := 2.1
const FASTER := 0.16
const FALL_COST := 2.5
const EACH := 0.7

var left := START


func reset() -> void:
	left = START


static func pace(leg: int) -> float:
	return PACE + leg * FASTER


static func for_leg(length: float, leg: int) -> float:
	return length / pace(leg)


static func for_little(count: int, leg: int) -> float:
	return count * EACH / (1.0 + leg * 0.06)


func add(seconds: float) -> void:
	left = minf(left + seconds, MOST)


func step(delta: float) -> void:
	left = maxf(left - delta, 0.0)
