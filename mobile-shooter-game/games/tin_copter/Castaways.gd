class_name Castaways
extends Node3D

# everybody who waits, hangs on the ladder, floats or is safe

const P := CopterFactory.Pose

var _nodes: Dictionary = {}
var _spare: Array[MeshInstance3D] = []
var _time := 0.0


func _init() -> void:
	for look in RoofTown.LOOKS:
		for pose: CopterFactory.Pose in CopterFactory.Pose.values():
			CopterFactory.person(look, pose)


func show_people(lift: Airlift, delta: float) -> void:
	_time += delta
	for person: RoofTown.Person in _nodes.keys():
		if person not in lift.town.people:
			var old: MeshInstance3D = _nodes[person]
			old.visible = false
			_spare.append(old)
			_nodes.erase(person)
	for person in lift.town.people:
		var node: MeshInstance3D = _nodes.get(person)
		if node == null:
			node = _take()
			_nodes[person] = node
		_pose(node, person, lift)


func _take() -> MeshInstance3D:
	var node: MeshInstance3D
	if _spare.is_empty():
		node = MeshInstance3D.new()
		node.material_override = MaterialFactory.lit()
		add_child(node)
	else:
		node = _spare.pop_back()
	node.visible = true
	return node


func _pose(node: MeshInstance3D, person: RoofTown.Person, lift: Airlift) -> void:
	var pose := P.STAND
	var lifted := 0.0
	var turn := Vector3.ZERO
	var beat := _time * 6.0 + person.look * 1.7 + person.since * 0.1
	match person.mode:
		RoofTown.Mode.WAITING:
			pose = P.WAVE if person.is_walking or sin(beat) > 0.0 else P.STAND
			lifted = absf(sin(beat * (1.5 if person.is_walking else 0.5))) * 0.14
			turn.y = sin(beat * 0.3) * 0.5
		RoofTown.Mode.HANGING:
			pose = P.HANG
			# jumps up to its rung first
			var jump := smoothstep(0.0, 0.28, person.since)
			lifted = (jump - 1.0) * 0.9
			turn = Vector3(lift.swing.y * 0.25, 0.4 if person.rung % 2 else -0.4, lift.swing.x * 0.25)
		RoofTown.Mode.SWIMMING:
			pose = P.SWIM
			lifted = sin(beat * 0.4) * 0.05 + maxf(1.2 - person.since * 4.0, 0.0)
			turn.y = beat * 0.08
		RoofTown.Mode.SAFE:
			pose = P.WAVE if fmod(person.since + person.look, 1.6) < 0.8 else P.STAND
			lifted = absf(sin(beat * 0.7)) * 0.22
	node.mesh = CopterFactory.person(person.look, pose)
	node.position = Vector3(person.x, person.y + lifted, lift.s - person.s)
	node.rotation = turn
	if pose == P.HANG:
		node.position.x += 0.2 if person.rung % 2 else -0.2
