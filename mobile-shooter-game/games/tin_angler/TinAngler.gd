class_name TinAngler
extends Cartridge

# cast near a clockwork fish, strike when it bites, reel while its key stands still and let it
# run while the key turns. three fish that get away end the run

signal state_changed(state: State)
signal pause_changed(paused: bool)
signal announced(text: String)
signal noted(text: String)

enum State { MENU, PLAYING, OVER }
enum Phase { AIMING, CASTING, WAITING, BITING, FIGHTING, LANDING, LOST, SAILING }

const MAX_DELTA := 0.05
const MAX_HOOKS := 3
# catches in a row that bring a hook back
const HOOK_STREAK := 9
const STREAK_BONUS := 0.25
const STREAK_MAX := 8
const PLACE_CATCHES := 4
const TEACH := 3

const BOW := Vector2(0, -1.6)
const AIM_LIMIT := 0.55
# radians per turn of the crank
const AIM_GEAR := 0.42
const CAST_NEAR := 4.0
const CAST_FAR := 17.0
const CHARGE_TIME := 1.25
const FLY_TIME := 0.7
const CRANK_SMOOTH := 0.07

const SHOAL := 6
const FISH_NEAR := 5.5
const FISH_FAR := 16.5
# how far a fish sees the float, growing while nothing happens
const SIGHT := 5.0
const SIGHT_GROWTH := 1.6
const SPLASH_SCARE := 0.8
# fish keep this far from each other
const ELBOW_ROOM := 3.0
const NIBBLE_TIME := 0.32
# seconds to strike, less with each fish
const BITE_TIME := 1.15
const BITE_SHRINK := 0.935
const MIN_BITE := 0.38
const PERFECT_TIME := 0.32
const LAND_TIME := 1.5
const LOST_TIME := 1.3
const FULL_SPEED := 2.6

const EASE_IN_TIME := 0.8
const EASE_IN_FROM := 0.15

var state := State.MENU
var phase := Phase.AIMING
var paused := false
var points := 0
var hooks := MAX_HOOKS
var streak := 0
var best_streak := 0
var caught := 0
# fish that took the bait, also the measure of how hard it gets
var met := 0
var heaviest := 0.0
var heaviest_title := ""
var elapsed := 0.0
var is_new_best := false
var verdict := ""

# turns per second, clockwise is positive
var crank := 0.0
var aim := 0.0
var power := 0.0
var nibble := 0.0
var yank_left := 0.0
var tussle: Tussle
var fish: TinFish
var shoal: Array[TinFish] = []

var _bait := Vector2.ZERO
var _cast_from := Vector3.ZERO
var _phase_left := 0.0
var _charge := -1.0
var _is_tapped := false
var _was_pressed := false
var _sight := SIGHT
var _nibbles_left := 0
var _nibble_left := 0.0
var _reaction := 0.0
var _place_catches := 0
var _click := 0.0
var _creak_left := 0.0
var _splash_left := 0.0
var _ease_in_left := 0.0
var _trauma := 0.0
var _alarm := 0.0
var _bot := AnglerBot.new()

@onready var audio: AudioSynth = console.audio
@onready var pad: ReelPad = console.pad
@onready var waters: Waters = %Waters
@onready var rig: AnglerRig = %AnglerRig
@onready var vfx: Vfx = %Vfx
@onready var _camera: Camera3D = %Camera3D
@onready var _shoal: Node3D = %Shoal


func _ready() -> void:
	rig.build()
	vfx.build()
	waters.build(randi() % WaterPlaces.ALL.size())
	waters.arrived.connect(func() -> void: announced.emit(waters.place_name()))
	for kind: FishBook.Kind in FishBook.SPECS:
		FishFactory.fish(kind)
	for i in SHOAL:
		var one := TinFish.new()
		_shoal.add_child(one)
		shoal.append(one)
	pad.rod.tapped.connect(func() -> void: _is_tapped = state == State.PLAYING and not paused)
	console.picture.size_changed.connect(_fit_camera)
	_fit_camera()
	_reset()
	_set_state(State.MENU)


func _process(delta: float) -> void:
	_trauma = maxf(_trauma - minf(delta, MAX_DELTA) * 3.0, 0.0)
	var shake := _trauma * _trauma * 0.35
	_camera.h_offset = randf_range(-shake, shake)
	_camera.v_offset = randf_range(-shake, shake)


func _physics_process(delta: float) -> void:
	delta = minf(delta, MAX_DELTA)
	if state == State.MENU:
		_bot.play(self, delta)
		_work(delta, _bot.crank)
	elif state == State.OVER:
		_move_world(delta, 0.0)
	elif not paused:
		_ease_in_left = maxf(_ease_in_left - delta, 0.0)
		_run(delta * lerpf(1.0, EASE_IN_FROM, _ease_in_left / EASE_IN_TIME), delta)


