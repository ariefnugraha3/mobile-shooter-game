extends Node3D

# toy shown with the cartridge on the shelf


func _ready() -> void:
	var ship := MeshInstance3D.new()
	ship.mesh = CrateFactory.ship()
	ship.material_override = MaterialFactory.lit()
	ship.scale = Vector3.ONE * 0.92
	add_child(ship)
