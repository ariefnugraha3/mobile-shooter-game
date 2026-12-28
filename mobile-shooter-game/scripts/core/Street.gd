class_name Street
extends Node3D

# what lies behind a stage that drives from stop to stop. it stands still while the stage is parked
# and rolls by to the left when it moves, new ground is laid beyond the right edge.
# every game brings its own places. an entry needs what BoxerPlaces has

signal arrived

const CHUNK_WIDTH := 4.0
const CHUNK_COUNT := 16
const REACH := CHUNK_WIDTH * CHUNK_COUNT * 0.5
# over which one place turns into the next
const BORDER := 26.0
const CRUISE := 15.0
const PUSH := 9.0
const GROUND_Y := -1.6
const SEA_FROM := -11.0
const COLUMNS := 2
const SLOTS := [["near", -8.2, -6.2], ["far", -17.0, -13.5], ["far", -26.0, -18.0]]
const PROP_SCALE := 1.7
const FACING := [
	MeshFactory.Prop.COTTAGE, MeshFactory.Prop.CABIN, MeshFactory.Prop.TOWER, MeshFactory.Prop.SHOP, MeshFactory.Prop.SIGNPOST,
	MeshFactory.Prop.CONTAINERS, MeshFactory.Prop.TRAWLER, MeshFactory.Prop.WINDMILL, MeshFactory.Prop.LAMP,
]
const WATER := Color("35626f")

var places: Array[Dictionary] = []
# where the ground is cut, from near to far. -11 is the shore
var rows_z: Array[float] = [-2.0, -4.2, -7.0, -11.0, -11.4, -18.0, -27.0, -38.0]
var distance := 0.0
var speed := 0.0

var _chunks: Array[Chunk] = []
var _next := 0
var _front := 0.0
var _legs: Array[Dictionary] = []
var _here := 0
var _noise := FastNoiseLite.new()
var _ridge := MeshInstance3D.new()
var _ridge_paint := StandardMaterial3D.new()
var _air := CPUParticles3D.new()
var _last_step_dist := NAN
var _last_mood_settled := false

@onready var _sun: DirectionalLight3D = %Sun
@onready var _environment: Environment = (%WorldEnvironment as WorldEnvironment).environment


class Chunk extends Node3D:
	var from := 0.0
	var ground := MeshInstance3D.new()
	var props: Array[MeshInstance3D] = []


func build(place: int) -> void:
	_noise.seed = 1994
	_noise.frequency = 0.08
	for entry in places:
		for weights: Dictionary in [entry.near, entry.far]:
			for kind: int in weights:
				_mesh(kind)
	for i in CHUNK_COUNT:
		var chunk := Chunk.new()
		chunk.ground.material_override = MaterialFactory.lit()
		chunk.add_child(chunk.ground)
		for k in SLOTS.size():
			var prop := MeshInstance3D.new()
			prop.material_override = MaterialFactory.lit()
			chunk.add_child(prop)
			chunk.props.append(prop)
		_furnish(chunk, i)
		add_child(chunk)
		_chunks.append(chunk)
	_build_ridge()
	_build_air()
	_here = place
	_legs = [{"place": place, "start": -INF}]
	_front = -REACH
	for i in CHUNK_COUNT:
		_lay()
	step(0.0)


func step(delta: float) -> void:
	speed = _pace(delta)
	distance += speed * delta
	if _front < distance + REACH - CHUNK_WIDTH:
		_lay()
	if distance == _last_step_dist and _last_mood_settled:
		return
	_last_step_dist = distance
	for chunk in _chunks:
		chunk.position.x = chunk.from - distance
	var mix := mix_at(distance)
	if mix[2] >= 0.5 and _here != mix[1]:
		_here = mix[1]
		arrived.emit()
	_set_mood(mix)
	_last_mood_settled = mix[2] >= 1.0 and speed == 0.0


# rolls out so that it stands still where the change is over
func _pace(delta: float) -> float:
	var left: float = _legs.back().start + BORDER - distance
	return move_toward(speed, minf(CRUISE, sqrt(2.0 * PUSH * left) + 0.4) if left > 0.0 else 0.0, delta * PUSH * 1.5)


func travel() -> void:
	var last: Dictionary = _legs.back()
	_add_leg((last.place + 1) % places.size(), maxf(_front, last.start + BORDER))


