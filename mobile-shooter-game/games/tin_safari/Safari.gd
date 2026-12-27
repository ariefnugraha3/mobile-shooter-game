class_name Safari
extends RefCounted

# the animals around the jeep, the camera and what the magazine asks for, without anything drawn.
# x runs to the right, d ahead, y up from the ground. the eye is above 0, 0

signal asked
signal wound(animal: Animal)
signal developed(photo: Photo)
signal missed
signal finished

enum Kind { ELEPHANT, GIRAFFE, LION, CAMEL, CROCODILE, PENGUIN, BEAR, TOUCAN, OWL, FOX }
enum Act { ANY, HOP, SPIN, SING, NAP }
enum Mood { STROLL, STAND, WIND, ACT }

# as they stand: how wide and how high
const SIZES := {
	Kind.ELEPHANT: Vector2(2.5, 2.3), Kind.GIRAFFE: Vector2(1.9, 3.7), Kind.LION: Vector2(2.0, 1.7), Kind.CAMEL: Vector2(2.2, 2.4),
	Kind.CROCODILE: Vector2(2.9, 1.0), Kind.PENGUIN: Vector2(1.0, 1.5), Kind.BEAR: Vector2(2.2, 1.7), Kind.TOUCAN: Vector2(1.3, 1.4),
	Kind.OWL: Vector2(1.1, 1.4), Kind.FOX: Vector2(1.9, 1.2),
}
const EYE := 1.9
const SIDE := 0.82
const TILT := Vector2(-0.24, 0.2)
# half the photo, zoomed out and in
const WIDE := 0.36
const TELE := 0.085

const FILM := 10
const FILM_MOST := 12
const LATE_COST := 3
const CARD_TIME := 15.0
const HURRY := 0.045
const WARN_TIME := 0.85
const ACT_TIME := 1.9
const SHORTER := 0.012
const ACT_LEAST := 0.6
const HERD := 5
const PACE := 0.75
const LIVELIER := 0.016
# from which card on it matters what they do
const ACTS_FROM := 3
const RELOAD := 0.55

# how much of the photo an animal has to fill, and does if it is a good one
const SMALL := 0.3
const FULL := 0.52
const CENTRED := 0.3
const STREAK_STEP := 4
const MOST_TIMES := 5


class Animal:
	var kind := Kind.LION
	var at := Vector2.ZERO
	var goal := 0.0
	# 1 looks to the right
	var side := 1.0
	var mood := Mood.STAND
	var act := Act.ANY
	var left := 0.0
	var clock := 0.0


class Photo:
	var animal: Animal
	var act := Act.ANY
	# 0 is not worth printing
	var stars := 0
	var is_wanted := false
	var film := 0
	var gain := 0
	var text := ""


var kinds: Array = []
var herd: Array[Animal] = []
var film := FILM
var cards := 0
var printed := 0
# cards at this place
var here := 0
var streak := 0
var wish := Kind.LION
var wish_act := Act.ANY
var time_left := 1.0
var yaw := 0.0
var pitch := 0.0
var zoom := 0.0
var is_calm := false
var is_over := false
var start_film := FILM
var film_most := FILM_MOST
var late_cost := LATE_COST
var card_base := CARD_TIME
var hurry := HURRY
var act_base := ACT_TIME
var shorter := SHORTER
var act_least := ACT_LEAST
var acts_from := ACTS_FROM
var pace := PACE
var livelier := LIVELIER

var _reload := 0.0
var _pause := 0.0
var _last_wish := -1


func apply_difficulty(level: Difficulty.Level) -> void:
	start_film = int(Difficulty.pick(level, 14, FILM, 8))
	film_most = int(Difficulty.pick(level, 16, FILM_MOST, 10))
	late_cost = int(Difficulty.pick(level, 2, LATE_COST, 4))
	card_base = float(Difficulty.pick(level, 20.0, CARD_TIME, 11.5))
	hurry = float(Difficulty.pick(level, 0.03, HURRY, 0.065))
	act_base = float(Difficulty.pick(level, 2.5, ACT_TIME, 1.45))
	shorter = float(Difficulty.pick(level, 0.008, SHORTER, 0.018))
	act_least = float(Difficulty.pick(level, 0.9, ACT_LEAST, 0.45))
	acts_from = int(Difficulty.pick(level, 5, ACTS_FROM, 1))
	pace = float(Difficulty.pick(level, 0.55, PACE, 1.0))
	livelier = float(Difficulty.pick(level, 0.01, LIVELIER, 0.024))


