class_name TinFire
extends Cartridge

# an old hand pump against burning houses. every stroke lifts the water by one floor, the lever
# turns it, and what burns too long is lost

signal state_changed(state: State)
signal pause_changed(paused: bool)
signal announced(text: String)
signal noted(text: String)

enum State { MENU, PLAYING, OVER }
enum Phase { FIGHTING, CHEERING, DRIVING, FALLEN }

const MAX_DELTA := 0.05
const HOUSES_PER_PLACE := 2
const SHORT_WAY := 24.0
const CHEER_TIME := 1.6
const FALLEN_TIME := 2.4
const DEMO_HOUSES := 4
# there is no wind at first, and never more than this
const WIND_FROM := 2
const WIND_EACH := 0.14

const FIRE_POINTS := 10
const PERSON_POINTS := 50
const HOUSE_POINTS := 100
const WINDOW_POINTS := 5

const TILT := 0.16
const ROOF := 2.2
const BELOW := 2.0
const BESIDE := 0.7
# the engine and its crew have to fit as well
const NARROWEST := 7.6

const EASE_IN_TIME := 0.8
const EASE_IN_FROM := 0.15

var state := State.MENU
var phase := Phase.FIGHTING
var paused := false
var blaze := Blaze.new()
var hose := Hose.new()
var points := 0
var houses := 0
var rescued := 0
var elapsed := 0.0
var is_new_best := false

var _phase_left := 0.0
var _hurt := 0.0
var _trauma := 0.0
var _ease_in_left := 0.0
# how much the camera has to show, eased from house to house
var _frame := Vector2.ZERO
var _bot := FireBot.new()
var _views: Array[HouseView] = [HouseView.new(), HouseView.new()]
var _now := 0

@onready var audio: AudioSynth = console.audio
@onready var pad: PumpPad = console.pad
@onready var street: Street = %Street
@onready var vfx: Vfx = %Vfx
@onready var _camera: Camera3D = %Camera3D
@onready var _engine: EngineView = %Engine


func _ready() -> void:
	street.build(randi() % FirePlaces.ALL.size())
	vfx.build()
	_engine.build()
	for view in _views:
		$World3D.add_child(view)
	street.arrived.connect(func() -> void: announced.emit(street.place_name()))
	pad.pumped.connect(_pump)
	hose.stroked.connect(_on_stroked)
	blaze.lit.connect(func(_one: Blaze.Pane) -> void: _sound(&"cast", 0.6))
	blaze.put_out.connect(_on_put_out)
	blaze.burnt_out.connect(_on_burnt_out)
	blaze.burst.connect(_on_burst)
	blaze.saved.connect(_on_saved)
	blaze.fell.connect(_on_fell)
	_begin()
	_set_state(State.MENU)


func _process(delta: float) -> void:
	delta = minf(delta, MAX_DELTA)
	_trauma = maxf(_trauma - delta * 2.4, 0.0)
	var shake := _trauma * _trauma * 0.5
	_camera.h_offset = randf_range(-shake, shake)
	_camera.v_offset = randf_range(-shake, shake)


func _physics_process(delta: float) -> void:
	delta = minf(delta, MAX_DELTA)
	if state == State.MENU:
		_bot.think(blaze, hose, delta)
		if _bot.stroke != 0:
			hose.stroke(_bot.stroke)
		_run(delta, _bot.lever, _bot.is_held)
		if houses > DEMO_HOUSES or phase == Phase.FALLEN:
			_begin()
	elif is_simulating():
		_ease_in_left = maxf(_ease_in_left - delta, 0.0)
		step(delta * lerpf(1.0, EASE_IN_FROM, _ease_in_left / EASE_IN_TIME))


func step(delta: float) -> void:
	elapsed += delta
	_run(delta, pad.lever.value, pad.is_held())


func is_simulating() -> bool:
	return state == State.PLAYING and not paused


func score() -> int:
	return points


