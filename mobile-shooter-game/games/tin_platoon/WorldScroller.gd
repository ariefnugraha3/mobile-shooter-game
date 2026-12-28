class_name WorldScroller
extends Node3D

signal arrived

const CHUNK_WIDTH := 26
const CHUNK_LENGTH := 10
const CHUNK_COUNT := 5
# ground over which one place turns into the next
const BORDER := 30.0
const SLOTS := 4
const SCATTER := 6
# these face the path or line up with it, everything else is turned at random
const ALIGNED := [
	MeshFactory.Prop.COTTAGE, MeshFactory.Prop.CABIN, MeshFactory.Prop.FENCE, MeshFactory.Prop.RAIL,
	MeshFactory.Prop.TOWER, MeshFactory.Prop.SHOP, MeshFactory.Prop.RUIN, MeshFactory.Prop.ROAD_LINE,
	MeshFactory.Prop.DECK_JOINT, MeshFactory.Prop.TRACKS,
]
# the only ones that may stand in water
const WADING := [
	MeshFactory.Prop.ROCK, MeshFactory.Prop.SNOW_ROCK, MeshFactory.Prop.REEDS, MeshFactory.Prop.DEAD_TREE,
	MeshFactory.Prop.HEDGEHOG, MeshFactory.Prop.BOAT, MeshFactory.Prop.RAIL, MeshFactory.Prop.DECK_JOINT,
	MeshFactory.Prop.LILIES,
]

# where each place starts, measured in ground covered since launch
var _legs: Array[Dictionary] = []
var _travelled := 0.0
var _front := 0.0
var _chunks: Array[Chunk] = []
var _noise := FastNoiseLite.new()
var _tint := FastNoiseLite.new()
var _air := CPUParticles3D.new()
var _air_place := -1
var _here := 0

@onready var _sun: DirectionalLight3D = $"../Sun"
@onready var _environment: Environment = ($"../WorldEnvironment" as WorldEnvironment).environment


class Chunk extends Node3D:
	# ground distance of the edge furthest up the screen
	var far := 0.0
	var ground := MeshInstance3D.new()
	var props: Array[MeshInstance3D] = []
	var patch: TerrainPatch


func build() -> void:
	# built up front, the first tree of a new place must not cost a frame
	for kind: MeshFactory.Prop in MeshFactory.Prop.values():
		MeshFactory.prop(kind)
	_noise.seed = 1944
	_noise.frequency = 0.17
	_tint.seed = 77
	_tint.frequency = 0.4
	_here = randi() % Biomes.ALL.size()
	_legs = [{"place": _here, "start": -INF}]
	_front = -CHUNK_COUNT * 0.5 * CHUNK_LENGTH
	for i in CHUNK_COUNT:
		var chunk := Chunk.new()
		chunk.ground.material_override = MaterialFactory.lit()
		chunk.add_child(chunk.ground)
		for j in SLOTS * 3 + SCATTER:
			var prop := MeshInstance3D.new()
			prop.material_override = MaterialFactory.lit()
			chunk.add_child(prop)
			chunk.props.append(prop)
		add_child(chunk)
		_chunks.append(chunk)
		_lay(chunk)
		chunk.ground.mesh = chunk.patch.build()
		chunk.patch = null
	_build_air()
	step(0.0)


func step(distance: float) -> void:
	_travelled += distance
	for chunk in _chunks:
		if chunk.patch != null:
			var mesh := chunk.patch.build_row()
			if mesh != null:
				chunk.ground.mesh = mesh
				chunk.patch = null
		if _travelled - chunk.far > CHUNK_COUNT * 0.5 * CHUNK_LENGTH:
			_lay(chunk)
		chunk.position.z = _travelled - chunk.far
	_set_mood()


# the next place starts beyond the ground that is already laid, out of sight
func travel() -> void:
	var last: Dictionary = _legs.back()
	_legs.append({
		"place": (last.place + 1) % Biomes.ALL.size(),
		"start": maxf(_front, last.start + BORDER),
	})
	if _legs.size() > 4:
		_legs.pop_front()


func place_name() -> String:
	return Biomes.ALL[_here].name


