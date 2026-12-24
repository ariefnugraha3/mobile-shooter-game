class_name TinKite
extends Cartridge

# kite fighting from a becak. pull the string to fly where the nose points, let go to turn it, and
# cut the strings of the others by running across them. every few cuts the becak rolls on

signal state_changed(state: State)
signal pause_changed(paused: bool)
signal announced(text: String)
signal noted(text: String)

enum State { MENU, PLAYING, OVER }
enum Phase { FLYING, ROLLING, LOST }

const MAX_DELTA := 0.05
const CUTS_PER_PLACE := 5
const LOST_TIME := 2.6
const DEMO_CUTS := 12
const CATCH_POINTS := 60
# another cut this soon after the last one pays more
const ROW_TIME := 9.0
const ROW_POINTS := 40

const EYE := Vector3(0, 2.4, 11.5)
const LOW := -2.25
const HIGH := 11.7
const HALF_WIDTH := 4.95
# the strip covers the upper edge of the picture
const STRIP := 26.0

const EASE_IN_TIME := 0.8
const EASE_IN_FROM := 0.15

var state := State.MENU
var phase := Phase.FLYING
var paused := false
var duel := KiteDuel.new()
var points := 0
var fetched := 0
var row := 0
var elapsed := 0.0
var is_new_best := false

var _cuts_here := 0
var _row_left := 0.0
var _lost_left := 0.0
var _hurt := 0.0
var _trauma := 0.0
var _ease_in_left := 0.0
var _spark_in := 0.0
var _bot := KiteBot.new()

@onready var audio: AudioSynth = console.audio
@onready var pad: KitePad = console.pad
@onready var street: KiteStreet = %Street
@onready var vfx: Vfx = %Vfx
@onready var kites: Kites = %Kites
@onready var _becak: Becak = %Becak
@onready var _camera: Camera3D = %Camera3D


func _ready() -> void:
	street.build(randi() % KitePlaces.ALL.size())
	vfx.build()
	kites.build()
	_becak.build()
	_becak.position = Vector3(KiteDuel.HAND.x - 0.62, 0, Kites.PLANE)
	street.arrived.connect(func() -> void: announced.emit(street.place_name()))
	duel.cut.connect(_on_cut)
	duel.caught.connect(_on_caught)
	duel.warned.connect(_on_warned)
	duel.struck.connect(func(_rival: KiteDuel.Kite) -> void: _sound(&"fling", 0.8))
	duel.scraped.connect(_on_scraped)
	duel.lost.connect(_on_lost)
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
		_bot.think(duel, delta)
		_run(delta, _bot.is_held, _bot.pulled)
		if phase == Phase.LOST or duel.cuts > DEMO_CUTS:
			_begin()
	elif is_simulating():
		_ease_in_left = maxf(_ease_in_left - delta, 0.0)
		step(delta * lerpf(1.0, EASE_IN_FROM, _ease_in_left / EASE_IN_TIME))


func step(delta: float) -> void:
	elapsed += delta
	_run(delta, pad.reel.is_held, pad.reel.take())


func is_simulating() -> bool:
	return state == State.PLAYING and not paused


func score() -> int:
	return points


# what to do right now, for as long as that should not be known yet
func advice() -> String:
	if state != State.PLAYING or phase == Phase.LOST or duel.cuts > 2:
		return ""
	if elapsed < 9.0 and duel.cuts == 0 and duel.mine.touch == Vector2.INF and not _is_touching():
		return "PULL TO FLY" if not pad.reel.is_held else "LET GO TO TURN THE NOSE"
	if duel.rivals.any(func(rival: KiteDuel.Kite) -> bool: return rival.mood == KiteDuel.Mood.FALLING):
		return "CATCH IT"
	if _is_touching():
		return "PULL! PULL!"
	return "FLY ACROSS ITS STRING" if not duel.rivals.is_empty() else ""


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


# begins in the place of the picture
func start_run() -> void:
	if state == State.PLAYING:
		return
	pad.reset()
	audio.play(&"upgrade")
	vfx.reset()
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
	fetched = 0
	row = 0
	elapsed = 0.0
	is_new_best = false
	_cuts_here = 0
	_row_left = 0.0
	_hurt = 0.0
	_trauma = 0.0
	_ease_in_left = 0.0
	_bot.reset()
	duel.reset()
	phase = Phase.FLYING if street.is_parked() else Phase.ROLLING
	duel.is_calm = phase == Phase.ROLLING
	_place_camera()


