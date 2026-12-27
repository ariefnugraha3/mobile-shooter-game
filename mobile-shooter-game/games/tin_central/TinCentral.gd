class_name TinCentral
extends Cartridge

# an octopus runs the telephone exchange. whoever calls shows a picture of the house they want,
# the player puts a cord from one jack to the other and pulls it once they have hung up

signal state_changed(state: State)
signal pause_changed(paused: bool)
signal announced(text: String)
signal noted(text: String)

enum State { MENU, PLAYING, OVER }
enum Phase { WORKING, ROLLING, DARK }

const MAX_DELTA := 0.05
const CALLS_PER_PLACE := 12
const PULL_POINTS := 5
const DARK_TIME := 2.2
const DEMO_CALLS := 24

const EYE := Vector3(0, 5.6, 13.5)
const LOW := -2.0
const HIGH := 9.3
const HALF_WIDTH := 4.95
const MIDDLE_Z := -4.6
const STRIP := 26.0

const EASE_IN_TIME := 0.8
const EASE_IN_FROM := 0.15

var state := State.MENU
var phase := Phase.WORKING
var paused := false
var exchange := Exchange.new()
var points := 0
var elapsed := 0.0
var is_new_best := false

var _dark_left := 0.0
var _hurt := 0.0
var _trauma := 0.0
var _ease_in_left := 0.0
var _bot := CentralBot.new()
var _here := 0

@onready var audio: AudioSynth = console.audio
@onready var pad: JackPad = console.pad
@onready var street: CentralStreet = %Street
@onready var vfx: Vfx = %Vfx
@onready var towns: Array[TownView] = [%Town, %NextTown]
@onready var _operator: Operator = %Operator
@onready var _camera: Camera3D = %Camera3D


func _ready() -> void:
	street.build(randi() % CentralPlaces.ALL.size())
	vfx.build()
	_operator.build()
	# shaped while the picture is still black, a whole town at once would stutter
	for place in CentralPlaces.ALL:
		TownView.prepare(place)
	street.arrived.connect(func() -> void: announced.emit(street.place_name()))
	exchange.rang.connect(func(house: int) -> void: _sound(&"ring", 1.25 if exchange.houses[house].is_urgent else 1.0))
	exchange.connected.connect(_on_connected)
	exchange.hung_up.connect(func(_from: int, _to: int) -> void: _sound(&"tock"))
	exchange.wronged.connect(_on_wronged)
	exchange.stormed.connect(_on_stormed)
	exchange.fuse_back.connect(func() -> void:
		noted.emit("NEW FUSE")
		_sound(&"upgrade"))
	exchange.dead.connect(_on_dead)
	pad.joined.connect(func(from: int, to: int) -> void: if is_simulating(): join(from, to))
	pad.pulled.connect(func(jack: int) -> void: if is_simulating(): pull(jack))
	_begin()
	_set_state(State.MENU)


func _process(delta: float) -> void:
	delta = minf(delta, MAX_DELTA)
	_trauma = maxf(_trauma - delta * 2.4, 0.0)
	var shake := _trauma * _trauma * 0.4
	_camera.h_offset = randf_range(-shake, shake)
	_camera.v_offset = randf_range(-shake, shake)


func _physics_process(delta: float) -> void:
	delta = minf(delta, MAX_DELTA)
	if state == State.MENU:
		_bot.think(exchange, delta)
		if _bot.pulls >= 0:
			pull(_bot.pulls)
		if _bot.from >= 0:
			join(_bot.from, _bot.to)
		_run(delta)
		if phase == Phase.DARK or exchange.linked >= DEMO_CALLS:
			_begin()
	elif is_simulating():
		_ease_in_left = maxf(_ease_in_left - delta, 0.0)
		step(delta * lerpf(1.0, EASE_IN_FROM, _ease_in_left / EASE_IN_TIME))


func step(delta: float) -> void:
	elapsed += delta
	_run(delta)


func is_simulating() -> bool:
	return state == State.PLAYING and not paused


func score() -> int:
	return points


# what to do right now, for as long as that should not be known yet
func advice() -> String:
	if state != State.PLAYING or phase != Phase.WORKING or exchange.linked > 3:
		return ""
	if exchange.houses.any(func(one: Exchange.House) -> bool: return one.state == Exchange.State.DONE):
		return "HUNG UP: PULL IT"
	if pad.chosen >= 0:
		return "NOW WHOM THEY WANT"
	if exchange.houses.any(func(one: Exchange.House) -> bool: return one.state == Exchange.State.RINGING):
		return "START AT THE CALLER"
	return ""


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


# begins in the town of the picture
func start_run() -> void:
	if state == State.PLAYING:
		return
	pad.reset()
	audio.play(&"upgrade")
	vfx.reset()
	exchange.apply_difficulty(difficulty)
	_begin()
	_set_state(State.PLAYING)


func set_paused(value: bool) -> void:
	if paused == value or (value and not is_simulating()):
		return
	paused = value
	pad.reset()
	audio.stop_loops()
	vfx.set_frozen(value)
	street.set_frozen(value)
	if not value:
		_ease_in_left = EASE_IN_TIME
	pause_changed.emit(value)


