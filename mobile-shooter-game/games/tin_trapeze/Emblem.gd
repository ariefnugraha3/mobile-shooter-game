extends Node3D

# toy shown with the cartridge on the shelf: the monkey on its bar between two poles


func _init() -> void:
	var toy := Node3D.new()
	toy.scale = Vector3.ONE * 0.74
	toy.rotation.y = 0.5
	add_child(toy)
	_put(toy, TrapezeFactory.stand(), Vector3.ZERO, 0.0)
	var hands := Vector3(0.0, 2.1, 0)
	var lean := 0.42
	var middle := hands + Vector3(sin(lean), -cos(lean), 0) * TrapezeFactory.ARM
	var monkey := Node3D.new()
	monkey.position = middle
	monkey.rotation.z = lean
	toy.add_child(monkey)
	_put(monkey, TrapezeFactory.monkey(), Vector3.ZERO, 0.0)
	_put(monkey, TrapezeFactory.arms(), Acrobat.SHOULDER, 0.0)
	_put(monkey, TrapezeFactory.legs(), Acrobat.HIP, 0.6)
	_put(monkey, TrapezeFactory.tail(), Vector3(-0.2, -0.26, 0), 0.2)


func _put(on: Node3D, mesh: ArrayMesh, at: Vector3, turn: float) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = MaterialFactory.lit()
	node.position = at
	node.rotation.z = turn
	on.add_child(node)
