class_name TinMarble
extends Cartridge

# a glass marble rolls along a narrow way above the clouds and takes the little ones it meets with
# it. every gate with a bell gives time, more for each little one that arrives

signal state_changed(state: State)
signal pause_changed(paused: bool)
signal announced(text: String)
signal noted(text: String)

enum State { MENU, PLAYING, OVER }
enum Phase { LAYING, ROLLING, STOPPED }

const MAX_DELTA := 0.05
const LEGS_PER_PLACE := 2
# pixels a second on the ball of the deck to units a second up there
const GEAR := 0.0075
const GATE_POINTS := 30
const LITTLE_POINTS := 10
const LOW := 8.0
const STOP_TIME := 1.8
const TEACH_LEGS := 1
const DEMO_LEGS := 5

const TILT := 0.74
const AWAY := 13.5
const LOOK := Vector3(0, 0.6, -3.4)
const FOLLOW_X := 0.86

const EASE_IN_TIME := 0.8
const EASE_IN_FROM := 0.15

var state := State.MENU
var phase := Phase.ROLLING
var paused := false
var marble := Marble.new()
var clock := MarbleClock.new()
var points := 0
var leg := 0
var elapsed := 0.0
var brought := 0
var most := 0
var is_new_best := false

var _gate_from := 0.0
var _curtain := 0.0
var _stop_left := 0.0
var _view := Vector2.ZERO
var _hurt := 0.0
var _trauma := 0.0
var _ease_in_left := 0.0
var _bot := MarbleBot.new()

@onready var audio: AudioSynth = console.audio
@onready var pad: BallPad = console.pad
@onready var way: SkyWay = %SkyWay
@onready var vfx: Vfx = %Vfx
@onready var _camera: Camera3D = %Camera3D


func _ready() -> void:
	way.build(randi() % MarblePlaces.ALL.size())
	vfx.build()
	way.arrived.connect(func() -> void: announced.emit(way.place_name()))
	marble.landed.connect(func(force: float) -> void: _sound(&"tock", clampf(1.5 - force * 0.06, 0.8, 1.4)))
	marble.knocked.connect(_on_knocked)
	marble.fell.connect(_on_fell)
	marble.gathered.connect(_on_gathered)
	marble.scattered.connect(func(at: Vector3) -> void: vfx.spark(_on_way(at), MarbleFactory.SWIRL, 0.9))
	marble.rang.connect(_on_rang)
	_begin()
	_set_state(State.MENU)


func _process(delta: float) -> void:
	_trauma = maxf(_trauma - minf(delta, MAX_DELTA) * 2.6, 0.0)
	var shake := _trauma * _trauma * 0.25
	_camera.h_offset = randf_range(-shake, shake)
	_camera.v_offset = randf_range(-shake, shake)


func _physics_process(delta: float) -> void:
	delta = minf(delta, MAX_DELTA)
	if state == State.MENU:
		_bot.think(marble, delta)
		clock.left = MarbleClock.START
		_run(delta, _bot.spin, true)
		if leg > DEMO_LEGS:
			_begin()
	elif is_simulating():
		_ease_in_left = maxf(_ease_in_left - delta, 0.0)
		step(delta * lerpf(1.0, EASE_IN_FROM, _ease_in_left / EASE_IN_TIME))


func step(delta: float) -> void:
	elapsed += delta
	_run(delta, Vector2(pad.ball.spin.x, -pad.ball.spin.y) * GEAR, pad.ball.is_held)


func is_simulating() -> bool:
	return state == State.PLAYING and not paused


func score() -> int:
	return points


func gate_progress() -> float:
	var to := Course.gate_at(marble.course.next_gate(marble.s))
	return clampf((marble.s - _gate_from) / maxf(to - _gate_from, 1.0), 0.0, 1.0)


func is_curtain_down() -> bool:
	return _curtain > 0.0


# what to do right now, for as long as that should not be known yet
func advice() -> String:
	if state != State.PLAYING or phase != Phase.ROLLING or marble.away > 0.0:
		return ""
	if marble.s < 3.0 and leg == 0:
		return "SWIPE THE BALL UP"
	for beater in marble.course.beaters:
		if leg <= 5 and beater.s > marble.s and beater.s < marble.s + 5.0:
			return "HOLD TO STOP, WAIT"
	if leg <= 6 and marble.slab != null and marble.slab.kind == Course.Kind.MOVER:
		return "STAY ON IT"
	for slab in marble.course.slabs:
		if leg <= 6 and slab.kind == Course.Kind.MOVER and slab.from > marble.s and slab.from < marble.s + 5.0:
			return "WAIT FOR THE LIFT"
	if leg <= TEACH_LEGS and marble.tail.is_empty() and brought == 0:
		for one in marble.course.little:
			if one.is_waiting and one.s > marble.s and one.s < marble.s + 6.0:
				return "TAKE THE LITTLE ONES"
	if leg == 1:
		for mark in marble.course.line:
			if mark.least > 0.0 and mark.s > marble.s and mark.s < marble.s + 6.0:
				return "FAST OVER THE GAP"
	return "BRING THEM TO THE BELL" if leg <= TEACH_LEGS and marble.tail.size() > 0 else ""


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