# what to do right now, for as long as that should not be known yet
func advice() -> String:
	if state != State.PLAYING or phase != Phase.FIGHTING or houses > 2:
		return ""
	var fires := blaze.burning()
	if fires.is_empty():
		return ""
	if houses == 0:
		if hose.pressure < Hose.LOWEST + 0.2:
			return "PUMP LEFT, RIGHT, LEFT"
		var highest: int = fires.map(func(one: Blaze.Pane) -> int: return one.floor).max()
		if hose.pressure > highest + 0.8:
			return "LET GO, IT SINKS"
		return "HOLD A PEDAL, IT STAYS UP" if points < 30 else ""
	if houses == WIND_FROM and absf(hose.wind) > 0.05 and blaze.clock < 7.0:
		return "THE WIND BENDS IT"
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


var _run_difficulty: Difficulty.Level = Difficulty.DEFAULT


# begins in the street of the picture
func start_run() -> void:
	if state == State.PLAYING:
		return
	pad.reset()
	audio.play(&"upgrade")
	vfx.reset()
	_run_difficulty = difficulty
	blaze.apply_difficulty(difficulty)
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


func _begin() -> void:
	points = 0
	houses = 0
	rescued = 0
	elapsed = 0.0
	is_new_best = false
	_hurt = 0.0
	_trauma = 0.0
	_ease_in_left = 0.0
	_bot.reset()
	phase = Phase.FIGHTING
	_views[1 - _now].visible = false
	_raise(street.distance)
	_frame = _needed()
	_place_camera()


# the next house, at this point of the street
func _raise(at: float) -> void:
	blaze.setup(houses)
	var blows := 0.0
	var wind_from := int(Difficulty.pick(_run_difficulty, 4, WIND_FROM, 1))
	var wind_each := float(Difficulty.pick(_run_difficulty, 0.1, WIND_EACH, 0.22))
	if houses >= wind_from:
		blows = minf((houses - wind_from + 2) * wind_each, 1.0) * randf_range(0.6, 1.0) * (1.0 if randf() < 0.5 else -1.0)
	hose.setup(blaze.size, blows)
	var place := street.mix_at(at)
	_views[_now].raise(FirePlaces.ALL[place[1]].style, blaze.size, at)


func _run(delta: float, lever: float, is_held: bool) -> void:
	match phase:
		Phase.FIGHTING:
			hose.step(delta, lever, blaze.size.x, is_held)
			blaze.step(delta, hose.hit, hose.is_flowing())
		Phase.CHEERING:
			_phase_left -= delta
			hose.step(delta, lever, blaze.size.x, false)
			if _phase_left <= 0.0:
				_drive()
		Phase.DRIVING:
			if street.is_parked():
				phase = Phase.FIGHTING
				_views[1 - _now].visible = false
				announced.emit("HOUSE %d" % (houses + 1))
				_sound(&"bell")
		Phase.FALLEN:
			_phase_left -= delta
			hose.step(delta, lever, blaze.size.x, false)
			if _phase_left <= 0.0:
				_finish()
	street.step(delta)
	_show(delta)
	_hum()
	_hurt = maxf(_hurt - delta * 2.0, 0.0)
	console.set_hurt(_hurt if state == State.PLAYING else 0.0)


func _show(delta: float) -> void:
	var view := _views[_now]
	view.show_blaze(blaze, street.distance, delta)
	if _views[1 - _now].visible:
		# what was saved stays as it was, and is left behind
		_views[1 - _now].position.x = _views[1 - _now].stop - street.distance
	var hit := view.window(hose.hit.x, hose.hit.y)
	_engine.show_pump(hose, hit, hose.is_flowing() and phase != Phase.DRIVING, street.speed, delta)
	_frame = _frame.lerp(_needed(), 1.0 - exp(-delta * 1.6))
	_place_camera()


