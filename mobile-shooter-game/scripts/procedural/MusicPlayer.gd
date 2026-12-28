class_name MusicPlayer
extends Node

# fast wavetable procedural music player: renders bars on a worker thread in a few milliseconds
# using pre-baked harmonic wavetables (zero per-sample sin/exp/pow) and streams stereo audio

enum Voice { BELL, BASS, REED, MARIMBA, LEAD, PAD, PLUCK, BRUSH }

const RATE := AudioSynth.RATE
const BUFFER_LENGTH := 0.4
const KEEP := 6.0
const PEAK := 0.9
const TBL_BITS := 9
const TBL_SIZE := 1 << TBL_BITS # 512
const TBL_MASK := TBL_SIZE - 1

static var _tables: Array[PackedFloat32Array] = []
static var _waves: Dictionary = {}
static var _lock := Mutex.new()

var _player := AudioStreamPlayer.new()
var _playback: AudioStreamGeneratorPlayback
var _bars: Array[Bar] = []
var _origin := 0.0
var _pushed := 0
var _skips := 0
var volume_db := 0.0:
	set(value):
		volume_db = value
		_player.volume_db = value


class Bar:
	var from := 0.0
	var seconds := 0.0
	var notes: Array = []
	var frames: PackedVector2Array
	var task := -1
	var is_dropped := false


func _init(bus: StringName) -> void:
	_ensure_tables()
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = RATE
	stream.buffer_length = BUFFER_LENGTH
	_player.stream = stream
	_player.bus = bus
	add_child(_player)


# builds rich multi-harmonic single-cycle wavetables once (takes < 0.3 ms total)
static func _ensure_tables() -> void:
	if not _tables.is_empty():
		return
	_lock.lock()
	if not _tables.is_empty():
		_lock.unlock()
		return
	var specs := [
		# BELL: sparkling music-box celesta (warm fundamental + glassy upper harmonics)
		[0.74, 0.24, 0.08, 0.16, 0.0, 0.06],
		# BASS: thick round plucked toy bass
		[0.82, 0.28, 0.09, 0.0, 0.0, 0.0],
		# REED: warm chorused accordion/organ
		[0.58, 0.26, 0.22, 0.06, 0.09, 0.0],
		# MARIMBA: cozy resonant wooden bar
		[0.86, 0.14, 0.04, 0.14, 0.0, 0.0],
		# LEAD: warm retro PS1 synth lead
		[0.64, 0.32, 0.20, 0.10, 0.05, 0.0],
		# PAD: velvety soft Rhodes/string chord bed
		[0.82, 0.16, 0.05, 0.0, 0.0, 0.0],
		# PLUCK: bright acoustic/kalimba toy pluck
		[0.72, 0.34, 0.18, 0.06, 0.08, 0.0],
		# BRUSH: pure sine fallback for bass-thump / woodblock percussion
		[1.0, 0.0, 0.0, 0.0, 0.0, 0.0],
	]
	for spec: Array in specs:
		var tbl := PackedFloat32Array()
		tbl.resize(TBL_SIZE)
		for i in TBL_SIZE:
			var a := float(i) * TAU / float(TBL_SIZE)
			var v := 0.0
			for h in spec.size():
				var w: float = spec[h]
				if w != 0.0:
					v += sin(a * float(h + 1)) * w
			tbl[i] = v
		_tables.append(tbl)
	_lock.unlock()


static func get_table(voice: Voice) -> PackedFloat32Array:
	_ensure_tables()
	return _tables[clampi(int(voice), 0, _tables.size() - 1)]


# a note is [seconds_from_bar_start, hz, length, gain, voice] with optional 6th element pan (-1..1)
func feed(from: float, seconds: float, notes: Array) -> void:
	var bar := Bar.new()
	bar.from = from
	bar.seconds = seconds
	bar.notes = notes
	var all := notes.duplicate()
	if not _bars.is_empty() and absf(_bars[-1].from + _bars[-1].seconds - from) < 0.01:
		for note: Array in _bars[-1].notes:
			if note[0] + note[2] > _bars[-1].seconds:
				var rest := note.duplicate()
				rest[0] -= _bars[-1].seconds
				all.append(rest)
	_bars.append(bar)
	bar.task = WorkerThreadPool.add_task(func() -> void:
		if not bar.is_dropped:
			bar.frames = render(all, seconds))
	while _bars[0].from + _bars[0].seconds < _cursor() - KEEP:
		_finish(_bars.pop_front())


