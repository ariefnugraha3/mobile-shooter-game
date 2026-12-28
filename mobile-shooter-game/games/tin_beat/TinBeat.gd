class_name TinBeat
extends Cartridge

# a parade with a music box as big as a wagon. its pins roll over the barrel to the comb, each has
# its drum, and as long as they are struck in time the musicians march along

signal state_changed(state: State)
signal pause_changed(paused: bool)
signal announced(text: String)
signal noted(text: String)
signal graded(text: String, color: Color)
signal lane_feedback(column: int, kind: StringName, off: float)

enum State { MENU, PLAYING, OVER, SYNC }
enum Phase { MARCHING, SCATTERED }

const MAX_DELTA := 0.05
const DRUMS: Array[StringName] = [&"kick", &"snare", &"tom", &"cymbal"]
const COUNT_IN := 4
const HUSH := 0.9
# a pause steps back this far, so that nobody comes back into the middle of a bar
const REWIND := 1.6
const SCATTER_TIME := 2.4
const DEMO_VERSES := 4
const STEP_LENGTH := 0.62
# how far clock and music may be apart before the clock jumps, or the music starts again
const JUMP := 0.1
const LOST := 0.4
const FOLLOW := 10.0

const GROUND := 0.7
const PITCHES := Vector2(0.9, 0.2)
# the comb from the lower edge, the highest hat from the upper one, as a share of half the picture
const MARGIN := 0.3
const HEAD := 0.8
const HIGHEST := Vector3(0, GROUND + 2.9, Parade.FAR)

var state := State.MENU
var phase := Phase.MARCHING
var paused := false
var line := Drumline.new()
var meter := LagMeter.new()
var is_new_best := false
# nobody listens in a test
var has_music := DisplayServer.get_name() != "headless"

var _scatter_left := 0.0
var _hurt := 0.0
var _trauma := 0.0
var _sync_time := 0.0
var _bot := BeatBot.new()

@onready var audio: AudioSynth = console.audio
@onready var pad: DrumPad = console.pad
@onready var street: ParadeStreet = %Street
@onready var vfx: Vfx = %Vfx
@onready var barrel: BarrelView = %Barrel
@onready var parade: Parade = %Parade
@onready var _camera: Camera3D = %Camera3D


func _ready() -> void:
	street.position.y = GROUND - Street.GROUND_Y
	street.build(randi() % BeatPlaces.ALL.size())
	parade.position.y = GROUND
	parade.build()
	barrel.build()
	vfx.build()
	street.arrived.connect(func() -> void: announced.emit(street.place_name()))
	pad.struck.connect(_strike)
	line.verse_written.connect(_feed)
	line.verse_began.connect(_on_verse_began)
	line.hit.connect(_on_hit)
	line.missed.connect(_on_missed)
	line.strayed.connect(_on_strayed)
	line.left.connect(_on_left)
	line.joined.connect(func(_count: int) -> void:
		_sound(&"aboard")
		noted.emit("ONE COMES BACK"))
	line.fell_apart.connect(_on_fell_apart)
	_bot.jitter = 0.025
	_begin()
	_set_state(State.MENU)


func _process(delta: float) -> void:
	delta = minf(delta, MAX_DELTA)
	_trauma = maxf(_trauma - delta * 3.0, 0.0)
	var shake := _trauma * _trauma * 0.25
	_camera.h_offset = randf_range(-shake, shake)
	_camera.v_offset = randf_range(-shake, shake)


func _exit_tree() -> void:
	audio.music.clear()


func _physics_process(delta: float) -> void:
	delta = minf(delta, MAX_DELTA)
	match state:
		State.MENU:
			_bot.think(line, delta)
			for column in _bot.strokes:
				line.strike(column)
			_run(delta)
			if line.number() >= DEMO_VERSES or phase == Phase.SCATTERED:
				_begin()
		State.SYNC:
			_sync_time = _heard(_sync_time + delta)
			_show(delta * 0.0)
		_:
			if is_simulating():
				step(_follow(delta))


func step(delta: float) -> void:
	_run(delta)


func is_simulating() -> bool:
	return state == State.PLAYING and not paused


func score() -> int:
	return line.points


# what to do right now, for as long as that should not be known yet
func advice() -> String:
	if state != State.PLAYING or phase != Phase.MARCHING or line.number() > 0:
		return ""
	if line.hits < 4:
		return Loc.t(&"beat_hint_line")
	if line.misses + line.hits < 12 and line.hits >= 6:
		return Loc.t(&"beat_hint_match")
	return ""


