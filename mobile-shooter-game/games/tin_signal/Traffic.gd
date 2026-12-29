class_name Traffic
extends RefCounted

# what rolls through the yard, without nodes. every siding builds a train of one kind,
# and once that has left its sign shows another kind

enum Mode { ROLLING, PARKING, PARKED, LEAVING }

const WAGON := 1.6
const TRAIN := 3
# where the wagon next to the engine stands
const FIRST_SPOT := 6.3
const LEAVE_PULL := 7.0
const GONE := 14.0
# a switch stays locked while something is on it
const LOCK_BEFORE := 0.15
const LOCK_AFTER := 0.7
const TOUCH := 1.15

# speed on the first train and what each one sent adds, without end
const SPEED := Vector2(2.15, 0.06)
# seconds between two cuts: in the long run, on top of it at first, and how many trains that lasts
const GAP := Vector3(0.75, 3.65, 30.0)
# seconds left to throw a switch between two cuts, the same way
const WINDOW := Vector3(0.22, 1.38, 28.0)
const CLEAR := 0.3
const PAIRS_FROM := 3
const WOUND_FROM := 7
const TRIPLES_FROM := 12
const WOUND_SPEED := 1.45

var plan: YardPlan
var sidings: Array[Siding] = []
var cuts: Array[Cut] = []
var coming: Cut
# how the switches lie, and how the player wants them. 1 is to the right
var points: Array[int] = [0, 0, 0, 0]
# distance a cut has before the first switch
var run_in := 12.0
var sent := 0
var is_open := true

# what happened in the last step
var parked: Array[Cut] = []
var strays: Array[Cut] = []
var crashed: Array[Cut] = []
var departed: Array[int] = []
var thrown: Array[int] = []

var speed_scale := 1.0
var gap_scale := 1.0
var window_scale := 1.0
var pairs_from := PAIRS_FROM
var wound_from := WOUND_FROM
var triples_from := TRIPLES_FROM

var _wait := 0.0


# wagons that roll together
class Cut:
	var kind := Goods.Kind.BALL
	var count := 1
	var is_wound := false
	var speed := 1.0
	var mode := Mode.ROLLING
	# of its front, measured along the way it took
	var run := 0.0
	var tracks: Array[Track] = []
	var turns: Array[int] = []
	# run at which each of the tracks begins
	var starts: Array[float] = []
	var siding := -1
	var stop := 0.0

	# (x, z, heading) of a wagon's middle
	func wagon(i: int) -> Vector3:
		var at := run - i * WAGON
		var k := starts.size() - 1
		while k > 0 and at < starts[k]:
			k -= 1
		var track := tracks[k]
		var z := track.z_at(at - starts[k] + (track.length if k == 0 else 0.0))
		return Vector3(track.x_at(z), z, track.heading(z))


class Siding:
	var kind := Goods.Kind.BALL
	# wagons that have passed the gate
	var taken := 0
	var train: Array[Cut] = []
	# how far the engine is from its place, and how fast it pulls away
	var away := 0.0
	var speed := 0.0
	var is_leaving := false


func setup(new_plan: YardPlan) -> void:
	plan = new_plan
	cuts.clear()
	sidings.clear()
	coming = null
	is_open = true
	_wait = 0.8
	var kinds := Goods.Kind.values()
	kinds.shuffle()
	for i in plan.siding_count:
		var siding := Siding.new()
		siding.kind = kinds[i]
		sidings.append(siding)


func apply_difficulty(level: Difficulty.Level) -> void:
	speed_scale = float(Difficulty.pick(level, 0.90, 1.08, 1.28))
	gap_scale = float(Difficulty.pick(level, 1.20, 0.90, 0.72))
	window_scale = float(Difficulty.pick(level, 1.20, 0.90, 0.72))
	pairs_from = int(Difficulty.pick(level, 6, PAIRS_FROM, 1))
	wound_from = int(Difficulty.pick(level, 14, WOUND_FROM, 4))
	triples_from = int(Difficulty.pick(level, 20, TRIPLES_FROM, 8))


static func speed_at(trains: int) -> float:
	return SPEED.x + SPEED.y * trains


