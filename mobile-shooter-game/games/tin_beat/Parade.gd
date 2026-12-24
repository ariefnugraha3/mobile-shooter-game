class_name Parade
extends Node3D

# tin musicians in two rows, walking to the right on the beat. who loses heart stays behind, who
# takes heart again comes running from the left

const ROWS := 2
const GAP := 1.3
const FIRST := 3.35
const NEAR := -4.7
const FAR := -6.0
const GONE := -9.0
const FACING := 0.95
const SIZE := 1.12
const RUN := 6.0

var _all: Array[Musician] = []


class Musician extends Node3D:
	var legs: Array[MeshInstance3D] = []
	var is_with := false
	# x while it walks beside or behind its place
	var x := 0.0


func build() -> void:
	for i in Drumline.MOST:
		var one := Musician.new()
		one.scale = Vector3.ONE * SIZE
		one.rotation.y = FACING
		one.add_child(_make(BeatFactory.musician([2, 0, 1, 3, 0, 1, 3, 2, 1, 0, 0, 3][i])))
		for side: float in [-1.0, 1.0]:
			var leg := _make(BeatFactory.leg())
			leg.position = Vector3(side * 0.13, 0.45, 0)
			one.add_child(leg)
			one.legs.append(leg)
		one.x = GONE
		one.position = Vector3(GONE, 0, _place(i).z)
		one.visible = false
		add_child(one)
		_all.append(one)


func reset(count: int) -> void:
	for i in _all.size():
		_all[i].is_with = i < count
		_all[i].x = _place(i).x if i < count else GONE


func show_parade(count: int, beat: float, speed: float, delta: float) -> void:
	for i in _all.size():
		var one := _all[i]
		var home := _place(i)
		one.is_with = i < count
		if one.is_with:
			one.x = move_toward(one.x, home.x, delta * RUN)
		else:
			# left standing while the street moves on
			one.x = maxf(one.x - delta * maxf(speed, 1.5), GONE)
		one.visible = one.x > GONE
		var is_home := is_equal_approx(one.x, home.x)
		var step := beat * PI if one.is_with else 0.0
		var pace := 1.0 if is_home else 2.0
		var swing := sin(step * pace) * 0.6 if one.is_with else 0.0
		one.legs[0].rotation.x = swing
		one.legs[1].rotation.x = -swing
		var hop := absf(cos(step * pace)) * 0.1 if one.is_with else -0.06
		one.position = Vector3(one.x, hop, home.z)
		one.rotation = Vector3(0.0 if one.is_with else 0.24, FACING if one.is_with else -0.5, sin(step) * 0.05 if one.is_with else 0.0)


# from the front of the parade to its end
func _place(i: int) -> Vector3:
	return Vector3(FIRST - (i / ROWS) * GAP - (i % ROWS) * 0.55, 0, NEAR if i % ROWS == 0 else FAR)


func _make(mesh: ArrayMesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = MaterialFactory.lit()
	return node
