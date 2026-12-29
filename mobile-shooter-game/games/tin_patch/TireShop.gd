class_name TireShop
extends RefCounted

# pure simulation of the roadside tire repair shop: 3-slot queue, 3-stage tire repair for regular
# vehicles + 2-stage quirky special fixes for 10 absurd visitors, patience, stars & streaks

signal arrived(customer: Customer)
signal stage_changed(stage: Stage)
signal bolt_removed(done: int, total: int, is_double: bool)
signal patched(is_perfect: bool)
signal pumped(psi_ratio: float)
signal special_acted(verb: String, stage_done: bool, is_perfect: bool)
signal simon_ping(button_index: int)
signal exploded
signal mistook(reason: StringName)
signal finished(customer: Customer, gained: int, is_perfect: bool, speed_tip: bool)
signal stormed_off(customer: Customer)
signal star_restored

enum Stage { NONE, BOLTS, PATCH, PUMP, SPECIAL_1, SPECIAL_2 }
enum Mood { WAITING, WORKING, HAPPY, ANGRY }

const SLOTS := 3
const MAX_STARS := 3
const COMEBACK := 12
const STREAK_BONUS := 0.1
const STREAK_MAX := 15
const DOUBLE_BOLT_STREAK := 4
const DOUBLE_BOLT_CHANCE := 0.25

const LOCK_TIME := 0.45
const FREEZE_TIME := 0.90
const BASE_GREEN_HALF := 0.165
const GOLD_RATIO := 0.26

const MAX_PSI := 50.0
const BASE_PUMP_MIN := 29.0
const BASE_PUMP_MAX := 37.0
const PUMP_RATE := 28.0
const TAP_BURST_PSI := 4.8
const HOLD_DELAY := 0.15
const PUMP_TICK := 0.11
const OVERPRESSURE_TOL := 1.6
const EXPLODE_PENALTY := 2.0
const PERFECT_PREFILL_PSI := 12.5

# mistake patience penalties applied to every vehicle (VIP stacks extra on top)
const WRONG_TOOL_PENALTY := 1.4
const PATCH_MISS_PENALTY := 2.2
const EXPLODE_WAIT_PENALTY := 3.6

# special fill / throttle constants (normalized 0..1)
const FILL_TAP_GAIN := 0.22
const FILL_HOLD_RATE := 0.62
const HOLD_ZONE_TAP := 0.10
const HOLD_ZONE_RATE := 0.56
const HOLD_ZONE_MIN := 0.60
const HOLD_ZONE_MAX := 0.84
const HOLD_ZONE_TOL := 0.04
const SIMON_STEP_TIME := 0.34
const SIMON_GAP_TIME := 0.07

# waiting vehicles lose patience slower than the one currently on the jack
const QUEUE_DRAIN := 0.72
const SERVICE_BONUS := 0.08

var customers: Array[Customer] = [null, null, null]
var leaving: Array[Customer] = []
var stage := Stage.NONE
var stars := MAX_STARS
var max_stars := MAX_STARS
var fixed := 0
var seen := 0
var lost := 0
var streak := 0
var best_streak := 0
var clean_run := 0
var is_open := true

# stage 1 state
var bolts_total := 0
var bolts_done := 0
var lock_left := 0.0

# stage 2 / timing state
var cursor := 0.15
var cursor_dir := 1.0
var sweep_speed := 0.9
var green_half := BASE_GREEN_HALF
var gold_half := BASE_GREEN_HALF * GOLD_RATIO
var freeze_left := 0.0
var got_perfect := false

# stage 3 / pump state
var psi := 0.0
var zone_min := BASE_PUMP_MIN
var zone_max := BASE_PUMP_MAX
var is_pumping := false
var overpressure_left := 0.0

# special 2-stage state
var special_action := Vehicles.Action.NONE
var special_done := 0
var special_target := 0
var special_expect := 0
var special_fill := 0.0
var special_zone_min := HOLD_ZONE_MIN
var special_zone_max := HOLD_ZONE_MAX
var special_label := ""
var special_verb := ""
var simon_seq: Array[int] = []
var simon_show := -1
var simon_step := -1
var simon_demo_left := 0.0

