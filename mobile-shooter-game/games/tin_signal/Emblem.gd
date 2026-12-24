extends Node3D

# toy shown with the cartridge on the shelf: a semaphore on a piece of track


func _ready() -> void:
	var st := MeshFactory.begin()
	for i in 4:
		MeshFactory.box(st, Vector3(0, 0.05, i * 0.42 - 0.63), Vector3(1.5, 0.1, 0.2), Color("65513d"))
	for side: float in [-1.0, 1.0]:
		MeshFactory.box(st, Vector3(side * 0.42, 0.15, 0), Vector3(0.1, 0.12, 1.7), Color("a9a69c"))
	MeshFactory.box(st, Vector3(0, 0.22, 0), Vector3(0.5, 0.14, 0.5), YardFactory.IRON)
	MeshFactory.box(st, Vector3(0, 1.15, 0), Vector3(0.15, 1.9, 0.15), YardFactory.CREAM)
	MeshFactory.cone(st, Vector3(0, 2.1, 0), 0.14, 0.0, 0.18, 6, Color("b5432f"))
	for arm: Array in [[1.72, 0.5, Color("c8442f"), 1.0], [1.12, -0.12, Color("d9a93a"), -1.0]]:
		var turned := Basis(Vector3.BACK, arm[1])
		var at := Vector3(0, arm[0], 0.1)
		MeshFactory.box(st, at + turned * Vector3(arm[3] * 0.42, 0, 0), Vector3(0.82, 0.24, 0.06), arm[2], Vector2.ONE, turned)
		MeshFactory.box(st, at + turned * Vector3(arm[3] * 0.62, 0, 0.01), Vector3(0.12, 0.24, 0.06), YardFactory.CREAM, Vector2.ONE, turned)
		MeshFactory.box(st, at + Vector3(-arm[3] * 0.2, 0, 0), Vector3(0.24, 0.24, 0.12), YardFactory.LEAD)
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	node.material_override = MaterialFactory.lit()
	add_child(node)
