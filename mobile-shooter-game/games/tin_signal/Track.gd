class_name Track
extends RefCounted

# one piece of line. it only ever runs downhill, so x depends on z alone

const STEP := 0.2

var from := 0.0
var to := 0.0
var length := 0.0

var _xs: PackedFloat32Array = []
# distance travelled at each sample
var _runs: PackedFloat32Array = []


# starts at (x0, z0), has moved over to x1 after `bend`, and goes straight on
func _init(x0: float, z0: float, x1: float, z1: float, bend: float) -> void:
	from = z0
	to = z1
	var count := ceili((z1 - z0) / STEP) + 1
	for i in count:
		_xs.append(lerpf(x0, x1, smoothstep(0.0, bend, i * STEP)))
		_runs.append(0.0 if i == 0 else _runs[i - 1] + Vector2(_xs[i] - _xs[i - 1], STEP).length())
	length = run_at(to)


func x_at(z: float) -> float:
	return _sample(_xs, z)


func run_at(z: float) -> float:
	return _sample(_runs, z)


# before the start and past the end it goes on straight
func z_at(run: float) -> float:
	if run <= 0.0:
		return from + run
	if run >= length:
		return to + run - length
	var i := clampi(_runs.bsearch(run) - 1, 0, _runs.size() - 2)
	return from + (i + (run - _runs[i]) / (_runs[i + 1] - _runs[i])) * STEP


# from straight down, positive turns to the right
func heading(z: float) -> float:
	return atan2(x_at(z + 0.15) - x_at(z - 0.15), 0.3)


func _sample(list: PackedFloat32Array, z: float) -> float:
	var at := clampf((z - from) / STEP, 0.0, list.size() - 1.001)
	return lerpf(list[int(at)], list[int(at) + 1], at - int(at))
