extends Node3D

# toy shown with the cartridge on the shelf


func _ready() -> void:
	_add(MeshFactory.infantry_upper(MeshFactory.Kind.PLAYER), Vector3(0, 0.62, 0))
	_add(MeshFactory.infantry_leg(MeshFactory.Kind.PLAYER), Vector3(-0.13, 0.62, -0.05)).rotation.x = 0.35
	_add(MeshFactory.infantry_leg(MeshFactory.Kind.PLAYER), Vector3(0.13, 0.62, 0.05)).rotation.x = -0.35


func _add(mesh: ArrayMesh, at: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = MaterialFactory.lit()
	node.position = at
	add_child(node)
	return node
