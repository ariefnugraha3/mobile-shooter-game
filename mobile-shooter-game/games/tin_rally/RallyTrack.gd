class_name RallyTrack
extends RefCounted

# an endless road made up as it goes, sampled every STEP units.
# places on it are given as s, distance along the middle, and x, to the right of it

const STEP := 4.0
const HALF_WIDTH := 6.0
# tighter would fold the ground on the inside of a bend
const TIGHTEST := 1.0 / 72.0
const MAX_HEADING := 1.0

var _points: PackedVector3Array = [Vector3.ZERO]
var _headings: PackedFloat32Array = [0.0]
var _curves: PackedFloat32Array = [0.0]
var _first := 0
var _rng := RandomNumberGenerator.new()
var _bend := 0.0
var _bend_left := 160.0


func _init(track_seed: int) -> void:
	_rng.seed = track_seed


# hardness runs from 0, sweeping bends, to 1, hairpins
func extend_to(s: float, hardness: float) -> void:
	while (_first + _points.size() - 1) * STEP < s + STEP:
		_bend_left -= STEP
		if _bend_left <= 0.0:
			_next_bend(hardness)
		var curve := move_toward(_curves[-1], _bend, 0.00032 * STEP)
		var heading := _headings[-1] + curve * STEP
		var at := _points[-1] + Vector3(sin(heading), 0, -cos(heading)) * STEP
		at.y = _hill((_first + _points.size()) * STEP)
		_points.append(at)
		_headings.append(heading)
		_curves.append(curve)


func forget_before(s: float) -> void:
	var drop := clampi(floori(s / STEP) - _first, 0, _points.size() - 2)
	# in batches, slicing copies the arrays
	if drop < 32:
		return
	_points = _points.slice(drop)
	_headings = _headings.slice(drop)
	_curves = _curves.slice(drop)
	_first += drop


# keeps coordinates small on long drives
func shift(by: Vector3) -> void:
	for i in _points.size():
		_points[i] += by


func at(s: float, x := 0.0, lift := 0.0) -> Vector3:
	var i := _index(s)
	var weight := s / STEP - _first - i
	var heading := lerpf(_headings[i], _headings[i + 1], weight)
	return _points[i].lerp(_points[i + 1], weight) + Vector3(cos(heading) * x, lift, sin(heading) * x)


func heading(s: float) -> float:
	var i := _index(s)
	return lerpf(_headings[i], _headings[i + 1], s / STEP - _first - i)


# positive bends to the right
func curve(s: float) -> float:
	var i := _index(s)
	return lerpf(_curves[i], _curves[i + 1], s / STEP - _first - i)


func basis(s: float, yaw := 0.0) -> Basis:
	var i := _index(s)
	var pitch := atan2(_points[i + 1].y - _points[i].y, STEP)
	return Basis(Vector3.UP, -heading(s) - yaw) * Basis(Vector3.RIGHT, pitch)


func _index(s: float) -> int:
	return clampi(floori(s / STEP) - _first, 0, _points.size() - 2)


# straights and bends take turns. a bend that would lead too far off course goes the other way
func _next_bend(hardness: float) -> void:
	if _bend != 0.0 and _rng.randf() < 0.65:
		_bend = 0.0
		_bend_left = _rng.randf_range(50.0, 150.0) * lerpf(1.2, 0.5, hardness)
		return
	_bend_left = _rng.randf_range(70.0, 150.0)
	var tightness := _rng.randf_range(0.25, 0.6) + hardness * 0.4
	_bend = TIGHTEST * tightness * (1.0 if _rng.randf() < 0.5 else -1.0)
	if absf(_headings[-1] + _bend * _bend_left) > MAX_HEADING:
		_bend = -_bend
	_bend_left = minf(_bend_left, (MAX_HEADING + absf(_headings[-1])) / absf(_bend))


func _hill(s: float) -> float:
	return 3.2 * (sin(s * 0.011) + 0.5 * sin(s * 0.029 + 1.0))
