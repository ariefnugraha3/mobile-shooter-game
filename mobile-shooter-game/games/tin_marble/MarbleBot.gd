class_name MarbleBot
extends RefCounted

# rolls the way a person does: looks at the next spot, waits for what swings, and fetches the
# little ones when it dares. plays behind the title and in tests

# seconds between two looks
var reflex := 0.12
# share of full speed it dares, and how unsteady its thumb is
var haste := 0.72
var wobble := 0.08
# how often it dozes off, and how close to the edge it goes for a little one
var lapse := 0.03
var greed := 0.8

# how hard it brakes, twice that in units per second squared
const BRAKE := 11.0

var spin := Vector2.ZERO

var _look_left := 0.0
var _goal: Course.Little
var _going: Course.Mark
var _passed: Course.Mark
var _skip: Array[Course.Little] = []


func reset() -> void:
	spin = Vector2.ZERO
	_look_left = 0.0
	_goal = null
	_going = null
	_passed = null
	_skip.clear()


func think(marble: Marble, delta: float) -> void:
	_look_left -= delta
	if _look_left > 0.0:
		return
	_look_left = reflex * randf_range(0.7, 1.3)
	if randf() < lapse * reflex:
		_look_left += randf_range(0.4, 1.0)
		return
	var mark := _next_mark(marble)
	if _passed == null and mark != null:
		# after a fall it starts from where it is put down
		for old in marble.course.line:
			if old.s < marble.s + 0.25:
				_passed = old
		mark = _next_mark(marble)
	if marble.away > 0.0 or mark == null:
		spin = Vector2.ZERO
		_going = null
		_passed = null
		return
	var top := Marble.MOST * haste
	var way := Vector2(mark.x - marble.x, mark.s - marble.s)
	var on := marble.slab
	if on != null and on.kind == Course.Kind.MOVER:
		_ride(marble, mark, on)
	elif mark.mover != null and way.y > 0.0 and (on == null or mark.slab != on):
		# across the crack onto the mover
		spin = Vector2((mark.mover.x - marble.x) * 1.5, 3.2)
	elif (mark.mover != null or mark.beater != null) and _going != mark and _must_wait(marble, mark, way):
		# rolls up to the spot and stands there
		spin = way.normalized() * minf(top, sqrt(maxf(way.length() - 0.15, 0.0) * 9.0))
	else:
		if way.length() < 1.2 or mark.beater != null and way.length() < 3.0:
			_going = mark
		_roll_on(marble, mark, way, top)
	spin += Vector2(randf_range(-wobble, wobble), randf_range(-wobble, wobble)) * maxf(spin.length(), 1.0)


func _roll_on(marble: Marble, mark: Course.Mark, way: Vector2, top: float) -> void:
	var little := _little_near(marble, mark)
	if little != null:
		way = Vector2(little.x - marble.x, little.s - marble.s)
		spin = way.normalized() * minf(top, 1.2 + way.length())
		return
	var pace := top
	if mark.least > 0.0:
		pace = clampf(top, mark.least, mark.least + 1.0) if way.y < 4.5 else minf(top, 3.5)
	# brakes in time for a corner
	for next in marble.course.line:
		if next.most < INF and next.s > marble.s - 1.5 and next.s < marble.s + 6.0:
			var far := Vector2(next.x - marble.x, next.s - marble.s).length() if next.slab == marble.slab else next.s - marble.s
			if far > 0.3:
				pace = minf(pace, sqrt(far * BRAKE + next.most * next.most))
	# back to the middle first while the way is straight
	var wish := Vector2(way.x * 2.4, maxf(way.y, 0.6)) if mark.most == INF else way
	if marble.slab != null and marble.slab.tilt != 0.0:
		wish.x += signf(marble.slab.tilt) * way.length() * 0.35
	spin = wish.normalized() * pace


# velocities on a mover are measured against it, so standing still means going along
func _ride(marble: Marble, mark: Course.Mark, mover: Course.Slab) -> void:
	var front := mover.to - 0.55 - marble.s
	if _going != mark:
		var x := mover.at_time(marble.course.time + 0.3 + maxf(front, 0.0) / 4.0) + marble.x - mover.x
		if absf(x - mark.x) < mark.slab.half - 0.5 and front < 1.6:
			_going = mark
	if _going == mark:
		spin = Vector2(-mover.speed * 0.8, 4.2)
	else:
		spin = Vector2((mover.x - marble.x) * 2.0, clampf(front, -1.0, 1.0) * 2.4)


func _next_mark(marble: Marble) -> Course.Mark:
	var line := marble.course.line
	for i in range(line.find(_passed) + 1, line.size()):
		var mark := line[i]
		# a corner has to be reached, anything else only passed
		var is_there := Vector2(mark.x - marble.x, mark.s - marble.s).length() < 0.6 if mark.most < INF else mark.s < marble.s + 0.25
		is_there = is_there or mark.slab.to < marble.s - 0.4
		if not is_there:
			return mark
		_passed = mark
	return null


func _must_wait(marble: Marble, mark: Course.Mark, way: Vector2) -> bool:
	if mark.beater != null:
		var beater := mark.beater
		if way.length() > 3.0:
			return false
		# is it out of the way by the time the marble gets there
		var pace := maxf(marble.velocity.y, 0.0)
		for k in 9:
			var spot := Vector2(mark.x, beater.s - 1.1 + k * 0.32) if beater.kind == Course.Beat.HAMMER else Vector2(mark.x, beater.s - 2.4 + k * 0.6)
			var far := maxf(spot.y - marble.s, 0.0)
			var later := (sqrt(pace * pace + 2.0 * Marble.GRIP * far) - pace) / Marble.GRIP
			if beater.nearest(spot, marble.course.time + later).distance_to(spot) < beater.thick + Marble.RADIUS + 0.12:
				return true
		return false
	var x := mark.mover.at_time(marble.course.time + 0.3 + maxf(way.y, 0.0) / 3.0)
	return way.length() > 0.8 or absf(x - mark.x) > mark.mover.half - 0.5


func _little_near(marble: Marble, mark: Course.Mark) -> Course.Little:
	if mark.beater != null and mark.s - marble.s < 1.5 or mark.mover != null:
		return null
	if _goal != null and _goal.is_waiting and _is_near(_goal, marble.slab) and _goal.s > marble.s - 0.7:
		return _goal
	_goal = null
	for one in marble.course.little:
		if one.is_waiting and _is_near(one, marble.slab) and one.s > marble.s + 0.3 and one.s < marble.s + 4.0 and one.s < mark.s + 0.5 and one not in _skip:
			if randf() > greed:
				_skip.append(one)
				continue
			_goal = one
			return one
	return null


# on the slab it rolls on, or on a ledge beside it
func _is_near(one: Course.Little, on: Course.Slab) -> bool:
	return on != null and (one.slab == on or one.slab.kind == Course.Kind.POCKET and one.slab.from > on.from and one.slab.to < on.to)