func join(from: int, to: int) -> void:
	if phase == Phase.DARK or exchange.link(from, to):
		return
	if exchange.free_cord() < 0:
		noted.emit("NO CORD LEFT")
		_sound(&"release", 0.7)


func pull(house: int) -> void:
	if not exchange.pull(house):
		if exchange.houses[house].state == Exchange.State.TALKING:
			noted.emit("STILL TALKING")
			_sound(&"click", 0.8)
		return
	points += PULL_POINTS * exchange.times()
	_sound(&"release", 1.2)


func _begin() -> void:
	points = 0
	elapsed = 0.0
	is_new_best = false
	_hurt = 0.0
	_trauma = 0.0
	_ease_in_left = 0.0
	_bot.reset()
	exchange.reset()
	# a run may begin while the cart is still on its way
	phase = Phase.WORKING if street.is_parked() else Phase.ROLLING
	exchange.is_calm = phase == Phase.ROLLING
	_open_town(maxf(street.stop(), street.distance))
	towns[1 - _here].visible = false
	_place_camera()


func _run(delta: float) -> void:
	exchange.step(delta)
	street.step(delta)
	match phase:
		Phase.WORKING:
			if exchange.here >= CALLS_PER_PLACE:
				exchange.is_calm = true
				if exchange.is_silent():
					_roll_on()
		Phase.ROLLING:
			if street.is_parked():
				phase = Phase.WORKING
				exchange.is_calm = false
		Phase.DARK:
			_dark_left -= delta
			if _dark_left <= 0.0:
				_finish()
	for town in towns:
		town.roll(street.distance)
		if town.visible and town != towns[_here] and town.position.x < -Street.REACH * 0.7:
			town.visible = false
	towns[_here].show_calls(exchange, delta)
	_operator.show_cords(exchange, street.distance, street.speed, delta)
	if state == State.PLAYING:
		_show_pad()
	_hurt = maxf(_hurt - delta * 2.0, 0.0)
	console.set_hurt(_hurt if state == State.PLAYING else 0.0)
	_place_camera()


func _show_pad() -> void:
	pad.next_cord = exchange.free_cord()
	for i in Exchange.HOUSES:
		var one := exchange.houses[i]
		var lamp := JackPad.Lamp.OFF
		match one.state:
			Exchange.State.RINGING:
				lamp = JackPad.Lamp.URGENT if one.is_urgent or one.patience < 0.3 else JackPad.Lamp.RINGING
			Exchange.State.TALKING:
				lamp = JackPad.Lamp.TALKING
			Exchange.State.DONE:
				lamp = JackPad.Lamp.DONE
		pad.show_jack(i, one.cord, lamp)


func _roll_on() -> void:
	phase = Phase.ROLLING
	points += 100 * exchange.times()
	noted.emit("TOWN DONE +%d" % (100 * exchange.times()))
	_sound(&"toot")
	towns[_here].quiet()
	street.travel()
	_here = 1 - _here
	exchange.settle()
	exchange.is_calm = true
	_open_town(street.stop())


func _open_town(at: float) -> void:
	var mix := street.mix_at(at)
	towns[_here].raise(CentralPlaces.ALL[mix[1]], exchange, at)


func _spot(house: int) -> Vector3:
	return towns[_here].position + TownView.spot(house) + Vector3(0, 1.0, 0.9)


func _on_connected(from: int, to: int, gain: int) -> void:
	points += gain
	_operator.cheer()
	for house: int in [from, to]:
		towns[_here].hop(house)
		vfx.burst(_spot(house), JackPad.COLORS[exchange.houses[from].cord], 0.6)
	_sound(&"catch", 0.8)
	_sound(&"link", minf(1.0 + exchange.streak * 0.015, 1.4))
	noted.emit("HELLO! +%d" % gain)


func _on_wronged(_from: int, _to: int) -> void:
	_sound(&"clank")
	_hurt = 0.4
	noted.emit("WRONG NUMBER")


func _on_stormed(house: int) -> void:
	vfx.burst(_spot(house), CentralFactory.ALARM, 1.2)
	towns[_here].hop(house)
	_sound(&"snap", 0.8)
	_hurt = 0.8
	_shake(0.5)
	noted.emit("A FUSE BLEW")


func _on_dead() -> void:
	phase = Phase.DARK
	_dark_left = DARK_TIME
	audio.stop_loops()
	_sound(&"game_over")
	announced.emit("LINES DOWN")


# both rows of houses with their bubbles, and the cart below
func _place_camera() -> void:
	var view := _camera.get_viewport().get_visible_rect().size
	var away := EYE.z - MIDDLE_Z
	var low := atan((LOW - EYE.y) / (EYE.z - Operator.STAND.z - 0.7))
	var high := atan((HIGH - EYE.y) / away)
	high += (high - low) * STRIP / (view.y - STRIP)
	var reach := maxf(tan((high - low) * 0.5) * view.x / view.y, HALF_WIDTH / away)
	_camera.fov = rad_to_deg(atan(reach)) * 2.0
	_camera.position = EYE
	# whatever is spare goes to the sky
	_camera.rotation = Vector3(low + atan(reach * view.y / view.x), 0, 0)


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
