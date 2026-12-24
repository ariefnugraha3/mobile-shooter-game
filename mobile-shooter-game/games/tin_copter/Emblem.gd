extends Node3D

# toy shown with the cartridge on the shelf: the helicopter with somebody on its ladder


func _ready() -> void:
	var small := Node3D.new()
	small.scale = Vector3.ONE * 0.6
	small.rotation.y = 0.5
	small.position.y = 1.4
	add_child(small)
	for part: Array in [
		[CopterFactory.body(), Vector3.ZERO, 0.0],
		[CopterFactory.rotor(), Vector3(0, 0.68, 0), -0.5],
		[CopterFactory.tail_rotor(), Vector3(0.12, 0.46, 1.54), 0.0],
		[CopterFactory.rung(), Vector3(0, -0.6, 0), 0.0],
		[CopterFactory.rung(), Vector3(0, -1.1, 0), 0.0],
		[CopterFactory.person(0, CopterFactory.Pose.HANG), Vector3(0, -1.1, -0.1), PI],
	]:
		var node := MeshInstance3D.new()
		node.mesh = part[0]
		node.position = part[1] + Vector3(0, 0, -0.28)
		node.rotation.y = part[2]
		node.material_override = MaterialFactory.lit()
		small.add_child(node)
