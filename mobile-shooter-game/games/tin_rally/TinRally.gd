class_name TinRally
extends Cartridge

# race the clock down an endless road. every checkpoint buys time, a little less each

signal state_changed(state: State)
signal pause_changed(paused: bool)
signal counted(number: int)
signal gate_passed(seconds: int, repaired: bool)
signal near_missed(points: int)
signal crashed

enum State { MENU, COUNTDOWN, RACING, COASTING, WRECKED, OVER }

const MAX_DELTA := 0.05
const TOP_SPEED := 46.0
const PULL := 15.0
const BRAKING := 34.0
const ROLLING := 5.0
const MAX_YAW := 0.26
# how hard bends push the car outwards. on the tightest one, flat out, full lock just holds
const PUSH := 0.4
const SOFT_TOP_SPEED := 17.0
const SOFT_DRAG := 30.0
const WALL := 10.0
const KMH := 4.0

const START_TIME := 30.0
const MAX_HP := 5
const WRECK_TIME := 1.15
const WRECK_DRAG := 28.0
const GATE_GAP := 800.0
# average speed the clock asks for, first gate and in the long run. the second is
# more than traffic ever allows, so every run ends
const PACE_FROM := 30.0
const PACE_TO := 47.0
const PACE_GATES := 6.0
const TICK_FROM := 5.0
const COUNT_TIME := 0.75

const TRAFFIC := 16
const MISS_GAP := 0.8
const MISS_POINTS := 50
const MISS_CHAIN_TIME := 4.0
const MISS_CHAIN_MAX := 8
const EASE_IN_TIME := 0.8
const EASE_IN_FROM := 0.15
const DEMO_SPEED := 30.0
const REBASE_AT := 4000.0

var state := State.MENU
var paused := false
var track: RallyTrack
# along the road and to the right of its middle
var distance := 24.0
var x := 0.0
var speed := 0.0
var yaw := 0.0
var time_left := START_TIME
var hp := MAX_HP
var is_wrecked := false
var gates := 0
var misses := 0
var bonus := 0
var elapsed := 0.0
var top_speed := 0.0
var is_new_best := false

var _start := 0.0
var _gate_at := 0.0
var _next_spawn := 0.0
var _count_left := 0.0
var _chain := 0
var _chain_left := 0.0
var _ease_in_left := 0.0
var _trauma := 0.0
var _dust_left := 0.0
var _smoke_left := 0.0
var _wreck_left := 0.0
var _clean_leg := true
var _camera_x := 0.0
var _traffic: ObjectPool
var _backdrop := MeshInstance3D.new()
var _backdrop_paint := StandardMaterial3D.new()
var _air := CPUParticles3D.new()

@onready var audio: AudioSynth = console.audio
@onready var pad: WheelPad = console.pad
@onready var road: RallyRoad = %RallyRoad
@onready var car: RallyCar = %Car
@onready var vfx: Vfx = %Vfx
@onready var _gate: MeshInstance3D = %Gate
@onready var _camera: Camera3D = %Camera3D
@onready var _sun: DirectionalLight3D = %Sun
@onready var _environment: Environment = (%WorldEnvironment as WorldEnvironment).environment


func _ready() -> void:
	road.build()
	vfx.build()
	for kind: CarFactory.Kind in CarFactory.SPECS:
		CarFactory.traffic(kind)
	_traffic = ObjectPool.new(_make_traffic, %Entities, TRAFFIC, false)
	_gate.mesh = CarFactory.gate(RallyTrack.HALF_WIDTH)
	_gate.material_override = MaterialFactory.lit()
	_build_backdrop()
	track = RallyTrack.new(randi())
	track.extend_to(distance + RallyRoad.AHEAD * 1.5, 0.0)
	road.reset(track, randi() % RallyPlaces.ALL.size())
	_reset()
	speed = DEMO_SPEED
	_set_state(State.MENU)


func _process(delta: float) -> void:
	_trauma = maxf(_trauma - minf(delta, MAX_DELTA) * 2.2, 0.0)
	var shake := _trauma * _trauma * 0.5
	_camera.h_offset = randf_range(-shake, shake)
	_camera.v_offset = randf_range(-shake, shake)


