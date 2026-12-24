class_name Drumline
extends RefCounted

# the pins on the barrel, what the drummer makes of them and who still marches along, without nodes.
# time is counted in seconds of music, the barrel turns by beats

signal verse_written(verse: Verse)
signal verse_began(verse: Verse)
signal hit(pin: Pin, grade: Grade, off: float)
signal missed(pin: Pin)
signal strayed(column: int)
signal left(marchers: int)
signal joined(marchers: int)
signal fell_apart

enum Grade { PERFECT, GOOD }

class Pin:
	var column := 0
	var beat := 0.0
	var time := 0.0
	var is_done := false
	# struck in time, so it drops back into the barrel
	var is_hit := false

class Verse:
	var number := 0
	var from := 0.0
	var beat := 0.0
	var bpm := 100.0
	var place := 0
	var length: float:
		get:
			return BEATS * 60.0 / bpm

const COLUMNS := 4
const BEATS := Tunes.BARS * 4
const PERFECT_AT := 0.055
const GOOD_AT := 0.13
const SLOWEST := 92.0
# tempo and number of pins grow with every verse, without end
const FASTER := 3.2
const FEWEST := 2.0
const DENSER := 0.34
const PAIRS_FROM := 3
const MORE_PAIRS := 0.05
const VERSES_PER_PLACE := 2
# bars that are alike, so that a verse can be learnt
const FORM := [0, 1, 0, 2, 0, 1, 0, 2]

const MOST := 12
const START := 9.0
const MISS_COST := 0.42
const STRAY_COST := 0.2
const GAINS := {Grade.PERFECT: 0.04, Grade.GOOD: 0.02}
const POINTS := {Grade.PERFECT: 20, Grade.GOOD: 10}
const STREAK_STEP := 25
const MOST_TIMES := 4

var time := 0.0
var verses: Array[Verse] = []
var pins: Array[Pin] = []
var parade := START
var streak := 0
var longest := 0
var points := 0
var hits := 0
var misses := 0
var is_over := false

var _first_place := 0
var _began := -1


func reset(place: int, lead: float) -> void:
	time = -lead
	verses.clear()
	pins.clear()
	parade = START
	streak = 0
	longest = 0
	points = 0
	hits = 0
	misses = 0
	is_over = false
	_first_place = place
	_began = -1


func marchers() -> int:
	return clampi(ceili(parade), 0, MOST)


func times() -> int:
	return mini(1 + streak / STREAK_STEP, MOST_TIMES)


static func bpm_of(number: int) -> float:
	return SLOWEST + number * FASTER


# seconds of a beat right now
func beat_length() -> float:
	return 60.0 / verse_at(time).bpm


func verse_at(at: float) -> Verse:
	var found := verses[0]
	for verse in verses:
		if verse.from <= at:
			found = verse
	return found


func beat_at(at: float) -> float:
	var verse := verse_at(at)
	return verse.beat + (at - verse.from) * verse.bpm / 60.0


func number() -> int:
	return maxi(_began, 0)


# writes the next verse as long as there is less than one to go
func write() -> void:
	while verses.is_empty() or verses[-1].from < time + 2.0:
		var verse := Verse.new()
		if not verses.is_empty():
			verse.number = verses[-1].number + 1
			verse.from = verses[-1].from + verses[-1].length
			verse.beat = verses[-1].beat + BEATS
		verse.bpm = bpm_of(verse.number)
		verse.place = (_first_place + verse.number / VERSES_PER_PLACE) % Tunes.ALL.size()
		verses.append(verse)
		if verses.size() > 3:
			verses.pop_front()
		_fill(verse)
		verse_written.emit(verse)


func step(delta: float) -> void:
	time += delta
	write()
	var now := verse_at(time)
	if time >= now.from and now.number > _began:
		_began = now.number
		verse_began.emit(now)
	for pin in pins:
		if not pin.is_done and time - pin.time > GOOD_AT:
			pin.is_done = true
			misses += 1
			streak = 0
			missed.emit(pin)
			_lose(MISS_COST)
	while not pins.is_empty() and pins[0].time < time - 1.0:
		pins.pop_front()


func strike(column: int) -> void:
	if is_over:
		return
	for pin in pins:
		if pin.column == column and not pin.is_done and absf(time - pin.time) <= GOOD_AT:
			var off := time - pin.time
			var grade := Grade.PERFECT if absf(off) <= PERFECT_AT else Grade.GOOD
			pin.is_done = true
			pin.is_hit = true
			hits += 1
			streak += 1
			longest = maxi(longest, streak)
			points += POINTS[grade] * times()
			var before := marchers()
			parade = minf(parade + GAINS[grade], MOST)
			hit.emit(pin, grade, off)
			if marchers() > before:
				joined.emit(marchers())
			return
	streak = 0
	strayed.emit(column)
	_lose(STRAY_COST)


func _lose(much: float) -> void:
	if is_over:
		return
	var before := marchers()
	parade -= much
	if marchers() < before:
		left.emit(marchers())
	if parade <= 0.0:
		is_over = true
		fell_apart.emit()


# pins on the strong beats first, then on the others and where the tune has a note
func _fill(verse: Verse) -> void:
	var tune := Tunes.melody(verse.place)
	var bars := {}
	var last := -1
	for bar in Tunes.BARS:
		var form: int = FORM[bar]
		if not bars.has(form):
			bars[form] = _make_bar(verse.number, tune[bar], form == 2, last)
		for note: Array in bars[form]:
			var pin := Pin.new()
			# to begin with, each bar keeps to one drum
			pin.column = bar % COLUMNS if verse.number == 0 and bar < COLUMNS else note[1]
			pin.beat = verse.beat + bar * 4 + note[0] * 0.5
			pin.time = verse.from + (bar * 4 + note[0] * 0.5) * 60.0 / verse.bpm
			pins.append(pin)
			last = pin.column


# a list of [eighth, column]
func _make_bar(level: int, tune: Array, is_fill: bool, last: int) -> Array:
	var wanted := minf(FEWEST + level * DENSER + (1.0 if is_fill else 0.0), Tunes.STEPS)
	var count := floori(wanted) + int(randf() < fposmod(wanted, 1.0))
	var sung := tune.map(func(note: Array) -> int: return note[0])
	var ranked := []
	for step in Tunes.STEPS:
		var weight := randf() * 1.2
		if step % 4 == 0:
			weight += 3.0
		elif step % 2 == 0:
			weight += 1.6
		elif step in sung:
			weight += 0.8
		ranked.append([weight, step])
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var steps := ranked.slice(0, count).map(func(entry: Array) -> int: return entry[1])
	steps.sort()
	var list := []
	var before := -9
	for step: int in steps:
		# close together they go from hand to hand
		var is_left := last >= COLUMNS / 2 if step - before <= 1 else randf() < 0.5
		var column := randi() % 2 + (0 if is_left else 2)
		list.append([step, column])
		if level >= PAIRS_FROM and step % 2 == 0 and randf() < minf((level - PAIRS_FROM + 1) * MORE_PAIRS, 0.5):
			list.append([step, randi() % 2 + (2 if is_left else 0)])
		before = step
		last = column
	return list
