class_name TinPatch
extends Cartridge

# roadside tire repair stall: unbolt, press rubber patch on the mark, pump PSI to green,
# and handle 10 absurd special visitors (train, heli, drone, plane, ship, tank, dozer, forklift, cart, ufo)

signal state_changed(state: State)
signal pause_changed(paused: bool)
signal announced(text: String)
signal noted(text: String)

enum State { MENU, PLAYING, OVER }
enum Phase { WORKING, PACKING, DRIVING, LOST }

const MAX_DELTA := 0.05
const VEHICLES_PER_PLACE := 6
const LOST_TIME := 1.45
const TEACH := 3
const DEMO_CAP := 18
const EASE_IN_TIME := 0.8
const EASE_IN_FROM := 0.15

const CAM_BASE := Vector3(0.0, 1.55, 7.4)
const CAM_PITCH := -0.31

var state := State.MENU
var phase := Phase.WORKING
var paused := false
var shop := TireShop.new()
var vehicles := VehicleRow.new()
var bench := WorkbenchView.new()
var points := 0
var here := 0
var places := 0
var elapsed := 0.0
var is_new_best := false

var _was_pumping := false
var _last_btn := -1
var _lost_left := 0.0
var _hurt := 0.0
var _trauma := 0.0
var _ease_in_left := 0.0
var _bot := PatchBot.new()

@onready var audio: AudioSynth = console.audio
@onready var pad: TirePad = console.pad
@onready var street: Street = %Street
@onready var vfx: Vfx = %Vfx
@onready var _camera: Camera3D = %Camera3D
@onready var _entities: Node3D = %Entities


func _ready() -> void:
	street.build(randi() % PatchPlaces.ALL.size())
	vfx.build()
	street.arrived.connect(func() -> void: announced.emit(street.place_name()))
	_entities.add_child(vehicles)
	_entities.add_child(bench)
	# warm up all 17 vehicle & special workbench meshes once at boot so mid-run spawns never stall
	for k: Vehicles.Kind in Vehicles.Kind.values():
		PatchFactory.vehicle(k)
		if Vehicles.is_special(k):
			PatchFactory.special_bench(k)
	shop.arrived.connect(_on_arrived)
	shop.bolt_removed.connect(_on_bolt_removed)
	shop.patched.connect(_on_patched)
	shop.pumped.connect(_on_pumped)
	shop.special_acted.connect(_on_special_acted)
	shop.simon_ping.connect(_on_simon_ping)
	shop.exploded.connect(_on_exploded)
	shop.mistook.connect(_on_mistook)
	shop.finished.connect(_on_finished)
	shop.stormed_off.connect(_on_stormed_off)
	shop.star_restored.connect(_on_star_restored)
	pad.wrench.tapped.connect(_on_wrench_tap)
	pad.patch.tapped.connect(_on_patch_tap)
	pad.pump.tapped.connect(_on_pump_tap)
	_camera.position = CAM_BASE
	_camera.rotation = Vector3(CAM_PITCH, 0.0, 0.0)
	_begin(DEMO_CAP)
	_set_state(State.MENU)


func _process(delta: float) -> void:
	_trauma = maxf(_trauma - minf(delta, MAX_DELTA) * 2.6, 0.0)
	var shake := _trauma * _trauma * 0.25
	_camera.h_offset = randf_range(-shake, shake)
	var bob := sin(street.distance * 1.1) * 0.04 * minf(street.speed / 8.0, 1.0)
	_camera.v_offset = randf_range(-shake, shake) + bob


func _physics_process(delta: float) -> void:
	delta = minf(delta, MAX_DELTA)
	if state == State.MENU:
		_bot.think(shop, delta)
		if _bot.wrench_tap:
			shop.press_wrench()
		if _bot.patch_tap:
			shop.press_patch()
		if _bot.pump_tap:
			shop.pump_down()
			shop.pump_up()
		elif _bot.pump_hold and not _was_pumping:
			shop.pump_down()
		elif not _bot.pump_hold and _was_pumping:
			shop.pump_up()
		_was_pumping = _bot.pump_hold
		if shop.stars <= 1:
			shop.stars = shop.max_stars
		_run(delta)
	elif is_simulating():
		_ease_in_left = maxf(_ease_in_left - delta, 0.0)
		step(delta * lerpf(1.0, EASE_IN_FROM, _ease_in_left / EASE_IN_TIME))


func step(delta: float) -> void:
	elapsed += delta
	var held := pad.pump.is_held
	if held and not _was_pumping:
		shop.pump_down()
		_was_pumping = true
	elif not held and _was_pumping:
		shop.pump_up()
		_was_pumping = false
	_run(delta)


