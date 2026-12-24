extends Node3D

# toy shown with the cartridge on the shelf: an elephant in front of a camera on three legs


func _init() -> void:
	var toy := Node3D.new()
	toy.scale = Vector3.ONE * 0.56
	add_child(toy)
	var animal := AnimalView.new()
	animal.take(Safari.Kind.ELEPHANT)
	animal.pose(Safari.Mood.ACT, Safari.Act.SING, 0.2, 1.0, 0.0, 0.0)
	animal.position = Vector3(-0.35, 0, 0)
	toy.add_child(animal)
	var stand := Node3D.new()
	stand.position = Vector3(1.45, 0, 0.75)
	stand.rotation.y = -1.9
	toy.add_child(stand)
	var camera := MeshInstance3D.new()
	camera.mesh = SafariFactory.camera()
	camera.material_override = MaterialFactory.lit()
	camera.position.y = 1.5
	stand.add_child(camera)
	var legs := MeshInstance3D.new()
	legs.mesh = SafariFactory.tripod()
	legs.material_override = MaterialFactory.lit()
	stand.add_child(legs)
