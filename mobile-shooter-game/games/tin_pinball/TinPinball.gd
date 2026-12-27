class_name TinPinball
extends Cartridge

# pinball that climbs. every table has its toys, once all of them are down a hatch opens and
# throws the ball up to the next one

signal state_changed(state: State)
signal pause_changed(paused: bool)
signal announced(text: String)
signal noted(text: String)

enum State { MENU, PLAYING, OVER }
enum Phase { ROLLING, RETURNING, CLIMBING, LOST }

const MAX_DELTA := 0.05
const BALLS := 3
const TABLES_PER_BALL := 2
const BUMPER_POINTS := 10
const SLING_POINTS := 5
const STAR_POINTS := 50
const TOY_POINTS := 75
const TABLE_POINTS := 500
const WORTH_MORE := 0.25
# seconds after leaving the lane in which a lost ball comes back, on the first table, less for
# every further one and at least
const SAFE := Vector3(12.0, 0.8, 3.0)
const RETURN_TIME := 0.9
const CLIMB_TIME := 1.7
const LOST_TIME := 1.6
# pulls below this don't count
const LEAST_PULL := 0.08

# from one table to the next
const DISTANCE := 19.0
const TILT := 1.1
const VIEWS := 3

const EASE_IN_TIME := 0.8
const EASE_IN_FROM := 0.15

var state := State.MENU
var phase := Phase.ROLLING
var paused := false
var points := 0
var balls := BALLS
# tables climbed in this run
var number := 0
var toys := 0
var elapsed := 0.0
var is_new_best := false
# seconds for which the drain is closed
var safe_left := 0.0
var pull := 0.0

var _runs: Array[PinRun] = []
var _views: Array[TableView] = []
# tables since the cartridge went in, this is where they stand
var _spot := 0
var _first := 0
var _climb := 0.0
var _wait := 0.0
var _waited := 0.0
var _launches := 0
var _ball := MeshInstance3D.new()
var _shadow := MeshInstance3D.new()
var _was_held := [false, false]
var _hurt := 0.0
var _trauma := 0.0
var _ease_in_left := 0.0
var _home := Vector3.ZERO
var _bot := PinBot.new()

@onready var audio: AudioSynth = console.audio
@onready var pad: FlipperPad = console.pad
@onready var vfx: Vfx = %Vfx
@onready var _camera: Camera3D = %Camera3D
@onready var _entities: Node3D = %Entities
@onready var _sun: DirectionalLight3D = %Sun
@onready var _environment: Environment = (%WorldEnvironment as WorldEnvironment).environment


func _ready() -> void:
	_first = randi() % PinThemes.ALL.size()
	vfx.build()
	for theme in PinThemes.ALL.size():
		PinFactory.floor_of(theme)
		PinFactory.cabinet(theme)
	for i in VIEWS:
		var run := PinRun.new()
		run.bounced.connect(_on_bounced)
		run.star_lit.connect(_on_star)
		run.toy_down.connect(_on_toy)
		run.fell_in.connect(_on_fell_in)
		run.drained.connect(_on_drained)
		_runs.append(run)
		var view := TableView.new()
		view.visible = false
		_entities.add_child(view)
		_views.append(view)
	_ball.mesh = PinFactory.ball()
	_ball.material_override = MaterialFactory.lit()
	_shadow.mesh = MeshFactory.disc(PinRun.BALL * 1.1)
	_shadow.material_override = MaterialFactory.unshaded(Color("1c1a1e"))
	_entities.add_child(_shadow)
	_entities.add_child(_ball)
	_camera.get_viewport().size_changed.connect(_frame)
	_frame()
	_begin()
	_set_state(State.MENU)
	_show(0.0)


func _process(delta: float) -> void:
	_trauma = maxf(_trauma - minf(delta, MAX_DELTA) * 2.6, 0.0)
	var shake := _trauma * _trauma * 0.3
	_camera.h_offset = randf_range(-shake, shake)
	_camera.v_offset = randf_range(-shake, shake)


