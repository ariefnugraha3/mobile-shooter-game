class_name TinTrapeze
extends Cartridge

# a wind-up monkey on the flying trapeze. hold the bar and slide with the swing, let go to fly and
# touch again to catch the next one, before the crowd goes quiet

signal state_changed(state: State)
signal pause_changed(paused: bool)
signal announced(text: String)
signal noted(text: String)

enum State { MENU, PLAYING, OVER }
enum Phase { SWINGING, QUIET }

const MAX_DELTA := 0.05
const CATCHES_PER_PLACE := 8
const QUIET_TIME := 2.4
const DEMO_CATCHES := 20
const CATCH_POINTS := 50
const TURN_POINTS := 30
const CLEAN_POINTS := 25
const HOOP_POINTS := 40
# how far ahead of the monkey the picture looks
const AHEAD := 2.15

const EYE := Vector3(0, 4.6, 11.5)
const LOW := -2.1
const HIGH := 11.2
const HALF_WIDTH := 5.5
const STRIP := 26.0

const EASE_IN_TIME := 0.8
const EASE_IN_FROM := 0.15

var state := State.MENU
var phase := Phase.SWINGING
var paused := false
var act := TrapezeAct.new()
var points := 0
var elapsed := 0.0
var is_new_best := false
# the hands stay closed until a thumb has taken over
var is_safe := true

var _quiet_left := 0.0
var _hurt := 0.0
var _trauma := 0.0
var _ease_in_left := 0.0
var _last_way := 0.0
var _last_tick := 0
var _slipped_last := false
var _origin := 0.0
var _bot := TrapezeBot.new()
var _last_cam_size := Vector2.ZERO

@onready var audio: AudioSynth = console.audio
@onready var pad: TrapezePad = console.pad
@onready var street: TrapezeStreet = %Street
@onready var vfx: Vfx = %Vfx
@onready var _rigging: Rigging = %Rigging
@onready var _acrobat: Acrobat = %Acrobat
@onready var _camera: Camera3D = %Camera3D


func _ready() -> void:
	street.build(randi() % TrapezePlaces.ALL.size())
	vfx.build()
	_rigging.build()
	_acrobat.build()
	street.arrived.connect(func() -> void: announced.emit(street.place_name()))
	act.caught.connect(_on_caught)
	act.let_go.connect(func() -> void: _sound(&"cast"))
	act.grasped.connect(_on_grasped)
	act.hooped.connect(_on_hooped)
	act.slipped.connect(func() -> void: _slipped_last = true)
	act.fell.connect(_on_fell)
	act.landed.connect(func() -> void: _sound(&"boing", 0.7))
	act.back_up.connect(func() -> void: is_safe = true)
	act.silent.connect(_on_silent)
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
		_bot.think(act, delta)
		_run(delta, _bot.is_held)
		if phase == Phase.QUIET or act.catches > DEMO_CATCHES:
			_begin()
	elif is_simulating():
		_ease_in_left = maxf(_ease_in_left - delta, 0.0)
		step(delta * lerpf(1.0, EASE_IN_FROM, _ease_in_left / EASE_IN_TIME))


func step(delta: float) -> void:
	elapsed += delta
	_run(delta, pad.is_held())


func is_simulating() -> bool:
	return state == State.PLAYING and not paused


func score() -> int:
	return points


# what to do right now, for as long as that should not be known yet
func advice() -> String:
	if state != State.PLAYING or phase == Phase.QUIET:
		return ""
	if act.mode == TrapezeAct.Mode.HANG and act.hang_left <= 2.0:
		return "JUMP NOW!"
	if act.catches > 2:
		return ""
	match act.mode:
		TrapezeAct.Mode.HANG:
			return "GREEN: TAP JUMP!" if act.rig().speed > 0.2 and act.meeting().y < act.reach * 0.65 else "WAIT FOR GREEN ARC"
		TrapezeAct.Mode.FLY:
			return "TAP GRAB!"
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


# begins in the place of the picture
func start_run() -> void:
	if state == State.PLAYING:
		return
	pad.reset()
	audio.play(&"upgrade")
	vfx.reset()
	act.apply_difficulty(difficulty)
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
		is_safe = act.mode == TrapezeAct.Mode.HANG
	pause_changed.emit(value)


