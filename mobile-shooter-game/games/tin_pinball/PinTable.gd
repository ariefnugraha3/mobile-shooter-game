class_name PinTable
extends RefCounted

# one table without nodes: what the ball can hit and what has been hit. x is measured from the
# middle of the cabinet, y from its lower edge upwards. the lane of the plunger runs up the right side

enum Kind { RAIL, SLING, GATE, POST, BUMPER, TOY }

const HALF := 5.0
const HEIGHT := 14.0
const CORNER := 3.0
# left side of the lane. the field lies between it and the left wall
const LANE := 4.1
const LANE_TOP := 10.35
const MIDDLE := (LANE - HALF) * 0.5
const BUMPER_RADIUS := 0.56
const TOY_RADIUS := 0.38
const POST_RADIUS := 0.15
const STAR_RADIUS := 0.42
const HATCH_RADIUS := 0.52
const PIVOT_Y := 2.15
# from the middle to the hinge of a flipper, on the first table and at most
const PIVOT_X := Vector2(2.28, 2.64)
const GUIDE_Y := 4.0


# a wall between two points, or something round when both are the same
class Part:
	var kind := Kind.RAIL
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var radius := 0.0
	var number := 0
	# 1 right after a hit
	var flash := 0.0


var theme := 0
var is_mirrored := false
var parts: Array[Part] = []
var toys: Array[Part] = []
var stars: Array[Vector2] = []
var bumpers: Array[Part] = []
var slings: Array[Part] = []
var toys_up: Array[bool] = []
var stars_lit: Array[bool] = []
var star_flash: Array[float] = []
var hatch := Vector2.ZERO
var pivot_x := PIVOT_X.x
var pivot_min := PIVOT_X.x
var pivot_max := PIVOT_X.y
var pivot_tables := 14.0


func apply_difficulty(level: Difficulty.Level) -> void:
	pivot_min = float(Difficulty.pick(level, PIVOT_X.x, PIVOT_X.x, 2.36))
	pivot_max = float(Difficulty.pick(level, 2.48, PIVOT_X.y, 2.7))
	pivot_tables = float(Difficulty.pick(level, 22.0, 14.0, 10.0))


# number counts the tables climbed
func setup(number: int, first_theme: int) -> void:
	theme = (first_theme + number) % PinThemes.ALL.size()
	is_mirrored = (number / PinThemes.ALL.size()) % 2 == 1
	pivot_x = lerpf(pivot_min, pivot_max, clampf(number / pivot_tables, 0.0, 1.0))
	var entry := PinThemes.ALL[theme]
	for list: Array in [parts, toys, stars, bumpers, slings, toys_up, stars_lit, star_flash]:
		list.clear()
	_cabinet()
	for at: Vector2 in entry.bumpers:
		bumpers.append(_round(Kind.BUMPER, place(at), BUMPER_RADIUS, bumpers.size()))
	for at: Vector2 in entry.toys:
		toys.append(_round(Kind.TOY, place(at), TOY_RADIUS, toys.size()))
		toys_up.append(true)
	for at: Vector2 in entry.posts:
		_round(Kind.POST, place(at), POST_RADIUS, 0)
	for line: Array in entry.walls:
		for i in line.size() - 1:
			_wall(place(line[i]), place(line[i + 1]))
	for at: Vector2 in entry.stars:
		stars.append(place(at))
		stars_lit.append(false)
		star_flash.append(0.0)
	hatch = place(entry.hatch)


# from the layout into the cabinet
func place(at: Vector2) -> Vector2:
	return Vector2(MIDDLE + (-at.x if is_mirrored else at.x), at.y)


func pivot(side: float) -> Vector2:
	return Vector2(MIDDLE + side * pivot_x, PIVOT_Y)


func total() -> int:
	return toys.size() + stars.size()


func done() -> int:
	return toys_up.count(false) + stars_lit.count(true)


func is_open() -> bool:
	return done() == total()


func fade(delta: float) -> void:
	for part in parts:
		part.flash = maxf(part.flash - delta * 5.0, 0.0)
	for i in star_flash.size():
		star_flash[i] = maxf(star_flash[i] - delta * 3.0, 0.0)


func _cabinet() -> void:
	var left := pivot(-1.0)
	var right := pivot(1.0)
	_wall(Vector2(-HALF, GUIDE_Y), Vector2(-HALF, HEIGHT - CORNER))
	_wall(Vector2(HALF, 0), Vector2(HALF, HEIGHT - CORNER))
	_wall(Vector2(-HALF + CORNER, HEIGHT), Vector2(HALF - CORNER, HEIGHT))
	for i in 6:
		var from := Vector2.from_angle(PI * 0.5 * i / 6.0) * CORNER
		var to := Vector2.from_angle(PI * 0.5 * (i + 1) / 6.0) * CORNER
		var middle := Vector2(HALF - CORNER, HEIGHT - CORNER)
		_wall(middle + from, middle + to)
		_wall(Vector2(-middle.x - from.x, middle.y + from.y), Vector2(-middle.x - to.x, middle.y + to.y))
	_wall(Vector2(LANE, 0), Vector2(LANE, LANE_TOP))
	_wall(Vector2(LANE, LANE_TOP), Vector2(HALF, LANE_TOP + 0.6), Kind.GATE)
	_wall(Vector2(-HALF, GUIDE_Y), left + Vector2(-0.05, 0.12))
	_wall(Vector2(LANE, GUIDE_Y), right + Vector2(0.05, 0.12))
	# down to the drain
	_wall(left + Vector2(-0.05, 0.12), left + Vector2(-0.05, -2.2))
	_wall(right + Vector2(0.05, 0.12), right + Vector2(0.05, -2.2))
	for side: float in [-1.0, 1.0]:
		var high := Vector2(MIDDLE + side * 3.5, 6.0)
		var low := Vector2(MIDDLE + side * 3.5, 4.75)
		var tip := Vector2(MIDDLE + side * 2.55, 4.0)
		_wall(high, low)
		_wall(low, tip)
		slings.append(_wall(high, tip, Kind.SLING))


func _wall(a: Vector2, b: Vector2, kind := Kind.RAIL) -> Part:
	var part := Part.new()
	part.kind = kind
	part.a = a
	part.b = b
	parts.append(part)
	return part


func _round(kind: Kind, at: Vector2, radius: float, number: int) -> Part:
	var part := _wall(at, at, kind)
	part.radius = radius
	part.number = number
	return part
