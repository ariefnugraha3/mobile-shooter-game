extends Node3D

# toy shown with the cartridge on the shelf: the kettle with its gloves up


func _init() -> void:
	var toy := Node3D.new()
	toy.scale = Vector3.ONE * 0.58
	add_child(toy)
	_put(toy, BoxerFactory.legs(Foes.Look.KETTLE), Vector3.ZERO, Vector3.ONE)
	_put(toy, BoxerFactory.body(Foes.Look.KETTLE), Vector3(0, 0.92, 0), Vector3.ONE)
	var eyes := _put(toy, BoxerFactory.eyes(), Vector3(0, 0.92, 0) + BoxerFactory.EYES[Foes.Look.KETTLE], Vector3.ONE)
	eyes.material_override = MaterialFactory.unshaded(Challenger.CALM)
	for side: float in [-1.0, 1.0]:
		var from := Vector3(side * 1.05, 1.7, 0.1)
		var to := Vector3(side * 0.9, 1.6, 1.3)
		var arm := _put(toy, BoxerFactory.shears(), from, Vector3.ONE)
		arm.transform = Transform3D(Basis.looking_at(from - to, Vector3.UP) * Basis.from_scale(Vector3(0.42, 0.7, from.distance_to(to))), from)
		_put(toy, BoxerFactory.glove(true), to, Vector3(-side, 1, 1) * 1.15)


func _put(on: Node3D, mesh: ArrayMesh, at: Vector3, big: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = MaterialFactory.lit()
	node.position = at
	node.scale = big
	on.add_child(node)
	return node
