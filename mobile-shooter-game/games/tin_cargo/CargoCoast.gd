class_name CargoCoast
extends Node3D

# sea and shore around the ship. she lies still in port, and at sea the coast is laid out of sight
# on the right and picked up again on the left

signal arrived

const CHUNK_WIDTH := 6.0
const CHUNK_COUNT := 16
const REACH := CHUNK_WIDTH * CHUNK_COUNT * 0.5
# coast over which one place turns into the next
const BORDER := 44.0
const CRUISE := 18.0
const DRIFT := 0.5
const PUSH := 10.0
const SEA_Y := -1.75
const SHORE_Z := -58.0
const ROWS_Z := [9.0, 0.0, -11.0, -22.0, -34.0, -46.0, SHORE_Z, SHORE_Z - 4.0, -72.0, -86.0, -108.0]
const COLUMNS := 2
const FOAM := 46
# prop slots: afloat, on the quay, behind it
const SLOTS := [["afloat", -40.0, -22.0], ["near", -65.0, -61.0], ["near", -68.0, -63.0], ["far", -82.0, -72.0], ["far", -96.0, -84.0]]
const PROP_SCALE := 3.0
# these face the ship, everything else is turned at random
const FACING := [
	MeshFactory.Prop.COTTAGE, MeshFactory.Prop.CABIN, MeshFactory.Prop.TOWER, MeshFactory.Prop.SHOP,
	MeshFactory.Prop.CONTAINERS, MeshFactory.Prop.HARBOR_CRANE, MeshFactory.Prop.TRAWLER,
]

# distance sailed
var distance := 0.0

var _speed := 0.0
var _chunks: Array[Chunk] = []
var _next := 0
var _front := 0.0
# where each place starts, in distance sailed
var _legs: Array[Dictionary] = []
var _here := 0
var _left_at := 0.0
var _noise := FastNoiseLite.new()
var _ridge := MeshInstance3D.new()
var _ridge_paint := StandardMaterial3D.new()
var _air := CPUParticles3D.new()
var _foam := MultiMeshInstance3D.new()
var _foam_spots: Array[Vector3] = []
var _wash := MeshInstance3D.new()

@onready var _sun: DirectionalLight3D = %Sun
@onready var _environment: Environment = (%WorldEnvironment as WorldEnvironment).environment


class Chunk extends Node3D:
	var from := 0.0
	var ground := MeshInstance3D.new()
	var props: Array[MeshInstance3D] = []


func build(place: int) -> void:
	_noise.seed = 1994
	_noise.frequency = 0.05
	for entry in CargoPlaces.ALL:
		for weights: Dictionary in [entry.near, entry.far, entry.afloat]:
			for kind: MeshFactory.Prop in weights:
				MeshFactory.prop(kind)
	for i in CHUNK_COUNT:
		var chunk := Chunk.new()
		chunk.ground.material_override = MaterialFactory.lit()
		chunk.add_child(chunk.ground)
		for k in SLOTS.size():
			var prop := MeshInstance3D.new()
			prop.material_override = MaterialFactory.lit()
			chunk.add_child(prop)
			chunk.props.append(prop)
		add_child(chunk)
		_chunks.append(chunk)
	_build_ridge()
	_build_air()
	_build_foam()
	_here = place
	_legs = [{"place": place, "start": -INF}]
	_front = -REACH
	for i in CHUNK_COUNT:
		_lay()
	step(0.0)


func step(delta: float) -> void:
	_speed = move_toward(_speed, CRUISE if is_sailing() else DRIFT, delta * PUSH)
	distance += _speed * delta
	if _front < distance + REACH - CHUNK_WIDTH:
		_lay()
	for chunk in _chunks:
		chunk.position.x = chunk.from - distance
	var mix := mix_at(distance)
	if mix[2] >= 0.5 and _here != mix[1]:
		_here = mix[1]
		arrived.emit()
	_set_mood(mix)
	_drift_foam()


# the next place starts where nothing is laid yet, beyond the edge of the picture
func travel() -> void:
	var last: Dictionary = _legs.back()
	_left_at = distance
	_legs.append({
		"place": (last.place + 1) % CargoPlaces.ALL.size(),
		"start": maxf(_front, last.start + BORDER),
	})
	if _legs.size() > 6:
		_legs.pop_front()


func is_sailing() -> bool:
	return distance < _legs.back().start + BORDER


