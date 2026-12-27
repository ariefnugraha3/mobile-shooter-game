extends Node3D

# shelf toy for PATCH BOXX: upright rubber tire with brass hub, diagonal lug wrench & red patch


func _ready() -> void:
	var wheel := Node3D.new()
	wheel.position = Vector3(0.0, 0.90, 0.0)
	wheel.rotation.x = PI * 0.5
	add_child(wheel)

	var tire := MeshInstance3D.new()
	tire.mesh = PatchFactory.tire()
	tire.material_override = MaterialFactory.lit()
	tire.position.y = -0.17
	wheel.add_child(tire)

	var rim := MeshInstance3D.new()
	rim.mesh = PatchFactory.rim()
	rim.material_override = MaterialFactory.lit()
	rim.position.y = -0.17
	wheel.add_child(rim)

	var patch := MeshInstance3D.new()
	patch.mesh = PatchFactory.patch_spot()
	patch.material_override = MaterialFactory.lit()
	patch.position = Vector3(0.55, 0.16, 0.25)
	patch.rotation = Vector3(0.0, 0.3, -0.4)
	wheel.add_child(patch)

	var tool := MeshInstance3D.new()
	tool.mesh = PatchFactory.wrench()
	tool.material_override = MaterialFactory.lit()
	tool.position = Vector3(0.32, 0.26, 0.34)
	tool.rotation = Vector3(0.25, 0.3, -0.55)
	tool.scale = Vector3.ONE * 1.15
	add_child(tool)