static func gap_at(trains: int) -> float:
	return GAP.x + GAP.y * exp(-trains / GAP.z)


static func window_at(trains: int) -> float:
	return WINDOW.x + WINDOW.y * exp(-trains / WINDOW.z)


func step(delta: float, wanted: Array[int]) -> void:
	for list: Array in [parked, strays, crashed, departed, thrown]:
		list.clear()
	for i in plan.switch_count:
		if points[i] != wanted[i] and not is_locked(i):
			points[i] = wanted[i]
			thrown.append(i)
	for cut in cuts:
		_roll(cut, delta)
	_check_crashes()
	for cut: Cut in strays + crashed:
		cuts.erase(cut)
	for i in sidings.size():
		_work_siding(i, delta)
	_wait -= delta
	if coming == null and is_open:
		coming = _make_cut()
	if coming and _wait <= 0.0 and is_fair(coming):
		cuts.append(coming)
		coming = null
		_wait = gap_at(sent) * gap_scale * randf_range(0.85, 1.15) + (cuts.back().count - 1) * WAGON / cuts.back().speed


func is_rolling() -> bool:
	return cuts.any(func(cut: Cut) -> bool: return cut.mode < Mode.PARKED)


func is_locked(i: int) -> bool:
	for cut in cuts:
		if cut.mode >= Mode.PARKED:
			continue
		for k in cut.turns.size():
			if cut.turns[k] / 2 == i and cut.run - (cut.count - 1) * WAGON - LOCK_AFTER < cut.starts[k + 1]:
				return true
		if _next_switch(cut) == i and cut.run + LOCK_BEFORE > _end_of(cut):
			return true
	return false


# the siding that waits for this cut
func goal_of(cut: Cut) -> int:
	for i in sidings.size():
		if sidings[i].kind == cut.kind:
			return i
	return -1


# [switch, side, distance] of the turns a cut still has to take, empty when it has gone wrong
func turns_ahead(cut: Cut) -> Array:
	var list := []
	var goal := goal_of(cut)
	if goal < 0 or cut.mode != Mode.ROLLING:
		return list
	var route: Array = plan.routes[goal]
	for k in cut.turns.size():
		if k >= route.size() or cut.turns[k] != route[k][0] * 2 + route[k][1]:
			return []
	var marks := plan.milestones(goal)
	for k in range(cut.turns.size(), route.size()):
		list.append([route[k][0], route[k][1], marks[k] - cut.run])
	return list


# whether somebody quick enough could still get everything home with this one behind the others
func is_fair(cut: Cut) -> bool:
	var goal := goal_of(cut)
	if goal < 0:
		return false
	var route: Array = plan.routes[goal]
	var marks := plan.milestones(goal)
	var window := maxf(window_at(sent) * window_scale, 0.18)
	for other in cuts:
		if other.mode != Mode.ROLLING:
			continue
		var there := goal_of(other)
		var way: Array = plan.routes[there]
		var tail := other.run - (other.count - 1) * WAGON - LOCK_AFTER
		for k in mini(route.size(), way.size()) + 1:
			var free_at := (marks[k] - tail) / other.speed
			var here_at := (marks[k] - cut.run) / cut.speed
			var is_gate := k == route.size() or k == way.size()
			if not is_gate and route[k][1] != way[k][1]:
				if here_at - free_at < window:
					return false
				break
			if here_at - free_at < CLEAR:
				return false
			if is_gate:
				break
	return true


func _make_cut() -> Cut:
	var room := {}
	for siding in sidings:
		room[siding.kind] = TRAIN - siding.taken
	for cut in cuts:
		if cut.mode == Mode.ROLLING and room.has(cut.kind):
			room[cut.kind] -= cut.count
	var kinds := room.keys().filter(func(kind: Goods.Kind) -> bool: return room[kind] > 0)
	if kinds.is_empty():
		return null
	var cut := Cut.new()
	cut.kind = kinds.pick_random()
	if sent >= pairs_from and randf() < minf(0.16 + (sent - pairs_from) * 0.012, 0.45):
		cut.count = 2
	if sent >= triples_from and randf() < minf(0.08 + (sent - triples_from) * 0.008, 0.2):
		cut.count = 3
	cut.count = mini(cut.count, room[cut.kind])
	cut.is_wound = sent >= wound_from and randf() < minf(0.06 + (sent - wound_from) * 0.008, 0.3)
	cut.speed = speed_at(sent) * speed_scale * (WOUND_SPEED if cut.is_wound else 1.0)
	cut.run = -run_in
	cut.tracks.append(plan.entry)
	cut.starts.append(0.0)
	return cut


