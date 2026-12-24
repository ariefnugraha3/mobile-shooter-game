class_name CastleField
extends Node3D

# the ground the castle rolls over. it stands still at z = 0 and the field comes towards the
# camera, laid one row a step beyond the upper edge of the picture

signal arrived

const ROWS := 4
# one wave of the shimmer in psx_surface, or the water shows seams
const CHUNK_LENGTH := TAU / 1.3
const ROW := CHUNK_LENGTH / ROWS
const CHUNK_COUNT := 13
const BEHIND := 12.0
# over which one place turns into the next
const BORDER := 20.0
const COLUMNS := [-20.0, -14.0, -10.5, -8.2, -6.6, -5.4, -3.6, -1.8, 0.0, 1.8, 3.6, 5.4, 6.6, 7.0, 8.2, 10.5, 14.0, 20.0]
const TRODDEN := 5.5
const SHORE := 6.8
const SEA_DEPTH := 0.8
const SLOTS := 10
const NEAR_SLOTS := 4
const CRUISE := 13.0
const GRIP := 7.0
const FACING := [MeshFactory.Prop.COTTAGE, MeshFactory.Prop.CABIN, MeshFactory.Prop.WINDMILL, MeshFactory.Prop.TRAWLER, MeshFactory.Prop.RUIN]

# how far the castle has come, and where it is going to stop
var distance := 0.0
var speed := 0.0

var _stop := 0.0
var _front := 0.0
var _legs: Array[Dictionary] = []
var _here := 0
var _chunks: Array[Chunk] = []
var _next := 0
var _row := 0
var _st: SurfaceTool
var _noise := FastNoiseLite.new()

@onready var _sun: DirectionalLight3D = %Sun
@onready var _environment: Environment = (%WorldEnvironment as WorldEnvironment).environment


class Chunk extends Node3D:
	var from := 0.0
	var ground := MeshInstance3D.new()
	var props: Array[MeshInstance3D] = []


func build(place_index: int) -> void:
	_noise.seed = 1944
	_noise.frequency = 0.13
	for place in CastlePlaces.ALL:
		for weights: Dictionary in [place.near, place.far, place.get("wet", {})]:
			for kind: MeshFactory.Prop in weights:
				MeshFactory.prop(kind)
	_here = place_index
	_legs = [{"place": place_index, "start": -INF}]
	_front = -BEHIND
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
		for k in ROWS + 1:
			_work()
	step(0.0)


func step(delta: float) -> void:
	var left := _stop - distance
	var wanted := minf(CRUISE, sqrt(maxf(left, 0.0) * GRIP * 1.6))
	speed = move_toward(speed, wanted, GRIP * delta)
	if left < 0.02:
		speed = 0.0
		distance = maxf(distance, _stop) if left <= 0.0 else _stop
	distance += minf(speed * delta, maxf(left, 0.0))
	if _row > 0 or distance - _chunks[_next].from > CHUNK_LENGTH + BEHIND:
		_work()
	for chunk in _chunks:
		chunk.position.z = distance - chunk.from
	_set_mood()


# on to the next place, which begins beyond the ground already laid
func travel() -> void:
	var last: Dictionary = _legs.back()
	_legs.append({
		"place": (last.place + 1) % CastlePlaces.ALL.size(),
		"start": maxf(_front + (CHUNK_LENGTH if _row > 0 else 0.0), last.start + BORDER),
	})
	if _legs.size() > 3:
		_legs.pop_front()
	_stop = _legs.back().start + BORDER * 0.6


# a bit further in the same place
func move_on(by: float) -> void:
	_stop = distance + by


func is_parked() -> bool:
	return speed == 0.0 and _stop - distance < 0.02


func place() -> int:
	return _here


func place_name() -> String:
	return CastlePlaces.ALL[_here].name


# [place behind, place ahead, how far the change has come], measured along the way
func mix_at(s: float) -> Array:
	for i in range(_legs.size() - 1, 0, -1):
		if s >= _legs[i].start:
			return [_legs[i - 1].place, _legs[i].place, minf((s - _legs[i].start) / BORDER, 1.0)]
	return [_legs[0].place, _legs[0].place, 1.0]


# four rows of ground, then the props and the new place in the queue
func _work() -> void:
	var chunk := _chunks[_next]
	if _row == 0:
		_st = MeshFactory.begin()
	if _row < ROWS:
		_lay_row(_front, _front + _row * ROW)
		_row += 1
		return
	chunk.from = _front
	chunk.ground.mesh = _st.commit()
	chunk.position.z = distance - chunk.from
	var spots: Array[Dictionary] = []
	for i in SLOTS:
		_plant(chunk.props[i], i < NEAR_SLOTS, spots)
	_front += CHUNK_LENGTH
	_next = (_next + 1) % CHUNK_COUNT
	_row = 0


