class_name TinRocket
extends Cartridge

# a duck climbs into the sky in a tin rocket whose five gauges will not stay in the green. each
# has a control of its own on the deck

signal state_changed(state: State)
signal pause_changed(paused: bool)
signal announced(text: String)
signal noted(text: String)

enum State { MENU, PLAYING, OVER }
# waits on its island until the lever goes up
enum Phase { READY, CLIMBING, FALLING }

const MAX_DELTA := 0.05
# how fast it climbs with everything in the green, and how far one place goes
const CLIMB := 6.0
const FASTEST := 2.2
const LEG := 230.0
const TELL_TIME := 7.0
const RISE_TIME := 0.8
const RISE_FROM := 11.0
const FALL_TIME := 2.6
# the demo starts with everything awake
const DEMO_FROM := 92.0
const DEMO_TIME := 70.0
const HINTS := {
	Cockpit.System.THRUST: "KEEP IT IN THE GREEN", Cockpit.System.AIR: "HOLD THE PUMP FOR AIR", Cockpit.System.TILT: "FLIP TO LEAN BACK",
	Cockpit.System.STEAM: "PULL TO LET STEAM OFF", Cockpit.System.HEAT: "TURN RIGHT TO COOL",
}

const EYE_Z := 20.0
const LOW := -3.3
const HIGH := 3.7
const HALF_WIDTH := 3.4
const STRIP := 26.0

const EASE_IN_TIME := 0.8
const EASE_IN_FROM := 0.15

var state := State.MENU
var phase := Phase.READY
var paused := false
var cockpit := Cockpit.new()
var elapsed := 0.0
var climbed := 0.0
# units a second
var speed := 0.0
var is_new_best := false

var _leg_end := LEG
var _rise := 1.0
var _has_rocket := true
var _fall_left := 0.0
var _told := -1
var _tell_left := 0.0
var _pump_beat := 0.0
var _hurt := 0.0
var _trauma := 0.0
var _ease_in_left := 0.0
var _last_notch := 0
var _warned: Array[bool] = []
var _bot := RocketBot.new()
var _last_cam_size := Vector2.ZERO

@onready var audio: AudioSynth = console.audio
@onready var pad: RocketPad = console.pad
@onready var heavens: Heavens = %Heavens
@onready var vfx: Vfx = %Vfx
@onready var _rocket: RocketView = %Rocket
@onready var _gantry: MeshInstance3D = %Gantry
@onready var _camera: Camera3D = %Camera3D


func _ready() -> void:
	vfx.build()
	_rocket.build()
	_gantry.mesh = RocketFactory.gantry()
	_gantry.material_override = MaterialFactory.lit()
	_place_camera()
	heavens.build(randi() % RocketPlaces.ALL.size())
	for i in Cockpit.COUNT:
		_warned.append(false)
	heavens.arrived.connect(func() -> void: announced.emit(heavens.place_name()))
	cockpit.woke.connect(_on_woke)
	cockpit.reddened.connect(func(_system: int) -> void: _sound(&"bite", 0.7))
	cockpit.knocked.connect(_on_knocked)
	cockpit.vented.connect(_on_vented)
	cockpit.streaked.connect(func(times: int) -> void:
		noted.emit("ALL WELL: X%d" % times)
		_sound(&"link", 0.9 + times * 0.1))
	cockpit.broken.connect(_on_broken)
	pad.toggle.flipped.connect(func() -> void: if is_simulating(): _sound(&"clack"))
	pad.pulled.connect(func() -> void: if is_simulating(): cockpit.vent())
	_begin()
	_set_state(State.MENU)


func _process(delta: float) -> void:
	delta = minf(delta, MAX_DELTA)
	_trauma = maxf(_trauma - delta * 2.2, 0.0)
	var shake := _trauma * _trauma * 0.5
	_camera.h_offset = randf_range(-shake, shake)
	_camera.v_offset = randf_range(-shake, shake)


func _physics_process(delta: float) -> void:
	delta = minf(delta, MAX_DELTA)
	if state == State.MENU:
		_bot.think(cockpit, delta)
		cockpit.turn(_bot.turns)
		if _bot.pulls:
			cockpit.vent()
		_run(delta)
		if phase == Phase.FALLING or cockpit.time > DEMO_FROM + DEMO_TIME:
			_begin()
	elif is_simulating():
		_ease_in_left = maxf(_ease_in_left - delta, 0.0)
		step(delta * lerpf(1.0, EASE_IN_FROM, _ease_in_left / EASE_IN_TIME))


