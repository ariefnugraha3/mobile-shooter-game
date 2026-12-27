class_name CargoDeck
extends RefCounted

# crates on a rocking deck, without any nodes. x runs along the deck from its middle,
# y up from the planks, both tilt with the ship

enum Motion { RESTING, TIPPING, FALLING }

const HALF := 4.8
const HEIGHT := 1.0
const GRAVITY := 40.0
# less than this under a crate holds nothing
const GRIP := 0.05
# a crate that lands this close to its neighbour is pushed up against it
const MAGNET := 0.34
const TIP_SPEED := 3.8
const TIP_LEAN := 0.42
# down here it is in the water
const SEA := -2.6
const HEAVY := 2.2
# a crate that finds no hold for this long stays where it is, or the pile would never come to rest
const MAX_FUSS := 1.2

var crates: Array[Crate] = []
# what happened during the last step
var landed: Array[Crate] = []
var lost: Array[Crate] = []

var _is_busy := false


class Crate:
	var stamp := 0
	var width := 1.0
	var is_heavy := false
	# middle of the lower edge
	var x := 0.0
	var y := 0.0
	var speed := Vector2.ZERO
	var motion := Motion.FALLING
	# which way it tips, and how far it leans against the deck
	var way := 0.0
	var lean := 0.0
	# time spent tipping since the pile last changed
	var fuss := 0.0
	# has not touched down yet
	var is_new := true

	func mass() -> float:
		return width * (HEAVY if is_heavy else 1.0)

	func left() -> float:
		return x - width * 0.5

	func right() -> float:
		return x + width * 0.5


func add(crate: Crate) -> void:
	crates.append(crate)
	_stir()


func take(gone: Array[Crate]) -> void:
	for crate in gone:
		crates.erase(crate)
	_stir()


func is_settled() -> bool:
	return not _is_busy


# tilt is positive when the ship leans to the right. nothing holds on while capsizing
func step(delta: float, tilt: float, is_capsizing := false) -> void:
	landed.clear()
	lost.clear()
	for crate in crates:
		if crate.motion != Motion.TIPPING:
			crate.lean = move_toward(crate.lean, 0.0, delta * (4.0 if crate.motion == Motion.RESTING else 0.4))
	if not _is_busy and not is_capsizing:
		return
	_is_busy = false
	# from the bottom up, whatever stands on a crate follows it
	crates.sort_custom(_cmp_crate_y)
	for crate in crates:
		match crate.motion:
			Motion.RESTING:
				_look_down(crate, tilt, is_capsizing)
			Motion.TIPPING:
				crate.fuss += delta
				_tip(crate, delta, tilt, is_capsizing)
			Motion.FALLING:
				_fall(crate, delta, tilt)
		_is_busy = _is_busy or crate.motion != Motion.RESTING
	for crate in lost:
		crates.erase(crate)


func mass() -> float:
	var total := 0.0
	for crate in crates:
		if crate.motion != Motion.FALLING:
			total += crate.mass()
	return total


# how hard the crates pull to the right
func pull() -> float:
	var total := 0.0
	for crate in crates:
		if crate.motion != Motion.FALLING:
			total += crate.mass() * crate.x
	return total


func top() -> float:
	var highest := 0.0
	for crate in crates:
		if crate.motion == Motion.RESTING:
			highest = maxf(highest, crate.y + HEIGHT)
	return highest


# where a crate of this width would land: height, and the left and right end of what holds it
func support(x: float, width: float, from: float, but: Crate = null) -> Vector3:
	var left := x - width * 0.5
	var right := x + width * 0.5
	var found := Vector3(-INF, 0, 0)
	if minf(right, HALF) - maxf(left, -HALF) > GRIP:
		found = Vector3(0, maxf(left, -HALF), minf(right, HALF))
	for other in crates:
		var lid := other.y + HEIGHT
		if other == but or other.motion != Motion.RESTING or lid > from + 0.2 or lid < found.x - 0.01:
			continue
		var shared_left := maxf(left, other.left())
		var shared_right := minf(right, other.right())
		if shared_right - shared_left <= GRIP:
			continue
		if lid > found.x + 0.01:
			found = Vector3(lid, shared_left, shared_right)
		else:
			found = Vector3(lid, minf(found.y, shared_left), maxf(found.z, shared_right))
	return found


static func touches(a: Crate, b: Crate) -> bool:
	var gap := maxf(a.left(), b.left()) - minf(a.right(), b.right())
	var step_up := absf(a.y - b.y)
	return gap < MAGNET if step_up < 0.1 else (absf(step_up - HEIGHT) < 0.1 and gap < -0.1)