# difficulty scales
var patience_scale := 1.0
var sweep_scale := 1.0
var zone_scale := 1.0
var spawn_scale := 1.0

var _spawn_left := 0.5
var _hold_elapsed := 0.0
var _tick_left := 0.0
var _seen_cap := 0
var _simon_last_step := -1


class Customer:
	var kind: Vehicles.Kind
	var slot := 0
	var mood := Mood.WAITING
	var patience := 1.0
	var wait := 16.0
	var since := 0.0
	var served_perfect := false
	var id := 0

	func _init(which: Vehicles.Kind, place: int, patience_sec: float, number: int) -> void:
		kind = which
		slot = place
		wait = patience_sec
		id = number


func apply_difficulty(level: Difficulty.Level) -> void:
	max_stars = int(Difficulty.pick(level, 4, MAX_STARS, 2))
	patience_scale = float(Difficulty.pick(level, 1.05, 0.82, 0.65))
	sweep_scale = float(Difficulty.pick(level, 0.90, 1.10, 1.28))
	zone_scale = float(Difficulty.pick(level, 1.15, 0.90, 0.74))
	spawn_scale = float(Difficulty.pick(level, 1.12, 0.94, 0.78))


func reset(cap := 0) -> void:
	customers = [null, null, null]
	leaving.clear()
	stage = Stage.NONE
	stars = max_stars
	fixed = 0
	seen = 0
	lost = 0
	streak = 0
	best_streak = 0
	clean_run = 0
	is_open = true
	bolts_total = 0
	bolts_done = 0
	lock_left = 0.0
	cursor = 0.15
	cursor_dir = 1.0
	freeze_left = 0.0
	got_perfect = false
	psi = 0.0
	is_pumping = false
	overpressure_left = 0.0
	special_action = Vehicles.Action.NONE
	special_done = 0
	special_target = 0
	special_expect = 0
	special_fill = 0.0
	special_label = ""
	special_verb = ""
	simon_seq.clear()
	simon_show = -1
	simon_step = -1
	simon_demo_left = 0.0
	_simon_last_step = -1
	_spawn_left = 0.45
	_hold_elapsed = 0.0
	_tick_left = 0.0
	_seen_cap = cap


func active() -> Customer:
	return customers[0]


func is_special_stage() -> bool:
	return stage == Stage.SPECIAL_1 or stage == Stage.SPECIAL_2


func is_empty() -> bool:
	return customers.all(func(c: Customer) -> bool: return c == null) and leaving.is_empty()


func worth() -> float:
	return 1.0 + mini(streak, STREAK_MAX) * STREAK_BONUS


func psi_ratio() -> float:
	return clampf(psi / MAX_PSI, 0.0, 1.0)


func is_timing_in_green() -> bool:
	if freeze_left > 0.0:
		return false
	if stage == Stage.PATCH or (is_special_stage() and special_action == Vehicles.Action.TIMING):
		return absf(cursor - 0.5) <= green_half
	return false


func is_hold_in_green() -> bool:
	if overpressure_left > 0.0:
		return false
	if stage == Stage.PUMP:
		return psi >= zone_min and psi <= zone_max + OVERPRESSURE_TOL
	if is_special_stage() and special_action == Vehicles.Action.HOLD_ZONE:
		return special_fill >= special_zone_min and special_fill <= special_zone_max + HOLD_ZONE_TOL
	return false


# returns the single expected button index (0=WRENCH, 1=PATCH, 2=PUMP), or -1 if multi/none
func expected_button() -> int:
	if active() == null or stage == Stage.NONE:
		return -1
	match stage:
		Stage.BOLTS:
			return 0
		Stage.PATCH:
			return 1
		Stage.PUMP:
			return 2
		Stage.SPECIAL_1, Stage.SPECIAL_2:
			match special_action:
				Vehicles.Action.TAP_LEFT:
					return 0
				Vehicles.Action.TAP_MID, Vehicles.Action.TIMING:
					return 1
				Vehicles.Action.ALTERNATE:
					return special_expect
				Vehicles.Action.HOLD_ZONE, Vehicles.Action.FILL:
					return 2
				Vehicles.Action.SIMON:
					return simon_show if simon_demo_left > 0.0 else -1
	return -1


