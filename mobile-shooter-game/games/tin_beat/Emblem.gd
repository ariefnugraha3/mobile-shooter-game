extends Node3D

# toy shown with the cartridge on the shelf: a small barrel with a few pins, and the flag bearer
# in front of it


func _init() -> void:
	var toy := Node3D.new()
	toy.rotation.y = 0.35
	toy.scale = Vector3.ONE * 0.73
	add_child(toy)
	var box := Node3D.new()
	box.scale = Vector3.ONE * 0.3
	box.position = Vector3(0, 0.95, -0.3)
	box.rotation.x = 0.12
	toy.add_child(box)
	_put(box, BeatFactory.barrel(), Vector3.ZERO, 0.0)
	for i in 7:
		var angle := 0.1 + i * 0.36
		var column := [0, 2, 1, 3, 0, 1, 2][i] as int
		var node := _put(box, BeatFactory.pin(column), Vector3(BarrelView.column_x(column), sin(angle) * BeatFactory.RADIUS, cos(angle) * BeatFactory.RADIUS), 0.0)
		node.rotation.x = PI * 0.5 - angle
		node.scale = Vector3.ONE * 1.35
	for side: float in [-1.0, 1.0]:
		var one := _put(toy, BeatFactory.musician(BeatFactory.Player.FLAG if side < 0.0 else BeatFactory.Player.TRUMPET), Vector3(side * 0.6, 0.02, 0.8), side * 0.3)
		one.scale = Vector3.ONE * 0.62
		for foot: float in [-1.0, 1.0]:
			_put(one, BeatFactory.leg(), Vector3(foot * 0.13, 0.45, 0), 0.0)


func _put(on: Node3D, mesh: ArrayMesh, at: Vector3, turn: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = MaterialFactory.lit()
	node.position = at
	node.rotation.y = turn
	on.add_child(node)
	return node
