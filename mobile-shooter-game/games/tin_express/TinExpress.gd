class_name TinExpress
extends Cartridge

# drive a tin steam train from stop to stop. every stop buys time, a precise one buys more.
# braking hard or taking a bend too fast costs time and the riders' hats

signal state_changed(state: State)
signal pause_changed(paused: bool)
signal announced(text: String)
signal noted(text: String)

enum State { MENU, PLAYING, OVER }
enum Phase { LAYING, BOARDING, RUNNING, STALLED }
enum Mark { PERFECT, GOOD, FAIR }

const MAX_DELTA := 0.05
# steam: units per second squared with an empty train, and the speed each notch ends at
const PULL := [0.0, 1.5, 2.3, 3.2]
const TOP := [0.0, 7.5, 13.0, 18.5]
const DRAG := 0.12
const GRAVITY := 9.0
const BRAKE := 5.8
# seconds the brake needs to follow the lever
const BRAKE_LAG := 0.22
# what each wagon adds to the load, for steam and for the brake
const LOAD := 0.1
const BRAKE_LOAD := 0.04
const WHISTLE_COST := 0.65

# what riders put up with, braking and sideways
const SOFT_BRAKE := 3.3
const SOFT_SIDE := 2.6
const FORCE_LAG := 0.12
const JOLT_COST := 3.0

# where a stop counts: this far before and past the mark
const SHORT := 11.0
const LONG := 4.0
const PERFECT_AT := 0.5
const GOOD_AT := 1.5
const REST_TIME := 0.3
const BOARD_TIME := 1.0
const MARK_TIME := {Mark.PERFECT: 5.0, Mark.GOOD: 2.0, Mark.FAIR: 0.0}
const MARK_POINTS := {Mark.PERFECT: 200, Mark.GOOD: 80, Mark.FAIR: 0}
const HAT_POINTS := 30
const STREAK_BONUS := 0.25
const STREAK_MAX := 8

const START_TIME := 14.0
const MAX_TIME := 45.0
# average speed the timetable asks for, first stop and in the long run. the second is more
# than bends and brakes allow, so every run ends
const PACE_FROM := 7.5
const PACE_TO := 14.0
const PACE_STOPS := 7.0
const TICK_FROM := 5.0
const LEG := Vector2(210.0, 300.0)
# the one just left stays in the picture for a while, two are planned ahead
const STATIONS := 4
const PLACE_STOPS := 2
const WAGON_STOPS := 3
const TEACH := 2

const BEASTS := 4
const WHISTLE_REACH := 60.0
# seconds of whistle until it moves
const NERVE_FROM := 0.35
const NERVE_TO := 1.2
const BUMP_COST := 3.0

const LAY_PER_STEP := 2
const EASE_IN_TIME := 0.8
const EASE_IN_FROM := 0.15
const DEMO_END := 8000.0

var state := State.MENU
var phase := Phase.LAYING
var paused := false
var line: RailLine
# of the nose of the engine
var s := 0.0
var speed := 0.0
var notch := 0
var brake := 0.0
var is_whistling := false
# 1 is a jolt
var unease := 0.0
var time_left := START_TIME
var points := 0
var stops := 0
var perfect := 0
var streak := 0
var carried := 0
var lost_hats := 0
var elapsed := 0.0
var is_new_best := false
var beasts: Array[Standing] = []

var _stations: Array[Station] = []
# the stop ahead comes first
var _ahead: Array[Station] = []
var _rest := 0.0
var _board_left := 0.0
var _has_coupled := false
var _is_crowd_due := false
var _chuff := 0.0
var _creak_left := 0.0
var _camera_x := 0.0
var _alarm := 0.0
var _hurt := 0.0
var _trauma := 0.0
var _ease_in_left := 0.0
var _bot := ExpressBot.new()
var _backdrop := MeshInstance3D.new()
var _backdrop_paint := StandardMaterial3D.new()
var _air := CPUParticles3D.new()
var _marker := MeshInstance3D.new()

