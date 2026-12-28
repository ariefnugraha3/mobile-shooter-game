class_name TinSignal
extends Cartridge

# the box at the top of a toy shunting yard. wagons roll in from above, four switches send each
# to the siding whose sign shows what it carries. a full train leaves and its sign changes

signal state_changed(state: State)
signal pause_changed(paused: bool)
signal announced(text: String)
signal noted(text: String)

enum State { MENU, PLAYING, OVER }
enum Phase { SORTING, CLEARING, TRAVEL, LOST }

const MAX_DELTA := 0.05
const LAMPS := 3
const TRAINS_PER_YARD := 4
const YARDS_PER_TIER := 2
const TRAINS_BY_SIDINGS := {2: 3, 3: 4, 4: 4, 5: TRAINS_PER_YARD}
const WAGON_POINTS := 10
const TRAIN_POINTS := 100
const STREAK_BONUS := 0.25
const STREAK_MAX := 8
const TRAVEL_TIME := 7.0
const LOST_TIME := 1.8
# wagons brought home before the instructions stop, plus brief coaching on each new branch tier
const TEACH := 6
const TIER_TEACH := 2
const DEMO_TRAINS := 6

# the camera looks down this steeply, and sees at least this much to either side of the sidings
const TILT := 0.977
const HALF_WIDTH := 5.8
const BOTTOM := YardPlan.END + 0.4
# what has to fit below the status strip
const TOP := YardPlan.LEVELS[0] - 4.4

const EASE_IN_TIME := 0.8
const EASE_IN_FROM := 0.15

var state := State.MENU
var phase := Phase.SORTING
var paused := false
var traffic: Traffic
var lamps := LAMPS
var points := 0
var streak := 0
var home := 0
var trains := 0
# sent off from the present yard
var trains_here := 0
var yards := 0
var elapsed := 0.0
var is_new_best := false

var _number := 0
# plans grouped by siding count (2..5), worked out before the first run
var _tier_plans: Dictionary = {}
var _yards: Array[Yard] = []
var _is_clean := true
var _grew_branches := false
var _tier_teach := 0
var _run_difficulty: Difficulty.Level = Difficulty.DEFAULT
var _travel := 0.0
var _lost_left := 0.0
var _hurt := 0.0
var _trauma := 0.0
var _ease_in_left := 0.0
var _puff := 0.0
var _bot := SignalBot.new()
# from the middle of a yard to the camera, and the upper edge of the picture
var _eye := Vector3.ZERO
var _top := -12.0
var _air := CPUParticles3D.new()

@onready var audio: AudioSynth = console.audio
@onready var pad: SwitchPad = console.pad
@onready var ground: YardGround = %Ground
@onready var vfx: Vfx = %Vfx
@onready var _camera: Camera3D = %Camera3D
@onready var _sun: DirectionalLight3D = %Sun
@onready var _environment: Environment = (%WorldEnvironment as WorldEnvironment).environment
@onready var _entities: Node3D = %Entities


func _ready() -> void:
	ground.build()
	vfx.build()
	ground.arrived.connect(func() -> void: announced.emit(ground.place_name()))
	for sidings: int in YardPlan.TIERS:
		var list: Array[YardPlan] = []
		for i in (YardPlan.TIERS[sidings] as Array).size():
			var plan := YardPlan.new(i, sidings)
			list.append(plan)
			for track in plan.tracks.size():
				YardFactory.lead(plan, track)
		_tier_plans[sidings] = list
	for i in 2:
		var yard := Yard.new()
		_entities.add_child(yard)
		yard.build()
		_yards.append(yard)
	_build_air()
	_camera.get_viewport().size_changed.connect(_frame)
	_frame()
	_number = 0
	ground.reset(YardPlan.END + 6.0, randi() % YardPlaces.ALL.size())
	for i in 2:
		ground.set_plan(_number + i, _plan_for(_number + i, 0))
	_yards[0].visible = false
	_yards[1].visible = false
	_open_yard(_plan_for(_number, 0))
	ground.fill(_top - _number * YardPlan.DISTANCE)
	_begin()
	_set_state(State.MENU)
	_move_world(0.0)


func _process(delta: float) -> void:
	_trauma = maxf(_trauma - minf(delta, MAX_DELTA) * 2.6, 0.0)
	var shake := _trauma * _trauma * 0.45
	_camera.h_offset = randf_range(-shake, shake)
	_camera.v_offset = randf_range(-shake, shake)


