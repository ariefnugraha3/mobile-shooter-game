class_name YardGround
extends Node3D

# lays ground and rails beyond the upper edge of the picture, a small job each step, and picks
# them up again below it. yard number n lies at z = -n * YardPlan.DISTANCE

signal arrived

const ROWS := 4
# one wave of the shimmer in psx_surface, or the water shows seams
const CHUNK_LENGTH := TAU / 1.3
const ROW := CHUNK_LENGTH / ROWS
const CHUNK_COUNT := 12
const MARGIN := 10.0
# over which one place turns into the next
const BORDER := 22.0
const COLUMNS := [-19.0, -14.5, -11.5, -9.0, -7.0, -5.6, -4.2, -2.8, -1.4, 0.0, 1.4, 2.8, 4.2, 5.6, 7.0, 7.3, 9.0, 11.5, 14.5, 19.0]
const QUAY := 7.1
const SEA_DEPTH := 0.8
const RAIL_STEPS := 3
const SLEEPER_GAP := 0.55
const SLOTS := 10
# the first few are small ones
const NEAR_SLOTS := 4
const TRIES := 9
# nothing grows closer to the rails than this
const FREE := 0.95
const LAMP_GLOW := 2.2
const SCALES := {
	MeshFactory.Prop.OAK: 1.35, MeshFactory.Prop.SNOW_PINE: 1.35, MeshFactory.Prop.WINDMILL: 1.2, MeshFactory.Prop.LAMP: 1.15,
	MeshFactory.Prop.CONTAINERS: 1.15, MeshFactory.Prop.TOWER: 1.05,
}
const FACING := [
	MeshFactory.Prop.COTTAGE, MeshFactory.Prop.CABIN, MeshFactory.Prop.TOWER, MeshFactory.Prop.SHOP, MeshFactory.Prop.WINDMILL,
	MeshFactory.Prop.CONTAINERS, MeshFactory.Prop.HARBOR_CRANE, MeshFactory.Prop.TRAWLER, MeshFactory.Prop.LAMP,
]

var _plans: Dictionary = {}
var _exits: Dictionary = {}
var _chunks: Array[Chunk] = []
var _next := 0
# z of the last row laid
var _front := 0.0
var _st: SurfaceTool
# a chunk takes one job for each prop, two for each row and one to put it in place
var _job := 0
# x of all rails and the mix of places in the row at hand
var _rails: PackedFloat32Array = []
var _mix := []
# decided before the ground is painted, lamps light it
var _spots: Array[Dictionary] = []
var _before: Array[Dictionary] = []
var _legs: Array[Dictionary] = []
var _here := 0
var _noise := FastNoiseLite.new()


class Chunk extends Node3D:
	var ground := MeshInstance3D.new()
	var props: Array[MeshInstance3D] = []


func build() -> void:
	_noise.seed = 1944
	_noise.frequency = 0.13
	for place in YardPlaces.ALL:
		for weights: Dictionary in [place.near, place.far, place.get("wet", {})]:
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


func reset(from: float, place: int) -> void:
	_front = from
	_next = 0
	_job = 0
	_spots = []
	_here = place
	_legs = [{"place": place, "start": INF}]


# has to be known before the ground gets there
func set_plan(number: int, plan: YardPlan) -> void:
	_plans[number] = plan
	_plans.erase(number - 3)
	_exits.erase(number - 3)
	var below: YardPlan = _plans.get(number - 1, plan)
	var list: Array[Track] = []
	for i in plan.siding_count:
		list.append(Track.new(plan.siding_pos_x(i), YardPlan.END, below.entry.x_at(YardPlan.JOINED), YardPlan.JOINED + YardPlan.DISTANCE, 11.0))
	_exits[number] = list


# top is the upper edge of the picture, z where the camera looks
func step(top: float, z: float) -> void:
	if _front > top - MARGIN or _job > 0:
		_work()
	var mix := mix_at(z)
	if mix[2] >= 0.5 and _here != mix[1]:
		_here = mix[1]
		arrived.emit()