# how far from the middle units can walk at this depth
func walk_limit(z: float) -> float:
	var mix := _mix(_travelled - z)
	return lerpf(Biomes.ALL[mix[0]].limit, Biomes.ALL[mix[1]].limit, smoothstep(0.0, 1.0, mix[2]))


func is_water(at: Vector3) -> bool:
	return _paint(at.x, _travelled - at.z).a < 0.5


func set_frozen(frozen: bool) -> void:
	_air.speed_scale = 0.0 if frozen else 1.0


# [place behind, place ahead, how far the change has come]
func _mix(ground: float) -> Array:
	for i in range(_legs.size() - 1, 0, -1):
		if ground >= _legs[i].start:
			return [_legs[i - 1].place, _legs[i].place, minf((ground - _legs[i].start) / BORDER, 1.0)]
	return [_legs[0].place, _legs[0].place, 1.0]


# puts a chunk at the front of the march, its ground follows over the next steps
func _lay(chunk: Chunk) -> void:
	_front += CHUNK_LENGTH
	var far := _front
	chunk.far = far
	chunk.patch = TerrainPatch.new(CHUNK_WIDTH, CHUNK_LENGTH,
			func(x: float, z: float) -> float: return _height(x, far - z),
			func(x: float, z: float) -> Color: return _paint(x, far - z),
			func(z: float) -> float: return _wobble(far - z))
	for i in SLOTS:
		var z := (i + 0.5) * CHUNK_LENGTH / SLOTS
		_place_edge(chunk.props[i * 3], far, z, -1.0)
		_place_edge(chunk.props[i * 3 + 1], far, z, 1.0)
		_place_decal(chunk.props[i * 3 + 2], far, z)
	for i in SCATTER:
		_place_scatter(chunk.props[SLOTS * 3 + i], far, randf() * CHUNK_LENGTH)


func _place_edge(prop: MeshInstance3D, far: float, z: float, side: float) -> void:
	var biome := _pick_place(far - z, "edge_fill")
	prop.visible = randf() < biome.edge_fill and not (side > 0.0 and biome.has("sea_side"))
	if prop.visible:
		_stand(prop, biome.edge, z, side, _limit(far - z) + 0.15, 0.0 if biome.wobble == 0.0 else 0.5)
		_keep_dry(prop, far)


func _place_scatter(prop: MeshInstance3D, far: float, z: float) -> void:
	var biome := _pick_place(far - z, "scatter_fill")
	prop.visible = randf() < biome.scatter_fill
	if prop.visible:
		_stand(prop, biome.scatter, z, 1.0 if randf() < 0.5 else -1.0, _limit(far - z) - 0.5, 1.4)
		_keep_dry(prop, far)


func _place_decal(prop: MeshInstance3D, far: float, z: float) -> void:
	var biome := _pick_place(far - z, "decal_fill")
	prop.visible = randf() < biome.get("decal_fill", 0.0)
	if prop.visible:
		_turn(prop, biome.decal)
		prop.position = Vector3(randf_range(-1.0, 1.0) * biome.decal_spread, 0.012, z)
		_keep_dry(prop, far)
		if biome.decal == MeshFactory.Prop.LILIES:
			prop.position.y = 0.07
			prop.visible = _paint(prop.position.x, far - z).a < 0.5


func _keep_dry(prop: MeshInstance3D, far: float) -> void:
	for kind: MeshFactory.Prop in WADING:
		if prop.mesh == MeshFactory.prop(kind):
			return
	prop.visible = _paint(prop.position.x, far - prop.position.z).a > 0.5


# walls stay clear of the path, a tree only has to keep its trunk out of it
func _stand(prop: MeshInstance3D, weights: Dictionary, z: float, side: float, from: float, spread: float) -> void:
	_turn(prop, _roll(weights))
	var box := prop.mesh.get_aabb()
	var reach := box.size.x * 0.5
	if prop.rotation.y != 0.0:
		reach = maxf(box.size.x, box.size.z) * 0.2
		z += randf_range(-0.8, 0.8)
	prop.position = Vector3(side * (from + reach * prop.scale.x + randf() * spread), -0.05, z)