func press_start() -> void:
	match state:
		State.PLAYING:
			set_paused(not paused)
		State.SYNC:
			end_sync()
		_:
			start_run()


func suspend() -> void:
	set_paused(true)
	if state == State.SYNC:
		end_sync()


func go_back() -> bool:
	if is_simulating():
		set_paused(true)
		return true
	if state == State.SYNC:
		end_sync()
		return true
	return false


# begins in the street of the picture
func start_run() -> void:
	if state == State.PLAYING:
		return
	pad.reset()
	audio.stop_loops()
	audio.play(&"upgrade")
	vfx.reset()
	_set_state(State.PLAYING)
	line.apply_difficulty(difficulty)
	_begin()
	_start_music()


func set_paused(value: bool) -> void:
	if paused == value or (value and not is_simulating()):
		return
	paused = value
	pad.reset()
	audio.stop_loops()
	vfx.set_frozen(value)
	street.set_frozen(value)
	if not value and phase == Phase.MARCHING:
		line.time = maxf(line.time - REWIND, line.verses[0].from - _lead())
		_start_music()
	pause_changed.emit(value)


# ticks to drum along with, to find out how late they are heard
func start_sync() -> void:
	if state != State.MENU:
		return
	audio.music.clear()
	meter = LagMeter.new()
	_sync_time = -0.5
	for i in 20:
		var ticks := []
		for k in 4:
			ticks.append([k * LagMeter.BEAT, 1320.0, 0.08, 0.6, MusicPlayer.Voice.BELL])
		audio.music.feed(i * 4 * LagMeter.BEAT, 4 * LagMeter.BEAT, ticks)
	if has_music:
		audio.music.start(_sync_time)
	_set_state(State.SYNC)


func end_sync() -> void:
	audio.music.clear()
	line.apply_difficulty(Difficulty.DEFAULT)
	_begin()
	_set_state(State.MENU)


func _begin() -> void:
	is_new_best = false
	_hurt = 0.0
	_trauma = 0.0
	phase = Phase.MARCHING
	_bot.reset()
	audio.music.clear()
	line.reset(street.place(), _lead())
	line.write()
	if state == State.PLAYING:
		var beat := 60.0 / Drumline.bpm_of(0)
		audio.music.feed(-COUNT_IN * beat, COUNT_IN * beat, Tunes.count_in(beat))
		_feed(line.verses[0])
	parade.reset(line.marchers())
	_place_camera()


# quiet, then the ticks that count in
func _lead() -> float:
	return HUSH + COUNT_IN * 60.0 / Drumline.bpm_of(0)


func _start_music() -> void:
	if has_music:
		audio.music.start(line.time + console.save.lag)


# keeps the clock with what can be heard. a small gap closes bit by bit
func _follow(delta: float) -> float:
	if not has_music or phase != Phase.MARCHING:
		return delta
	var heard := audio.music.time() - console.save.lag
	var gap := heard - line.time - delta
	if is_nan(gap) or absf(gap) > LOST:
		_start_music()
		return delta
	return maxf(delta + gap * (1.0 if absf(gap) > JUMP else minf(delta * FOLLOW, 1.0)), 0.0)


func _heard(otherwise: float) -> float:
	var heard := audio.music.time() if has_music else NAN
	return otherwise if is_nan(heard) else heard


func _run(delta: float) -> void:
	if phase == Phase.MARCHING:
		line.step(delta)
	else:
		_scatter_left -= delta
		if _scatter_left <= 0.0:
			_finish()
	_hurt = maxf(_hurt - delta * 3.0, 0.0)
	console.set_hurt(_hurt if state == State.PLAYING else 0.0)
	_show(delta)


func _show(delta: float) -> void:
	var is_marching := phase == Phase.MARCHING and state != State.SYNC
	# one step a beat
	street.march = STEP_LENGTH * Drumline.bpm_of(line.number()) / 60.0 * 1.6 if is_marching else 0.0
	street.step(delta)
	barrel.show_line(line, delta)
	parade.show_parade(line.marchers(), line.beat_at(line.time), street.speed, delta)
	if state == State.PLAYING and phase == Phase.MARCHING:
		pad.set_cues(line.lane_deltas(DrumPad.APPROACH + 0.05), line.perfect_at, line.good_at)
	else:
		pad.clear_cues()
	_place_camera()