func fill(top: float) -> void:
	while _front > top - MARGIN or _job > 0:
		_work()


# the next place starts where nothing is laid yet
func travel() -> void:
	var last: Dictionary = _legs.back()
	_legs.append({
		"place": (last.place + 1) % YardPlaces.ALL.size(),
		"start": minf(_front - CHUNK_LENGTH, last.start - BORDER),
	})
	if _legs.size() > 3:
		_legs.pop_front()


func place() -> int:
	return _here


func place_name() -> String:
	return YardPlaces.ALL[_here].name


# [place below, place above, how far the change has come]
func mix_at(z: float) -> Array:
	for i in range(_legs.size() - 1, 0, -1):
		if z <= _legs[i].start:
			return [_legs[i - 1].place, _legs[i].place, minf((_legs[i].start - z) / BORDER, 1.0)]
	return [_legs[0].place, _legs[0].place, 1.0]


func mood(z: float, key: String) -> Color:
	var mix := mix_at(z)
	return YardPlaces.ALL[mix[0]][key].lerp(YardPlaces.ALL[mix[1]][key], smoothstep(0.0, 1.0, mix[2]))


# distance from a spot to the nearest rails between two heights
func room(x: float, from: float, to: float) -> float:
	var nearest := INF
	# bends can be steep, so the last bit counts too
	var steps := ceili((to - from) / 0.45)
	for i in steps + 1:
		var z := lerpf(from, to, float(i) / steps)
		for track in _tracks_at(z):
			nearest = minf(nearest, absf(track[0].x_at(track[1]) - x))
	return nearest


func _number(z: float) -> int:
	return ceili((YardPlan.JOINED - z) / YardPlan.DISTANCE)


# [track, z on it] of everything that runs through here
func _tracks_at(z: float) -> Array:
	var number := _number(z)
	var plan: YardPlan = _plans.get(number)
	if plan == null:
		return []
	var local := z + number * YardPlan.DISTANCE
	var list := []
	if local < YardPlan.LEVELS[0]:
		list.append([plan.entry, local])
	elif local >= YardPlan.END:
		for track: Track in _exits[number]:
			list.append([track, local])
	else:
		for track in plan.tracks:
			if local >= track.from and local < track.to:
				list.append([track, local])
	return list


# props first, lamps light the ground around them
func _work() -> void:
	# everything is measured from the upper end of the chunk
	var origin := _front - CHUNK_LENGTH
	if _job == 0:
		_st = MeshFactory.begin()
		_before = _spots
		_spots = []
	if _job < SLOTS:
		_pick_spot(_job, origin)
	elif _job < SLOTS + ROWS * 2:
		var top := _front - ((_job - SLOTS) / 2 + 1) * ROW
		if (_job - SLOTS) % 2 == 0:
			_lay_ground(top, origin)
		else:
			for i in RAIL_STEPS:
				_lay_rails(top + i * ROW / RAIL_STEPS, ROW / RAIL_STEPS, origin)
			_lay_sleepers(top, origin)
	else:
		var chunk := _chunks[_next]
		chunk.position.z = origin
		chunk.ground.mesh = _st.commit()
		for k in SLOTS:
			_plant(chunk.props[k], _spots[k] if k < _spots.size() else {}, origin)
		_next = (_next + 1) % CHUNK_COUNT
		_front = origin
		_job = 0
		return
	_job += 1