@onready var audio: AudioSynth = console.audio
@onready var pad: ThrottlePad = console.pad
@onready var railway: Railway = %Railway
@onready var train: Train = %Train
@onready var crowd: Crowd = %Crowd
@onready var vfx: Vfx = %Vfx
@onready var _camera: Camera3D = %Camera3D
@onready var _sun: DirectionalLight3D = %Sun
@onready var _environment: Environment = (%WorldEnvironment as WorldEnvironment).environment
@onready var _entities: Node3D = %Entities


# an animal on the rails
class Standing:
	var kind := TrainFactory.Beast.COW
	var s := 0.0
	var is_out := false
	var nerve := 0.5
	# 0 on the rails, 1 next to them
	var gone := 0.0
	var side := 1.0
	var toss := Vector3.ZERO
	var node: MeshInstance3D


func _ready() -> void:
	railway.build()
	train.build()
	crowd.build()
	vfx.build()
	railway.arrived.connect(func() -> void: announced.emit(railway.place_name()))
	for kind: TrainFactory.Beast in TrainFactory.Beast.values():
		TrainFactory.beast(kind)
	for i in STATIONS:
		var station := Station.new()
		_entities.add_child(station)
		station.build()
		_stations.append(station)
	for i in BEASTS:
		var one := Standing.new()
		one.node = MeshInstance3D.new()
		one.node.material_override = MaterialFactory.lit()
		one.node.visible = false
		_entities.add_child(one.node)
		beasts.append(one)
	_marker.mesh = TrainFactory.marker()
	_marker.material_override = MaterialFactory.unshaded(Color.WHITE)
	_entities.add_child(_marker)
	_build_backdrop()
	_reset(randi() % ExpressPlaces.ALL.size())
	while phase == Phase.LAYING:
		_lay()
	_set_state(State.MENU)


func _process(delta: float) -> void:
	_trauma = maxf(_trauma - minf(delta, MAX_DELTA) * 2.6, 0.0)
	var shake := _trauma * _trauma * 0.4
	_camera.h_offset = randf_range(-shake, shake)
	_camera.v_offset = randf_range(-shake, shake)


func _physics_process(delta: float) -> void:
	delta = minf(delta, MAX_DELTA)
	if state == State.MENU:
		_bot.drive(self, delta)
		time_left = MAX_TIME
		_run(delta, _bot.notch, _bot.brake, _bot.is_whistling)
		if s > DEMO_END and phase == Phase.BOARDING:
			_reset(railway.place())
	elif is_simulating():
		_ease_in_left = maxf(_ease_in_left - delta, 0.0)
		step(delta * lerpf(1.0, EASE_IN_FROM, _ease_in_left / EASE_IN_TIME))


func step(delta: float) -> void:
	if phase != Phase.LAYING:
		elapsed += delta
	_run(delta, pad.throttle.notch, pad.brake.value, pad.cord.is_pulled)


func is_simulating() -> bool:
	return state == State.PLAYING and not paused


func score() -> int:
	return points


# only the first stops come with instructions
func is_teaching() -> bool:
	return stops < TEACH


func next_stop() -> float:
	return _ahead[0].stop_at


func to_stop() -> float:
	return next_stop() - s


# fastest the riders put up with at this point
func limit(at: float) -> float:
	return sqrt(_soft_side() / maxf(absf(line.curve(at)), 0.0001))


func _soft_brake() -> float:
	return SOFT_BRAKE * float(diff(1.2, 1.0, 0.85))


func _soft_side() -> float:
	return SOFT_SIDE * float(diff(1.2, 1.0, 0.85))


func _perfect_at() -> float:
	return float(diff(0.8, PERFECT_AT, 0.35))


func _good_at() -> float:
	return float(diff(2.2, GOOD_AT, 1.1))


func _pace_scale() -> float:
	return float(diff(0.88, 1.0, 1.12))


# lowest safe curve speed limit over the next 40 m (capped at top train speed)
func limit_ahead() -> float:
	var low: float = TOP[-1]
	for i in 8:
		low = minf(low, limit(s + 4.0 + i * 5.0))
	return low


# a bend close by that the riders won't put up with at this speed
func is_too_fast_ahead() -> bool:
	for i in 8:
		if speed > limit(s + 4.0 + i * 5.0):
			return true
	return false