func _physics_process(delta: float) -> void:
	delta = minf(delta, MAX_DELTA)
	if state == State.MENU:
		_bot.think(run(), delta)
		balls = BALLS
		_run(delta, _bot.left, _bot.right, _bot.pulling, _bot.pulling > 0.0)
	elif is_simulating():
		_ease_in_left = maxf(_ease_in_left - delta, 0.0)
		step(delta * lerpf(1.0, EASE_IN_FROM, _ease_in_left / EASE_IN_TIME))


func step(delta: float) -> void:
	elapsed += delta
	_run(delta, pad.left.is_held, pad.right.is_held, pad.plunger.value, pad.is_pulling())


func is_simulating() -> bool:
	return state == State.PLAYING and not paused


# the table the ball is on
func run() -> PinRun:
	return _runs[_spot % VIEWS]


func table() -> PinTable:
	return run().table


func score() -> int:
	return points


func worth() -> float:
	return 1.0 + WORTH_MORE * number


func table_name() -> String:
	return PinThemes.ALL[table().theme].name


# what to do right now, for as long as that should not be known yet
func advice() -> String:
	if state != State.PLAYING or phase != Phase.ROLLING:
		return ""
	if run().is_waiting:
		return "PULL AND LET GO" if _launches < 2 or _waited > 5.0 else ""
	if table().is_open():
		return "UP THE HATCH!" if number < 3 else ""
	return "KNOCK DOWN ALL TOYS" if number == 0 and table().done() < 2 else ""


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


# starts over on the table in the picture
func start_run() -> void:
	if state == State.PLAYING:
		return
	pad.reset()
	audio.play(&"upgrade")
	vfx.reset()
	_run_difficulty = difficulty
	_begin()
	_set_state(State.PLAYING)


func set_paused(value: bool) -> void:
	if paused == value or (value and not is_simulating()):
		return
	paused = value
	pad.reset()
	vfx.set_frozen(value)
	if not value:
		_ease_in_left = EASE_IN_TIME
	pause_changed.emit(value)


func max_balls() -> int:
	return int(Difficulty.pick(_run_difficulty, 4, BALLS, 2))


var _run_difficulty: Difficulty.Level = Difficulty.DEFAULT


func _begin() -> void:
	if phase == Phase.CLIMBING:
		_arrive()
	points = 0
	balls = max_balls()
	toys = 0
	elapsed = 0.0
	is_new_best = false
	safe_left = 0.0
	pull = 0.0
	_launches = 0
	_waited = 0.0
	_hurt = 0.0
	_trauma = 0.0
	_ease_in_left = 0.0
	_first = (_first + number) % PinThemes.ALL.size()
	number = 0
	phase = Phase.ROLLING
	_lay(0)
	_lay(1)


# table number so many ahead of the ball
func _lay(ahead: int) -> void:
	var spot := _spot + ahead
	var next := _runs[spot % VIEWS]
	next.apply_difficulty(_run_difficulty)
	next.setup(number + ahead, _first)
	var view := _views[spot % VIEWS]
	view.set_up(next.table)
	view.position.z = -spot * DISTANCE
	view.visible = true


func _run(delta: float, left: bool, right: bool, pulled: float, is_pulling: bool) -> void:
	match phase:
		Phase.ROLLING:
			_roll(delta, left, right, pulled, is_pulling)
		Phase.RETURNING:
			run().step(delta, left, right)
			_wait -= delta
			if _wait <= 0.0:
				phase = Phase.ROLLING
				run().reload()
				_waited = 0.0
		Phase.CLIMBING:
			run().step(delta, false, false)
			_climb = minf(_climb + delta / CLIMB_TIME, 1.0)
			if _climb >= 1.0:
				_arrive()
		Phase.LOST:
			run().step(delta, false, false)
			_wait -= delta
			if _wait <= 0.0:
				_finish()
	_show(delta)


