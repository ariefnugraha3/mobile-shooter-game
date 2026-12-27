class_name Blaze
extends RefCounted

# one burning house, without nodes: a grid of windows, fire that grows and climbs, and water that
# puts it out. floors count from 0 at the street, columns from the left

signal lit(window: Pane)
signal put_out(window: Pane)
signal burnt_out(window: Pane)
signal burst(window: Pane)
signal saved
signal fell

class Pane:
	var column := 0
	var floor := 0
	# 0 is no fire, 1 is all of it
	var heat := 0.0
	# how much of it is gone already
	var soot := 0.0
	# wet walls don't catch fire
	var wet := 0.0
	var is_gone := false
	# somebody waves from it, until the fire there is out
	var has_person := false
	# paint tins, they burst and set light to everything around
	var has_paint := false

const SMALLEST := Vector2i(3, 3)
const LARGEST := Vector2i(5, 7)
# seconds a small flame takes to fill a window, and a full one to eat it
const GROW_TIME := 9.0
const EAT_TIME := 9.0
# how often a full window sets light to one next to it
const SPREAD_TIME := 10.0
# seconds between fires that start by themselves
const SPARK_TIME := 4.2
# all of that gets faster with every house, without end
const PACE := 1.4
const FASTER := 0.125
const START_HEAT := 0.22
const SPREAD_FROM := 0.45
const PAINT_AT := 0.72
# a store with paint burns slower, so that there is time to get there
const PAINT_SLOW := 0.55
# water takes this much heat away in a second
const COOLING := 1.35
const REACH := 0.95
const DRY_TIME := 7.0
# share of the windows that may be lost
const SPARE := 0.34

var number := 0
var size := SMALLEST
var windows: Array[Pane] = []
# fires that are still going to start by themselves
var sparks := 0
var lost := 0
var limit := 3
var is_over := false
var clock := 0.0
var pace_scale := 1.0
var cooling := COOLING
var dry_time := DRY_TIME
var spare := SPARE
var min_limit := 3
var spark_delta := 0

var _next_spark := 0.0


func apply_difficulty(level: Difficulty.Level) -> void:
	pace_scale = float(Difficulty.pick(level, 0.75, 1.0, 1.3))
	cooling = float(Difficulty.pick(level, 1.75, COOLING, 1.05))
	dry_time = float(Difficulty.pick(level, 9.0, DRY_TIME, 5.5))
	spare = float(Difficulty.pick(level, 0.45, SPARE, 0.25))
	min_limit = int(Difficulty.pick(level, 4, 3, 2))
	spark_delta = int(Difficulty.pick(level, -1, 0, 1))


func setup(which: int) -> void:
	number = which
	size = plan(which)
	windows.clear()
	for floor_number in size.y:
		for column in size.x:
			var one := Pane.new()
			one.column = column
			one.floor = floor_number
			windows.append(one)
	lost = 0
	limit = maxi(min_limit, roundi(windows.size() * spare))
	is_over = false
	clock = 0.0
	sparks = maxi(6 + which + spark_delta, 4)
	_next_spark = 0.4
	for i in mini((which + 1) / 2, 4):
		var home: Pane = windows.pick_random()
		home.has_person = true
	if which >= 3:
		for i in mini(1 + (which - 3) / 4, 3):
			var store: Pane = windows.pick_random()
			store.has_paint = not store.has_person


# houses grow in turns: a floor, then a column
static func plan(which: int) -> Vector2i:
	var grown := SMALLEST
	for i in which:
		if i % 3 == 1:
			grown.x += 1
		else:
			grown.y += 1
	return Vector2i(mini(grown.x, LARGEST.x), mini(grown.y, LARGEST.y))


func pace() -> float:
	return (PACE + number * FASTER) * pace_scale


func at(column: int, floor_number: int) -> Pane:
	if column < 0 or floor_number < 0 or column >= size.x or floor_number >= size.y:
		return null
	return windows[floor_number * size.x + column]


func burning() -> Array[Pane]:
	return windows.filter(func(one: Pane) -> bool: return one.heat > 0.0)


func fires_left() -> int:
	return sparks + burning().size()


# water lands at `hit`, measured in columns and floors, unless there is none
func step(delta: float, hit: Vector2, is_wet: bool) -> void:
	if is_over:
		return
	clock += delta
	for one in windows:
		one.wet = maxf(one.wet - delta / dry_time, 0.0)
		if is_wet:
			var near := 1.0 - smoothstep(0.35, REACH, Vector2(one.column, one.floor).distance_to(hit))
			if near > 0.0:
				_soak(one, near, delta)
		if one.heat > 0.0:
			_burn(one, delta)
	_next_spark -= delta
	if sparks > 0 and _next_spark <= 0.0:
		if _light(_somewhere()):
			sparks -= 1
			_next_spark = SPARK_TIME / pace()
	elif sparks > 0 and burning().is_empty():
		_next_spark = minf(_next_spark, 0.8)
	if lost >= limit:
		is_over = true
		fell.emit()
	elif sparks <= 0 and burning().is_empty():
		is_over = true
		saved.emit()


func _soak(one: Pane, near: float, delta: float) -> void:
	one.wet = minf(one.wet + near * delta * 2.0, 1.0)
	if one.heat <= 0.0:
		return
	one.heat -= near * delta * cooling
	if one.heat <= 0.0:
		one.heat = 0.0
		put_out.emit(one)
		one.has_person = false


func _burn(one: Pane, delta: float) -> void:
	one.heat = minf(one.heat + delta / GROW_TIME * pace() * (PAINT_SLOW if one.has_paint else 1.0), 1.0)
	if one.heat > 0.6:
		one.soot += delta / EAT_TIME * pace()
	if one.has_paint and one.heat > PAINT_AT:
		one.has_paint = false
		burst.emit(one)
		for next in _around(one):
			_light(next)
	if one.heat > SPREAD_FROM and randf() < delta / SPREAD_TIME * pace() * one.heat:
		# flames climb
		var next: Pane = at(one.column, one.floor + 1) if randf() < 0.55 else _around(one).pick_random()
		_light(next)
	if one.soot >= 1.0:
		one.heat = 0.0
		one.is_gone = true
		one.has_person = false
		lost += 1
		burnt_out.emit(one)


func _around(one: Pane) -> Array[Pane]:
	var list: Array[Pane] = []
	for way: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		var next := at(one.column + way.x, one.floor + way.y)
		if next != null:
			list.append(next)
	return list


func _light(one: Pane) -> bool:
	if one == null or one.is_gone or one.heat > 0.0 or one.wet > 0.25:
		return false
	one.heat = START_HEAT
	lit.emit(one)
	return true


func _somewhere() -> Pane:
	var free: Array[Pane] = windows.filter(func(one: Pane) -> bool: return not one.is_gone and one.heat <= 0.0 and one.wet <= 0.25)
	return null if free.is_empty() else free.pick_random()
