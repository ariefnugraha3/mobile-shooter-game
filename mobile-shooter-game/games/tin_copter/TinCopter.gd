class_name TinCopter
extends Cartridge

# a tin helicopter fetches people from the roofs of a flooded town. everybody on the rope ladder
# weighs one notch of the power lever, everybody brought to the barge is fuel for the way on

signal state_changed(state: State)
signal pause_changed(paused: bool)
signal announced(text: String)
signal noted(text: String)

enum State { MENU, PLAYING, OVER }
enum Phase { LAYING, FLYING, FALLING }

const MAX_DELTA := 0.05
const LEGS_PER_PLACE := 3
const PERSON_POINTS := 10
const ALL_POINTS := 50
const FALL_TIME := 2.8
# seconds of fuel at which it starts to warn
const LOW := 10.0
const TEACH := 6
const DEMO_LEGS := 6

const TILT := 0.76
const AWAY := 17.5
const LOOK := Vector3(0, 2.7, -2.2)
const FOLLOW_X := 0.82

const EASE_IN_TIME := 0.8
const EASE_IN_FROM := 0.15

var state := State.MENU
var phase := Phase.FLYING
var paused := false
var lift := Airlift.new()
var points := 0
var elapsed := 0.0
var most := 0
var is_new_best := false

var _copter := CopterView.new()
var _castaways := Castaways.new()
var _falling_left := 0.0
var _leg := 1
var _has_lost := false
var _has_cleared := false
var _hurt := 0.0
var _trauma := 0.0
var _ease_in_left := 0.0
var _was_vertical := 0
var _view := Vector2.ZERO
var _bot := CopterBot.new()

@onready var audio: AudioSynth = console.audio
@onready var pad: CopterPad = console.pad
@onready var water: FloodWater = %FloodWater
@onready var vfx: Vfx = %Vfx
@onready var _camera: Camera3D = %Camera3D
@onready var _entities: Node3D = %Entities


func _ready() -> void:
	water.build(randi() % CopterPlaces.ALL.size())
	vfx.build()
	water.arrived.connect(func() -> void: announced.emit(water.place_name()))
	_entities.add_child(_copter)
	_entities.add_child(_castaways)
	lift.boarded.connect(_on_boarded)
	lift.delivered.connect(_on_delivered)
	lift.bumped.connect(_on_bumped)
	lift.dropped.connect(func(_person: RoofTown.Person) -> void: _sound(&"plop"))
	lift.town.flooded.connect(func(person: RoofTown.Person) -> void: _splash(person.x, person.s))
	lift.town.lost.connect(func(person: RoofTown.Person) -> void: _has_lost = _has_lost or person.leg == _leg)
	_begin()
	pad.power.notch = Airlift.HOVER
	_set_state(State.MENU)
	_move_world(0.0)


func _process(delta: float) -> void:
	_trauma = maxf(_trauma - minf(delta, MAX_DELTA) * 2.6, 0.0)
	var shake := _trauma * _trauma * 0.3
	_camera.h_offset = randf_range(-shake, shake)
	_camera.v_offset = randf_range(-shake, shake)


func _physics_process(delta: float) -> void:
	delta = minf(delta, MAX_DELTA)
	if state == State.MENU:
		_bot.think(lift, delta)
		lift.fuel = maxf(lift.fuel, LOW * 2.0)
		_run(delta, _bot.stick, _bot.lever)
		if lift.leg > DEMO_LEGS:
			_begin()
			phase = Phase.LAYING
			water.restart(lift.s)
	elif is_simulating():
		_ease_in_left = maxf(_ease_in_left - delta, 0.0)
		step(delta * lerpf(1.0, EASE_IN_FROM, _ease_in_left / EASE_IN_TIME))


func step(delta: float) -> void:
	elapsed += delta
	var v_dir := pad.vertical_input()
	if v_dir != 0:
		pad.power.snap_notch(clampi(lift.hover() + v_dir * 3, 0, Airlift.NOTCHES))
	elif _was_vertical != 0:
		# releasing UP/DOWN immediately levels out at the current hover notch
		pad.power.snap_notch(clampi(lift.hover(), 0, Airlift.NOTCHES))
	_was_vertical = v_dir
	_run(delta, pad.lean(), pad.power.notch, v_dir)


func is_simulating() -> bool:
	return state == State.PLAYING and not paused


func score() -> int:
	return points


# units to the next barge
func barge_away() -> float:
	return maxf(lift.town.next_barge(lift.s).s - lift.s, 0.0)


# what to do right now, for as long as that should not be known yet
func advice() -> String:
	if state != State.PLAYING or phase != Phase.FLYING:
		return ""
	var away := lift.notch - lift.hover()
	if lift.riders.size() > 0 and away < 0 and lift.saved < TEACH and lift.lift < -0.5 and lift.y < 5.5:
		return "MORE POWER!"
	if absf(lift.gust) > 0.0 and lift.leg <= Airlift.WIND_FROM + 2:
		return "LEAN INTO WIND"
	if lift.saved >= TEACH:
		return ""
	if lift.is_wanted():
		if lift.reaches(lift.town.top_at(lift.hook().x, lift.hook().z, 0.35)):
			return "HOLD STILL"
		return "LESS POWER" if away >= 0 and lift.hook().y > 0.6 else ""
	if lift.town.waiting(lift.leg) == 0 or lift.riders.size() >= Airlift.SEATS:
		return "FLY TO THE H" if not lift.riders.is_empty() else "FLY ON"
	return "FLY TO THE PEOPLE" if lift.riders.is_empty() else ""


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