func _roll(delta: float, left: bool, right: bool, pulled: float, is_pulling: bool) -> void:
	var now := [left, right]
	for side in 2:
		if now[side] and not _was_held[side]:
			_sound(&"clack", 1.0 + side * 0.06)
		_was_held[side] = now[side]
	if run().is_waiting:
		_waited += delta
		if is_pulling:
			pull = pulled
		elif pull > LEAST_PULL:
			_sound(&"boing", 0.75 + pull * 0.4)
			run().launch(pull)
			_launches += 1
			pull = 0.0
			safe_left = maxf(SAFE.x - SAFE.y * number, SAFE.z) * float(Difficulty.pick(_run_difficulty, 1.5, 1.0, 0.55))
	else:
		pull = 0.0
		if not run().in_lane:
			safe_left = maxf(safe_left - delta, 0.0)
	run().step(delta, left, right)


func _score(amount: int) -> void:
	points += roundi(amount * worth() / 5.0) * 5


func _on_bounced(part: PinTable.Part, speed: float) -> void:
	var at := _views[_spot % VIEWS].position + PinFactory.at(run().ball, 0.4)
	match part.kind:
		PinTable.Kind.BUMPER:
			_score(BUMPER_POINTS)
			_trauma = maxf(_trauma, 0.32)
			_sound(&"bop", 0.9 + part.number * 0.12)
			vfx.spark(at, PinFactory.GOLD, 0.8)
		PinTable.Kind.SLING:
			if part.flash > 0.9:
				_score(SLING_POINTS)
				_sound(&"boing", 1.2)
		PinTable.Kind.TOY:
			pass
		_:
			if speed > 3.0:
				_sound(&"click", 0.8)


func _on_star(_number: int) -> void:
	_score(STAR_POINTS)
	_sound(&"link", 1.0 + table().done() * 0.05)
	_check_open()


func _on_toy(which: int) -> void:
	toys += 1
	_score(TOY_POINTS)
	_sound(&"ding", 0.85 + table().done() * 0.05)
	vfx.burst(_views[_spot % VIEWS].position + PinFactory.at(table().toys[which].a, 0.5), PinThemes.ALL[table().theme].glow, 0.9)
	_check_open()


func _check_open() -> void:
	if table().is_open():
		_sound(&"bell")
		announced.emit("HATCH OPEN")


func _on_fell_in() -> void:
	_score(TABLE_POINTS)
	phase = Phase.CLIMBING
	_climb = 0.0
	safe_left = 0.0
	_sound(&"ship")
	noted.emit("+%d" % roundi(TABLE_POINTS * worth()))
	# the one behind is out of the picture by now
	_lay(2)


func _arrive() -> void:
	_spot += 1
	number += 1
	_climb = 0.0
	phase = Phase.ROLLING
	run().reload()
	_waited = 0.0
	announced.emit(table_name())
	if number % int(Difficulty.pick(_run_difficulty, 1, TABLES_PER_BALL, 3)) == 0 and balls < max_balls():
		balls += 1
		_sound(&"upgrade")
		noted.emit("+1 BALL")


func _on_drained() -> void:
	if safe_left > 0.0 or state == State.MENU:
		phase = Phase.RETURNING
		_wait = RETURN_TIME * 0.5
		safe_left = 0.0
		_sound(&"boing", 0.9)
		noted.emit("SAVED")
		return
	balls -= 1
	_hurt = 1.0
	_trauma = 1.0
	_sound(&"hurt")
	if balls > 0:
		phase = Phase.RETURNING
		_wait = RETURN_TIME
		noted.emit("BALL LOST")
	else:
		phase = Phase.LOST
		_wait = LOST_TIME
		_sound(&"game_over")
		announced.emit("NO BALLS")