func _next_switch(cut: Cut) -> int:
	if cut.mode != Mode.ROLLING:
		return -1
	return plan.root if cut.turns.is_empty() else plan.next_switch(cut.turns.back())


# run at which the present track ends. the first switch is at 0
func _end_of(cut: Cut) -> float:
	return 0.0 if cut.turns.is_empty() else cut.starts.back() + cut.tracks.back().length


func _roll(cut: Cut, delta: float) -> void:
	match cut.mode:
		Mode.ROLLING:
			cut.run += cut.speed * delta
			var at := _next_switch(cut)
			if at >= 0:
				if cut.run >= _end_of(cut):
					var turn := at * 2 + points[at]
					cut.starts.append(_end_of(cut))
					cut.turns.append(turn)
					cut.tracks.append(plan.tracks[turn])
			elif cut.wagon(0).y >= YardPlan.GATE:
				_enter(cut, plan.siding_of(cut.turns.back()))
		Mode.PARKING:
			var left := cut.stop - cut.run
			cut.run = minf(cut.run + minf(cut.speed, 0.5 + left * 2.4) * delta, cut.stop)
			if cut.run >= cut.stop:
				cut.mode = Mode.PARKED
				parked.append(cut)


func _enter(cut: Cut, i: int) -> void:
	var siding := sidings[i]
	if cut.kind != siding.kind or siding.taken + cut.count > TRAIN:
		cut.siding = i
		strays.append(cut)
		return
	cut.siding = i
	cut.mode = Mode.PARKING
	cut.stop = cut.starts.back() + cut.tracks.back().run_at(FIRST_SPOT - siding.taken * WAGON)
	siding.taken += cut.count
	siding.train.append(cut)


# only somebody sent the wrong way ever gets here
func _check_crashes() -> void:
	for cut in cuts:
		if cut.mode != Mode.ROLLING or cut in crashed or cut in strays:
			continue
		var nose := cut.wagon(0)
		for other in cuts:
			if other == cut or other.mode != Mode.ROLLING or other in crashed or other in strays:
				continue
			for i in other.count:
				var at := other.wagon(i)
				if at.y > nose.y and Vector2(at.x - nose.x, at.y - nose.y).length() < TOUCH:
					crashed.append_array([cut, other])
					break
			if cut in crashed:
				break


func _work_siding(i: int, delta: float) -> void:
	var siding := sidings[i]
	if siding.is_leaving:
		siding.speed += LEAVE_PULL * delta
		siding.away += siding.speed * delta
		for cut in siding.train:
			if cut.mode == Mode.LEAVING:
				cut.run += siding.speed * delta
		if siding.away > GONE:
			for cut in siding.train.filter(func(one: Cut) -> bool: return one.mode == Mode.LEAVING):
				siding.train.erase(cut)
				cuts.erase(cut)
			siding.is_leaving = false
	elif siding.away > 0.0:
		# the next engine backs in
		siding.away = maxf(siding.away - maxf(siding.away * 3.0, 0.8) * delta, 0.0)
	if siding.taken < TRAIN or siding.is_leaving or siding.away > 0.0:
		return
	if siding.train.any(func(cut: Cut) -> bool: return cut.mode != Mode.PARKED):
		return
	siding.is_leaving = true
	siding.speed = 0.0
	siding.taken = 0
	for cut in siding.train:
		cut.mode = Mode.LEAVING
	sent += 1
	var free := Goods.Kind.values().filter(func(kind: Goods.Kind) -> bool:
		return not sidings.any(func(one: Siding) -> bool: return one.kind == kind))
	siding.kind = free.pick_random()
	departed.append(i)
