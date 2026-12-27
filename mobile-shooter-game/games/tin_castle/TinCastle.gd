class_name TinCastle
extends Cartridge

# a castle on wheels against a wind-up army. pull the sling, let go, and send whatever suits
# whoever is coming. every few waves the castle rolls on to the next field

signal state_changed(state: State)
signal pause_changed(paused: bool)
signal announced(text: String)
signal noted(text: String)

enum State { MENU, PLAYING, OVER }
enum Phase { DEFENDING, ROLLING, BROKEN }

const MAX_DELTA := 0.05
const WAVES_PER_PLACE := 3
const SHORT_WAY := 9.0
const BROKEN_TIME := 2.2
const DEMO_WAVES := 7
const WAVE_POINTS := 50
# for every one more that falls to the same shot
const MANY_POINTS := 10
# a shot let go too early is kept for this long
const PATIENCE := 2.2

const PITCH := 0.68
const TALL := 0.76
const HALF_WIDTH := 4.95
const BOTTOM := Vector3(0, Rampart.TOP, Rampart.BACK - 0.8)

const EASE_IN_TIME := 0.8
const EASE_IN_FROM := 0.15

var state := State.MENU
var phase := Phase.DEFENDING
var paused := false
var siege := Siege.new()
var points := 0
var felled := 0
var elapsed := 0.0
var is_new_best := false

var _broken_left := 0.0
var _hurt := 0.0
var _trauma := 0.0
var _ease_in_left := 0.0
var _waiting := Vector2.ZERO
var _waiting_left := 0.0
var _met: Dictionary = {}
var _tip := ""
var _tip_left := 0.0
var _bot := CastleBot.new()

@onready var audio: AudioSynth = console.audio
@onready var pad: SlingPad = console.pad
@onready var field: CastleField = %Field
@onready var vfx: Vfx = %Vfx
@onready var horde: Horde = %Horde
@onready var rampart: Rampart = %Rampart
@onready var _camera: Camera3D = %Camera3D


func _ready() -> void:
	field.build(randi() % CastlePlaces.ALL.size())
	vfx.build()
	horde.build()
	rampart.build()
	field.arrived.connect(func() -> void: announced.emit(field.place_name()))
	pad.sling.let_go.connect(_let_go)
	pad.chosen.connect(_choose)
	siege.flung.connect(_on_flung)
	siege.landed.connect(_on_landed)
	siege.felled.connect(_on_felled)
	siege.bounced.connect(_on_bounced)
	siege.struck.connect(_on_struck)
	siege.wave_began.connect(func(number: int) -> void:
		announced.emit("WAVE %d" % (number + 1))
		_sound(&"gong"))
	siege.wave_ended.connect(_on_wave_ended)
	siege.broken.connect(_on_broken)
	_begin()
	_set_state(State.MENU)


func _process(delta: float) -> void:
	delta = minf(delta, MAX_DELTA)
	_trauma = maxf(_trauma - delta * 2.4, 0.0)
	var shake := _trauma * _trauma * 0.45
	_camera.h_offset = randf_range(-shake, shake)
	_camera.v_offset = randf_range(-shake, shake)


func _physics_process(delta: float) -> void:
	delta = minf(delta, MAX_DELTA)
	if state == State.MENU:
		_bot.think(siege, delta)
		if _bot.is_letting_go:
			_choose(_bot.wanted)
			siege.fling(_bot.pull)
		_run(delta, _bot.pull)
		if siege.wave > DEMO_WAVES or phase == Phase.BROKEN:
			_begin()
	elif is_simulating():
		_ease_in_left = maxf(_ease_in_left - delta, 0.0)
		step(delta * lerpf(1.0, EASE_IN_FROM, _ease_in_left / EASE_IN_TIME))


func step(delta: float) -> void:
	elapsed += delta
	if _waiting_left > 0.0:
		_waiting_left -= delta
		if siege.is_ready():
			_waiting_left = 0.0
			siege.fling(_waiting)
	_run(delta, pad.sling.pull if pad.sling.is_pulled else (_waiting if _waiting_left > 0.0 else Vector2.ZERO))


