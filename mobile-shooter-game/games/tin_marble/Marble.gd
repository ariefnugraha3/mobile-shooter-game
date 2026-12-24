class_name Marble
extends RefCounted

# the marble and the little ones behind it, without nodes. it takes on the spin of the ball on the
# deck as far as its grip allows

signal landed(force: float)
signal knocked(at: Vector3)
signal fell
signal gathered(number: int)
signal scattered(at: Vector3)
signal rang(gate: Course.Slab, brought: int)

const RADIUS := 0.42
const GRAVITY := 19.0
const MOST := 9.0
const GRIP := 13.0
const AIR_GRIP := 2.0
# left alone it rolls on for quite a while
const DRAG := 0.7
# a rolling ball takes some of the push into its spin
const ROLL := 0.7
const GRACE := 0.1
const STEP_UP := 0.34
const DEPTH := 7.0
const RETURN_TIME := 0.7
const SMALL := 0.24
const REACH := 0.85
# distance between the little ones, and how fine the trail is kept
const APART := 0.56
const TRAIL := 0.14

var course := Course.new()
var x := 0.0
var s := 0.0
var y := 0.0
var velocity := Vector2.ZERO
var lift := 0.0
var slab: Course.Slab
var is_down := false
# the little ones that follow, nearest first
var tail: Array[Course.Little] = []
# seconds until it is back on the way after a fall, 0 while it rolls
var away := 0.0

var _trail: Array[Vector3] = []
var _safe := Vector3.ZERO
var _rung := -INF


func reset() -> void:
	course.reset()
	tail.clear()
	_trail.clear()
	away = 0.0
	_rung = -INF
	_put(Vector3(0, 0, 0))
	_safe = Vector3.ZERO


# spin is where the ball on the deck wants to go, in units a second. a hand on it can also brake
func step(delta: float, spin: Vector2, is_held: bool) -> void:
	course.step(delta)
	if away > 0.0:
		away -= delta
		if away <= 0.0:
			away = 0.0
			_put(_safe)
		return
	if slab != null:
		_roll(delta, spin, is_held)
	else:
		velocity = velocity.move_toward(spin.limit_length(MOST), AIR_GRIP * delta) if spin.length() > 0.3 else velocity
		lift -= GRAVITY * delta
	_move(delta)
	_meet_beaters()
	_follow()
	_gather()
	var gate := course.next_gate(_rung)
	if s > Course.gate_at(gate) and slab != null:
		_rung = Course.gate_at(gate) + 0.01
		var brought := tail.size()
		tail.clear()
		rang.emit(gate, brought)
	course.follow(s)


func speed() -> float:
	return velocity.length()


func place() -> Vector3:
	return Vector3(x, y, s)


func _roll(delta: float, spin: Vector2, is_held: bool) -> void:
	var is_driven := is_held or spin.length() > 0.3
	velocity = velocity.move_toward(spin.limit_length(MOST), (GRIP if is_driven else DRAG) * delta)
	velocity -= Vector2(slab.tilt, slab.slope()) * GRAVITY * ROLL * delta


func _move(delta: float) -> void:
	var before := slab
	var to := Vector2(x, s) + velocity * delta
	if before != null and before.kind == Course.Kind.MOVER:
		to.x += before.speed * delta
	if before != null and before.has_rims and before.holds(x, s):
		to = _keep_in(before, to)
	x = to.x
	s = to.y
	y += lift * delta
	var below := course.slab_at(x, s, y + (STEP_UP if lift <= 0.5 else 0.0), GRACE)
	var ground := below.height(x, s) if below != null else -INF
	if below != null and (y <= ground or before != null and y - ground < 0.12 and lift <= 0.0):
		if before == null and lift < -2.5:
			landed.emit(-lift)
			lift *= -0.24
			y = ground + 0.001
			slab = null if lift > 1.0 else below
		else:
			y = ground
			lift = 0.0
			slab = below
		_remember(below)
	elif before != null:
		# off the edge, it keeps what it had
		slab = null
		lift = minf(before.slope() * velocity.y, 0.0)
		if before.kind == Course.Kind.MOVER:
			velocity.x += before.speed
	else:
		_hit_wall()
	is_down = slab != null
	if y < _safe.y - DEPTH:
		_lose()


