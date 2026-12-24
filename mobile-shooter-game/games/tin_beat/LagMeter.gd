class_name LagMeter
extends RefCounted

# how late the player hears a tick, from drumming along with it

const BEAT := 0.6
# the first ones only find the beat
const WARM_UP := 3
const COUNT := 8
const LEAST := -0.05
const MOST := 0.4

var taps := 0

var _offs: Array[float] = []


func tap(time: float) -> void:
	if is_done():
		return
	taps += 1
	if taps > WARM_UP:
		# later than half a beat can't be told from too early, so early is the smaller part
		_offs.append(fposmod(time + BEAT * 0.25, BEAT) - BEAT * 0.25)


func is_done() -> bool:
	return _offs.size() >= COUNT


# the middle one, so that a slip does no harm
func result() -> float:
	var sorted := _offs.duplicate()
	sorted.sort()
	return clampf((sorted[COUNT / 2 - 1] + sorted[COUNT / 2]) * 0.5, LEAST, MOST)
