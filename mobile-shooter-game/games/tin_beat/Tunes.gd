class_name Tunes
extends RefCounted

# one tune of eight bars for each place. they are made up here from a scale and a few chords, with
# a fixed seed, so each place always has the same one and none of them belongs to anybody

const BARS := 8
# eighths in a bar
const STEPS := 8
const MAJOR := [0, 2, 4, 5, 7, 9, 11]
const MINOR := [0, 2, 3, 5, 7, 8, 10]
# semitones above middle c, the scale, and a chord for each bar as a step of that scale
const ALL := [
	{"root": 0, "scale": MAJOR, "chords": [0, 4, 0, 4, 3, 0, 4, 0], "seed": 22},
	{"root": 5, "scale": MAJOR, "chords": [0, 3, 0, 4, 0, 3, 4, 0], "seed": 355},
	{"root": 7, "scale": MAJOR, "chords": [0, 5, 3, 4, 0, 5, 4, 0], "seed": 160},
	{"root": -3, "scale": MINOR, "chords": [0, 3, 0, 4, 5, 3, 4, 0], "seed": 415},
	{"root": 2, "scale": MAJOR, "chords": [0, 3, 4, 0, 5, 3, 4, 0], "seed": 379},
]
const RHYTHMS := [[0, 2, 4, 6], [0, 2, 3, 4, 6], [0, 3, 4, 6], [0, 1, 2, 4, 6], [0, 2, 4, 5, 6]]
const LAST := [0, 2, 4]
const MIDDLE_C := 261.63

static var _known: Dictionary = {}


# for each bar a list of [step, height in the scale]
static func melody(tune: int) -> Array:
	if not _known.has(tune):
		_known[tune] = _compose(ALL[tune])
	return _known[tune]


static func _compose(entry: Dictionary) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = entry.seed
	var rhythms := []
	for i in 3:
		rhythms.append(RHYTHMS[rng.randi() % RHYTHMS.size()])
	var bars := []
	var at := 4
	for bar in BARS:
		# the first two bars come back in the middle
		if bar == 4 or bar == 5:
			bars.append(_moved(bars[bar - 4], entry.chords[bar - 4], entry.chords[bar]))
			at = bars[bar][-1][1]
			continue
		var steps: Array = LAST if bar == BARS - 1 else rhythms[[0, 1, 0, 2, 0, 1, 2, 2][bar]]
		var notes := []
		for step: int in steps:
			if step % 4 == 0:
				at = _chord_tone(entry.chords[bar], at + rng.randi_range(-2, 2))
			else:
				at = clampi(at + (1 if rng.randf() < 0.5 else -1), -1, 9)
			notes.append([step, at])
		if bar == BARS - 1:
			notes[-1][1] = 0 if at < 4 else 7
		bars.append(notes)
	return bars


# everything the music box plays in a bar, as MusicPlayer wants it
static func notes(tune: int, bar: int, beat: float) -> Array:
	var entry: Dictionary = ALL[tune]
	var list := []
	for note: Array in melody(tune)[bar]:
		list.append([note[0] * beat * 0.5, _hz(entry, note[1] + 7), 0.9, 0.34, MusicPlayer.Voice.BELL])
	var chord: int = entry.chords[bar]
	for k in 4:
		if k % 2 == 0:
			list.append([k * beat, _hz(entry, chord - (7 if k == 0 else 10)), 0.5, 0.3, MusicPlayer.Voice.BASS])
		else:
			for third in 3:
				list.append([k * beat, _hz(entry, chord + third * 2), 0.24, 0.075, MusicPlayer.Voice.REED])
	return list


# four ticks to find the beat
static func count_in(beat: float) -> Array:
	var list := []
	for k in 4:
		list.append([k * beat, 1760.0 if k == 0 else 1320.0, 0.07, 0.4, MusicPlayer.Voice.BELL])
	return list


static func _hz(entry: Dictionary, height: int) -> float:
	var octave := floori(height / 7.0)
	return MIDDLE_C * pow(2.0, (entry.root + entry.scale[height - octave * 7] + octave * 12) / 12.0)


static func _chord_tone(chord: int, near: int) -> int:
	var best := chord
	for octave in [-7, 0, 7]:
		for third in 3:
			var tone: int = chord + third * 2 + octave
			if tone >= -1 and tone <= 9 and absi(tone - near) < absi(best - near):
				best = tone
	return best


# the same figure over another chord
static func _moved(bar: Array, from: int, to: int) -> Array:
	var list := []
	for note: Array in bar:
		list.append([note[0], clampi(note[1] + to - from, -1, 9) if note[0] % 4 else _chord_tone(to, note[1])])
	return list
