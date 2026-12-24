extends Node3D

# toy shown with the cartridge on the shelf


func _ready() -> void:
	var car := RallyCar.new()
	car.scale = Vector3.ONE * 0.42
	add_child(car)
