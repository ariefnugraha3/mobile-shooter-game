class_name TinVault
extends Cartridge

# a clockwork mouse opens safes by feel while a tin cat makes its rounds. the needle shows how near
# the next number is, the can hides the mouse from the torch, and every safe winds its spring

signal state_changed(state: State)
signal pause_changed(paused: bool)
signal announced(text: String)
signal noted(text: String)

enum State { MENU, PLAYING, OVER }
enum Phase { CRACKING, OPENING, WALKING, LOST }

const MAX_DELTA := 0.05
const SAFES_PER_PLACE := 3
const TUMBLER_POINTS := 25
const SAFE_POINTS := 100
const STREAK_BONUS := 0.25
const STREAK_MAX := 8
# how long the light may touch the mouse before it counts
const GRACE := 0.15
const OPEN_TIME := 1.3
const WALK_TIME := 2.4
const LOST_TIME := 2.6
const FRIGHT_TIME := 0.8
# seconds of spring left at which it starts to warn
const LOW := 10.0
# safes and rounds that come with instructions
const TEACH := 2
const TEACH_ROUNDS := 3
const DEMO_SAFES := 5

const TILT := 0.36
const HALF_WIDTH := 3.75
const LOOK_Z := 0.6
# the lower edge of the picture lies on the floor in front of the watchman
const FLOOR_Z := 5.9

const EASE_IN_TIME := 0.8
const EASE_IN_FROM := 0.15

var state := State.MENU
var phase := Phase.CRACKING
var paused := false
var lock := SafeLock.new()
var watch := Watchman.new()
var clock := Clockwork.new()
var points := 0
# safes since the mouse was last seen
var streak := 0
var safes := 0
var seen := 0
var rounds := 0
var elapsed := 0.0
var is_new_best := false
var is_hiding := false

var _safes: Array[SafeView] = []
# which of the two stands in front of the mouse, and how many it has walked past
var _number := 0
var _loot := VaultFactory.Loot.CHEESE
var _burglar := Burglar.new()
var _patrol := Patrol.new()
var _lit_for := 0.0
var _open := 0.0
var _walk := 0.0
var _lost_left := 0.0
var _fright := 0.0
var _hurt := 0.0
var _trauma := 0.0
var _turning := 0.0
var _was_on := false
var _was_away := true
var _tick := 0
var _ease_in_left := 0.0
var _bot := VaultBot.new()

@onready var audio: AudioSynth = console.audio
@onready var pad: DialPad = console.pad
@onready var corridor: Corridor = %Corridor
@onready var vfx: Vfx = %Vfx
@onready var _camera: Camera3D = %Camera3D
@onready var _entities: Node3D = %Entities


func _ready() -> void:
	corridor.build(randi() % VaultPlaces.ALL.size())
	vfx.build()
	corridor.arrived.connect(func() -> void: announced.emit(corridor.place_name()))
	for place in VaultPlaces.ALL:
		VaultFactory.safe_body(place.safe)
		VaultFactory.safe_door(place.safe)
	for kind: VaultFactory.Loot in VaultFactory.Loot.values():
		VaultFactory.loot(kind)
	for i in 2:
		var safe := SafeView.new()
		_entities.add_child(safe)
		_safes.append(safe)
	_entities.add_child(_burglar)
	_entities.add_child(_patrol)
	_place_safe(0)
	_place_safe(1)
	_camera.get_viewport().size_changed.connect(_frame)
	_frame()
	_begin()
	_set_state(State.MENU)
	_move_world(0.0)


func _process(delta: float) -> void:
	_trauma = maxf(_trauma - minf(delta, MAX_DELTA) * 2.6, 0.0)
	var shake := _trauma * _trauma * 0.25
	_camera.h_offset = randf_range(-shake, shake)
	_camera.v_offset = randf_range(-shake, shake)


func _physics_process(delta: float) -> void:
	delta = minf(delta, MAX_DELTA)
	if state == State.MENU:
		_bot.think(lock, watch, delta)
		clock.left = maxf(clock.left, LOW * 2.0)
		_run(delta, _bot.turned, _bot.is_hiding)
	elif is_simulating():
		_ease_in_left = maxf(_ease_in_left - delta, 0.0)
		step(delta * lerpf(1.0, EASE_IN_FROM, _ease_in_left / EASE_IN_TIME))


