class_name SkyWay
extends Node3D

# draws the way, what swings across it, the marbles and the sky around. the marble stays at z = 0
# and everything else slides past

signal arrived

# over which one place turns into the next
const BORDER := 34.0
# the farthest that can be seen
const AHEAD := 46.0
const CLOUDS := 34
const SCENES := 12
const SCENE_GAP := 8.0
const MAX_TAIL := 24
const SIDE := Vector2(6.5, 13.0)

var distance := 0.0
# height of the way around the marble, smoothed
var level := 0.0

var _legs: Array[Dictionary] = []
var _here := 0
var _noise := FastNoiseLite.new()
var _slabs: Dictionary = {}
var _beaters: Dictionary = {}
var _gates: Dictionary = {}
var _little: Dictionary = {}
var _tail: Array[MeshInstance3D] = []
var _spare: Dictionary = {}
var _marble := MeshInstance3D.new()
var _shadow := MeshInstance3D.new()
var _clouds := MultiMeshInstance3D.new()
var _spots: Array[Vector4] = []
var _scenes: Array[Scenery] = []
var _scene_front := 0.0
var _rung := {}
var _time := 0.0

@onready var _sun: DirectionalLight3D = %Sun
@onready var _environment: Environment = (%WorldEnvironment as WorldEnvironment).environment


class Scenery extends MeshInstance3D:
	var s := 0.0
	var kind := MarbleFactory.Scene.GARDEN


func build(place: int) -> void:
	_noise.seed = 1994
	_noise.frequency = 0.11
	for kind: MarbleFactory.Scene in MarbleFactory.Scene.values():
		MarbleFactory.scene(kind)
	_marble.mesh = MarbleFactory.marble()
	_marble.material_override = MaterialFactory.lit()
	add_child(_marble)
	_shadow.mesh = MeshFactory.disc(Marble.RADIUS * 1.05)
	_shadow.material_override = MaterialFactory.unshaded(Color(0, 0, 0, 0.42))
	add_child(_shadow)
	for i in MAX_TAIL:
		var one := _node(null)
		one.visible = false
		_tail.append(one)
	_clouds.multimesh = MultiMesh.new()
	_clouds.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_clouds.multimesh.use_colors = true
	_clouds.multimesh.mesh = MarbleFactory.cloud()
	_clouds.multimesh.instance_count = CLOUDS
	_clouds.material_override = MaterialFactory.unshaded_vertex()
	add_child(_clouds)
	for i in CLOUDS:
		_spots.append(Vector4(randf_range(-1.0, 1.0), randf(), randf_range(0.7, 1.9), randf()))
	for i in SCENES:
		var scenery := Scenery.new()
		scenery.material_override = MaterialFactory.lit()
		add_child(scenery)
		_scenes.append(scenery)
	_here = place


# a new way from the start, in the place that is in the picture
func restart(marble: Marble) -> void:
	_legs = [{"place": _here, "start": -INF}]
	for table: Dictionary in [_slabs, _beaters, _gates, _little]:
		for node: Node3D in table.values():
			node.queue_free()
		table.clear()
	_rung.clear()
	distance = marble.s
	level = marble.y
	_scene_front = -8.0
	for scenery in _scenes:
		_stand(scenery, marble.course)
	lay(marble.course, 100)
	show_marble(marble, 0.0, Vector2.ZERO)


# puts up what came into reach, so many pieces at a time
func lay(course: Course, most := 1) -> void:
	for slab in course.slabs:
		if not _slabs.has(slab) and slab.from < distance + AHEAD:
			var node := _node(MarbleFactory.slab(slab, _paint.bind(slab)))
			_slabs[slab] = node
			if slab.kind == Course.Kind.GATE:
				var gate := _node(MarbleFactory.gate())
				var bell := MeshInstance3D.new()
				bell.mesh = MarbleFactory.bell()
				bell.material_override = MaterialFactory.lit()
				bell.position.y = 2.75
				gate.add_child(bell)
				_gates[slab] = gate
			most -= 1
			if most <= 0:
				return
	for beater in course.beaters:
		if not _beaters.has(beater) and beater.s < distance + AHEAD:
			var node := Node3D.new()
			add_child(node)
			var arm := MeshInstance3D.new()
			arm.material_override = MaterialFactory.lit()
			if beater.kind == Course.Beat.HAMMER:
				var frame := MeshInstance3D.new()
				frame.mesh = MarbleFactory.gallows(beater.reach + 0.75, _hang(beater))
				frame.material_override = MaterialFactory.lit()
				node.add_child(frame)
				arm.position.y = _hang(beater)
				arm.mesh = MarbleFactory.hammer(_hang(beater) - 0.5)
			else:
				arm.mesh = MarbleFactory.spinner(beater.reach)
			node.add_child(arm)
			_beaters[beater] = node
			return