func _physics_process(delta: float) -> void:
	delta = minf(delta, MAX_DELTA)
	if state == State.MENU:
		_bot.think(traffic, delta)
		traffic.sent = mini(traffic.sent, DEMO_TRAINS)
		lamps = LAMPS
		_run(delta, _bot.wanted)
	elif is_simulating():
		_ease_in_left = maxf(_ease_in_left - delta, 0.0)
		step(delta * lerpf(1.0, EASE_IN_FROM, _ease_in_left / EASE_IN_TIME))


func step(delta: float) -> void:
	elapsed += delta
	_run(delta, pad.sides())


func is_simulating() -> bool:
	return state == State.PLAYING and not paused


func score() -> int:
	return points


func worth() -> float:
	return 1.0 + STREAK_BONUS * mini(streak, STREAK_MAX)


static func sidings_for_yard(yard_index: int) -> int:
	return clampi(YardPlan.MIN_SIDINGS + yard_index / YARDS_PER_TIER, YardPlan.MIN_SIDINGS, YardPlan.SIDINGS)


func max_lamps() -> int:
	return int(Difficulty.pick(_run_difficulty, 4, LAMPS, 2))


func _sidings_for_stage(yard_index: int) -> int:
	var start_branches := int(Difficulty.pick(_run_difficulty, YardPlan.MIN_SIDINGS, YardPlan.MIN_SIDINGS, 3))
	var per_tier := int(Difficulty.pick(_run_difficulty, 3, YARDS_PER_TIER, 1))
	return clampi(start_branches + yard_index / per_tier, YardPlan.MIN_SIDINGS, YardPlan.SIDINGS)


func trains_needed() -> int:
	return TRAINS_BY_SIDINGS.get(traffic.plan.siding_count, TRAINS_PER_YARD) if traffic else TRAINS_PER_YARD


# the first few wagons come with instructions, and briefly again when a new branch tier unlocks
func is_teaching() -> bool:
	return state == State.PLAYING and (home < TEACH or _tier_teach > 0)


# the first switch that lies wrong for the wagon in front, -1 for none
func switch_to_flip() -> int:
	var nearest := INF
	var found := -1
	var busy := {}
	var turns := []
	for cut in traffic.cuts:
		for turn: Array in traffic.turns_ahead(cut):
			turns.append([turn[2] / cut.speed, turn[0], turn[1]])
	turns.sort_custom(_cmp_turn_asc)
	for turn: Array in turns:
		if not busy.has(turn[1]) and traffic.points[turn[1]] != turn[2] and turn[0] < nearest:
			nearest = turn[0]
			found = turn[1]
		busy[turn[1]] = true
	return found


func press_start() -> void:
	if state == State.PLAYING:
		set_paused(not paused)
	else:
		start_run()


func suspend() -> void:
	set_paused(true)


func go_back() -> bool:
	if is_simulating():
		set_paused(true)
		return true
	return false


# goes on in the yard in the picture, or in the one on its way there
func start_run() -> void:
	if state == State.PLAYING:
		return
	pad.reset()
	audio.play(&"upgrade")
	vfx.reset()
	_run_difficulty = difficulty
	_begin()
	_set_state(State.PLAYING)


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


func _begin() -> void:
	lamps = max_lamps()
	points = 0
	streak = 0
	home = 0
	trains = 0
	yards = 0
	elapsed = 0.0
	is_new_best = false
	_hurt = 0.0
	_trauma = 0.0
	_ease_in_left = 0.0
	_grew_branches = false
	_tier_teach = 0
	var start_sidings := _sidings_for_stage(0)
	if traffic != null and traffic.plan.siding_count == start_sidings:
		ground.set_plan(_number + 1, _plan_for(_number + 1, 1))
		_open_yard(traffic.plan)
		if phase != Phase.TRAVEL:
			phase = Phase.SORTING
		traffic.is_open = phase == Phase.SORTING
	else:
		_number = 0
		phase = Phase.SORTING
		ground.reset(YardPlan.END + 6.0, ground.place())
		ground.set_plan(0, _plan_for(0, 0))
		ground.set_plan(1, _plan_for(1, 1))
		_yards[0].visible = false
		_yards[1].visible = false
		_open_yard(_plan_for(0, 0))
		ground.fill(_top)
		_move_world(0.0)
		traffic.is_open = true


func _plan_for(number: int, yard_stage: int) -> YardPlan:
	var list: Array[YardPlan] = _tier_plans[_sidings_for_stage(yard_stage)]
	return list[posmod(number, list.size())]