func is_simulating() -> bool:
	return state == State.PLAYING and not paused


func score() -> int:
	return points


func advice() -> String:
	if state != State.PLAYING or phase == Phase.DRIVING or phase == Phase.LOST or shop.active() == null:
		return ""
	if shop.overpressure_left > 0.0:
		return Loc.t(&"patch_overrevved" if shop.is_special_stage() else &"patch_overpumped")
	if shop.is_special_stage():
		match shop.special_action:
			Vehicles.Action.TAP_LEFT:
				return Loc.t(&"patch_tap_wrench")
			Vehicles.Action.TAP_MID:
				return Loc.t(&"patch_tap_patch")
			Vehicles.Action.TIMING:
				return Loc.t(&"patch_timing_now" if shop.is_timing_in_green() else &"patch_timing_wait")
			Vehicles.Action.ALTERNATE:
				return Loc.t(&"patch_tap_wrench" if shop.special_expect == 0 else &"patch_tap_pump")
			Vehicles.Action.HOLD_ZONE:
				return Loc.t(&"patch_release_pump" if shop.is_hold_in_green() else &"patch_hold_pump")
			Vehicles.Action.FILL:
				return Loc.t(&"patch_hold_pump")
			Vehicles.Action.SIMON:
				if shop.simon_demo_left > 0.0:
					return Loc.t(&"patch_watch_lights")
				return Loc.t(&"patch_repeat_code") % (shop.special_done + 1)
		return ""
	match shop.stage:
		TireShop.Stage.BOLTS:
			return Loc.t(&"patch_tap_wrench")
		TireShop.Stage.PATCH:
			return Loc.t(&"patch_timing_now" if shop.is_timing_in_green() else &"patch_timing_wait")
		TireShop.Stage.PUMP:
			return Loc.t(&"patch_release_pump" if shop.is_hold_in_green() else &"patch_hold_pump")
	return ""


func advice_tone() -> StringName:
	if state != State.PLAYING or phase == Phase.DRIVING or phase == Phase.LOST or shop.active() == null:
		return &"amber"
	if shop.overpressure_left > 0.0:
		return &"red"
	if shop.is_timing_in_green() or shop.is_hold_in_green():
		return &"green"
	if shop.is_special_stage() and shop.special_action == Vehicles.Action.SIMON:
		return &"cyan"
	return &"amber"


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
	_was_pumping = false
	audio.play(&"upgrade")
	vfx.reset()
	shop.apply_difficulty(difficulty)
	_begin(0)
	_set_state(State.PLAYING)
	announced.emit(street.place_name())


func set_paused(value: bool) -> void:
	if paused == value or (value and not is_simulating()):
		return
	paused = value
	pad.reset()
	_was_pumping = false
	shop.cancel_pump()
	audio.stop_loops()
	vfx.set_frozen(value)
	street.set_frozen(value)
	if not value:
		_ease_in_left = EASE_IN_TIME
	pause_changed.emit(value)


func _begin(cap: int) -> void:
	points = 0
	here = 0
	places = 0
	elapsed = 0.0
	is_new_best = false
	phase = Phase.WORKING
	_was_pumping = false
	_lost_left = 0.0
	_hurt = 0.0
	_trauma = 0.0
	_ease_in_left = 0.0
	_bot.reset()
	shop.reset(cap)
	vehicles.reset()
	pad.set_stage(-1)


func _run(delta: float) -> void:
	street.step(delta)
	match phase:
		Phase.WORKING:
			shop.step(delta)
			if shop.stars <= 0 and state == State.PLAYING:
				_lose()
			elif here >= VEHICLES_PER_PLACE:
				shop.is_open = false
				phase = Phase.PACKING
		Phase.PACKING:
			shop.step(delta)
			if shop.stars <= 0 and state == State.PLAYING:
				_lose()
			elif shop.is_empty():
				phase = Phase.DRIVING
				street.travel()
				_sound(&"bell", 0.9)
		Phase.DRIVING:
			if street.is_parked():
				here = 0
				places += 1
				shop.is_open = true
				phase = Phase.WORKING
		Phase.LOST:
			shop.step(delta)
			_lost_left -= delta
			if _lost_left <= 0.0:
				_finish()

	vehicles.show_shop(shop, delta)
	bench.show_shop(shop, delta)
	if state == State.PLAYING and (phase == Phase.WORKING or phase == Phase.PACKING):
		pad.set_lights(shop.pad_lights())
		_sync_pad_guide()
	else:
		pad.set_stage(-1)
	_hurt = maxf(_hurt - delta * 2.4, 0.0)
	console.set_hurt(_hurt if state == State.PLAYING else 0.0)