# returns the desired TirePad LED state array [left, mid, right]
func pad_lights() -> Array[int]:
	if active() == null or stage == Stage.NONE:
		return [0, 0, 0]
	match stage:
		Stage.BOLTS:
			return [1, 0, 0]
		Stage.PATCH:
			return [2, 1, 0]
		Stage.PUMP:
			return [2, 2, 1]
		Stage.SPECIAL_1, Stage.SPECIAL_2:
			match special_action:
				Vehicles.Action.TAP_LEFT:
					return [1, 0, 0]
				Vehicles.Action.TAP_MID, Vehicles.Action.TIMING:
					return [0, 1, 0]
				Vehicles.Action.ALTERNATE:
					return [1, 0, 0] if special_expect == 0 else [0, 0, 1]
				Vehicles.Action.HOLD_ZONE, Vehicles.Action.FILL:
					return [0, 0, 1]
				Vehicles.Action.SIMON:
					var out: Array[int] = [0, 0, 0]
					if simon_demo_left > 0.0:
						if simon_show >= 0 and simon_show < 3:
							out[simon_show] = 1
					else:
						# keep buttons ready (lit softly via active pulse on expected next if player stalled? no, all 3 ready!)
						out = [1, 1, 1]
					return out
	return [0, 0, 0]


func spawn_interval() -> float:
	var n := mini(seen, _seen_cap) if _seen_cap > 0 else seen
	return maxf(4.6 - n * 0.08, 1.9) * spawn_scale


func patience_for(kind: Vehicles.Kind) -> float:
	var n := mini(seen, _seen_cap) if _seen_cap > 0 else seen
	var base: float = Vehicles.SPECS[kind].patience
	return maxf(base * patience_scale / (1.0 + n * 0.017), 4.5)


func sweep_for(kind: Vehicles.Kind) -> float:
	var n := mini(seen, _seen_cap) if _seen_cap > 0 else seen
	var base: float = Vehicles.SPECS[kind].sweep
	return base * sweep_scale * (1.0 + n * 0.016)


func step(delta: float) -> void:
	for i in range(leaving.size() - 1, -1, -1):
		leaving[i].since += delta
		if leaving[i].since > 1.35:
			leaving.remove_at(i)

	if is_open:
		_spawn_left -= delta
		if _spawn_left <= 0.0 and _open_slot() >= 0:
			_spawn_next()
			_spawn_left = spawn_interval() * randf_range(0.85, 1.15)
		elif active() == null and _open_slot() == 0:
			_spawn_left = minf(_spawn_left, 0.4)

	var expired: Array[int] = []
	for i in SLOTS:
		var c := customers[i]
		if c == null:
			continue
		c.since += delta
		var drain := 1.0 if i == 0 else QUEUE_DRAIN
		c.patience = maxf(c.patience - delta * drain / maxf(c.wait, 1.0), 0.0)
		if c.patience <= 0.0:
			expired.append(i)
	for i in range(expired.size() - 1, -1, -1):
		_lose_customer(expired[i])

	match stage:
		Stage.BOLTS:
			lock_left = maxf(lock_left - delta, 0.0)
		Stage.PATCH:
			_step_timing(delta)
		Stage.PUMP:
			_step_pump(delta)
		Stage.SPECIAL_1, Stage.SPECIAL_2:
			_step_special(delta)


func seat(kind: Vehicles.Kind, slot := -1) -> Customer:
	var target := slot if slot >= 0 and slot < SLOTS and customers[slot] == null else _open_slot()
	if target < 0:
		return null
	seen += 1
	var c := Customer.new(kind, target, patience_for(kind), seen)
	customers[target] = c
	arrived.emit(c)
	if target == 0 and stage == Stage.NONE:
		_begin_service(c)
	return c