func is_simulating() -> bool:
	return state == State.PLAYING and not paused


func score() -> int:
	return points


# what to do right now, for as long as that should not be known yet
func advice() -> String:
	if state != State.PLAYING or phase == Phase.BROKEN:
		return ""
	if siege.wave == 0 and felled == 0:
		return "LET GO TO THROW" if pad.sling.is_pulled else "PULL THE SLING DOWN"
	return _tip if _tip_left > 0.0 else ""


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


# begins in the field of the picture
func start_run() -> void:
	if state == State.PLAYING:
		return
	pad.reset()
	audio.play(&"upgrade")
	vfx.reset()
	siege.apply_difficulty(difficulty)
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
	felled = 0
	elapsed = 0.0
	is_new_best = false
	_hurt = 0.0
	_trauma = 0.0
	_ease_in_left = 0.0
	_waiting_left = 0.0
	_met.clear()
	_tip_left = 0.0
	_bot.reset()
	siege.reset()
	horde.reset()
	pad.show_choice(siege.load)
	phase = Phase.DEFENDING if field.is_parked() else Phase.ROLLING
	siege.is_held = phase == Phase.ROLLING
	_place_camera()


func _run(delta: float, pull: Vector2) -> void:
	var before := field.distance
	field.step(delta)
	var rolled := field.distance - before
	for fire in siege.fires:
		fire.at.y -= rolled
	siege.step(delta)
	match phase:
		Phase.ROLLING:
			if field.is_parked():
				phase = Phase.DEFENDING
				siege.is_held = false
				siege.rest = minf(siege.rest, 0.6)
				_sound(&"clack")
		Phase.BROKEN:
			_broken_left -= delta
			if _broken_left <= 0.0:
				_finish()
	_meet()
	_tip_left -= delta
	rampart.show_castle(siege, pull, field.distance, field.speed, delta)
	horde.show_siege(siege, rampart.cup(), rolled, delta)
	horde.show_aim(Siege.target_of(pull), siege.load, rampart.cup(), pull.y >= SlingShot.LEAST and phase != Phase.BROKEN)
	if state == State.PLAYING:
		audio.sustain(&"rumble", 0.7 + field.speed * 0.04, clampf(field.speed * 0.12, 0.0, 1.0))
	_hurt = maxf(_hurt - delta * 2.0, 0.0)
	console.set_hurt(_hurt if state == State.PLAYING else 0.0)
	_place_camera()


func _choose(load: Siege.Load) -> void:
	if state == State.PLAYING and paused:
		return
	if load != siege.load:
		_sound(&"stack")
	siege.load = load
	pad.show_choice(load)


func _let_go(pull: Vector2) -> void:
	if not is_simulating() or phase == Phase.BROKEN:
		return
	if not siege.fling(pull):
		_waiting = pull
		_waiting_left = PATIENCE


# says what helps against somebody new, once in a run
func _meet() -> void:
	for unit in siege.units:
		if _met.has(unit.kind) or unit.d > Siege.FARTHEST:
			continue
		_met[unit.kind] = true
		match unit.kind:
			Siege.Kind.RIDER:
				_tell("PEBBLES HIT MANY")
			Siege.Kind.SHIELD:
				_tell("BOULDERS BREAK SHIELDS")
			Siege.Kind.RAM:
				_tell("WOOD BURNS, USE A POT")
			Siege.Kind.TOWER:
				_tell("BURN THE TOWER")


func _tell(text: String) -> void:
	_tip = text
	_tip_left = 4.0


func _on_flung(_shot: Siege.Shot) -> void:
	rampart.fling()
	_sound(&"fling", randf_range(0.95, 1.05))