# live throttle feedback: -1 too high, 0 ok, +1 too low
func throttle_advice() -> int:
	if phase != Phase.RUNNING:
		return 0
	if is_too_fast_ahead():
		return -1
	if notch > 0 and brake > 0.08:
		return -1
	if to_stop() < 120.0 and speed > 2.0 and shown_stop() > next_stop() + _good_at() and notch > 0:
		return -1
	if speed < 1.5 and notch == 0 and to_stop() > 1.5 and brake < 0.08:
		return 1
	if to_stop() > 80.0 and brake < 0.05 and notch < 3 and speed < minf(limit_ahead() * 0.72, pace(stops + 1) * _pace_scale() * 0.85):
		return 1
	return 0


# live brake feedback: -2 too hard (hats off), -1 ease off (short), 0 on target, +1 more brake, 99 idle
func brake_advice() -> int:
	if phase != Phase.RUNNING:
		return 99
	if brake > soft_lever() * 1.05 and speed > 0.6:
		return -2
	if is_too_fast_ahead():
		return 1
	if to_stop() < 120.0 and speed > 0.6:
		var off := shown_stop() - next_stop()
		if off > _good_at():
			return 1
		if absf(off) <= _good_at():
			return 0
		if brake > 0.08 and off < -_good_at():
			return -1
	return 99


# where the train comes to rest with the lever held like this
func stopping_point(lever: float) -> float:
	var v := speed
	var at := s + speed * BRAKE_LAG * absf(lever - brake)
	for i in 90:
		var slow := maxf(_slowing(lever, at), 0.3)
		if v <= slow * 0.12:
			return at + v * v / (2.0 * slow)
		at += (v - slow * 0.06) * 0.12
		v -= slow * 0.12
	return at


# the lever that riders just about put up with
func soft_lever() -> float:
	return clampf((_soft_brake() * 0.86 - DRAG) / _grip(s), 0.0, 1.0)


# the stop the player is shown: with the brake as it is, or with a gentle one
func shown_stop() -> float:
	return stopping_point(brake if brake > 0.08 else soft_lever())


# average speed asked for on the way to the given stop
static func pace(number: int) -> float:
	return lerpf(PACE_TO, PACE_FROM, exp(-(number - 1) / PACE_STOPS))


# 0 at the start, towards 1 on long runs
func hardness() -> float:
	return 1.0 - exp(-stops / PACE_STOPS)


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


# a curtain covers the picture until the new line is laid
func start_run() -> void:
	if state == State.PLAYING:
		return
	pad.reset()
	pad.throttle.value = 0.0
	audio.play(&"upgrade")
	_reset(railway.place())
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


func _reset(place: int) -> void:
	speed = 0.0
	notch = 0
	brake = 0.0
	is_whistling = false
	unease = 0.0
	points = 0
	stops = 0
	perfect = 0
	streak = 0
	carried = 0
	lost_hats = 0
	elapsed = 0.0
	is_new_best = false
	_rest = 0.0
	_hurt = 0.0
	_trauma = 0.0
	_camera_x = 0.0
	_ease_in_left = 0.0
	_has_coupled = false
	_is_crowd_due = false
	vfx.reset()
	train.reset()
	crowd.reset()
	for one in beasts:
		one.is_out = false
		one.node.visible = false
	line = RailLine.new(randi())
	s = 60.0
	_ahead.clear()
	railway.stops.clear()
	railway.reset(line, s, place)
	line.plan(0.0, s, 0.0, 0.0)
	_open_station(_stations[0], s)
	for i in 2:
		_plan_leg()
	time_left = float(diff(20.0, START_TIME, 10.0)) + (_ahead[1].stop_at - s) / (pace(1) * _pace_scale())
	phase = Phase.LAYING


# next to the picture there is nothing to see yet, so this may take a few steps
func _lay() -> void:
	railway.lay_some(1 if GraphicsQuality.active_particle_scale() <= 0.6 else LAY_PER_STEP)
	if railway.is_laid(s):
		_open_doors()


func _open_station(station: Station, at: float) -> void:
	station.open(line, at)
	_ahead.append(station)
	railway.stops.append(at)
	if railway.stops.size() > 4:
		railway.stops.pop_front()


