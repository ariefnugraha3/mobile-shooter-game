class_name FloodWater
extends Node3D

# the water, the hills on both sides and what stands in it. the copter stays at z = 0 and the
# world slides past it, new ground is laid beyond the fog

signal arrived

# two waves of the shimmer in psx_surface.gdshader, so that chunks join without an edge
const CHUNK_LENGTH := TAU * 2.0 / 1.3
const CHUNK_COUNT := 9
const ROWS := 3
const AHEAD := 60.0
# over which one place turns into the next
const BORDER := 24.0
# where the picture is, seen from the copter
const VIEW_AHEAD := 5.0
const ACROSS := [-46.0, -28.0, -19.0, -13.5, -8.1, -2.7, 2.7, 8.1, 13.5, 19.0, 28.0, 46.0]
const LAST_WET := 13.5
const SLOTS := ["far", "far", "far", "far", "wet", "wet"]
const PROP_SCALE := 1.9
const STREAKS := 26
const DROPS := 60
const FOAM := 48

var distance := 0.0

var _chunks: Array[Chunk] = []
var _next := 0
var _front := 0.0
var _laid := 0
var _legs: Array[Dictionary] = []
var _here := 0
var _noise := FastNoiseLite.new()
var _roofs: Dictionary = {}
var _roof_seen: Dictionary = {}
var _spare: Array[MeshInstance3D] = []
# where walls and water meet
var _foam: MultiMeshInstance3D
var _foam_paint := StandardMaterial3D.new()
var _streaks: MultiMeshInstance3D
var _streak_count := STREAKS
var _streak_paint := MaterialFactory.unshaded(Color("a9bcc0"))
var _spots: Array[Vector3] = []
var _rain: MultiMeshInstance3D
var _drop_count := DROPS
var _wet := 0.0
var _time := 0.0
var _blown := 0.0

@onready var _sun: DirectionalLight3D = %Sun
@onready var _environment: Environment = (%WorldEnvironment as WorldEnvironment).environment


class Chunk extends Node3D:
	var from := 0.0
	var ground := MeshInstance3D.new()
	var props: Array[MeshInstance3D] = []


func build(place: int) -> void:
	_noise.seed = 1994
	_noise.frequency = 0.06
	for number in CopterPlaces.ALL.size():
		var entry := CopterPlaces.ALL[number]
		for weights: Dictionary in [entry.far, entry.wet]:
			for kind: MeshFactory.Prop in weights:
				MeshFactory.prop(kind)
		CopterFactory.tower(entry.tower)
		for size: RoofTown.Size in [RoofTown.Size.BIG, RoofTown.Size.MIDDLE, RoofTown.Size.SMALL]:
			for look in 4:
				CopterFactory.roof(number, size, look)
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
	var pscale := GraphicsQuality.active_particle_scale()
	_streak_count = maxi(8, roundi(STREAKS * pscale))
	_drop_count = maxi(14, roundi(DROPS * pscale))
	_streaks = _make_lines(_streak_count, _streak_paint)
	_rain = _make_lines(_drop_count, MaterialFactory.unshaded(Color("9fb4bd")))
	_foam_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_foam = _make_lines(FOAM, _foam_paint)
	for i in maxi(_streak_count, _drop_count):
		_spots.append(Vector3(randf(), randf(), randf()))
	_here = place
	restart(0.0)
	while not is_laid():
		_lay()


# lays everything again around a new start, one piece per step
func restart(s: float) -> void:
	_legs = [{"place": _here, "start": -INF}]
	_front = s + AHEAD - CHUNK_LENGTH * CHUNK_COUNT
	_laid = 0
	for roof: MeshInstance3D in _roofs.values():
		_spare.append(roof)
		roof.visible = false
	_roofs.clear()
	distance = s


func is_laid() -> bool:
	return _laid >= CHUNK_COUNT


func step(delta: float, s: float, camera_x: float, wind: float) -> void:
	distance = s
	_time += delta
	if not is_laid() or _front < distance + AHEAD - CHUNK_LENGTH:
		_lay()
	for chunk in _chunks:
		chunk.position.z = distance - chunk.from
	var mix := mix_at(distance + VIEW_AHEAD)
	if mix[2] >= 0.5 and _here != mix[1]:
		_here = mix[1]
		arrived.emit()
	_set_mood(mix)
	_blow(delta, camera_x, wind)


# the next place starts where nothing is laid yet
func travel() -> void:
	var last: Dictionary = _legs.back()
	_legs.append({"place": (last.place + 1) % CopterPlaces.ALL.size(), "start": maxf(_front, last.start + BORDER)})
	if _legs.size() > 4:
		_legs.pop_front()