func _show(delta: float) -> void:
	var here := _views[_spot % VIEWS]
	var now := run()
	here.show_table(now.table, delta)
	here.show_flippers(now.angles)
	here.show_plunger(pull if now.is_waiting else 0.0)
	here.show_net(safe_left if state == State.PLAYING else 0.0)
	var ball := here.position + PinFactory.at(now.ball, PinRun.BALL)
	var climbed := 0.0
	if phase == Phase.CLIMBING:
		climbed = smoothstep(0.0, 1.0, _climb)
		var next := here.position + Vector3(0, 0, -DISTANCE) + PinFactory.at(Vector2(PinRun.LAUNCH_X, PinRun.LAUNCH_Y), PinRun.BALL)
		var share := clampf((_climb - 0.12) / 0.8, 0.0, 1.0)
		ball = (here.position + PinFactory.at(now.table.hatch, PinRun.BALL)).lerp(next, share)
		# drops into the hatch and is thrown up again
		ball.y += sin(share * PI) * 3.4 if share > 0.0 else -_climb * 6.0
	var rolled := ball - _ball.position
	rolled.y = 0.0
	if rolled.length() > 0.001 and rolled.length() < 3.0:
		_ball.basis = Basis(Vector3.UP.cross(rolled).normalized(), rolled.length() / PinRun.BALL) * _ball.basis.orthonormalized()
	_ball.position = ball
	_ball.visible = phase != Phase.LOST and phase != Phase.RETURNING or now.ball.y > -0.5
	_shadow.visible = _ball.visible and ball.y > 0.0
	_shadow.position = Vector3(ball.x + 0.08, 0.03, ball.z + 0.12)
	_camera.position = _home + Vector3(0, 0, -(_spot + climbed) * DISTANCE)
	_set_mood(climbed)
	_hurt = maxf(_hurt - delta * 2.4, 0.0)
	console.set_hurt(_hurt if state == State.PLAYING else 0.0)


# light and room change on the way up
func _set_mood(climbed: float) -> void:
	var from := PinThemes.ALL[table().theme]
	var to := PinThemes.ALL[(table().theme + 1) % PinThemes.ALL.size()]
	_environment.background_color = (from.room as Color).lerp(to.room, climbed)
	_environment.ambient_light_color = (from.ambient as Color).lerp(to.ambient, climbed)
	_sun.light_color = (from.sun as Color).lerp(to.sun, climbed)


func _finish() -> void:
	is_new_best = console.save.record(id, score())
	_set_state(State.OVER)


# the demo behind the title is silent
func _sound(sound: StringName, pitch := 1.0) -> void:
	if state == State.PLAYING:
		audio.play(sound, pitch)


func _set_state(next: State) -> void:
	state = next
	state_changed.emit(next)


# as near as possible with the whole table in the picture. a tall one shows some of the next table
func _frame() -> void:
	var size := _camera.get_viewport().get_visible_rect().size
	if size.x < 1.0 or size.y < 1.0:
		return
	_camera.rotation = Vector3(-TILT, 0, 0)
	var area := Rect2(1.0, GameHud.STRIP_HEIGHT + 1.0, size.x - 2.0, size.y - GameHud.STRIP_HEIGHT - 2.0)
	var away := 14.0
	var box := _seen(away, 0.0)
	while (box.size.x > area.size.x or box.size.y > area.size.y) and away < 70.0:
		away += 0.4
		box = _seen(away, 0.0)
	var along := 0.0
	for i in 6:
		along += (box.end.y - area.end.y) / box.size.y * (PinFactory.TOP + PinFactory.APRON)
		box = _seen(away, along)
	_home = _camera.position
	_camera.position.z -= _spot * DISTANCE


# the first table as the camera sees it from there
func _seen(away: float, along: float) -> Rect2:
	_camera.position = Vector3(0, sin(TILT) * away, cos(TILT) * away - (PinFactory.TOP - PinFactory.APRON) * 0.5 + along)
	var box := Rect2(_camera.unproject_position(Vector3(0, 0, 0)), Vector2.ZERO)
	for x: float in [-PinFactory.SIDE, PinFactory.SIDE]:
		for z: float in [PinFactory.APRON, -PinFactory.TOP]:
			box = box.expand(_camera.unproject_position(Vector3(x, 0.6, z)))
	return box