func step(delta: float) -> void:
	elapsed += delta
	_run(delta, pad.dial.take() * SafeLock.MARKS, pad.hide_button.is_held)


func is_simulating() -> bool:
	return state == State.PLAYING and not paused


func score() -> int:
	return points


func worth() -> float:
	return 1.0 + STREAK_BONUS * mini(streak, STREAK_MAX)


# what to do right now, for as long as that should not be known yet
func advice() -> String:
	if state != State.PLAYING or phase != Phase.CRACKING:
		return ""
	if rounds <= TEACH_ROUNDS and watch.mode != Watchman.Mode.AWAY:
		if watch.is_lit() or watch.arrives_in() < 1.6:
			return "STAY DOWN" if is_hiding else "HIDE!"
		if is_hiding and signf(watch.x) == watch.way:
			return "LET GO"
	if safes >= TEACH or is_hiding:
		return ""
	if lock.is_on():
		return "HOLD IT THERE"
	if lock.level() > 0.12:
		return "SLOWLY..."
	return "TURN RIGHT" if lock.numbers[lock.done] > lock.at else "TURN LEFT"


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


# goes on at the safe in the picture, or at the one it is on its way to
func start_run() -> void:
	if state == State.PLAYING:
		return
	pad.reset()
	audio.play(&"upgrade")
	vfx.reset()
	clock.apply_difficulty(difficulty)
	lock.apply_difficulty(difficulty)
	watch.apply_difficulty(difficulty)
	_begin()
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
	streak = 0
	safes = 0
	seen = 0
	rounds = 0
	elapsed = 0.0
	is_new_best = false
	is_hiding = false
	_lit_for = 0.0
	_fright = 0.0
	_hurt = 0.0
	_trauma = 0.0
	_ease_in_left = 0.0
	clock.reset()
	watch.reset()
	if phase == Phase.LOST or phase == Phase.CRACKING:
		phase = Phase.CRACKING
		_open = 0.0
		_place_safe(_number)
		_new_lock()
	watch.is_open = phase == Phase.CRACKING


func _new_lock() -> void:
	lock.setup(safes)
	_was_on = false
	_tick = 0


# the two safe nodes take turns
func _place_safe(number: int) -> void:
	var s := number * Corridor.EVERY
	_loot = VaultFactory.Loot.GOLD if number % 5 == 4 else (VaultFactory.Loot.WHEEL if number % 2 else VaultFactory.Loot.CHEESE)
	_safes[number % 2].close(s, corridor.entry_at(s).safe, _loot)


func _run(delta: float, turned: float, wants_to_hide: bool) -> void:
	is_hiding = wants_to_hide or _fright > 0.0
	_fright = maxf(_fright - delta, 0.0)
	_turning = 0.0
	match phase:
		Phase.CRACKING:
			_crack(delta, turned)
		Phase.OPENING:
			_open = minf(_open + delta / OPEN_TIME, 1.0)
			# he hurries out of the way
			watch.step(delta * 1.6, safes)
			if _open >= 1.0 and watch.mode == Watchman.Mode.AWAY:
				_walk_on()
		Phase.WALKING:
			_walk = minf(_walk + delta / WALK_TIME, 1.0)
			if _walk >= 1.0:
				phase = Phase.CRACKING
				watch.is_open = true
				watch.rest = maxf(watch.rest, 2.0)
				_open = 0.0
				_new_lock()
		Phase.LOST:
			watch.step(delta, safes)
			_lost_left -= delta
			if _lost_left <= 0.0:
				_finish()
	_move_world(delta)


