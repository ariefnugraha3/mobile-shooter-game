class_name TinCargo
extends Cartridge

# a crane drops crates on a rocking ship. crates that touch one with the same stamp go ashore
# at their port, everything else stays aboard. too much lean ends the run

signal state_changed(state: State)
signal pause_changed(paused: bool)
signal announced(text: String)
signal noted(text: String)
signal view_changed

enum State { MENU, PLAYING, OVER }
enum Phase { LOADING, SAILING, UNLOADING, LOST }

const MAX_DELTA := 0.05
const LOAD_FROM := 5
const LOAD_TO := 9
# seconds a crate waits on the hook on the first level, and how much of that is left on each next one
const HOOK_TIME := 7.0
const HOOK_SHRINK := 0.955
const HOOK_GAP := 0.45
# a tap this soon was still meant for the crate before
const DROP_GUARD := 0.14
const HEAVY_FROM := 3

# what the ship weighs without cargo, and how far she leans when the load pulls to one side
const BALLAST := 24.0
const LEAN := deg_to_rad(16.0)
# a tall pile pulls harder
const TOP_HEAVY := 0.06
const STIFFNESS := 14.0
const DAMPING := 4.4
const KICK := 0.16
const WARN := deg_to_rad(8.0)
const LIMIT := deg_to_rad(15.0)
const LIMIT_TIME := 0.35
const MAX_TOP := 7.0
# height of the waves in port and at sea, growing without end
const PORT_SWELL := Vector2(0.4, 0.11)
const SEA_SWELL := Vector2(3.0, 0.38)

const REACH := CargoDeck.HALF - 0.1
const TROLLEY_SPEED := 13.0
const TROLLEY_PUSH := 70.0
# hangs from the hook at sea, to trim the ship with
const WEIGHT := 3.0

const MAX_BUOYS := 3
const BUOY_GROUP := 5
const LAND_POINTS := 10
const GROUP_POINTS := 50
const STEADY_POINTS := 100
const STEADY := deg_to_rad(2.5)
const UNLOAD_TIME := 0.6

const DEMO_CRATES := 7
const EASE_IN_TIME := 0.8
const EASE_IN_FROM := 0.15

var state := State.MENU
var phase := Phase.LOADING
var paused := false
var deck := CargoDeck.new()
# on the hook, null while the crane fetches the next one
var crate: CargoDeck.Crate
# still waiting on the quay
var manifest: Array[CargoDeck.Crate] = []
var port := 0
var points := 0
var level := 1
var buoys := MAX_BUOYS
var ashore := 0
var best_group := 0
var elapsed := 0.0
var is_new_best := false
var verdict := ""

# positive leans to the right
var tilt := 0.0
var tilt_speed := 0.0
# where the load alone would leave the ship, without waves
var lean := 0.0
var trolley := 0.0
var trolley_speed := 0.0
var swing := 0.0

var _swing_speed := 0.0
var _age := 0.0
var _time_left := 0.0
var _gap_left := 0.0
var _phase_left := 0.0
var _load_size := LOAD_FROM
var _ashore_before := 0
var _sea := 0.0
var _wave_time := 0.0
var _over_limit := 0.0
var _is_capsizing := false
var _creak_left := 0.0
var _ease_in_left := 0.0
var _trauma := 0.0
var _alarm := 0.0
var _bot := CargoBot.new()

@onready var audio: AudioSynth = console.audio
@onready var pad: CranePad = console.pad
@onready var ship: CargoShip = %CargoShip
@onready var coast: CargoCoast = %CargoCoast
@onready var vfx: Vfx = %Vfx
@onready var _camera: Camera3D = %Camera3D


func _ready() -> void:
	ship.build()
	vfx.build()
	port = randi() % CargoPlaces.ALL.size()
	coast.build(port)
	pad.drop.tapped.connect(_on_drop)
	console.picture.size_changed.connect(_fit_camera)
	_fit_camera()
	_start_demo()
	_set_state(State.MENU)


func _process(delta: float) -> void:
	_trauma = maxf(_trauma - minf(delta, MAX_DELTA) * 3.0, 0.0)
	var shake := _trauma * _trauma * 0.4
	_camera.h_offset = randf_range(-shake, shake)
	_camera.v_offset = randf_range(-shake, shake)


func _physics_process(delta: float) -> void:
	delta = minf(delta, MAX_DELTA)
	if state == State.MENU:
		_work(delta)
	elif state == State.OVER:
		_rock(delta)
		_move_world(delta)
	elif not paused:
		_ease_in_left = maxf(_ease_in_left - delta, 0.0)
		step(delta * lerpf(1.0, EASE_IN_FROM, _ease_in_left / EASE_IN_TIME))


