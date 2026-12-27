class_name AudioSynth
extends Node

enum Tone { SINE, TRIANGLE, SQUARE, SAW }

const RATE := 22050.0
const BUFFER_LENGTH := 0.6
const SFX_VOICES := 10
const AMBIENT_VOICES := 2
const MIN_REPEAT_MS := 35
# guard samples past loop_end so Android's AudioTrack resampler never reads into a guard page
const TAIL_PAD := 16
const CACHE_SCHEMA := 2

# db per sound on top of its bus. hurt has to stay the loudest
const MIX := {
	&"shot": -5.0, &"enemy_shot": -9.0, &"hit": -4.0, &"kill": -4.0, &"explosion": 0.0,
	&"hurt": 2.0, &"step": 0.0, &"upgrade": 0.0, &"game_over": 0.0,
	&"move": -7.0, &"insert": -1.0, &"boot": -2.0,
	&"crash": 0.0, &"pass": -4.0, &"tick": -8.0, &"go": -4.0,
	&"land": -5.0, &"ship": -2.0, &"release": -8.0, &"link": -5.0, &"splash": -2.0, &"creak": -9.0,
	&"cast": -5.0, &"plop": -5.0, &"bite": -1.0, &"snap": 0.0, &"click": -16.0, &"wind": -5.0,
	&"chuff": -9.0, &"bell": -4.0, &"clack": -6.0, &"toot": -3.0,
	&"stack": -6.0, &"ding": -3.0, &"munch": -7.0, &"clatter": -3.0,
	&"catch": -7.0, &"clank": -7.0, &"mew": -2.0, &"paw": -8.0,
	&"aboard": -5.0, &"bop": -5.0, &"boing": -5.0, &"tock": -6.0,
	&"punch": -5.0, &"gong": -3.0, &"pump": -7.0, &"hiss": -6.0,
	&"fling": -6.0, &"thud": -4.0, &"ram": -1.0,
	&"kick": -7.0, &"snare": -6.0, &"tom": -5.0, &"cymbal": -8.0, &"ring": -9.0, &"shutter": -5.0,
	&"latch": -6.0, &"servo": -9.0,
}
# held notes, kept far below everything else
const LOOPS := {&"engine": -15.0, &"rumble": -14.0, &"whistle": -13.0, &"spray": -17.0}
const AMBIENT: Array[StringName] = [&"step"]
# the whole bus, music is far below the sounds that tell something
const MUSIC := -9.0

var music: MusicPlayer

var _muted := false
var _suspended := false
var _rng := RandomNumberGenerator.new()
var _sounds: Dictionary = {}
var _last_played: Dictionary = {}
var _voices: Dictionary = {}
var _loops: Dictionary = {}


func build(use_cache := true) -> void:
	_rng.seed = 1944
	var cached: Dictionary = _load_cache() if use_cache else {}
	if not cached.is_empty():
		_sounds = cached.sounds
	else:
		_sounds = _synthesize_all_sfx()
	_add_bus(&"SFX", -4.0)
	_add_bus(&"Ambient", -12.0)
	_add_bus(&"Music", MUSIC)
	music = MusicPlayer.new(&"Music")
	add_child(music)
	_voices[&"SFX"] = _make_voices(&"SFX", SFX_VOICES)
	_voices[&"Ambient"] = _make_voices(&"Ambient", AMBIENT_VOICES)
	var loop_buffers: Dictionary = cached.loops if not cached.is_empty() else _synthesize_all_loops()
	for sound: StringName in LOOPS:
		_add_loop(sound, loop_buffers[sound])
	if use_cache and cached.is_empty():
		_save_cache(_sounds, loop_buffers)


