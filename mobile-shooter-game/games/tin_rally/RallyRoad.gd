class_name RallyRoad
extends Node3D

# lays the track out of sight ahead and picks it up again behind the car

signal arrived

const AHEAD := 200.0
const BEHIND := 16.0
const ROWS := 2
const CHUNK_LENGTH := RallyTrack.STEP * ROWS
const CHUNK_COUNT := 30
# road over which one place turns into the next
const BORDER := 200.0
const ROAD := RallyTrack.HALF_WIDTH
const VERGE := 10.5
const COLUMNS := [-60.0, -34.0, -18.0, -VERGE, -6.7, -ROAD, -2.15, -1.85, 1.85, 2.15, ROAD, 6.7, VERGE, 18.0, 34.0, 60.0]
const SLOTS := 5
const PROP_SCALE := 2.7
const SHARP_BEND := 0.006
# these face the driver, everything else is turned at random
const FACING := [
	MeshFactory.Prop.COTTAGE, MeshFactory.Prop.CABIN, MeshFactory.Prop.TOWER, MeshFactory.Prop.SHOP, MeshFactory.Prop.FENCE,
	MeshFactory.Prop.LAMP,
]

var _track: RallyTrack
var _chunks: Array[Chunk] = []
var _next := 0
var _front := 0.0
# where each place starts, in distance driven
var _legs: Array[Dictionary] = []
var _here := 0
var _noise := FastNoiseLite.new()


class Chunk extends Node3D:
	var ground := MeshInstance3D.new()
	var props: Array[MeshInstance3D] = []


func build() -> void:
	_noise.seed = 1994
	_noise.frequency = 0.09
	for place in RallyPlaces.ALL:
		for weights: Dictionary in [place.near, place.far]:
			for kind: MeshFactory.Prop in weights:
				MeshFactory.prop(kind)
	for i in CHUNK_COUNT:
		var chunk := Chunk.new()
		chunk.ground.material_override = MaterialFactory.lit()
		chunk.add_child(chunk.ground)
		for k in SLOTS:
			var prop := MeshInstance3D.new()
			prop.material_override = MaterialFactory.lit()
			chunk.add_child(prop)
			chunk.props.append(prop)
		add_child(chunk)
		_chunks.append(chunk)


# starts over on a new track, everything in view is laid at once
func reset(track: RallyTrack, place: int) -> void:
	_track = track
	_front = 0.0
	_next = 0
	_here = place
	_legs = [{"place": place, "start": -INF}]
	while _front < AHEAD:
		_lay()


func step(s: float) -> void:
	if _front < s + AHEAD:
		_lay()
	var mix := mix_at(s)
	if mix[2] >= 0.5 and _here != mix[1]:
		_here = mix[1]
		arrived.emit()


# the next place starts where nothing is laid yet, beyond the fog
func travel() -> void:
	var last: Dictionary = _legs.back()
	_legs.append({
		"place": (last.place + 1) % RallyPlaces.ALL.size(),
		"start": maxf(_front, last.start + BORDER),
	})
	if _legs.size() > 4:
		_legs.pop_front()


func place_name() -> String:
	return RallyPlaces.ALL[_here].name


# [place behind, place ahead, how far the change has come]
func mix_at(s: float) -> Array:
	for i in range(_legs.size() - 1, 0, -1):
		if s >= _legs[i].start:
			return [_legs[i - 1].place, _legs[i].place, minf((s - _legs[i].start) / BORDER, 1.0)]
	return [_legs[0].place, _legs[0].place, 1.0]


func mood(s: float, key: String) -> Color:
	var mix := mix_at(s)
	return RallyPlaces.ALL[mix[0]][key].lerp(RallyPlaces.ALL[mix[1]][key], smoothstep(0.0, 1.0, mix[2]))


func shift(by: Vector3) -> void:
	for chunk in _chunks:
		chunk.position += by


func _lay() -> void:
	var chunk := _chunks[_next]
	_next = (_next + 1) % CHUNK_COUNT
	var from := _front
	_front += CHUNK_LENGTH
	chunk.position = _track.at(from)
	chunk.ground.mesh = _pave(from, chunk.position)
	for k in SLOTS:
		_plant(chunk.props[k], k, from + (k + 0.5) / SLOTS * CHUNK_LENGTH, chunk.position)


func _pave(from: float, origin: Vector3) -> ArrayMesh:
	var st := MeshFactory.begin()
	var near := _row(from, origin)
	for r in ROWS:
		var s := from + r * RallyTrack.STEP
		var far := _row(s + RallyTrack.STEP, origin)
		var mix := mix_at(s)
		var is_sharp := absf(_track.curve(s)) > SHARP_BEND * 0.6
		for i in COLUMNS.size() - 1:
			var x: float = (COLUMNS[i] + COLUMNS[i + 1]) * 0.5
			var color := _paint(x, s, mix, is_sharp)
			var inside := (near[i] + far[i + 1]) * 0.5 + Vector3.DOWN * 4.0
			MeshFactory.tri(st, near[i], near[i + 1], far[i + 1], color, inside)
			MeshFactory.tri(st, near[i], far[i + 1], far[i], color, inside)
		near = far
	return st.commit()


