class_name CentralBot
extends RefCounted

# reads who is wanted, looks for that house and puts the cord in. plays behind the title and in
# tests

# seconds to read a sign and find it, and to draw a cord
var read := 0.8
var pace := 0.5
# how often it takes the wrong house, and dreams
var slip := 0.05
var lapse := 0.02
# how soon it pulls a cord that is done with
var tidy := 0.6

# what the hand does in this step: jacks to join, or one to pull. -1 is nothing
var from := -1
var to := -1
var pulls := -1

var _wait := 0.0
var _caller := -1
var _target := -1


func reset() -> void:
	from = -1
	to = -1
	pulls = -1
	_wait = 0.6
	_caller = -1


func think(exchange: Exchange, delta: float) -> void:
	from = -1
	to = -1
	pulls = -1
	_wait -= delta
	if randf() < lapse * delta:
		_wait += randf_range(0.8, 1.8)
	if _wait > 0.0:
		return
	if _caller >= 0:
		if exchange.houses[_caller].state == Exchange.State.RINGING:
			from = _caller
			to = _target
		_caller = -1
		_wait = 0.12
		return
	var best := -1
	var done := -1
	for i in Exchange.HOUSES:
		var one := exchange.houses[i]
		if one.state == Exchange.State.DONE:
			done = i
		elif one.state == Exchange.State.RINGING and exchange.houses[one.other].cord < 0:
			var worth := one.patience / (Exchange.URGENT_PACE if one.is_urgent else 1.0)
			if best < 0 or worth < exchange.houses[best].patience:
				best = i
	if done >= 0 and (best < 0 or exchange.free_cord() < 0 or randf() < tidy or _is_wanted(exchange, done)):
		pulls = done
		_wait = pace * randf_range(0.7, 1.2)
		return
	if best < 0 or exchange.free_cord() < 0:
		_wait = 0.1
		return
	_caller = best
	_target = exchange.houses[best].other
	if randf() < slip:
		_target = posmod(_target + [-1, 1].pick_random(), Exchange.HOUSES)
	_wait = (read + pace) * randf_range(0.75, 1.35)


func _is_wanted(exchange: Exchange, house: int) -> bool:
	var other := exchange.houses[house].other
	return exchange.houses.any(func(one: Exchange.House) -> bool: return one.state == Exchange.State.RINGING and one.other in [house, other])