func reset(with: Array) -> void:
	film = start_film
	cards = 0
	printed = 0
	streak = 0
	yaw = 0.0
	pitch = 0.0
	zoom = 0.0
	is_calm = false
	is_over = false
	_reload = 0.0
	settle(with)


# other animals, somewhere else
func settle(with: Array) -> void:
	kinds = with
	here = 0
	herd.clear()
	for i in HERD:
		var one := Animal.new()
		one.kind = kinds[i % kinds.size()]
		var tall: float = SIZES[one.kind].y
		one.at.y = randf_range(6.5 + tall * 1.7, 9.5 + tall * 3.6)
		one.at.x = one.at.y * tan(lerpf(-SIDE, SIDE, (i + randf_range(0.15, 0.85)) / HERD) * 0.85)
		one.goal = one.at.x
		one.left = randf_range(0.5, 2.5)
		one.side = [-1.0, 1.0].pick_random()
		herd.append(one)
	time_left = 0.0
	_pause = 1.0


func step(delta: float) -> void:
	_reload -= delta
	for one in herd:
		_move(one, delta)
	if is_over or is_calm:
		return
	if _pause > 0.0:
		_pause -= delta
		if _pause <= 0.0:
			_ask()
		return
	time_left -= delta / card_time()
	if time_left <= 0.0:
		streak = 0
		here += 1
		_pause = 1.0
		_take(late_cost)
		missed.emit()


func has_card() -> bool:
	return _pause <= 0.0 and not is_calm


func card_time() -> float:
	return card_base / (1.0 + cards * hurry)


func act_time(act: Act) -> float:
	return maxf(act_base / (1.0 + cards * shorter), act_least) * (1.5 if act == Act.NAP else 1.0)


func lively() -> float:
	return 1.0 + cards * livelier


func times() -> int:
	return mini(1 + streak / STREAK_STEP, MOST_TIMES)


# half the photo as an angle
func half() -> float:
	return lerpf(WIDE, TELE, zoom)


# by is measured in halves of the photo, so the thumb moves the picture the same at any zoom
func turn(by: Vector2) -> void:
	yaw = clampf(yaw + by.x * half(), -SIDE, SIDE)
	pitch = clampf(pitch + by.y * half(), TILT.x, TILT.y)


# how high its feet are off the ground
static func lift(animal: Animal) -> float:
	return absf(sin(animal.clock * 6.5)) * 0.75 if animal.mood == Mood.ACT and animal.act == Act.HOP else 0.0


# the size it has right now
static func shape(animal: Animal) -> Vector2:
	var size: Vector2 = SIZES[animal.kind]
	return Vector2(size.x, size.y * 0.7) if animal.mood == Mood.ACT and animal.act == Act.NAP else size


# where it is from the middle of the photo, in halves of the photo
func offset(animal: Animal) -> Vector2:
	var far := animal.at.length()
	return Vector2(atan2(animal.at.x, animal.at.y) - yaw, atan((shape(animal).y * 0.5 + lift(animal) - EYE) / far) - pitch) / half()


# how much of the photo it fills
func fill(animal: Animal) -> float:
	var size := shape(animal)
	return atan(maxf(size.x, size.y) * 0.5 / animal.at.length()) / half()


func shoot() -> Photo:
	if is_over or _reload > 0.0 or film <= 0:
		return null
	_reload = RELOAD
	var photo := _judge()
	if photo.is_wanted:
		streak += 1
		printed += 1
		here += 1
		photo.film = 2 if photo.stars == 3 else 1
		photo.gain = (30 * photo.stars + roundi(30.0 * time_left)) * times()
		film = mini(film + photo.film, film_most)
		_pause = 0.8
	else:
		photo.gain = 5 * photo.stars
	developed.emit(photo)
	_take(1)
	return photo