func _synthesize_all_sfx() -> Dictionary:
	return {
		&"shot": _synth(0.065, 900.0, 140.0, Tone.TRIANGLE, 0.5, 0.45, 0.7, 2.2),
		&"enemy_shot": _synth(0.08, 420.0, 110.0, Tone.TRIANGLE, 0.35, 0.25, 0.35, 2.0),
		&"hit": _synth(0.045, 760.0, 520.0, Tone.SQUARE, 0.25, 0.2, 0.5, 1.5),
		&"kill": _synth(0.14, 340.0, 70.0, Tone.SQUARE, 0.28, 0.5, 0.35, 2.0),
		&"explosion": _synth(0.45, 130.0, 32.0, Tone.SINE, 0.5, 0.5, 0.1, 1.8),
		&"hurt": _synth(0.12, 180.0, 55.0, Tone.SAW, 0.65, 0.3, 0.12, 1.2),
		&"step": _synth(0.07, 90.0, 60.0, Tone.SINE, 0.35, 0.45, 0.03, 2.0),
		&"upgrade": _arpeggio([523.25, 659.25, 783.99], 0.09),
		&"game_over": _arpeggio([392.0, 311.13, 196.0], 0.16),
		&"move": _synth(0.04, 480.0, 640.0, Tone.SQUARE, 0.25, 0.0, 1.0, 1.2),
		&"insert": _synth(0.18, 170.0, 60.0, Tone.TRIANGLE, 0.5, 0.45, 0.25, 2.2),
		&"boot": _arpeggio([261.63, 392.0, 523.25, 783.99], 0.12),
		&"crash": _synth(0.3, 190.0, 45.0, Tone.SQUARE, 0.28, 0.55, 0.4, 1.7),
		&"pass": _synth(0.2, 520.0, 210.0, Tone.SINE, 0.12, 0.4, 0.5, 1.3),
		&"tick": _synth(0.06, 880.0, 880.0, Tone.SQUARE, 0.25, 0.0, 1.0, 1.0),
		&"go": _synth(0.32, 1174.0, 1174.0, Tone.SQUARE, 0.25, 0.0, 1.0, 0.8),
		&"land": _synth(0.09, 150.0, 62.0, Tone.TRIANGLE, 0.5, 0.45, 0.2, 2.2),
		&"ship": _arpeggio([587.33, 880.0, 1174.66], 0.06),
		&"release": _synth(0.05, 620.0, 260.0, Tone.SQUARE, 0.22, 0.3, 0.6, 1.8),
		&"link": _arpeggio([659.25, 987.77], 0.05),
		&"splash": _synth(0.42, 260.0, 60.0, Tone.SINE, 0.15, 0.6, 0.3, 1.5),
		&"creak": _synth(0.22, 118.0, 84.0, Tone.SAW, 0.4, 0.12, 0.2, 1.1),
		&"cast": _synth(0.24, 300.0, 900.0, Tone.SINE, 0.08, 0.5, 0.45, 1.3),
		&"plop": _synth(0.12, 210.0, 620.0, Tone.SINE, 0.5, 0.12, 0.3, 1.6),
		&"bite": _arpeggio([987.77, 1318.51, 987.77], 0.055),
		&"snap": _synth(0.16, 1500.0, 120.0, Tone.SAW, 0.4, 0.5, 0.8, 2.6),
		&"click": _synth(0.018, 1250.0, 700.0, Tone.SQUARE, 0.25, 0.25, 0.8, 1.6),
		&"wind": _synth(0.2, 170.0, 420.0, Tone.SAW, 0.3, 0.12, 0.6, 0.6),
		&"chuff": _synth(0.11, 95.0, 60.0, Tone.SINE, 0.2, 0.55, 0.22, 1.7),
		&"bell": _arpeggio([1318.51, 1318.51, 1760.0], 0.1),
		&"clack": _synth(0.07, 330.0, 120.0, Tone.SQUARE, 0.22, 0.42, 0.55, 2.4),
		&"toot": _arpeggio([587.33, 698.46, 587.33, 698.46], 0.085),
		&"stack": _synth(0.075, 300.0, 210.0, Tone.TRIANGLE, 0.5, 0.25, 0.4, 1.8),
		&"ding": _synth(0.4, 2093.0, 2080.0, Tone.TRIANGLE, 0.45, 0.02, 1.0, 1.9),
		&"munch": _synth(0.06, 210.0, 120.0, Tone.SAW, 0.25, 0.5, 0.35, 1.6),
		&"clatter": _synth(0.34, 240.0, 520.0, Tone.SQUARE, 0.12, 0.5, 0.75, 1.5),
		&"catch": _synth(0.05, 1480.0, 1480.0, Tone.TRIANGLE, 0.5, 0.05, 1.0, 1.4),
		&"clank": _synth(0.13, 410.0, 300.0, Tone.SQUARE, 0.2, 0.3, 0.7, 2.2),
		&"mew": _synth(0.36, 880.0, 520.0, Tone.SAW, 0.22, 0.04, 0.4, 0.9),
		&"paw": _synth(0.07, 120.0, 70.0, Tone.TRIANGLE, 0.5, 0.35, 0.12, 1.9),
		&"aboard": _synth(0.13, 392.0, 784.0, Tone.SQUARE, 0.22, 0.04, 0.6, 1.1),
		&"bop": _synth(0.075, 880.0, 440.0, Tone.SQUARE, 0.25, 0.08, 0.7, 1.8),
		&"boing": _synth(0.17, 150.0, 460.0, Tone.TRIANGLE, 0.5, 0.06, 0.4, 1.5),
		&"tock": _synth(0.055, 520.0, 330.0, Tone.TRIANGLE, 0.55, 0.12, 0.5, 2.4),
		&"punch": _synth(0.085, 250.0, 90.0, Tone.TRIANGLE, 0.55, 0.38, 0.4, 2.0),
		&"gong": _synth(0.48, 494.0, 487.0, Tone.TRIANGLE, 0.5, 0.05, 0.9, 1.5),
		&"pump": _synth(0.11, 130.0, 205.0, Tone.TRIANGLE, 0.45, 0.3, 0.3, 1.5),
		&"hiss": _synth(0.32, 900.0, 300.0, Tone.SINE, 0.03, 0.42, 0.85, 1.7),
		&"fling": _synth(0.16, 230.0, 640.0, Tone.TRIANGLE, 0.45, 0.3, 0.4, 2.0),
		&"thud": _synth(0.16, 120.0, 44.0, Tone.TRIANGLE, 0.55, 0.45, 0.16, 2.0),
		&"ram": _synth(0.24, 150.0, 52.0, Tone.SQUARE, 0.35, 0.4, 0.22, 1.9),
		&"kick": _synth(0.15, 150.0, 48.0, Tone.SINE, 0.75, 0.12, 0.3, 1.8),
		&"snare": _synth(0.13, 235.0, 160.0, Tone.TRIANGLE, 0.32, 0.5, 0.75, 2.2),
		&"tom": _synth(0.17, 290.0, 165.0, Tone.TRIANGLE, 0.62, 0.12, 0.35, 1.9),
		&"cymbal": _synth(0.24, 2600.0, 2300.0, Tone.SQUARE, 0.05, 0.42, 1.0, 2.6),
		&"ring": _arpeggio([1396.91, 1760.0, 1396.91, 1760.0, 1396.91, 1760.0], 0.034),
		&"shutter": _synth(0.075, 1050.0, 380.0, Tone.SQUARE, 0.12, 0.5, 0.75, 2.8),
		&"latch": _synth(0.055, 640.0, 190.0, Tone.SQUARE, 0.24, 0.44, 0.65, 2.6),
		&"servo": _synth(0.15, 140.0, 340.0, Tone.SAW, 0.22, 0.28, 0.35, 1.4),
	}


