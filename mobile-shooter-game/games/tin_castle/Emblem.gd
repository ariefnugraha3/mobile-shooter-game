extends Node3D

# toy shown with the cartridge on the shelf: the catapult with a boulder in its cup, and the
# gunner beside it


func _init() -> void:
	var toy := Node3D.new()
	toy.scale = Vector3.ONE * 0.74
	toy.rotation.y = 0.75
	add_child(toy)
	_put(toy, CastleFactory.frame(), Vector3(0.1, 0, 0), Vector3.ZERO)
	var foot := Vector3(0.1, 0.36, 0.1)
	var turn := Vector3(0.62, 0, 0)
	_put(toy, CastleFactory.arm(), foot, turn)
	_put(toy, CastleFactory.shot(Siege.Load.BOULDER), foot + Basis(Vector3.RIGHT, turn.x) * Vector3(0, 1.72, -0.3), turn)
	_put(toy, CastleFactory.gunner(), Vector3(-1.05, 0, 0.35), Vector3(0, -0.4, 0))


func _put(on: Node3D, mesh: ArrayMesh, at: Vector3, turn: Vector3) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = MaterialFactory.lit()
	node.position = at
	node.rotation = turn
	on.add_child(node)
