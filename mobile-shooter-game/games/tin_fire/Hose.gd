class_name Hose
extends RefCounted

# the pump and the jet, without nodes. one stroke lifts the water by one floor. it stays up there
# while a pedal is held down and sinks once both are let go

signal stroked(side: int, is_good: bool)

const LOWEST := -0.75
# the same pedal twice in a row does little
const DRY := 0.3
const RISE := 9.0
const SINK := 2.6
# floors a second it loses with a pedal held
const LEAK := 0.1
# columns the jet is blown aside at the top of the largest house
const BLOWN := 1.4
const SWING := 7.0

# floors, where the water would land once it has caught up
var pressure := LOWEST
var height := LOWEST
# where the nozzle points, in columns
var aim := 0.0
var hit := Vector2.ZERO
var wind := 0.0

var _last := 0
var _top := 3.0


func setup(size: Vector2i, blows: float) -> void:
	_top = size.y - 0.6
	wind = blows
	pressure = LOWEST
	height = LOWEST
	aim = (size.x - 1) * 0.5
	_last = 0
	hit = Vector2(aim, height)


# left or right pedal goes down
func stroke(side: int) -> void:
	var is_good := side != _last
	_last = side
	pressure = minf(pressure + (1.0 if is_good else DRY), _top)
	stroked.emit(side, is_good)


# share: the lever, -1 to 1 across the whole house
func step(delta: float, share: float, columns: int, is_held: bool) -> void:
	pressure = maxf(pressure - delta * (LEAK if is_held else SINK), LOWEST)
	height = move_toward(height, pressure, delta * RISE)
	var goal := (share * 0.5 + 0.5) * (columns - 1 + margin() * 2.0) - margin()
	aim = lerpf(aim, goal, 1.0 - exp(-delta * SWING * 2.0))
	hit = Vector2(aim + drift(), height)


# the nozzle turns past the edge of the house as far as the wind can blow the water back
func margin() -> float:
	return absf(wind) * BLOWN


# where the lever has to be for this column, as high as the water is now
func lever_for(column: float, columns: int) -> float:
	return clampf((column - drift() + margin()) / (columns - 1 + margin() * 2.0) * 2.0 - 1.0, -1.0, 1.0)


func drift() -> float:
	return wind * BLOWN * clampf((height + 1.0) / Blaze.LARGEST.y, 0.0, 1.0)


# below that it only dribbles onto the street
func is_flowing() -> bool:
	return height > LOWEST + 0.3