func _plan_leg() -> void:
	var from: float = _ahead.back().stop_at
	var hard := hardness()
	var to := from + randf_range(LEG.x, LEG.y) + hard * 50.0
	line.plan(from, to, hard, ExpressPlaces.ALL[railway.next_place()].hills)
	# the one left longest ago is out of sight
	var free := _stations.filter(func(station: Station) -> bool: return not station in _ahead)
	free.sort_custom(_cmp_station_stop)
	_open_station(free[0], to)


static func _cmp_station_stop(a: Station, b: Station) -> bool:
	return a.stop_at < b.stop_at


# somebody stands on the rails, away from the platforms
func _let_out(from: float, to: float) -> void:
	var count := mini(int(stops * 0.4 + randf()), 3)
	for i in count:
		for one in beasts:
			if one.is_out:
				continue
			var share := (i + randf_range(0.2, 0.8)) / count
			one.s = lerpf(from + 75.0, to - 75.0, share)
			one.kind = ExpressPlaces.ALL[railway.mix_at(one.s)[1]].beast
			one.is_out = true
			one.nerve = lerpf(NERVE_FROM, NERVE_TO, hardness()) * float(diff(0.75, 1.0, 1.3)) * randf_range(0.7, 1.2)
			one.gone = 0.0
			one.side = 1.0 if randf() < 0.5 else -1.0
			one.toss = Vector3.ZERO
			one.node.mesh = TrainFactory.beast(one.kind)
			break


func _run(delta: float, notch_at: int, lever: float, whistle: bool) -> void:
	if phase == Phase.LAYING:
		_lay()
		_move_world(0.0)
		return
	if notch_at != notch:
		notch = notch_at
		_sound(&"release", 0.8 + notch * 0.15)
	is_whistling = whistle
	brake = lerpf(brake, lever, 1.0 - exp(-delta / BRAKE_LAG))
	if pad:
		pad.brake.safe_limit = soft_lever()
	match phase:
		Phase.BOARDING:
			_board(delta)
		Phase.RUNNING:
			_drive(delta)
			_watch_clock(delta)
			_meet_beasts(delta)
			_watch_stop(delta)
		Phase.STALLED:
			_drive(delta)
			_meet_beasts(delta)
			_watch_stop(delta)
			if phase == Phase.STALLED and speed <= 0.0 and not _is_at_platform():
				_finish()
				return
	_move_world(delta)
	_make_noise(delta)


func _grip(at: float) -> float:
	return BRAKE * railway.grip(at) / (1.0 + BRAKE_LOAD * train.wagons)


func _slowing(lever: float, at: float) -> float:
	return lever * _grip(at) + DRAG + line.grade(at) * GRAVITY


func _drive(delta: float) -> void:
	var before := speed
	var pull := 0.0
	if phase == Phase.RUNNING and brake < 0.1 and notch > 0:
		pull = PULL[notch] * clampf((TOP[notch] - speed) / TOP[notch] * 1.8, 0.0, 1.0) / (1.0 + LOAD * train.wagons)
		if is_whistling:
			pull *= 1.0 - WHISTLE_COST
	var slow := _slowing(brake, s) + (1.5 if phase == Phase.STALLED else 0.0)
	speed = maxf(speed + (pull - slow) * delta, 0.0)
	s += (before + speed) * 0.5 * delta
	# gravity acts on riders and train alike, only steam and brake are felt
	var lengthwise := (pull - brake * _grip(s) - DRAG) if speed > 0.0 else 0.0
	var felt := Vector2(speed * speed * line.curve(s), lengthwise)
	train.force = train.force.lerp(felt, 1.0 - exp(-delta / FORCE_LAG))
	var strain := Vector2(train.force.x / _soft_side(), train.force.y / _soft_brake()).length()
	unease = unease + (0.5 + (strain - 1.0) * 2.4) * delta if strain > 1.0 else maxf(unease - delta * 0.7, 0.0)
	if unease >= 1.0:
		_jolt(float(diff(2.0, JOLT_COST, 4.5)), "HATS OFF!")


