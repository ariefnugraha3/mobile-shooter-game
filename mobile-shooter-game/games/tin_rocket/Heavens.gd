class_name Heavens
extends Node3D

# what the rocket climbs through. the rocket stays where it is and everything else sinks past it

signal arrived

# over which one place turns into the next
const BORDER := 36.0
const PUFFS := 34
const STARS := 90
const STREAKS := 14
const STARS_AT := -70.0
# z, nearest and farthest x, size and room to the next one above
const LANES := [
	{"key": "near", "count": 4, "z": Vector2(-7.0, -3.0), "x": Vector2(2.7, 4.3), "size": Vector2(0.8, 1.0), "gap": Vector2(6.5, 11.0)},
	{"key": "far", "count": 6, "z": Vector2(-26.0, -13.0), "x": Vector2(1.5, 9.5), "size": Vector2(1.2, 1.7), "gap": Vector2(5.0, 9.0)},
	{"key": "far", "count": 3, "z": Vector2(-44.0, -36.0), "x": Vector2(3.0, 12.0), "size": Vector2(3.0, 4.0), "gap": Vector2(24.0, 40.0)},
]

var climbed := 0.0
# where the camera is and how much it sees at z = 0, the game sets it
var eye := Vector3(0, 0, 20)
var view := Vector2(5, 7)

var _legs: Array[Dictionary] = []
var _here := 0
var _things: Array[Thing] = []
var _fronts: Array[float] = []
var _sides: Array[float] = []
var _puffs: MultiMeshInstance3D
var _stars: MultiMeshInstance3D
var _streaks: MultiMeshInstance3D
var _star_count := STARS
var _puff_count := PUFFS
var _streak_count := STREAKS
var _streak_paint := StandardMaterial3D.new()
var _spots: Array[Vector4] = []
var _time := 0.0

@onready var _sun: DirectionalLight3D = %Sun
@onready var _environment: Environment = (%WorldEnvironment as WorldEnvironment).environment


class Thing extends MeshInstance3D:
	var lane := 0
	var height := 0.0
	var spin := Vector3.ZERO
	var drift := 0.0


func build(place: int) -> void:
	for kind: RocketFactory.Scene in RocketFactory.Scene.values():
		RocketFactory.scene(kind)
	var pscale := GraphicsQuality.active_particle_scale()
	_star_count = maxi(24, roundi(STARS * pscale))
	_puff_count = maxi(12, roundi(PUFFS * pscale))
	_streak_count = maxi(6, roundi(STREAKS * pscale))
	for i in maxi(_star_count, _puff_count):
		_spots.append(Vector4(randf(), randf(), randf(), randf()))
	_stars = _make_many(_star_count, MeshFactory.cube(1.0), MaterialFactory.unshaded(Color("e0dcc8")))
	_puffs = _make_many(_puff_count, MarbleFactory.cloud(), MaterialFactory.unshaded_vertex(), true)
	_streak_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_streaks = _make_many(_streak_count, MeshFactory.cube(1.0), _streak_paint)
	for lane in LANES.size():
		_fronts.append(0.0)
		_sides.append(1.0)
		for i in LANES[lane].count:
			var thing := Thing.new()
			thing.lane = lane
			thing.material_override = MaterialFactory.lit()
			add_child(thing)
			_things.append(thing)
	_here = place


# begins anew in the place that is in the picture
func restart() -> void:
	_legs = [{"place": _here, "start": -INF}]
	climbed = 0.0
	for lane in LANES.size():
		_fronts[lane] = eye.y - _reach(LANES[lane].z.x) * 0.4
	for thing in _things:
		_stand(thing)
	_show(0.0, 0.0)


# rise is how far the rocket climbs in this step, speed in units a second
func step(delta: float, rise: float, speed: float) -> void:
	_time += delta
	climbed += rise
	var mix := mix_at(climbed)
	if mix[2] >= 0.5 and _here != mix[1]:
		_here = mix[1]
		arrived.emit()
	for thing in _things:
		thing.position.y = thing.height - climbed
		thing.position.x += thing.drift * delta
		thing.rotation += thing.spin * delta
		if thing.position.y < eye.y - _reach(thing.position.z) - 5.0 * thing.scale.x:
			_stand(thing)
	_show(delta, speed)


# the next place starts above everything that has been put up
func travel() -> void:
	var last: Dictionary = _legs.back()
	var start := maxf(climbed + _reach(LANES[0].z.x), last.start + BORDER)
	_legs.append({"place": (last.place + 1) % RocketPlaces.ALL.size(), "start": start})
	if _legs.size() > 4:
		_legs.pop_front()


func place() -> int:
	return _here


func place_name() -> String:
	return RocketPlaces.ALL[_here].name


# [place behind, place ahead, how far the change has come]
func mix_at(height: float) -> Array:
	for i in range(_legs.size() - 1, 0, -1):
		if height >= _legs[i].start:
			return [_legs[i - 1].place, _legs[i].place, minf((height - _legs[i].start) / BORDER, 1.0)]
	return [_legs[0].place, _legs[0].place, 1.0]


# half of what the camera sees at this depth, up and down
func _reach(z: float) -> float:
	return view.y * (eye.z - z) / eye.z


