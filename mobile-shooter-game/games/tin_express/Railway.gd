class_name Railway
extends Node3D

# lays ground and rails out of sight ahead and picks them up again behind the train

signal arrived

const AHEAD := 150.0
const BEHIND := 34.0
const ROWS := 3
const CHUNK_LENGTH := RailLine.STEP * ROWS
const CHUNK_COUNT := 32
# rails over which one place turns into the next
const BORDER := 90.0
const BED := 1.75
const WALL := 2.5
const COLUMNS := [-50.0, -30.0, -17.0, -9.0, -5.0, -WALL, -BED, BED, WALL, 5.0, 9.0, 17.0, 30.0, 50.0]
const GULF_DEPTH := 7.0
const SEA_DEPTH := 2.6
const SLOTS := 4
const PROP_SCALE := 2.3
const SLEEPERS := 2
# bends tighter than this get boards
const SHARP_BEND := 1.0 / 90.0
const FACING := [
	MeshFactory.Prop.COTTAGE, MeshFactory.Prop.CABIN, MeshFactory.Prop.TOWER, MeshFactory.Prop.SHOP, MeshFactory.Prop.FENCE,
	MeshFactory.Prop.LAMP, MeshFactory.Prop.TRAWLER, MeshFactory.Prop.WINDMILL,
]

# where the stops are, nothing grows on a platform
var stops: Array[float] = []

var _line: RailLine
var _chunks: Array[Chunk] = []
var _next := 0
var _front := 0.0
# where each place starts, in distance travelled
var _legs: Array[Dictionary] = []
var _here := 0
var _noise := FastNoiseLite.new()


class Chunk extends Node3D:
	var ground := MeshInstance3D.new()
	var props: Array[MeshInstance3D] = []


func build() -> void:
	_noise.seed = 1994
	_noise.frequency = 0.09
	for place in ExpressPlaces.ALL:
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


# starts over on a new line. nothing is laid yet, see is_laid()
func reset(line: RailLine, s: float, place: int) -> void:
	_line = line
	_front = floorf(maxf(s - BEHIND, 0.0) / CHUNK_LENGTH) * CHUNK_LENGTH
	_next = 0
	_here = place
	_legs = [{"place": place, "start": -INF}]


func is_laid(s: float) -> bool:
	return _front >= s + AHEAD


func lay_some(count: int) -> void:
	for i in count:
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
		"place": (last.place + 1) % ExpressPlaces.ALL.size(),
		"start": maxf(_front, last.start + BORDER),
	})
	if _legs.size() > 4:
		_legs.pop_front()


func place() -> int:
	return _here


func next_place() -> int:
	return _legs.back().place


func place_name() -> String:
	return ExpressPlaces.ALL[_here].name


# [place behind, place ahead, how far the change has come]
func mix_at(s: float) -> Array:
	for i in range(_legs.size() - 1, 0, -1):
		if s >= _legs[i].start:
			return [_legs[i - 1].place, _legs[i].place, minf((s - _legs[i].start) / BORDER, 1.0)]
	return [_legs[0].place, _legs[0].place, 1.0]


func mood(s: float, key: String) -> Color:
	var mix := mix_at(s)
	return ExpressPlaces.ALL[mix[0]][key].lerp(ExpressPlaces.ALL[mix[1]][key], smoothstep(0.0, 1.0, mix[2]))


# of the brakes, less on icy rails
func grip(s: float) -> float:
	var mix := mix_at(s)
	return lerpf(ExpressPlaces.ALL[mix[0]].get("grip", 1.0), ExpressPlaces.ALL[mix[1]].get("grip", 1.0), mix[2])


func _lay() -> void:
	var chunk := _chunks[_next]
	_next = (_next + 1) % CHUNK_COUNT
	var from := _front
	_front += CHUNK_LENGTH
	chunk.position = _line.at(from)
	chunk.ground.mesh = _shape(from, chunk.position)
	for k in SLOTS:
		_plant(chunk.props[k], k, from + randf() * CHUNK_LENGTH, chunk.position)