# a new way in the place of the picture, a curtain hides the change
func start_run() -> void:
	if state == State.PLAYING:
		return
	pad.reset()
	audio.play(&"upgrade")
	vfx.reset()
	clock.apply_difficulty(difficulty)
	marble.course.apply_difficulty(difficulty)
	_begin()
	phase = Phase.LAYING
	_curtain = 0.25
	_set_state(State.PLAYING)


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
	points = 0
	leg = 0
	brought = 0
	most = 0
	elapsed = 0.0
	is_new_best = false
	phase = Phase.ROLLING
	_gate_from = 0.0
	_hurt = 0.0
	_trauma = 0.0
	_ease_in_left = 0.0
	_curtain = 0.0
	_bot.reset()
	clock.reset()
	marble.reset()
	way.restart(marble)
	_view = Vector2(marble.x, marble.y)
	_place_camera(0.0)


func _run(delta: float, spin: Vector2, is_held: bool) -> void:
	match phase:
		Phase.LAYING:
			_curtain -= delta
			if _curtain <= 0.0:
				_curtain = 0.0
				phase = Phase.ROLLING
		Phase.ROLLING:
			var before := clock.left
			marble.step(delta, spin, is_held)
			clock.step(delta)
			if clock.left < LOW and ceili(clock.left) != ceili(before):
				_sound(&"tick")
			if clock.left <= 0.0:
				_stop()
		Phase.STOPPED:
			marble.step(delta, Vector2.ZERO, true)
			_stop_left -= delta
			if _stop_left <= 0.0:
				_finish()
	_hum()
	way.step(delta, marble)
	way.show_marble(marble, delta, marble.velocity * delta if marble.away <= 0.0 else Vector2.ZERO)
	_place_camera(delta)
	_hurt = maxf(_hurt - delta * 2.4, 0.0)
	console.set_hurt(_hurt if state == State.PLAYING else 0.0)


func _hum() -> void:
	if state == State.PLAYING:
		var level := clampf(marble.speed() / Marble.MOST, 0.0, 1.0) if marble.slab != null and marble.away <= 0.0 else 0.0
		audio.sustain(&"rumble", 1.6 + level * 1.5, level * 0.8 if level > 0.06 else 0.0)


# where something on the way is in the world
func _on_way(at: Vector3) -> Vector3:
	return Vector3(at.x, at.y + 0.3, marble.s - at.z)


func _on_knocked(at: Vector3) -> void:
	vfx.spark(_on_way(at), MarbleFactory.WARN, 1.2)
	_sound(&"clank", 0.8)
	_shake(0.45)


func _on_fell() -> void:
	_sound(&"hurt")
	_sound(&"pass", 0.8)
	if state != State.PLAYING or phase != Phase.ROLLING:
		return
	clock.left = maxf(clock.left - clock.fall_cost, 0.0)
	_hurt = 1.0
	_shake(0.8)
	noted.emit("TIME -%s" % clock.fall_cost)


func _on_gathered(number: int) -> void:
	_sound(&"catch", 0.7 + minf(number, 12) * 0.06)
	vfx.spark(_on_way(marble.place()), MarbleFactory.LITTLE[marble.tail.back().look], 0.8)


# the longer the row, the more each one in it is worth
func _on_rang(gate: Course.Slab, count: int) -> void:
	leg += 1
	brought += count
	most = maxi(most, count)
	points += GATE_POINTS + LITTLE_POINTS * count * (count + 1) / 2
	var ahead := Course.gate_at(marble.course.next_gate(Course.gate_at(gate) + 0.1)) - Course.gate_at(gate)
	var gain := clock.leg_gain(ahead, leg) + clock.little_gain(count, leg)
	clock.add(gain)
	_gate_from = Course.gate_at(gate)
	way.ring(gate)
	_sound(&"bell")
	for i in 3:
		vfx.spark(_on_way(Vector3(gate.x + (i - 1) * 1.2, gate.low + 1.6, marble.s)), MarbleFactory.BRASS, 1.1)
	noted.emit("+%d SEC" % roundi(gain) if count == 0 else "%d HOME  +%d SEC" % [count, roundi(gain)])
	if leg % LEGS_PER_PLACE == 0:
		way.travel()


func _stop() -> void:
	phase = Phase.STOPPED
	_stop_left = STOP_TIME
	audio.stop_loops()
	_sound(&"game_over")
	announced.emit("TIME UP")


func _place_camera(delta: float) -> void:
	_view = Vector2(lerpf(_view.x, marble.x, 1.0 - exp(-delta * 5.0)), way.level)
	_camera.rotation = Vector3(-TILT, 0, 0)
	_camera.position = LOOK + Vector3(_view.x * FOLLOW_X, _view.y, 0) + Vector3(0, sin(TILT), cos(TILT)) * AWAY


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