func _stand(thing: Thing) -> void:
	var lane: Dictionary = LANES[thing.lane]
	var z := randf_range(lane.z.x, lane.z.y)
	thing.scale = Vector3.ONE * randf_range(lane.size.x, lane.size.y)
	thing.height = maxf(_fronts[thing.lane], climbed + eye.y + _reach(z) + 3.0 * thing.scale.x) if climbed > 0.0 else _fronts[thing.lane]
	_fronts[thing.lane] = thing.height + randf_range(lane.gap.x, lane.gap.y)
	_sides[thing.lane] = -_sides[thing.lane]
	var side := _sides[thing.lane]
	thing.position = Vector3(side * randf_range(lane.x.x, lane.x.y), thing.height - climbed, z)
	var mix := mix_at(thing.height)
	var place: Dictionary = RocketPlaces.ALL[mix[1] if randf() < smoothstep(0.0, 1.0, mix[2]) else mix[0]]
	var kind := _roll(place[lane.key])
	thing.mesh = RocketFactory.scene(kind)
	thing.drift = 0.0
	thing.spin = Vector3.ZERO
	thing.rotation = Vector3(0, randf_range(-0.5, 0.5), 0)
	match kind:
		RocketFactory.Scene.PLANE, RocketFactory.Scene.WHALE:
			# they look to the right and fly towards the middle
			thing.rotation.y += PI if side > 0.0 else 0.0
			thing.drift = -side * randf_range(0.15, 0.4)
		RocketFactory.Scene.SATELLITE, RocketFactory.Scene.TEAPOT, RocketFactory.Scene.ROCK, RocketFactory.Scene.STAR:
			thing.rotation.z = randf_range(-0.6, 0.6)
			thing.spin = Vector3(0, randf_range(-0.7, 0.7), randf_range(-0.3, 0.3)) / thing.scale.x
		RocketFactory.Scene.STATION, RocketFactory.Scene.RINGED:
			thing.rotation = Vector3(randf_range(0.3, 0.6), 0, randf_range(-0.4, 0.4))
			thing.spin.y = 0.2
		RocketFactory.Scene.BEADS, RocketFactory.Scene.CRYSTAL, RocketFactory.Scene.COMET:
			thing.rotation.z = randf_range(-0.5, 0.5)
		RocketFactory.Scene.BALLOON:
			thing.spin.y = 0.25


static func _roll(weights: Dictionary) -> RocketFactory.Scene:
	var total := 0.0
	for weight: float in weights.values():
		total += weight
	var left := randf() * total
	for kind: RocketFactory.Scene in weights:
		left -= weights[kind]
		if left <= 0.0:
			return kind
	return weights.keys()[0]


func _make_many(count: int, mesh: Mesh, paint: Material, has_colors := false) -> MultiMeshInstance3D:
	var many := MultiMeshInstance3D.new()
	many.multimesh = MultiMesh.new()
	many.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	many.multimesh.use_colors = has_colors
	many.multimesh.mesh = mesh
	many.multimesh.instance_count = count
	many.material_override = paint
	add_child(many)
	return many


func _mood(mix: Array, key: String) -> Color:
	return RocketPlaces.ALL[mix[0]][key].lerp(RocketPlaces.ALL[mix[1]][key], smoothstep(0.0, 1.0, mix[2]))


func _show(_delta: float, speed: float) -> void:
	var mix := mix_at(climbed)
	var sky := _mood(mix, "sky")
	_environment.background_color = sky
	_environment.fog_light_color = sky
	_environment.ambient_light_color = _mood(mix, "ambient")
	_sun.light_color = _mood(mix, "sun")

	var first: Dictionary = RocketPlaces.ALL[mix[0]]
	var second: Dictionary = RocketPlaces.ALL[mix[1]]
	var lit := lerpf(first.stars, second.stars, mix[2])
	_stars.visible = lit > 0.02
	if _stars.visible:
		var half := _reach(STARS_AT) * 1.05
		var wide := view.x * (eye.z - STARS_AT) / eye.z * 1.05
		for i in _star_count:
			var spot := _spots[i]
			var y := eye.y + half - fposmod(spot.y * half * 2.0 + climbed * 0.35, half * 2.0)
			var size := (0.16 + spot.z * 0.26) * clampf(lit * 1.6 - spot.w * 0.6, 0.0, 1.0) * (1.0 + 0.3 * sin(_time * 3.0 + spot.w * 40.0))
			_stars.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(size, size, 0.05)), Vector3((spot.x * 2.0 - 1.0) * wide, y, STARS_AT)))

	var thick := lerpf(first.puffs, second.puffs, mix[2])
	var puff := _mood(mix, "puff")
	_puffs.visible = thick > 0.01
	if _puffs.visible:
		for i in _puff_count:
			var spot := _spots[i]
			var z := lerpf(-34.0, -9.0, spot.z)
			var size := clampf(thick * 1.7 - spot.w * 1.4, 0.0, 1.0) * lerpf(1.1, 2.1, spot.x)
			var half := _reach(z) + 3.0
			var y := eye.y + half - fposmod(spot.y * half * 2.0 + climbed, half * 2.0)
			var x := (spot.x * 2.0 - 1.0) * view.x * (eye.z - z) / eye.z * 1.1 + sin(_time * 0.12 + spot.w * TAU)
			_puffs.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(size * 1.4, size, size)), Vector3(x, y, z)))
			_puffs.multimesh.set_instance_color(i, puff.darkened(spot.w * 0.1))

	# lines in the air show how fast it goes
	var rush := clampf((speed - 2.0) / 8.0, 0.0, 1.0)
	_streaks.visible = rush > 0.02
	if _streaks.visible:
		_streak_paint.albedo_color = puff.lightened(0.2)
		var sbasis := Basis.from_scale(Vector3(0.03, 0.4 + rush * 1.3, 0.03))
		for i in _streak_count:
			var spot := _spots[i]
			var half := view.y + 2.0
			var y := eye.y + half - fposmod(spot.y * half * 2.0 + climbed * (2.2 + spot.w), half * 2.0)
			var x := (1.6 + spot.x * (view.x - 1.4)) * (1.0 if i % 2 else -1.0)
			_streaks.multimesh.set_instance_transform(i, Transform3D(sbasis, Vector3(x, y, -1.0 - spot.z * 2.0)))
