extends Node3D

# toy shown with the cartridge on the shelf


func _ready() -> void:
	for mesh: ArrayMesh in [TrainFactory.engine(), TrainFactory.rod()]:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = MaterialFactory.lit()
		node.scale = Vector3.ONE * 0.42
		if mesh == TrainFactory.rod():
			node.position = Vector3(TrainFactory.GAUGE + 0.18, 0.62, 0.05) * 0.42
		add_child(node)