func _open_yard(plan: YardPlan, animate_pad := false) -> void:
	var before := traffic
	traffic = Traffic.new()
	traffic.apply_difficulty(_run_difficulty)
	traffic.setup(plan)
	traffic.sent = trains
	if before:
		traffic.points = before.points.duplicate()
	trains_here = 0
	_is_clean = true
	_set_run_in()
	_yards[_number % 2].open(traffic, _number)
	_yards[_number % 2].visible = true
	if pad:
		pad.set_active_count(plan.switch_count, animate_pad)


func _run(delta: float, wanted: Array[int]) -> void:
	traffic.step(delta, wanted)
	_tell()
	match phase:
		Phase.SORTING:
			if trains_here >= trains_needed():
				phase = Phase.CLEARING
				traffic.is_open = false
				traffic.coming = null
		Phase.CLEARING:
			if not traffic.is_rolling() and not traffic.sidings.any(func(one: Traffic.Siding) -> bool: return one.is_leaving):
				_move_on()
		Phase.TRAVEL:
			_travel = minf(_travel + delta / TRAVEL_TIME, 1.0)
			if _travel >= 1.0:
				phase = Phase.SORTING
				traffic.is_open = true
				_yards[(_number + 1) % 2].visible = false
				_sound(&"bell")
				if _grew_branches and state == State.PLAYING:
					_grew_branches = false
					_tier_teach = TIER_TEACH
					noted.emit("%d TRACKS!" % traffic.plan.siding_count)
		Phase.LOST:
			_lost_left -= delta
			if _lost_left <= 0.0:
				_finish()
	_move_world(delta)
	_make_noise(delta)


func _tell() -> void:
	var yard := _yards[_number % 2]
	for i in traffic.thrown:
		yard.pop(i)
		_sound(&"clack", randf_range(0.94, 1.06))
	for cut in traffic.parked:
		home += cut.count
		_tier_teach = maxi(_tier_teach - cut.count, 0)
		points += roundi(cut.count * WAGON_POINTS * worth() / 5.0) * 5
		vfx.spark(yard.spot(cut), Goods.COLORS[cut.kind], 1.2)
		_sound(&"link")
	for i in traffic.departed:
		trains += 1
		trains_here += 1
		var won := roundi(TRAIN_POINTS * worth() / 5.0) * 5
		points += won
		streak += 1
		noted.emit("TRAIN +%d" % won)
		_sound(&"toot", 1.0 + mini(streak, 6) * 0.04)
	for cut in traffic.strays:
		_lose("WRONG TRACK", [cut])
	for i in range(0, traffic.crashed.size(), 2):
		_lose("CRASH!", [traffic.crashed[i], traffic.crashed[i + 1]])


func _lose(why: String, cuts: Array) -> void:
	for cut: Traffic.Cut in cuts:
		vfx.burst(_yards[_number % 2].spot(cut), Goods.COLORS[cut.kind], 1.3)
		_yards[_number % 2].toss(cut)
	streak = 0
	_is_clean = false
	if state != State.PLAYING or phase == Phase.LOST:
		return
	lamps -= 1
	_hurt = 1.0
	_trauma = 1.0
	_sound(&"crash")
	_sound(&"hurt")
	announced.emit(why)
	if lamps <= 0:
		phase = Phase.LOST
		traffic.is_open = false
		traffic.coming = null
		_lost_left = LOST_TIME
		_sound(&"game_over")


func _move_on() -> void:
	var prev_sidings := traffic.plan.siding_count
	if state == State.PLAYING:
		yards += 1
		if _is_clean and lamps < max_lamps():
			lamps += 1
			noted.emit("CLEAN DEPOT\nLAMP BACK")
		elif _is_clean:
			noted.emit("CLEAN DEPOT")
	_sound(&"upgrade")
	_number += 1
	var next_stage := yards if state == State.PLAYING else 0
	var after_stage := yards + 1 if state == State.PLAYING else 0
	var next_plan := _plan_for(_number, next_stage)
	_grew_branches = next_plan.siding_count > prev_sidings
	ground.travel()
	ground.set_plan(_number, next_plan)
	ground.set_plan(_number + 1, _plan_for(_number + 1, after_stage))
	_open_yard(next_plan, state == State.PLAYING)
	traffic.is_open = false
	phase = Phase.TRAVEL
	_travel = 0.0


