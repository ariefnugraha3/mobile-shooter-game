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
		var p0 := _behind[i]
		var p1 := _behind[i + 1]
		var p2 := ahead[i + 1]
		var p3 := ahead[i]
		if (_rng.randi() & 1) == 0:
			_triangle(p0, p1, p2)
			_triangle(p0, p2, p3)
		else:
			_triangle(p1, p2, p3)
			_triangle(p1, p3, p0)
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
	var count := _width + 1
	var points: Array[Vector3] = []
	points.resize(count)
	var is_seam := row == 0 or row == _length
	var ragged: float = 0.0 if is_seam else _wobble.call(float(row))
	var half := _width * 0.5
	var frow := float(row)
	if ragged == 0.0:
		for i in count:
			var x := float(i) - half
			points[i] = Vector3(x, _height.call(x, frow), frow)
	else:
		for i in count:
			var x := float(i) - half + _rng.randf_range(-ragged, ragged)
			var z := frow + _rng.randf_range(-ragged, ragged)
			points[i] = Vector3(x, _height.call(x, z), z)
	return points


func _triangle(a: Vector3, b: Vector3, c: Vector3) -> void:
	var mid := (a + b + c) / 3.0
	MeshFactory.tri(_st, a, b, c, _paint.call(mid.x, mid.z), mid + Vector3.DOWN)