func _on_landed(shot: Siege.Shot, count: int) -> void:
	var at := Horde.place(shot.target, 0.2)
	match shot.load:
		Siege.Load.BOULDER:
			vfx.burst(at, Color("8d8169"), 1.4)
			_sound(&"thud")
			_shake(0.28)
		Siege.Load.PEBBLES:
			vfx.burst(at, Color("cba85a"), 1.0)
			vfx.spark(at + Vector3(0.9, 0, 0), Color("cba85a"), 1.4)
			vfx.spark(at - Vector3(0.9, 0, 0), Color("cba85a"), 1.4)
			_sound(&"clatter")
		_:
			vfx.burst(at, Color("ff9a2a"), 1.5)
			_sound(&"hiss", 0.6)
	if count > 1:
		var gain := (count - 1) * MANY_POINTS
		points += gain
		noted.emit("%d AT ONCE +%d" % [count, gain])


func _on_felled(unit: Siege.Unit) -> void:
	felled += 1
	points += int(Siege.SPECS[unit.kind].points)
	var at := Horde.place(Vector2(unit.x, unit.d), 0.7)
	if unit.kind in Siege.WOODEN:
		vfx.burst(at + Vector3(0, 0.6, 0), Color("84613f"), 2.0)
		_sound(&"crash", 0.8)
		_shake(0.4)
	else:
		vfx.burst(at, CastleFactory.BRASS, 0.7)
		_sound(&"clank", randf_range(0.9, 1.25))


func _on_bounced(unit: Siege.Unit) -> void:
	vfx.spark(Horde.place(Vector2(unit.x, unit.d), 1.0), Color("e6e2d4"), 1.0)
	_sound(&"catch", 0.7)
	if _tip_left <= 0.0:
		_tell("BOULDERS BREAK SHIELDS" if unit.kind == Siege.Kind.SHIELD else "WOOD BURNS, USE A POT")


func _on_struck(harm: float, unit: Siege.Unit) -> void:
	rampart.shake_block(siege.gate / Siege.GATE)
	vfx.spark(Vector3(unit.x, 0.9, -0.2), CastleFactory.STONE, 1.3)
	var is_heavy := harm > 6.0
	_sound(&"ram" if is_heavy else &"clack", 1.0 if is_heavy else 0.7)
	_shake(0.7 if is_heavy else 0.25)
	_hurt = maxf(_hurt, 1.0 if is_heavy else 0.5)


func _on_wave_ended(number: int) -> void:
	points += WAVE_POINTS
	phase = Phase.ROLLING
	siege.is_held = true
	_sound(&"ship")
	noted.emit("WAVE CLEARED +%d" % WAVE_POINTS)
	if (number + 1) % WAVES_PER_PLACE == 0:
		field.travel()
	else:
		field.move_on(SHORT_WAY)


func _on_broken() -> void:
	phase = Phase.BROKEN
	_broken_left = BROKEN_TIME
	_waiting_left = 0.0
	audio.stop_loops()
	for i in 5:
		vfx.burst(Vector3((i - 2) * 1.5, Rampart.TOP, 0.6), CastleFactory.STONE, 2.0)
	_sound(&"crash", 0.7)
	_sound(&"game_over")
	_shake(1.0)
	announced.emit("THE WALL FELL")


# from the back of the deck to as far as a shot can go, and never narrower than the wall
func _place_camera() -> void:
	var view := _camera.get_viewport().get_visible_rect().size
	var far := Vector3(0, 0, -Siege.START)
	var width := 62.0
	while width > 14.0:
		width -= 1.0
		var reach := tan(deg_to_rad(width) * 0.5) * view.y / view.x
		var low := tan(PITCH + atan(reach))
		var high := tan(PITCH - atan(reach * TALL))
		if PITCH + atan(reach) > 1.45 or high < 0.05:
			continue
		var z := (far.y - BOTTOM.y + BOTTOM.z * low - far.z * high) / (low - high)
		var at := Vector3(0, BOTTOM.y + (z - BOTTOM.z) * low, z)
		_camera.fov = width
		_camera.position = at
		_camera.rotation = Vector3(-PITCH, 0, 0)
		var depth := (Vector3(0, 0, Rampart.FRONT) - at).dot(-_camera.basis.z)
		if depth * tan(deg_to_rad(width) * 0.5) >= HALF_WIDTH:
			return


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
