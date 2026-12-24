class_name RocketBot
extends RefCounted

# looks at one gauge after the other and puts it right. plays behind the title and in tests

# seconds to look at a gauge and get to its control
var glance := 0.4
# how far off it has to be before it is worth a move
var ease_off := 0.1
var shiver := 0.05
var lapse := 0.02
# how often it takes the worst one instead of the next in the row
var wit := 0.8

# what the hands do in this step
var turns := 0.0
var pulls := false

var _wait := 0.0
var _at := -1
var _row := 0
var _turn_left := 0.0


func reset() -> void:
	_wait = 0.6
	_at = -1
	_turn_left = 0.0


func think(cockpit: Cockpit, delta: float) -> void:
	turns = 0.0
	pulls = false
	if _turn_left != 0.0:
		turns = clampf(_turn_left, -1.6 * delta, 1.6 * delta)
		_turn_left -= turns
	# a thumb stays on the pump while the other one works
	if cockpit.is_pumping and cockpit.gauges[Cockpit.System.AIR].value > 0.66 + shiver * randf():
		cockpit.is_pumping = false
	if randf() < lapse * delta:
		_wait += randf_range(0.8, 2.0)
	_wait -= delta
	if _wait > 0.0:
		return
	if _at >= 0:
		_act(cockpit, _at)
	_at = _pick(cockpit)
	_wait = glance * randf_range(0.75, 1.3)


func _act(cockpit: Cockpit, system: Cockpit.System) -> void:
	var value := cockpit.gauges[system].value + randfn(0.0, shiver)
	var off := value - 0.5
	match system:
		Cockpit.System.THRUST:
			cockpit.lever = clampf(roundf((cockpit._need - off * 1.1 + randfn(0.0, shiver)) * 10.0) / 10.0, 0.0, 1.0)
		Cockpit.System.HEAT:
			if absf(off) > ease_off:
				_turn_left = off / Cockpit.HEAT_TURN
		Cockpit.System.TILT:
			var way := 1.0 if cockpit.side == 1 else -1.0
			if off * way > ease_off:
				cockpit.side = 1 - cockpit.side
		Cockpit.System.AIR:
			if off < ease_off * 0.5:
				cockpit.is_pumping = true
		Cockpit.System.STEAM:
			if off > ease_off + 0.05:
				pulls = true


func _pick(cockpit: Cockpit) -> int:
	var awake: Array[int] = []
	for i in Cockpit.COUNT:
		if cockpit.gauges[i].is_awake and not (i == Cockpit.System.AIR and cockpit.is_pumping):
			awake.append(i)
	if awake.is_empty():
		return -1
	if randf() > wit:
		_row += 1
		return awake[_row % awake.size()]
	var best := awake[0]
	for i in awake:
		if _need_of(cockpit, i) > _need_of(cockpit, best):
			best = i
	return best


func _need_of(cockpit: Cockpit, system: int) -> float:
	var off := cockpit.gauges[system].value - 0.5
	match system:
		Cockpit.System.AIR:
			return -off
		Cockpit.System.STEAM:
			return off
		Cockpit.System.TILT:
			return off * (1.0 if cockpit.side == 1 else -1.0)
	return absf(off)