func _run(delta: float, is_held: bool, pulled: float) -> void:
	street.step(delta)
	duel.step(delta, is_held, pulled)
	_row_left -= delta
	if _row_left <= 0.0:
		row = 0
	match phase:
		Phase.FLYING:
			if _cuts_here >= CUTS_PER_PLACE:
				duel.is_calm = true
				if duel.is_clear():
					phase = Phase.ROLLING
					_cuts_here = 0
					street.travel()
					_sound(&"bell")
		Phase.ROLLING:
			if street.is_parked():
				phase = Phase.FLYING
				duel.is_calm = false
		Phase.LOST:
			_lost_left -= delta
			if _lost_left <= 0.0:
				_finish()
	kites.show_duel(duel, delta)
	_becak.roll(street.distance, street.speed)
	_rub(delta)
	_hurt = maxf(_hurt - delta * 2.0, 0.0)
	console.set_hurt(_hurt if state == State.PLAYING else 0.0)
	_place_camera()


func _is_touching() -> bool:
	return duel.rivals.any(func(rival: KiteDuel.Kite) -> bool: return rival.touch != Vector2.INF)


# sparks and a hiss where two strings rub
func _rub(delta: float) -> void:
	_spark_in -= delta
	var most := 0.0
	for rival in duel.rivals:
		if rival.touch == Vector2.INF:
			continue
		most = maxf(most, maxf(duel.mine.rate, rival.rate))
		if rival.mood == KiteDuel.Mood.PULL:
			_hurt = maxf(_hurt, 0.45 * (1.0 - duel.mine.rate * 0.6))
		if _spark_in <= 0.0:
			var is_ours := duel.mine.rate >= rival.rate
			vfx.spark(Kites.place(rival.touch, 0.5), Color("ffe9a0") if is_ours else Color("ff6a3c"), 0.5 + most * 0.7)
	if _spark_in <= 0.0:
		_spark_in = 0.09
	if state != State.PLAYING:
		return
	audio.sustain(&"spray", 1.1 + most * 0.9, 0.25 + most * 0.75 if most > 0.0 else 0.0)
	audio.sustain(&"rumble", 0.8 + street.speed * 0.03, clampf(street.speed * 0.1, 0.0, 1.0))


func _on_cut(rival: KiteDuel.Kite) -> void:
	_cuts_here += 1
	row = row + 1 if _row_left > 0.0 else 1
	_row_left = ROW_TIME
	var gain := int(KiteDuel.SPECS[rival.kind].points) + (row - 1) * ROW_POINTS
	points += gain
	vfx.burst(Kites.place(rival.at, 0.6), Color("ffe08a"), 1.0)
	_sound(&"snap")
	_sound(&"ship")
	_shake(0.45)
	noted.emit("CUT +%d" % gain if row < 2 else "%d IN A ROW +%d" % [row, gain])


func _on_caught(rival: KiteDuel.Kite) -> void:
	fetched += 1
	points += CATCH_POINTS
	vfx.burst(Kites.place(rival.at, 0.6), Color("9ff0a0"), 0.9)
	_sound(&"aboard")
	noted.emit("CAUGHT +%d" % CATCH_POINTS)


func _on_warned(rival: KiteDuel.Kite) -> void:
	if rival.touch != Vector2.INF:
		_sound(&"tick")


func _on_scraped() -> void:
	vfx.burst(Kites.place(duel.mine.at + Vector2(0, -0.8), 0.4), Color("7c8f4a"), 0.9)
	_sound(&"clatter")
	_shake(0.4)
	_hurt = 1.0
	if state == State.PLAYING:
		noted.emit("TOO LOW")


func _on_lost() -> void:
	phase = Phase.LOST
	_lost_left = LOST_TIME
	audio.stop_loops()
	_sound(&"snap", 0.8)
	_sound(&"game_over")
	_shake(0.9)
	announced.emit("STRING CUT")


# from below the wheels up to the highest kite, and never narrower than the sky one can fly in
func _place_camera() -> void:
	var view := _camera.get_viewport().get_visible_rect().size
	var away := EYE.z - Kites.PLANE
	var low := atan((LOW - EYE.y) / away)
	var high := atan((HIGH - EYE.y) / away)
	high += (high - low) * STRIP / (view.y - STRIP)
	var pitch := (low + high) * 0.5
	var reach := maxf(tan((high - low) * 0.5) * view.x / view.y, HALF_WIDTH * cos(pitch) / away)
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