func _physics_process(delta: float) -> void:
	delta = minf(delta, MAX_DELTA)
	if state == State.MENU:
		var steer := RallyDriver.steer(self)
		_drive(delta, steer, speed < DEMO_SPEED, RallyDriver.must_brake(self))
		_move_world(delta)
	elif is_simulating():
		_ease_in_left = maxf(_ease_in_left - delta, 0.0)
		step(delta * lerpf(1.0, EASE_IN_FROM, _ease_in_left / EASE_IN_TIME))


func step(delta: float) -> void:
	if state == State.COUNTDOWN:
		_count_down(delta)
		return
	if state == State.WRECKED:
		_step_wrecked(delta)
		return
	elapsed += delta
	var is_out := state == State.COASTING
	_drive(delta, pad.wheel.value, pad.gas.is_held and not is_out, pad.brake.is_held)
	_move_world(delta)
	_meet_traffic(delta)
	if state == State.WRECKED:
		return
	_pass_gate()
	_emit_damage_smoke(delta)
	_hum()
	if is_out:
		if speed < 1.0:
			_end_run()
		return
	var before := ceili(time_left)
	time_left = maxf(time_left - delta, 0.0)
	if time_left <= 0.0:
		audio.play(&"game_over")
		_set_state(State.COASTING)
	elif time_left < TICK_FROM and ceili(time_left) != before:
		audio.play(&"tick")


func traffic() -> Array[Node]:
	return _traffic.active


func is_simulating() -> bool:
	return state != State.MENU and state != State.OVER and not paused


func score() -> int:
	return int(distance - _start) + bonus


func gate_progress() -> float:
	return 1.0 - (_gate_at - distance) / GATE_GAP


# 0 at the start, towards 1 on long runs
func hardness() -> float:
	return 1.0 - exp(-gates / (PACE_GATES * float(diff(1.35, 1.0, 0.75))))


func max_hp() -> int:
	return int(diff(6, MAX_HP, 4))


func is_off_road() -> bool:
	return absf(x) > RallyTrack.HALF_WIDTH + 0.2


# seconds the given gate is worth
static func gate_time(number: int) -> float:
	return GATE_GAP / lerpf(PACE_TO, PACE_FROM, exp(-(number - 1) / PACE_GATES))


func press_start() -> void:
	match state:
		State.MENU, State.OVER:
			start_run()
		_:
			set_paused(not paused)


func suspend() -> void:
	set_paused(true)


func go_back() -> bool:
	if is_simulating():
		set_paused(true)
		return true
	return false


func start_run() -> void:
	if state != State.MENU and state != State.OVER:
		return
	_reset()
	pad.reset()
	audio.play(&"upgrade")
	_count_left = COUNT_TIME * 4.0
	_set_state(State.COUNTDOWN)


func set_paused(value: bool) -> void:
	if paused == value or (value and not is_simulating()):
		return
	paused = value
	pad.reset()
	audio.stop_loops()
	vfx.set_frozen(value)
	_air.speed_scale = 0.0 if value else 1.0
	if not value:
		_ease_in_left = EASE_IN_TIME
	pause_changed.emit(value)


# a new race starts wherever the last one ended, the road is already there
func _reset() -> void:
	_start = distance
	_traffic.release_all()
	vfx.reset()
	x = 0.0
	yaw = 0.0
	speed = 0.0
	time_left = float(diff(36.0, START_TIME, 25.0))
	hp = max_hp()
	is_wrecked = false
	gates = 0
	misses = 0
	bonus = 0
	elapsed = 0.0
	top_speed = 0.0
	is_new_best = false
	_gate_at = _start + GATE_GAP
	_next_spawn = _start + RallyRoad.AHEAD
	_chain = 0
	_chain_left = 0.0
	_ease_in_left = 0.0
	_trauma = 0.0
	_smoke_left = 0.0
	_wreck_left = 0.0
	_clean_leg = true
	_camera_x = 0.0
	car.repair()
	_move_world(0.0)


func _count_down(delta: float) -> void:
	var before := ceili(_count_left / COUNT_TIME)
	_count_left -= delta
	var now := ceili(_count_left / COUNT_TIME)
	if now != before and now > 0:
		audio.play(&"tick")
		counted.emit(now)
	elif now <= 0:
		audio.play(&"go")
		counted.emit(0)
		_set_state(State.RACING)
	audio.sustain(&"engine", 0.72 + (0.42 if pad.gas.is_held else 0.0), 0.75 if pad.gas.is_held else 0.45)
	car.pose(pad.wheel.value, 0.0, 0.0, pad.brake.is_held, 0.0, delta)