func step(delta: float) -> void:
	elapsed += delta
	_work(delta)


func is_simulating() -> bool:
	return state == State.PLAYING and not paused


func score() -> int:
	return points


func next_stop() -> int:
	return (port + 1) % CargoPlaces.ALL.size()


func crates_left() -> int:
	return manifest.size() + int(crate != null)


# loading in port, then the way to the next one
func progress() -> float:
	match phase:
		Phase.LOADING:
			return 1.0 - float(crates_left()) / _load_size
		Phase.SAILING:
			return coast.leg_progress()
	return 1.0


# what is left of the time to let go
func patience() -> float:
	return clampf(_time_left / _hook_time(), 0.0, 1.0) if crate else 0.0


func max_buoys() -> int:
	return int(diff(4, MAX_BUOYS, 2))


func _hook_time() -> float:
	return hook_time(level) * float(diff(1.35, 1.0, 0.75))


# 0 to 1, how close she is to tipping over
func danger() -> float:
	return 0.0 if state == State.OVER else clampf((absf(tilt) - WARN) / (LIMIT - WARN), 0.0, 1.0)


static func hook_time(at_level: int) -> float:
	return HOOK_TIME * pow(HOOK_SHRINK, at_level - 1)


static func load_size(at_level: int) -> int:
	return mini(LOAD_FROM + (at_level - 1) / 3, LOAD_TO)


static func swell(at_level: int, sea: float) -> float:
	return deg_to_rad(lerpf(PORT_SWELL.x + PORT_SWELL.y * at_level, SEA_SWELL.x + SEA_SWELL.y * at_level, sea))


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


func start_run() -> void:
	if state == State.PLAYING:
		return
	pad.reset()
	audio.play(&"upgrade")
	_reset()
	_set_state(State.PLAYING)
	_start_loading()


func set_paused(value: bool) -> void:
	if paused == value or (value and not is_simulating()):
		return
	paused = value
	pad.reset()
	audio.stop_loops()
	vfx.set_frozen(value)
	coast.set_frozen(value)
	if not value:
		_ease_in_left = EASE_IN_TIME
	pause_changed.emit(value)


# lets go of the crate
func release() -> void:
	if phase != Phase.LOADING or crate == null or _age < DROP_GUARD or paused:
		return
	var at := hook_at()
	crate.x = at.x
	crate.y = at.y
	crate.lean = tilt + swing
	deck.add(crate)
	crate = null
	_gap_left = HOOK_GAP
	_sound(&"release")


# lower edge of what hangs on the hook, measured on the deck. the rope always points down
func hook_at() -> Vector2:
	return Vector2(trolley, CargoShip.ROPE_Y) + Vector2(sin(tilt + swing), -cos(tilt + swing)) * CargoShip.ROPE


# where the crate on the hook would come down
func landing() -> Vector2:
	var from := hook_at()
	var at := from
	if crate:
		at.y = 0.0
		for i in 3:
			at.x = from.x + (from.y - at.y) * tan(tilt)
			at.y = maxf(deck.support(at.x, crate.width, from.y).x, CargoDeck.SEA)
	return at


func _on_drop() -> void:
	if state == State.PLAYING:
		release()


func _reset() -> void:
	deck = CargoDeck.new()
	crate = null
	manifest.clear()
	vfx.reset()
	ship.reset()
	port = coast.place()
	points = 0
	level = 1
	buoys = max_buoys()
	ashore = 0
	best_group = 0
	elapsed = 0.0
	is_new_best = false
	tilt = 0.0
	tilt_speed = 0.0
	trolley_speed = 0.0
	swing = 0.0
	_swing_speed = 0.0
	_sea = 0.0
	_over_limit = 0.0
	_is_capsizing = false
	_ease_in_left = 0.0
	_trauma = 0.0


func _work(delta: float) -> void:
	_move_trolley(delta)
	deck.step(delta, tilt, _is_capsizing)
	for fallen in deck.landed:
		_on_landed(fallen)
	for fallen in deck.lost:
		_on_lost(fallen)
	_phase_left -= delta
	match phase:
		Phase.LOADING:
			_load(delta)
		Phase.SAILING:
			if coast.is_moored():
				_arrive()
		Phase.UNLOADING:
			if _phase_left <= 0.0 and deck.is_settled():
				_unload()
		Phase.LOST:
			if _phase_left <= 0.0:
				_finish()
	_rock(delta)
	_move_world(delta)


