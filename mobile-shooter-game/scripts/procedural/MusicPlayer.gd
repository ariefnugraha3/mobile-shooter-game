class_name MusicPlayer
extends Node

# plays music that is made up as it goes along. a game feeds it bar after bar as lists of notes, each
# is mixed on another thread and pushed out without a gap. time() is what can be heard right now,
# so a game can keep its beat with it

enum Voice { BELL, BASS, REED }

const RATE := AudioSynth.RATE
const BUFFER_LENGTH := 0.4
# bars this old are forgotten, a pause may step back a little
const KEEP := 6.0
const PEAK := 0.9

static var _waves: Dictionary = {}
static var _lock := Mutex.new()

var _player := AudioStreamPlayer.new()
var _playback: AudioStreamGeneratorPlayback
var _bars: Array[Bar] = []
# seconds of music at the start and at the next frame to push
var _origin := 0.0
var _pushed := 0
var _skips := 0


class Bar:
	var from := 0.0
	var seconds := 0.0
	var notes: Array = []
	var frames: PackedVector2Array
	var task := -1
	var is_dropped := false


func _init(bus: StringName) -> void:
	var stream := AudioStreamGenerator.new()
	stream.mix_rate = RATE
	stream.buffer_length = BUFFER_LENGTH
	_player.stream = stream
	_player.bus = bus
	add_child(_player)


# a note is [seconds from the start of the bar, hz, length, gain, voice]. bars follow each other
func feed(from: float, seconds: float, notes: Array) -> void:
	var bar := Bar.new()
	bar.from = from
	bar.seconds = seconds
	bar.notes = notes
	var all := notes.duplicate()
	# what still rings from the bar before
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


# from this second of the music on
func start(at: float) -> void:
	_player.stop()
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
	# those that wait for a thread are not worth waiting for
	for bar in _bars:
		bar.is_dropped = true
	for bar in _bars:
		_finish(bar)
	_bars.clear()
	_waves.clear()


func is_playing() -> bool:
	return _playback != null and _player.playing


# nan once it lost its place, after the app hung for a while. start it again then
func time() -> float:
	if not is_playing() or _playback.get_skips() > _skips:
		return NAN
	return _origin + _player.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()


# all notes of a bar in one go, slow enough to be kept off the main thread
static func render(notes: Array, seconds: float) -> PackedVector2Array:
	var count := roundi(seconds * RATE)
	var mixed := PackedFloat32Array()
	mixed.resize(count)
	for note: Array in notes:
		var from := roundi(note[0] * RATE)
		var gain: float = note[3]
		var wave := _wave(note[1], note[2], note[4])
		for i in range(maxi(-from, 0), mini(wave.size(), count - from)):
			mixed[from + i] += wave[i] * gain
	var frames := PackedVector2Array()
	frames.resize(count)
	for i in count:
		var value := clampf(mixed[i], -PEAK, PEAK)
		frames[i] = Vector2(value, value)
	return frames


# the same few notes come again and again, so each is worked out once
static func _wave(hz: float, seconds: float, voice: Voice) -> PackedFloat32Array:
	var key := Vector3i(roundi(hz * 10.0), roundi(seconds * 100.0), voice)
	_lock.lock()
	if not _waves.has(key):
		var wave := PackedFloat32Array()
		wave.resize(int(seconds * RATE))
		var turn := hz / RATE
		for i in wave.size():
			var phase := fposmod(i * turn, 1.0)
			var fade := 1.0 - float(i) / wave.size()
			var value := 1.0 - 4.0 * absf(phase - 0.5)
			match voice:
				Voice.BELL:
					# a second tone high up that dies away at once
					fade *= fade
					value = value * 0.8 + sin(i * turn * TAU * 4.0) * 0.4 * fade * fade
				Voice.REED:
					value = 0.6 if phase < 0.5 else -0.6
			wave[i] = value * fade * minf(i / 40.0, 1.0)
		_waves[key] = wave
	var found: PackedFloat32Array = _waves[key]
	_lock.unlock()
	return found


func _process(_delta: float) -> void:
	if is_playing():
		_push()


func _exit_tree() -> void:
	clear()


func _cursor() -> float:
	return _origin + _pushed / RATE


func _push() -> void:
	var room := _playback.get_frames_available()
	while room > 0:
		var at := _cursor()
		var bar: Bar = null
		for one in _bars:
			if at >= one.from - 0.5 / RATE and at < one.from + one.seconds - 0.5 / RATE:
				bar = one
		if bar == null:
			# silence keeps the clock running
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
			if not WorkerThreadPool.is_task_completed(bar.task) and room < int(BUFFER_LENGTH * RATE * 0.6):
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