func start(at: float) -> void:
	_player.stop()
	_player.volume_db = volume_db
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback
	_origin = at
	_pushed = 0
	_skips = 0
	_push()


func stop() -> void:
	_player.stop()
	_playback = null


func clear() -> void:
	stop()
	for bar in _bars:
		bar.is_dropped = true
	for bar in _bars:
		_finish(bar)
	_bars.clear()


func is_playing() -> bool:
	return _playback != null and _player.playing


func time() -> float:
	if not is_playing() or _playback.get_skips() > _skips:
		return NAN
	return _origin + _player.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()


# renders a bar at `sample_rate` (default RATE=22050 for BEAT BOXX, 11025 for lightweight BGM WAVs)
static func render_mono(notes: Array, seconds: float, sample_rate := RATE) -> PackedFloat32Array:
	_ensure_tables()
	var count := maxi(roundi(seconds * sample_rate), 1)
	var mixed := PackedFloat32Array()
	mixed.resize(count)
	for note: Array in notes:
		var from := roundi(float(note[0]) * sample_rate)
		var gain: float = float(note[3])
		var wave := _wave(float(note[1]), float(note[2]), int(note[4]) as Voice, sample_rate)
		var start_i := maxi(-from, 0)
		var end_i := mini(wave.size(), count - from)
		for i in range(start_i, end_i):
			mixed[from + i] += wave[i] * gain
	var ceiling := PEAK - 0.05
	for i in count:
		var v := mixed[i]
		if v > ceiling:
			v = ceiling
		elif v < -ceiling:
			v = -ceiling
		mixed[i] = v
	return mixed


# fast stereo render used by BEAT BOXX (zero per-sample divisions or trig calls)
static func render(notes: Array, seconds: float) -> PackedVector2Array:
	_ensure_tables()
	var count := maxi(roundi(seconds * RATE), 1)
	var left := PackedFloat32Array()
	var right := PackedFloat32Array()
	left.resize(count)
	right.resize(count)
	for note: Array in notes:
		var from := roundi(float(note[0]) * RATE)
		var gain: float = float(note[3])
		var pan: float = clampf(float(note[5]), -0.7, 0.7) if note.size() >= 6 else 0.0
		var gl := gain * (1.0 - pan * 0.45)
		var gr := gain * (1.0 + pan * 0.45)
		var wave := _wave(float(note[1]), float(note[2]), int(note[4]) as Voice, RATE)
		var start_i := maxi(-from, 0)
		var end_i := mini(wave.size(), count - from)
		for i in range(start_i, end_i):
			var s := wave[i]
			var idx := from + i
			left[idx] += s * gl
			right[idx] += s * gr

	var frames := PackedVector2Array()
	frames.resize(count)
	var ceiling := PEAK - 0.05
	var dl := int(0.017 * RATE)
	for i in count:
		var l := left[i]
		var r := right[i]
		if i >= dl:
			l += right[i - dl] * 0.11
			r += left[i - dl] * 0.11
		frames[i] = Vector2(clampf(l, -ceiling, ceiling), clampf(r, -ceiling, ceiling))
	return frames