func step(delta: float) -> void:
	_run(delta, delta)


func is_simulating() -> bool:
	return state == State.PLAYING and not paused


func score() -> int:
	return points


func is_charging() -> bool:
	return _charge >= 0.0


# only the first fish come with instructions
func is_teaching() -> bool:
	return met <= TEACH


func progress() -> float:
	return waters.leg_progress() if phase == Phase.SAILING else float(_place_catches) / PLACE_CATCHES


# 0 to 1, how close the line is to breaking
func danger() -> float:
	return clampf((tussle.tension - 0.78) / 0.22, 0.0, 1.0) if phase == Phase.FIGHTING else 0.0


# where the angler looks
func facing() -> float:
	match phase:
		Phase.AIMING, Phase.CASTING:
			return aim
		Phase.WAITING, Phase.BITING, Phase.FIGHTING:
			var way := _end_spot() - BOW
			return atan2(way.x, -way.y)
	return 0.0


# where the float would come down right now
func aim_spot() -> Vector2:
	return _on_water(BOW + Vector2(sin(aim), -cos(aim)) * lerpf(CAST_NEAR, CAST_FAR, power))


# float or mouth of the fish
func line_end() -> Vector3:
	match phase:
		Phase.CASTING:
			var share := clampf(1.0 - _phase_left / FLY_TIME, 0.0, 1.0)
			return _cast_from.lerp(Vector3(_bait.x, 0, _bait.y), share) + Vector3.UP * sin(share * PI) * 2.4
		Phase.FIGHTING:
			return Vector3(fish.position.x, 0.2 + _leap_height(), fish.position.z)
		Phase.LANDING:
			return fish.position + Vector3.UP * 0.3
		Phase.LOST:
			return Vector3(_bait.x, 0.1, _bait.y)
	return Vector3(_bait.x, 0, _bait.y)


static func bite_time(at: int) -> float:
	return maxf(BITE_TIME * pow(BITE_SHRINK, at), MIN_BITE)


func max_hooks() -> int:
	return int(diff(4, MAX_HOOKS, 2))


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


func set_paused(value: bool) -> void:
	if paused == value or (value and not is_simulating()):
		return
	paused = value
	pad.reset()
	audio.stop_loops()
	vfx.set_frozen(value)
	waters.set_frozen(value)
	# a cast that was being held is called off
	_charge = -1.0
	power = 0.0
	if not value:
		_ease_in_left = EASE_IN_TIME
	pause_changed.emit(value)


func _reset() -> void:
	points = 0
	hooks = max_hooks()
	streak = 0
	best_streak = 0
	caught = 0
	met = 0
	heaviest = 0.0
	heaviest_title = ""
	elapsed = 0.0
	is_new_best = false
	crank = 0.0
	aim = 0.0
	_place_catches = 0
	_is_tapped = false
	_was_pressed = false
	_ease_in_left = 0.0
	_trauma = 0.0
	fish = null
	tussle = null
	vfx.reset()
	pad.crank.take()
	for one in shoal:
		if not one.is_swimming or one.mode != TinFish.Mode.ROAMING:
			_release(one)
	_ready_rod()


func _run(delta: float, real: float) -> void:
	elapsed += delta
	_work(delta, pad.crank.take() / real)


func _work(delta: float, turned: float) -> void:
	crank = lerpf(crank, turned, 1.0 - exp(-delta / CRANK_SMOOTH))
	_phase_left -= delta
	yank_left -= delta
	var is_pressed := _bot.is_pressing if state == State.MENU else pad.rod.is_held
	if state == State.MENU:
		_is_tapped = is_pressed and not _was_pressed
	_was_pressed = is_pressed
	match phase:
		Phase.AIMING:
			_take_aim(delta, is_pressed)
		Phase.CASTING:
			if _phase_left <= 0.0:
				_touch_down()
		Phase.WAITING:
			_wait(delta)
		Phase.BITING:
			_hold_out(delta)
		Phase.FIGHTING:
			_fight(delta)
		Phase.LANDING:
			_haul_in(delta)
		Phase.LOST:
			if _phase_left <= 0.0:
				_after_loss()
		Phase.SAILING:
			if waters.is_moored():
				_place_catches = 0
				_ready_rod()
	_is_tapped = false
	_tick_reel(delta)
	_move_world(delta, clampf(crank / FULL_SPEED, 0.0, 1.0))