func _drive(delta: float, steer: float, gas: bool, brake: bool) -> void:
	var before := speed
	if brake:
		speed -= BRAKING * delta
	elif gas:
		speed += PULL * (1.05 - speed / TOP_SPEED) * delta
	else:
		speed -= ROLLING * delta
	if is_off_road() and speed > SOFT_TOP_SPEED:
		speed = maxf(speed - SOFT_DRAG * delta, SOFT_TOP_SPEED)
	speed = clampf(speed, 0.0, TOP_SPEED)
	top_speed = maxf(top_speed, speed)

	yaw = lerpf(yaw, clampf(steer, -1.0, 1.0) * MAX_YAW, minf(delta * 11.0, 1.0))
	var curve := track.curve(distance)
	x += (speed * sin(yaw) - curve * speed * speed * PUSH) * delta
	if absf(x) > WALL:
		x = signf(x) * WALL
		speed = maxf(speed - SOFT_DRAG * delta, minf(speed, 8.0))
	# the inside of a bend is shorter
	distance += speed * cos(yaw) / (1.0 - curve * x) * delta

	var bump := 1.0 if is_off_road() else 0.0
	var rattle := 1.0 if state != State.MENU and hp == 1 else 0.0
	car.pose(steer, speed, (speed - before) / maxf(delta, 0.001) * -0.06, brake, bump * minf(speed / 10.0, 1.0), delta, rattle)
	_dust_left -= delta
	if bump > 0.0 and speed > 5.0 and _dust_left <= 0.0:
		_dust_left = 0.07
		vfx.spark(car.global_transform * Vector3(randf_range(-0.8, 0.8), 0.2, 1.8), road.mood(distance, "verge").lightened(0.15), 2.0)
		_trauma = maxf(_trauma, 0.3)


func _move_world(delta: float) -> void:
	track.extend_to(distance + RallyRoad.AHEAD * 1.5, hardness())
	track.forget_before(distance - 100.0)
	road.step(distance)
	_keep_near_origin()
	car.basis = track.basis(distance, yaw * 1.5)
	car.position = track.at(distance, x)
	_gate.visible = _gate_at < distance + RallyRoad.AHEAD and state != State.MENU
	if _gate.visible:
		_gate.basis = track.basis(_gate_at)
		_gate.position = track.at(_gate_at)

	_camera_x = lerpf(_camera_x, x, 1.0 if delta == 0.0 else minf(delta * 7.0, 1.0))
	var rush := speed / TOP_SPEED
	var eye := track.at(distance - lerpf(7.6, 8.6, rush), _camera_x * 0.92, 3.7)
	_camera.look_at_from_position(eye, track.at(distance + 7.0, _camera_x * 0.76, 0.5))
	_camera.fov = lerpf(58.0, 68.0, rush * rush)
	_backdrop.position = Vector3(eye.x, eye.y - 5.0, eye.z)
	_air.position = track.at(distance + 9.0, _camera_x, 4.0)
	_set_mood()


func _set_mood() -> void:
	var sky := road.mood(distance + 60.0, "sky")
	_environment.background_color = sky
	_environment.fog_light_color = sky
	_environment.ambient_light_color = road.mood(distance, "ambient")
	_sun.light_color = road.mood(distance, "sun")
	_backdrop_paint.albedo_color = road.mood(distance + 60.0, "ridge")
	var mix := road.mix_at(distance)
	var place: Dictionary = RallyPlaces.ALL[mix[1] if mix[2] > 0.5 else mix[0]]
	var air_on: bool = place.has("air") and absf(mix[2] - 0.5) > 0.3
	_air.emitting = air_on
	_air.visible = air_on
	if air_on:
		_air.color = place.air


func _keep_near_origin() -> void:
	var here := track.at(distance)
	if maxf(absf(here.x), absf(here.z)) < REBASE_AT:
		return
	var by := Vector3(-here.x, 0, -here.z)
	track.shift(by)
	road.shift(by)