# in port, and slow enough to unload
func is_moored() -> bool:
	return not is_sailing() and _speed < DRIFT + 1.0


# how much of the way to the next port is behind her
func leg_progress() -> float:
	return inverse_lerp(_left_at, _legs.back().start + BORDER, distance) if is_sailing() else 1.0


# the port she lies in or sails to
func place() -> int:
	return _legs.back().place


func place_name() -> String:
	return CargoPlaces.ALL[_here].name


func set_frozen(frozen: bool) -> void:
	_air.speed_scale = 0.0 if frozen else 1.0


# [place behind, place ahead, how far the change has come]
func mix_at(s: float) -> Array:
	for i in range(_legs.size() - 1, 0, -1):
		if s >= _legs[i].start:
			return [_legs[i - 1].place, _legs[i].place, minf((s - _legs[i].start) / BORDER, 1.0)]
	return [_legs[0].place, _legs[0].place, 1.0]


func _mood(mix: Array, key: String) -> Color:
	return CargoPlaces.ALL[mix[0]][key].lerp(CargoPlaces.ALL[mix[1]][key], smoothstep(0.0, 1.0, mix[2]))


func _set_mood(mix: Array) -> void:
	var sky := _mood(mix, "sky")
	_environment.background_color = sky
	_environment.fog_light_color = sky
	_environment.ambient_light_color = _mood(mix, "ambient")
	_sun.light_color = _mood(mix, "sun")
	_ridge_paint.albedo_color = _mood(mix, "ridge")
	var place: Dictionary = CargoPlaces.ALL[mix[1] if mix[2] > 0.5 else mix[0]]
	var air_on: bool = place.has("air") and absf(mix[2] - 0.5) > 0.3
	_air.emitting = air_on
	_air.visible = air_on
	if air_on:
		_air.color = place.air


func _lay() -> void:
	var chunk := _chunks[_next]
	_next = (_next + 1) % CHUNK_COUNT
	chunk.from = _front
	_front += CHUNK_WIDTH
	chunk.ground.mesh = _shape(chunk.from)
	for k in SLOTS.size():
		_plant(chunk.props[k], SLOTS[k], chunk.from)


func _shape(from: float) -> ArrayMesh:
	var st := MeshFactory.begin()
	var width := CHUNK_WIDTH / COLUMNS
	for i in COLUMNS:
		var s := from + i * width
		for r in ROWS_Z.size() - 1:
			var points: Array[Vector3] = []
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var z: float = ROWS_Z[r + corner.y]
				points.append(Vector3((i + corner.x) * width, _lift(s + corner.x * width, z), z))
			var inside := (points[0] + points[2]) * 0.5 + Vector3.DOWN * 4.0
			for half in 2:
				var color := _paint(s + half * width * 0.5, (ROWS_Z[r] + ROWS_Z[r + 1]) * 0.5 + half * 2.0)
				if half == 0:
					MeshFactory.tri(st, points[0], points[1], points[2], color, inside)
				else:
					MeshFactory.tri(st, points[0], points[2], points[3], color, inside)
	return st.commit()


func _lift(s: float, z: float) -> float:
	if z >= SHORE_Z:
		return SEA_Y
	var mix := mix_at(s)
	return SEA_Y + 0.8 + lerpf(_rise(mix[0], s, z), _rise(mix[1], s, z), smoothstep(0.0, 1.0, mix[2]))


func _rise(place: int, s: float, z: float) -> float:
	return CargoPlaces.ALL[place].rise * (_noise.get_noise_2d(s, z) * 0.9 + 0.7) * smoothstep(-64.0, -100.0, z)


func _paint(s: float, z: float) -> Color:
	var mix := mix_at(s)
	var key := "sea" if z > SHORE_Z else ("shore" if z > -72.0 else "ground")
	var n := _noise.get_noise_2d(s * 2.3, z * 2.3)
	# breaks up in patches instead of fading evenly
	var weight := smoothstep(0.0, 1.0, mix[2] * 1.6 - 0.3 + clampf(n * 0.5, -0.3, 0.3))
	var color: Color = CargoPlaces.ALL[mix[0]][key].lerp(CargoPlaces.ALL[mix[1]][key], weight).darkened(0.08 + n * 0.14)
	color.a = 0.0 if key == "sea" else 1.0
	return color