func _begin() -> void:
	points = 0
	elapsed = 0.0
	is_new_best = false
	is_safe = true
	phase = Phase.SWINGING
	_hurt = 0.0
	_trauma = 0.0
	_ease_in_left = 0.0
	_last_tick = 0
	_slipped_last = false
	_bot.reset()
	act.reset()
	# the new way begins where the picture is
	_origin = street.distance
	street.goal = _origin
	_place_camera()


func _run(delta: float, is_held: bool) -> void:
	act.step(delta, is_held)
	if pad:
		pad.set_flying(act.mode == TrapezeAct.Mode.FLY)
	var ahead := act.at.x if act.mode != TrapezeAct.Mode.HANG else lerpf(act.rig().x, act.at.x, 0.62)
	street.goal = _origin + maxf(ahead, -1.0)
	street.step(delta)
	if phase == Phase.QUIET:
		_quiet_left -= delta
		if _quiet_left <= 0.0:
			_finish()
	var from := street.distance - _origin + AHEAD
	_rigging.show_act(act, from, delta)
	_acrobat.show_act(act, from, delta)
	_creak()
	_tick_timer()
	_hurt = maxf(_hurt - delta * 2.0, 0.0)
	console.set_hurt(_hurt if state == State.PLAYING else 0.0)
	_place_camera()


# once at the end of every swing
func _creak() -> void:
	var way := signf(act.rig().speed)
	if act.mode == TrapezeAct.Mode.HANG and way != _last_way:
		_last_way = way
		if absf(act.rig().angle) > 0.4:
			_sound(&"creak", 1.3 if way > 0.0 else 1.15)


func _tick_timer() -> void:
	if state != State.PLAYING or phase != Phase.SWINGING or act.mode != TrapezeAct.Mode.HANG:
		_last_tick = 0
		return
	var secs := ceili(act.hang_left)
	if secs <= 2 and secs > 0 and secs != _last_tick:
		_last_tick = secs
		_sound(&"tick", 1.15 if secs == 1 else 0.95)
	elif secs > 2:
		_last_tick = 0


func _spot(at: Vector2) -> Vector3:
	return Vector3(at.x - (street.distance - _origin + AHEAD), at.y, Rigging.PLANE + 0.5)


func _on_caught(rig: TrapezeAct.Rig, turns: int, is_clean: bool) -> void:
	var gain := (CATCH_POINTS + turns * TURN_POINTS + (CLEAN_POINTS if is_clean else 0)) * act.times()
	points += gain
	vfx.burst(_spot(act.at), Color("ffe08a") if is_clean else TrapezeFactory.CREAM, 0.8 if is_clean else 0.5)
	_sound(&"catch", 0.8)
	_sound(&"ship" if is_clean or turns > 1 else &"aboard")
	var text := "CATCH" if turns == 0 else ("SALTO" if turns == 1 else "%d SALTOS" % turns)
	noted.emit("%s%s +%d" % ["CLEAN " if is_clean else "", text, gain])
	if act.catches % CATCHES_PER_PLACE == 0:
		street.travel()
	if rig.kind == TrapezeAct.Kind.PARTNER:
		_sound(&"boing", 1.2)


func _on_grasped(is_too_early: bool) -> void:
	_sound(&"release" if is_too_early else &"catch", 0.8)


func _on_hooped() -> void:
	points += HOOP_POINTS * act.times()
	vfx.burst(_spot(act.at + Vector2(0, -0.9)), Color("ffd23c"), 0.9)
	_sound(&"ding", 0.9)


func _on_fell() -> void:
	var was_slip := _slipped_last
	_slipped_last = false
	_sound(&"mew", 1.3)
	_hurt = 0.8
	_shake(0.35)
	if state == State.PLAYING:
		if act.lives <= 0:
			noted.emit("TOO SLOW!" if was_slip else "NO CHANCES LEFT")
		elif was_slip:
			noted.emit("TOO SLOW! %d LEFT" % act.lives)
		else:
			noted.emit("INTO THE NET  %d LEFT" % act.lives)


func _on_silent() -> void:
	phase = Phase.QUIET
	_quiet_left = QUIET_TIME
	audio.stop_loops()
	_sound(&"game_over")
	announced.emit("OUT OF CHANCES" if act.out_of_lives else "THEY GO HOME")


# from the crowd up to the masts, and never narrower than one flight
func _place_camera() -> void:
	var view := _camera.get_viewport().get_visible_rect().size
	if view == _last_cam_size:
		return
	_last_cam_size = view
	var away := EYE.z - Rigging.PLANE
	var low := atan((LOW - EYE.y) / away)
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