func place() -> int:
	return _here


func place_name() -> String:
	return CopterPlaces.ALL[_here].name


# [place behind, place ahead, how far the change has come]
func mix_at(s: float) -> Array:
	for i in range(_legs.size() - 1, 0, -1):
		if s >= _legs[i].start:
			return [_legs[i - 1].place, _legs[i].place, minf((s - _legs[i].start) / BORDER, 1.0)]
	return [_legs[0].place, _legs[0].place, 1.0]


func show_town(town: RoofTown) -> void:
	_roof_seen.clear()
	for block in town.blocks:
		_roof_seen[block] = true
		var roof: MeshInstance3D = _roofs.get(block)
		if roof == null:
			roof = _put_up(block)
		var bob := sin(_time * 1.1 + block.s) * 0.05 if block.size == RoofTown.Size.BARGE else 0.0
		roof.position = Vector3(block.x, block.top + bob, distance - block.s)
	if _roofs.size() > _roof_seen.size():
		var remove_list: Array = []
		for block: RoofTown.Block in _roofs:
			if not _roof_seen.has(block):
				remove_list.append(block)
		for block: RoofTown.Block in remove_list:
			var old: MeshInstance3D = _roofs[block]
			old.visible = false
			_spare.append(old)
			_roofs.erase(block)
	var count := mini(town.blocks.size(), FOAM)
	_foam.multimesh.visible_instance_count = count
	for i in count:
		var block := town.blocks[i]
		var ring := (0.22 + sin(_time * 1.6 + block.x) * 0.07) * 2.0
		var is_there := block.top > -0.1
		var size := Vector3(block.half.x * 2.0 + ring, 0.02, block.half.y * 2.0 + ring) if is_there else Vector3.ONE * 0.001
		_foam.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(size), Vector3(block.x, 0.015, distance - block.s)))


func _put_up(block: RoofTown.Block) -> MeshInstance3D:
	var roof: MeshInstance3D
	if _spare.is_empty():
		roof = MeshInstance3D.new()
		roof.material_override = MaterialFactory.lit()
		add_child(roof)
	else:
		roof = _spare.pop_back()
	var mix := mix_at(block.s)
	var number: int = mix[1] if block.look / 4.0 + 0.1 < mix[2] else mix[0]
	match block.size:
		RoofTown.Size.BARGE:
			roof.mesh = CopterFactory.barge()
		RoofTown.Size.TOWER:
			roof.mesh = CopterFactory.tower(CopterPlaces.ALL[number].tower)
		_:
			roof.mesh = CopterFactory.roof(number, block.size, block.look)
	roof.visible = true
	_roofs[block] = roof
	return roof


func _mood(mix: Array, key: String) -> Color:
	return CopterPlaces.ALL[mix[0]][key].lerp(CopterPlaces.ALL[mix[1]][key], smoothstep(0.0, 1.0, mix[2]))


func _set_mood(mix: Array) -> void:
	var sky := _mood(mix, "sky")
	_environment.background_color = sky
	_environment.fog_light_color = sky
	_environment.ambient_light_color = _mood(mix, "ambient")
	_sun.light_color = _mood(mix, "sun")
	_foam_paint.albedo_color = _mood(mix, "water").lerp(Color("c8d6d6"), 0.42)
	_wet = lerpf(float(CopterPlaces.ALL[mix[0]].has("rain")), float(CopterPlaces.ALL[mix[1]].has("rain")), mix[2])


func _lay() -> void:
	var chunk := _chunks[_next]
	_next = (_next + 1) % CHUNK_COUNT
	_laid += 1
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
			MeshFactory.tri(st, near[i], near[i + 1], far[i + 1], _paint(i, s), inside)
			MeshFactory.tri(st, near[i], far[i + 1], far[i], _paint(i, s + length * 0.5), inside)
		near = far
	return st.commit()


func _row(s: float, from: float) -> Array[Vector3]:
	var count := ACROSS.size()
	var points: Array[Vector3] = []
	points.resize(count)
	var mix := mix_at(s)
	var rise := lerpf(CopterPlaces.ALL[mix[0]].rise, CopterPlaces.ALL[mix[1]].rise, smoothstep(0.0, 1.0, mix[2]))
	var z := from - s
	for idx in count:
		var x: float = ACROSS[idx]
		var y := 0.0
		if absf(x) > LAST_WET:
			var bump := _noise.get_noise_2d(x * 1.7, s * 1.3) * 0.7 + 0.75
			y = 0.7 + rise * bump * inverse_lerp(LAST_WET, 46.0, absf(x))
		points[idx] = Vector3(x, y, z)
	return points


