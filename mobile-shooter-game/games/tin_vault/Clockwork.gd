class_name Clockwork
extends RefCounted

# the clockwork of the mouse, in seconds it still runs. a safe winds it up, being seen costs a lot

const MOST := 42.0
const START := 32.0
const SEEN_COST := 12.0
# for each number of a safe, at first and what it tends to
const GAIN := Vector2(7.5, 4.2)
const EASE_SAFES := 10.0
# and this much is lost with every safe, without end
const TIGHTEN := 0.03

var left := START
var drain_scale := 1.0
var gain_scale := 1.0
var seen_cost := SEEN_COST


func apply_difficulty(level: Difficulty.Level) -> void:
	drain_scale = float(Difficulty.pick(level, 0.85, 1.05, 1.28))
	gain_scale = float(Difficulty.pick(level, 1.2, 0.95, 0.78))
	seen_cost = float(Difficulty.pick(level, 8.5, SEEN_COST, 16.0))


func reset() -> void:
	left = START


static func gain(numbers: int, after: int) -> float:
	return numbers * lerpf(GAIN.y, GAIN.x, exp(-after / EASE_SAFES)) / (1.0 + after * TIGHTEN)


func wind(seconds: float) -> void:
	left = minf(left + seconds, MOST)


# true when it has just run down
func step(delta: float) -> bool:
	var was_running := left > 0.0
	left = maxf(left - delta * drain_scale, 0.0)
	return was_running and left == 0.0


func ratio() -> float:
	return left / MOST
