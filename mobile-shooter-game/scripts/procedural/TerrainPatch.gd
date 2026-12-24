class_name TerrainPatch
extends RefCounted

# one piece of faceted ground, built a row at a time so that a phone never has to
# do it all in one frame

var _st := SurfaceTool.new()
var _rng := RandomNumberGenerator.new()
var _width: int
var _length: int
var _height: Callable
var _paint: Callable
var _wobble: Callable
var _row := 0
var _behind: Array[Vector3] = []


# height(x, z) and paint(x, z) describe the ground, wobble(z) how ragged the grid is.
# alpha 0 in the paint marks water. x is centred, z runs from 0 to length
func _init(width: int, length: int, height: Callable, paint: Callable, wobble: Callable) -> void:
	_width = width
	_length = length
	_height = height
	_paint = paint
	_wobble = wobble
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_behind = _points(0)


# null until the last row is in
func build_row() -> ArrayMesh:
	var ahead := _points(_row + 1)
	for i in _width:
		var quad := [_behind[i], _behind[i + 1], ahead[i + 1], ahead[i]]
		var turn := _rng.randi() % 2
		_triangle(quad[turn], quad[turn + 1], quad[turn + 2])
		_triangle(quad[turn], quad[turn + 2], quad[(turn + 3) % 4])
	_behind = ahead
	_row += 1
	return _st.commit() if _row == _length else null


func build() -> ArrayMesh:
	var mesh: ArrayMesh = null
	while mesh == null:
		mesh = build_row()
	return mesh


# the outer rows stay straight so any two patches line up
func _points(row: int) -> Array[Vector3]:
	var points: Array[Vector3] = []
	var is_seam := row == 0 or row == _length
	var ragged: float = 0.0 if is_seam else _wobble.call(float(row))
	for i in _width + 1:
		var x := i - _width * 0.5 + _rng.randf_range(-ragged, ragged)
		var z := row + _rng.randf_range(-ragged, ragged)
		points.append(Vector3(x, _height.call(x, z), z))
	return points


func _triangle(a: Vector3, b: Vector3, c: Vector3) -> void:
	var mid := (a + b + c) / 3.0
	MeshFactory.tri(_st, a, b, c, _paint.call(mid.x, mid.z), mid + Vector3.DOWN)
