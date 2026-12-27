class_name SafariLand
extends Street

# the wilds ahead of the jeep. this street is turned by a quarter, so that it comes towards the
# eye: its x is the way ahead and its z runs to the right

# the middle of what is laid lies this far ahead
const MIDDLE := 22.0
# open ground around each stop, measured from the eye
const OPEN_FROM := -9.0
const OPEN_TO := 28.0
const EXTRA := 3
const FAR := 74.0
const CLOUDS := 9
const SIDES: Array[float] = [-58.0, -42.0, -30.0, -21.0, -14.0, -8.5, -4.5, -1.7, 1.7, 4.5, 8.5, 14.0, 21.0, 30.0, 42.0, 58.0]

var _clouds: Array[MeshInstance3D] = []
var _tone := StandardMaterial3D.new()


func _init() -> void:
	places = SafariPlaces.ALL
	rows_z = SIDES
	position = Vector3(0, -GROUND_Y, -MIDDLE)
	rotation.y = PI * 0.5


func build(place: int) -> void:
	_tone.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tone.vertex_color_use_as_albedo = true
	_tone.disable_fog = true
	for i in CLOUDS:
		var cloud := MeshInstance3D.new()
		cloud.mesh = KiteFactory.cloud(i % 3)
		cloud.material_override = _tone
		var angle := lerpf(-1.25, 1.25, (i + 0.5) / CLOUDS)
		cloud.position = Vector3(-MIDDLE + cos(angle) * (FAR - 6.0), 12.0 + fposmod(i * 6.1, 13.0), sin(angle) * (FAR - 6.0))
		cloud.rotation.y = -PI * 0.5 - angle
		cloud.scale = Vector3.ONE * (1.9 + fposmod(i * 0.37, 1.1))
		add_child(cloud)
		_clouds.append(cloud)
	super(place)


func step(delta: float) -> void:
	super(delta)
	_tone.albedo_color = _mood(mix_at(distance), "cloud")


# how open the ground is, 1 around a stop
func _open(s: float) -> float:
	var most := 0.0
	for leg in _legs:
		var at: float = 0.0 if leg.start == -INF else leg.start + BORDER
		var ahead := s - at + MIDDLE
		most = maxf(most, minf(smoothstep(OPEN_FROM - 5.0, OPEN_FROM, ahead), 1.0 - smoothstep(OPEN_TO, OPEN_TO + 7.0, ahead)))
	return most


func _lift(s: float, z: float) -> float:
	var mix := mix_at(s)
	var rise := lerpf(places[mix[0]].rise, places[mix[1]].rise, smoothstep(0.0, 1.0, mix[2]))
	var wild := (1.0 - _open(s)) * smoothstep(2.5, 12.0, absf(z)) + smoothstep(24.0, 44.0, absf(z))
	return GROUND_Y + (_noise.get_noise_2d(s, z) * 0.5 + 0.4) * rise * minf(wild, 1.4) + _noise.get_noise_2d(s * 3.0, z * 3.0) * 0.07


func _paint(s: float, z: float) -> Color:
	var mix := mix_at(s)
	var n := _noise.get_noise_2d(s * 2.3, z * 2.3)
	var weight := smoothstep(0.0, 1.0, mix[2] * 1.6 - 0.3 + clampf(n * 0.5, -0.3, 0.3))
	var key := "road" if absf(z) < 1.8 else "ground"
	return places[mix[0]][key].lerp(places[mix[1]][key], weight).darkened(0.1 + n * 0.22)


func _furnish(chunk: Chunk, _number: int) -> void:
	for i in EXTRA:
		var prop := MeshInstance3D.new()
		prop.material_override = MaterialFactory.lit()
		chunk.add_child(prop)
		chunk.props.append(prop)


func _dress(chunk: Chunk, _place: Dictionary) -> void:
	for i in EXTRA:
		_plant(chunk.props[SLOTS.size() + i], [], chunk.from)


# only what is low stands in the open, tall things wait behind it and at the sides
func _plant(prop: MeshInstance3D, _slot: Array, from: float) -> void:
	var s := from + randf() * CHUNK_WIDTH
	var mix := mix_at(s)
	var entry: Dictionary = places[mix[1] if randf() < smoothstep(0.0, 1.0, mix[2]) else mix[0]]
	var is_open := _open(s) > 0.0
	var side: float = [-1.0, 1.0].pick_random()
	var z := side * randf_range(3.2, 34.0)
	if is_open:
		z = side * (randf_range(24.0, 38.0) if randf() < 0.45 else randf_range(3.0, 20.0))
	var is_low := is_open and absf(z) < 23.0
	prop.visible = randf() < entry["near_fill" if is_low else "far_fill"]
	if not prop.visible:
		return
	var kind := _roll(entry["near" if is_low else "far"])
	prop.mesh = _mesh(kind)
	prop.basis = Basis(Vector3.UP, randf() * TAU) * Basis.from_scale(Vector3.ONE * (randf_range(0.8, 1.1) if is_low else randf_range(1.6, 2.5)))
	prop.position = Vector3(s - from, _lift(s, z) - 0.05, z)


# all around the eye
func _build_ridge() -> void:
	var st := MeshFactory.begin()
	for layer in 2:
		var away := FAR + 8.0 - layer * 5.0
		var tone := Color.WHITE if layer else Color(1.12, 1.12, 1.12)
		for i in 30:
			var points: Array[Vector3] = []
			for k: int in [i, i + 1]:
				var angle := lerpf(-1.6, 1.6, k / 30.0)
				var peak := 5.0 + _noise.get_noise_2d(angle * 90.0 + layer * 70.0, layer * 40.0) * 12.0 - layer * 2.2
				var at := Vector3(-MIDDLE + cos(angle) * away, 0, sin(angle) * away)
				points.append(at + Vector3.UP * (GROUND_Y - 6.0))
				points.append(at + Vector3.UP * (GROUND_Y + maxf(peak, 1.2)))
			var beyond := points[0] + (points[0] - Vector3(-MIDDLE, 0, 0)) * 0.4
			MeshFactory.tri(st, points[0], points[1], points[3], tone, beyond)
			MeshFactory.tri(st, points[0], points[3], points[2], tone, beyond)
	_ridge.mesh = st.commit()
	_ridge_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ridge_paint.vertex_color_use_as_albedo = true
	_ridge_paint.disable_fog = true
	_ridge.material_override = _ridge_paint
	add_child(_ridge)


func _build_air() -> void:
	super()
	_air.position = Vector3(-MIDDLE + 14.0, 3.0, 0)
	_air.emission_box_extents = Vector3(6.0, 3.0, 9.0)
	_air.amount = maxi(12, roundi(80 * GraphicsQuality.active_particle_scale()))
