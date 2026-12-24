extends Node3D

# toy shown with the cartridge on the shelf: the marble on a bend of its way, little ones behind


func _init() -> void:
	var base := MeshFactory.begin()
	var plank := Color("9a7a52")
	MeshFactory.box(base, Vector3(0, 0.12, 0), Vector3(1.9, 0.24, 1.3), Color("6a5236"))
	for i in 5:
		var x := (i - 2) * 0.38
		MeshFactory.box(base, Vector3(x, 0.32 + absf(x) * 0.36, 0), Vector3(0.4, 0.16, 0.86), plank if i % 2 else plank.darkened(0.16), Vector2.ONE, Basis(Vector3.BACK, signf(x) * 0.34))
		for z: float in [-0.46, 0.46]:
			MeshFactory.box(base, Vector3(x, 0.42 + absf(x) * 0.36, z), Vector3(0.42, 0.28, 0.1), Color("d8cba0"), Vector2.ONE, Basis(Vector3.BACK, signf(x) * 0.34))
	_put(MeshFactory.store("marble_emblem", base), Vector3.ZERO, 1.0)
	_put(MarbleFactory.marble(), Vector3(0.12, 1.02, 0), 1.5)
	_put(MarbleFactory.little(1), Vector3(-0.62, 0.86, 0.02), 1.1)
	_put(MarbleFactory.little(0), Vector3(0.82, 0.92, 0.0), 1.1)


func _put(mesh: ArrayMesh, at: Vector3, big: float) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = MaterialFactory.lit()
	node.position = at
	node.scale = Vector3.ONE * big
	node.rotation.x = 0.0 if big == 1.0 else 0.5
	add_child(node)