func press_wrench() -> void:
	if active() == null or stage == Stage.NONE:
		return
	if is_special_stage():
		_special_button_down(0)
		return
	if stage != Stage.BOLTS:
		_wrong_tool()
		return
	if lock_left > 0.0:
		return
	var step_count := 1
	var is_double := false
	if bolts_done + 1 < bolts_total and streak >= DOUBLE_BOLT_STREAK and randf() < DOUBLE_BOLT_CHANCE:
		step_count = 2
		is_double = true
	bolts_done = mini(bolts_done + step_count, bolts_total)
	bolt_removed.emit(bolts_done, bolts_total, is_double)
	if bolts_done >= bolts_total:
		_enter_patch()


func press_patch() -> void:
	if active() == null or stage == Stage.NONE:
		return
	if is_special_stage():
		_special_button_down(1)
		return
	if stage != Stage.PATCH:
		_wrong_tool()
		return
	if freeze_left > 0.0:
		return
	var dist := absf(cursor - 0.5)
	if dist <= gold_half:
		got_perfect = true
		patched.emit(true)
		_enter_pump(true)
	elif dist <= green_half:
		got_perfect = false
		patched.emit(false)
		_enter_pump(false)
	else:
		freeze_left = FREEZE_TIME
		_apply_mistake_penalty(PATCH_MISS_PENALTY)
		mistook.emit(&"patch_miss")


func pump_down() -> void:
	if active() == null or stage == Stage.NONE:
		return
	if is_special_stage():
		_special_button_down(2)
		return
	if stage != Stage.PUMP:
		_wrong_tool()
		return
	if overpressure_left > 0.0:
		return
	is_pumping = true
	_hold_elapsed = 0.0
	_tick_left = PUMP_TICK
	psi += TAP_BURST_PSI
	pumped.emit(psi_ratio())
	if psi > zone_max + OVERPRESSURE_TOL:
		psi = MAX_PSI
		_explode()


func pump_up() -> void:
	if not is_pumping:
		return
	is_pumping = false
	_hold_elapsed = 0.0
	if is_special_stage():
		if special_action == Vehicles.Action.HOLD_ZONE and overpressure_left <= 0.0:
			if special_fill >= special_zone_min and special_fill <= special_zone_max + HOLD_ZONE_TOL:
				var center := (special_zone_min + special_zone_max) * 0.5
				var is_perf := absf(special_fill - center) <= (special_zone_max - special_zone_min) * 0.25
				if is_perf:
					got_perfect = true
				_finish_special_stage(is_perf)
			elif special_fill > special_zone_max + HOLD_ZONE_TOL:
				special_fill = 1.0
				_explode()
		return
	if stage != Stage.PUMP or overpressure_left > 0.0:
		return
	if psi >= zone_min and psi <= zone_max + OVERPRESSURE_TOL:
		_complete_active()
	elif psi > zone_max + OVERPRESSURE_TOL:
		psi = MAX_PSI
		_explode()


func cancel_pump() -> void:
	is_pumping = false
	_hold_elapsed = 0.0


func _step_timing(delta: float) -> void:
	if freeze_left > 0.0:
		freeze_left = maxf(freeze_left - delta, 0.0)
	else:
		cursor += cursor_dir * sweep_speed * delta
		if cursor >= 1.0:
			cursor = 1.0 - (cursor - 1.0)
			cursor_dir = -1.0
		elif cursor <= 0.0:
			cursor = -cursor
			cursor_dir = 1.0


func _step_pump(delta: float) -> void:
	if overpressure_left > 0.0:
		overpressure_left = maxf(overpressure_left - delta, 0.0)
		if overpressure_left <= 0.0:
			psi = 0.0
	elif is_pumping:
		_hold_elapsed += delta
		if _hold_elapsed >= HOLD_DELAY:
			psi += PUMP_RATE * delta
			_tick_left -= delta
			if _tick_left <= 0.0:
				_tick_left = PUMP_TICK
				pumped.emit(psi_ratio())
			if psi > zone_max + OVERPRESSURE_TOL:
				psi = MAX_PSI
				_explode()


