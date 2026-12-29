class_name Kitchen
extends RefCounted

# guests, their orders and the pile on the plate, without nodes.
# a pile is built from the bottom up and served by ringing the bell

enum Mood { COMING, WAITING, EATING, HAPPY, ANGRY }
enum Ring { NOTHING, SERVED, BINNED }

const SLOTS := 3
const PILE_MAX := 8
const COME_TIME := 0.8
const EAT_TIME := 1.1
const LEAVE_TIME := 0.7
const LOOKS := 5

# seconds a guest waits for the first part and for each one more
const WAIT := Vector2(4.0, 1.3)
# multiplies them: in the long run, on top of it at first, and how many guests that lasts
const EASE := Vector3(0.92, 1.0, 18.0)
# and this much is lost with every guest, without end
const TIGHTEN := 0.015
# seconds a place at the counter stays empty, at first and in the long run
const GAP := Vector2(1.8, 0.55)
const GAP_GUESTS := 25.0
const SECOND_FROM := 4
const THIRD_FROM := 18
const VIP_FROM := 12
const VIP_CHANCE := 0.12
const VIP_HURRY := 0.7

# one for each place at the counter, null while it is empty
var guests: Array[Guest] = [null, null, null]
var pile: Array[Parts.Kind] = []
# everybody who has got a meal or given up
var seen := 0
var is_open := true

# what happened in the last step
var came: Array[Guest] = []
var stormed: Array[Guest] = []

var wait_scale := 1.0
var gap_scale := 1.0
var second_from := SECOND_FROM
var third_from := THIRD_FROM
var size_step := 7
var size_cap := 7
var vip_from := VIP_FROM
var vip_chance := VIP_CHANCE
var vip_hurry := VIP_HURRY

var _gaps: Array[float] = [0.0, 0.0, 0.0]
var _last_look := -1


class Guest:
	var slot := 0
	var look := 0
	var order: Array[Parts.Kind] = []
	var mood := Mood.COMING
	# in this mood
	var clock := 0.0
	# 1 is fresh, 0 is gone
	var patience := 1.0
	var wait := 10.0
	var is_vip := false


func reset(guests_seen := 0) -> void:
	guests = [null, null, null]
	pile.clear()
	seen = guests_seen
	is_open = true
	_gaps = [INF, 0.6, INF]


func apply_difficulty(level: Difficulty.Level) -> void:
	wait_scale = float(Difficulty.pick(level, 1.2, 0.95, 0.72))
	gap_scale = float(Difficulty.pick(level, 1.2, 0.92, 0.7))
	second_from = int(Difficulty.pick(level, 7, SECOND_FROM, 2))
	third_from = int(Difficulty.pick(level, 26, THIRD_FROM, 10))
	size_step = int(Difficulty.pick(level, 10, 7, 5))
	size_cap = int(Difficulty.pick(level, 6, 7, 7))
	vip_from = int(Difficulty.pick(level, 18, VIP_FROM, 6))
	vip_chance = float(Difficulty.pick(level, 0.08, VIP_CHANCE, 0.2))
	vip_hurry = float(Difficulty.pick(level, 0.8, VIP_HURRY, 0.62))


func _sizes_for(after: int) -> Vector2i:
	var most := mini(2 + (after + 2) / size_step, size_cap)
	return Vector2i(maxi(most - 2, 2), most)


func _seats_for(after: int) -> int:
	return 1 if after < second_from else (2 if after < third_from else 3)


# shortest and longest order after this many guests
static func sizes(after: int) -> Vector2i:
	var most := mini(2 + (after + 2) / 7, 7)
	return Vector2i(maxi(most - 2, 2), most)


static func seats(after: int) -> int:
	return 1 if after < SECOND_FROM else (2 if after < THIRD_FROM else 3)


static func wait_for(count: int, after: int) -> float:
	return (WAIT.x + WAIT.y * count) * (EASE.x + EASE.y * exp(-after / EASE.z)) / (1.0 + after * TIGHTEN)