func _move_trolley(delta: float) -> void:
	var lever := _bot.lever(self) if state == State.MENU else pad.lever.value
	var before := trolley_speed
	var want := clampf((lever * REACH - trolley) * 14.0, -TROLLEY_SPEED, TROLLEY_SPEED)
	trolley_speed = move_toward(trolley_speed, want, delta * TROLLEY_PUSH)
	trolley = clampf(trolley + trolley_speed * delta, -REACH, REACH)
	_swing_speed += (-swing * 60.0 - _swing_speed * 9.0) * delta - (trolley_speed - before) * 0.11
	swing += _swing_speed * delta
	if state == State.PLAYING:
		audio.sustain(&"engine", 2.1 + absf(trolley_speed) * 0.05, clampf(absf(trolley_speed) / TROLLEY_SPEED - 0.04, 0.0, 0.55))


func _load(delta: float) -> void:
	if crate:
		_age += delta
		_time_left -= delta
		if _time_left <= 0.0 or (state == State.MENU and _bot.is_ready(self)):
			release()
		return
	_gap_left -= delta
	if _gap_left > 0.0:
		return
	if not manifest.is_empty():
		_hang_next()
	elif deck.is_settled():
		_depart()


func _start_loading() -> void:
	phase = Phase.LOADING
	_load_size = load_size(level)
	manifest = _write_manifest()
	crate = null
	_gap_left = HOOK_GAP


# mostly crates for the ports right ahead, further ones as the levels go up
func _write_manifest() -> Array[CargoDeck.Crate]:
	var ahead := clampi(2 + (level - 1) / 4, 2, 4)
	var list: Array[CargoDeck.Crate] = []
	for i in _load_size:
		var next := CargoDeck.Crate.new()
		# at least one pair for the next stop
		next.stamp = (port + 1 + (0 if i < 2 or randf() < 0.25 else randi() % ahead)) % CargoPlaces.ALL.size()
		next.width = CrateFactory.WIDTHS[randi() % CrateFactory.WIDTHS.size()]
		next.is_heavy = level >= int(diff(5, HEAVY_FROM, 2)) and randf() < minf((0.08 + level * 0.03) * float(diff(0.65, 1.0, 1.35)), 0.6)
		list.append(next)
	list.shuffle()
	return list


func _hang_next() -> void:
	crate = manifest.pop_back()
	_age = 0.0
	_time_left = _hook_time()
	_bot.forget()
	ship.hang(crate)


func _depart() -> void:
	if deck.top() > MAX_TOP:
		_capsize("TOP HEAVY")
		return
	if absf(lean) < STEADY:
		points += STEADY_POINTS
		noted.emit("STEADY +%d" % STEADY_POINTS)
	phase = Phase.SAILING
	coast.travel()
	ship.hang(null)
	_sound(&"go")
	announced.emit("HOLD STEADY")


func _arrive() -> void:
	port = next_stop()
	phase = Phase.UNLOADING
	_phase_left = UNLOAD_TIME
	_ashore_before = ashore
	announced.emit(CargoPlaces.ALL[port].name)


# one group after the other. what comes down may complete another one
func _unload() -> void:
	var groups := deck.groups(port)
	if groups.is_empty():
		if ashore == _ashore_before:
			noted.emit("NO PAIRS!")
		level += 1
		_start_loading()
		return
	var group: Array[CargoDeck.Crate] = groups[0]
	var count := group.size()
	points += GROUP_POINTS * count * count
	ashore += count
	best_group = maxi(best_group, count)
	ship.lift(group)
	deck.take(group)
	_phase_left = UNLOAD_TIME
	_sound(&"ship", 1.0 + mini(count - 2, 6) * 0.1)
	noted.emit("+%d" % (GROUP_POINTS * count * count))
	if count >= BUOY_GROUP and buoys < max_buoys():
		buoys += 1
		noted.emit("LIFEBUOY!")


func _on_landed(fallen: CargoDeck.Crate) -> void:
	tilt_speed += fallen.mass() * fallen.x * KICK / (BALLAST + deck.mass())
	_trauma = maxf(_trauma, 0.2 + fallen.mass() * 0.05)
	_sound(&"land", 1.15 - fallen.mass() * 0.06)
	for side: float in [fallen.left(), fallen.right()]:
		vfx.spark(ship.place(Vector2(side, fallen.y + 0.05)) + Vector3.BACK * 0.6, Color("a59a80"), 0.8)
	if not fallen.is_new:
		return
	fallen.is_new = false
	points += LAND_POINTS
	var group := deck.group_of(fallen)
	if group.size() > 1:
		ship.flash(group)
		_sound(&"link", 1.0 + mini(group.size() - 2, 7) * 0.12)