func _step_special(delta: float) -> void:
	lock_left = maxf(lock_left - delta, 0.0)
	match special_action:
		Vehicles.Action.TIMING:
			_step_timing(delta)
		Vehicles.Action.HOLD_ZONE:
			if overpressure_left > 0.0:
				overpressure_left = maxf(overpressure_left - delta, 0.0)
				if overpressure_left <= 0.0:
					special_fill = 0.0
			elif is_pumping:
				_hold_elapsed += delta
				if _hold_elapsed >= HOLD_DELAY:
					special_fill += HOLD_ZONE_RATE * delta
					_tick_left -= delta
					if _tick_left <= 0.0:
						_tick_left = PUMP_TICK
						pumped.emit(clampf(special_fill, 0.0, 1.0))
					if special_fill > special_zone_max + HOLD_ZONE_TOL:
						special_fill = 1.0
						_explode()
		Vehicles.Action.FILL:
			if is_pumping:
				_hold_elapsed += delta
				if _hold_elapsed >= HOLD_DELAY:
					special_fill = minf(special_fill + FILL_HOLD_RATE * delta, 1.0)
					_tick_left -= delta
					if _tick_left <= 0.0:
						_tick_left = PUMP_TICK
						pumped.emit(special_fill)
					if special_fill >= 1.0:
						is_pumping = false
						_finish_special_stage(false)
		Vehicles.Action.SIMON:
			if simon_demo_left > 0.0:
				var total := SIMON_STEP_TIME * simon_seq.size()
				simon_demo_left = maxf(simon_demo_left - delta, 0.0)
				if simon_demo_left <= 0.0:
					simon_show = -1
					simon_step = -1
					_simon_last_step = -1
				else:
					var elapsed := total - simon_demo_left
					var idx := clampi(int(floorf(elapsed / SIMON_STEP_TIME)), 0, simon_seq.size() - 1)
					var within := fmod(elapsed, SIMON_STEP_TIME)
					if within > SIMON_STEP_TIME - SIMON_GAP_TIME:
						simon_show = -1
						simon_step = -1
					else:
						simon_show = simon_seq[idx]
						simon_step = idx
						if idx != _simon_last_step:
							_simon_last_step = idx
							simon_ping.emit(simon_show)


func _special_button_down(btn: int) -> void:
	if lock_left > 0.0:
		return
	match special_action:
		Vehicles.Action.TAP_LEFT:
			if btn != 0:
				_wrong_tool()
				return
			_advance_special_count()
		Vehicles.Action.TAP_MID:
			if btn != 1:
				_wrong_tool()
				return
			_advance_special_count()
		Vehicles.Action.TIMING:
			if btn != 1:
				_wrong_tool()
				return
			if freeze_left > 0.0:
				return
			var dist := absf(cursor - 0.5)
			if dist <= gold_half:
				got_perfect = true
				_finish_special_stage(true)
			elif dist <= green_half:
				_finish_special_stage(false)
			else:
				freeze_left = FREEZE_TIME
				_apply_mistake_penalty(PATCH_MISS_PENALTY)
				mistook.emit(&"patch_miss")
		Vehicles.Action.ALTERNATE:
			if btn != special_expect:
				_wrong_tool()
				return
			special_expect = 2 if special_expect == 0 else 0
			_advance_special_count()
		Vehicles.Action.HOLD_ZONE:
			if btn != 2:
				_wrong_tool()
				return
			if overpressure_left > 0.0:
				return
			is_pumping = true
			_hold_elapsed = 0.0
			_tick_left = PUMP_TICK
			special_fill += HOLD_ZONE_TAP
			pumped.emit(clampf(special_fill, 0.0, 1.0))
			if special_fill > special_zone_max + HOLD_ZONE_TOL:
				special_fill = 1.0
				_explode()
		Vehicles.Action.FILL:
			if btn != 2:
				_wrong_tool()
				return
			is_pumping = true
			_hold_elapsed = 0.0
			_tick_left = PUMP_TICK
			special_fill = minf(special_fill + FILL_TAP_GAIN, 1.0)
			pumped.emit(special_fill)
			if special_fill >= 1.0:
				is_pumping = false
				_finish_special_stage(false)
		Vehicles.Action.SIMON:
			if simon_demo_left > 0.0:
				return
			if btn == simon_seq[special_done]:
				special_done += 1
				simon_ping.emit(btn)
				if special_done >= simon_seq.size():
					_finish_special_stage(true)
				else:
					special_expect = simon_seq[special_done]
					special_acted.emit("", false, false)
			else:
				# buzz & replay the 3-step code cleanly so the player can retry
				special_done = 0
				special_expect = simon_seq[0]
				_start_simon_demo()
				_apply_mistake_penalty(WRONG_TOOL_PENALTY)
				mistook.emit(&"wrong_tool")


