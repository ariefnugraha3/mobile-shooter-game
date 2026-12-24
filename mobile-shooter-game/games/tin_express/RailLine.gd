class_name RailLine
extends RefCounted

# an endless railway made up one leg at a time, sampled every STEP units. places on it are given
# as s, distance along the rails, and x, to the right of them. stations lie straight and level

const STEP := 2.0
# tighter would fold the ground on the inside of a bend
const TIGHTEST := 1.0 / 55.0
const WIDEST := 1.0 / 130.0
const MAX_HEADING := 1.0
# how quickly a bend and a slope begin, per unit
const BEND_IN := 0.001
const SLOPE_IN := 0.004
const STEEPEST := 0.085
# straight and level behind and ahead of a stop
const YARD := 40.0
const YARD_OUT := 16.0

var _points: PackedVector3Array = [Vector3.ZERO]
var _headings: PackedFloat32Array = [0.0]
var _curves: PackedFloat32Array = [0.0]
var _grades: PackedFloat32Array = [0.0]
var _first := 0
var _rng := RandomNumberGenerator.new()
# what comes next: until where, how much it bends and climbs
var _bends: Array[Vector2] = []
var _slopes: Array[Vector2] = []
var _heading_ahead := 0.0


func _init(line_seed: int) -> void:
	_rng.seed = line_seed


# rails from one stop to the next. hardness and hills run from 0 to 1
func plan(from: float, to: float, hardness: float, hills: float) -> void:
	var at := from + YARD_OUT
	_bends.append(Vector2(at, 0.0))
	while true:
		var straight := _rng.randf_range(14.0, 46.0) * lerpf(1.2, 0.6, hardness)
		var bend := _rng.randf_range(34.0, 70.0)
		if at + straight + bend > to - YARD:
			break
		var curve := lerpf(WIDEST, TIGHTEST, clampf(_rng.randf_range(-0.1, 0.55) + hardness * 0.5, 0.0, 1.0))
		if _rng.randf() < 0.5:
			curve = -curve
		if absf(_heading_ahead + curve * bend) > MAX_HEADING:
			curve = -curve
		_heading_ahead += curve * bend
		_bends.append(Vector2(at + straight, 0.0))
		at += straight + bend
		_bends.append(Vector2(at, curve))
	_bends.append(Vector2(to + YARD_OUT, 0.0))

	at = from + YARD_OUT
	_slopes.append(Vector2(at, 0.0))
	while at < to - YARD - 40.0:
		var long := _rng.randf_range(36.0, 80.0)
		at = minf(at + long, to - YARD)
		_slopes.append(Vector2(at, STEEPEST * _rng.randf_range(-1.0, 1.0) * lerpf(0.2, 1.0, hills) * lerpf(0.6, 1.0, hardness)))
	_slopes.append(Vector2(to + YARD_OUT, 0.0))
	extend_to(to + YARD_OUT)


func extend_to(s: float) -> void:
	while end() < s:
		var at := end()
		while _bends.size() > 1 and at >= _bends[0].x:
			_bends.pop_front()
		while _slopes.size() > 1 and at >= _slopes[0].x:
			_slopes.pop_front()
		var curve := move_toward(_curves[-1], _bends[0].y if _bends else 0.0, BEND_IN * STEP)
		var grade := move_toward(_grades[-1], _slopes[0].y if _slopes else 0.0, SLOPE_IN * STEP)
		var heading := _headings[-1] + curve * STEP
		_points.append(_points[-1] + Vector3(sin(heading), grade, -cos(heading)) * STEP)
		_headings.append(heading)
		_curves.append(curve)
		_grades.append(grade)


func end() -> float:
	return (_first + _points.size() - 1) * STEP


func forget_before(s: float) -> void:
	var drop := clampi(floori(s / STEP) - _first, 0, _points.size() - 2)
	# in batches, slicing copies the arrays
	if drop < 64:
		return
	_points = _points.slice(drop)
	_headings = _headings.slice(drop)
	_curves = _curves.slice(drop)
	_grades = _grades.slice(drop)
	_first += drop


func at(s: float, x := 0.0, lift := 0.0) -> Vector3:
	var i := _index(s)
	var weight := s / STEP - _first - i
	var heading := lerpf(_headings[i], _headings[i + 1], weight)
	return _points[i].lerp(_points[i + 1], weight) + Vector3(cos(heading) * x, lift, sin(heading) * x)


func heading(s: float) -> float:
	return _sample(_headings, s)


# positive bends to the right
func curve(s: float) -> float:
	return _sample(_curves, s)


# positive climbs
func grade(s: float) -> float:
	return _sample(_grades, s)


func basis(s: float) -> Basis:
	return Basis(Vector3.UP, -heading(s)) * Basis(Vector3.RIGHT, atan(grade(s)))


func _sample(values: PackedFloat32Array, s: float) -> float:
	var i := _index(s)
	return lerpf(values[i], values[i + 1], clampf(s / STEP - _first - i, 0.0, 1.0))


func _index(s: float) -> int:
	return clampi(floori(s / STEP) - _first, 0, _points.size() - 2)
