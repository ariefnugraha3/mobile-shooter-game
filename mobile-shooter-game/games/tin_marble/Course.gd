class_name Course
extends RefCounted

# the way above the clouds, without nodes: slabs one after the other, what swings across them, and
# the little marbles that wait on them. x to the right, s forwards, y up

enum Kind { FLOOR, GATE, MOVER, POCKET }
enum Beat { HAMMER, SPINNER }
enum Piece { STRAIGHT, SIDE, SLOPE, GAP, HAMMER, TILT, MOVER, SPINNER }

# legs laid ahead of the one being rolled
const AHEAD := 2
const KEEP := 16.0
# half the width of the way at first and in the long run
const HALF := Vector2(1.7, 0.86)
const EASE_LEGS := 9.0
const RIMS_UNTIL := 2
# from which leg on each piece turns up, and how often
const PIECES := {
	Piece.STRAIGHT: [0, 2.0], Piece.SIDE: [0, 3.0], Piece.SLOPE: [0, 2.0], Piece.GAP: [1, 2.0],
	Piece.HAMMER: [2, 2.0], Piece.TILT: [3, 1.6], Piece.MOVER: [4, 1.8], Piece.SPINNER: [5, 1.5],
}
const GATE_LENGTH := 4.0
const GATE_HALF := 1.9

var slabs: Array[Slab] = []
var beaters: Array[Beater] = []
var little: Array[Little] = []
# where to roll, in order
var line: Array[Mark] = []
var gates: Array[Slab] = []
var time := 0.0

var _x := 0.0
var _s := 0.0
var _y := 0.0
var _legs := 0


class Slab:
	var kind := Kind.FLOOR
	var leg := 0
	var from := 0.0
	var to := 0.0
	var x := 0.0
	var half := 1.0
	# height at both ends, and how much it rises to the right
	var low := 0.0
	var high := 0.0
	var tilt := 0.0
	# rims all around, with a way in at the back and a way out in front
	var has_rims := false
	var enter := 0.0
	var leave := 0.0
	var door := 0.0
	# a mover goes from side to side
	var swing := 0.0
	var pace := 0.0
	var phase := 0.0
	var speed := 0.0
	var _rest := 0.0

	func move(at: float) -> void:
		if kind == Kind.MOVER:
			x = at_time(at)
			speed = cos(at * pace + phase) * swing * pace

	func at_time(at: float) -> float:
		return _rest + sin(at * pace + phase) * swing

	func slope() -> float:
		return (high - low) / (to - from)

	func height(at_x: float, at_s: float) -> float:
		return low + slope() * (clampf(at_s, from, to) - from) + tilt * clampf(at_x - x, -half, half)

	func holds(at_x: float, at_s: float, grace := 0.0) -> bool:
		return at_s >= from - grace and at_s <= to + grace and absf(at_x - x) <= half + grace


class Beater:
	var kind := Beat.HAMMER
	var x := 0.0
	var s := 0.0
	var y := 0.0
	# how far the hammer swings, or how long an arm of the spinner is
	var reach := 1.0
	var pace := 1.0
	var phase := 0.0
	var thick := 0.42

	func angle(at: float) -> float:
		return at * pace + phase

	func head(at: float) -> Vector2:
		return Vector2(x + sin(angle(at)) * reach, s)

	# the spot of it that is closest to a point
	func nearest(point: Vector2, at: float) -> Vector2:
		if kind == Beat.HAMMER:
			return head(at)
		var arm := Vector2.from_angle(angle(at)) * reach
		return Geometry2D.get_closest_point_to_segment(point, Vector2(x, s) - arm, Vector2(x, s) + arm)

	func push(point: Vector2, at: float) -> Vector2:
		if kind == Beat.HAMMER:
			return Vector2(cos(angle(at)) * reach * pace, 0)
		return (point - Vector2(x, s)).orthogonal() * -pace


class Little:
	var x := 0.0
	var s := 0.0
	var y := 0.0
	var is_waiting := true
	var look := 0
	var slab: Slab


# a spot on the way: fast enough for a gap, slow enough for a corner, and when it is safe to go on
class Mark:
	var x := 0.0
	var s := 0.0
	var least := 0.0
	var most := INF
	var slab: Slab
	var mover: Slab
	var beater: Beater


func reset() -> void:
	slabs.clear()
	beaters.clear()
	little.clear()
	line.clear()
	gates.clear()
	time = 0.0
	_x = 0.0
	_s = -5.0
	_y = 0.0
	_legs = 0
	_floor(9.0, half_for(0) + 0.3)
	for i in AHEAD:
		_grow()