# starts at a barge of the place in the picture, a curtain hides the change
func start_run() -> void:
	if state == State.PLAYING:
		return
	pad.reset()
	pad.power.notch = Airlift.HOVER
	audio.play(&"upgrade")
	vfx.reset()
	lift.apply_difficulty(difficulty)
	_begin()
	phase = Phase.LAYING
	water.restart(lift.s)
	_set_state(State.PLAYING)


func set_paused(value: bool) -> void:
	if paused == value or (value and not is_simulating()):
		return
	paused = value
	pad.reset()
	_was_vertical = 0
	audio.stop_loops()
	vfx.set_frozen(value)
	if not value:
		_ease_in_left = EASE_IN_TIME
	pause_changed.emit(value)


func _begin() -> void:
	points = 0
	most = 0
	elapsed = 0.0
	is_new_best = false
	phase = Phase.FLYING
	_leg = 1
	_has_lost = false
	_has_cleared = false
	_hurt = 0.0
	_trauma = 0.0
	_ease_in_left = 0.0
	_was_vertical = 0
	_bot.reset()
	lift.reset(0.0)
	_view = Vector2(lift.x, lift.y)


func _run(delta: float, stick: Vector2, lever: int, direct_dir := 0) -> void:
	match phase:
		Phase.LAYING:
			if water.is_laid():
				phase = Phase.FLYING
		Phase.FLYING:
			var before := lift.fuel
			lift.step(delta, stick, lever, direct_dir)
			if state == State.PLAYING:
				audio.sustain(&"engine", 1.5 + lift.notch * 0.07, 0.8)
				if lift.fuel < LOW and ceili(lift.fuel) != ceili(before):
					_sound(&"tick")
			if lift.leg != _leg:
				_leg = lift.leg
				_has_lost = false
				_has_cleared = false
				if (_leg - 1) % LEGS_PER_PLACE == 0:
					water.travel()
			if lift.fuel <= 0.0:
				_fall()
		Phase.FALLING:
			var was_up := lift.lift < -0.1
			lift.step(delta, stick, 0)
			if was_up and lift.lift >= 0.0:
				_splash(lift.x, lift.s)
				_trauma = 0.8
			_falling_left -= delta
			if _falling_left <= 0.0:
				_finish()
	_move_world(delta)


func _on_boarded(_person: RoofTown.Person) -> void:
	_sound(&"aboard", 0.9 + lift.riders.size() * 0.08)
	if lift.riders.size() == Airlift.SEATS:
		noted.emit("LADDER FULL")


# the more come down in one go, the more each of them is worth
func _on_delivered(person: RoofTown.Person, number: int) -> void:
	points += PERSON_POINTS * number
	most = maxi(most, number)
	_sound(&"link", 0.85 + number * 0.09)
	vfx.spark(Vector3(person.x, person.y + 0.6, lift.s - person.s), CopterFactory.BRASS, 1.0)
	noted.emit("+%d" % (PERSON_POINTS * number))
	if lift.riders.is_empty() and not _has_lost and not _has_cleared and lift.town.waiting(person.block.leg) == 0:
		_has_cleared = true
		points += ALL_POINTS
		_sound(&"ship")
		noted.emit("ALL SAFE +%d" % ALL_POINTS)


func _on_bumped(_force: float, is_water: bool) -> void:
	vfx.burst(Vector3(lift.x, lift.y - 0.5, 0), Color("a9bcc0") if is_water else CopterFactory.PAINT, 1.2)
	if state != State.PLAYING:
		return
	_hurt = 1.0
	_trauma = 1.0
	_sound(&"splash" if is_water else &"crash")
	_sound(&"hurt")
	noted.emit("FUEL -%d" % roundi(lift.bump_cost))


func _splash(x: float, s: float) -> void:
	vfx.burst(Vector3(x, 0.2, lift.s - s), Color("a9bcc0"), 1.0)
	_sound(&"splash")


func _fall() -> void:
	phase = Phase.FALLING
	lift.is_falling = true
	_falling_left = FALL_TIME
	audio.stop_loops()
	_sound(&"game_over")
	announced.emit("OUT OF FUEL")


func _move_world(delta: float) -> void:
	_view.x = lerpf(_view.x, lift.x, 1.0 - exp(-delta * 10.0))
	_view.y = lift.y
	water.step(delta, lift.s, _view.x * FOLLOW_X, lift.wind)
	water.show_town(lift.town)
	_copter.show_flight(lift, delta, lift.is_wanted())
	_castaways.show_people(lift, delta)
	_camera.rotation = Vector3(-TILT, 0, 0)
	_camera.position = LOOK + Vector3(_view.x * FOLLOW_X, (_view.y - 4.5) * 0.3, 0) + Vector3(0, sin(TILT), cos(TILT)) * AWAY
	_hurt = maxf(_hurt - delta * 2.4, 0.0)
	console.set_hurt(_hurt if state == State.PLAYING else 0.0)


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