func _synthesize_all_loops() -> Dictionary:
	return {
		&"engine": _make_loop_pcm(55.0, 8, 0.12),
		&"rumble": _make_loop_pcm(31.0, 6, 0.75),
		&"whistle": _make_chord_pcm([13, 16, 19], 0.05),
		&"spray": _make_spray_pcm(0.7),
	}


func play(sound: StringName, pitch := 1.0) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_last_played.get(sound, -MIN_REPEAT_MS)) < MIN_REPEAT_MS:
		return
	_last_played[sound] = now

	var frames: PackedVector2Array = _sounds[sound]
	var pool: Array = _voices[&"Ambient" if sound in AMBIENT else &"SFX"]
	var voice: Dictionary = pool[0]
	for candidate: Dictionary in pool:
		if candidate.ends_at < voice.ends_at:
			voice = candidate
	var player: AudioStreamPlayer = voice.player
	player.stop()
	player.volume_db = MIX[sound]
	player.pitch_scale = pitch
	player.play()
	var playback := player.get_stream_playback() as AudioStreamGeneratorPlayback
	if playback == null:
		return
	playback.push_buffer(frames)
	# the tail covers output latency
	voice.ends_at = now + int(frames.size() / RATE / pitch * 1000.0) + 120


# keeps a held note going, call it every step while it should sound
func sustain(sound: StringName, pitch: float, level := 1.0) -> void:
	var player: AudioStreamPlayer = _loops[sound]
	player.pitch_scale = pitch
	player.volume_db = LOOPS[sound] + linear_to_db(maxf(level, 0.001))
	if level > 0.0 and not _suspended and not player.playing:
		player.play()
	elif level <= 0.0 and player.playing:
		player.stop()


# everything that goes on by itself, music too
func stop_loops() -> void:
	for player: AudioStreamPlayer in _loops.values():
		player.stop()
	if music != null:
		music.stop()


func set_suspended(suspended: bool) -> void:
	_suspended = suspended
	_apply_mute()


func set_muted(muted: bool) -> void:
	_muted = muted
	_apply_mute()


func _exit_tree() -> void:
	_stop_all()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	for pool: Array in _voices.values():
		for voice: Dictionary in pool:
			if voice.player.playing and now > voice.ends_at:
				voice.player.stop()