func step(delta: float) -> void:
	time += delta
	for slab in slabs:
		slab.move(time)


# lays on ahead and forgets what lies far behind. true when something was laid
func follow(s: float) -> bool:
	while not slabs.is_empty() and slabs[0].to < s - KEEP:
		slabs.pop_front()
	while not beaters.is_empty() and beaters[0].s < s - KEEP:
		beaters.pop_front()
	while not little.is_empty() and little[0].s < s - KEEP:
		little.pop_front()
	while not line.is_empty() and line[0].s < s - KEEP:
		line.pop_front()
	if next_gate(s).leg < _legs - AHEAD + 1:
		return false
	_grow()
	return true


func next_gate(s: float) -> Slab:
	for gate in gates:
		if gate_at(gate) > s:
			return gate
	return gates.back()


static func gate_at(gate: Slab) -> float:
	return (gate.from + gate.to) * 0.5


# the highest slab under this spot that is not above the marble's feet
func slab_at(x: float, s: float, y: float, grace := 0.0) -> Slab:
	var best: Slab = null
	for slab in slabs:
		if slab.from > s + 1.0:
			break
		if slab.holds(x, s, grace) and slab.height(x, s) <= y and (best == null or slab.height(x, s) > best.height(x, s)):
			best = slab
	return best


var rims_until := RIMS_UNTIL
var hazard_scale := 1.0


func apply_difficulty(level: Difficulty.Level) -> void:
	rims_until = int(Difficulty.pick(level, 4, RIMS_UNTIL, 1))
	hazard_scale = float(Difficulty.pick(level, 0.75, 1.0, 1.3))


static func half_for(leg: int) -> float:
	return lerpf(HALF.y, HALF.x, exp(-leg / EASE_LEGS))


func legs() -> int:
	return _legs


func _grow() -> void:
	var leg := _legs
	var count := 4 + mini((leg + 1) / 2, 6)
	var last := Piece.STRAIGHT
	for i in count:
		var piece := _roll(leg, last)
		# everything new is shown once right away
		if i == 1:
			for kind: Piece in PIECES:
				if PIECES[kind][0] == leg and leg > 0:
					piece = kind
		_lay(piece, leg)
		last = piece
	_gate(leg)
	_legs += 1


func _roll(leg: int, last: Piece) -> Piece:
	var total := 0.0
	for kind: Piece in PIECES:
		if PIECES[kind][0] <= leg and kind != last:
			total += PIECES[kind][1]
	var left := randf() * total
	for kind: Piece in PIECES:
		if PIECES[kind][0] <= leg and kind != last:
			left -= PIECES[kind][1]
			if left <= 0.0:
				return kind
	return Piece.STRAIGHT


func _lay(piece: Piece, leg: int) -> void:
	var half := half_for(leg)
	var hard := 1.0 - exp(-leg / 9.0)
	match piece:
		Piece.STRAIGHT:
			_strew(_floor(randf_range(6.0, 9.0), half), leg)
		Piece.SIDE:
			_strew(_floor(randf_range(3.5, 5.5), half), leg)
			var way := -signf(_x) if absf(_x) > 5.0 else (1.0 if randf() < 0.5 else -1.0)
			var far := way * randf_range(3.2, 5.2)
			var cross := _floor(half * 2.0, half + absf(far) * 0.5, 0.0, _x + far * 0.5)
			line.pop_back()
			_mark(_x, (cross.from + cross.to) * 0.5, cross).most = 2.0
			_x += far
			_mark(_x, (cross.from + cross.to) * 0.5, cross).most = 2.0
			cross.leave = _x
			_floor(3.0, half)
		Piece.SLOPE:
			_floor(randf_range(5.5, 8.0), half, -randf_range(1.4, 2.6) if randf() < 0.65 else randf_range(0.9, 1.5))
			_floor(2.5, half)
		Piece.GAP:
			_floor(5.0, half)
			var need := lerpf(3.0, 5.4, hard)
			var drop := randf_range(0.7, 1.0)
			line.back().least = need + 1.1
			_y -= drop
			_s += need * sqrt(2.0 * drop / Marble.GRAVITY) * 0.94
			_floor(6.0, half + 0.25)
		Piece.HAMMER:
			var slab := _floor(7.0, half + 0.1)
			var beater := Beater.new()
			beater.reach = half + 1.5
			beater.pace = lerpf(1.7, 3.0, hard) * hazard_scale * randf_range(0.9, 1.1)
			_beat(beater, slab, 0.6)
		Piece.TILT:
			var slab := _floor(randf_range(5.5, 7.5), half + 0.2)
			slab.tilt = (1.0 if randf() < 0.5 else -1.0) * lerpf(0.09, 0.22, hard) * hazard_scale
			slab.has_rims = false
			_strew(slab, leg)
			_floor(2.5, half)
		Piece.MOVER:
			var before := _floor(4.0, half + 0.1)
			_s += 0.25
			var mover := _floor(3.0, half + 0.15)
			mover.kind = Kind.MOVER
			mover._rest = mover.x
			mover.swing = lerpf(1.5, 2.6, hard)
			mover.pace = lerpf(1.1, 1.9, hard) * hazard_scale
			mover.phase = randf() * TAU
			mover.has_rims = false
			line.pop_back()
			line.back().mover = mover
			line.back().s = before.to - 0.7
			_s += 0.25
			var after := _floor(4.0, half + 0.25)
			line.pop_back()
			var off := _mark(_x, after.from + 1.0, after)
			off.mover = mover
			_mark(_x, after.to, after)
		Piece.SPINNER:
			var slab := _floor(7.4, 2.7)
			slab.has_rims = false
			var beater := Beater.new()
			beater.kind = Beat.SPINNER
			beater.reach = 2.3
			beater.thick = 0.2
			beater.pace = lerpf(0.9, 1.7, hard) * hazard_scale * (1.0 if randf() < 0.5 else -1.0)
			_beat(beater, slab, 0.5)
			_strew(slab, leg)


