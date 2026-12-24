class_name Clockwork
extends RefCounted

# the clockwork of the mouse, in seconds it still runs. a safe winds it up, being seen costs a lot

const MOST := 55.0
const START := 50.0
const SEEN_COST := 9.0
# for each number of a safe, at first and what it tends to
const GAIN := Vector2(10.0, 5.8)
const EASE_SAFES := 11.0
# and this much is lost with every safe, without end
const TIGHTEN := 0.022

var left := START


func reset() -> void:
	left = START


static func gain(numbers: int, after: int) -> float:
	return numbers * lerpf(GAIN.y, GAIN.x, exp(-after / EASE_SAFES)) / (1.0 + after * TIGHTEN)


func wind(seconds: float) -> void:
	left = minf(left + seconds, MOST)


# true when it has just run down
func step(delta: float) -> bool:
	var was_running := left > 0.0
	left = maxf(left - delta, 0.0)
	return was_running and left == 0.0


func ratio() -> float:
	return left / MOST