func _lay_ground(top: float, origin: float) -> void:
	_mix = mix_at(top + ROW * 0.5)
	_rails.clear()
	for track: Array in _tracks_at(top + ROW * 0.5):
		_rails.append(track[0].x_at(track[1]))
	var lamps := _spots.filter(func(spot: Dictionary) -> bool: return spot.kind == MeshFactory.Prop.LAMP)
	var seas := [_sea(top), _sea(top + ROW)]
	for i in COLUMNS.size() - 1:
		var corners: Array[Vector3] = []
		for corner: Vector2 in [Vector2(COLUMNS[i], top), Vector2(COLUMNS[i + 1], top), Vector2(COLUMNS[i + 1], top + ROW), Vector2(COLUMNS[i], top + ROW)]:
			corners.append(Vector3(corner.x, _lift(corner.x, corner.y, seas[int(corner.y > top)]), corner.y - origin))
		var turn := int(absf(top) * 7.0 + i) % 2
		for half: Array in [[0, 1, 2], [0, 2, 3]] if turn else [[1, 2, 3], [1, 3, 0]]:
			var middle := (corners[half[0]] + corners[half[1]] + corners[half[2]]) / 3.0
			var color := _paint(middle.x, middle.z + origin, seas[0] > 0.5, lamps)
			MeshFactory.tri(_st, corners[half[0]], corners[half[1]], corners[half[2]], color, middle + Vector3.DOWN)


func _lay_rails(top: float, long: float, origin: float) -> void:
	var bed: Color = mood(top, "bed")
	var under := Vector3.DOWN * 50.0
	for entry: Array in _tracks_at(top + long * 0.5):
		var track: Track = entry[0]
		var z: float = entry[1] - long * 0.5
		var a := Vector3(track.x_at(z), 0.0, top - origin)
		var b := Vector3(track.x_at(z + long), 0.0, top + long - origin)
		_ribbon(a, b, -0.82, 0.82, 0.02, bed.darkened(0.06 + _noise.get_noise_2d(a.x * 3.0, top * 3.0) * 0.2), under)
		for side: float in [-1.0, 1.0]:
			var x := side * YardFactory.GAUGE
			_ribbon(a, b, x - 0.1, x + 0.1, YardFactory.RAIL_TOP - 0.03, Color("4c4844"), under)
			_ribbon(a, b, x - 0.05, x + 0.05, YardFactory.RAIL_TOP, Color("b4b1a7"), under)


func _ribbon(a: Vector3, b: Vector3, left: float, right: float, y: float, color: Color, under: Vector3) -> void:
	# a bend must not make it narrower
	var wide := sqrt(1.0 + pow((b.x - a.x) / maxf(b.z - a.z, 0.01), 2.0))
	var from := Vector3(left * wide, y, 0)
	var to := Vector3(right * wide, y, 0)
	MeshFactory.tri(_st, a + from, a + to, b + to, color, under)
	MeshFactory.tri(_st, a + from, b + to, b + from, color, under)


func _lay_sleepers(top: float, origin: float) -> void:
	for i in 2:
		var at := top + (i + 0.5) * ROW * 0.5
		for entry: Array in _tracks_at(at):
			var turned := Basis(Vector3.UP, entry[0].heading(entry[1]))
			var middle := Vector3(entry[0].x_at(entry[1]), 0.05, at - origin)
			var x := turned.x * 0.68
			var z := turned.z * 0.13
			var wood := Color("5b4836") if i else Color("65513d")
			MeshFactory.tri(_st, middle - x - z, middle + x - z, middle + x + z, wood, middle + Vector3.DOWN)
			MeshFactory.tri(_st, middle - x - z, middle + x + z, middle - x + z, wood, middle + Vector3.DOWN)


func _sea(z: float) -> float:
	var mix := mix_at(z)
	return lerpf(float(YardPlaces.ALL[mix[0]].has("sea")), float(YardPlaces.ALL[mix[1]].has("sea")), smoothstep(0.0, 1.0, mix[2]))


func _lift(x: float, z: float, sea: float) -> float:
	var bump := maxf(_noise.get_noise_2d(x, z) + 0.2, 0.0) * smoothstep(7.0, 12.0, absf(x)) * 0.9
	return lerpf(bump, -SEA_DEPTH, sea) if x > QUAY else bump