func _crack(delta: float, turned: float) -> void:
	if is_hiding:
		turned = 0.0
	lock.turn(turned)
	_turning = turned / maxf(delta, 0.001)
	var mark := floori(lock.at)
	if mark != _tick:
		_tick = mark
		_sound(&"click", 0.9 + 0.5 * lock.level())
	if lock.is_on() != _was_on:
		_was_on = lock.is_on()
		if _was_on:
			_sound(&"catch")
	if lock.step(delta, turned, not is_hiding):
		points += roundi(TUMBLER_POINTS * worth() / 5.0) * 5
		_was_on = false
		_sound(&"clack", 0.9 + lock.done * 0.08)
		vfx.spark(Vector3(0, 3.1, 0.4), VaultFactory.BRASS, 1.1)
		if lock.is_open():
			_open_safe()
	watch.step(delta, safes)
	var is_away := watch.mode == Watchman.Mode.AWAY
	if _was_away and not is_away:
		rounds += 1
	_was_away = is_away
	_lit_for = _lit_for + delta if watch.is_lit() and not is_hiding else 0.0
	if _lit_for > float(diff(0.22, GRACE, 0.1)) and not watch.has_seen:
		_get_seen()
	var before := clock.left
	if phase == Phase.CRACKING and clock.step(delta):
		_run_down()
	elif clock.left < LOW and ceili(clock.left) != ceili(before):
		_sound(&"tick")


func _open_safe() -> void:
	phase = Phase.OPENING
	_open = 0.0
	watch.is_open = false
	streak += 1
	var won := roundi(SAFE_POINTS * lock.numbers.size() * worth() * (2.0 if _loot == VaultFactory.Loot.GOLD else 1.0) / 5.0) * 5
	points += won
	clock.wind(Clockwork.gain(lock.numbers.size(), safes) * clock.gain_scale)
	safes += 1
	_sound(&"creak")
	_sound(&"ship", 1.0 + mini(streak, 8) * 0.03)
	noted.emit("%s +%d" % [["CHEESE", "WHEEL", "GOLD"][_loot], won])


func _walk_on() -> void:
	phase = Phase.WALKING
	_walk = 0.0
	if safes % SAFES_PER_PLACE == 0:
		corridor.travel()
	_number += 1
	_place_safe(_number)
	_sound(&"wind")


func _get_seen() -> void:
	watch.has_seen = true
	seen += 1
	streak = 0
	lock.slip()
	_fright = FRIGHT_TIME
	if state != State.PLAYING:
		return
	clock.left = maxf(clock.left - clock.seen_cost, 0.1)
	_hurt = 1.0
	_trauma = 1.0
	_sound(&"mew")
	_sound(&"hurt")
	announced.emit("SEEN!")


func _run_down() -> void:
	phase = Phase.LOST
	_lost_left = LOST_TIME
	watch.fetch()
	_sound(&"game_over")
	announced.emit("RUN DOWN")


func _move_world(delta: float) -> void:
	corridor.move_to((_number - (1.0 - smoothstep(0.0, 1.0, _walk) if phase == Phase.WALKING else 0.0)) * Corridor.EVERY)
	for i in 2:
		_safes[i].position.x = _safes[i].s - corridor.distance
	var here := _safes[_number % 2]
	here.show_dial(lock.at if phase != Phase.WALKING else 0.0)
	if phase == Phase.OPENING:
		here.show_open(_open, Burglar.SPOT + Vector3.UP * 1.2)
	elif phase == Phase.WALKING:
		_safes[(_number + 1) % 2].show_shut(_walk * 3.0)
	if _burglar.step(delta, is_hiding and phase != Phase.WALKING, phase == Phase.WALKING, _turning, clock.ratio(), _fright):
		_sound(&"clank")
	if _patrol.show_watch(watch, Burglar.SPOT.x, delta):
		_sound(&"paw", randf_range(0.9, 1.1))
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


# safe, mouse and watchman fill the width, a tall picture shows more of the wall
func _frame() -> void:
	var size := _camera.get_viewport().get_visible_rect().size
	if size.x < 1.0 or size.y < 1.0:
		return
	var slope := tan(deg_to_rad(_camera.fov) * 0.5)
	var up := atan(slope * size.y / size.x)
	_camera.rotation = Vector3(-TILT, 0, 0)
	var wide := HALF_WIDTH
	for i in 12:
		var z := LOOK_Z + wide / slope * cos(TILT)
		_camera.position = Vector3(-0.35, tan(TILT + up) * (z - FLOOR_Z), z)
		# the whole safe stays below the gauge
		if _camera.unproject_position(Vector3(0, VaultFactory.SAFE.y + 0.2, 0)).y > GameHud.STRIP_HEIGHT + NeedleGauge.TALL + 24:
			break
		wide *= 1.05