func _jolt(cost: float, why: String) -> void:
	unease = 0.0
	streak = 0
	var way := line.basis(s) * Vector3(-signf(train.force.x) * 3.0, 0, train.force.y)
	lost_hats += crowd.knock(ceili(train.seats() / 3.0), way)
	if phase == Phase.RUNNING:
		time_left = maxf(time_left - cost, 0.0)
	_hurt = 1.0
	_trauma = 1.0
	_sound(&"hurt")
	noted.emit("%s -%d SEC" % [why, cost])


func _watch_clock(delta: float) -> void:
	var before := ceili(time_left)
	time_left = maxf(time_left - delta, 0.0)
	if time_left <= 0.0:
		phase = Phase.STALLED
		announced.emit("OUT OF TIME")
		_sound(&"game_over")
	elif time_left < TICK_FROM and ceili(time_left) != before:
		_sound(&"tick")


# rolling into a station with an empty clock still counts
func _watch_stop(delta: float) -> void:
	var left := to_stop()
	# by now the last platform is out of sight
	if _is_crowd_due and left < Railway.AHEAD:
		_is_crowd_due = false
		crowd.leave_behind()
		crowd.gather(_ahead[0], _seats_at_next())
	if left < -LONG:
		if phase == Phase.RUNNING:
			_miss()
		return
	_rest = _rest + delta if speed <= 0.0 and _is_at_platform() and (brake > 0.1 or notch == 0 or phase == Phase.STALLED) else 0.0
	if _rest > REST_TIME:
		_arrive(absf(left))


func _is_at_platform() -> bool:
	return to_stop() < SHORT and to_stop() >= -LONG


static func mark(off: float) -> Mark:
	return Mark.PERFECT if off <= PERFECT_AT else (Mark.GOOD if off <= GOOD_AT else Mark.FAIR)


func _mark(off: float) -> Mark:
	return Mark.PERFECT if off <= _perfect_at() else (Mark.GOOD if off <= _good_at() else Mark.FAIR)


func _arrive(off: float) -> void:
	var at := _ahead[0]
	var how := _mark(off)
	streak = 0 if how == Mark.FAIR else streak + 1
	stops += 1
	perfect += int(how == Mark.PERFECT)
	var riders := crowd.aboard().size()
	carried += riders
	var worth := roundi((MARK_POINTS[how] + crowd.hats_on() * HAT_POINTS) * (1.0 + STREAK_BONUS * clampi(streak - 1, 0, STREAK_MAX)) / 10.0) * 10
	points += worth
	time_left = minf(time_left + _leg_time() + MARK_TIME[how], MAX_TIME)
	at.light(how != Mark.FAIR)
	if how != Mark.FAIR:
		vfx.burst(at.position + Vector3.UP * 0.6, Color("ffd27a"), 1.4 if how == Mark.PERFECT else 0.9)
	_sound(&"ship" if how != Mark.FAIR else &"land", 1.0 + mini(streak, 6) * 0.07)
	announced.emit(["PERFECT!", "GOOD STOP", "ARRIVED"][how])
	noted.emit("+%d" % worth if how == Mark.FAIR else "+%d  +%d SEC" % [worth, MARK_TIME[how]])
	_open_doors()


# seconds for the leg that starts here
func _leg_time() -> float:
	return (_ahead[1].stop_at - next_stop()) / (pace(stops + 1) * _pace_scale())


func _open_doors() -> void:
	phase = Phase.BOARDING
	_rest = 0.0
	_board_left = BOARD_TIME
	_has_coupled = false
	speed = 0.0
	train.force = Vector2.ZERO
	unease = 0.0
	if stops > 0 and stops % WAGON_STOPS == 0 and train.wagons < Train.MAX_WAGONS:
		train.couple()
	else:
		_has_coupled = true
	crowd.gather(_ahead[0], train.seats())
	crowd.change_trains(_ahead[0], train)


func _board(delta: float) -> void:
	if not _has_coupled and train.gap <= 0.0:
		_has_coupled = true
		_trauma = 0.4
		_sound(&"land", 0.8)
		noted.emit("ONE MORE WAGON")
	if not crowd.is_settled() or not _has_coupled:
		return
	_board_left -= delta
	if _board_left > 0.0:
		return
	_depart()
	_sound(&"bell")
	announced.emit("ALL ABOARD!")