func _ready_rod() -> void:
	phase = Phase.AIMING
	_charge = -1.0
	power = 0.0
	nibble = 0.0
	fish = null


func _take_aim(delta: float, is_pressed: bool) -> void:
	aim = clampf(aim + crank * AIM_GEAR * delta, -AIM_LIMIT, AIM_LIMIT)
	if _charge < 0.0:
		if _is_tapped:
			_charge = 0.0
		return
	if is_pressed:
		_charge += delta / CHARGE_TIME
		# out to the far end and back again
		power = 1.0 - absf(1.0 - fposmod(_charge, 2.0))
		return
	_bait = aim_spot()
	_cast_from = rig.tip
	_phase_left = FLY_TIME
	_charge = -1.0
	phase = Phase.CASTING
	_sound(&"cast")


func _touch_down() -> void:
	phase = Phase.WAITING
	power = 0.0
	nibble = 0.0
	_sight = SIGHT
	fish = null
	_sound(&"plop")
	vfx.spark(Vector3(_bait.x, 0.1, _bait.y), Color("cfdcdc"), 1.1)
	for one in shoal:
		if one.is_swimming and one.spot().distance_to(_bait) < SPLASH_SCARE:
			_scare(one)


func _wait(delta: float) -> void:
	if _is_tapped:
		if fish != null and fish.spot().distance_to(_bait) < 0.8:
			noted.emit("TOO EARLY")
		if fish != null:
			_scare(fish)
		_sound(&"cast")
		_ready_rod()
		return
	if crank > 0.05:
		_bait = _bait.move_toward(BOW, crank * Tussle.REEL * delta)
		if _bait.distance_to(BOW) < Tussle.NEAR:
			if fish != null:
				fish.mode = TinFish.Mode.ROAMING
			_ready_rod()
			return
	if fish == null:
		_sight += SIGHT_GROWTH * delta
		fish = _nearest(_sight)
		if fish != null:
			fish.mode = TinFish.Mode.CURIOUS
			_nibbles_left = randi_range(0, 3)
			_nibble_left = randf_range(0.2, 0.7)
		return
	fish.goal = _bait
	nibble = move_toward(nibble, 0.0, delta / NIBBLE_TIME)
	if fish.spot().distance_to(_bait) > 0.45:
		return
	_nibble_left -= delta
	if _nibble_left > 0.0:
		return
	if _nibbles_left > 0:
		_nibbles_left -= 1
		_nibble_left = randf_range(0.45, 1.0)
		nibble = 1.0
		_sound(&"tick", 0.6)
		return
	phase = Phase.BITING
	_phase_left = bite_time(met) * float(diff(1.3, 1.0, 0.78))
	_reaction = 0.0
	met += 1
	_sound(&"bite")
	vfx.burst(Vector3(_bait.x, 0.1, _bait.y), Color("cfdcdc"), 0.8)
	if state == State.PLAYING:
		announced.emit("STRIKE!")


func _hold_out(delta: float) -> void:
	_reaction += delta
	if _is_tapped:
		var way := fish.spot() - BOW
		tussle = Tussle.new(fish.kind, met - 1, way.length(), atan2(way.x, -way.y))
		if state == State.PLAYING:
			tussle.apply_difficulty(difficulty)
		if _reaction < PERFECT_TIME:
			tussle.spring *= 0.7
			noted.emit("PERFECT!")
		fish.mode = TinFish.Mode.HOOKED
		phase = Phase.FIGHTING
		# the others leave, so that only one key is left to watch
		for one in shoal:
			if one != fish and one.is_swimming:
				_scare(one)
		yank_left = 0.2
		_trauma = maxf(_trauma, 0.4)
		_sound(&"release")
		announced.emit(FishBook.SPECS[fish.kind].title)
	elif _phase_left <= 0.0:
		_lose("GOT AWAY")