func step(delta: float) -> void:
	came.clear()
	stormed.clear()
	for i in SLOTS:
		if guests[i]:
			_step_guest(guests[i], delta)
	if not is_open:
		return
	var here := guests.filter(func(one: Guest) -> bool: return one != null and one.mood <= Mood.WAITING).size()
	for i in SLOTS:
		if guests[i] or here >= _seats_for(seen):
			continue
		if _gaps[i] == INF:
			_gaps[i] = 0.4
		_gaps[i] -= delta
		if _gaps[i] <= 0.0:
			_let_in(i)
			here += 1


func add(part: Parts.Kind) -> bool:
	if pile.size() >= PILE_MAX:
		return false
	pile.append(part)
	return true


# layers of an order that lie on the plate already, -1 if the pile is something else
func matched(guest: Guest) -> int:
	if pile.size() > guest.order.size():
		return -1
	for i in pile.size():
		if pile[i] != guest.order[i]:
			return -1
	return pile.size()


# who gets the pile as it is, the one in the greatest hurry first
func taker() -> Guest:
	var found: Guest = null
	for guest in waiting():
		if guest.order == pile and (found == null or guest.patience * guest.wait < found.patience * found.wait):
			found = guest
	return found


func waiting() -> Array[Guest]:
	return guests.filter(func(one: Guest) -> bool: return one != null and one.mood == Mood.WAITING)


# serves the pile, or throws it away when nobody wants it
func ring() -> Ring:
	if pile.is_empty():
		return Ring.NOTHING
	var guest := taker()
	pile.clear()
	if guest == null:
		return Ring.BINNED
	guest.mood = Mood.EATING
	guest.clock = 0.0
	seen += 1
	return Ring.SERVED


func is_empty() -> bool:
	return guests.all(func(one: Guest) -> bool: return one == null)


func _step_guest(guest: Guest, delta: float) -> void:
	guest.clock += delta
	match guest.mood:
		Mood.COMING:
			if guest.clock >= COME_TIME:
				_change(guest, Mood.WAITING)
		Mood.WAITING:
			guest.patience -= delta / guest.wait
			if guest.patience <= 0.0:
				guest.patience = 0.0
				seen += 1
				_change(guest, Mood.ANGRY)
				stormed.append(guest)
		Mood.EATING:
			if guest.clock >= EAT_TIME:
				_change(guest, Mood.HAPPY)
		_:
			if guest.clock >= LEAVE_TIME:
				guests[guest.slot] = null
				_gaps[guest.slot] = lerpf(GAP.y, GAP.x, exp(-seen / GAP_GUESTS)) * gap_scale * randf_range(0.7, 1.3)


func _change(guest: Guest, mood: Mood) -> void:
	guest.mood = mood
	guest.clock = 0.0


func _let_in(slot: int) -> void:
	var guest := Guest.new()
	guest.slot = slot
	guest.look = randi() % LOOKS
	while guest.look == _last_look or guests.any(func(one: Guest) -> bool: return one != null and one.look == guest.look):
		guest.look = (guest.look + 1) % LOOKS
	_last_look = guest.look
	var size := _sizes_for(seen)
	var count := randi_range(size.x, size.y)
	# no two orders alike, and no part twice in a row, that is hard to count
	while guest.order.is_empty() or guests.any(func(one: Guest) -> bool: return one != null and one.order == guest.order):
		guest.order.clear()
		for i in count:
			var part: Parts.Kind = randi() % Parts.Kind.size()
			while i > 0 and part == guest.order[i - 1]:
				part = randi() % Parts.Kind.size()
			guest.order.append(part)
	guest.is_vip = seen >= vip_from and randf() < vip_chance
	guest.wait = wait_for(count, seen) * wait_scale * (vip_hurry if guest.is_vip else 1.0)
	guests[slot] = guest
	came.append(guest)
