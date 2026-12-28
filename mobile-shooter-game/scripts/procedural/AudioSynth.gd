class_name AudioSynth
extends Node

enum Tone { SINE, TRIANGLE, SQUARE, SAW }

const RATE := 22050.0
const SFX_VOICES := 10
const AMBIENT_VOICES := 2
const MIN_REPEAT_MS := 35
# guard samples past loop_end so Android's AudioTrack resampler never reads into a guard page
const TAIL_PAD := 16
const CACHE_SCHEMA := 5
const SIN_BITS := 10
const SIN_SIZE := 1 << SIN_BITS # 1024
const SIN_MASK := SIN_SIZE - 1

# db per sound on top of its bus. hurt has to stay the loudest
const MIX := {
	&"shot": -5.0, &"enemy_shot": -9.0, &"hit": -4.0, &"kill": -4.0, &"explosion": 0.0,
	&"hurt": 2.0, &"step": 0.0, &"upgrade": 0.0, &"game_over": 0.0,
	&"move": -7.0, &"insert": -1.0, &"boot": -1.5,
	&"crash": 0.0, &"pass": -2.5, &"tick": -4.5, &"go": -3.0,
	&"land": -5.0, &"ship": -2.0, &"release": -8.0, &"link": -5.0, &"splash": -2.0, &"creak": -9.0,
	&"cast": -5.0, &"plop": -5.0, &"bite": -1.0, &"snap": 0.0, &"click": -15.0, &"wind": -5.0,
	&"chuff": -9.0, &"bell": -4.0, &"clack": -6.0, &"toot": -3.0,
	&"stack": -6.0, &"ding": -3.0, &"munch": -7.0, &"clatter": -3.0,
	&"catch": -7.0, &"clank": -7.0, &"mew": -2.0, &"paw": -8.0,
	&"aboard": -5.0, &"bop": -5.0, &"boing": -5.0, &"tock": -6.0,
	&"punch": -5.0, &"gong": -3.0, &"pump": -7.0, &"hiss": -6.0,
	&"fling": -6.0, &"thud": -4.0, &"ram": -1.0,
	&"kick": -6.5, &"snare": -6.0, &"tom": -5.0, &"cymbal": -8.0, &"ring": -8.5, &"shutter": -5.0,
	&"latch": -6.0, &"servo": -9.0,
}
# held notes, kept far below everything else
const LOOPS := {&"engine": -11.8, &"rumble": -12.5, &"whistle": -12.5, &"spray": -13.0}
const AMBIENT: Array[StringName] = [&"step"]
# the whole bus, music stays gently below the sounds that tell something
const MUSIC := -9.0

static var _sin_tbl := PackedFloat32Array()

var music: MusicPlayer

var _muted := false
var _music_muted := false
var _suspended := false
var _rng := RandomNumberGenerator.new()
var _sounds: Dictionary = {}
var _wavs: Dictionary = {}
var _last_played: Dictionary = {}
var _voices: Dictionary = {}
var _voice_cursor: Dictionary = {&"SFX": 0, &"Ambient": 0}
var _loops: Dictionary = {}


static func _ensure_sin() -> void:
	if not _sin_tbl.is_empty():
		return
	_sin_tbl.resize(SIN_SIZE)
	for i in SIN_SIZE:
		_sin_tbl[i] = sin(float(i) * TAU / float(SIN_SIZE))


func build(use_cache := true) -> void:
	_ensure_sin()
	_rng.seed = 1944
	var cached: Dictionary = _load_cache() if use_cache else {}
	if not cached.is_empty():
		_sounds = cached.sounds
	else:
		_sounds = _synthesize_all_sfx()
	# pre-bake native C++ AudioStreamWAV per sound so playback costs ~0% GDScript CPU
	_wavs.clear()
	for id: StringName in _sounds:
		_wavs[id] = _make_stereo_wav(_sounds[id])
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
	_apply_mute()
	if use_cache and cached.is_empty():
		_save_cache(_sounds, loop_buffers)
	# free raw stereo float buffers on real devices once native AudioStreamWAVs are baked (~2.5 MB RAM saved)
	if DisplayServer.get_name() != "headless":
		_sounds.clear()


# warm, multi-layered PS1 / tactile toy synthesis for all 59 SFX (same key order as MIX)
func _synthesize_all_sfx() -> Dictionary:
	_ensure_sin()
	return {
		&"shot": _sfx_shot(),
		&"enemy_shot": _sfx_enemy_shot(),
		&"hit": _sfx_hit(),
		&"kill": _sfx_kill(),
		&"explosion": _sfx_explosion(),
		&"hurt": _sfx_hurt(),
		&"step": _sfx_step(),
		&"upgrade": _sfx_upgrade(),
		&"game_over": _sfx_game_over(),
		&"move": _sfx_move(),
		&"insert": _sfx_insert(),
		&"boot": _sfx_boot(),
		&"crash": _sfx_crash(),
		&"pass": _sfx_pass(),
		&"tick": _sfx_tick(),
		&"go": _sfx_go(),
		&"land": _sfx_land(),
		&"ship": _sfx_ship(),
		&"release": _sfx_release(),
		&"link": _sfx_link(),
		&"splash": _sfx_splash(),
		&"creak": _sfx_creak(),
		&"cast": _sfx_cast(),
		&"plop": _sfx_plop(),
		&"bite": _sfx_bite(),
		&"snap": _sfx_snap(),
		&"click": _sfx_click(),
		&"wind": _sfx_wind(),
		&"chuff": _sfx_chuff(),
		&"bell": _sfx_bell(),
		&"clack": _sfx_clack(),
		&"toot": _sfx_toot(),
		&"stack": _sfx_stack(),
		&"ding": _sfx_ding(),
		&"munch": _sfx_munch(),
		&"clatter": _sfx_clatter(),
		&"catch": _sfx_catch(),
		&"clank": _sfx_clank(),
		&"mew": _sfx_mew(),
		&"paw": _sfx_paw(),
		&"aboard": _sfx_aboard(),
		&"bop": _sfx_bop(),
		&"boing": _sfx_boing(),
		&"tock": _sfx_tock(),
		&"punch": _sfx_punch(),
		&"gong": _sfx_gong(),
		&"pump": _sfx_pump(),
		&"hiss": _sfx_hiss(),
		&"fling": _sfx_fling(),
		&"thud": _sfx_thud(),
		&"ram": _sfx_ram(),
		&"kick": _sfx_kick(),
		&"snare": _sfx_snare(),
		&"tom": _sfx_tom(),
		&"cymbal": _sfx_cymbal(),
		&"ring": _sfx_ring(),
		&"shutter": _sfx_shutter(),
		&"latch": _sfx_latch(),
		&"servo": _sfx_servo(),
	}