func _lay_row(origin: float, s: float) -> void:
	var mix := mix_at(s + ROW * 0.5)
	var seas := [_sea(s), _sea(s + ROW)]
	for i in COLUMNS.size() - 1:
		var corners: Array[Vector3] = []
		for corner: Vector2 in [Vector2(COLUMNS[i], s), Vector2(COLUMNS[i + 1], s), Vector2(COLUMNS[i + 1], s + ROW), Vector2(COLUMNS[i], s + ROW)]:
			corners.append(Vector3(corner.x, _lift(corner.x, corner.y, seas[int(corner.y > s)]), origin - corner.y))
		var turn := (int(s * 7.0) + i) % 2
		for half: Array in [[0, 1, 2], [0, 2, 3]] if turn else [[1, 2, 3], [1, 3, 0]]:
			var middle := (corners[half[0]] + corners[half[1]] + corners[half[2]]) / 3.0
			MeshFactory.tri(_st, corners[half[0]], corners[half[1]], corners[half[2]],
					_paint(middle.x, origin - middle.z, mix, seas[0] > 0.5), middle + Vector3.DOWN)


func _sea(s: float) -> float:
	var mix := mix_at(s)
	return lerpf(float(CastlePlaces.ALL[mix[0]].has("sea")), float(CastlePlaces.ALL[mix[1]].has("sea")), smoothstep(0.0, 1.0, mix[2]))


func _lift(x: float, s: float, sea: float) -> float:
	var mix := mix_at(s)
	var rise := lerpf(CastlePlaces.ALL[mix[0]].rise, CastlePlaces.ALL[mix[1]].rise, smoothstep(0.0, 1.0, mix[2]))
	var bump := maxf(_noise.get_noise_2d(x, s) + 0.25, 0.0) * smoothstep(TRODDEN + 0.5, 11.0, absf(x)) * rise
	return lerpf(bump, -SEA_DEPTH, sea) if x > SHORE else bump


func _paint(x: float, s: float, mix: Array, is_sea: bool) -> Color:
	if x > SHORE and is_sea:
		return Color(CastlePlaces.WATER.darkened(0.05 + _noise.get_noise_2d(x * 1.7, s * 1.7) * 0.05), 0.0)
	var n := _noise.get_noise_2d(x * 1.7, s * 1.7)
	# breaks up in patches instead of fading evenly
	var weight := smoothstep(0.0, 1.0, mix[2] * 1.6 - 0.3 + clampf(n * 0.5, -0.3, 0.3))
	var from: Dictionary = CastlePlaces.ALL[mix[0]]
	var to: Dictionary = CastlePlaces.ALL[mix[1]]
	var trodden := smoothstep(TRODDEN + 1.0, TRODDEN - 1.6, absf(x) + n * 2.4)
	var color: Color = from.ground.lerp(from.road, trodden).lerp(to.ground.lerp(to.road, trodden), weight)
	return color.darkened(0.06 + n * 0.16)


func _plant(prop: MeshInstance3D, is_near: bool, spots: Array[Dictionary]) -> void:
	prop.visible = false
	for i in 4:
		var s := _front + randf() * CHUNK_LENGTH
		var x := randf_range(-15.0, 15.0) if not is_near else (randf_range(6.0, 9.0) * (1.0 if randf() < 0.5 else -1.0))
		var mix := mix_at(s)
		var entry: Dictionary = CastlePlaces.ALL[mix[1] if randf() < smoothstep(0.0, 1.0, mix[2]) else mix[0]]
		var sea := _sea(s)
		var is_wet := x > SHORE and sea > 0.5
		var weights: Dictionary = entry.get("wet", {}) if is_wet else (entry.near if is_near else entry.far)
		if weights.is_empty() or randf() > (entry.near_fill if is_near else entry.far_fill) or (is_wet and sea < 1.0):
			continue
		var kind := _roll(weights)
		var box := MeshFactory.prop(kind).get_aabb()
		var wide := maxf(box.size.x, box.size.z) * 0.5
		if absf(x) < TRODDEN + 0.4 + wide or (sea > 0.0 and absf(x - SHORE) < wide + 0.3):
			continue
		if spots.any(func(other: Dictionary) -> bool: return Vector2(other.x - x, other.s - s).length() < (other.wide + wide) * 0.9):
			continue
		spots.append({"x": x, "s": s, "wide": wide})
		prop.visible = true
		prop.mesh = MeshFactory.prop(kind)
		prop.rotation.y = 0.0 if kind in FACING else randf() * TAU
		prop.position = Vector3(x, (-SEA_DEPTH if is_wet else _lift(x, s, sea)) - 0.04, _front - s)
		return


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


# light follows the ground in the middle of the picture
func _set_mood() -> void:
	var mix := mix_at(distance + 8.0)
	var from: Dictionary = CastlePlaces.ALL[mix[0]]
	var to: Dictionary = CastlePlaces.ALL[mix[1]]
	var weight := smoothstep(0.0, 1.0, mix[2])
	_sun.light_color = from.sun.lerp(to.sun, weight)
	_environment.ambient_light_color = from.ambient.lerp(to.ambient, weight)
	_environment.background_color = from.sky.lerp(to.sky, weight)
	_environment.fog_light_color = _environment.background_color
	if mix[2] >= 0.5 and _here != mix[1]:
		_here = mix[1]
		arrived.emit()