func _paint(x: float, z: float, is_sea: bool, lamps: Array) -> Color:
	var n := _noise.get_noise_2d(x * 1.7, z * 1.7)
	# breaks up in patches instead of fading evenly
	var weight := smoothstep(0.0, 1.0, _mix[2] * 1.6 - 0.3 + clampf(n * 0.5, -0.3, 0.3))
	var from: Dictionary = YardPlaces.ALL[_mix[0]]
	var to: Dictionary = YardPlaces.ALL[_mix[1]]
	if x > QUAY and is_sea:
		return Color(YardPlaces.WATER.darkened(0.05 + n * 0.05), 0.0)
	var key := "ground"
	for rail in _rails:
		if absf(rail - x) < 1.7:
			key = "verge"
	var color: Color = from[key].lerp(to[key], weight).darkened(0.07 + n * 0.16)
	if (to if weight > 0.5 else from).has("lamps"):
		for spot: Dictionary in lamps:
			var away := Vector2(x - spot.x, z - spot.z - 0.5).length()
			color = color.lerp((to if weight > 0.5 else from).lamps, 0.75 * clampf(1.0 - away / LAMP_GLOW, 0.0, 1.0))
	return color


# looks for a place for one prop on the chunk that begins at z = top
func _pick_spot(slot: int, top: float) -> void:
	for i in TRIES:
		var z := top + randf() * CHUNK_LENGTH
		var x := randf_range(-11.0, 11.0)
		var mix := mix_at(z)
		var sea := _sea(z)
		var entry: Dictionary = YardPlaces.ALL[mix[1] if randf() < smoothstep(0.0, 1.0, mix[2]) else mix[0]]
		var is_wet := x > QUAY and sea > 0.5
		var weights: Dictionary = entry.get("wet", {}) if is_wet else (entry.near if slot < NEAR_SLOTS else entry.far)
		if weights.is_empty() or randf() > entry.fill or (sea > 0.0 and absf(x - QUAY) < 1.4) or (is_wet and sea < 1.0):
			continue
		var kind := _roll(weights)
		var size: float = SCALES.get(kind, 1.0)
		var box := MeshFactory.prop(kind).get_aabb()
		var wide := maxf(box.size.x, box.size.z if not kind in FACING else 0.0) * 0.5 * size
		var tall := box.end.y * size
		if _is_in_yard(x, z, wide, tall):
			continue
		if (_before + _spots).any(func(other: Dictionary) -> bool: return Vector2(other.x - x, other.z - z).length() < (other.wide + wide) * 0.95):
			continue
		# from above a tall one hides what is behind it
		if room(x, z - tall * 0.7 - wide - 0.6, z + wide + 0.4) < wide + FREE:
			continue
		_spots.append({"kind": kind, "x": x, "z": z, "wide": wide, "size": size, "is_wet": is_wet})
		return


# signs, numbers and the tower need their place
func _is_in_yard(x: float, z: float, wide: float, tall: float) -> bool:
	var number := _number(z)
	var local := z + number * YardPlan.DISTANCE
	var plan: YardPlan = _plans.get(number)
	if plan == null:
		return false
	if absf(x) < 6.1 + wide and local > -1.6 and local < YardPlan.END + 1.0 + tall * 0.7:
		return true
	for spot: Vector2 in plan.posts + [plan.tower]:
		var room_for := 1.9 if spot == plan.tower else 0.8
		if absf(x - spot.x) < wide + room_for and local > spot.y - 2.0 - wide and local < spot.y + 1.0 + tall * 0.7 + wide:
			return true
	return false


func _plant(prop: MeshInstance3D, spot: Dictionary, origin: float) -> void:
	prop.visible = not spot.is_empty()
	if spot.is_empty():
		return
	var kind: MeshFactory.Prop = spot.kind
	prop.mesh = MeshFactory.prop(kind)
	prop.basis = Basis(Vector3.UP, 0.0 if kind in FACING else randf() * TAU) * Basis.from_scale(Vector3.ONE * spot.size)
	prop.position = Vector3(spot.x, (-SEA_DEPTH if spot.is_wet else _lift(spot.x, spot.z, _sea(spot.z))) - 0.03, spot.z - origin)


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