func _synthesize_all_loops() -> Dictionary:
	_ensure_sin()
	return {
		&"engine": _make_engine_pcm(),
		&"rumble": _make_rumble_pcm(),
		&"whistle": _make_whistle_pcm(),
		&"spray": _make_spray_pcm(0.82),
	}


# plays pre-baked native C++ AudioStreamWAV (zero buffer copy, zero polling overhead)
func play(sound: StringName, pitch := 1.0) -> void:
	if _muted or _suspended or not _wavs.has(sound):
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_played.get(sound, -MIN_REPEAT_MS)) < MIN_REPEAT_MS:
		return
	_last_played[sound] = now

	var bus_key := &"Ambient" if sound in AMBIENT else &"SFX"
	var pool: Array = _voices[bus_key]
	var player: AudioStreamPlayer = null
	for candidate: AudioStreamPlayer in pool:
		if not candidate.playing:
			player = candidate
			break
	if player == null:
		var idx: int = int(_voice_cursor[bus_key]) % pool.size()
		_voice_cursor[bus_key] = idx + 1
		player = pool[idx]
	player.stream = _wavs[sound]
	player.volume_db = MIX[sound]
	player.pitch_scale = pitch
	player.play()


func sustain(sound: StringName, pitch: float, level := 1.0) -> void:
	var player: AudioStreamPlayer = _loops[sound]
	player.pitch_scale = pitch
	player.volume_db = LOOPS[sound] + linear_to_db(maxf(level, 0.001))
	if level > 0.0 and not _suspended and not player.playing:
		player.play()
	elif level <= 0.0 and player.playing:
		player.stop()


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


func set_music_muted(muted: bool) -> void:
	_music_muted = muted
	_apply_mute()


func is_music_muted() -> bool:
	return _music_muted


func _exit_tree() -> void:
	_stop_all()


func _apply_mute() -> void:
	AudioServer.set_bus_mute(0, _muted or _suspended)
	var music_idx := AudioServer.get_bus_index(&"Music")
	if music_idx >= 0:
		AudioServer.set_bus_mute(music_idx, _music_muted or _muted or _suspended)
	if _suspended:
		_stop_all()


func _stop_all() -> void:
	stop_loops()
	for pool: Array in _voices.values():
		for player: AudioStreamPlayer in pool:
			player.stop()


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
		var player := AudioStreamPlayer.new()
		player.bus = bus
		add_child(player)
		voices.append(player)
	return voices


