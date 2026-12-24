class_name Horde
extends Node3D

# draws everything in front of the wall: the army, what flies at it and what burns

const FALL_TIME := 0.55
const DOTS := 9
const WADDLE := 0.13
const SMALL := 1.2
# what stands ready of each kind
const SPARE := {Siege.Kind.SOLDIER: 14, Siege.Kind.RIDER: 12, Siege.Kind.SHIELD: 8, Siege.Kind.RAM: 3, Siege.Kind.TOWER: 2}
const KEYS := {
	Siege.Kind.SOLDIER: Vector3(0, 0.56, -0.42), Siege.Kind.RIDER: Vector3(0, 0.74, -0.68), Siege.Kind.SHIELD: Vector3(0, 0.56, -0.6),
	Siege.Kind.RAM: Vector3(0, 0.8, -1.45), Siege.Kind.TOWER: Vector3(0, 1.3, -1.0),
}

var _figures: Dictionary = {}
var _spare: Dictionary = {}
var _falling: Array[Figure] = []
var _flying: Dictionary = {}
var _spare_shots: Dictionary = {}
var _burning: Array[MeshInstance3D] = []
var _rings: Dictionary = {}
var _dots: Array[MeshInstance3D] = []
var _clock := 0.0


class Figure extends Node3D:
	var kind := Siege.Kind.SOLDIER
	var body := MeshInstance3D.new()
	var key := MeshInstance3D.new()
	var flame := MeshInstance3D.new()
	var log_node: MeshInstance3D
	var fall := 0.0
	var tilt := 0.0


func build() -> void:
	for kind: Siege.Kind in SPARE:
		_spare[kind] = []
		for i in SPARE[kind]:
			_spare[kind].append(_make_figure(kind))
	for load: Siege.Load in Siege.LOADS:
		_spare_shots[load] = []
		for i in 4:
			_spare_shots[load].append(_make(CastleFactory.shot(load)))
		_rings[load] = _make(CastleFactory.ring(load), MaterialFactory.unshaded_vertex())
	for i in 5:
		_burning.append(_make(CastleFactory.fire()))
	for i in DOTS:
		_dots.append(_make(CastleFactory.dot(), MaterialFactory.unshaded_vertex()))


func reset() -> void:
	for unit: Siege.Unit in _figures.keys():
		_put_back(_figures[unit])
	_figures.clear()
	for figure in _falling:
		_put_back(figure)
	_falling.clear()
	for shot: Siege.Shot in _flying.keys():
		_drop(shot)
	show_aim(Vector2.ZERO, Siege.Load.BOULDER, Vector3.ZERO, false)


static func place(at: Vector2, lift := 0.0) -> Vector3:
	return Vector3(at.x, lift, -at.y)


# where a shot is on its way, t from 0 to 1
static func path(from: Vector3, to: Vector3, t: float) -> Vector3:
	return from.lerp(to, t) + Vector3.UP * 4.0 * t * (1.0 - t) * (1.4 + from.distance_to(to) * 0.16)


func show_siege(siege: Siege, cup: Vector3, rolled: float, delta: float) -> void:
	_clock += delta
	for unit in siege.units:
		var figure: Figure = _figures.get(unit)
		if figure == null:
			figure = _spare[unit.kind].pop_back() if not _spare[unit.kind].is_empty() else _make_figure(unit.kind)
			figure.visible = true
			figure.rotation = Vector3.ZERO
			figure.scale = Vector3.ONE
			_figures[unit] = figure
		_pose(figure, unit, delta)
	for unit: Siege.Unit in _figures.keys():
		if not unit in siege.units:
			_figures[unit].fall = FALL_TIME
			_figures[unit].tilt = randf_range(-1.0, 1.0)
			_falling.append(_figures[unit])
			_figures.erase(unit)
	for figure: Figure in _falling.duplicate():
		_topple(figure, rolled, delta)
	for shot in siege.shots:
		if not _flying.has(shot):
			var spare: Array = _spare_shots[shot.load]
			var fresh: MeshInstance3D = spare.pop_back() if not spare.is_empty() else _make(CastleFactory.shot(shot.load))
			fresh.visible = true
			_flying[shot] = [fresh, cup]
		var node: MeshInstance3D = _flying[shot][0]
		var t := clampf(shot.clock / shot.time, 0.0, 1.0)
		node.position = path(_flying[shot][1], place(shot.target, 0.3), t)
		node.rotation = Vector3(-shot.clock * 7.0, shot.clock * 2.0, 0)
		# pebbles spread out on the way
		node.scale = Vector3.ONE * (1.0 + t * 2.6 if shot.load == Siege.Load.PEBBLES else 1.0 + t * 0.3)
	for shot: Siege.Shot in _flying.keys():
		if not shot in siege.shots:
			_drop(shot)
	for i in _burning.size():
		var node := _burning[i]
		node.visible = i < siege.fires.size()
		if node.visible:
			var fire := siege.fires[i]
			node.position = place(fire.at, -0.02)
			var size: float = Siege.LOADS[Siege.Load.POT].radius * 1.9 * clampf(fire.left * 1.6, 0.2, 1.0)
			node.scale = Vector3(size, clampf(fire.left, 0.2, 1.0) * (1.5 + sin(_clock * 17.0 + i) * 0.22), size)
			node.rotation.y = floorf(_clock * 9.0) * 0.9