func _sync_pad_guide() -> void:
	if shop.active() == null or shop.stage == TireShop.Stage.NONE:
		pad.clear_guide()
		return
	if shop.overpressure_left > 0.0:
		pad.set_guide(TirePad.Cue.WAIT_COOLDOWN, [2], Loc.t(&"patch_tag_wait"), false)
		return
	if shop.is_special_stage():
		match shop.special_action:
			Vehicles.Action.TAP_LEFT:
				pad.set_guide(TirePad.Cue.PRESS, [0], Loc.t(&"patch_tag_tap"), false)
			Vehicles.Action.TAP_MID:
				pad.set_guide(TirePad.Cue.PRESS, [1], Loc.t(&"patch_tag_tap"), false)
			Vehicles.Action.TIMING:
				var in_g := shop.is_timing_in_green()
				pad.set_guide(TirePad.Cue.TIMING_NOW if in_g else TirePad.Cue.TIMING_WAIT,
						[1], Loc.t(&"patch_tag_now" if in_g else &"patch_tag_green"), false)
			Vehicles.Action.ALTERNATE:
				var col := 0 if shop.special_expect == 0 else 2
				pad.set_guide(TirePad.Cue.PRESS, [col], Loc.t(&"patch_tag_tap"), false)
			Vehicles.Action.HOLD_ZONE:
				var rel := shop.is_hold_in_green()
				pad.set_guide(TirePad.Cue.RELEASE if rel else TirePad.Cue.HOLD,
						[2], Loc.t(&"patch_tag_release" if rel else &"patch_tag_hold"), false)
			Vehicles.Action.FILL:
				pad.set_guide(TirePad.Cue.HOLD, [2], Loc.t(&"patch_tag_hold"), false)
			Vehicles.Action.SIMON:
				if shop.simon_demo_left > 0.0:
					if shop.simon_show >= 0 and shop.simon_show < 3:
						var step_tag := "%s %d" % [Loc.t(&"patch_tag_watch"), shop.simon_step + 1] if shop.simon_step >= 0 else Loc.t(&"patch_tag_watch")
						pad.set_guide(TirePad.Cue.SIMON_WATCH, [shop.simon_show], step_tag, true)
					else:
						pad.set_guide(TirePad.Cue.SIMON_WATCH, [], "", true)
				else:
					pad.set_guide(TirePad.Cue.SIMON_INPUT, [0, 1, 2], Loc.t(&"patch_tag_code"), true)
		return
	match shop.stage:
		TireShop.Stage.BOLTS:
			pad.set_guide(TirePad.Cue.PRESS, [0], Loc.t(&"patch_tag_tap"), false)
		TireShop.Stage.PATCH:
			var in_g := shop.is_timing_in_green()
			pad.set_guide(TirePad.Cue.TIMING_NOW if in_g else TirePad.Cue.TIMING_WAIT,
					[1], Loc.t(&"patch_tag_now" if in_g else &"patch_tag_green"), false)
		TireShop.Stage.PUMP:
			var rel := shop.is_hold_in_green()
			pad.set_guide(TirePad.Cue.RELEASE if rel else TirePad.Cue.HOLD,
					[2], Loc.t(&"patch_tag_release" if rel else &"patch_tag_hold"), false)
		_:
			pad.clear_guide()


func _on_wrench_tap() -> void:
	if is_simulating() and (phase == Phase.WORKING or phase == Phase.PACKING):
		_last_btn = 0
		shop.press_wrench()


func _on_patch_tap() -> void:
	if is_simulating() and (phase == Phase.WORKING or phase == Phase.PACKING):
		_last_btn = 1
		shop.press_patch()


func _on_pump_tap() -> void:
	if is_simulating() and (phase == Phase.WORKING or phase == Phase.PACKING):
		_last_btn = 2
		shop.pump_down()
		_was_pumping = true


func _on_arrived(c: TireShop.Customer) -> void:
	if state != State.PLAYING or not Vehicles.is_special(c.kind):
		return
	var spec: Dictionary = Vehicles.SPECS[c.kind]
	_sound(spec.arrive_sfx, 1.0)
	var banner_txt := String(spec.banner)
	if banner_txt != "":
		noted.emit(banner_txt)


func _on_bolt_removed(done: int, _total: int, is_double: bool) -> void:
	bench.kick_wrench()
	vfx.spark(WorkbenchView.BENCH_POS + WorkbenchView.WHEEL_POS + Vector3(0.0, 0.35, 0.0), PatchFactory.BRASS, 0.9)
	_sound(&"clank", 0.92 + done * 0.09)
	if is_double:
		_sound(&"link", 1.15)
		if state == State.PLAYING:
			noted.emit("DOUBLE BOLT!")


