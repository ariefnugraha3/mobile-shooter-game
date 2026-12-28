class_name Waters
extends Node3D

# water with a bank on each side. the boat stays in the middle and the world slides past it:
# new banks are laid beyond the fog and picked up again behind the camera

signal arrived

# two waves of the shimmer in psx_surface.gdshader, so that chunks join without an edge
const CHUNK_LENGTH := TAU * 2.0 / 1.3
const CHUNK_COUNT := 13
const ROWS := 3
const AHEAD := 100.0
# water over which one place turns into the next
const BORDER := 30.0
# where the picture is, seen from the boat
const VIEW_AHEAD := 14.0
const CRUISE := 15.0
const PUSH := 14.0
# columns: share of the way to the bank, then units behind it
const WET := [-1.0, -0.72, -0.44, -0.15, 0.15, 0.44, 0.72, 1.0]
const DRY := [2.2, 8.0, 20.0, 46.0]
const SLOTS := ["near", "near", "far", "far", "wet"]
const PROP_SCALE := 2.1
const FOAM := 40
# these face the boat, everything else is turned at random
const FACING := [MeshFactory.Prop.COTTAGE, MeshFactory.Prop.CABIN, MeshFactory.Prop.WINDMILL, MeshFactory.Prop.TRAWLER, MeshFactory.Prop.RUIN]

# distance travelled
var distance := 0.0
var speed := 0.0

var _chunks: Array[Chunk] = []
var _next := 0
var _front := 0.0
# where each place starts, in distance travelled
var _legs: Array[Dictionary] = []
var _here := 0
var _left_at := 0.0
var _noise := FastNoiseLite.new()
var _ridge_paint := StandardMaterial3D.new()
var _air := CPUParticles3D.new()
var _foam := MultiMeshInstance3D.new()
var _foam_spots: Array[Vector2] = []
var _stream := 0.0

@onready var _sun: DirectionalLight3D = %Sun
@onready var _environment: Environment = (%WorldEnvironment as WorldEnvironment).environment


class Chunk extends Node3D:
	var from := 0.0
	var ground := MeshInstance3D.new()
	var props: Array[MeshInstance3D] = []


func build(at: int) -> void:
	_noise.seed = 1994
	_noise.frequency = 0.06
	for entry in WaterPlaces.ALL:
		for weights: Dictionary in [entry.near, entry.far, entry.wet]:
			for kind: MeshFactory.Prop in weights:
				MeshFactory.prop(kind)
	for i in CHUNK_COUNT:
		var chunk := Chunk.new()
		chunk.ground.material_override = MaterialFactory.lit()
		chunk.add_child(chunk.ground)
		for slot in SLOTS:
			var prop := MeshInstance3D.new()
			prop.material_override = MaterialFactory.lit()
			chunk.add_child(prop)
			chunk.props.append(prop)
		add_child(chunk)
		_chunks.append(chunk)
	_build_ridge()
	_build_air()
	_build_foam()
	_here = at
	_legs = [{"place": at, "start": -INF}]
	_front = AHEAD - CHUNK_LENGTH * CHUNK_COUNT
	for i in CHUNK_COUNT:
		_lay()
	step(0.0)


# haste is how much faster than cruising, when under way
func step(delta: float, haste := 0.0) -> void:
	speed = move_toward(speed, CRUISE * (1.0 + haste) if is_under_way() else 0.0, delta * PUSH)
	distance += speed * delta
	_stream = fposmod(_stream + delta * 0.5, 1000.0)
	if _front < distance + AHEAD - CHUNK_LENGTH:
		_lay()
	for chunk in _chunks:
		chunk.position.z = distance - chunk.from
	var mix := mix_at(distance + VIEW_AHEAD)
	if mix[2] >= 0.5 and _here != mix[1]:
		_here = mix[1]
		arrived.emit()
	_set_mood(mix)
	_drift_foam()


# the next place starts where nothing is laid yet, beyond the fog
func travel() -> void:
	var last: Dictionary = _legs.back()
	_left_at = distance
	_legs.append({
		"place": (last.place + 1) % WaterPlaces.ALL.size(),
		"start": maxf(_front, last.start + BORDER),
	})
	if _legs.size() > 4:
		_legs.pop_front()


func is_under_way() -> bool:
	return distance < _legs.back().start + BORDER - VIEW_AHEAD * 0.5


# there, and lying still
func is_moored() -> bool:
	return not is_under_way() and speed <= 0.0


# how much of the way to the next place is behind the boat
func leg_progress() -> float:
	return clampf(inverse_lerp(_left_at, _legs.back().start + BORDER - VIEW_AHEAD * 0.5, distance), 0.0, 1.0) if is_under_way() else 1.0


# where the boat lies or is on its way to
func place() -> int:
	return _legs.back().place