# ultra-fast cached single-note synthesis: 1 wavetable lookup + 1 multiplicative decay per sample
static func _wave(hz: float, seconds: float, voice: Voice, sample_rate := RATE) -> PackedFloat32Array:
	var q_dur := maxi(roundi(seconds * 20.0), 1)
	var key := Vector4i(roundi(hz * 4.0), q_dur, int(voice), int(sample_rate))
	_lock.lock()
	if _waves.has(key):
		var cached: PackedFloat32Array = _waves[key]
		_lock.unlock()
		return cached
	_lock.unlock()

	var dur := float(q_dur) * 0.05
	var n := maxi(int(dur * sample_rate), 4)
	var wave := PackedFloat32Array()
	wave.resize(n)
	var tbl: PackedFloat32Array = _tables[clampi(int(voice), 0, _tables.size() - 1)]
	var step := hz * float(TBL_SIZE) / sample_rate

	if voice == Voice.BRUSH:
		if hz < 150.0:
			var ph := 0.0
			var env := 0.85
			var dec := exp(-18.0 / sample_rate)
			var p_step := step
			for i in n:
				var idx := int(ph) & TBL_MASK
				wave[i] = tbl[idx] * env
				ph += p_step
				p_step = maxf(p_step * 0.996, step * 0.55)
				env *= dec
		elif hz < 800.0:
			var ph := 0.0
			var env := 0.82
			var dec := exp(-32.0 / sample_rate)
			for i in n:
				wave[i] = tbl[int(ph) & TBL_MASK] * env
				ph += step
				env *= dec
		else:
			var rng := RandomNumberGenerator.new()
			rng.seed = int(hz) * 19 + n
			var prev := 0.0
			var env := 0.65
			var dec := exp(-28.0 / sample_rate)
			for i in n:
				var r := rng.randf_range(-1.0, 1.0)
				wave[i] = (r - prev * 0.78) * env
				prev = r
				env *= dec
	else:
		var decay_rate := 3.4
		var atk_samples := 28
		var gain := 0.90
		var detune := 0.0
		match voice:
			Voice.BELL:
				decay_rate = 3.8
				atk_samples = 18
				gain = 0.88
			Voice.BASS:
				decay_rate = 3.2
				atk_samples = 24
				gain = 0.96
			Voice.REED:
				decay_rate = 0.9
				atk_samples = 80
				gain = 0.56
				detune = 0.004
			Voice.MARIMBA:
				decay_rate = 6.2
				atk_samples = 14
				gain = 0.94
			Voice.LEAD:
				decay_rate = 1.4
				atk_samples = 40
				gain = 0.78
				detune = 0.0025
			Voice.PAD:
				decay_rate = 0.5
				atk_samples = mini(n / 4, int(0.14 * sample_rate))
				gain = 0.50
				detune = 0.005
			Voice.PLUCK:
				decay_rate = 7.2
				atk_samples = 12
				gain = 0.95
		atk_samples = maxi(atk_samples, 4)
		var rel_samples := maxi(mini(n / 5, int(0.04 * sample_rate)), 4)
		var rel_start := n - rel_samples
		var env := gain
		var dec := exp(-decay_rate / sample_rate)
		var inv_atk := 1.0 / float(atk_samples)
		var inv_rel := 1.0 / float(rel_samples)
		var ph := 0.0
		if detune > 0.0:
			var ph2 := 0.0
			var step2 := step * (1.0 + detune)
			for i in n:
				var s := (tbl[int(ph) & TBL_MASK] + tbl[int(ph2) & TBL_MASK]) * 0.5 * env
				if i < atk_samples:
					s *= float(i) * inv_atk
				elif i >= rel_start:
					s *= float(n - 1 - i) * inv_rel
				wave[i] = s
				ph += step
				ph2 += step2
				env *= dec
		else:
			for i in n:
				var s := tbl[int(ph) & TBL_MASK] * env
				if i < atk_samples:
					s *= float(i) * inv_atk
				elif i >= rel_start:
					s *= float(n - 1 - i) * inv_rel
				wave[i] = s
				ph += step
				env *= dec

	_lock.lock()
	if _waves.size() > 512:
		_waves.clear()
	_waves[key] = wave
	_lock.unlock()
	return wave


func _process(_delta: float) -> void:
	if is_playing():
		_push()


func _exit_tree() -> void:
	clear()


func _cursor() -> float:
	return _origin + _pushed / RATE


func _push() -> void:
	if _playback == null:
		return
	var room := _playback.get_frames_available()
	while room > 0:
		var at := _cursor()
		var bar: Bar = null
		for one in _bars:
			if at >= one.from - 0.5 / RATE and at < one.from + one.seconds - 0.5 / RATE:
				bar = one
		if bar == null:
			var quiet := PackedVector2Array()
			quiet.resize(mini(room, 512))
			for one in _bars:
				if one.from > at:
					quiet.resize(clampi(ceili((one.from - at) * RATE), 1, quiet.size()))
			_playback.push_buffer(quiet)
			_pushed += quiet.size()
			room -= quiet.size()
			continue
		if bar.task >= 0:
			if not WorkerThreadPool.is_task_completed(bar.task) and room < int(BUFFER_LENGTH * RATE * 0.85):
				return
			_finish(bar)
		var first := clampi(roundi((at - bar.from) * RATE), 0, bar.frames.size() - 1)
		var part := bar.frames.slice(first, first + room)
		_playback.push_buffer(part)
		_pushed += part.size()
		room -= part.size()


func _finish(bar: Bar) -> void:
	if bar.task >= 0:
		WorkerThreadPool.wait_for_task_completion(bar.task)
		bar.task = -1