# the ring where it would land and the way there
func show_aim(target: Vector2, load: Siege.Load, cup: Vector3, is_shown: bool) -> void:
	for kind: Siege.Load in _rings:
		_rings[kind].visible = is_shown and kind == load
	for i in DOTS:
		_dots[i].visible = is_shown
		if is_shown:
			_dots[i].position = path(cup, place(target, 0.3), (i + 1.0) / (DOTS + 1.0))
	if is_shown:
		_rings[load].position = place(target, 0.1)


func _pose(figure: Figure, unit: Siege.Unit, delta: float) -> void:
	figure.position = place(Vector2(unit.x, unit.d))
	var beat := unit.clock * unit.pace * 8.0
	var squash := 1.0 + unit.hurt * 1.2
	figure.scale = Vector3(squash, 2.0 - squash, squash) * (1.0 if unit.kind in Siege.WOODEN else SMALL)
	figure.key.rotation.z += delta * (5.0 if not unit.is_at_gate else 9.0)
	match unit.kind:
		Siege.Kind.SOLDIER, Siege.Kind.SHIELD:
			if unit.is_at_gate:
				# lunges at the wall just before each blow
				figure.position.z += smoothstep(0.7, 1.0, unit.swing) * 0.3
				figure.rotation = Vector3(smoothstep(0.7, 1.0, unit.swing) * 0.3, 0, 0)
			else:
				figure.rotation = Vector3(0, sin(beat) * 0.1, sin(beat) * WADDLE)
				figure.position.y = absf(cos(beat)) * 0.06
		Siege.Kind.RIDER:
			if unit.is_at_gate:
				figure.position.z += smoothstep(0.6, 1.0, unit.swing) * 0.35 - 0.5
				figure.rotation = Vector3.ZERO
			else:
				figure.rotation = Vector3(sin(beat * 0.8) * 0.1, cos(unit.clock * 3.0) * 0.18, 0)
		Siege.Kind.RAM:
			figure.position.z -= 0.6
			var back := unit.swing / Siege.RAM_SWING if unit.is_at_gate else 0.0
			figure.log_node.position.z = -0.75 * sin(minf(back / 0.8, 1.0) * PI * 0.5) if back < 0.8 else -0.75 + (back - 0.8) * 5.0
			figure.rotation.z = sin(beat) * 0.015
		_:
			figure.position.z -= 0.4
			figure.rotation = Vector3(smoothstep(0.0, 1.2, unit.swing) * 0.16, 0, sin(beat) * 0.02)
	figure.flame.visible = unit.burning > 0.0
	if figure.flame.visible:
		var size := 1.7 if unit.kind == Siege.Kind.TOWER else 1.4
		figure.flame.scale = Vector3(size, size * (1.2 + sin(_clock * 19.0) * 0.2), size)


# jumps up, tips over backwards and sinks
func _topple(figure: Figure, rolled: float, delta: float) -> void:
	figure.fall -= delta
	if figure.fall <= 0.0:
		_falling.erase(figure)
		_put_back(figure)
		return
	var t := 1.0 - figure.fall / FALL_TIME
	var is_big := figure.kind in Siege.WOODEN
	figure.position.z += rolled - (0.0 if is_big else delta * 2.2)
	figure.position.y = -t * t * 3.0 if is_big else 5.0 * t * (0.8 - t)
	figure.rotation.x = -t * (0.5 if is_big else 2.4)
	figure.rotation.z = figure.tilt * t * (0.3 if is_big else 1.2)


func _put_back(figure: Figure) -> void:
	figure.visible = false
	_spare[figure.kind].append(figure)


func _drop(shot: Siege.Shot) -> void:
	var node: MeshInstance3D = _flying[shot][0]
	node.visible = false
	_spare_shots[shot.load].append(node)
	_flying.erase(shot)


func _make_figure(kind: Siege.Kind) -> Figure:
	var figure := Figure.new()
	figure.kind = kind
	figure.visible = false
	add_child(figure)
	for entry: Array in [[figure.body, CastleFactory.unit(kind)], [figure.key, CastleFactory.key()], [figure.flame, CastleFactory.fire()]]:
		entry[0].mesh = entry[1]
		entry[0].material_override = MaterialFactory.lit()
		figure.add_child(entry[0])
	figure.key.position = KEYS[kind]
	figure.key.scale = Vector3.ONE * (1.7 if kind in Siege.WOODEN else 1.0)
	figure.flame.position.y = 2.6 if kind == Siege.Kind.TOWER else (1.3 if kind == Siege.Kind.RAM else 0.7)
	figure.flame.visible = false
	if kind == Siege.Kind.RAM:
		figure.log_node = MeshInstance3D.new()
		figure.log_node.mesh = CastleFactory.log_mesh()
		figure.log_node.material_override = MaterialFactory.lit()
		figure.log_node.position.y = 0.82
		figure.add_child(figure.log_node)
	return figure


func _make(mesh: ArrayMesh, material: Material = MaterialFactory.lit()) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.visible = false
	add_child(node)
	return node
