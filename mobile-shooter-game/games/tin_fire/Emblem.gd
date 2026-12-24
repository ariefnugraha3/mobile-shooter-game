extends Node3D

# toy shown with the cartridge on the shelf: the hand pump with a fireman at each end of the beam


func _init() -> void:
	var toy := Node3D.new()
	toy.scale = Vector3.ONE * 0.56
	add_child(toy)
	_put(toy, FireFactory.engine(), Vector3.ZERO, Vector3.ZERO)
	_put(toy, FireFactory.rocker(), Vector3(0, 1.82, 0), Vector3(0, 0, 0.14))
	_put(toy, FireFactory.nozzle(), Vector3(0, 1.7, 0.6), Vector3(0.5, PI, 0))
	for i in 4:
		_put(toy, FireFactory.wheel(), Vector3(0.86 if i % 2 else -0.86, 0.42, 0.72 if i / 2 else -0.72), Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		_put(toy, FireFactory.fireman(), Vector3(side * 1.95, 0, 0), Vector3(0, -side * 0.5, 0))


func _put(on: Node3D, mesh: ArrayMesh, at: Vector3, turn: Vector3) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = MaterialFactory.lit()
	node.position = at
	node.rotation = turn
	on.add_child(node)