func _depart() -> void:
	var from := _ahead[0]
	_ahead.pop_front()
	phase = Phase.RUNNING
	_plan_leg()
	_let_out(from.stop_at, next_stop())
	_is_crowd_due = true
	if stops > 0 and stops % PLACE_STOPS == 0:
		railway.travel()


func _seats_at_next() -> int:
	var will_grow := (stops + 1) % WAGON_STOPS == 0 and train.wagons < Train.MAX_WAGONS
	return train.seats() + (Train.SEATS if will_grow else 0)


# past the platform there is no way back
func _miss() -> void:
	streak = 0
	time_left = minf(time_left + _leg_time() * 0.5, MAX_TIME)
	_hurt = 1.0
	_sound(&"hurt")
	announced.emit("MISSED IT!")
	stops += 1
	_depart()


func _meet_beasts(delta: float) -> void:
	for one in beasts:
		if not one.is_out:
			continue
		var gap := one.s - s
		if gap < -30.0:
			one.is_out = false
			one.node.visible = false
			continue
		if one.toss != Vector3.ZERO:
			continue
		if is_whistling and gap > 0.0 and gap < WHISTLE_REACH:
			one.nerve -= delta
		if one.nerve <= 0.0:
			one.gone = minf(one.gone + delta * 1.5, 1.0)
		if gap < 0.3 and gap > -1.0 and one.gone < 0.55:
			# the cowcatcher lifts it off the rails, it lands on its feet
			one.toss = Vector3(one.side * 5.0, 7.0, 0)
			speed *= 0.4
			_sound(&"crash")
			_jolt(float(diff(2.0, BUMP_COST, 4.5)), "BUMP!")


func next_beast() -> Standing:
	var found: Standing = null
	for one in beasts:
		if one.is_out and one.nerve > 0.0 and one.toss == Vector3.ZERO and one.s > s and (found == null or one.s < found.s):
			found = one
	return found


func _move_world(delta: float) -> void:
	line.forget_before(s - 90.0)
	if phase != Phase.LAYING:
		railway.step(s)
	train.step(delta, line, s, speed)
	if crowd.step(delta, train):
		_sound(&"move", randf_range(0.8, 1.2))
	for one in beasts:
		_show_beast(one, delta)
	_show_marker()
	# from the side the platform is not on, further back with a longer train
	var rush := speed / TOP[-1]
	var eye := line.at(maxf(s - 11.5 - train.wagons * 0.9, 0.0), -4.6, 9.6 + train.wagons * 0.5)
	var ahead := line.at(s + 7.0 + rush * 5.0, 0.4, 0.6)
	_camera.look_at_from_position(eye, ahead)
	_backdrop.position = Vector3(eye.x, eye.y - 12.0, eye.z)
	_air.position = line.at(s + 9.0, 0.0, 5.0)
	_set_mood()
	_hurt = maxf(_hurt - delta * 2.4, 0.0)
	_alarm = fposmod(_alarm + delta * 2.2, 1.0)
	console.set_hurt(maxf(_hurt, unease * (0.35 + 0.2 * sin(_alarm * TAU))) if state == State.PLAYING else 0.0)


func _show_beast(one: Standing, delta: float) -> void:
	one.node.visible = one.is_out and one.s < s + Railway.AHEAD
	if not one.node.visible:
		return
	if one.toss != Vector3.ZERO:
		one.toss.y -= 16.0 * delta
		one.node.position += line.basis(one.s) * (one.toss * delta)
		one.node.rotate_y(delta * 6.0)
		if one.node.position.y < line.at(one.s).y and one.toss.y < 0.0:
			one.is_out = false
			one.node.visible = false
		return
	var x := one.side * smoothstep(0.0, 1.0, one.gone) * 3.6
	var hop := absf(sin(one.gone * PI * 3.0)) * 0.4
	one.node.position = line.at(one.s, x, 0.16 + hop)
	one.node.basis = line.basis(one.s) * Basis(Vector3.UP, 0.0 if one.side > 0.0 else PI)


