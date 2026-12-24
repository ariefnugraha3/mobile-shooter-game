class_name Train
extends Node3D

# the engine, its wagons and the smoke. s is where the nose is

const MAX_WAGONS := 4
const SEATS := 3
const PUFFS := 26
const PUFF_LIFE := 1.5
# axles, measured from the middle of each vehicle
const ENGINE_AXLES := 1.3
const WAGON_AXLES := 0.95
# a new wagon rolls up from this far behind
const ROLL_UP := 16.0
const WHEEL_RADIUS := 0.44

var wagons := 1
# how far the last wagon still has to go
var gap := 0.0
# sideways and lengthwise, what the riders feel. to the right and forwards are positive
var force := Vector2.ZERO

var _engine := Node3D.new()
var _cars: Array[Node3D] = []
var _rods: Array[MeshInstance3D] = []
var _turn := 0.0
var _smoke := MultiMeshInstance3D.new()
var _puffs: Array[Vector3] = []
var _ages: PackedFloat32Array = []
var _next := 0
var _funnel := Vector3.ZERO


func build() -> void:
	add_child(_engine)
	_add(_engine, TrainFactory.engine())
	for side: float in [-1.0, 1.0]:
		var rod := _add(_engine, TrainFactory.rod())
		rod.position.x = side * (TrainFactory.GAUGE + 0.18)
		_rods.append(rod)
	for i in MAX_WAGONS:
		var car := Node3D.new()
		_add(car, TrainFactory.wagon(i))
		add_child(car)
		_cars.append(car)
	_smoke.multimesh = MultiMesh.new()
	_smoke.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_smoke.multimesh.mesh = TrainFactory.smoke()
	_smoke.multimesh.instance_count = PUFFS
	_smoke.material_override = MaterialFactory.unshaded_vertex()
	add_child(_smoke)
	for i in PUFFS:
		_puffs.append(Vector3.ZERO)
		_ages.append(PUFF_LIFE)


func reset() -> void:
	wagons = 1
	gap = 0.0
	force = Vector2.ZERO
	for i in PUFFS:
		_ages[i] = PUFF_LIFE


func length() -> float:
	return TrainFactory.ENGINE_LENGTH + wagons * (TrainFactory.WAGON_LENGTH + TrainFactory.COUPLING)


func seats() -> int:
	return wagons * SEATS


func couple() -> void:
	wagons += 1
	gap = ROLL_UP


func puff(size := 1.0) -> void:
	_puffs[_next] = _funnel + Vector3(randf_range(-0.1, 0.1), 0.2, randf_range(-0.1, 0.1))
	# big puffs start older
	_ages[_next] = (1.0 - size) * 0.3
	_next = (_next + 1) % PUFFS


func step(delta: float, line: RailLine, s: float, speed: float) -> void:
	gap = move_toward(gap, 0.0, delta * maxf(gap * 2.2, 1.2))
	_engine.transform = _on_rails(line, s - TrainFactory.ENGINE_LENGTH * 0.5, ENGINE_AXLES)
	_engine.rotate_object_local(Vector3.BACK, force.x * 0.006)
	_funnel = _engine.transform * Vector3(0, 2.75, -1.72)
	_turn = fposmod(_turn + speed * delta / WHEEL_RADIUS, TAU)
	for i in 2:
		var phase := _turn + i * PI * 0.5
		_rods[i].position = Vector3(_rods[i].position.x, 0.62 + sin(phase) * 0.2, 0.05 + cos(phase) * 0.2)
	for i in MAX_WAGONS:
		_cars[i].visible = i < wagons
		if i < wagons:
			_cars[i].transform = _on_rails(line, wagon_at(s, i), WAGON_AXLES)
			_cars[i].rotate_object_local(Vector3.BACK, force.x * 0.012)
	for i in PUFFS:
		_ages[i] = minf(_ages[i] + delta, PUFF_LIFE)
		var share := _ages[i] / PUFF_LIFE
		_puffs[i] += Vector3(0.5, 3.0 - share * 1.4, 0.0) * delta
		# swells, then breaks up
		var size := (0.24 + share * 0.5) * (1.0 - smoothstep(0.6, 1.0, share))
		_smoke.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 1.3) * Basis.from_scale(Vector3.ONE * maxf(size, 0.001)), _puffs[i]))


func wagon_at(s: float, index: int) -> float:
	var behind := TrainFactory.ENGINE_LENGTH + TrainFactory.COUPLING + index * (TrainFactory.WAGON_LENGTH + TrainFactory.COUPLING)
	return s - behind - TrainFactory.WAGON_LENGTH * 0.5 - (gap if index == wagons - 1 else 0.0)


# leaning with the force, first seat right behind the engine
func seat(index: int) -> Transform3D:
	var car := _cars[index / SEATS].transform
	var lean := Basis(Vector3.RIGHT, clampf(force.y * 0.1, -0.5, 0.6)) * Basis(Vector3.BACK, clampf(force.x * 0.11, -0.6, 0.6))
	return car * Transform3D(lean, Vector3(0, TrainFactory.SEAT_Y, (index % SEATS - 1) * 1.0 + 0.14))


func nose() -> Vector3:
	return _engine.transform * Vector3(0, 0.7, -2.2)


func _on_rails(line: RailLine, middle: float, axles: float) -> Transform3D:
	var front := line.at(middle + axles)
	var back := line.at(middle - axles)
	return Transform3D(Basis.looking_at(front - back, Vector3.UP), (front + back) * 0.5)


func _add(parent: Node3D, mesh: ArrayMesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = MaterialFactory.lit()
	parent.add_child(node)
	return node