func _shape(from: float, origin: Vector3) -> ArrayMesh:
	var st := MeshFactory.begin()
	var near := _row(from, origin)
	for r in ROWS:
		var s := from + r * RailLine.STEP
		var far := _row(s + RailLine.STEP, origin)
		var mix := mix_at(s)
		for i in COLUMNS.size() - 1:
			var color := _paint((COLUMNS[i] + COLUMNS[i + 1]) * 0.5, s, mix)
			var inside := (near[i] + far[i + 1]) * 0.5 + Vector3.DOWN * 4.0
			# walls of the viaduct face outwards
			if absf(near[i].y - near[i + 1].y) > 2.0:
				inside = _line.at(s, 0.0, -3.0) - origin
			MeshFactory.tri(st, near[i], near[i + 1], far[i + 1], color, inside)
			MeshFactory.tri(st, near[i], far[i + 1], far[i], color, inside)
		_lay_rails(st, s, origin)
		if _gulf(mix) > 0.5:
			_fence(st, s, origin)
		near = far
	return st.commit()


func _lay_rails(st: SurfaceTool, s: float, origin: Vector3) -> void:
	var under := _line.at(s, 0.0, -2.0) - origin
	for i in SLEEPERS:
		var at := s + (i + 0.5) * RailLine.STEP / SLEEPERS
		var turned := _line.basis(at)
		var wood := Color("5b4836") if i % 2 else Color("65513d")
		_plank(st, _line.at(at, 0.0, 0.07) - origin, turned, Vector3(2.0, 0.1, 0.36), wood)
	for side: float in [-1.0, 1.0]:
		var x := side * TrainFactory.GAUGE
		var ends := []
		for at: float in [s, s + RailLine.STEP]:
			ends.append([_line.at(at, x - 0.07, TrainFactory.RAIL_TOP) - origin, _line.at(at, x + 0.07, TrainFactory.RAIL_TOP) - origin,
					_line.at(at, x - 0.07, 0.0) - origin, _line.at(at, x + 0.07, 0.0) - origin])
		var steel := Color("a9a69c")
		MeshFactory.tri(st, ends[0][0], ends[0][1], ends[1][1], steel, under)
		MeshFactory.tri(st, ends[0][0], ends[1][1], ends[1][0], steel, under)
		for k in 2:
			var inside := (_line.at(s, x) - origin)
			MeshFactory.tri(st, ends[0][k], ends[1][k], ends[1][k + 2], steel.darkened(0.45), inside)
			MeshFactory.tri(st, ends[0][k], ends[1][k + 2], ends[0][k + 2], steel.darkened(0.45), inside)


# top and the two long sides, the rest is never seen
func _plank(st: SurfaceTool, at: Vector3, turned: Basis, size: Vector3, color: Color) -> void:
	var half := size * 0.5
	var top: Array[Vector3] = []
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		top.append(at + turned * Vector3(corner.x * half.x, half.y, corner.y * half.z))
	MeshFactory.tri(st, top[0], top[1], top[2], color, at)
	MeshFactory.tri(st, top[0], top[2], top[3], color, at)
	var down := Vector3.DOWN * size.y
	MeshFactory.tri(st, top[3], top[2], top[2] + down, color.darkened(0.3), at)
	MeshFactory.tri(st, top[3], top[2] + down, top[3] + down, color.darkened(0.3), at)


func _fence(st: SurfaceTool, s: float, origin: Vector3) -> void:
	for side: float in [-1.0, 1.0]:
		if side > 0.0 and _is_station(s):
			continue
		var x := side * (WALL - 0.12)
		var from := _line.at(s, x, 0.62) - origin
		MeshFactory.box(st, _line.at(s, x, 0.32) - origin, Vector3(0.14, 0.64, 0.14), Color("a08d76"))
		MeshFactory.limb(st, from, _line.at(s + RailLine.STEP, x, 0.62) - origin, 0.12, Color("a08d76"))


func _row(s: float, origin: Vector3) -> Array[Vector3]:
	var points: Array[Vector3] = []
	for x: float in COLUMNS:
		points.append(_line.at(s, x * _narrow(x, s), _lift(x, s)) - origin)
	return points


# the wall of a viaduct is upright, an embankment is not
func _narrow(x: float, s: float) -> float:
	return lerpf(1.0, 0.53, _gulf(mix_at(s))) if absf(x) == 5.0 else 1.0


func _gulf(mix: Array) -> float:
	var weight := smoothstep(0.0, 1.0, mix[2])
	return lerpf(float(ExpressPlaces.ALL[mix[0]].has("gulf")), float(ExpressPlaces.ALL[mix[1]].has("gulf")), weight)