func _meet_traffic(delta: float) -> void:
	_chain_left -= delta
	if _chain_left <= 0.0:
		_chain = 0
	if distance + RallyRoad.AHEAD > _next_spawn:
		_next_spawn = distance + RallyRoad.AHEAD + lerpf(75.0, 34.0, hardness()) * float(diff(1.3, 1.0, 0.78)) * randf_range(0.7, 1.3)
		_spawn_traffic()
	for i in range(_traffic.active.size() - 1, -1, -1):
		var other: TrafficCar = _traffic.active[i]
		if not other.step(delta):
			_traffic.release(other)
			continue
		if other.is_knocked:
			continue
		var reach := CarFactory.PLAYER_HALF + other.half()
		var apart := absf(other.x - x)
		var ahead := other.s - distance
		if absf(ahead) < reach.y and apart < reach.x:
			_crash(other)
		elif not other.is_passed and ahead < -reach.y:
			other.is_passed = true
			if apart < reach.x + MISS_GAP and speed > other.speed + 6.0:
				_near_miss()


func _spawn_traffic() -> void:
	var at := distance + RallyRoad.AHEAD + 8.0
	var lane := randi_range(-1, 1)
	if traffic().any(func(other: TrafficCar) -> bool: return other.lane == lane and absf(other.s - at) < 24.0):
		return
	var car_in := _traffic.acquire() as TrafficCar
	if car_in == null:
		return
	# slow ones keep right
	var roll := randf()
	var kind := CarFactory.Kind.SEDAN
	if lane == 1 and roll < 0.25:
		kind = CarFactory.Kind.TRACTOR
	elif lane >= 0 and roll < 0.5:
		kind = CarFactory.Kind.LORRY
	elif roll < 0.7:
		kind = CarFactory.Kind.PICKUP
	car_in.activate(kind, at, lane, gates >= int(diff(4, 2, 1)) and kind != CarFactory.Kind.TRACTOR)


func _crash(other: TrafficCar) -> void:
	var side := signf(other.x - x)
	if side == 0.0:
		side = 1.0 if randf() < 0.5 else -1.0
	other.knock(side * 11.0, speed * 0.8 + 6.0)
	speed = minf(speed * 0.3, other.speed * 0.5)
	x = clampf(x - side * 0.5, -WALL, WALL)
	_chain = 0
	_clean_leg = false
	hp = maxi(hp - 1, 0)
	car.flash()
	crashed.emit()
	if hp <= 0:
		_wreck(side)
		return
	_trauma = 1.0
	vfx.burst(track.at(other.s, (other.x + x) * 0.5, 0.9), Color("ffd27a"), 1.3)
	audio.play(&"crash")


func _wreck(side: float) -> void:
	is_wrecked = true
	_wreck_left = WRECK_TIME
	_trauma = 1.35
	audio.stop_loops()
	audio.play(&"explosion")
	car.wreck(side)
	var at := track.at(distance, x, 0.9)
	vfx.burst(at, Color("2f6f8f"), 1.6)
	vfx.burst(at + Vector3(0, 0.3, 0), Color("ffd27a"), 1.5)
	vfx.burst(at + Vector3(0, 0.5, 0), Color("464a50"), 1.8)
	_set_state(State.WRECKED)


func _step_wrecked(delta: float) -> void:
	speed = maxf(speed - WRECK_DRAG * delta, 0.0)
	var curve := track.curve(distance)
	distance += speed * cos(yaw) / (1.0 - curve * x) * delta
	car.pose(0.0, speed, 0.0, false, 0.0, delta)
	_move_world(delta)
	for i in range(_traffic.active.size() - 1, -1, -1):
		var other: TrafficCar = _traffic.active[i]
		if not other.step(delta):
			_traffic.release(other)
	_smoke_left -= delta
	if _smoke_left <= 0.0:
		_smoke_left = 0.09
		vfx.spark(car.global_transform * Vector3(randf_range(-0.4, 0.4), 0.9, -1.2), Color("3c4046"), 2.4)
		vfx.spark(car.global_transform * Vector3(randf_range(-0.3, 0.3), 0.8, -1.1), Color("ffb830"), 1.4)
	_wreck_left -= delta
	if _wreck_left <= 0.0:
		audio.play(&"game_over")
		_end_run()