static func _hang(beater: Course.Beater) -> float:
	return beater.reach * 1.25 + 0.6


func _node(mesh: ArrayMesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = MaterialFactory.lit()
	add_child(node)
	return node


# plank, plank_alt, trim and under at this share of a slab
func _paint(share: float, slab: Course.Slab) -> Array:
	var s := lerpf(slab.from, slab.to, share)
	var mix := mix_at(s)
	var n := _noise.get_noise_2d(slab.x * 3.0, s * 5.0)
	var weight := smoothstep(0.0, 1.0, mix[2] * 1.6 - 0.3 + clampf(n * 0.5, -0.3, 0.3))
	var tones := []
	for key: String in ["plank", "plank_alt", "trim", "under"]:
		tones.append(MarblePlaces.ALL[mix[0]][key].lerp(MarblePlaces.ALL[mix[1]][key], weight).darkened(0.03 + n * 0.08))
	return tones


func step(delta: float, marble: Marble) -> void:
	_time += delta
	distance = marble.s
	if marble.away <= 0.0:
		var under := marble.slab.height(marble.x, marble.s) if marble.slab != null else maxf(marble.y, level - 1.2)
		level = lerpf(level, under, 1.0 - exp(-delta * 4.0))
	lay(marble.course)
	var mix := mix_at(distance + 4.0)
	if mix[2] >= 0.5 and _here != mix[1]:
		_here = mix[1]
		arrived.emit()
	_set_mood(mix)
	for scenery in _scenes:
		if scenery.s < distance - 12.0:
			_stand(scenery, marble.course)
			break


# the next place starts where nothing has been laid yet
func travel() -> void:
	var last: Dictionary = _legs.back()
	_legs.append({"place": (last.place + 1) % MarblePlaces.ALL.size(), "start": maxf(distance + AHEAD, last.start + BORDER)})
	if _legs.size() > 4:
		_legs.pop_front()


func place() -> int:
	return _here


func place_name() -> String:
	return MarblePlaces.ALL[_here].name


# [place behind, place ahead, how far the change has come]
func mix_at(s: float) -> Array:
	for i in range(_legs.size() - 1, 0, -1):
		if s >= _legs[i].start:
			return [_legs[i - 1].place, _legs[i].place, minf((s - _legs[i].start) / BORDER, 1.0)]
	return [_legs[0].place, _legs[0].place, 1.0]


func ring(gate: Course.Slab) -> void:
	_rung[gate] = _time


func show_marble(marble: Marble, delta: float, rolled: Vector2) -> void:
	_forget(_slabs, marble.course.slabs)
	_forget(_beaters, marble.course.beaters)
	_forget(_gates, marble.course.slabs)
	for slab: Course.Slab in _slabs:
		_slabs[slab].position = Vector3(slab.x, slab.low, distance - slab.from)
	for gate: Course.Slab in _gates:
		var post: Node3D = _gates[gate]
		post.position = Vector3(gate.x, gate.low, distance - Course.gate_at(gate))
		var since: float = _time - _rung.get(gate, -9.0)
		post.get_child(0).rotation.x = sin(since * 11.0) * 0.8 * exp(-since * 1.6) if since < 5.0 else 0.0
	for beater: Course.Beater in _beaters:
		var node: Node3D = _beaters[beater]
		node.position = Vector3(beater.x, beater.y, distance - beater.s)
		var arm: Node3D = node.get_child(node.get_child_count() - 1)
		var angle := beater.angle(marble.course.time)
		if beater.kind == Course.Beat.HAMMER:
			arm.rotation.z = asin(clampf(sin(angle) * beater.reach / (_hang(beater) - 0.5), -1.0, 1.0))
		else:
			arm.rotation.y = angle
	_show_little(marble)
	_marble.visible = marble.away <= 0.0
	_shadow.visible = marble.away <= 0.0
	_marble.position = Vector3(marble.x, marble.y + Marble.RADIUS, distance - marble.s)
	if rolled.length() > 0.0001:
		var axis := Vector3(-rolled.y, 0, -rolled.x).normalized()
		_marble.basis = (Basis(axis, rolled.length() / Marble.RADIUS) * _marble.basis).orthonormalized()
	var under := marble.course.slab_at(marble.x, marble.s, marble.y + Marble.STEP_UP)
	if under == null:
		_shadow.visible = false
	else:
		_shadow.position = Vector3(marble.x, under.height(marble.x, marble.s) + 0.03, _marble.position.z)
		_shadow.rotation = Vector3(atan(under.slope()), 0, atan(under.tilt))
	_drift(delta)


func _show_little(marble: Marble) -> void:
	for one: Course.Little in _little.keys():
		if not one.is_waiting or one.s < distance - Course.KEEP:
			_little[one].queue_free()
			_little.erase(one)
	for one in marble.course.little:
		if one.is_waiting and one.s < distance + AHEAD - 8.0:
			if not _little.has(one):
				_little[one] = _node(MarbleFactory.little(one.look))
			var hop := absf(sin(_time * 3.2 + one.s)) * 0.16
			_little[one].position = Vector3(one.x, one.y + Marble.SMALL + hop, distance - one.s)
			_little[one].rotation.y = _time * 2.0 + one.s
	for i in MAX_TAIL:
		_tail[i].visible = i < marble.tail.size() and marble.away <= 0.0
		if _tail[i].visible:
			var at := marble.trail_at((i + 1) * Marble.APART + 0.1)
			_tail[i].mesh = MarbleFactory.little(marble.tail[i].look)
			var spot := Vector3(at.x, at.y + Marble.SMALL, distance - at.z)
			_tail[i].rotate_x(-spot.distance_to(_tail[i].position) * 1.6)
			_tail[i].position = spot


func _forget(table: Dictionary, kept: Array) -> void:
	for key: Object in table.keys():
		if key not in kept:
			table[key].queue_free()
			table.erase(key)


func _mood(mix: Array, key: String) -> Color:
	return MarblePlaces.ALL[mix[0]][key].lerp(MarblePlaces.ALL[mix[1]][key], smoothstep(0.0, 1.0, mix[2]))


func _set_mood(mix: Array) -> void:
	var sky := _mood(mix, "sky")
	_environment.background_color = sky
	_environment.fog_light_color = sky
	_environment.ambient_light_color = _mood(mix, "ambient")
	_sun.light_color = _mood(mix, "sun")


# clouds hang below the way and wander off slowly
func _drift(_delta: float) -> void:
	var span := AHEAD + 16.0
	var color := _mood(mix_at(distance + 10.0), "cloud")
	for i in CLOUDS:
		var spot := _spots[i]
		var z := fposmod(spot.y * span + distance, span) - span + 14.0
		var x := spot.x * 24.0 + sin(_time * 0.11 + spot.w * TAU) * 2.0
		var y := level - 7.0 - spot.w * 6.0
		_clouds.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(spot.z * 1.7, spot.z, spot.z * 1.2)), Vector3(x, y, z)))
		_clouds.multimesh.set_instance_color(i, color.darkened(spot.w * 0.1))
	for scenery in _scenes:
		scenery.position.z = distance - scenery.s
		if scenery.kind == MarbleFactory.Scene.GEAR:
			scenery.rotation.z = _time * (0.5 if scenery.position.x > 0.0 else -0.5)