func _turn(prop: MeshInstance3D, kind: MeshFactory.Prop) -> void:
	var is_aligned := kind in ALIGNED
	prop.mesh = MeshFactory.prop(kind)
	prop.rotation.y = 0.0 if is_aligned else randf() * TAU
	prop.scale = Vector3.ONE * (1.0 if is_aligned else randf_range(0.8, 1.2))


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


# props of the new place get more likely the further the change has come. rows without gaps,
# like rails and tracks, change over once halfway instead of being broken up
func _pick_place(ground: float, fill: String) -> Dictionary:
	var mix := _mix(ground)
	var from: Dictionary = Biomes.ALL[mix[0]]
	var to: Dictionary = Biomes.ALL[mix[1]]
	var is_unbroken: bool = from.get(fill, 0.0) == 1.0 or to.get(fill, 0.0) == 1.0
	return to if (0.5 if is_unbroken else randf()) < smoothstep(0.0, 1.0, mix[2]) else from


func _limit(ground: float) -> float:
	return walk_limit(_travelled - ground)


# patchy, so the old place breaks up instead of fading like a picture
func _blend(progress: float, x: float, ground: float) -> float:
	var patch := _noise.get_noise_2d(x * 0.8 + 500.0, ground * 0.8) * 0.5
	return smoothstep(0.0, 1.0, progress * 1.6 - 0.3 + clampf(patch, -0.3, 0.3))


func _paint(x: float, ground: float) -> Color:
	var mix := _mix(ground)
	var n := _noise.get_noise_2d(x, ground)
	var color := Biomes.ground(mix[1], x, n)
	if mix[2] < 1.0:
		color = Biomes.ground(mix[0], x, n).lerp(color, _blend(mix[2], x, ground))
	var shade := _tint.get_noise_2d(x, ground)
	return color.lightened(shade * 0.18) if shade > 0.0 else color.darkened(-shade * 0.26)


func _height(x: float, ground: float) -> float:
	var mix := _mix(ground)
	var n := _noise.get_noise_2d(x, ground)
	return lerpf(Biomes.height(mix[0], x, n), Biomes.height(mix[1], x, n), _blend(mix[2], x, ground))


func _wobble(ground: float) -> float:
	var mix := _mix(ground)
	return lerpf(Biomes.ALL[mix[0]].wobble, Biomes.ALL[mix[1]].wobble, mix[2])


# light and weather follow the ground in the middle of the screen
func _set_mood() -> void:
	var mix := _mix(_travelled)
	var from: Dictionary = Biomes.ALL[mix[0]]
	var to: Dictionary = Biomes.ALL[mix[1]]
	var weight := smoothstep(0.0, 1.0, mix[2])
	_sun.light_color = from.sun.lerp(to.sun, weight)
	_environment.ambient_light_color = from.ambient.lerp(to.ambient, weight)

	if mix[2] >= 0.5 and _here != mix[1]:
		_here = mix[1]
		arrived.emit()

	# clear air in between, so nothing in flight changes colour
	var place: int = mix[0] if mix[2] < 0.2 else (mix[1] if mix[2] > 0.75 else -1)
	if place == _air_place:
		return
	_air_place = place
	var air_on: bool = place >= 0 and Biomes.ALL[place].has("air")
	_air.emitting = air_on
	_air.visible = air_on
	if air_on:
		var drift: Vector3 = Biomes.ALL[place].drift
		_air.color = Biomes.ALL[place].air
		_air.direction = drift.normalized()
		_air.initial_velocity_min = drift.length() * 0.7
		_air.initial_velocity_max = drift.length() * 1.2


func _build_air() -> void:
	_air.emitting = false
	_air.visible = false
	_air.amount = maxi(8, roundi(40 * GraphicsQuality.active_particle_scale()))
	_air.lifetime = 3.0
	_air.mesh = MeshFactory.cube(0.08)
	_air.material_override = MaterialFactory.unshaded_vertex()
	_air.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_air.emission_box_extents = Vector3(7.0, 1.0, 11.0)
	_air.spread = 14.0
	_air.gravity = Vector3.ZERO
	_air.position = Vector3(0, 4.0, -3.0)
	add_child(_air)
