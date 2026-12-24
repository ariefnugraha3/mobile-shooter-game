class_name SafeLock
extends RefCounted

# the lock of one safe, without nodes. its numbers lie to the right and to the left in turn, the
# needle rises near one, and staying on it for a moment sets a tumbler

# around the dial
const MARKS := 24
const HOLD_TIME := 0.42
# turned faster than this, in marks a second, nothing sets
const STILL := 5.0
const NEAREST := 5.0
const FARTHEST := 19.0
# how far the needle rises beside a number and at a worn spot, on the number it is 1
const RISE := 0.8
const WORN_RISE := 0.45

# how many there are, how far off a number still counts, and how far off the needle notices it
const MOST := 6
const GAP := Vector2(1.1, 0.6)
const REACH := Vector2(7.5, 4.5)
const EASE_SAFES := 9.0
const WORN_FROM := 6

# all in marks turned since the safe was new, to the right is positive
var numbers: Array[float] = []
var worn: Array[float] = []
var at := 0.0
var done := 0
var gap := 1.0
var reach := 7.0
# 0 to 1
var held := 0.0

var _speed := 0.0


# after this many safes
func setup(after: int) -> void:
	var ease := exp(-after / EASE_SAFES)
	gap = lerpf(GAP.y, GAP.x, ease)
	reach = lerpf(REACH.y, REACH.x, ease)
	numbers.clear()
	worn.clear()
	at = 0.0
	done = 0
	held = 0.0
	var way := 1.0 if randi() % 2 else -1.0
	var here := 0.0
	for i in count_for(after):
		var far := randf_range(NEAREST, FARTHEST)
		if after >= WORN_FROM and far > 11.0 and randf() < 0.5:
			worn.append(here + way * far * 0.45)
		here += way * far
		numbers.append(here)
		way = -way


static func count_for(after: int) -> int:
	return mini(2 + (after + 1) / 3, MOST)


func turn(marks: float) -> void:
	at += marks


# true when a tumbler has just been set. nothing is felt with the hands off it
func step(delta: float, turned: float, is_felt := true) -> bool:
	_speed = lerpf(_speed, absf(turned) / maxf(delta, 0.001), 1.0 - exp(-delta * 25.0))
	if not is_felt:
		held = 0.0
		return false
	if is_open():
		return false
	if is_on() and _speed < STILL:
		held += delta / HOLD_TIME
		if held >= 1.0:
			held = 0.0
			done += 1
			return true
	else:
		held = maxf(held - delta / HOLD_TIME * 2.0, 0.0)
	return false


func is_open() -> bool:
	return done >= numbers.size()


func is_on() -> bool:
	return not is_open() and absf(at - numbers[done]) <= gap


# which way the next number lies from the last one
func way() -> float:
	if is_open():
		return 0.0
	return signf(numbers[done] - (numbers[done - 1] if done > 0 else 0.0))


# what the needle shows
func level() -> float:
	if is_open():
		return 0.0
	if is_on():
		return 1.0
	var best := _rise(absf(at - numbers[done]) - gap) * RISE
	for spot in worn:
		best = maxf(best, _rise(absf(at - spot)) * WORN_RISE)
	return best


# what stands under the mark on the door, 0 to 23
func shown() -> float:
	return fposmod(at, MARKS)


# the last tumbler falls back
func slip() -> void:
	held = 0.0
	done = maxi(done - 1, 0)


func _rise(off: float) -> float:
	return pow(clampf(1.0 - off / reach, 0.0, 1.0), 1.3)