func place_name() -> String:
	return WaterPlaces.ALL[_here].name


# from the middle to the bank, z is measured from the boat
func half_width(z: float) -> float:
	return _half_at(distance - z)


func set_frozen(frozen: bool) -> void:
	_air.speed_scale = 0.0 if frozen else 1.0


# [place behind, place ahead, how far the change has come]
func mix_at(s: float) -> Array:
	for i in range(_legs.size() - 1, 0, -1):
		if s >= _legs[i].start:
			return [_legs[i - 1].place, _legs[i].place, minf((s - _legs[i].start) / BORDER, 1.0)]
	return [_legs[0].place, _legs[0].place, 1.0]


func _half_at(s: float) -> float:
	var mix := mix_at(s)
	return lerpf(WaterPlaces.ALL[mix[0]].half, WaterPlaces.ALL[mix[1]].half, smoothstep(0.0, 1.0, mix[2]))


func _mood(mix: Array, key: String) -> Color:
	return WaterPlaces.ALL[mix[0]][key].lerp(WaterPlaces.ALL[mix[1]][key], smoothstep(0.0, 1.0, mix[2]))


func _set_mood(mix: Array) -> void:
	var sky := _mood(mix, "sky")
	_environment.background_color = sky
	_environment.fog_light_color = sky
	_environment.ambient_light_color = _mood(mix, "ambient")
	_sun.light_color = _mood(mix, "sun")
	_ridge_paint.albedo_color = _mood(mix, "ridge")
	var here: Dictionary = WaterPlaces.ALL[mix[1] if mix[2] > 0.5 else mix[0]]
	var air_on: bool = here.has("air") and absf(mix[2] - 0.5) > 0.3
	_air.emitting = air_on
	_air.visible = air_on
	if air_on:
		_air.color = here.air


func _lay() -> void:
	var chunk := _chunks[_next]
	_next = (_next + 1) % CHUNK_COUNT
	chunk.from = _front
	_front += CHUNK_LENGTH
	chunk.ground.mesh = _shape(chunk.from)
	for k in SLOTS.size():
		_plant(chunk.props[k], SLOTS[k], 1.0 if k % 2 else -1.0, chunk.from)


func _shape(from: float) -> ArrayMesh:
	var st := MeshFactory.begin()
	var length := CHUNK_LENGTH / ROWS
	var near := _row(from, from)
	for r in ROWS:
		var s := from + r * length
		var far := _row(s + length, from)
		for i in near.size() - 1:
			var inside := (near[i] + far[i + 1]) * 0.5 + Vector3.DOWN * 5.0
			for half in 2:
				var color := _paint(i, s + half * length * 0.5)
				if half == 0:
					MeshFactory.tri(st, near[i], near[i + 1], far[i + 1], color, inside)
				else:
					MeshFactory.tri(st, near[i], far[i + 1], far[i], color, inside)
		near = far
	return st.commit()


func _row(s: float, from: float) -> Array[Vector3]:
	var half := _half_at(s)
	var points: Array[Vector3] = []
	for i in range(DRY.size() - 1, -1, -1):
		points.append(Vector3(-_bank(s, half, -1.0) - DRY[i], _lift(-1.0, i, s), from - s))
	for share: float in WET:
		points.append(Vector3(share * (_bank(s, half, signf(share)) if absf(share) == 1.0 else half), 0.0, from - s))
	for i in DRY.size():
		points.append(Vector3(_bank(s, half, 1.0) + DRY[i], _lift(1.0, i, s), from - s))
	return points


# the bank is not a straight line
func _bank(s: float, half: float, side: float) -> float:
	return half + _noise.get_noise_2d(side * 90.0, s * 1.6) * 1.8 + 0.4


func _lift(side: float, step_out: int, s: float) -> float:
	if step_out == 0:
		return 0.45
	var mix := mix_at(s)
	var rise := lerpf(WaterPlaces.ALL[mix[0]].rise, WaterPlaces.ALL[mix[1]].rise, smoothstep(0.0, 1.0, mix[2]))
	var bump := _noise.get_noise_2d(side * step_out * 31.0, s * 1.3) * 0.7 + 0.75
	return 0.6 + rise * bump * [0.0, 0.16, 0.5, 1.0][step_out]


func _paint(column: int, s: float) -> Color:
	var mix := mix_at(s)
	var out := maxi(DRY.size() - 1 - column, column - DRY.size() - WET.size() + 1)
	var key := "water" if out < 0 else ("shore" if out == 0 else "ground")
	var n := _noise.get_noise_2d(column * 23.0, s * 2.7)
	# breaks up in patches instead of fading evenly
	var weight := smoothstep(0.0, 1.0, mix[2] * 1.6 - 0.3 + clampf(n * 0.5, -0.3, 0.3))
	var color: Color = WaterPlaces.ALL[mix[0]][key].lerp(WaterPlaces.ALL[mix[1]][key], weight).darkened(0.06 + n * (0.035 if out < 0 else 0.16))
	color.a = 0.0 if out < 0 else 1.0
	return color


