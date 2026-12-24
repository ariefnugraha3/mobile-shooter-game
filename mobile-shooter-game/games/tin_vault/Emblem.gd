extends Node3D

# toy shown with the cartridge on the shelf: the mouse on top of the safe


func _ready() -> void:
	var small := Node3D.new()
	small.scale = Vector3.ONE * 0.38
	small.rotation.y = PI
	add_child(small)
	var safe := SafeView.new()
	safe.close(0.0, Color("86603c"), VaultFactory.Loot.CHEESE)
	safe.position = Vector3(0, 0, VaultFactory.SAFE.z * 0.5)
	small.add_child(safe)
	var mouse := Burglar.new()
	small.add_child(mouse)
	mouse.step(0.0, false, false, 0.0, 1.0, 0.0)
	mouse.position = Vector3(0, VaultFactory.SAFE.y + 0.34, 0.1)
	# looks out over the door
	mouse._body.rotation = Vector3(0, PI - 0.5, 0)
	mouse._can.free()
