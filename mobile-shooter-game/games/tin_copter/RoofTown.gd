class_name RoofTown
extends RefCounted

# the flooded street as the copter meets it, without nodes: legs of roofs with people on them, and
# a rescue barge at the end of each. s runs forwards, x to the right, heights are above the water

signal flooded(person: Person)
# out of reach, somebody else will have to fetch them
signal lost(person: Person)

enum Size { BIG, MIDDLE, SMALL, TOWER, BARGE }
enum Mode { WAITING, HANGING, SWIMMING, SAFE }

const HALVES := {
	Size.BIG: Vector2(1.9, 1.6), Size.MIDDLE: Vector2(1.45, 1.3), Size.SMALL: Vector2(1.0, 0.95),
	Size.TOWER: Vector2(0.75, 0.75), Size.BARGE: Vector2(2.5, 2.3),
}
const ROOM := {Size.BIG: 3, Size.MIDDLE: 2, Size.SMALL: 1}
const EDGE := 7.0
const ROW := 7.5
const LEG := 30.0
const LEG_MORE := 1.5
const LEG_MOST := 45.0
const PEOPLE := 3
const PEOPLE_MOST := 7
const BARGE_TOP := 0.8
# laid this far ahead, taken away this far behind
const AHEAD := 56.0
const BEHIND := 17.0
# roofs go under from here on
const SINK_FROM := 24.0
const FLOOD := 0.03
const FLOOD_MORE := 0.006
const CURRENT := 0.45
const WALK := 1.8
const LOOKS := 5

var blocks: Array[Block] = []
var people: Array[Person] = []
# where the barge of each leg lies, the first one is where the copter starts
var barges: Array[Block] = []
var rng := RandomNumberGenerator.new()
var flood_scale := 1.0
var current_scale := 1.0

var _laid := 0


class Block:
	var s := 0.0
	var x := 0.0
	var half := Vector2.ONE
	var top := 0.0
	var size := Size.BIG
	# which of the things of that size it is, and the leg it stands in
	var look := 0
	var leg := 0
	var is_landmark := false

	func holds(at_x: float, at_s: float, margin := 0.0) -> bool:
		return absf(at_x - x) < half.x + margin and absf(at_s - s) < half.y + margin


class Person:
	var s := 0.0
	var x := 0.0
	var y := 0.0
	var mode := Mode.WAITING
	var block: Block
	var leg := 0
	var look := 0
	# counted from the top of the ladder
	var rung := 0
	var since := 0.0
	var is_walking := false


func reset(from: float) -> void:
	rng.randomize()
	blocks.clear()
	people.clear()
	barges.clear()
	_laid = 0
	_add(Size.BARGE, 0.0, from, BARGE_TOP)
	barges.append(blocks[0])
	lay(from)


func step(delta: float, copter_s: float, leg: int) -> void:
	lay(copter_s)
	var flood := (FLOOD + FLOOD_MORE * leg) * flood_scale * delta
	for i in range(blocks.size() - 1, -1, -1):
		var block := blocks[i]
		if block.s < copter_s - BEHIND:
			blocks.remove_at(i)
		elif block.size != Size.BARGE and block.s < copter_s + SINK_FROM:
			block.top -= flood
	for i in range(people.size() - 1, -1, -1):
		var person := people[i]
		person.since += delta
		match person.mode:
			Mode.WAITING:
				person.y = person.block.top
				if person.y < 0.12:
					person.mode = Mode.SWIMMING
					person.since = 0.0
					flooded.emit(person)
			Mode.SWIMMING:
				person.y = 0.0
				person.s -= CURRENT * current_scale * delta
				person.x += sin(person.since * 0.7 + person.look) * 0.25 * delta
				_keep_clear(person)
			Mode.SAFE:
				person.y = person.block.top
		if person.s < copter_s - BEHIND and person.mode != Mode.HANGING:
			people.remove_at(i)
			if person.mode != Mode.SAFE:
				lost.emit(person)


func lay(copter_s: float) -> void:
	while barges.back().s < copter_s + AHEAD:
		_lay_leg()