func _hum() -> void:
	if state != State.PLAYING:
		return
	audio.sustain(&"rumble", 0.8 + street.speed * 0.05, minf(street.speed * 0.08, 0.8))
	var is_there := hose.is_flowing() and phase != Phase.DRIVING
	audio.sustain(&"spray", 0.85 + hose.height * 0.05, 0.75 if is_there else 0.0)


func _pump(side: int) -> void:
	if is_simulating() and phase == Phase.FIGHTING:
		hose.stroke(side)


func _on_stroked(side: int, is_good: bool) -> void:
	_engine.stroke(side)
	_sound(&"pump", (1.0 if side < 0 else 1.14) if is_good else 0.7)


func _on_put_out(one: Blaze.Pane) -> void:
	var at := _views[_now].window(one.column, one.floor) + Vector3(0, 0, 0.4)
	vfx.spark(at, Color("dfe8ea"), 1.5)
	_sound(&"hiss")
	points += FIRE_POINTS
	if one.has_person:
		rescued += 1
		points += PERSON_POINTS
		vfx.burst(at, FireFactory.BRASS, 0.8)
		_sound(&"aboard")
		noted.emit("RESCUED +%d" % PERSON_POINTS)


func _on_burnt_out(one: Blaze.Pane) -> void:
	vfx.burst(_views[_now].window(one.column, one.floor) + Vector3(0, 0, 0.4), Color("3a322e"), 1.2)
	_sound(&"hurt")
	_shake(0.5)
	_hurt = 1.0


func _on_burst(one: Blaze.Pane) -> void:
	vfx.burst(_views[_now].window(one.column, one.floor) + Vector3(0, 0, 0.5), Color("e8a83a"), 1.6)
	_sound(&"explosion")
	_shake(0.7)


func _on_saved() -> void:
	houses += 1
	var kept := blaze.windows.size() - blaze.lost
	var gain := HOUSE_POINTS + WINDOW_POINTS * kept
	points += gain
	phase = Phase.CHEERING
	_phase_left = CHEER_TIME
	_sound(&"ship")
	announced.emit("SAVED" if blaze.lost > 0 else "SPOTLESS")
	noted.emit("+%d" % gain)


func _on_fell() -> void:
	phase = Phase.FALLEN
	_phase_left = FALLEN_TIME
	audio.stop_loops()
	_views[_now].fall()
	var middle := _views[_now].window((blaze.size.x - 1) * 0.5, blaze.size.y * 0.4)
	for i in 4:
		vfx.burst(middle + Vector3((i - 1.5) * 1.4, i % 2 * 1.6, 0.8), Color("4a403a"), 2.2)
	_sound(&"crash", 0.7)
	_sound(&"game_over")
	_shake(1.0)
	announced.emit("IT FELL")


func _drive() -> void:
	phase = Phase.DRIVING
	audio.sustain(&"spray", 1.0, 0.0)
	if houses % HOUSES_PER_PLACE == 0:
		street.travel()
	else:
		street.move_on(SHORT_WAY)
	_now = 1 - _now
	_raise(street.stop())


# in front of the house: how wide and how high the picture has to be
func _needed() -> Vector2:
	return Vector2(maxf(FireFactory.width(blaze.size.x) + BESIDE * 2.0, NARROWEST), FireFactory.height(blaze.size.y) + ROOF + BELOW)


func _place_camera() -> void:
	var view := _camera.get_viewport().get_visible_rect().size
	var reach := tan(deg_to_rad(_camera.fov) * 0.5)
	var away := maxf(_frame.x * 0.5 / reach, _frame.y * 0.5 / (reach * view.y / view.x))
	var middle := Vector3(0, Street.GROUND_Y - BELOW + _frame.y * 0.5, HouseView.FRONT_Z)
	_camera.rotation = Vector3(-TILT, 0, 0)
	_camera.position = middle + Vector3(0, sin(TILT), cos(TILT)) * away


func _shake(amount: float) -> void:
	if state == State.PLAYING:
		_trauma = maxf(_trauma, amount)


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