# a slab from here on, straight ahead
func _floor(length: float, half: float, rise := 0.0, x := INF) -> Slab:
	var slab := Slab.new()
	slab.leg = _legs
	slab.from = _s
	slab.to = _s + length
	slab.x = _x if x == INF else x
	slab.half = half
	slab.low = _y
	slab.high = _y + rise
	slab.has_rims = _legs < rims_until
	slab.enter = _x
	slab.leave = _x
	slab.door = half_for(_legs)
	slab.phase = randf()
	slabs.append(slab)
	_s = slab.to
	_y = slab.high
	_mark(_x, slab.to - 0.3, slab)
	return slab


func _mark(x: float, s: float, slab: Slab) -> Mark:
	var mark := Mark.new()
	mark.x = x
	mark.s = s
	mark.slab = slab
	line.append(mark)
	return mark


func _beat(beater: Beater, slab: Slab, share: float) -> void:
	beater.x = slab.x
	beater.s = lerpf(slab.from, slab.to, share)
	beater.y = slab.height(slab.x, beater.s)
	beater.phase = randf() * TAU
	beaters.append(beater)
	var end: Mark = line.pop_back()
	_mark(slab.x, beater.s - (1.5 if beater.kind == Beat.HAMMER else 3.1), slab).beater = beater
	line.append(end)


# little marbles near the edge, now and then on a ledge of their own
func _strew(slab: Slab, leg: int) -> void:
	var side := 1.0 if randf() < 0.5 else -1.0
	if leg > 0 and randf() < 0.4 and slab.to - slab.from > 4.4 and slab.tilt == 0.0:
		var ledge := Slab.new()
		ledge.kind = Kind.POCKET
		ledge.leg = leg
		ledge.from = slab.from + 1.4
		ledge.to = ledge.from + 2.2
		ledge.half = 0.62
		ledge.x = slab.x + side * (slab.half + ledge.half)
		ledge.low = slab.height(slab.x, ledge.from)
		ledge.high = slab.height(slab.x, ledge.to)
		ledge.phase = randf()
		slabs.insert(slabs.size() - 1, ledge)
		slab.has_rims = false
		for i in 2:
			_drop_little(ledge, ledge.x + side * 0.1, ledge.from + 0.7 + i * 0.8)
		return
	var count := randi_range(1, 3)
	for i in count:
		var s := slab.from + 1.2 + i * 1.1
		if s < slab.to - 0.6:
			_drop_little(slab, slab.x + side * (slab.half - 0.5), s)


func _drop_little(slab: Slab, x: float, s: float) -> void:
	var one := Little.new()
	one.x = x
	one.s = s
	one.y = slab.height(x, s)
	one.look = randi() % 4
	one.slab = slab
	little.append(one)


func _gate(leg: int) -> void:
	_floor(3.0, half_for(leg))
	var gate := _floor(GATE_LENGTH, GATE_HALF)
	gate.kind = Kind.GATE
	gates.append(gate)
	if gates.size() > AHEAD + 3:
		gates.pop_front()