func _plant(prop: MeshInstance3D, slot: Array, from: float) -> void:
	var s := from + randf() * CHUNK_WIDTH
	var mix := mix_at(s)
	var place: Dictionary = CargoPlaces.ALL[mix[1] if randf() < smoothstep(0.0, 1.0, mix[2]) else mix[0]]
	prop.visible = randf() < place[slot[0] + "_fill"]
	if not prop.visible:
		return
	var kind := _roll(place[slot[0]])
	var z := randf_range(slot[1], slot[2])
	var is_facing := kind in FACING
	prop.mesh = MeshFactory.prop(kind)
	prop.basis = Basis(Vector3.UP, 0.0 if is_facing else randf() * TAU) \
			* Basis.from_scale(Vector3.ONE * PROP_SCALE * (1.0 if is_facing else randf_range(0.8, 1.25)))
	prop.position = Vector3(s - from, _lift(s, z) - 0.2, z)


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


# far mountains, they stay put and only change their colour
func _build_ridge() -> void:
	var st := MeshFactory.begin()
	for layer in 2:
		var z := -150.0 + layer * 6.0
		var tone := Color.WHITE if layer else Color(1.12, 1.12, 1.12)
		for i in 24:
			var points: Array[Vector3] = []
			for k: int in [i, i + 1]:
				var x := (k - 12) * 7.0
				var peak := 9.0 + _noise.get_noise_2d(x * 1.3 + layer * 70.0, layer * 40.0) * 24.0 - layer * 4.0
				points.append(Vector3(x, SEA_Y - 2.0, z))
				points.append(Vector3(x, SEA_Y + maxf(peak, 1.5), z))
			MeshFactory.tri(st, points[0], points[1], points[3], tone, points[0] + Vector3.FORWARD * 9.0)
			MeshFactory.tri(st, points[0], points[3], points[2], tone, points[0] + Vector3.FORWARD * 9.0)
	_ridge.mesh = st.commit()
	_ridge_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ridge_paint.vertex_color_use_as_albedo = true
	_ridge_paint.disable_fog = true
	_ridge.material_override = _ridge_paint
	add_child(_ridge)


# weather stays behind the ship, in front of her it would hide the crates
func _build_air() -> void:
	_air.emitting = false
	_air.visible = false
	_air.amount = maxi(8, roundi(60 * GraphicsQuality.active_particle_scale()))
	_air.lifetime = 5.0
	_air.preprocess = 0.0 if GraphicsQuality.active_particle_scale() <= 0.6 else 3.0
	_air.mesh = MeshFactory.cube(0.16)
	_air.material_override = MaterialFactory.unshaded_vertex()
	_air.position = Vector3(0, 9.0, -9.0)
	_air.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_air.emission_box_extents = Vector3(14.0, 10.0, 5.0)
	_air.direction = Vector3(-0.4, -1.0, 0)
	_air.spread = 12.0
	_air.initial_velocity_min = 1.4
	_air.initial_velocity_max = 2.6
	_air.gravity = Vector3.ZERO
	add_child(_air)


# streaks on the water show how fast she goes, the wash along her side where the water starts
func _build_foam() -> void:
	_foam.multimesh = MultiMesh.new()
	_foam.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_foam.multimesh.mesh = MeshFactory.cube(1.0)
	_foam.multimesh.instance_count = FOAM
	_foam.material_override = MaterialFactory.unshaded(Color("a9bcbc"))
	add_child(_foam)
	for i in FOAM:
		_foam_spots.append(Vector3(randf() * REACH * 2.0, SEA_Y, randf_range(2.2, 4.6) if i % 4 == 0 else -randf_range(3.0, 40.0)))
	var st := MeshFactory.begin()
	for i in 14:
		var width := 0.95 if i % 2 else 0.7
		MeshFactory.box(st, Vector3((i - 6.5) * 0.9, SEA_Y, 1.7 + 0.05 * (i % 3)), Vector3(width, 0.1, 0.2), Color("a9bcbc") if i % 3 else Color("8ea6a8"))
	_wash.mesh = st.commit()
	_wash.material_override = MaterialFactory.lit()
	add_child(_wash)


func _drift_foam() -> void:
	var stretch := 0.7 + _speed * 0.09
	for i in FOAM:
		var spot := _foam_spots[i]
		var x := fposmod(spot.x - distance, REACH * 2.0) - REACH
		var size := Vector3(stretch * (0.6 + 0.1 * (i % 7)), 0.03, 0.09 - spot.z * 0.004)
		_foam.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(size), Vector3(x, spot.y, spot.z)))
