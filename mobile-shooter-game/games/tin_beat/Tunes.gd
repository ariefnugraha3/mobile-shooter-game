class_name Tunes
extends RefCounted

# one rich eight-bar parade arrangement for each of BEAT BOXX's five places.
# generated deterministically from original scales, chords, and fixed seeds

const BARS := 8
# eighths in a bar
const STEPS := 8
const MAJOR := [0, 2, 4, 5, 7, 9, 11]
const MINOR := [0, 2, 3, 5, 7, 8, 10]
# semitones above middle c, scale, chord progression, seed, and secondary accent voice
const ALL := [
	{"root": 0, "scale": MAJOR, "chords": [0, 4, 0, 4, 3, 0, 4, 0], "seed": 22, "color_voice": MusicPlayer.Voice.MARIMBA},
	{"root": 5, "scale": MAJOR, "chords": [0, 3, 0, 4, 0, 3, 4, 0], "seed": 355, "color_voice": MusicPlayer.Voice.PLUCK},
	{"root": 7, "scale": MAJOR, "chords": [0, 5, 3, 4, 0, 5, 4, 0], "seed": 160, "color_voice": MusicPlayer.Voice.MARIMBA},
	{"root": -3, "scale": MINOR, "chords": [0, 3, 0, 4, 5, 3, 4, 0], "seed": 415, "color_voice": MusicPlayer.Voice.LEAD},
	{"root": 2, "scale": MAJOR, "chords": [0, 3, 4, 0, 5, 3, 4, 0], "seed": 379, "color_voice": MusicPlayer.Voice.PLUCK},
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


# rich multi-layered parade music-box bar: sparkling celesta bell lead, warm counter-voice,
# bouncy walking bass, stereo chorused reed chords, soft warm pad, and crisp parade shaker
static func notes(tune: int, bar: int, beat: float) -> Array:
	var entry: Dictionary = ALL[tune]
	var accent_voice: MusicPlayer.Voice = entry.color_voice
	var list := []
	var bar_melody: Array = melody(tune)[bar]
	var chord: int = entry.chords[bar]

	# 1. Main sparkling music-box celesta melody + warm lower harmony doubling on strong beats
	for note: Array in bar_melody:
		var step_idx: int = note[0]
		var degree: int = note[1]
		var t := step_idx * beat * 0.5
		var pan := -0.14 if step_idx % 4 == 0 else 0.14
		list.append([t, _hz(entry, degree + 7), beat * 1.35, 0.25, MusicPlayer.Voice.BELL, pan])
		if step_idx % 2 == 0:
			var sub_deg := degree if accent_voice == MusicPlayer.Voice.LEAD else degree - 2
			list.append([t, _hz(entry, sub_deg), beat * 0.55, 0.085, accent_voice, -pan])

	# 2. Warm velvety chord bed sustaining through the bar
	list.append([0.0, _hz(entry, chord), beat * 3.85, 0.055, MusicPlayer.Voice.PAD, -0.25])
	list.append([0.0, _hz(entry, chord + 4), beat * 3.85, 0.048, MusicPlayer.Voice.PAD, 0.25])

	# 3. Bouncy parade tuba/upright bass + offbeat stereo accordion/reed triad chops
	var next_chord: int = entry.chords[(bar + 1) % BARS]
	for k in 4:
		var t := k * beat
		if k == 0:
			list.append([t, _hz(entry, chord - 7), beat * 0.85, 0.24, MusicPlayer.Voice.BASS, 0.0])
		elif k == 2:
			list.append([t, _hz(entry, chord - 10), beat * 0.80, 0.21, MusicPlayer.Voice.BASS, 0.0])
		else:
			# light passing bass pickup on beat 4 leading smoothly into the next bar's root
			if k == 3:
				var walk := next_chord - 8 if next_chord >= chord else next_chord - 6
				list.append([t + beat * 0.5, _hz(entry, walk), beat * 0.45, 0.14, MusicPlayer.Voice.BASS, 0.0])
			for third in 3:
				var pan := -0.28 + third * 0.28
				list.append([t, _hz(entry, chord + third * 2), beat * 0.42, 0.062, MusicPlayer.Voice.REED, pan])

	# 4. Crisp subtle parade brush/shaker keeping the groove alive without competing with player drums
	for s in STEPS:
		var t := s * beat * 0.5
		if s % 2 == 1:
			list.append([t, 1200.0, 0.055, 0.055, MusicPlayer.Voice.BRUSH, 0.22 if s % 4 == 1 else -0.22])
	return list


# crisp musical 4-beat count-in: bell + woodblock accent on beat 1
static func count_in(beat: float) -> Array:
	var list := []
	for k in 4:
		var t := k * beat
		list.append([t, 1760.0 if k == 0 else 1320.0, 0.10, 0.30 if k == 0 else 0.24, MusicPlayer.Voice.BELL, 0.0])
		list.append([t, 520.0 if k == 0 else 390.0, 0.045, 0.14, MusicPlayer.Voice.BRUSH, 0.0])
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