# a bar over the rails where the train will come to rest
func _show_marker() -> void:
	var at := shown_stop()
	_marker.visible = phase == Phase.RUNNING and speed > 0.6 and to_stop() < 130.0 and state != State.OVER
	if not _marker.visible:
		return
	var off := at - next_stop()
	var color := Color("e8e4d4")
	if brake > soft_lever() * 1.05:
		color = Color("ff5a32")
	elif absf(off) <= _good_at():
		color = Color("6cf06a")
	elif off > _good_at():
		color = Color("ff5a32")
	elif brake > 0.08:
		color = Color("ffd24a")
	_marker.material_override = MaterialFactory.unshaded(color)
	_marker.transform = Transform3D(line.basis(at), line.at(at, 0.0, 0.25))


# one puff for every beat of the engine, further apart at speed than wheels would have it
func _make_noise(delta: float) -> void:
	_chuff += speed * delta
	var beat := 1.5 + speed * 0.06
	if _chuff > beat:
		_chuff = fposmod(_chuff, beat)
		if notch > 0 and brake < 0.1 and phase == Phase.RUNNING:
			train.puff(0.6 + notch * 0.13)
			_sound(&"chuff", 0.8 + speed * 0.018)
	if is_whistling and Engine.get_physics_frames() % 4 == 0:
		train.puff(0.5)
	if state != State.PLAYING:
		return
	audio.sustain(&"whistle", 1.0, 1.0 if is_whistling else 0.0)
	audio.sustain(&"rumble", 0.7 + speed * 0.025, clampf(speed / TOP[-1], 0.0, 1.0) * 0.7)
	_creak_left -= delta
	if (unease > 0.12 or brake > soft_lever()) and speed > 1.0 and _creak_left <= 0.0:
		_creak_left = 0.24
		_sound(&"creak", 1.6 + unease * 0.6)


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


func _set_mood() -> void:
	var sky := railway.mood(s + 45.0, "sky")
	_environment.background_color = sky
	_environment.fog_light_color = sky
	_environment.ambient_light_color = railway.mood(s, "ambient")
	_sun.light_color = railway.mood(s, "sun")
	_backdrop_paint.albedo_color = railway.mood(s + 45.0, "ridge")
	var mix := railway.mix_at(s)
	var place: Dictionary = ExpressPlaces.ALL[mix[1] if mix[2] > 0.5 else mix[0]]
	var air_on: bool = place.has("air") and absf(mix[2] - 0.5) > 0.3
	_air.emitting = air_on
	_air.visible = air_on
	if air_on:
		_air.color = place.air


func on_picture(at: Vector3) -> Vector2:
	return _camera.unproject_position(at)


# distant ridges all around, they move with the camera
func _build_backdrop() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 11
	noise.frequency = 0.02
	var st := MeshFactory.begin()
	for layer in 2:
		var radius := 185.0 - layer * 8.0
		var tone := Color.WHITE if layer else Color(1.12, 1.12, 1.12)
		for i in 36:
			var points: Array[Vector3] = []
			for k: int in [i, i + 1]:
				var angle := TAU * k / 36.0
				var out := Vector3(sin(angle), 0, cos(angle)) * radius
				var peak := 15.0 + noise.get_noise_2d(cos(angle) * 160.0 + layer * 90.0, sin(angle) * 160.0) * 26.0 - layer * 5.0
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
	_entities.add_child(_backdrop)

	_air.emitting = false
	_air.visible = false
	_air.amount = maxi(8, roundi(50 * GraphicsQuality.active_particle_scale()))
	_air.lifetime = 1.6
	_air.mesh = MeshFactory.cube(0.12)
	_air.material_override = MaterialFactory.unshaded_vertex()
	_air.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_air.emission_box_extents = Vector3(12.0, 6.0, 16.0)
	_air.direction = Vector3(-0.3, -1.0, 0.2)
	_air.initial_velocity_min = 2.0
	_air.initial_velocity_max = 4.0
	_air.gravity = Vector3.ZERO
	_entities.add_child(_air)
