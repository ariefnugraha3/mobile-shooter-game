class_name Exchange
extends RefCounted

# who calls whom, without anything drawn. eight houses in two rows of four, the same as the jacks
# on the deck: 0 to 3 is the back row, 4 to 7 the front one

signal rang(house: int)
signal connected(from: int, to: int, gain: int)
signal hung_up(from: int, to: int)
signal freed(house: int)
signal wronged(from: int, to: int)
signal stormed(house: int)
signal fuse_back
signal dead

enum State { IDLE, RINGING, TALKING, DONE }
enum Sign { STAR, MOON, HEART, KEY, FISH, CUP, TREE, UMBRELLA }

const HOUSES := 8
const COLUMNS := 4
const CORDS := 4
const FUSES := 5
const RINGING_MOST := 4

const PATIENCE := 15.0
const HURRY := 0.017
const PAUSE := 4.2
const DENSER := 0.027
const TALK := Vector2(4.5, 8.0)
const SHORTER := 0.006
# how much of the patience a wrong number costs
const WRONG_COST := 0.22
const URGENT_FROM := 9
const URGENT_ODDS := 0.14
const URGENT_PACE := 1.8
const STREAK_STEP := 6
const MOST_TIMES := 5
const FUSE_STREAK := 12


class House:
	var sign := Sign.STAR
	var state := State.IDLE
	# whom it calls or talks to
	var other := -1
	var is_urgent := false
	var patience := 1.0
	var left := 0.0
	var cord := -1
	# rests for a moment after a call
	var quiet := 0.0


var houses: Array[House] = []
var calls := 0
var linked := 0
var here := 0
var fuses := FUSES
var streak := 0
var longest := 0
var is_calm := false
var is_over := false
var max_fuses := FUSES
var patience := PATIENCE
var hurry := HURRY
var pause := PAUSE
var denser := DENSER
var talk := TALK
var wrong_cost := WRONG_COST
var urgent_from := URGENT_FROM
var urgent_odds := URGENT_ODDS
var urgent_pace := URGENT_PACE
var fuse_streak := FUSE_STREAK
var ringing_most := RINGING_MOST

var _next_in := 0.0


func apply_difficulty(level: Difficulty.Level) -> void:
	max_fuses = int(Difficulty.pick(level, FUSES, FUSES, 4))
	patience = float(Difficulty.pick(level, 20.0, PATIENCE, 11.5))
	hurry = float(Difficulty.pick(level, 0.011, HURRY, 0.025))
	pause = float(Difficulty.pick(level, 5.2, PAUSE, 3.2))
	denser = float(Difficulty.pick(level, 0.018, DENSER, 0.038))
	talk = Difficulty.pick(level, Vector2(3.8, 6.5), TALK, Vector2(5.2, 9.2))
	wrong_cost = float(Difficulty.pick(level, 0.12, WRONG_COST, 0.35))
	urgent_from = int(Difficulty.pick(level, 15, URGENT_FROM, 4))
	urgent_odds = float(Difficulty.pick(level, 0.08, URGENT_ODDS, 0.24))
	urgent_pace = float(Difficulty.pick(level, 1.45, URGENT_PACE, 2.2))
	fuse_streak = int(Difficulty.pick(level, 8, FUSE_STREAK, 18))
	ringing_most = int(Difficulty.pick(level, 3, RINGING_MOST, RINGING_MOST))


func reset() -> void:
	calls = 0
	linked = 0
	fuses = max_fuses
	streak = 0
	longest = 0
	is_calm = false
	is_over = false
	settle()


# a new town: every sign once, nobody on the line
func settle() -> void:
	var signs := Sign.values()
	signs.shuffle()
	houses.clear()
	for i in HOUSES:
		var one := House.new()
		one.sign = signs[i]
		houses.append(one)
	here = 0
	_next_in = 1.0


