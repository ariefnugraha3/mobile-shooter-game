class_name DinerBot
extends RefCounted

# cooks the way a person does: picks an order, reads it, presses one part after the other and
# rings the bell. plays behind the title screen and in tests

const NOTHING := -1
const BELL := 6

# seconds to read a new order and each of its parts, and between two presses
var read := 0.5
var glance := 0.12
var pace := 0.32
# how often it hits the wrong part, how often it doesn't notice, and how often it dozes off
var slip := 0.02
var blind := 0.2
var lapse := 0.01

var _wait := 0.5
var _guest: Kitchen.Guest
var _is_wrong := false


# a part to add, BELL or NOTHING
func think(kitchen: Kitchen, delta: float) -> int:
	_wait -= delta
	if _wait > 0.0:
		return NOTHING
	if _guest and (_guest.mood != Kitchen.Mood.WAITING or not _guest in kitchen.guests):
		_guest = null
	if _guest == null:
		_choose(kitchen)
		return NOTHING
	_wait = pace * randf_range(0.7, 1.4) + (randf_range(0.8, 2.5) if randf() < lapse else 0.0)
	var done := kitchen.matched(_guest)
	if done < 0 and (not _is_wrong or kitchen.pile.size() >= _guest.order.size()):
		_wait += read * 0.5
		_is_wrong = false
		return BELL
	var next := kitchen.pile.size()
	if next >= _guest.order.size():
		_guest = null
		_is_wrong = false
		return BELL
	if randf() < slip:
		_is_wrong = randf() < blind
		return randi() % Parts.Kind.size()
	return _guest.order[next]


# goes on with what is on the plate if it can, otherwise with whoever leaves first
func _choose(kitchen: Kitchen) -> void:
	var best := INF
	for guest in kitchen.waiting():
		var left := guest.patience * guest.wait - (100.0 if not kitchen.pile.is_empty() and kitchen.matched(guest) > 0 else 0.0)
		if left < best:
			best = left
			_guest = guest
	if _guest:
		_wait = read * randf_range(0.7, 1.4) + glance * _guest.order.size()