func _row(s: float, origin: Vector3) -> Array[Vector3]:
	var count := COLUMNS.size()
	var points: Array[Vector3] = []
	points.resize(count)
	var mix := mix_at(s)
	var p0: int = mix[0]
	var p1: int = mix[1]
	var w := smoothstep(0.0, 1.0, mix[2])
	for idx in count:
		var x: float = COLUMNS[idx]
		var y := 0.0
		if absf(x) > VERGE:
			y = _rise(p0, x, s) if p0 == p1 else lerpf(_rise(p0, x, s), _rise(p1, x, s), w)
		points[idx] = _track.at(s, x, y) - origin
	return points


# level up to the verge, then the land rises, or falls to the sea
func _lift(x: float, s: float) -> float:
	var side := absf(x)
	if side <= VERGE:
		return 0.0
	var mix := mix_at(s)
	return lerpf(_rise(mix[0], x, s), _rise(mix[1], x, s), smoothstep(0.0, 1.0, mix[2]))


func _rise(place: int, x: float, s: float) -> float:
	if x > 0.0 and RallyPlaces.ALL[place].has("sea"):
		return -0.8 if x < 20.0 else -1.6
	var bump := _noise.get_noise_2d(x, s) * 0.8 + 0.6
	return RallyPlaces.ALL[place].rise * bump * smoothstep(VERGE, 60.0, absf(x))


func _paint(x: float, s: float, mix: Array, is_sharp: bool) -> Color:
	var side := absf(x)
	var row := int(s / RallyTrack.STEP)
	var n := _noise.get_noise_2d(x * 1.7, s * 1.7)
	var weight := smoothstep(0.0, 1.0, mix[2] * 1.6 - 0.3 + clampf(n * 0.5, -0.3, 0.3))
	var from: Dictionary = RallyPlaces.ALL[mix[0]]
	var to: Dictionary = RallyPlaces.ALL[mix[1]]
	if side < ROAD:
		var asphalt: Color = from.road.lerp(to.road, weight)
		if side > 1.8 and side < 2.2 and row % 4 < 2:
			return Color("a9a593")
		# bands across the road are what makes speed visible
		return asphalt.darkened(0.09) if row / 2 % 2 else asphalt
	if side < 6.8:
		if is_sharp:
			return Color("9c4a3a") if row % 2 else Color("b9b29c")
		return Color("8d897b")
	var key := "verge" if side < VERGE else "ground"
	var a: Color = _ground(from, key, x)
	var color := a.lerp(_ground(to, key, x), weight)
	color.a = 1.0 if color.a > 0.5 else 0.0
	return color.darkened(0.1 + n * 0.16)


func _ground(place: Dictionary, key: String, x: float) -> Color:
	return Color("3b6f7c", 0.0) if x > 18.0 and place.has("sea") else place[key]


func _plant(prop: MeshInstance3D, slot: int, s: float, origin: Vector3) -> void:
	var curve := _track.curve(s)
	if slot == 0:
		prop.visible = absf(curve) > SHARP_BEND and int(s / CHUNK_LENGTH) % 2 == 0
		if prop.visible:
			prop.mesh = CarFactory.chevron(signf(curve))
			prop.basis = _track.basis(s)
			prop.position = _track.at(s, -signf(curve) * 8.8) - origin
		return
	var mix := mix_at(s)
	var place: Dictionary = RallyPlaces.ALL[mix[1] if randf() < smoothstep(0.0, 1.0, mix[2]) else mix[0]]
	var is_near := slot < 3
	var side := 1.0 if slot % 2 else -1.0
	var x := side * (randf_range(12.5, 15.0) if is_near else randf_range(19.0, 32.0))
	prop.visible = randf() < (place.near_fill if is_near else place.far_fill) and _paint(x, s, mix, false).a > 0.5
	if not prop.visible:
		return
	var kind := _roll(place.near if is_near else place.far)
	prop.mesh = MeshFactory.prop(kind)
	var is_facing := kind in FACING
	prop.basis = Basis(Vector3.UP, -_track.heading(s) + (0.0 if is_facing else randf() * TAU)) \
			* Basis.from_scale(Vector3.ONE * PROP_SCALE * (1.0 if is_facing else randf_range(0.8, 1.25)))
	prop.position = _track.at(s, x, _lift(x, s) - 0.3) - origin


func _roll(weights: Dictionary) -> MeshFactory.Prop:
	var total := 0.0
	for weight: float in weights.values():
		total += weight
	var roll := randf() * total
	for kind: MeshFactory.Prop in weights:
		roll -= weights[kind]
		if roll <= 0.0:
			return kind
	return weights.keys()[0]