func _lift(x: float, s: float) -> float:
	if absf(x) <= WALL:
		return 0.0 if absf(x) <= BED else -0.12
	var mix := mix_at(s)
	return lerpf(_rise(mix[0], x, s), _rise(mix[1], x, s), smoothstep(0.0, 1.0, mix[2]))


func _rise(place_index: int, x: float, s: float) -> float:
	var entry: Dictionary = ExpressPlaces.ALL[place_index]
	if entry.has("gulf"):
		return -GULF_DEPTH
	if x > 6.0 and entry.has("sea"):
		return -SEA_DEPTH
	var bump := _noise.get_noise_2d(x, s) * 0.8 + 0.6
	return -0.3 + entry.rise * bump * smoothstep(5.0, 50.0, absf(x))


func _paint(x: float, s: float, mix: Array) -> Color:
	var side := absf(x)
	var n := _noise.get_noise_2d(x * 1.7, s * 1.7)
	# breaks up in patches instead of fading evenly
	var weight := smoothstep(0.0, 1.0, mix[2] * 1.6 - 0.3 + clampf(n * 0.5, -0.3, 0.3))
	var from: Dictionary = ExpressPlaces.ALL[mix[0]]
	var to: Dictionary = ExpressPlaces.ALL[mix[1]]
	if side < WALL:
		return from.bed.lerp(to.bed, weight).darkened(0.08 + n * 0.2)
	var color := _ground(from, x).lerp(_ground(to, x), weight)
	color.a = 1.0 if color.a > 0.5 else 0.0
	return color.darkened(0.08 + n * (0.16 if color.a > 0.5 else 0.05))


func _ground(entry: Dictionary, x: float) -> Color:
	var is_wet: bool = entry.has("gulf") and absf(x) > 5.0 or entry.has("sea") and x > 8.0
	return Color(ExpressPlaces.WATER, 0.0) if is_wet else (entry.verge if absf(x) < 6.0 else entry.ground)


func _is_station(s: float) -> bool:
	return stops.any(func(stop: float) -> bool: return s > stop - TrainFactory.PLATFORM_LENGTH - 3.0 and s < stop + 6.0)


func _plant(prop: MeshInstance3D, slot: int, s: float, origin: Vector3) -> void:
	var curve := _line.curve(s)
	if slot == 0:
		prop.visible = absf(curve) > SHARP_BEND and int(s / CHUNK_LENGTH) % 2 == 0
		if prop.visible:
			prop.mesh = TrainFactory.chevron(signf(curve))
			prop.basis = _line.basis(s)
			prop.position = _line.at(s, -signf(curve) * 2.25, -0.1) - origin
		return
	var mix := mix_at(s)
	var entry: Dictionary = ExpressPlaces.ALL[mix[1] if randf() < smoothstep(0.0, 1.0, mix[2]) else mix[0]]
	var is_near := slot == 1
	var side := 1.0 if randf() < 0.5 else -1.0
	var x := side * (randf_range(5.5, 8.0) if is_near else randf_range(12.0, 30.0))
	var is_wet := _paint(x, s, mix).a < 0.5
	# only what floats stands in water, and nothing between two places that disagree about it
	prop.visible = randf() < (entry.near_fill if is_near else entry.far_fill) and is_wet == entry.has("gulf") \
			and not (side > 0.0 and x < 13.0 and _is_station(s))
	if not prop.visible:
		return
	var kind := _roll(entry.near if is_near else entry.far)
	prop.mesh = MeshFactory.prop(kind)
	var is_facing := kind in FACING
	prop.basis = Basis(Vector3.UP, -_line.heading(s) + (0.0 if is_facing else randf() * TAU)) \
			* Basis.from_scale(Vector3.ONE * PROP_SCALE * (1.0 if is_facing else randf_range(0.8, 1.25)))
	prop.position = _line.at(s, x, _lift(x, s) - (0.05 if is_wet else 0.3)) - origin


func _roll(weights: Dictionary) -> MeshFactory.Prop:
	var total := 0.0
	for weight: float in weights.values():
		total += weight
	var left := randf() * total
	for kind: MeshFactory.Prop in weights:
		left -= weights[kind]
		if left <= 0.0:
			return kind
	return weights.keys()[0]