# the animal closest to the middle counts, unless the one that was asked for is in it as well
func _judge() -> Photo:
	var photo := Photo.new()
	for animal in herd:
		var off := offset(animal)
		var size := shape(animal) * 0.5 / animal.at.length() / half()
		if absf(off.x) > 1.0 or absf(off.y) > 1.0:
			continue
		var is_right := has_card() and animal.kind == wish
		var act := animal.act if animal.mood == Mood.ACT else Act.ANY
		var stars := 0
		var text := ""
		if fill(animal) < SMALL:
			text = "TOO SMALL"
		elif absf(off.x) + size.x * 0.6 > 1.0 or absf(off.y) + size.y * 0.6 > 1.0:
			text = "CUT OFF"
		else:
			stars = 1 + int(fill(animal) >= FULL) + int(off.length() < CENTRED)
		if stars > 0 and has_card():
			if animal.kind != wish:
				text = "NOT THE " + Kind.keys()[wish]
			elif wish_act != Act.ANY and act != wish_act:
				text = "WRONG MOMENT"
		var is_wanted := stars > 0 and is_right and text == ""
		var is_better := photo.animal == null or int(is_wanted) * 9 + int(is_right) * 4 + stars > int(photo.is_wanted) * 9 + int(photo.animal.kind == wish) * 4 + photo.stars
		if is_better:
			photo.animal = animal
			photo.act = act
			photo.stars = stars
			photo.text = text
			photo.is_wanted = is_wanted
	if photo.animal == null:
		photo.text = "NOBODY THERE"
	return photo


func _take(amount: int) -> void:
	film = maxi(film - amount, 0)
	if film == 0 and not is_over:
		is_over = true
		finished.emit()


func _ask() -> void:
	cards += 1
	var others := kinds.filter(func(kind: Kind) -> bool: return kind != _last_wish)
	wish = others.pick_random()
	_last_wish = wish
	wish_act = Act.ANY if cards <= acts_from else randi_range(Act.HOP, Act.NAP) as Act
	time_left = 1.0
	# nobody of that kind is in the middle of something long
	for one in herd:
		if one.kind == wish and one.mood in [Mood.STROLL, Mood.STAND]:
			one.left = minf(one.left, randf_range(1.0, 3.0) / lively())
	asked.emit()


func _move(one: Animal, delta: float) -> void:
	one.clock += delta
	one.left -= delta
	if one.mood == Mood.STROLL:
		one.at.x = move_toward(one.at.x, one.goal, pace * lively() * delta)
		if is_equal_approx(one.at.x, one.goal):
			one.left = minf(one.left, 0.3)
	if one.left > 0.0:
		return
	one.clock = 0.0
	match one.mood:
		Mood.WIND:
			one.mood = Mood.ACT
			one.left = act_time(one.act)
		Mood.ACT:
			one.mood = Mood.STROLL
			one.act = Act.ANY
			_wander(one)
		_:
			one.mood = Mood.WIND
			one.left = WARN_TIME
			one.act = randi_range(Act.HOP, Act.NAP) as Act
			if one.kind == wish and wish_act != Act.ANY and randf() < 0.85:
				one.act = wish_act
			wound.emit(one)


func _wander(one: Animal) -> void:
	var reach := one.at.y * tan(SIDE * 0.86)
	one.goal = clampf(one.at.x + randf_range(1.2, 4.0) * [-1.0, 1.0].pick_random(), -reach, reach)
	if absf(one.goal - one.at.x) < 0.5:
		one.goal = one.at.x - signf(one.at.x) * 2.0
	one.side = signf(one.goal - one.at.x)
	# whoever is asked for does not dawdle
	one.left = (randf_range(0.6, 1.6) if one.kind == wish else randf_range(1.4, 3.4)) / lively()