# a bit further along in the same place
func move_on(by: float) -> void:
	_add_leg(_legs.back().place, distance + by - BORDER)


func is_parked() -> bool:
	return distance >= stop() and speed < 0.1


# where it comes to rest
func stop() -> float:
	return _legs.back().start + BORDER


func place() -> int:
	return _here


func place_name() -> String:
	return places[_here].name


func set_frozen(frozen: bool) -> void:
	_air.speed_scale = 0.0 if frozen else 1.0


# [place behind, place ahead, how far the change has come]
func mix_at(s: float) -> Array:
	for i in range(_legs.size() - 1, 0, -1):
		if s >= _legs[i].start:
			return [_legs[i - 1].place, _legs[i].place, minf((s - _legs[i].start) / BORDER, 1.0)]
	return [_legs[0].place, _legs[0].place, 1.0]


# what a game adds to each piece of the street, and how that looks once the piece was laid
func _furnish(_chunk: Chunk, _number: int) -> void:
	pass


func _dress(_chunk: Chunk, _place: Dictionary) -> void:
	pass


func _mesh(kind: int) -> ArrayMesh:
	return MeshFactory.prop(kind)


func _add_leg(to: int, from: float) -> void:
	_last_mood_settled = false
	_legs.append({"place": to, "start": from})
	if _legs.size() > 4:
		_legs.pop_front()


func _mood(mix: Array, key: String) -> Color:
	return places[mix[0]][key].lerp(places[mix[1]][key], smoothstep(0.0, 1.0, mix[2]))


func _set_mood(mix: Array) -> void:
	var sky := _mood(mix, "sky")
	_environment.background_color = sky
	_environment.fog_light_color = sky
	_environment.ambient_light_color = _mood(mix, "ambient")
	_sun.light_color = _mood(mix, "sun")
	_ridge_paint.albedo_color = _mood(mix, "ridge")
	var here: Dictionary = places[mix[1] if mix[2] > 0.5 else mix[0]]
	var air_on: bool = here.has("air") and absf(mix[2] - 0.5) > 0.3
	_air.emitting = air_on
	_air.visible = air_on


func _lay() -> void:
	var chunk := _chunks[_next]
	_next = (_next + 1) % CHUNK_COUNT
	chunk.from = _front
	_front += CHUNK_WIDTH
	chunk.ground.mesh = _shape(chunk.from)
	for k in SLOTS.size():
		_plant(chunk.props[k], SLOTS[k], chunk.from)
	var mix := mix_at(chunk.from)
	_dress(chunk, places[mix[1] if mix[2] > 0.5 else mix[0]])


func _shape(from: float) -> ArrayMesh:
	var st := MeshFactory.begin()
	var width := CHUNK_WIDTH / COLUMNS
	var rcount := rows_z.size() - 1
	for i in COLUMNS:
		var x0 := i * width
		var x1 := (i + 1) * width
		var s := from + x0
		var s1 := from + x1
		for r in rcount:
			var z0: float = rows_z[r]
			var z1: float = rows_z[r + 1]
			var p0 := Vector3(x0, _lift(s, z0), z0)
			var p1 := Vector3(x1, _lift(s1, z0), z0)
			var p2 := Vector3(x1, _lift(s1, z1), z1)
			var p3 := Vector3(x0, _lift(s, z1), z1)
			var inside := (p0 + p2) * 0.5 + Vector3.DOWN * 4.0
			var zm := (z0 + z1) * 0.5
			MeshFactory.tri(st, p0, p1, p2, _paint(s, zm), inside)
			MeshFactory.tri(st, p0, p2, p3, _paint(s + width * 0.5, zm + 1.0), inside)
	return st.commit()


func _sea(s: float) -> float:
	var mix := mix_at(s)
	return lerpf(float(places[mix[0]].has("sea")), float(places[mix[1]].has("sea")), smoothstep(0.0, 1.0, mix[2]))


func _lift(s: float, z: float) -> float:
	if z >= SEA_FROM:
		return GROUND_Y
	var mix := mix_at(s)
	var rise := lerpf(places[mix[0]].rise, places[mix[1]].rise, smoothstep(0.0, 1.0, mix[2]))
	return GROUND_Y - _sea(s) * 0.9 + rise * (_noise.get_noise_2d(s, z) * 0.8 + 0.6) * smoothstep(SEA_FROM, -34.0, z)