func _apply_mute() -> void:
	AudioServer.set_bus_mute(0, _muted or _suspended)
	if _suspended:
		_stop_all()


func _stop_all() -> void:
	stop_loops()
	for pool: Array in _voices.values():
		for voice: Dictionary in pool:
			voice.player.stop()


# use set_bus_count instead of add_bus so bus ordering never shifts Master on mobile/web
func _add_bus(bus: StringName, volume_db: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index < 0:
		index = AudioServer.bus_count
		AudioServer.set_bus_count(index + 1)
		AudioServer.set_bus_name(index, bus)
		AudioServer.set_bus_send(index, &"Master")
	AudioServer.set_bus_volume_db(index, volume_db)


func _make_voices(bus: StringName, count: int) -> Array:
	var voices := []
	for i in count:
		var stream := AudioStreamGenerator.new()
		stream.mix_rate = RATE
		stream.buffer_length = BUFFER_LENGTH
		var player := AudioStreamPlayer.new()
		player.stream = stream
		player.bus = bus
		add_child(player)
		voices.append({"player": player, "ends_at": 0})
	return voices


# whole periods of a dull saw, so the ends meet. played natively, the pitch is free to change
func _make_loop_pcm(hz: float, periods: int, noise_gain: float) -> PackedByteArray:
	var count := roundi(RATE / hz) * periods
	var data := PackedByteArray()
	data.resize(count * 2)
	var low := 0.0
	# the first lap only settles the filter
	for i in range(-count, count):
		var phase := fposmod(float(i) * periods / count, 1.0)
		var beat := 1.0 if (posmod(i, count) * periods / count) % 2 == 0 else 0.72
		low += (_wave(Tone.SAW, phase) * beat - low) * 0.16
		if i >= 0:
			var hiss := _rng.randf_range(-1.0, 1.0) * noise_gain * 0.4 * sin(PI * i / count)
			data.encode_s16(i * 2, int(clampf(low * 0.6 + hiss, -0.95, 0.95) * 32767.0))
	return data


# whole periods of several notes at once, with a breath of steam
func _make_chord_pcm(periods: Array, noise_gain: float) -> PackedByteArray:
	var count := roundi(RATE * 0.03)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var value := _rng.randf_range(-1.0, 1.0) * noise_gain
		for period: int in periods:
			value += _wave(Tone.TRIANGLE, fposmod(float(i) * period / count, 1.0)) * 0.3
		data.encode_s16(i * 2, int(clampf(value, -0.95, 0.95) * 32767.0))
	return data


# half a second of rushing water, faded into itself so that the ends meet
func _make_spray_pcm(gain: float) -> PackedByteArray:
	var count := int(RATE * 0.5)
	var fade := count / 4
	var noise := PackedFloat32Array()
	noise.resize(count + fade)
	var low := 0.0
	for i in noise.size():
		low += (_rng.randf_range(-1.0, 1.0) - low) * 0.45
		noise[i] = low * gain
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		var share := minf(float(i) / fade, 1.0)
		var value := noise[i] * sqrt(share) + (noise[count + i] * sqrt(1.0 - share) if i < fade else 0.0)
		data.encode_s16(i * 2, int(clampf(value, -0.95, 0.95) * 32767.0))
	return data


# builds a mono 16-bit AudioStreamWAV with TAIL_PAD guard samples past loop_end / buffer end
static func make_pcm16_wav(samples: PackedFloat32Array, mix_rate: int, looping: bool) -> AudioStreamWAV:
	var n := samples.size()
	var pcm := PackedByteArray()
	pcm.resize((n + TAIL_PAD) * 2)
	for i in n:
		var v := clampi(int(round(samples[i] * 32767.0)), -32768, 32767)
		pcm.encode_s16(i * 2, v)
	for p in TAIL_PAD:
		var src_idx := (p % n) if (looping and n > 0) else -1
		var v_pad := clampi(int(round(samples[src_idx] * 32767.0)), -32768, 32767) if src_idx >= 0 else 0
		pcm.encode_s16((n + p) * 2, v_pad)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = mix_rate
	stream.stereo = false
	stream.data = pcm
	if looping:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = n
	return stream


static func _pad_pcm16(data: PackedByteArray, looping: bool) -> PackedByteArray:
	var n := data.size() / 2
	var padded := PackedByteArray()
	padded.resize((n + TAIL_PAD) * 2)
	for i in n * 2:
		padded[i] = data[i]
	for p in TAIL_PAD:
		var v_pad := data.decode_s16((p % n) * 2) if (looping and n > 0) else 0
		padded.encode_s16((n + p) * 2, v_pad)
	return padded


func _add_loop(sound: StringName, data: PackedByteArray) -> void:
	var n := data.size() / 2
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = int(RATE)
	stream.stereo = false
	stream.data = _pad_pcm16(data, true)
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = n
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = &"SFX"
	add_child(player)
	_loops[sound] = player


# deterministic cache hash keyed by recipe, constants, source code (when available), and engine version
func cache_key() -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	var parts := PackedStringArray([
		str(CACHE_SCHEMA),
		str(int(RATE)),
		str(TAIL_PAD),
		Engine.get_version_info().get("string", ""),
	])
	var mix_keys := MIX.keys()
	mix_keys.sort()
	for k in mix_keys:
		parts.append("m:%s=%s" % [String(k), str(MIX[k])])
	var loop_keys := LOOPS.keys()
	loop_keys.sort()
	for k in loop_keys:
		parts.append("l:%s=%s" % [String(k), str(LOOPS[k])])
	var script_res: Script = get_script()
	if script_res != null and script_res.source_code != "":
		parts.append(script_res.source_code)
	ctx.update("\n".join(parts).to_utf8_buffer())
	return ctx.finish().hex_encode().substr(0, 16)


func cache_path() -> String:
	return "user://audio_cache_%s.bin" % cache_key()


func _load_cache() -> Dictionary:
	var path := cache_path()
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var raw: Variant = f.get_var(false)
	f.close()
	if not (raw is Dictionary):
		return {}
	var dict: Dictionary = raw
	if int(dict.get("schema", 0)) != CACHE_SCHEMA or String(dict.get("key", "")) != cache_key():
		return {}
	var sounds: Variant = dict.get("sounds")
	var loops: Variant = dict.get("loops")
	if not (sounds is Dictionary) or not (loops is Dictionary):
		return {}
	if sounds.size() != MIX.size() or loops.size() != LOOPS.size():
		return {}
	for id: StringName in MIX:
		if not sounds.has(id) or not (sounds[id] is PackedVector2Array) or (sounds[id] as PackedVector2Array).is_empty():
			return {}
	for id: StringName in LOOPS:
		if not loops.has(id) or not (loops[id] is PackedByteArray) or (loops[id] as PackedByteArray).size() < 4:
			return {}
	return dict


func _save_cache(sounds: Dictionary, loops: Dictionary) -> void:
	var path := cache_path()
	var tmp_path := "%s.%d.tmp" % [path, OS.get_process_id()]
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return
	f.store_var({
		"schema": CACHE_SCHEMA,
		"key": cache_key(),
		"sounds": sounds,
		"loops": loops,
	}, false)
	f.flush()
	f.close()
	var g_tmp := ProjectSettings.globalize_path(tmp_path)
	var g_dst := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(g_dst)
	DirAccess.rename_absolute(g_tmp, g_dst)
	_prune_old_caches(path.get_file())


func _prune_old_caches(keep_name: String) -> void:
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with("audio_cache_") and file.ends_with(".bin") and file != keep_name:
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://".path_join(file)))


func _synth(duration: float, from_hz: float, to_hz: float, tone: Tone, tone_gain: float,
		noise_gain: float, noise_cutoff: float, decay: float) -> PackedVector2Array:
	var count := int(duration * RATE)
	var frames := PackedVector2Array()
	frames.resize(count)
	var phase := 0.0
	var low := 0.0
	# low-passed noise is quieter, so scale it back up
	var makeup := 1.0 / sqrt(noise_cutoff)
	for i in count:
		var t := float(i) / count
		phase = fposmod(phase + from_hz * pow(to_hz / from_hz, t) / RATE, 1.0)
		low += (_rng.randf_range(-1.0, 1.0) - low) * noise_cutoff
		var attack := minf(i / 24.0, 1.0)
		var value := _wave(tone, phase) * tone_gain + low * makeup * noise_gain
		value = clampf(value * attack * pow(1.0 - t, decay), -1.0, 1.0)
		frames[i] = Vector2(value, value)
	return frames


func _arpeggio(notes: Array, note_length: float) -> PackedVector2Array:
	var frames := PackedVector2Array()
	for hz: float in notes:
		frames.append_array(_synth(note_length, hz, hz, Tone.SQUARE, 0.3, 0.0, 1.0, 0.7))
	return frames


func _wave(tone: Tone, phase: float) -> float:
	match tone:
		Tone.TRIANGLE:
			return 1.0 - 4.0 * absf(phase - 0.5)
		Tone.SQUARE:
			return 1.0 if phase < 0.5 else -1.0
		Tone.SAW:
			return phase * 2.0 - 1.0
		_:
			return sin(phase * TAU)