func _plant(prop: MeshInstance3D, slot: String, side: float, from: float) -> void:
	var s := from + randf() * CHUNK_LENGTH
	var mix := mix_at(s)
	var place: Dictionary = WaterPlaces.ALL[mix[1] if randf() < smoothstep(0.0, 1.0, mix[2]) else mix[0]]
	prop.visible = randf() < place[slot + "_fill"]
	if not prop.visible:
		return
	var kind := roll(place[slot]) as MeshFactory.Prop
	var half := _half_at(s)
	var x := _bank(s, half, side)
	var y := -0.05
	match slot:
		"near":
			x += randf_range(2.4, 6.0)
			y = 0.45
		"far":
			var out := randf_range(9.0, 24.0)
			x += out
			y = lerpf(_lift(side, 1, s), _lift(side, 2, s), clampf((out - 8.0) / 12.0, 0.0, 1.0)) - 0.2
		"wet":
			if randf() < 0.5:
				side = -side
			x = half - randf_range(0.2, 1.6)
			if place.has("open"):
				x = randf_range(13.0, 34.0)
	var is_facing := kind in FACING
	prop.mesh = MeshFactory.prop(kind)
	prop.basis = Basis(Vector3.UP, -side * 0.5 if is_facing else randf() * TAU) \
			* Basis.from_scale(Vector3.ONE * PROP_SCALE * (1.0 if is_facing else randf_range(0.8, 1.25)))
	prop.position = Vector3(x * side, y, from - s)


# one of the keys, the heavier the likelier
static func roll(weights: Dictionary) -> int:
	var total := 0.0
	for weight: float in weights.values():
		total += weight
	var left := randf() * total
	for kind: int in weights:
		left -= weights[kind]
		if left <= 0.0:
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
				var x := (k - 12) * 11.0
				var peak := 9.0 + _noise.get_noise_2d(x * 1.1 + layer * 70.0, layer * 40.0) * 26.0 - layer * 4.0
				points.append(Vector3(x, -3.0, z))
				points.append(Vector3(x, maxf(peak, 1.5), z))
			MeshFactory.tri(st, points[0], points[1], points[3], tone, points[0] + Vector3.FORWARD * 9.0)
			MeshFactory.tri(st, points[0], points[3], points[2], tone, points[0] + Vector3.FORWARD * 9.0)
	var ridge := MeshInstance3D.new()
	ridge.mesh = st.commit()
	_ridge_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ridge_paint.vertex_color_use_as_albedo = true
	_ridge_paint.disable_fog = true
	ridge.material_override = _ridge_paint
	add_child(ridge)


# snow or fireflies, away from the boat so that they never cover the float
func _build_air() -> void:
	_air.emitting = false
	_air.visible = false
	_air.amount = maxi(8, roundi(50 * GraphicsQuality.active_particle_scale()))
	_air.lifetime = 5.0
	_air.preprocess = 0.0 if GraphicsQuality.active_particle_scale() <= 0.6 else 3.0
	_air.mesh = MeshFactory.cube(0.14)
	_air.material_override = MaterialFactory.unshaded_vertex()
	_air.position = Vector3(0, 7.0, -26.0)
	_air.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_air.emission_box_extents = Vector3(18.0, 7.0, 12.0)
	_air.direction = Vector3(-0.5, -1.0, 0)
	_air.spread = 40.0
	_air.initial_velocity_min = 0.6
	_air.initial_velocity_max = 1.6
	_air.gravity = Vector3.ZERO
	add_child(_air)


# streaks on the water, they show how fast the boat goes
func _build_foam() -> void:
	_foam.multimesh = MultiMesh.new()
	_foam.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_foam.multimesh.mesh = MeshFactory.cube(1.0)
	_foam.multimesh.instance_count = FOAM
	_foam.material_override = MaterialFactory.unshaded(Color("8ea6a8"))
	add_child(_foam)
	for i in FOAM:
		_foam_spots.append(Vector2(randf_range(-1.0, 1.0), randf() * 70.0))


func _drift_foam() -> void:
	for i in FOAM:
		var spot := _foam_spots[i]
		var z := fposmod(spot.y + distance + _stream * 0.6, 70.0) - 60.0
		var size := Vector3(0.05, 0.02, 0.5 + 0.1 * (i % 5) + speed * 0.06)
		_foam.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(size), Vector3(spot.x * minf(half_width(z) - 1.0, 18.0), 0.03, z)))
