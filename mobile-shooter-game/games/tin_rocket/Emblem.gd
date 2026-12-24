extends Node3D

# toy shown with the cartridge on the shelf: the rocket with its pilot looking out


func _init() -> void:
	var toy := Node3D.new()
	toy.scale = Vector3.ONE * 0.56
	toy.position.y = RocketFactory.TAIL * 0.56 + 0.02
	toy.rotation.y = 0.2
	add_child(toy)
	for part: Array in [
		[RocketFactory.hull(), Vector3.ZERO], [RocketFactory.nose(2), Vector3(0, RocketFactory.NECK, 0)],
		[RocketFactory.pane(2), RocketFactory.WINDOW + Vector3(0, 0, 0.09)], [RocketFactory.pilot(false), RocketFactory.WINDOW + Vector3(0, -0.03, 0.16)],
	]:
		var node := MeshInstance3D.new()
		node.mesh = part[0]
		node.material_override = MaterialFactory.lit()
		node.position = part[1]
		toy.add_child(node)