# the barge that is next when flying forwards
func next_barge(copter_s: float) -> Block:
	for barge in barges:
		if barge.leg > 0 and barge.s + barge.half.y > copter_s:
			return barge
	return barges.back()


# people who can still be fetched before that barge
func waiting(leg: int) -> int:
	var count := 0
	for person in people:
		if person.leg == leg and (person.mode == Mode.WAITING or person.mode == Mode.SWIMMING):
			count += 1
	return count


# the highest thing under this spot
func top_at(x: float, s: float, margin := 0.0) -> float:
	var top := 0.0
	for block in blocks:
		if block.top > top and block.holds(x, s, margin):
			top = block.top
	return top


func _lay_leg() -> void:
	_laid += 1
	var from: float = barges.back().s
	var length := minf(LEG + LEG_MORE * _laid, LEG_MOST)
	var rows := floori((length - 6.0) / ROW)
	var left := mini(PEOPLE + (_laid + 1) / 2, PEOPLE_MOST)
	for r in rows:
		var s := from + 8.0 + r * (length - 14.0) / maxf(rows - 1, 1.0)
		var share := ceili(float(left) / (rows - r))
		left -= share
		_lay_row(s, share)
	_add(Size.BARGE, rng.randf_range(-3.0, 3.0), from + length, BARGE_TOP)
	barges.append(blocks.back())
	if barges.size() > 6:
		barges.pop_front()


# roofs with people first, then something to fly round
func _lay_row(s: float, guests: int) -> void:
	var taken: Array[Vector2] = []
	while guests > 0:
		var size := _pick_size()
		var here := mini(guests, ROOM[size])
		var block := _squeeze_in(size, s, taken, rng.randf_range(1.9, 3.4))
		if block == null:
			block = _squeeze_in(Size.SMALL, s, taken, rng.randf_range(1.9, 3.4))
			here = 1
			if block == null:
				return
		for i in here:
			_seat(block, i, here)
		guests -= here
	for i in 2 if rng.randf() < 0.7 else 1:
		if rng.randf() < 0.45:
			_squeeze_in(Size.TOWER, s, taken, rng.randf_range(4.4, 6.0))
		else:
			_squeeze_in([Size.MIDDLE, Size.SMALL][rng.randi() % 2], s, taken, rng.randf_range(0.9, 3.0))


# nobody floats inside a house
func _keep_clear(person: Person) -> void:
	for block in blocks:
		if block.top > 0.15 and block.holds(person.x, person.s, 0.4):
			person.x = block.x + (1.0 if person.x > block.x else -1.0) * (block.half.x + 0.45)


func _pick_size() -> Size:
	var hard := clampf((_laid - 1) / 9.0, 0.0, 1.0)
	var roll := rng.randf()
	if roll < lerpf(0.65, 0.05, hard):
		return Size.BIG
	return Size.MIDDLE if roll < lerpf(1.0, 0.5, hard) else Size.SMALL


func _squeeze_in(size: Size, s: float, taken: Array[Vector2], top: float) -> Block:
	var half: Vector2 = HALVES[size]
	for attempt in 12:
		var x := rng.randf_range(-EDGE + half.x, EDGE - half.x)
		var is_free := true
		for other in taken:
			if absf(other.x - x) < other.y + half.x + 1.1:
				is_free = false
				break
		if is_free:
			taken.append(Vector2(x, half.x))
			return _add(size, x, s + rng.randf_range(-1.0, 1.0), top)
	return null


func _add(size: Size, x: float, s: float, top: float) -> Block:
	var block := Block.new()
	block.size = size
	block.x = x
	block.s = s
	block.top = top
	block.half = HALVES[size]
	block.look = rng.randi() % 4
	block.leg = _laid
	blocks.append(block)
	return block


func _seat(block: Block, number: int, count: int) -> void:
	var person := Person.new()
	person.block = block
	person.leg = _laid
	person.look = rng.randi() % LOOKS
	person.x = block.x + ((number + 0.5) / count - 0.5) * (block.half.x * 2.0 - 0.6)
	person.s = block.s + rng.randf_range(-0.4, 0.4) * block.half.y
	person.y = block.top
	person.since = rng.randf() * 3.0
	people.append(person)