func _on_patched(is_perfect: bool) -> void:
	bench.kick_clamp()
	var at := WorkbenchView.BENCH_POS + WorkbenchView.WHEEL_POS + Vector3(0.0, 0.36, 0.3)
	if is_perfect:
		vfx.spark(at, PatchFactory.BRASS, 1.3)
		_sound(&"ship", 1.12)
		if state == State.PLAYING:
			noted.emit("PERFECT! +AIR")
	else:
		vfx.spark(at, Color("63d672"), 1.0)
		_sound(&"catch", 1.0)


func _on_pumped(ratio: float) -> void:
	bench.kick_pump()
	_sound(&"pump", 0.85 + ratio * 0.5)


func _on_special_acted(verb: String, stage_done: bool, is_perfect: bool) -> void:
	bench.kick_special()
	var at := WorkbenchView.BENCH_POS + WorkbenchView.WHEEL_POS + Vector3(0.0, 0.42, 0.0)
	if stage_done:
		vfx.spark(at, PatchFactory.BRASS if is_perfect else Color("63d672"), 1.25)
		_sound(&"ship" if is_perfect else &"link", 1.1 if is_perfect else 1.0)
		if state == State.PLAYING and verb != "":
			noted.emit(verb)
	else:
		vfx.spark(at, PatchFactory.BRASS, 0.85)
		_sound(&"clank", 0.98 + shop.special_done * 0.08)


func _on_simon_ping(button_index: int) -> void:
	var pitches := [0.85, 1.08, 1.32]
	_sound(&"ring", pitches[clampi(button_index, 0, 2)])


func _on_exploded() -> void:
	bench.kick_error()
	vfx.burst(WorkbenchView.BENCH_POS + WorkbenchView.WHEEL_POS + Vector3(0.0, 0.35, 0.0), PatchFactory.RED, 1.35)
	if state != State.PLAYING:
		return
	_trauma = 1.0
	_hurt = 0.85
	_sound(&"explosion")
	_sound(&"hiss")
	noted.emit("TOO MUCH GAS!" if shop.is_special_stage() else "BOOM! TOO MUCH AIR")


func _on_mistook(reason: StringName) -> void:
	bench.kick_error()
	if state != State.PLAYING:
		return
	_trauma = maxf(_trauma, 0.45)
	_sound(&"clatter", 1.15)
	if reason == &"wrong_tool":
		pad.flash_wrong(_last_btn)
		match shop.expected_button():
			0:
				noted.emit(Loc.t(&"patch_use_wrench"))
			1:
				noted.emit(Loc.t(&"patch_use_patch"))
			2:
				noted.emit(Loc.t(&"patch_use_pump"))


func _on_finished(c: TireShop.Customer, gained: int, is_perfect: bool, speed_tip: bool) -> void:
	here += 1
	points += gained
	vfx.spark(vehicles.world_head(c), PatchFactory.BRASS, 1.35)
	var spec: Dictionary = Vehicles.SPECS[c.kind]
	if Vehicles.is_special(c.kind):
		_sound(spec.depart_sfx, 1.05)
	else:
		_sound(&"ding", 1.05 if is_perfect else 0.96)
	if state != State.PLAYING:
		return
	if speed_tip:
		noted.emit("SPEED TIP +%d" % gained)
	elif is_perfect:
		noted.emit("PERFECT +%d" % gained)
	else:
		noted.emit("+%d" % gained)


func _on_stormed_off(c: TireShop.Customer) -> void:
	vfx.burst(vehicles.world_head(c), UiStyle.RED, 1.1)
	if state != State.PLAYING:
		return
	_trauma = 0.9
	_hurt = 1.0
	_sound(&"toot", 0.78)
	_sound(&"hurt")
	noted.emit("CUSTOMER LEFT!")


func _on_star_restored() -> void:
	_sound(&"upgrade", 1.15)
	if state == State.PLAYING:
		noted.emit("STAR +1")


func _lose() -> void:
	phase = Phase.LOST
	shop.is_open = false
	shop.cancel_pump()
	_lost_left = LOST_TIME
	audio.stop_loops()
	_sound(&"game_over")


func _finish() -> void:
	audio.stop_loops()
	is_new_best = console.save.record(id, score())
	_set_state(State.OVER)


func _sound(sound: StringName, pitch := 1.0) -> void:
	if state == State.PLAYING:
		audio.play(sound, pitch)


func _set_state(next: State) -> void:
	state = next
	state_changed.emit(next)