func _stand(scenery: Scenery, course: Course) -> void:
	scenery.s = _scene_front
	_scene_front += SCENE_GAP * randf_range(0.55, 0.85)
	var mix := mix_at(scenery.s)
	var place: Dictionary = MarblePlaces.ALL[mix[1] if randf() < smoothstep(0.0, 1.0, mix[2]) else mix[0]]
	scenery.kind = _roll(place.scene)
	scenery.mesh = MarbleFactory.scene(scenery.kind)
	scenery.rotation = Vector3.ZERO
	# to the side of whatever part of the way is closest
	var left := INF
	var right := -INF
	var height := level
	for slab in course.slabs:
		if slab.from < scenery.s + 5.0 and slab.to > scenery.s - 5.0:
			left = minf(left, slab.x - slab.half)
			right = maxf(right, slab.x + slab.half)
			height = slab.low
	if left == INF:
		left = course.slabs.back().x
		right = left
		height = course.slabs.back().high
	var side := 1.0 if randf() < 0.5 else -1.0
	var gap := randf_range(3.6, 9.0)
	scenery.position = Vector3(right + gap if side > 0.0 else left - gap, height + randf_range(place.low, place.high), distance - scenery.s)
	scenery.scale = Vector3.ONE * randf_range(0.8, 1.15)


static func _roll(weights: Dictionary) -> MarbleFactory.Scene:
	var total := 0.0
	for weight: float in weights.values():
		total += weight
	var left := randf() * total
	for kind: MarbleFactory.Scene in weights:
		left -= weights[kind]
		if left <= 0.0:
			return kind
	return weights.keys()[0]
