class_name TireShop
extends RefCounted

# pure simulation of the roadside tire repair shop: 3-slot queue, 3 repair stages (bolts -> patch
# -> pump), patience, reputation stars, streaks and difficulty scaling, with zero nodes

signal arrived(customer: Customer)
signal stage_changed(stage: Stage)
signal bolt_removed(done: int, total: int, is_double: bool)
signal patched(is_perfect: bool)
signal pumped(psi_ratio: float)
signal exploded
signal mistook(reason: StringName)
signal finished(customer: Customer, gained: int, is_perfect: bool, speed_tip: bool)
signal stormed_off(customer: Customer)
signal star_restored

enum Stage { NONE, BOLTS, PATCH, PUMP }
enum Mood { WAITING, WORKING, HAPPY, ANGRY }

const SLOTS := 3
const MAX_STARS := 3
const COMEBACK := 8
const STREAK_BONUS := 0.1
const STREAK_MAX := 15
const DOUBLE_BOLT_STREAK := 4
const DOUBLE_BOLT_CHANCE := 0.25

const LOCK_TIME := 0.22
const FREEZE_TIME := 0.45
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
const EXPLODE_PENALTY := 1.25
const PERFECT_PREFILL_PSI := 12.5

# waiting vehicles lose patience slower than the one currently on the jack
const QUEUE_DRAIN := 0.65
const SERVICE_BONUS := 0.20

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

# stage 2 state
var cursor := 0.15
var cursor_dir := 1.0
var sweep_speed := 0.9
var green_half := BASE_GREEN_HALF
var gold_half := BASE_GREEN_HALF * GOLD_RATIO
var freeze_left := 0.0
var got_perfect := false

# stage 3 state
var psi := 0.0
var zone_min := BASE_PUMP_MIN
var zone_max := BASE_PUMP_MAX
var is_pumping := false
var overpressure_left := 0.0

# difficulty scales
var patience_scale := 1.0
var sweep_scale := 1.0
var zone_scale := 1.0
var spawn_scale := 1.0

var _spawn_left := 0.5
var _hold_elapsed := 0.0
var _tick_left := 0.0
var _seen_cap := 0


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
	patience_scale = float(Difficulty.pick(level, 1.28, 1.0, 0.80))
	sweep_scale = float(Difficulty.pick(level, 0.84, 1.0, 1.16))
	zone_scale = float(Difficulty.pick(level, 1.25, 1.0, 0.82))
	spawn_scale = float(Difficulty.pick(level, 1.20, 1.0, 0.84))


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
	_spawn_left = 0.45
	_hold_elapsed = 0.0
	_tick_left = 0.0
	_seen_cap = cap


func active() -> Customer:
	return customers[0]


func is_empty() -> bool:
	return customers.all(func(c: Customer) -> bool: return c == null) and leaving.is_empty()


func worth() -> float:
	return 1.0 + mini(streak, STREAK_MAX) * STREAK_BONUS


func psi_ratio() -> float:
	return clampf(psi / MAX_PSI, 0.0, 1.0)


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
	# fade out departing customers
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

	# tick patience on queued vehicles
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

	# advance active stage timers
	match stage:
		Stage.BOLTS:
			lock_left = maxf(lock_left - delta, 0.0)
		Stage.PATCH:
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
		Stage.PUMP:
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
		_apply_vip_penalty()
		mistook.emit(&"patch_miss")


func pump_down() -> void:
	if active() == null or stage == Stage.NONE:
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
	var spec: Dictionary = Vehicles.SPECS[c.kind]
	bolts_total = int(spec.bolts)
	bolts_done = 0
	if bolts_total > 0:
		_set_stage(Stage.BOLTS)
	else:
		_enter_patch()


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
		_set_stage(Stage.NONE)
	stormed_off.emit(c)
	_advance_queue()


func _advance_queue() -> void:
	# compact remaining vehicles forward towards slot 0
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
	_apply_vip_penalty()
	exploded.emit()


func _wrong_tool() -> void:
	if stage == Stage.BOLTS:
		lock_left = maxf(lock_left, LOCK_TIME)
	elif stage == Stage.PATCH:
		freeze_left = maxf(freeze_left, LOCK_TIME)
	_apply_vip_penalty()
	mistook.emit(&"wrong_tool")


func _apply_vip_penalty() -> void:
	var c := active()
	if c == null:
		return
	var extra: float = Vehicles.SPECS[c.kind].vip_penalty
	if extra > 0.0:
		c.patience = maxf(c.patience - extra / maxf(c.wait, 1.0), 0.0)


func _set_stage(next: Stage) -> void:
	if stage == next:
		return
	stage = next
	stage_changed.emit(next)