func _emit_damage_smoke(delta: float) -> void:
	if hp > 2:
		return
	_smoke_left -= delta
	if _smoke_left > 0.0:
		return
	_smoke_left = 0.07 if hp == 1 else 0.14
	var hood := car.global_transform * Vector3(randf_range(-0.35, 0.35), 0.85, -1.25)
	vfx.spark(hood, Color("464a50"), 2.0 if hp == 1 else 1.5)
	if hp == 1 and randf() < 0.45:
		vfx.spark(hood, Color("ffb830"), 1.2)


func _near_miss() -> void:
	misses += 1
	_chain = mini(_chain + 1, MISS_CHAIN_MAX)
	_chain_left = MISS_CHAIN_TIME
	bonus += MISS_POINTS * _chain
	audio.play(&"pass")
	near_missed.emit(MISS_POINTS * _chain)


# rolling over the line with an empty clock still counts
func _pass_gate() -> void:
	if distance < _gate_at:
		return
	gates += 1
	var seconds := gate_time(gates) * float(diff(1.15, 1.0, 0.88))
	time_left += seconds
	var repaired := _clean_leg and hp < max_hp()
	if repaired:
		hp += 1
	_clean_leg = true
	_gate_at += GATE_GAP
	road.travel()
	audio.play(&"upgrade")
	gate_passed.emit(roundi(seconds), repaired)
	if state == State.COASTING:
		_set_state(State.RACING)


func _hum() -> void:
	var gear := mini(int(speed / 11.5), 3)
	var revs := (speed - gear * 11.5) / 11.5
	audio.sustain(&"engine", 0.75 + gear * 0.16 + revs * 0.75, 1.0 if pad.gas.is_held else 0.6)
	var braking := pad.brake.is_held and speed > 10.0
	var rumble_lvl := clampf(speed / 12.0, 0.0, 1.0) if is_off_road() else (0.55 if braking else 0.0)
	audio.sustain(&"rumble", 1.35 if braking and not is_off_road() else (0.8 + speed * 0.02), rumble_lvl)


func _end_run() -> void:
	audio.stop_loops()
	is_new_best = console.save.record(id, score())
	_set_state(State.OVER)


func _set_state(next: State) -> void:
	state = next
	state_changed.emit(next)


func _make_traffic() -> Node:
	var node := TrafficCar.new()
	node.setup(self)
	return node


# distant ridges all around, they move with the camera
func _build_backdrop() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.02
	var st := MeshFactory.begin()
	for layer in 2:
		var radius := 225.0 - layer * 8.0
		var tone := Color.WHITE if layer else Color(1.12, 1.12, 1.12)
		for i in 40:
			var points: Array[Vector3] = []
			for k: int in [i, i + 1]:
				var angle := TAU * k / 40.0
				var out := Vector3(sin(angle), 0, cos(angle)) * radius
				var peak := 13.0 + noise.get_noise_2d(cos(angle) * 160.0 + layer * 90.0, sin(angle) * 160.0) * 22.0 - layer * 5.0
				points.append(out + Vector3.DOWN * 40.0)
				points.append(out + Vector3.UP * maxf(peak, 2.0))
			var behind := points[0] * 2.0
			MeshFactory.tri(st, points[0], points[1], points[3], tone, behind)
			MeshFactory.tri(st, points[0], points[3], points[2], tone, behind)
	_backdrop.mesh = st.commit()
	_backdrop_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_backdrop_paint.vertex_color_use_as_albedo = true
	_backdrop_paint.disable_fog = true
	_backdrop.material_override = _backdrop_paint
	%Entities.add_child(_backdrop)

	_air.emitting = false
	_air.visible = false
	_air.amount = maxi(8, roundi(50 * GraphicsQuality.active_particle_scale()))
	_air.lifetime = 1.6
	_air.mesh = MeshFactory.cube(0.1)
	_air.material_override = MaterialFactory.unshaded_vertex()
	_air.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_air.emission_box_extents = Vector3(12.0, 5.0, 16.0)
	_air.direction = Vector3(-0.3, -1.0, 0.2)
	_air.initial_velocity_min = 2.0
	_air.initial_velocity_max = 4.0
	_air.gravity = Vector3.ZERO
	%Entities.add_child(_air)
