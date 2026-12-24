class_name CopterBot
extends RefCounted

# flies the way a person does: over what stands in the way, down to a roof, and it looks at the
# gauge only now and then. plays behind the title and in tests

# seconds between two looks at the height, and until it notices that the load has changed
var reflex := 0.18
var notice := 0.35
# share of full speed it dares, and how far it stays above roofs
var haste := 0.8
var room := 0.9
# how many it takes before it heads for the barge
var greed := 5
# how unsteady its thumb is, and how often it dozes off
var shiver := 0.15
var lapse := 0.04

var stick := Vector2.ZERO
var lever := Airlift.HOVER

var _load := 0
var _load_age := 0.0
var _look_left := 0.0
var _doze := 0.0
var _goal: RoofTown.Person
var _shake := Vector2.ZERO


func reset() -> void:
	stick = Vector2.ZERO
	lever = Airlift.HOVER
	_load = 0
	_goal = null
	_doze = 0.0


func think(lift: Airlift, delta: float) -> void:
	if _load != lift.riders.size():
		_load_age += delta
		if _load_age > notice:
			_load = lift.riders.size()
			_load_age = 0.0
	_look_left -= delta
	if _look_left > 0.0:
		return
	_look_left = reflex * randf_range(0.7, 1.4)
	if randf() < lapse * reflex:
		_look_left += randf_range(0.6, 1.4)
		return
	_shake = Vector2(randf_range(-shiver, shiver), randf_range(-shiver, shiver))
	var barge := lift.town.next_barge(lift.s)
	_choose(lift, barge)
	if _goal == null and lift.riders.is_empty():
		# nobody left here, on to the next leg
		barge = lift.town.next_barge(barge.s + barge.half.y)
		_choose(lift, barge)
	var target := Vector2(barge.x, barge.s)
	var ground := barge.top
	if _goal != null:
		target = Vector2(_goal.x, _goal.s)
		ground = _goal.y
		if _goal.mode == RoofTown.Mode.WAITING:
			target = target.lerp(Vector2(_goal.block.x, _goal.block.s), 0.6)
	_steer(lift, target, ground)


func _choose(lift: Airlift, barge: RoofTown.Block) -> void:
	var reach := absf(barge.s - lift.s) / (Airlift.SPEED * haste) + 9.0
	if lift.riders.size() >= greed or (lift.fuel < reach and not lift.riders.is_empty()):
		_goal = null
		return
	if _goal != null and _goal.mode < RoofTown.Mode.SAFE and _goal.mode != RoofTown.Mode.HANGING and _goal.s > lift.s - 6.0:
		return
	_goal = null
	var best := INF
	for person in lift.town.people:
		if person.mode != RoofTown.Mode.WAITING and person.mode != RoofTown.Mode.SWIMMING:
			continue
		if person.s > barge.s + 1.0 or person.s < lift.s - 5.0:
			continue
		var cost := absf(person.s - lift.s) * (1.0 if person.s > lift.s else 1.6) + absf(person.x - lift.x) * 0.6
		if cost < best:
			best = cost
			_goal = person


func _steer(lift: Airlift, target: Vector2, ground: float) -> void:
	var here := Vector2(lift.x, lift.s)
	var away := target - here
	var pick_up := ground + Airlift.BELLY + Airlift.LADDER * 0.6
	var wish_y := pick_up
	var speed := Airlift.SPEED * haste
	var wish := (away * 1.3).limit_length(speed)
	var clear := 0.0
	var is_blocked := false
	# what stands along the way
	var way := wish.normalized()
	for i in 9:
		var spot := here + way * minf(i * 0.6, away.length())
		var top := lift.town.top_at(spot.x, spot.y, Airlift.GIRTH + 0.25)
		clear = maxf(clear, top)
		if i <= 5 and top > lift.y - Airlift.BELLY - 0.15:
			is_blocked = true
	wish_y = maxf(wish_y, clear + Airlift.BELLY + room)
	if is_blocked and away.length() > 0.8:
		wish = -way * 0.6
	var up := (wish_y - lift.y) * 1.5 - lift.lift * 0.45
	lever = clampi(Airlift.HOVER + _load + clampi(roundi(up), -3, 5), 0, Airlift.NOTCHES)
	stick = ((wish + (wish - lift.velocity) * 0.5 - Vector2(lift.wind, 0.0) * 0.8) / Airlift.SPEED + _shake).limit_length(1.0)
