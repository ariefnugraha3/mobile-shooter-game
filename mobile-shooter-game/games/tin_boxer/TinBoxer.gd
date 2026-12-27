class_name TinBoxer
extends Cartridge

# a boxing ring on a wagon. boxers made of household tin wind themselves up for a series of blows,
# whoever blocks them finds them run down and open

signal state_changed(state: State)
signal pause_changed(paused: bool)
signal announced(text: String)
signal noted(text: String)

enum State { MENU, PLAYING, OVER }
enum Phase { FIGHTING, DRIVING, LOST }

const MAX_DELTA := 0.05
const BOLTS := 8
# bolts that go back in after a win
const REPAIR := 2
const WINS_PER_PLACE := 2
const SHORT_WAY := 15.0
const LOST_TIME := 2.2
const DEMO_WINS := 5

const BLOCK_POINTS := 5
const SHARP_POINTS := 15
const HIT_POINTS := 10
const WIN_POINTS := 100
const CLEAN_POINTS := 100

const EYE := Vector3(0, 2.75, 7.7)
const TILT := -0.1

const EASE_IN_TIME := 0.8
const EASE_IN_FROM := 0.15

var state := State.MENU
var phase := Phase.FIGHTING
var paused := false
var bout := Bout.new()
var bolts := BOLTS
var points := 0
var wins := 0
var elapsed := 0.0
var is_new_best := false

var _is_clean := true
var _phase_left := 0.0
var _wound := 0
var _hurt := 0.0
var _trauma := 0.0
var _knock := 0.0
var _ease_in_left := 0.0
var _bot := BoxerBot.new()

@onready var audio: AudioSynth = console.audio
@onready var pad: GuardPad = console.pad
@onready var street: Street = %Street
@onready var vfx: Vfx = %Vfx
@onready var _camera: Camera3D = %Camera3D
@onready var _foe: Challenger = %Challenger
@onready var _gear: Gear = %Gear
@onready var _fans: Fans = %Fans


func _ready() -> void:
	street.build(randi() % BoxerPlaces.ALL.size())
	vfx.build()
	_foe.build(vfx)
	_gear.build()
	_fans.build()
	var ring := MeshInstance3D.new()
	ring.mesh = BoxerFactory.ring()
	ring.material_override = MaterialFactory.lit()
	$World3D.add_child(ring)
	street.arrived.connect(func() -> void: announced.emit(street.place_name()))
	pad.left.tapped.connect(_punch.bind(-1))
	pad.right.tapped.connect(_punch.bind(1))
	pad.guard.moved.connect(func() -> void: if is_simulating(): _sound(&"release"))
	bout.aimed.connect(func(side: int) -> void: _sound(&"cast", 1.0 + side * 0.22))
	bout.feinted.connect(func(side: int) -> void: _sound(&"cast", 1.0 + side * 0.22))
	bout.blocked.connect(_on_blocked)
	bout.struck.connect(_on_struck)
	bout.opened.connect(func(_seconds: float) -> void: _sound(&"creak", 1.5))
	bout.hit.connect(_on_hit)
	bout.clanked.connect(_on_clanked)
	bout.floored.connect(_on_floored)
	_begin()
	_set_state(State.MENU)


func _process(delta: float) -> void:
	delta = minf(delta, MAX_DELTA)
	_trauma = maxf(_trauma - delta * 2.6, 0.0)
	var shake := _trauma * _trauma * 0.3
	_camera.h_offset = randf_range(-shake, shake)
	_camera.v_offset = randf_range(-shake, shake)


func _physics_process(delta: float) -> void:
	delta = minf(delta, MAX_DELTA)
	if state == State.MENU:
		_bot.think(bout, delta)
		bout.set_guard(_bot.guard)
		if _bot.punch != 0:
			bout.punch(_bot.punch)
		bolts = BOLTS
		_run(delta)
		if wins > DEMO_WINS:
			_begin()
	elif is_simulating():
		_ease_in_left = maxf(_ease_in_left - delta, 0.0)
		step(delta * lerpf(1.0, EASE_IN_FROM, _ease_in_left / EASE_IN_TIME))


func step(delta: float) -> void:
	elapsed += delta
	bout.set_guard(pad.guard.place)
	_run(delta)


func is_simulating() -> bool:
	return state == State.PLAYING and not paused


func score() -> int:
	return points


# what to do right now, for as long as that should not be known yet
func advice() -> String:
	if state != State.PLAYING or phase != Phase.FIGHTING or wins > 1:
		return ""
	match bout.mood:
		Bout.Mood.AIMING:
			if bout.guard == bout.side:
				return "HOLD IT THERE"
			return ["GUARD LEFT", "GUARD THE MIDDLE", "GUARD RIGHT"][bout.side + 1]
		Bout.Mood.OPEN:
			return "HIT RIGHT" if bout.cover < 0 else "HIT LEFT"
		Bout.Mood.RESTING:
			return "WATCH THE GLOVES" if wins == 0 else ""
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


func max_bolts() -> int:
	return int(Difficulty.pick(_run_difficulty, BOLTS, BOLTS, 6))