# the rims have a door at the back and one in front
func _keep_in(on: Course.Slab, to: Vector2) -> Vector2:
	var room := on.half - RADIUS * 0.75
	var hit := 0.0
	if absf(to.x - on.x) > room:
		to.x = on.x + signf(to.x - on.x) * room
		hit = absf(velocity.x)
		velocity.x *= -0.35
	for end: Array in [[on.from, on.enter, -1.0], [on.to, on.leave, 1.0]]:
		var over: float = (to.y - end[0]) * end[2] + RADIUS * 0.75
		if over > 0.0 and absf(to.x - end[1]) > on.door:
			to.y -= over * end[2]
			hit = maxf(hit, absf(velocity.y))
			velocity.y *= -0.35
	if hit > 1.0:
		landed.emit(hit)
	return to


# too low to get up: it stops at the front of the slab
func _hit_wall() -> void:
	var wall := course.slab_at(x, s, y + 1.4)
	if wall != null and wall.height(x, s) > y + STEP_UP:
		s = minf(s, wall.from - 0.05) if s < wall.from + 0.8 else s
		velocity *= 0.2


# where it comes back to: the last solid ground it was well on
func _remember(on: Course.Slab) -> void:
	if on.kind == Course.Kind.MOVER or on.kind == Course.Kind.POCKET or on.tilt != 0.0 or absf(on.slope()) > 0.01:
		return
	if s > on.from + 0.6 and s < on.to - 0.5 and s > _safe.z - 2.0:
		var spot := on.from + minf(1.0, (on.to - on.from) * 0.5)
		for beater in course.beaters:
			if absf(beater.s - spot) < 1.8:
				return
		# beside the corner of a cross piece would be over the edge
		var middle := clampf(x, on.x - on.half + 0.6, on.x + on.half - 0.6) if on.half > 2.0 else on.x
		_safe = Vector3(middle, on.height(middle, spot), spot)


func _meet_beaters() -> void:
	for beater in course.beaters:
		if absf(beater.s - s) > beater.reach + 1.5 or absf(y - beater.y) > 0.9:
			continue
		var here := Vector2(x, s)
		var spot := beater.nearest(here, course.time)
		var gap := here - spot
		if gap.length() < beater.thick + RADIUS:
			var out := gap.normalized() if gap.length() > 0.01 else Vector2.DOWN
			var push := beater.push(spot, course.time)
			here = spot + out * (beater.thick + RADIUS)
			x = here.x
			s = here.y
			var into := (velocity - push).dot(out)
			if into < 0.0:
				velocity -= out * into * 1.35
				if into < -1.2:
					knocked.emit(place())
		# whoever is hit scatters, and everybody behind loses the way
		for i in tail.size():
			var at := trail_at((i + 1) * APART)
			if absf(at.z - beater.s) < beater.reach + 0.6 and beater.nearest(Vector2(at.x, at.z), course.time).distance_to(Vector2(at.x, at.z)) < beater.thick + SMALL:
				scatter(i)
				break


func scatter(from: int) -> void:
	for i in range(from, tail.size()):
		scattered.emit(trail_at((i + 1) * APART))
	tail.resize(from)


func _follow() -> void:
	if _trail.is_empty() or _trail[0].distance_to(place()) > TRAIL:
		_trail.push_front(place())
		var most := ceili((tail.size() + 2) * APART / TRAIL) + 4
		if _trail.size() > most:
			_trail.resize(most)


# this far back along the way it came
func trail_at(back: float) -> Vector3:
	if _trail.is_empty():
		return place()
	var ahead := place()
	var left := back
	for spot in _trail:
		var span := ahead.distance_to(spot)
		if span >= left and span > 0.0:
			return ahead.lerp(spot, left / span)
		left -= span
		ahead = spot
	return ahead


func _gather() -> void:
	for one in course.little:
		if one.is_waiting and absf(one.s - s) < REACH and absf(one.y - y) < 0.7 and Vector2(one.x - x, one.s - s).length() < REACH:
			one.is_waiting = false
			tail.append(one)
			gathered.emit(tail.size())


func _lose() -> void:
	scatter(0)
	away = RETURN_TIME
	fell.emit()


func _put(at: Vector3) -> void:
	x = at.x
	y = at.y
	s = at.z
	velocity = Vector2.ZERO
	lift = 0.0
	slab = course.slab_at(x, s, y + STEP_UP, GRACE)
	is_down = slab != null
	_trail.clear()