func _paint(s: float, z: float) -> Color:
	var mix := mix_at(s)
	var n := _noise.get_noise_2d(s * 2.3, z * 2.3)
	# breaks up in patches instead of fading evenly
	var weight := smoothstep(0.0, 1.0, mix[2] * 1.6 - 0.3 + clampf(n * 0.5, -0.3, 0.3))
	if z < SEA_FROM and _sea(s) > 0.5:
		return Color(WATER.darkened(0.06 + n * 0.06), 0.0)
	var key := "road" if z > -5.6 else "ground"
	return places[mix[0]][key].lerp(places[mix[1]][key], weight).darkened(0.08 + n * 0.16)


func _plant(prop: MeshInstance3D, slot: Array, from: float) -> void:
	var s := from + randf() * CHUNK_WIDTH
	var mix := mix_at(s)
	var entry: Dictionary = places[mix[1] if randf() < smoothstep(0.0, 1.0, mix[2]) else mix[0]]
	var z := randf_range(slot[1], slot[2])
	var is_wet := z < SEA_FROM and _sea(s) > 0.5
	prop.visible = randf() < entry[slot[0] + "_fill"] and (slot[0] == "near" or is_wet == entry.has("sea")) and (_sea(s) in [0.0, 1.0] or z > SEA_FROM)
	if not prop.visible:
		return
	var kind := _roll(entry[slot[0]])
	var is_facing := kind in FACING
	prop.mesh = _mesh(kind)
	prop.basis = Basis(Vector3.UP, 0.0 if is_facing else randf() * TAU) \
			* Basis.from_scale(Vector3.ONE * PROP_SCALE * (1.0 if is_facing else randf_range(0.8, 1.25)))
	prop.position = Vector3(s - from, _lift(s, z) - 0.05, z)


func _roll(weights: Dictionary) -> int:
	var total := 0.0
	for weight: float in weights.values():
		total += weight
	var roll := randf() * total
	for kind: int in weights:
		roll -= weights[kind]
		if roll <= 0.0:
			return kind
	return weights.keys()[0]


func _build_ridge() -> void:
	var st := MeshFactory.begin()
	for layer in 2:
		var z := -62.0 + layer * 4.0
		var tone := Color.WHITE if layer else Color(1.12, 1.12, 1.12)
		for i in 20:
			var points: Array[Vector3] = []
			for k: int in [i, i + 1]:
				var x := (k - 10) * 4.0
				var peak := 4.0 + _noise.get_noise_2d(x * 1.6 + layer * 70.0, layer * 40.0) * 9.0 - layer * 1.6
				points.append(Vector3(x, GROUND_Y - 6.0, z))
				points.append(Vector3(x, GROUND_Y + maxf(peak, 1.0), z))
			MeshFactory.tri(st, points[0], points[1], points[3], tone, points[0] + Vector3.FORWARD * 9.0)
			MeshFactory.tri(st, points[0], points[3], points[2], tone, points[0] + Vector3.FORWARD * 9.0)
	_ridge.mesh = st.commit()
	_ridge_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ridge_paint.vertex_color_use_as_albedo = true
	_ridge_paint.disable_fog = true
	_ridge.material_override = _ridge_paint
	add_child(_ridge)


# stays outside, behind the guests
func _build_air() -> void:
	_air.emitting = false
	_air.visible = false
	_air.amount = maxi(8, roundi(50 * GraphicsQuality.active_particle_scale()))
	_air.lifetime = 4.0
	_air.preprocess = 0.0 if GraphicsQuality.active_particle_scale() <= 0.6 else 3.0
	_air.mesh = MeshFactory.cube(0.1)
	_air.material_override = MaterialFactory.unshaded_vertex()
	_air.color = Color("dfe6ee")
	_air.position = Vector3(0, 5.0, -9.0)
	_air.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_air.emission_box_extents = Vector3(9.0, 3.0, 4.0)
	_air.direction = Vector3(-0.4, -1.0, 0)
	_air.initial_velocity_min = 1.2
	_air.initial_velocity_max = 2.2
	_air.gravity = Vector3.ZERO
	add_child(_air)