func step(delta: float) -> void:
	if is_over:
		return
	for i in HOUSES:
		var one := houses[i]
		one.quiet -= delta
		match one.state:
			State.RINGING:
				# nobody can blame the exchange while the other one is still talking
				if houses[one.other].state != State.TALKING:
					one.patience -= delta / patience_time() * (urgent_pace if one.is_urgent else 1.0)
				if one.patience <= 0.0:
					_storm(i)
			State.TALKING:
				one.left -= delta
				if one.left <= 0.0:
					one.state = State.DONE
					if one.other > i or houses[one.other].state == State.DONE:
						hung_up.emit(i, one.other)
	_next_in -= delta
	if _next_in <= 0.0 and not is_calm and _count(State.RINGING) < ringing_most:
		_ring()


func patience_time() -> float:
	return patience / (1.0 + calls * hurry)


func times() -> int:
	return mini(1 + streak / STREAK_STEP, MOST_TIMES)


func is_silent() -> bool:
	for one in houses:
		if one.state != State.IDLE:
			return false
	return true


# a cord from one jack to another, the direction does not matter. false if it does not hold
func link(a: int, b: int) -> bool:
	if is_over or a == b or houses[a].cord >= 0 or houses[b].cord >= 0:
		return false
	var cord := free_cord()
	if cord < 0:
		return false
	var from := a if houses[a].state == State.RINGING and houses[a].other == b else b
	var to := b if from == a else a
	var caller := houses[from]
	if caller.state != State.RINGING or caller.other != to:
		wronged.emit(a, b)
		streak = 0
		for i: int in [a, b]:
			if houses[i].state == State.RINGING:
				houses[i].patience = maxf(houses[i].patience - wrong_cost, 0.02)
		return false
	streak += 1
	longest = maxi(longest, streak)
	linked += 1
	here += 1
	var gain := roundi((20.0 + 30.0 * caller.patience) * (2.0 if caller.is_urgent else 1.0)) * times()
	var long := randf_range(talk.x, talk.y) / (1.0 + calls * SHORTER)
	# whoever was calling as well has to wait
	for i: int in [from, to]:
		houses[i].state = State.TALKING
		houses[i].left = long
		houses[i].cord = cord
	houses[to].other = from
	houses[to].patience = 1.0
	connected.emit(from, to, gain)
	if streak % fuse_streak == 0 and fuses < max_fuses:
		fuses += 1
		fuse_back.emit()
	return true


# only once they have hung up
func pull(house: int) -> bool:
	var one := houses[house]
	if one.state != State.DONE:
		return false
	var other := houses[one.other]
	for end: House in [one, other]:
		end.state = State.IDLE
		end.cord = -1
		end.quiet = 1.2
		end.is_urgent = false
	freed.emit(house)
	return true


func free_cord() -> int:
	for cord in CORDS:
		var used := false
		for one in houses:
			if one.cord == cord:
				used = true
				break
		if not used:
			return cord
	return -1


func find(sign: Sign) -> int:
	for i in HOUSES:
		if houses[i].sign == sign:
			return i
	return -1


# calls somebody who does not ring already, so that every wish can be granted
func _ring() -> void:
	var free: Array[int] = []
	var others: Array[int] = []
	for i in HOUSES:
		var one := houses[i]
		var is_wanted := houses.any(func(caller: House) -> bool: return caller.state == State.RINGING and caller.other == i)
		if one.state == State.IDLE and one.quiet <= 0.0 and not is_wanted:
			free.append(i)
		if one.state != State.RINGING and not is_wanted:
			others.append(i)
	if free.is_empty() or others.size() < 2:
		_next_in = 0.3
		return
	var from: int = free.pick_random()
	others.erase(from)
	var one := houses[from]
	one.state = State.RINGING
	one.other = others.pick_random()
	one.patience = 1.0
	one.is_urgent = calls >= urgent_from and randf() < urgent_odds
	calls += 1
	_next_in = pause / (1.0 + calls * denser) * randf_range(0.8, 1.2) + (2.0 if calls <= 3 else 0.0)
	rang.emit(from)


func _storm(house: int) -> void:
	var one := houses[house]
	one.state = State.IDLE
	one.is_urgent = false
	one.quiet = 2.0
	streak = 0
	fuses -= 1
	stormed.emit(house)
	if fuses <= 0:
		is_over = true
		dead.emit()


func _count(state: State) -> int:
	var n := 0
	for one in houses:
		if one.state == state:
			n += 1
	return n