func step(delta: float) -> void:
	elapsed += delta
	_read_pad(delta)
	_run(delta)


func is_simulating() -> bool:
	return state == State.PLAYING and not paused


func score() -> int:
	return int(cockpit.points)


# how much of the way to the next place is done
func progress() -> float:
	return clampf(1.0 - (_leg_end - climbed) / LEG, 0.0, 1.0)


# what to do right now, for as long as that should not be known yet
func advice() -> String:
	if state != State.PLAYING:
		return ""
	if phase == Phase.READY:
		return "TAP UP FOR THRUST"
	return HINTS[_told] if phase == Phase.CLIMBING and _tell_left > 0.0 else ""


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


# begins in the place that is in the picture, an island comes up to meet the rocket
func start_run() -> void:
	if state == State.PLAYING:
		return
	pad.reset()
	pad.lever.notch = 0
	_last_notch = 0
	audio.play(&"upgrade")
	vfx.reset()
	_has_rocket = state == State.MENU
	_set_state(State.PLAYING)
	cockpit.apply_difficulty(difficulty)
	_begin()


func set_paused(value: bool) -> void:
	if paused == value or (value and not is_simulating()):
		return
	paused = value
	pad.reset()
	audio.stop_loops()
	vfx.set_frozen(value)
	if not value:
		_ease_in_left = EASE_IN_TIME
	pause_changed.emit(value)


func _begin() -> void:
	elapsed = 0.0
	climbed = 0.0
	speed = 0.0
	is_new_best = false
	_leg_end = LEG
	_hurt = 0.0
	_trauma = 0.0
	_ease_in_left = 0.0
	_told = -1
	_tell_left = 0.0
	_bot.reset()
	_warned.fill(false)
	cockpit.reset()
	_rocket.reset()
	if state == State.PLAYING:
		phase = Phase.READY
		_rise = 0.0
	else:
		phase = Phase.CLIMBING
		_rise = 1.0
		_has_rocket = true
		cockpit.lever = 0.4
		cockpit.time = DEMO_FROM
		for gauge in cockpit.gauges:
			gauge.is_awake = true
		speed = CLIMB
		heavens.restart()
	_place_camera()
	_place_gantry()


func _read_pad(delta: float) -> void:
	cockpit.lever = float(pad.lever.notch) / RocketPad.NOTCHES
	cockpit.side = pad.toggle.side
	cockpit.turn(pad.dial.take())
	cockpit.is_pumping = pad.pump.is_held and phase == Phase.CLIMBING
	if pad.lever.notch != _last_notch:
		_last_notch = pad.lever.notch
		_sound(&"click")
	_pump_beat -= delta
	if cockpit.is_pumping and _pump_beat <= 0.0:
		_pump_beat = 0.34
		_sound(&"pump")


func _run(delta: float) -> void:
	match phase:
		Phase.READY:
			_rise = minf(_rise + delta / RISE_TIME, 1.0)
			if _rise >= 1.0 and cockpit.lever > 0.15:
				_launch()
		Phase.CLIMBING:
			cockpit.step(delta)
			_tell_left -= delta
			_warn()
		Phase.FALLING:
			_fall_left -= delta
			if _fall_left <= 0.0:
				_finish()
	var goal := 0.0
	if phase == Phase.CLIMBING:
		goal = CLIMB * cockpit.speed * minf(cockpit.pace(), FASTEST)
	elif phase == Phase.FALLING:
		goal = -1.5
	speed = move_toward(speed, goal, delta * (4.0 if phase != Phase.FALLING else 14.0))
	climbed += speed * delta
	if climbed >= _leg_end:
		_leg_end += LEG
		heavens.travel()
	heavens.step(delta, speed * delta, speed)
	_place_gantry()
	_rocket.step(cockpit, delta, speed, phase == Phase.CLIMBING)
	if state == State.PLAYING:
		_show_pad()
		var thrust := cockpit.gauges[Cockpit.System.THRUST].value
		audio.sustain(&"rumble", 0.8 + thrust * 0.9, 0.35 + thrust * 0.5 if phase == Phase.CLIMBING else 0.0)
	_hurt = maxf(_hurt - delta * 2.0, 0.0)
	console.set_hurt(_hurt if state == State.PLAYING else 0.0)
	_place_camera()