func _height(x: float, s: float) -> float:
	if absf(x) <= LAST_WET:
		return 0.0
	var mix := mix_at(s)
	var rise := lerpf(CopterPlaces.ALL[mix[0]].rise, CopterPlaces.ALL[mix[1]].rise, smoothstep(0.0, 1.0, mix[2]))
	var bump := _noise.get_noise_2d(x * 1.7, s * 1.3) * 0.7 + 0.75
	return 0.7 + rise * bump * inverse_lerp(LAST_WET, 46.0, absf(x))


func _paint(column: int, s: float) -> Color:
	var x: float = (ACROSS[column] + ACROSS[column + 1]) * 0.5
	var mix := mix_at(s)
	var is_wet := absf(x) < LAST_WET
	var key := "water" if is_wet else ("shore" if absf(x) < 19.0 else "ground")
	var n := _noise.get_noise_2d(column * 23.0, s * 2.7)
	# breaks up in patches instead of fading evenly
	var weight := smoothstep(0.0, 1.0, mix[2] * 1.6 - 0.3 + clampf(n * 0.5, -0.3, 0.3))
	var color: Color = CopterPlaces.ALL[mix[0]][key].lerp(CopterPlaces.ALL[mix[1]][key], weight).darkened(0.06 + n * (0.05 if is_wet else 0.16))
	color.a = 0.0 if is_wet else 1.0
	return color


func _plant(prop: MeshInstance3D, slot: String, side: float, from: float) -> void:
	var s := from + randf() * CHUNK_LENGTH
	var mix := mix_at(s)
	var place: Dictionary = CopterPlaces.ALL[mix[1] if randf() < smoothstep(0.0, 1.0, mix[2]) else mix[0]]
	prop.mesh = MeshFactory.prop(_roll(place[slot]))
	var x := randf_range(9.4, 13.0) if slot == "wet" else randf_range(15.5, 27.0)
	prop.position = Vector3(x * side, -0.7 if slot == "wet" else _height(x, s) - 0.25, from - s)
	prop.basis = Basis(Vector3.UP, randf_range(-0.7, 0.7)) * Basis.from_scale(Vector3.ONE * PROP_SCALE * randf_range(0.85, 1.2))


static func _roll(weights: Dictionary) -> MeshFactory.Prop:
	var total := 0.0
	for weight: float in weights.values():
		total += weight
	var left := randf() * total
	for kind: MeshFactory.Prop in weights:
		left -= weights[kind]
		if left <= 0.0:
			return kind
	return weights.keys()[0]


func _make_lines(count: int, paint: Material) -> MultiMeshInstance3D:
	var lines := MultiMeshInstance3D.new()
	lines.multimesh = MultiMesh.new()
	lines.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	lines.multimesh.mesh = MeshFactory.cube(1.0)
	lines.multimesh.instance_count = count
	lines.material_override = paint
	add_child(lines)
	return lines


# streaks show where the wind goes, in rainy places the rain slants with it
func _blow(delta: float, camera_x: float, wind: float) -> void:
	_blown += wind * delta * 3.2
	_streaks.visible = absf(wind) > 0.15
	if _streaks.visible:
		var sx := 0.35 + absf(wind) * 0.35
		var sbasis := Basis.from_scale(Vector3(sx, 0.035, 0.035))
		for i in _streak_count:
			var spot := _spots[i]
			var at := Vector3(camera_x + fposmod(spot.x * 18.0 + _blown * (0.8 + spot.y * 0.5), 18.0) - 9.0, 0.6 + spot.y * 6.0, -14.0 + spot.z * 18.0)
			_streaks.multimesh.set_instance_transform(i, Transform3D(sbasis, at))
	_rain.visible = _wet > 0.05
	if _rain.visible:
		var rbasis := Basis(Vector3.BACK, wind * 0.09) * Basis.from_scale(Vector3(0.025, 0.55, 0.025))
		var vis := roundi(_drop_count * _wet)
		_rain.multimesh.visible_instance_count = vis
		for i in vis:
			var spot := _spots[i]
			var fall := fposmod(spot.y + _time * (1.5 + spot.x * 0.4), 1.0)
			var at := Vector3(camera_x + spot.x * 16.0 - 8.0 + wind * 0.09 * fall * 9.0, 9.0 - fall * 9.0, -12.0 + spot.z * 16.0)
			_rain.multimesh.set_instance_transform(i, Transform3D(rbasis, at))