func _fight(delta: float) -> void:
	if _is_tapped and tussle.yank():
		yank_left = 0.22
		_sound(&"cast")
		if tussle.last_yank_hit:
			noted.emit("GOOD PULL!")
			_sound(&"link", 1.2)
	var before := tussle.mood
	var result := tussle.step(delta, crank)
	var at := BOW + Vector2(sin(tussle.bearing), -cos(tussle.bearing)) * tussle.line
	at = _on_water(at)
	var way := at - fish.spot()
	fish.position = Vector3(at.x, 0, at.y)
	_bait = at
	_show_fight(delta, way)
	if tussle.mood != before:
		match tussle.mood:
			Tussle.Mood.WINDING:
				_sound(&"wind")
			Tussle.Mood.LEAPING:
				_splash(1.0)
	match result:
		Tussle.Result.LANDED:
			_land()
		Tussle.Result.SNAPPED:
			_sound(&"snap")
			_lose("LINE BROKE")
		Tussle.Result.SLIPPED:
			_lose("SLIPPED OFF")
		Tussle.Result.SPOOLED:
			_sound(&"snap")
			_lose("OUT OF LINE")
	if state != State.PLAYING or phase != Phase.FIGHTING:
		return
	var is_running := tussle.mood == Tussle.Mood.RUNNING
	audio.sustain(&"engine", 2.4 + tussle.tension, 0.5 if is_running else 0.0)
	_creak_left -= delta
	if danger() > 0.0 and _creak_left <= 0.0:
		_creak_left = lerpf(0.5, 0.2, danger())
		_sound(&"creak", 1.2 + danger() * 0.6)


# the key tells what the fish is up to: still, turning back, or whirring
func _show_fight(delta: float, way: Vector2) -> void:
	var out := fish.spot() - BOW
	fish.show_above(_leap_height() + 0.12)
	match tussle.mood:
		Tussle.Mood.RESTING:
			fish.turn_to(delta, (-out).angle() + 0.9, 0.8)
			fish.wag(delta, 4.0, 0.12)
		Tussle.Mood.WINDING:
			fish.spin(delta, -1.1)
			fish.turn_to(delta, out.angle(), 2.5)
			fish.wag(delta, 26.0, 0.4)
		_:
			fish.spin(delta, 0.5 + tussle.vigor())
			fish.turn_to(delta, (out.normalized() + way.normalized() * 0.6).angle(), 2.5)
			fish.wag(delta, 20.0, 0.3)
	_splash_left -= delta
	if tussle.mood == Tussle.Mood.RUNNING and _splash_left <= 0.0:
		_splash_left = 0.13
		vfx.spark(fish.position + Vector3(randf_range(-0.4, 0.4), 0.1, randf_range(-0.4, 0.4)), Color("cfdcdc"), 1.0 + fish.bulk * 0.5)


func _leap_height() -> float:
	return sin(tussle.leap() * PI) * 2.3 if tussle != null and phase == Phase.FIGHTING else 0.0


func _land() -> void:
	phase = Phase.LANDING
	_phase_left = LAND_TIME
	fish.mode = TinFish.Mode.CAUGHT
	streak += 1
	best_streak = maxi(best_streak, streak)
	caught += 1
	_place_catches += 1
	if fish.kilos > heaviest:
		heaviest = fish.kilos
		heaviest_title = FishBook.SPECS[fish.kind].title
	var worth := roundi(fish.points() * (1.0 + STREAK_BONUS * mini(streak - 1, STREAK_MAX)) / 10.0) * 10
	points += worth
	_splash(1.2)
	_sound(&"ship", 1.0 + mini(streak - 1, 6) * 0.08)
	announced.emit("%.1f KG" % fish.kilos)
	noted.emit("+%d" % worth if streak == 1 else "+%d  %d IN A ROW" % [worth, streak])
	if streak % int(diff(6, HOOK_STREAK, 12)) == 0 and hooks < max_hooks():
		hooks += 1
		noted.emit("+%d  HOOK BACK!" % worth)


# out of the water and up over the angler's head
func _haul_in(delta: float) -> void:
	var share := clampf((LAND_TIME - _phase_left) / 0.55, 0.0, 1.0)
	var from := Vector3(_bait.x, 0, _bait.y)
	fish.position = from.lerp(Vector3(0, 3.7, -0.7), share) + Vector3.UP * sin(share * PI) * 1.4
	fish.show_above(0.0)
	fish.rotation.y = lerp_angle(fish.rotation.y, PI * 0.5, 1.0 - exp(-delta * 8.0))
	fish.spin(delta, 0.1)
	if _phase_left > 0.0:
		return
	_release(fish)
	if _place_catches < PLACE_CATCHES:
		_ready_rod()
		return
	phase = Phase.SAILING
	waters.travel()
	fish = null
	_sound(&"go")


func _lose(why: String) -> void:
	phase = Phase.LOST
	_phase_left = LOST_TIME
	verdict = why
	streak = 0
	hooks -= 1
	audio.stop_loops()
	_scare(fish)
	fish.show_below()
	_splash(1.2)
	if state != State.PLAYING:
		return
	_trauma = 0.8
	_sound(&"hurt")
	announced.emit(why)
	if hooks == 0:
		is_new_best = console.save.record(id, score())
		_sound(&"game_over")


