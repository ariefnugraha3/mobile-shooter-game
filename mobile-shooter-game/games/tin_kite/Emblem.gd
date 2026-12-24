extends Node3D

# toy shown with the cartridge on the shelf: the flier with the fighting kite overhead


func _init() -> void:
	var toy := Node3D.new()
	toy.scale = Vector3.ONE * 0.74
	add_child(toy)
	_put(toy, KiteFactory.flier(-1), Vector3(-0.62, 0, 0.2), Vector3(0, 0.5, 0))
	_put(toy, KiteFactory.arms(-1), Vector3(-0.62, 0.82, 0.2), Vector3(0, 0.5, -0.5))
	# a face on both sides, because the toy turns
	for back in 2:
		var kite := Node3D.new()
		kite.position = Vector3(0.58, 1.6, 0)
		kite.rotation = Vector3(0, PI * back, 0)
		toy.add_child(kite)
		var lean := 0.55 if back else -0.55
		_put(kite, KiteFactory.mine(), Vector3(0, 0, 0.02), Vector3(0, 0, lean))
		for i in 4:
			var at := Vector3(-0.52 + sin(i * 1.3) * 0.08, -0.86 - i * 0.2, 0)
			_put(kite, KiteFactory.bow(KiteFactory.MINE if i % 2 else Color("f2c23c")), at * Vector3(-1.0 if back else 1.0, 1, 1), Vector3(0, 0, 0.2 * i))


func _put(on: Node3D, mesh: ArrayMesh, at: Vector3, turn: Vector3) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = MaterialFactory.lit()
	node.position = at
	node.rotation = turn
	on.add_child(node)