func _show_pad() -> void:
	for i in Cockpit.COUNT:
		var one := cockpit.gauges[i]
		var light := RocketPad.Light.OFF
		if one.is_awake and phase == Phase.CLIMBING:
			if one.knock >= 0.0:
				light = RocketPad.Light.COMING
			elif cockpit.is_red(i):
				light = RocketPad.Light.BAD
			else:
				light = RocketPad.Light.GOOD if cockpit.is_green(i) else RocketPad.Light.SOSO
		pad.show_light(i, light)


func _warn() -> void:
	for i in Cockpit.COUNT:
		var is_coming := cockpit.gauges[i].knock >= 0.0
		if is_coming and not _warned[i]:
			_sound(&"pass", 1.2)
			noted.emit("LOOK OUT")
		_warned[i] = is_coming


func _launch() -> void:
	phase = Phase.CLIMBING
	_sound(&"toot")
	_sound(&"explosion", 1.3)
	_shake(0.6)
	_tell(Cockpit.System.THRUST)
	for i in 12:
		var way := 1.0 if i % 2 else -1.0
		_rocket.puff_at(Vector3(way * 0.3, -1.8, 0.4), Vector3(way * randf_range(2.0, 5.0), randf_range(0.0, 1.0), 0.4), RocketView.SMOKE, randf_range(0.4, 0.7), 1.1)


func _tell(system: int) -> void:
	_told = system
	_tell_left = TELL_TIME


# the island comes up from below and stays behind after that
func _place_gantry() -> void:
	var up := 1.0 - pow(1.0 - _rise, 3.0)
	var down := (1.0 - up) * RISE_FROM
	_gantry.position = Vector3(0, -RocketFactory.TAIL - down - climbed, 0)
	_gantry.visible = state != State.MENU and climbed < 14.0 and phase != Phase.FALLING
	_rocket.position.y = 0.0 if _has_rocket else -down


func _on_woke(system: int) -> void:
	_tell(system)
	_sound(&"ding")


func _on_knocked(system: int) -> void:
	var way := RocketView.knock_side(system)
	_rocket.hit(way)
	vfx.spark(_rocket.position + Vector3(way * 0.7, 0.2, 0.6), Color("e0c080"))
	_sound(&"clank")
	_hurt = 0.4
	_shake(0.5)


func _on_vented(was_worth_it: bool) -> void:
	_rocket.steam_off(was_worth_it)
	_sound(&"hiss", 1.0 if was_worth_it else 1.4)


func _on_broken() -> void:
	phase = Phase.FALLING
	_fall_left = FALL_TIME
	audio.stop_loops()
	_rocket.crash()
	vfx.burst(_rocket.position, RocketView.EMBER, 1.6)
	vfx.burst(_rocket.position, RocketFactory.RED, 1.4)
	_sound(&"explosion")
	_sound(&"game_over")
	_hurt = 1.0
	_shake(1.0)
	announced.emit("ALL OUT")


# the rocket with the gauges below it, whatever the shape of the picture
func _place_camera() -> void:
	var picture := _camera.get_viewport().get_visible_rect().size
	if picture == _last_cam_size:
		return
	_last_cam_size = picture
	var low := RocketHud.GAUGES / picture.y
	var high := STRIP / picture.y
	# half of what is seen at the depth of the rocket
	var tall := maxf((HIGH - LOW) / (1.0 - low - high) * 0.5, HALF_WIDTH * picture.y / picture.x)
	var wide := tall * picture.x / picture.y
	_camera.fov = rad_to_deg(atan(wide / EYE_Z)) * 2.0
	# the rocket is in the middle of what strip and gauges leave free
	_camera.position = Vector3(0, (LOW + HIGH) * 0.5 - tall * (low - high), EYE_Z)
	heavens.eye = _camera.position
	heavens.view = Vector2(wide, tall)


func _shake(amount: float) -> void:
	if state == State.PLAYING:
		_trauma = maxf(_trauma, amount)


func _finish() -> void:
	if state != State.PLAYING:
		return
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