func _on_lost(fallen: CargoDeck.Crate) -> void:
	var at := ship.place(Vector2(fallen.x, 0))
	vfx.burst(Vector3(at.x, CargoCoast.SEA_Y, 1.6), Color("cfdcdc"), 1.7)
	_sound(&"splash")
	_trauma = maxf(_trauma, 0.6)
	if phase == Phase.LOST:
		return
	buoys -= 1
	if buoys > 0:
		_sound(&"hurt")
		noted.emit("OVERBOARD!")
	else:
		_lose("CARGO LOST", 1.0)


func _capsize(why: String) -> void:
	_is_capsizing = true
	_lose(why, 2.3)


func _lose(why: String, time: float) -> void:
	phase = Phase.LOST
	_phase_left = time
	verdict = why
	crate = null
	ship.hang(null)
	if state != State.PLAYING:
		return
	is_new_best = console.save.record(id, score())
	_trauma = 1.0
	_sound(&"explosion")
	_sound(&"game_over")


func _finish() -> void:
	if state == State.MENU:
		_start_demo()
	else:
		_is_capsizing = false
		audio.stop_loops()
		_set_state(State.OVER)


func _rock(delta: float) -> void:
	_sea = move_toward(_sea, float(phase == Phase.SAILING), delta * 0.6)
	_wave_time += delta
	var wave := swell(level, _sea) * float(diff(0.75, 1.0, 1.25)) * (0.72 * sin(_wave_time * 1.35) + 0.28 * sin(_wave_time * 2.3 + 1.7))
	var hanging := WEIGHT
	if phase == Phase.LOADING:
		# only half of it, or a heavy crate could turn her over before it is let go
		hanging = crate.mass() * 0.5 if crate else 0.0
	lean = LEAN * (deck.pull() + hanging * hook_at().x) / (BALLAST + deck.mass() + hanging) * (1.0 + TOP_HEAVY * deck.top())
	var target := lean + wave
	if _is_capsizing:
		# rolls over, loses everything and rights herself
		target = signf(tilt) * deg_to_rad(44.0) if _phase_left > 0.9 else 0.0
	tilt_speed += ((target - tilt) * STIFFNESS - tilt_speed * DAMPING) * delta
	tilt += tilt_speed * delta
	if phase == Phase.LOST or state == State.OVER:
		return
	_over_limit = _over_limit + delta if absf(tilt) > LIMIT else 0.0
	if _over_limit > float(diff(0.55, LIMIT_TIME, 0.22)):
		_capsize("CAPSIZED")


func _move_world(delta: float) -> void:
	coast.step(delta)
	ship.step(delta, self)
	var threat := danger()
	_alarm = fposmod(_alarm + delta * 1.4, 1.0)
	console.set_hurt(0.8 if phase == Phase.LOST and state == State.PLAYING else threat * (0.3 + 0.25 * sin(_alarm * TAU)))
	if state != State.PLAYING:
		return
	audio.sustain(&"rumble", 0.7, _sea * 0.7)
	_creak_left -= delta
	if threat > 0.0 and _creak_left <= 0.0:
		_creak_left = lerpf(0.9, 0.35, threat)
		_sound(&"creak", 1.0 + threat * 0.4)


func _start_demo() -> void:
	_reset()
	_start_loading()
	for i in DEMO_CRATES:
		var next := _write_manifest()[0]
		_bot.forget()
		while not _bot.think(deck, next, next_stop()):
			pass
		next.x = _bot.spot
		next.y = maxf(deck.support(next.x, next.width, 99.0).x, 0.0)
		next.is_new = false
		deck.add(next)
		while not deck.is_settled():
			deck.step(MAX_DELTA, 0.0)


# the demo behind the title is silent
func _sound(sound: StringName, pitch := 1.0) -> void:
	if state == State.PLAYING:
		audio.play(sound, pitch)


func _set_state(next: State) -> void:
	state = next
	state_changed.emit(next)


# ship and crane have to fit between the status strip and the deck
func _fit_camera() -> void:
	var picture := Vector2(console.picture.size)
	if picture.x < 1.0 or picture.y < 1.0:
		return
	var need := CargoShip.VIEW
	var cell := minf((picture.y - GameHud.STRIP_HEIGHT) / need.size.y, picture.x / need.size.x)
	# what is left over goes to the sky
	var middle := Vector2(0, need.position.y + picture.y * 0.5 / cell)
	var away := picture.y / cell * 0.5 / tan(deg_to_rad(_camera.fov * 0.5))
	_camera.position = Vector3(middle.x, middle.y, 0) + Vector3(0, sin(CargoShip.TILT), cos(CargoShip.TILT)) * away
	_camera.rotation = Vector3(-CargoShip.TILT, 0, 0)
	view_changed.emit()


func on_picture(at: Vector3) -> Vector2:
	return _camera.unproject_position(at)
