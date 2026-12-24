extends Node3D

# toy shown with the cartridge on the shelf: the octopus in its tub, all plugs in the air


func _init() -> void:
	var toy := Node3D.new()
	toy.scale = Vector3.ONE * 0.63
	toy.position.y = -0.36
	add_child(toy)
	_put(toy, CentralFactory.octopus(), Vector3(0, Operator.TUB, 0), 0.0, 1.0)
	_put(toy, CentralFactory.tub(), Vector3.ZERO, 0.0, 1.0)
	for i in Exchange.CORDS:
		_put(toy, CentralFactory.arm(JackPad.COLORS[i], true), Vector3(0, Operator.TUB, 0) + Operator.SEATS[i], Operator.LEANS[i] * 0.45, 1.0 if i < 2 else -1.0)


func _put(on: Node3D, mesh: ArrayMesh, at: Vector3, turn: float, side: float) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = MaterialFactory.lit()
	node.position = at
	node.rotation.z = turn
	node.scale.x = side
	on.add_child(node)