func _advance_special_count() -> void:
	var step_count := 1
	if special_done + 1 < special_target and streak >= DOUBLE_BOLT_STREAK and randf() < DOUBLE_BOLT_CHANCE:
		step_count = 2
	special_done = mini(special_done + step_count, special_target)
	if special_done >= special_target:
		_finish_special_stage(false)
	else:
		special_acted.emit("", false, false)


func _finish_special_stage(is_perfect: bool) -> void:
	var verb := special_verb
	special_acted.emit(verb, true, is_perfect)
	if stage == Stage.SPECIAL_1:
		_enter_special(2)
	else:
		_complete_active()


func _spawn_next() -> void:
	seat(Vehicles.pick(seen))


func _open_slot() -> int:
	for i in SLOTS:
		if customers[i] == null:
			return i
	return -1


func _begin_service(c: Customer) -> void:
	c.mood = Mood.WORKING
	c.slot = 0
	got_perfect = false
	is_pumping = false
	overpressure_left = 0.0
	freeze_left = 0.0
	lock_left = 0.0
	if Vehicles.is_special(c.kind):
		_enter_special(1)
		return
	var spec: Dictionary = Vehicles.SPECS[c.kind]
	bolts_total = int(spec.bolts)
	bolts_done = 0
	if bolts_total > 0:
		_set_stage(Stage.BOLTS)
	else:
		_enter_patch()


func _enter_special(which: int) -> void:
	var c := active()
	if c == null:
		return
	var spec: Dictionary = Vehicles.SPECS[c.kind]
	var cfg: Dictionary = spec.stage_a if which == 1 else spec.stage_b
	special_action = int(cfg.action) as Vehicles.Action
	special_target = int(cfg.target)
	special_done = 0
	special_expect = 0
	special_fill = 0.0
	special_label = String(cfg.label)
	special_verb = String(cfg.verb)
	is_pumping = false
	_hold_elapsed = 0.0
	overpressure_left = 0.0
	freeze_left = 0.0
	lock_left = 0.0
	simon_seq.clear()
	simon_show = -1
	simon_step = -1
	simon_demo_left = 0.0
	_simon_last_step = -1

	match special_action:
		Vehicles.Action.TIMING:
			sweep_speed = sweep_for(c.kind)
			green_half = clampf(BASE_GREEN_HALF * zone_scale, 0.09, 0.30)
			gold_half = green_half * GOLD_RATIO
			cursor = 0.12
			cursor_dir = 1.0
		Vehicles.Action.HOLD_ZONE:
			var half_span := (HOLD_ZONE_MAX - HOLD_ZONE_MIN) * 0.5 * zone_scale
			var mid := (HOLD_ZONE_MIN + HOLD_ZONE_MAX) * 0.5
			special_zone_min = clampf(mid - half_span, 0.45, 0.68)
			special_zone_max = clampf(mid + half_span, 0.74, 0.92)
		Vehicles.Action.FILL:
			# gold timing on Stage 1 gives a head start on Stage 2 fill!
			special_fill = 0.28 if (which == 2 and got_perfect) else 0.0
		Vehicles.Action.SIMON:
			var count := maxi(special_target, 3)
			var last := -1
			for _i in count:
				var pick := randi() % 3
				if pick == last and randf() < 0.7:
					pick = (pick + 1 + randi() % 2) % 3
				simon_seq.append(pick)
				last = pick
			special_expect = simon_seq[0]
			_start_simon_demo()

	_set_stage(Stage.SPECIAL_1 if which == 1 else Stage.SPECIAL_2)


func _start_simon_demo() -> void:
	simon_demo_left = SIMON_STEP_TIME * simon_seq.size()
	simon_show = simon_seq[0] if not simon_seq.is_empty() else -1
	simon_step = 0 if simon_show >= 0 else -1
	_simon_last_step = 0
	if simon_show >= 0:
		simon_ping.emit(simon_show)