# music for a new verse, bar by bar. only a player hears it
func _feed(verse: Drumline.Verse) -> void:
	if state != State.PLAYING or not has_music:
		return
	var beat := 60.0 / verse.bpm
	for bar in Tunes.BARS:
		audio.music.feed(verse.from + bar * 4 * beat, 4 * beat, Tunes.notes(verse.place, bar, beat))


func _strike(column: int) -> void:
	if state == State.SYNC:
		barrel.flick(column)
		if has_music:
			_sync_time = _heard(_sync_time)
		meter.tap(_sync_time)
		if meter.is_done():
			console.save.lag = meter.result()
			console.save.write()
		return
	if not is_simulating() or phase != Phase.MARCHING:
		return
	line.strike(column)


func _on_verse_began(verse: Drumline.Verse) -> void:
	if verse.number > 0:
		announced.emit("FASTER")
		_sound(&"link")
	# the next street has some way to go until it is here
	if verse.number % Drumline.VERSES_PER_PLACE == Drumline.VERSES_PER_PLACE - 1:
		street.travel()


func _on_hit(pin: Drumline.Pin, grade: Drumline.Grade, off: float) -> void:
	var is_perfect := grade == Drumline.Grade.PERFECT
	barrel.flick(pin.column)
	if state == State.PLAYING:
		pad.flash_hit(pin.column, is_perfect)
	vfx.spark(BarrelView.tip(pin.column) + Vector3(0, 0.25, 0.1), BeatFactory.CREAM if is_perfect else BeatFactory.COLORS[pin.column], 1.5 if is_perfect else 0.9)
	_sound(DRUMS[pin.column])
	var grade_txt := Loc.t(&"beat_perfect") if is_perfect else Loc.t(&"beat_early" if off < 0.0 else &"beat_late")
	var grade_col := UiStyle.AMBER if is_perfect else Color("a8d8ff")
	graded.emit(grade_txt, grade_col)
	lane_feedback.emit(pin.column, &"perfect" if is_perfect else &"good", off)
	if line.streak % Drumline.STREAK_STEP == 0 and line.streak <= Drumline.STREAK_STEP * (Drumline.MOST_TIMES - 1):
		noted.emit("%d IN A ROW, X%d" % [line.streak, line.times()])
		_sound(&"ding")


func _on_missed(pin: Drumline.Pin) -> void:
	if state == State.PLAYING:
		pad.flash_miss(pin.column)
	_sound(&"clank", 0.6)
	_hurt = maxf(_hurt, 0.35)
	graded.emit(Loc.t(&"beat_missed"), UiStyle.RED)
	lane_feedback.emit(pin.column, &"miss", NAN)


func _on_strayed(column: int) -> void:
	barrel.flick(column)
	if state == State.PLAYING:
		pad.flash_miss(column)
	_sound(&"tock", 0.6)
	graded.emit(Loc.t(&"beat_stray"), UiStyle.INK_DIM)
	lane_feedback.emit(column, &"stray", NAN)


func _on_left(_count: int) -> void:
	_sound(&"release", 0.7)
	_trauma = 0.5 if state == State.PLAYING else 0.0


func _on_fell_apart() -> void:
	phase = Phase.SCATTERED
	_scatter_left = SCATTER_TIME
	audio.stop_loops()
	_sound(&"crash", 0.8)
	_sound(&"game_over")
	announced.emit("PARADE OVER")


# the four lanes are as wide as the picture, so they stand right above their drums. it looks down
# as steeply as it can with the whole parade in the picture
func _place_camera() -> void:
	var view := _camera.get_viewport().get_visible_rect().size
	var wide := tan(deg_to_rad(_camera.fov) * 0.5)
	var tall := wide * view.y / view.x
	var away := BeatFactory.LANE * Drumline.COLUMNS * 0.5 / wide
	var comb := BarrelView.tip(0) * Vector3(0, 1, 1)
	var pitch := PITCHES.x
	while pitch > PITCHES.y:
		_camera.rotation = Vector3(-pitch, 0, 0)
		var turned := _camera.basis
		_camera.position = comb + turned.z * away + turned.y * tall * away * (1.0 - MARGIN)
		var top := (HIGHEST - _camera.position) * turned
		if top.y / -top.z <= tall * HEAD:
			return
		pitch -= 0.02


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