# converts a stereo PackedVector2Array SFX buffer into a native C++ 16-bit AudioStreamWAV
static func _make_stereo_wav(frames: PackedVector2Array) -> AudioStreamWAV:
	var n := frames.size()
	var pcm := PackedByteArray()
	pcm.resize((n + TAIL_PAD) * 4)
	for i in n:
		var f := frames[i]
		pcm.encode_s16(i * 4, clampi(int(f.x * 32767.0), -32768, 32767))
		pcm.encode_s16(i * 4 + 2, clampi(int(f.y * 32767.0), -32768, 32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = int(RATE)
	stream.stereo = true
	stream.data = pcm
	return stream


# --- Seamless procedural loops (mono 16-bit WAV, <= hurt - 12 dB) ---

func _make_engine_pcm() -> PackedByteArray:
	# lively retro rally engine with strong 2nd/3rd/4th/6th harmonics (110..330 Hz) so phone speakers reproduce it clearly
	var hz := 55.0
	var periods := 8
	var count := roundi(RATE / hz) * periods
	var data := PackedByteArray()
	data.resize(count * 2)
	var low := 0.0
	var step := float(periods) * float(SIN_SIZE) / float(count)
	var cyl_step := 4.0 * float(SIN_SIZE) / float(count)
	for i in range(-count, count):
		var ph := fposmod(float(i) * periods / count, 1.0)
		var si := int(absf(float(i)) * step) & SIN_MASK
		var ci := int(absf(float(i)) * cyl_step) & SIN_MASK
		var cyl := 0.78 + 0.22 * _sin_tbl[ci]
		var raw := (ph * 2.0 - 1.0) * 0.42 \
				+ _sin_tbl[(si * 2) & SIN_MASK] * 0.44 \
				+ _sin_tbl[(si * 3) & SIN_MASK] * 0.30 \
				+ _sin_tbl[(si * 4) & SIN_MASK] * 0.20 \
				+ _sin_tbl[(si * 6) & SIN_MASK] * 0.12
		low += (raw * cyl - low) * 0.38
		if i >= 0:
			var exhaust := _rng.randf_range(-1.0, 1.0) * 0.08 * _sin_tbl[int(float(i) * 512.0 / float(count)) & SIN_MASK]
			data.encode_s16(i * 2, int(clampf(low * 0.76 + exhaust, -0.88, 0.88) * 32767.0))
	return data


func _make_rumble_pcm() -> PackedByteArray:
	var hz := 31.0
	var periods := 6
	var count := roundi(RATE / hz) * periods
	var data := PackedByteArray()
	data.resize(count * 2)
	var low := 0.0
	var n_low := 0.0
	var step := float(periods) * float(SIN_SIZE) / float(count)
	for i in range(-count, count):
		var ph := fposmod(float(i) * periods / count, 1.0)
		var si := int(absf(float(i)) * step) & SIN_MASK
		var tri := 1.0 - 4.0 * absf(ph - 0.5)
		low += (tri * 0.45 + _sin_tbl[(si * 3) & SIN_MASK] * 0.32 + _sin_tbl[(si * 5) & SIN_MASK] * 0.18 - low) * 0.24
		n_low += (_rng.randf_range(-1.0, 1.0) - n_low) * 0.32
		if i >= 0:
			var win := _sin_tbl[int(float(i) * 512.0 / float(count)) & SIN_MASK]
			var mix := low * 0.48 + n_low * 0.38 * (0.45 + 0.55 * win)
			data.encode_s16(i * 2, int(clampf(mix, -0.85, 0.85) * 32767.0))
	return data


func _make_whistle_pcm() -> PackedByteArray:
	var count := roundi(RATE * 0.06)
	var data := PackedByteArray()
	data.resize(count * 2)
	var periods := [26, 32, 39]
	var n_low := 0.0
	for i in count:
		var value := 0.0
		for k in 3:
			var idx := int(float(i) * float(periods[k]) * float(SIN_SIZE) / float(count)) & SIN_MASK
			var w := _sin_tbl[idx] * 0.86 + _sin_tbl[(idx * 2) & SIN_MASK] * 0.12
			value += w * (0.28 if k == 0 else 0.22)
		n_low += (_rng.randf_range(-1.0, 1.0) - n_low) * 0.45
		value += n_low * 0.06
		data.encode_s16(i * 2, int(clampf(value * 0.68, -0.85, 0.85) * 32767.0))
	return data


func _make_spray_pcm(gain: float) -> PackedByteArray:
	var count := int(RATE * 0.5)
	var fade := count / 4
	var noise := PackedFloat32Array()
	noise.resize(count + fade)
	var low := 0.0
	var prev := 0.0
	for i in noise.size():
		var r := _rng.randf_range(-1.0, 1.0)
		low += (r - low) * 0.35
		var hi := (r - prev * 0.7) * 0.28
		prev = r
		noise[i] = (low * 0.75 + hi * 0.35) * gain
	var data := PackedByteArray()
	data.resize(count * 2)
	var inv_fade := 1.0 / float(fade)
	for i in count:
		var share := minf(float(i) * inv_fade, 1.0)
		var value := noise[i] * sqrt(share) + (noise[count + i] * sqrt(1.0 - share) if i < fade else 0.0)
		data.encode_s16(i * 2, int(clampf(value, -0.85, 0.85) * 32767.0))
	return data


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


# ==============================================================================
#  FAST WAVETABLE MULTI-LAYER SYNTHESIS BUILDING BLOCKS (SINGLE-PASS MONO -> STEREO)
# ==============================================================================

func _buf(duration: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(maxi(int(duration * RATE), 16))
	return out


func _add_tone(dst: PackedFloat32Array, delay_sec: float, duration: float, from_hz: float, to_hz: float,
		tone: Tone, gain: float, decay: float, _pan := 0.0, attack_ms := 2.0,
		h2 := 0.0, h3 := 0.0, vib_hz := 0.0, vib_depth := 0.0) -> void:
	var offset := roundi(delay_sec * RATE)
	var count := mini(maxi(int(duration * RATE), 8), dst.size() - offset)
	if count <= 0:
		return
	var atk := maxi(int(attack_ms * 0.001 * RATE), 4)
	var inv_atk := 1.0 / float(atk)
	var step := from_hz * float(SIN_SIZE) / RATE
	var step_mul := pow(maxf(to_hz, 1.0) / maxf(from_hz, 1.0), 1.0 / float(count))
	var env := gain
	var env_mul := exp(-decay * 2.3 / float(count))
	var ph := 0.0
	var v_ph := 0.0
	var v_step := vib_hz * float(SIN_SIZE) / RATE
	var has_h := h2 != 0.0 or h3 != 0.0
	var has_vib := vib_hz > 0.0
	var has_glide := absf(to_hz - from_hz) > 0.5
	var inv_sz := 1.0 / float(SIN_SIZE)
	var half_sz := SIN_SIZE >> 1
	var two_inv_sz := 2.0 * inv_sz
	for i in count:
		var s_idx := int(ph) & SIN_MASK
		var v := 0.0
		if tone == Tone.SINE:
			v = _sin_tbl[s_idx]
		elif tone == Tone.TRIANGLE:
			v = 1.0 - 4.0 * absf(float(s_idx) * inv_sz - 0.5)
		elif tone == Tone.SQUARE:
			v = 1.0 if s_idx < half_sz else -1.0
		else:
			v = float(s_idx) * two_inv_sz - 1.0
		if has_h:
			v += _sin_tbl[(s_idx << 1) & SIN_MASK] * h2 + _sin_tbl[(s_idx * 3) & SIN_MASK] * h3
		var e := env * (float(i) * inv_atk if i < atk else 1.0)
		dst[offset + i] += v * e
		if has_vib:
			ph += step * (1.0 + _sin_tbl[int(v_ph) & SIN_MASK] * vib_depth)
			v_ph += v_step
		else:
			ph += step
		if has_glide:
			step *= step_mul
		env *= env_mul


func _add_noise(dst: PackedFloat32Array, delay_sec: float, duration: float, gain: float,
		lp_cutoff: float, hp_amount := 0.0, decay := 2.0, _pan := 0.0, attack_ms := 1.5) -> void:
	var offset := roundi(delay_sec * RATE)
	var count := mini(maxi(int(duration * RATE), 8), dst.size() - offset)
	if count <= 0:
		return
	var cut := clampf(lp_cutoff, 0.02, 1.0)
	var env := gain / sqrt(cut)
	var atk := maxi(int(attack_ms * 0.001 * RATE), 4)
	var inv_atk := 1.0 / float(atk)
	var env_mul := exp(-decay * 2.3 / float(count))
	var lp := 0.0
	var prev := 0.0
	for i in count:
		var r := _rng.randf_range(-1.0, 1.0)
		lp += (r - prev * hp_amount - lp) * cut
		prev = r
		dst[offset + i] += lp * (env * float(i) * inv_atk if i < atk else env)
		env *= env_mul


# single-pass multi-partial metallic bell (4x faster than calling _add_tone per partial)
func _add_bell(dst: PackedFloat32Array, delay_sec: float, duration: float, hz: float, gain: float,
		decay := 2.2, brightness := 0.45, _pan := 0.0, partials: Array = [1.0, 2.0, 2.756, 4.07]) -> void:
	var offset := roundi(delay_sec * RATE)
	var count := mini(maxi(int(duration * RATE), 16), dst.size() - offset)
	if count <= 0:
		return
	var nyq := RATE * 0.45
	var s0 := hz * float(partials[0]) * float(SIN_SIZE) / RATE
	var s1 := (hz * float(partials[1]) * float(SIN_SIZE) / RATE) if partials.size() > 1 and hz * float(partials[1]) < nyq else 0.0
	var s2 := (hz * float(partials[2]) * float(SIN_SIZE) / RATE) if partials.size() > 2 and hz * float(partials[2]) < nyq else 0.0
	var w1 := 0.42 * brightness if s1 > 0.0 else 0.0
	var w2 := 0.28 * brightness if s2 > 0.0 else 0.0
	var e0 := gain
	var e1 := gain * w1
	var e2 := gain * w2
	var m0 := exp(-decay * 2.3 / float(count))
	var m1 := exp(-decay * 3.5 / float(count))
	var m2 := exp(-decay * 5.2 / float(count))
	var p0 := 0.0
	var p1 := 0.0
	var p2 := 0.0
	var atk := maxi(int(0.0018 * RATE), 6)
	var inv_atk := 1.0 / float(atk)
	for i in count:
		var v := _sin_tbl[int(p0) & SIN_MASK] * e0
		if w1 > 0.0:
			v += _sin_tbl[int(p1) & SIN_MASK] * e1
			p1 += s1
			e1 *= m1
		if w2 > 0.0:
			v += _sin_tbl[int(p2) & SIN_MASK] * e2
			p2 += s2
			e2 *= m2
		if i < atk:
			v *= float(i) * inv_atk
		dst[offset + i] += v
		p0 += s0
		e0 *= m0


func _chime_seq(notes: Array, step_sec: float, hold_sec: float, gain: float,
		warm_fifth := false, brightness := 0.5, total_max := 0.48) -> PackedVector2Array:
	var total := minf((notes.size() - 1) * step_sec + hold_sec, total_max)
	var b := _buf(total)
	for i in notes.size():
		var hz: float = float(notes[i])
		var start := i * step_sec
		var dur := maxf(minf(hold_sec, total - start), 0.03)
		_add_bell(b, start, dur, hz, gain * 0.65, 1.5, brightness)
		_add_tone(b, start, dur, hz, hz, Tone.TRIANGLE, gain * 0.42, 1.3, 0.0, 2.5, 0.22)
		if warm_fifth:
			_add_tone(b, start, dur, hz * 0.5, hz * 0.5, Tone.SINE, gain * 0.24, 1.6, 0.0, 5.0)
	return _room(_finish(b, 0.85), 0.16)


func _room(frames: PackedVector2Array, wet := 0.15) -> PackedVector2Array:
	var n := frames.size()
	var dl := int(0.013 * RATE)
	var dr := int(0.019 * RATE)
	var peak := 0.0
	for i in range(n - 1, dl - 1, -1):
		var v := frames[i]
		v.x += frames[i - dl].y * wet
		if i >= dr:
			v.y += frames[i - dr].x * wet * 0.88
		frames[i] = v
		var a := maxf(absf(v.x), absf(v.y))
		if a > peak:
			peak = a
	var fade_out := mini(int(0.008 * RATE), maxi(n / 4, 4))
	var inv_out := 1.0 / float(fade_out)
	var scale := (0.90 / peak) if peak > 0.90 else 1.0
	for i in n:
		var v := frames[i] * scale
		if i >= n - fade_out:
			v *= float(n - 1 - i) * inv_out
		frames[i] = v
	frames[0] = Vector2.ZERO
	frames[n - 1] = Vector2.ZERO
	return frames


func _finish(mono: PackedFloat32Array, ceiling := 0.88) -> PackedVector2Array:
	var n := mono.size()
	var fade_in := mini(int(0.0018 * RATE), maxi(n / 8, 2))
	var fade_out := mini(int(0.010 * RATE), maxi(n / 4, 4))
	var inv_in := 1.0 / float(fade_in)
	var inv_out := 1.0 / float(fade_out)
	var peak := 0.0
	for i in n:
		var v := mono[i]
		if i < fade_in:
			v *= float(i) * inv_in
		if i >= n - fade_out:
			v *= float(n - 1 - i) * inv_out
		mono[i] = v
		var a := absf(v)
		if a > peak:
			peak = a
	var s := (ceiling / peak) if (peak > ceiling and peak > 0.0001) else 1.0
	var frames := PackedVector2Array()
	frames.resize(n)
	for i in n:
		var v := mono[i] * s
		frames[i] = Vector2(v, v)
	frames[0] = Vector2.ZERO
	frames[n - 1] = Vector2.ZERO
	return frames


# ==============================================================================
#  CRAFTED SFX RECIPES (ALL 59 — FAST WAVETABLE, RICH WARM PS1/TOY TIMBRE)
# ==============================================================================

func _sfx_shot() -> PackedVector2Array:
	var b := _buf(0.075)
	_add_tone(b, 0.0, 0.065, 1080.0, 155.0, Tone.TRIANGLE, 0.48, 2.4, 0.0, 1.0, 0.30, 0.12)
	_add_noise(b, 0.0, 0.055, 0.36, 0.78, 0.45, 2.8, 0.0, 0.8)
	_add_tone(b, 0.0, 0.020, 2200.0, 620.0, Tone.SQUARE, 0.16, 2.5, 0.0, 0.6)
	return _finish(b, 0.78)


func _sfx_enemy_shot() -> PackedVector2Array:
	var b := _buf(0.085)
	_add_tone(b, 0.0, 0.080, 380.0, 95.0, Tone.TRIANGLE, 0.34, 2.1, 0.0, 2.0, 0.12)
	_add_noise(b, 0.0, 0.065, 0.18, 0.24, 0.0, 2.3, 0.0, 1.5)
	return _finish(b, 0.58)


func _sfx_hit() -> PackedVector2Array:
	var b := _buf(0.055)
	_add_bell(b, 0.0, 0.050, 920.0, 0.32, 2.6, 0.55, 0.0, [1.0, 2.35, 3.8])
	_add_tone(b, 0.0, 0.042, 680.0, 380.0, Tone.TRIANGLE, 0.26, 2.0, 0.0, 0.8, 0.25)
	_add_noise(b, 0.0, 0.025, 0.16, 0.55, 0.35, 2.4, 0.0, 0.6)
	return _finish(b, 0.68)


func _sfx_kill() -> PackedVector2Array:
	var b := _buf(0.16)
	_add_tone(b, 0.0, 0.13, 420.0, 72.0, Tone.TRIANGLE, 0.42, 2.0, 0.0, 1.2, 0.32)
	_add_bell(b, 0.015, 0.12, 740.0, 0.28, 2.6, 0.60, 0.15, [1.0, 1.9, 3.1])
	_add_noise(b, 0.0, 0.14, 0.36, 0.38, 0.15, 2.3, 0.0, 1.0)
	return _room(_finish(b, 0.80), 0.12)


func _sfx_explosion() -> PackedVector2Array:
	var b := _buf(0.46)
	_add_tone(b, 0.0, 0.38, 135.0, 28.0, Tone.SINE, 0.62, 1.8, 0.0, 1.5, 0.28)
	_add_tone(b, 0.0, 0.16, 260.0, 52.0, Tone.TRIANGLE, 0.35, 2.5, 0.0, 1.0)
	_add_noise(b, 0.0, 0.44, 0.52, 0.14, 0.0, 1.8, -0.1, 1.2)
	_add_noise(b, 0.012, 0.24, 0.30, 0.45, 0.25, 2.4, 0.14, 1.0)
	return _room(_finish(b, 0.90), 0.14)


func _sfx_hurt() -> PackedVector2Array:
	var b := _buf(0.16)
	_add_tone(b, 0.0, 0.15, 195.0, 52.0, Tone.SAW, 0.62, 0.95, 0.0, 1.0, 0.32, 0.18)
	_add_tone(b, 0.0, 0.15, 189.0, 49.0, Tone.SAW, 0.54, 1.05, 0.0, 1.0)
	_add_tone(b, 0.0, 0.13, 120.0, 42.0, Tone.SINE, 0.58, 1.1, 0.0, 0.8)
	_add_noise(b, 0.0, 0.12, 0.40, 0.22, 0.0, 1.3, 0.0, 0.8)
	return _finish(b, 0.93)


func _sfx_step() -> PackedVector2Array:
	var b := _buf(0.068)
	_add_tone(b, 0.0, 0.055, 115.0, 56.0, Tone.SINE, 0.36, 2.4, 0.0, 1.5, 0.18)
	_add_noise(b, 0.0, 0.050, 0.32, 0.07, 0.0, 2.6, 0.0, 1.2)
	return _finish(b, 0.62)


func _sfx_boot() -> PackedVector2Array:
	var b := _buf(0.48)
	var notes := [261.63, 392.00, 523.25, 783.99]
	for i in notes.size():
		var start := i * 0.085
		var dur := 0.48 - start
		var pan := lerpf(-0.24, 0.24, float(i) / 3.0)
		_add_bell(b, start, dur, notes[i], 0.44, 1.55, 0.52, pan)
		_add_tone(b, start, dur, notes[i], notes[i], Tone.TRIANGLE, 0.28, 1.4, -pan * 0.5, 3.0, 0.22)
	_add_tone(b, 0.02, 0.44, 130.81, 130.81, Tone.SINE, 0.24, 1.3, 0.0, 12.0)
	_add_bell(b, 0.255, 0.22, 1046.50, 0.22, 2.0, 0.65, 0.18)
	return _room(_finish(b, 0.88), 0.20)


func _sfx_upgrade() -> PackedVector2Array:
	return _chime_seq([523.25, 659.25, 783.99, 1046.50], 0.072, 0.24, 0.52, true, 0.58, 0.46)


func _sfx_game_over() -> PackedVector2Array:
	var b := _buf(0.48)
	var notes := [[392.00, 196.00], [349.23, 174.61], [311.13, 155.56], [261.63, 130.81]]
	for i in notes.size():
		var start := i * 0.105
		var dur := minf(0.18 if i < 3 else 0.22, 0.48 - start)
		_add_tone(b, start, dur, notes[i][0], notes[i][0] * 0.985, Tone.TRIANGLE, 0.42, 1.1, -0.1, 4.0, 0.28, 0.14, 5.5, 0.008)
		_add_tone(b, start, dur, notes[i][1], notes[i][1] * 0.99, Tone.SINE, 0.34, 1.2, 0.1, 6.0, 0.20)
	return _room(_finish(b, 0.84), 0.18)


func _sfx_move() -> PackedVector2Array:
	var b := _buf(0.045)
	_add_tone(b, 0.0, 0.040, 540.0, 740.0, Tone.TRIANGLE, 0.32, 2.2, 0.0, 1.2, 0.22)
	_add_bell(b, 0.0, 0.036, 1080.0, 0.16, 2.8, 0.35, 0.0, [1.0, 2.0])
	return _finish(b, 0.58)


func _sfx_insert() -> PackedVector2Array:
	var b := _buf(0.20)
	_add_noise(b, 0.0, 0.08, 0.34, 0.35, 0.25, 2.2, 0.0, 2.0)
	_add_tone(b, 0.03, 0.14, 195.0, 62.0, Tone.TRIANGLE, 0.55, 2.4, 0.0, 1.2, 0.24)
	_add_tone(b, 0.085, 0.04, 880.0, 420.0, Tone.SQUARE, 0.22, 2.8, 0.0, 0.8)
	return _room(_finish(b, 0.82), 0.10)


func _sfx_shutter() -> PackedVector2Array:
	var b := _buf(0.085)
	_add_noise(b, 0.0, 0.075, 0.34, 0.65, 0.40, 2.5, 0.0, 1.2)
	_add_tone(b, 0.0, 0.055, 980.0, 320.0, Tone.TRIANGLE, 0.22, 2.8, 0.0, 0.8, 0.25)
	return _finish(b, 0.62)


func _sfx_latch() -> PackedVector2Array:
	var b := _buf(0.062)
	_add_tone(b, 0.0, 0.032, 720.0, 220.0, Tone.TRIANGLE, 0.34, 2.8, 0.0, 0.6, 0.28)
	_add_noise(b, 0.0, 0.028, 0.28, 0.65, 0.45, 3.0, 0.0, 0.5)
	_add_bell(b, 0.018, 0.036, 1280.0, 0.20, 3.0, 0.45, 0.0, [1.0, 2.1])
	return _finish(b, 0.65)


func _sfx_servo() -> PackedVector2Array:
	var b := _buf(0.16)
	_add_tone(b, 0.0, 0.15, 160.0, 360.0, Tone.TRIANGLE, 0.26, 1.3, 0.0, 6.0, 0.30, 0.14, 28.0, 0.03)
	_add_noise(b, 0.0, 0.14, 0.16, 0.32, 0.20, 1.5, 0.0, 6.0)
	return _finish(b, 0.55)


func _sfx_crash() -> PackedVector2Array:
	var b := _buf(0.32)
	_add_tone(b, 0.0, 0.24, 210.0, 44.0, Tone.SAW, 0.38, 1.8, 0.0, 1.0, 0.24)
	_add_bell(b, 0.01, 0.26, 460.0, 0.24, 2.2, 0.6, 0.16, [1.0, 1.72, 2.68, 3.9])
	_add_noise(b, 0.0, 0.30, 0.46, 0.42, 0.15, 2.0, -0.1, 1.0)
	return _room(_finish(b, 0.86), 0.14)


func _sfx_pass() -> PackedVector2Array:
	var b := _buf(0.22)
	_add_tone(b, 0.0, 0.20, 560.0, 200.0, Tone.SINE, 0.20, 1.4, 0.0, 8.0, 0.16)
	_add_noise(b, 0.0, 0.21, 0.36, 0.48, 0.30, 1.4, 0.2, 10.0)
	return _finish(b, 0.66)


func _sfx_tick() -> PackedVector2Array:
	var b := _buf(0.065)
	_add_bell(b, 0.0, 0.060, 880.0, 0.38, 2.2, 0.42, 0.0, [1.0, 2.0, 3.95])
	_add_tone(b, 0.0, 0.025, 1760.0, 880.0, Tone.TRIANGLE, 0.18, 2.6, 0.0, 0.8)
	return _finish(b, 0.62)


func _sfx_go() -> PackedVector2Array:
	var b := _buf(0.34)
	_add_bell(b, 0.0, 0.32, 1174.66, 0.42, 1.6, 0.55)
	_add_bell(b, 0.012, 0.30, 1760.00, 0.24, 1.9, 0.50, 0.18)
	_add_tone(b, 0.0, 0.28, 587.33, 587.33, Tone.TRIANGLE, 0.24, 1.4, -0.15, 3.0, 0.20)
	return _room(_finish(b, 0.78), 0.18)


func _sfx_land() -> PackedVector2Array:
	var b := _buf(0.11)
	_add_tone(b, 0.0, 0.095, 165.0, 58.0, Tone.TRIANGLE, 0.50, 2.3, 0.0, 1.0, 0.22)
	_add_noise(b, 0.0, 0.075, 0.34, 0.22, 0.0, 2.5, 0.0, 0.8)
	return _finish(b, 0.72)


func _sfx_ship() -> PackedVector2Array:
	return _chime_seq([587.33, 880.00, 1174.66], 0.058, 0.22, 0.50, true, 0.55, 0.38)


func _sfx_release() -> PackedVector2Array:
	var b := _buf(0.058)
	_add_tone(b, 0.0, 0.048, 660.0, 270.0, Tone.TRIANGLE, 0.28, 2.0, 0.0, 0.8, 0.24)
	_add_noise(b, 0.0, 0.040, 0.22, 0.62, 0.40, 2.4, 0.0, 0.8)
	return _finish(b, 0.58)


func _sfx_link() -> PackedVector2Array:
	return _chime_seq([659.25, 987.77], 0.048, 0.18, 0.48, false, 0.55, 0.26)


func _sfx_splash() -> PackedVector2Array:
	var b := _buf(0.44)
	_add_tone(b, 0.0, 0.14, 290.0, 62.0, Tone.SINE, 0.30, 1.8, 0.0, 1.5)
	_add_tone(b, 0.035, 0.09, 240.0, 740.0, Tone.SINE, 0.22, 2.0, -0.18, 2.0)
	_add_tone(b, 0.085, 0.08, 320.0, 920.0, Tone.SINE, 0.18, 2.2, 0.20, 2.0)
	_add_noise(b, 0.0, 0.42, 0.48, 0.32, 0.12, 1.6, 0.0, 4.0)
	return _room(_finish(b, 0.84), 0.16)


func _sfx_creak() -> PackedVector2Array:
	var b := _buf(0.24)
	_add_tone(b, 0.0, 0.22, 128.0, 82.0, Tone.SAW, 0.30, 1.2, 0.0, 8.0, 0.24, 0.14, 19.0, 0.06)
	_add_noise(b, 0.0, 0.18, 0.12, 0.20, 0.10, 1.5, 0.0, 6.0)
	return _finish(b, 0.56)


func _sfx_cast() -> PackedVector2Array:
	var b := _buf(0.25)
	_add_noise(b, 0.0, 0.23, 0.40, 0.48, 0.30, 1.5, 0.0, 14.0)
	_add_tone(b, 0.0, 0.20, 260.0, 960.0, Tone.SINE, 0.16, 1.6, 0.0, 12.0, 0.12)
	return _finish(b, 0.65)


func _sfx_plop() -> PackedVector2Array:
	var b := _buf(0.14)
	_add_tone(b, 0.0, 0.11, 200.0, 680.0, Tone.SINE, 0.48, 1.9, 0.0, 1.8, 0.14)
	_add_tone(b, 0.038, 0.06, 360.0, 940.0, Tone.SINE, 0.22, 2.2, 0.14, 2.0)
	_add_noise(b, 0.0, 0.06, 0.10, 0.28, 0.0, 2.0, 0.0, 2.0)
	return _finish(b, 0.68)


func _sfx_bite() -> PackedVector2Array:
	return _chime_seq([987.77, 1318.51, 1567.98], 0.050, 0.16, 0.54, false, 0.62, 0.30)


func _sfx_snap() -> PackedVector2Array:
	var b := _buf(0.18)
	_add_tone(b, 0.0, 0.14, 1650.0, 110.0, Tone.SAW, 0.42, 2.8, 0.0, 0.6, 0.22)
	_add_noise(b, 0.0, 0.12, 0.44, 0.82, 0.55, 2.8, 0.0, 0.5)
	return _finish(b, 0.84)


func _sfx_click() -> PackedVector2Array:
	var b := _buf(0.022)
	_add_tone(b, 0.0, 0.018, 1400.0, 620.0, Tone.TRIANGLE, 0.30, 2.0, 0.0, 0.5, 0.24)
	_add_noise(b, 0.0, 0.014, 0.20, 0.80, 0.55, 2.4, 0.0, 0.4)
	return _finish(b, 0.50)


func _sfx_wind() -> PackedVector2Array:
	var b := _buf(0.22)
	_add_tone(b, 0.0, 0.20, 175.0, 440.0, Tone.TRIANGLE, 0.32, 0.9, 0.0, 5.0, 0.28, 0.12, 22.0, 0.035)
	_add_noise(b, 0.0, 0.18, 0.14, 0.52, 0.30, 1.1, 0.0, 6.0)
	return _finish(b, 0.62)


func _sfx_chuff() -> PackedVector2Array:
	var b := _buf(0.12)
	_add_tone(b, 0.0, 0.08, 105.0, 56.0, Tone.SINE, 0.26, 2.2, 0.0, 1.5)
	_add_noise(b, 0.0, 0.11, 0.44, 0.26, 0.12, 1.9, 0.0, 3.0)
	return _finish(b, 0.60)


func _sfx_bell() -> PackedVector2Array:
	var b := _buf(0.42)
	_add_bell(b, 0.0, 0.22, 1318.51, 0.42, 2.0, 0.60, -0.14)
	_add_bell(b, 0.12, 0.28, 1760.00, 0.46, 1.8, 0.62, 0.14)
	return _room(_finish(b, 0.72), 0.20)


func _sfx_clack() -> PackedVector2Array:
	var b := _buf(0.075)
	_add_tone(b, 0.0, 0.042, 380.0, 130.0, Tone.TRIANGLE, 0.34, 2.6, 0.0, 0.6, 0.30)
	_add_bell(b, 0.012, 0.055, 760.0, 0.22, 3.0, 0.5, 0.0, [1.0, 2.4, 3.7])
	_add_noise(b, 0.0, 0.048, 0.32, 0.58, 0.35, 2.6, 0.0, 0.5)
	return _finish(b, 0.65)


func _sfx_toot() -> PackedVector2Array:
	var b := _buf(0.38)
	for i in 2:
		var start := i * 0.175
		var dur := 0.165
		_add_tone(b, start, dur, 587.33, 594.0, Tone.TRIANGLE, 0.34, 0.9, -0.12, 8.0, 0.22, 0.10, 6.0, 0.006)
		_add_tone(b, start, dur, 739.99, 748.0, Tone.TRIANGLE, 0.26, 0.95, 0.12, 8.0, 0.18)
		_add_noise(b, start, dur, 0.07, 0.45, 0.35, 1.0, 0.0, 8.0)
	return _room(_finish(b, 0.74), 0.16)


func _sfx_stack() -> PackedVector2Array:
	var b := _buf(0.082)
	_add_tone(b, 0.0, 0.070, 340.0, 210.0, Tone.TRIANGLE, 0.48, 2.1, 0.0, 1.0, 0.18)
	_add_noise(b, 0.0, 0.045, 0.22, 0.40, 0.15, 2.4, 0.0, 0.8)
	return _finish(b, 0.64)


func _sfx_ding() -> PackedVector2Array:
	var b := _buf(0.45)
	_add_bell(b, 0.0, 0.44, 2093.0, 0.48, 1.7, 0.62, 0.0, [1.0, 2.02, 2.98, 4.18])
	_add_tone(b, 0.0, 0.018, 3800.0, 2100.0, Tone.TRIANGLE, 0.22, 3.0, 0.0, 0.5)
	return _room(_finish(b, 0.72), 0.22)


func _sfx_munch() -> PackedVector2Array:
	var b := _buf(0.070)
	_add_tone(b, 0.0, 0.055, 240.0, 115.0, Tone.SAW, 0.26, 2.0, 0.0, 1.2, 0.20)
	_add_noise(b, 0.0, 0.058, 0.38, 0.38, 0.15, 2.1, 0.0, 0.8)
	return _finish(b, 0.62)


func _sfx_clatter() -> PackedVector2Array:
	var b := _buf(0.36)
	var hits := [0.0, 0.065, 0.14, 0.22]
	var freqs := [310.0, 520.0, 410.0, 640.0]
	for i in hits.size():
		var g := 0.36 * (1.0 - i * 0.18)
		_add_bell(b, hits[i], 0.11, freqs[i], g, 2.6, 0.55, -0.2 + i * 0.14, [1.0, 1.85, 2.9])
		_add_noise(b, hits[i], 0.08, g * 0.9, 0.68, 0.35, 2.5, 0.0, 0.8)
	return _room(_finish(b, 0.78), 0.14)


func _sfx_catch() -> PackedVector2Array:
	var b := _buf(0.065)
	_add_bell(b, 0.0, 0.060, 1480.0, 0.44, 2.0, 0.48, 0.0, [1.0, 2.0, 3.0])
	_add_tone(b, 0.0, 0.020, 2960.0, 1480.0, Tone.SINE, 0.18, 2.5, 0.0, 0.6)
	return _finish(b, 0.64)


func _sfx_clank() -> PackedVector2Array:
	var b := _buf(0.14)
	_add_bell(b, 0.0, 0.13, 440.0, 0.34, 2.4, 0.65, 0.0, [1.0, 1.68, 2.74, 4.1])
	_add_tone(b, 0.0, 0.08, 320.0, 180.0, Tone.TRIANGLE, 0.28, 2.4, 0.0, 0.8)
	_add_noise(b, 0.0, 0.06, 0.22, 0.65, 0.40, 2.6, 0.0, 0.6)
	return _finish(b, 0.65)


func _sfx_mew() -> PackedVector2Array:
	var b := _buf(0.36)
	_add_tone(b, 0.0, 0.14, 720.0, 1020.0, Tone.TRIANGLE, 0.32, 0.6, 0.0, 12.0, 0.35, 0.20, 7.5, 0.015)
	_add_tone(b, 0.11, 0.24, 1000.0, 520.0, Tone.TRIANGLE, 0.34, 1.2, 0.0, 10.0, 0.32, 0.18, 7.0, 0.018)
	return _room(_finish(b, 0.74), 0.14)


func _sfx_paw() -> PackedVector2Array:
	var b := _buf(0.075)
	_add_tone(b, 0.0, 0.065, 130.0, 68.0, Tone.TRIANGLE, 0.44, 2.2, 0.0, 1.8, 0.14)
	_add_noise(b, 0.0, 0.055, 0.26, 0.14, 0.0, 2.2, 0.0, 1.5)
	return _finish(b, 0.60)


func _sfx_aboard() -> PackedVector2Array:
	return _chime_seq([392.00, 587.33, 783.99], 0.042, 0.12, 0.44, false, 0.45, 0.22)


func _sfx_bop() -> PackedVector2Array:
	var b := _buf(0.085)
	_add_tone(b, 0.0, 0.075, 920.0, 380.0, Tone.TRIANGLE, 0.42, 2.1, 0.0, 0.8, 0.26)
	_add_bell(b, 0.005, 0.065, 1240.0, 0.24, 2.4, 0.45, 0.0, [1.0, 2.0])
	return _finish(b, 0.66)


func _sfx_boing() -> PackedVector2Array:
	var b := _buf(0.20)
	_add_tone(b, 0.0, 0.19, 165.0, 490.0, Tone.TRIANGLE, 0.48, 1.6, 0.0, 1.5, 0.26, 0.10, 26.0, 0.09)
	_add_tone(b, 0.01, 0.14, 330.0, 620.0, Tone.SINE, 0.18, 2.0, 0.0, 3.0, 0.0, 0.0, 26.0, 0.09)
	return _finish(b, 0.68)


func _sfx_tock() -> PackedVector2Array:
	var b := _buf(0.060)
	_add_bell(b, 0.0, 0.055, 580.0, 0.46, 2.8, 0.42, 0.0, [1.0, 2.65, 4.1])
	_add_tone(b, 0.0, 0.032, 540.0, 320.0, Tone.TRIANGLE, 0.30, 2.6, 0.0, 0.5)
	return _finish(b, 0.65)


func _sfx_punch() -> PackedVector2Array:
	var b := _buf(0.095)
	_add_tone(b, 0.0, 0.085, 280.0, 82.0, Tone.TRIANGLE, 0.54, 2.2, 0.0, 0.8, 0.26)
	_add_noise(b, 0.0, 0.065, 0.34, 0.42, 0.15, 2.5, 0.0, 0.6)
	return _finish(b, 0.72)


func _sfx_gong() -> PackedVector2Array:
	var b := _buf(0.48)
	_add_bell(b, 0.0, 0.47, 494.0, 0.42, 1.4, 0.65, -0.14, [1.0, 1.99, 2.78, 3.92])
	_add_bell(b, 0.004, 0.46, 498.5, 0.34, 1.5, 0.58, 0.14, [1.0, 2.01, 2.82, 4.05])
	_add_tone(b, 0.0, 0.18, 247.0, 244.0, Tone.SINE, 0.26, 1.8, 0.0, 2.0)
	return _room(_finish(b, 0.78), 0.22)


func _sfx_pump() -> PackedVector2Array:
	var b := _buf(0.12)
	_add_tone(b, 0.0, 0.10, 135.0, 230.0, Tone.TRIANGLE, 0.40, 1.8, 0.0, 2.0, 0.20)
	_add_noise(b, 0.0, 0.10, 0.28, 0.34, 0.20, 1.9, 0.0, 3.0)
	return _finish(b, 0.62)


func _sfx_hiss() -> PackedVector2Array:
	var b := _buf(0.34)
	_add_noise(b, 0.0, 0.33, 0.38, 0.82, 0.55, 1.8, 0.0, 6.0)
	_add_tone(b, 0.0, 0.16, 840.0, 320.0, Tone.SINE, 0.05, 2.0, 0.0, 8.0)
	return _finish(b, 0.60)


func _sfx_fling() -> PackedVector2Array:
	var b := _buf(0.17)
	_add_tone(b, 0.0, 0.15, 220.0, 680.0, Tone.TRIANGLE, 0.42, 2.1, 0.0, 1.5, 0.22, 0.0, 18.0, 0.04)
	_add_noise(b, 0.0, 0.14, 0.26, 0.42, 0.25, 2.2, 0.0, 2.0)
	return _finish(b, 0.66)


func _sfx_thud() -> PackedVector2Array:
	var b := _buf(0.18)
	_add_tone(b, 0.0, 0.16, 135.0, 40.0, Tone.SINE, 0.58, 2.1, 0.0, 1.0, 0.24)
	_add_noise(b, 0.0, 0.12, 0.36, 0.16, 0.0, 2.4, 0.0, 0.8)
	return _finish(b, 0.78)


func _sfx_ram() -> PackedVector2Array:
	var b := _buf(0.26)
	_add_tone(b, 0.0, 0.22, 165.0, 46.0, Tone.SAW, 0.42, 2.0, 0.0, 1.0, 0.24)
	_add_tone(b, 0.0, 0.18, 95.0, 38.0, Tone.SINE, 0.48, 1.9, 0.0, 1.0)
	_add_noise(b, 0.0, 0.22, 0.38, 0.24, 0.0, 2.1, 0.0, 0.8)
	return _room(_finish(b, 0.86), 0.12)


func _sfx_kick() -> PackedVector2Array:
	var b := _buf(0.16)
	_add_tone(b, 0.0, 0.15, 165.0, 46.0, Tone.SINE, 0.66, 2.1, 0.0, 0.8, 0.18)
	_add_tone(b, 0.0, 0.022, 420.0, 130.0, Tone.TRIANGLE, 0.28, 2.8, 0.0, 0.4)
	_add_noise(b, 0.0, 0.025, 0.14, 0.36, 0.10, 3.0, 0.0, 0.4)
	return _finish(b, 0.76)


func _sfx_snare() -> PackedVector2Array:
	var b := _buf(0.14)
	_add_tone(b, 0.0, 0.085, 245.0, 150.0, Tone.TRIANGLE, 0.38, 2.4, 0.0, 0.6, 0.22)
	_add_noise(b, 0.0, 0.13, 0.44, 0.78, 0.55, 2.3, 0.0, 0.6)
	return _room(_finish(b, 0.70), 0.10)


func _sfx_tom() -> PackedVector2Array:
	var b := _buf(0.18)
	_add_tone(b, 0.0, 0.16, 315.0, 155.0, Tone.SINE, 0.56, 2.0, 0.0, 0.8, 0.26, 0.08)
	_add_noise(b, 0.0, 0.032, 0.14, 0.45, 0.20, 2.8, 0.0, 0.5)
	return _room(_finish(b, 0.72), 0.10)


func _sfx_cymbal() -> PackedVector2Array:
	var b := _buf(0.26)
	_add_bell(b, 0.0, 0.22, 1180.0, 0.18, 2.6, 0.85, -0.14, [1.0, 1.48, 2.13, 2.89])
	_add_bell(b, 0.004, 0.20, 1620.0, 0.14, 2.8, 0.85, 0.14, [1.0, 1.61, 2.37, 3.19])
	_add_noise(b, 0.0, 0.25, 0.38, 0.92, 0.72, 2.5, 0.0, 0.8)
	return _room(_finish(b, 0.66), 0.14)


func _sfx_ring() -> PackedVector2Array:
	var b := _buf(0.26)
	for i in 6:
		var hz := 1396.91 if i % 2 == 0 else 1760.00
		_add_bell(b, i * 0.036, 0.065, hz, 0.38, 2.4, 0.55, -0.12 if i % 2 == 0 else 0.12, [1.0, 2.0, 3.1])
	return _room(_finish(b, 0.66), 0.14)