func _after_loss() -> void:
	if hooks > 0:
		_ready_rod()
	elif state == State.MENU:
		_reset()
	else:
		_set_state(State.OVER)


# clicks per turn, so that speed can be heard
func _tick_reel(delta: float) -> void:
	_click += absf(crank) * delta * 7.0
	if _click >= 1.0:
		_click = fposmod(_click, 1.0)
		if phase != Phase.SAILING:
			_sound(&"click", 1.0 if crank > 0.0 else 0.75)


func _move_world(delta: float, haste: float) -> void:
	var before := waters.distance
	waters.step(delta, haste)
	var moved := waters.distance - before
	for one in shoal:
		one.position.z += moved
		_swim(one, delta)
	rig.step(delta, self)
	_alarm = fposmod(_alarm + delta * 2.2, 1.0)
	var threat := danger()
	console.set_hurt((0.7 * _phase_left / LOST_TIME if phase == Phase.LOST else threat * (0.35 + 0.25 * sin(_alarm * TAU))) if state == State.PLAYING else 0.0)
	if state == State.PLAYING and phase == Phase.SAILING:
		audio.sustain(&"engine", 0.8 + waters.speed / Waters.CRUISE * 0.6, clampf(waters.speed / Waters.CRUISE, 0.0, 0.8))
		if not waters.is_under_way() and waters.speed < 1.0:
			audio.stop_loops()


func _swim(one: TinFish, delta: float) -> void:
	if not one.is_swimming:
		_release(one)
		return
	if one.mode == TinFish.Mode.HOOKED or one.mode == TinFish.Mode.CAUGHT:
		return
	one.swim(delta)
	var is_gone := one.position.z > 3.0 or absf(one.position.x) > 14.0 or one.position.z < -30.0
	if one.mode == TinFish.Mode.FLEEING:
		is_gone = is_gone or one.spot().distance_to(one.goal) < 0.4
	if is_gone:
		_release(one)
	elif one.mode == TinFish.Mode.ROAMING and one.spot().distance_to(one.goal) < 0.7:
		one.goal = _free_spot()


# back in as another fish, somewhere in reach
func _release(one: TinFish) -> void:
	one.leave()
	if (phase == Phase.SAILING and waters.is_under_way()) or phase == Phase.FIGHTING:
		return
	var weights: Dictionary = WaterPlaces.ALL[waters.place()].fish
	one.appear(Waters.roll(weights) as FishBook.Kind, _free_spot())


func _free_spot() -> Vector2:
	var spot := Vector2.ZERO
	for i in 6:
		var angle := randf_range(-AIM_LIMIT, AIM_LIMIT) * 0.95
		spot = _on_water(BOW + Vector2(sin(angle), -cos(angle)) * randf_range(FISH_NEAR, FISH_FAR))
		if shoal.all(func(one: TinFish) -> bool: return not one.is_swimming or one.goal.distance_to(spot) > ELBOW_ROOM):
			break
	return spot


func _on_water(at: Vector2) -> Vector2:
	var edge := waters.half_width(at.y) - 1.6
	return Vector2(clampf(at.x, -edge, edge), at.y)


func _nearest(within: float) -> TinFish:
	var found: TinFish = null
	for one in shoal:
		var away := one.spot().distance_to(_bait)
		if one.is_swimming and one.mode == TinFish.Mode.ROAMING and away < within:
			within = away
			found = one
	return found


func _scare(one: TinFish) -> void:
	one.mode = TinFish.Mode.FLEEING
	var way := (one.spot() - BOW).normalized().rotated(randf_range(-0.6, 0.6))
	one.goal = one.spot() + way * 9.0


func _end_spot() -> Vector2:
	return fish.spot() if phase == Phase.FIGHTING else _bait


func _splash(size: float) -> void:
	vfx.burst(fish.position + Vector3.UP * 0.1, Color("cfdcdc"), size)
	_sound(&"splash", 1.25)


# the demo behind the title is silent
func _sound(sound: StringName, pitch := 1.0) -> void:
	if state == State.PLAYING:
		audio.play(sound, pitch)


func _set_state(next: State) -> void:
	state = next
	state_changed.emit(next)


# the width of the water counts on a phone, the height on a wide tablet
func _fit_camera() -> void:
	var picture := Vector2(console.picture.size)
	if picture.x < 1.0 or picture.y < 1.0:
		return
	var across := tan(deg_to_rad(22.0))
	var down := across * picture.y / picture.x
	across *= maxf(1.0, tan(deg_to_rad(26.0)) / down)
	_camera.fov = rad_to_deg(atan(across)) * 2.0


func on_picture(at: Vector3) -> Vector2:
	return _camera.unproject_position(at)