func _move_world(delta: float) -> void:
	var pointed := switch_to_flip() if is_teaching() else -1
	for i in 2:
		if _yards[i].visible:
			_yards[i].step(delta, pointed if i == _number % 2 else -1)
	_smoke(delta)
	var z := -(_number - (1.0 - smoothstep(0.0, 1.0, _travel) if phase == Phase.TRAVEL else 0.0)) * YardPlan.DISTANCE
	_camera.position = _eye + Vector3(0, 0, z)
	ground.step(_top + z, z)
	_sun.light_color = ground.mood(z, "sun")
	_environment.ambient_light_color = ground.mood(z, "ambient")
	_environment.background_color = ground.mood(z, "ground")
	var mix := ground.mix_at(z)
	var place: Dictionary = YardPlaces.ALL[mix[1] if mix[2] > 0.5 else mix[0]]
	_air.position = Vector3(0, 8.0, z)
	var air_on: bool = place.has("air") and absf(mix[2] - 0.5) > 0.3
	_air.emitting = air_on
	_air.visible = air_on
	_hurt = maxf(_hurt - delta * 2.4, 0.0)
	console.set_hurt(_hurt if state == State.PLAYING else 0.0)


func _smoke(delta: float) -> void:
	_puff -= delta
	if _puff > 0.0:
		return
	_puff = 0.14
	for i in traffic.sidings.size():
		var siding := traffic.sidings[i]
		if siding.is_leaving and siding.away < 5.0:
			var at := Vector3(traffic.plan.siding_pos_x(i), 1.9, Yard.ENGINE_Z + siding.away + 0.6)
			vfx.spark(_yards[_number % 2].to_global(at), Color("e8e4d8"), 1.7)


func _make_noise(_delta: float) -> void:
	if state != State.PLAYING:
		return
	var rolling := 0.0
	for cut in traffic.cuts:
		if cut.mode == Traffic.Mode.ROLLING:
			rolling += 0.22 * cut.count
	audio.sustain(&"rumble", 1.0 + traffic.sent * 0.006, minf(rolling, 0.8))


func _finish() -> void:
	audio.stop_loops()
	is_new_best = console.save.record(id, score())
	_set_state(State.OVER)


# the demo behind the title is silent
func _sound(sound: StringName, pitch := 1.0) -> void:
	if state == State.PLAYING:
		audio.play(sound, pitch)


func _set_state(next: State) -> void:
	state = next
	state_changed.emit(next)


func on_picture(at: Vector3) -> Vector2:
	return _camera.unproject_position(at)


# the lower edge of the picture ends just below the sidings. a tall picture shows more of the
# line above, a wide one moves back until the first switch fits
func _frame() -> void:
	var size := _camera.get_viewport().get_visible_rect().size
	if size.x < 1.0 or size.y < 1.0:
		return
	var slope := tan(deg_to_rad(_camera.fov) * 0.5)
	var up := atan(slope * size.y / size.x)
	var strip := atan(slope * size.y / size.x * (1.0 - GameHud.STRIP_HEIGHT * 2.0 / size.y))
	var wide := HALF_WIDTH
	for i in 2:
		var away := wide / slope / cos(up)
		_eye = Vector3(0, away * sin(TILT + up), BOTTOM + away * cos(TILT + up))
		var seen := BOTTOM - (_eye.z - _eye.y / tan(TILT - strip))
		if seen >= BOTTOM - TOP:
			break
		wide *= (BOTTOM - TOP) / seen
	_top = _eye.z - _eye.y / tan(TILT - up)
	_camera.rotation = Vector3(-TILT, 0, 0)
	if traffic:
		_set_run_in()


# wagons enter above the picture
func _set_run_in() -> void:
	traffic.run_in = maxf(9.0, YardPlan.LEVELS[0] - _top + 1.4)


func _build_air() -> void:
	_air.emitting = false
	_air.visible = false
	_air.amount = maxi(8, roundi(60 * GraphicsQuality.active_particle_scale()))
	_air.lifetime = 2.6
	_air.mesh = MeshFactory.cube(0.12)
	_air.material_override = MaterialFactory.unshaded_vertex()
	_air.color = Color("dfe6ee")
	_air.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_air.emission_box_extents = Vector3(9.0, 1.0, 14.0)
	_air.direction = Vector3(-0.3, -1.0, 0.2)
	_air.initial_velocity_min = 2.5
	_air.initial_velocity_max = 4.0
	_air.gravity = Vector3.ZERO
	_entities.add_child(_air)


static func _cmp_turn_asc(a: Array, b: Array) -> bool:
	return a[0] < b[0]
