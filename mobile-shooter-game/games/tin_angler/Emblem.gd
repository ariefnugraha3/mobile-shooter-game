extends Node3D

# toy shown with the cartridge on the shelf


func _ready() -> void:
	var fish := MeshInstance3D.new()
	fish.mesh = FishFactory.fish(FishBook.Kind.CARP)
	fish.position.y = 0.72
	var key := MeshInstance3D.new()
	key.mesh = FishFactory.winder()
	key.position.y = 0.98
	var stand := MeshInstance3D.new()
	stand.mesh = MeshFactory.cube(0.3)
	stand.position.y = 0.2
	stand.scale.y = 1.4
	for node: MeshInstance3D in [fish, key, stand]:
		node.material_override = MaterialFactory.lit()
		add_child(node)
