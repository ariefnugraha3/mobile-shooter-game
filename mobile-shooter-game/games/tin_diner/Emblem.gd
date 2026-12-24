extends Node3D

# toy shown with the cartridge on the shelf: a plate with a pile of parts


func _ready() -> void:
	var pile: Array[Parts.Kind] = [Parts.Kind.NUT, Parts.Kind.SPRING, Parts.Kind.GEAR, Parts.Kind.BATTERY, Parts.Kind.BULB]
	_add(DinerFactory.plate(), Vector3.ZERO)
	for i in pile.size():
		_add(DinerFactory.part(pile[i]), Vector3(0, DinerFactory.PLATE_Y + i * DinerFactory.LAYER, 0))


func _add(mesh: ArrayMesh, at: Vector3) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = MaterialFactory.lit()
	node.position = at
	add_child(node)