func _enter_patch() -> void:
	var c := active()
	if c == null:
		return
	sweep_speed = sweep_for(c.kind)
	green_half = clampf(BASE_GREEN_HALF * zone_scale, 0.09, 0.30)
	gold_half = green_half * GOLD_RATIO
	cursor = 0.12
	cursor_dir = 1.0
	freeze_left = 0.0
	_set_stage(Stage.PATCH)


func _enter_pump(prefill: bool) -> void:
	var c := active()
	if c == null:
		return
	var spec: Dictionary = Vehicles.SPECS[c.kind]
	var half_span := (BASE_PUMP_MAX - BASE_PUMP_MIN) * 0.5 * zone_scale * float(spec.pump_scale)
	var mid := (BASE_PUMP_MIN + BASE_PUMP_MAX) * 0.5
	zone_min = clampf(mid - half_span, 20.0, 31.0)
	zone_max = clampf(mid + half_span, 34.0, 44.0)
	psi = PERFECT_PREFILL_PSI if prefill else 0.0
	is_pumping = false
	_hold_elapsed = 0.0
	overpressure_left = 0.0
	_set_stage(Stage.PUMP)


func _complete_active() -> void:
	var c := active()
	if c == null:
		return
	var spec: Dictionary = Vehicles.SPECS[c.kind]
	var base_pts: float = float(spec.points)
	var speed_tip := bool(spec.ojol_tip) and c.patience > 0.5
	var total_mult := worth() * (1.5 if got_perfect else 1.0) * (1.35 if speed_tip else 1.0)
	var gained := roundi(base_pts * total_mult)
	fixed += 1
	streak += 1
	best_streak = maxi(best_streak, streak)
	clean_run += 1
	if clean_run >= COMEBACK:
		clean_run = 0
		if stars < max_stars:
			stars += 1
			star_restored.emit()
	c.mood = Mood.HAPPY
	c.served_perfect = got_perfect
	c.since = 0.0
	leaving.append(c)
	customers[0] = null
	special_action = Vehicles.Action.NONE
	_set_stage(Stage.NONE)
	finished.emit(c, gained, got_perfect, speed_tip)
	_advance_queue()


func _lose_customer(slot_idx: int) -> void:
	var c := customers[slot_idx]
	if c == null:
		return
	c.mood = Mood.ANGRY
	c.since = 0.0
	leaving.append(c)
	customers[slot_idx] = null
	stars = maxi(stars - 1, 0)
	lost += 1
	streak = 0
	clean_run = 0
	is_pumping = false
	if slot_idx == 0:
		special_action = Vehicles.Action.NONE
		_set_stage(Stage.NONE)
	stormed_off.emit(c)
	_advance_queue()


func _advance_queue() -> void:
	var compact: Array[Customer] = []
	for c in customers:
		if c != null:
			compact.append(c)
	customers = [null, null, null]
	for i in compact.size():
		customers[i] = compact[i]
		customers[i].slot = i
	if customers[0] != null and stage == Stage.NONE:
		customers[0].patience = minf(customers[0].patience + SERVICE_BONUS, 1.0)
		_begin_service(customers[0])


func _explode() -> void:
	is_pumping = false
	_hold_elapsed = 0.0
	overpressure_left = EXPLODE_PENALTY
	_apply_mistake_penalty(EXPLODE_WAIT_PENALTY)
	exploded.emit()


func _wrong_tool() -> void:
	if stage == Stage.BOLTS or is_special_stage():
		lock_left = maxf(lock_left, LOCK_TIME)
	elif stage == Stage.PATCH:
		freeze_left = maxf(freeze_left, LOCK_TIME)
	_apply_mistake_penalty(WRONG_TOOL_PENALTY)
	mistook.emit(&"wrong_tool")


func _apply_mistake_penalty(base_sec: float) -> void:
	var c := active()
	if c == null:
		return
	var extra: float = Vehicles.SPECS[c.kind].vip_penalty
	c.patience = maxf(c.patience - (base_sec + extra) / maxf(c.wait, 1.0), 0.0)


func _set_stage(next: Stage) -> void:
	if stage == next:
		return
	stage = next
	stage_changed.emit(next)