# the wagon stays where it is, only the first boxer comes in again
func start_run() -> void:
	if state == State.PLAYING:
		return
	pad.reset()
	audio.play(&"upgrade")
	vfx.reset()
	_run_difficulty = difficulty
	bout.apply_difficulty(difficulty)
	_begin()
	_set_state(State.PLAYING)
	audio.play(&"gong")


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
	wins = 0
	bolts = max_bolts()
	elapsed = 0.0
	is_new_best = false
	_is_clean = true
	_hurt = 0.0
	_trauma = 0.0
	_knock = 0.0
	_ease_in_left = 0.0
	_bot.reset()
	bout.setup(0)
	phase = Phase.FIGHTING
	_foe.enter(bout)
	_foe.visible = true
	_place_camera(0.0)


func _run(delta: float) -> void:
	match phase:
		Phase.FIGHTING:
			bout.step(delta)
			_click_up()
			if bout.mood == Bout.Mood.FLOORED and bout.clock >= bout.length:
				_drive()
		Phase.DRIVING:
			if street.is_parked():
				_next()
		Phase.LOST:
			_phase_left -= delta
			if _phase_left <= 0.0:
				_finish()
	street.step(delta)
	if state == State.PLAYING:
		audio.sustain(&"rumble", 0.8 + street.speed * 0.05, minf(street.speed * 0.08, 0.8))
	_fans.step(delta, street)
	if _foe.visible:
		_foe.show_bout(bout, delta)
	_gear.show_bout(bout, _foe, delta)
	_place_camera(delta)
	_hurt = maxf(_hurt - delta * 2.4, 0.0)
	console.set_hurt(_hurt if state == State.PLAYING else 0.0)


# one click of the key for every blow it is wound up for
func _click_up() -> void:
	var wound := 0
	if bout.mood == Bout.Mood.RESTING and bout.is_winding:
		wound = ceili(bout.count * minf(bout.share() * 1.4, 1.0))
	if wound > _wound:
		_sound(&"click", 0.8 + wound * 0.08)
	_wound = wound


func _punch(side: int) -> void:
	if is_simulating() and phase == Phase.FIGHTING:
		bout.punch(side)
		_sound(&"pass", 1.5)


func _on_blocked(side: int, is_sharp: bool) -> void:
	_gear.block()
	_sound(&"clank", 1.25 if is_sharp else 1.0)
	vfx.spark(Vector3(side * Gear.SPREAD, 1.6, 3.4), Color("fff0a0") if is_sharp else BoxerFactory.STEEL, 1.1)
	_shake(0.3)
	_score(SHARP_POINTS if is_sharp else BLOCK_POINTS)
	if is_sharp:
		noted.emit("SHARP +%d" % SHARP_POINTS)


func _on_struck(_side: int) -> void:
	_is_clean = false
	_sound(&"hurt")
	_shake(1.0)
	_fans.cheer(0.4)
	if state != State.PLAYING:
		return
	_hurt = 1.0
	_knock = 1.0
	bolts -= 1
	if bolts <= 0:
		_lose()


func _on_hit(side: int, streak: int) -> void:
	_foe.hit(side)
	_fans.cheer(0.35)
	_sound(&"punch", 0.9 + minf(streak, 8) * 0.05)
	vfx.spark(_foe.cheek(side) + Vector3(0, 0, 0.4), BoxerFactory.LAMP_ON, 1.3)
	_shake(0.25)
	_score(HIT_POINTS * mini(streak, 5))


func _on_clanked(side: int) -> void:
	_sound(&"tock", 0.8)
	vfx.spark(_foe.cheek(side) + Vector3(0, 0, 0.4), BoxerFactory.STEEL, 0.7)


func _on_floored() -> void:
	wins += 1
	var gain := WIN_POINTS + bout.number * 20 + (CLEAN_POINTS if _is_clean else 0)
	_score(gain)
	_sound(&"kill", 0.7)
	_sound(&"gong")
	_fans.cheer(1.0)
	_shake(0.7)
	announced.emit("PERFECT K.O." if _is_clean else "K.O.")
	noted.emit("+%d" % gain)


func _drive() -> void:
	phase = Phase.DRIVING
	_foe.visible = false
	if bolts < max_bolts():
		bolts = mini(bolts + int(Difficulty.pick(_run_difficulty, 4, REPAIR, 1)), max_bolts())
		_sound(&"upgrade")
	if wins % WINS_PER_PLACE == 0:
		street.travel()
	else:
		street.move_on(SHORT_WAY)


func _next() -> void:
	phase = Phase.FIGHTING
	_is_clean = true
	bout.setup(wins)
	_foe.enter(bout)
	_foe.visible = true
	announced.emit(Foes.title(wins))
	_sound(&"gong")


func _lose() -> void:
	phase = Phase.LOST
	_phase_left = LOST_TIME
	audio.stop_loops()
	_sound(&"game_over")
	announced.emit("K.O.")


# knocked back by a blow, and flat on the back at the end
func _place_camera(delta: float) -> void:
	_knock = maxf(_knock - delta * 3.0, 0.0)
	var fall := smoothstep(0.0, 1.0, 1.0 - _phase_left / LOST_TIME * 1.5 + 0.5) if phase == Phase.LOST else 0.0
	_camera.position = EYE + Vector3(0, -fall * 1.9, _knock * 0.35 + fall * 0.8)
	_camera.rotation = Vector3(TILT + _knock * 0.09 + fall * 0.55, 0, fall * 0.3)


func _score(gain: int) -> void:
	points += gain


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