# crates with the same stamp that touch, directly or through each other
func group_of(crate: Crate) -> Array[Crate]:
	var group: Array[Crate] = [crate]
	var i := 0
	while i < group.size():
		for other in crates:
			if other.stamp == crate.stamp and other.motion == Motion.RESTING and not other in group and touches(group[i], other):
				group.append(other)
		i += 1
	return group


# groups of two and more
func groups(stamp: int) -> Array:
	var found := []
	var seen: Array[Crate] = []
	for crate in crates:
		if crate.stamp != stamp or crate.motion != Motion.RESTING or crate in seen:
			continue
		var group := group_of(crate)
		seen.append_array(group)
		if group.size() > 1:
			found.append(group)
	return found


func _stir() -> void:
	_is_busy = true
	for crate in crates:
		crate.fuss = 0.0


func _look_down(crate: Crate, tilt: float, is_capsizing: bool) -> void:
	var under := support(crate.x, crate.width, crate.y, crate)
	if under.x < crate.y - 0.01:
		crate.motion = Motion.FALLING
		crate.speed = Vector2.ZERO
		return
	if is_capsizing:
		crate.way = signf(tilt)
	elif crate.x < under.y:
		crate.way = -1.0
	elif crate.x > under.z:
		crate.way = 1.0
	else:
		return
	if is_capsizing or (crate.fuss < MAX_FUSS and not _is_blocked(crate)):
		crate.motion = Motion.TIPPING
		crate.speed.x = 0.0


func _tip(crate: Crate, delta: float, tilt: float, is_capsizing: bool) -> void:
	if is_capsizing:
		crate.way = signf(tilt)
	crate.speed.x = minf(absf(crate.speed.x) + delta * 14.0, TIP_SPEED * (2.4 if is_capsizing else 1.0)) * crate.way
	crate.x += crate.speed.x * delta
	crate.lean = move_toward(crate.lean, -crate.way * TIP_LEAN, delta * 3.0)
	var under := support(crate.x, crate.width, crate.y, crate)
	if under.x < crate.y - 0.01:
		crate.motion = Motion.FALLING
		crate.speed = Vector2(crate.way * 1.2, 0)
	elif not is_capsizing and (crate.fuss > MAX_FUSS or _is_blocked(crate) or (crate.x >= under.y and crate.x <= under.z)):
		_rest(crate, crate.y)


func _fall(crate: Crate, delta: float, tilt: float) -> void:
	crate.speed += Vector2(sin(tilt), -cos(tilt)) * GRAVITY * delta
	crate.x += crate.speed.x * delta
	for other in crates:
		if other.motion == Motion.RESTING and other.y < crate.y + HEIGHT - 0.05 and other.y + HEIGHT > crate.y + 0.2:
			_push_out(crate, other)
	var under := support(crate.x, crate.width, crate.y, crate)
	crate.y += crate.speed.y * delta
	if crate.y <= under.x:
		_rest(crate, under.x)
		landed.append(crate)
	elif crate.y < SEA:
		lost.append(crate)


func _push_out(crate: Crate, other: Crate) -> void:
	var shared := minf(crate.right(), other.right()) - maxf(crate.left(), other.left())
	if shared > 0.0:
		crate.x += shared * (1.0 if crate.x > other.x else -1.0)
		crate.speed.x = 0.0


func _rest(crate: Crate, y: float) -> void:
	crate.y = y
	crate.motion = Motion.RESTING
	crate.speed = Vector2.ZERO
	_is_busy = true
	var shift := INF
	for other in crates:
		if other == crate or other.motion != Motion.RESTING or absf(other.y - y) > 0.1:
			continue
		for by: float in [other.left() - crate.right(), other.right() - crate.left()]:
			if absf(by) <= MAGNET and absf(by) < absf(shift):
				shift = by
	if shift == INF or shift == 0.0:
		return
	var under := support(crate.x + shift, crate.width, y, crate)
	if under.x < y - 0.01 or crate.x + shift < under.y or crate.x + shift > under.z:
		return
	crate.x += shift


func _is_blocked(crate: Crate) -> bool:
	for other in crates:
		if other == crate or other.motion != Motion.RESTING or absf(other.y - crate.y) > HEIGHT - 0.05:
			continue
		var gap := other.left() - crate.right() if crate.way > 0.0 else crate.left() - other.right()
		if gap > -0.2 and gap < 0.02:
			return true
	return false


static func _cmp_crate_y(a: Crate, b: Crate) -> bool:
	return a.y < b.y
