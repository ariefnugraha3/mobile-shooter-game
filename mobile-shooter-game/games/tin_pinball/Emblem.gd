extends Node3D

# toy shown with the cartridge on the shelf: a ball on two flippers, below a bumper


func _ready() -> void:
	for part: Array in [
		[PinFactory.bumper(0, false), Vector3(0, 1.42, 0.1), Vector3(-PI * 0.5, 0, 0), 0.85],
		[PinFactory.flipper(0), Vector3(1.05, 0.62, 0.0), Vector3(-PI * 0.5, 0, 0), 0.52],
		[PinFactory.flipper(0), Vector3(-1.05, 0.62, 0.0), Vector3(-PI * 0.5, 0, 0), 0.52],
		[PinFactory.ball(), Vector3(0.12, 0.72, -0.16), Vector3(0.3, 0, 0.4), 0.95],
	]:
		var node := MeshInstance3D.new()
		node.mesh = part[0]
		node.position = part[1]
		node.basis = Basis.from_euler(part[2])
		if node.position.x != 0.0 and part[0] != PinFactory.ball():
			var angle := 0.42
			node.basis = node.basis * Basis(Vector3.UP, PI - angle if node.position.x > 0.0 else angle)
		node.scale = Vector3.ONE * (part[3] as float)
		node.material_override = MaterialFactory.lit()
		add_child(node)
	# stand
	var back := MeshInstance3D.new()
	var mesh := MeshFactory.cached("pin_stand")
	if mesh == null:
		var st := MeshFactory.begin()
		MeshFactory.box(st, Vector3(0, 0.98, 0.18), Vector3(2.3, 1.96, 0.16), PinThemes.ALL[0].felt)
		MeshFactory.box(st, Vector3(0, 0.07, 0.1), Vector3(2.4, 0.14, 0.7), PinThemes.ALL[0].rail)
		for side: float in [-1.0, 1.0]:
			MeshFactory.box(st, Vector3(side * 1.12, 1.0, 0.08), Vector3(0.12, 2.0, 0.36), PinThemes.ALL[0].rail)
		MeshFactory.box(st, Vector3(0, 1.98, 0.08), Vector3(2.36, 0.12, 0.36), PinThemes.ALL[0].paint)
		mesh = MeshFactory.store("pin_stand", st)
	back.mesh = mesh
	back.material_override = MaterialFactory.lit()
	add_child(back)
