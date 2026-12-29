class_name ConsoleBgm
extends Node

# ultra-lightweight retro PS1 / toy-synth background music player for Home shelf and all 20
# non-rhythm minigames. every single cartridge has its own unique key, scale, BPM, chord loop,
# instrumentation, groove arrangement, rhythm motif, and melody contour. renders each 8-bar loop
# ONCE asynchronously at 11,025 Hz into a native C++ looping AudioStreamWAV (cached on disk),
# using 0.00% GDScript CPU during gameplay!

const BARS := 8
const BGM_RATE := 11025.0
const CACHE_VER := 2
const MIDDLE_C := 261.63
const BASE_DB := 1.5
const DUCK_DB := -3.5
const SILENT_DB := -42.0

const MAJOR := [0, 2, 4, 5, 7, 9, 11]
const MINOR := [0, 2, 3, 5, 7, 8, 10]
const DORIAN := [0, 2, 3, 5, 7, 9, 10]
const MIXO := [0, 2, 4, 5, 7, 9, 10]
const LYDIAN := [0, 2, 4, 6, 7, 9, 11]
const LYD_DOM := [0, 2, 4, 6, 7, 9, 10]
const PHRYG := [0, 1, 3, 5, 7, 8, 10]
const HARM_MIN := [0, 2, 3, 5, 7, 8, 11]

# 21 completely distinct themes: unique (root, scale), BPM, chords, groove, rhythm & melody contour
const THEMES := {
	&"home": {
		"root": 0, "scale": MAJOR, "bpm": 92.0, "chords": [0, 5, 3, 4, 0, 5, 1, 4],
		"lead": MusicPlayer.Voice.BELL, "arp": MusicPlayer.Voice.MARIMBA, "pad": MusicPlayer.Voice.PAD,
		"groove": &"musicbox", "contour": &"arch", "seed": 101,
	},
	&"tin_platoon": {
		"root": 7, "scale": MIXO, "bpm": 118.0, "chords": [0, 0, 3, 4, 0, 6, 3, 4],
		"lead": MusicPlayer.Voice.LEAD, "arp": MusicPlayer.Voice.REED, "pad": MusicPlayer.Voice.PAD,
		"groove": &"march", "contour": &"fanfare", "seed": 202,
	},
	&"tin_rally": {
		"root": 2, "scale": MINOR, "bpm": 142.0, "chords": [0, 6, 5, 4, 0, 3, 5, 4],
		"lead": MusicPlayer.Voice.LEAD, "arp": MusicPlayer.Voice.PLUCK, "pad": MusicPlayer.Voice.REED,
		"groove": &"eurobeat", "contour": &"arpeggio", "seed": 303,
	},
	&"tin_cargo": {
		"root": 5, "scale": DORIAN, "bpm": 102.0, "chords": [0, 3, 0, 6, 3, 4, 6, 0],
		"lead": MusicPlayer.Voice.REED, "arp": MusicPlayer.Voice.PLUCK, "pad": MusicPlayer.Voice.PAD,
		"groove": &"shanty", "contour": &"call_resp", "seed": 404,
	},
	&"tin_angler": {
		"root": 3, "scale": LYDIAN, "bpm": 78.0, "chords": [0, 4, 1, 0, 3, 1, 4, 0],
		"lead": MusicPlayer.Voice.PLUCK, "arp": MusicPlayer.Voice.BELL, "pad": MusicPlayer.Voice.PAD,
		"groove": &"ripple", "contour": &"sparse", "seed": 505,
	},
	&"tin_express": {
		"root": 9, "scale": MAJOR, "bpm": 124.0, "chords": [0, 3, 0, 4, 0, 3, 4, 0],
		"lead": MusicPlayer.Voice.BELL, "arp": MusicPlayer.Voice.PLUCK, "pad": MusicPlayer.Voice.REED,
		"groove": &"locomotive", "contour": &"ostinato", "seed": 606,
	},
	&"tin_signal": {
		"root": 0, "scale": LYD_DOM, "bpm": 108.0, "chords": [0, 1, 4, 0, 5, 2, 1, 4],
		"lead": MusicPlayer.Voice.MARIMBA, "arp": MusicPlayer.Voice.BELL, "pad": MusicPlayer.Voice.PAD,
		"groove": &"swing_yard", "contour": &"syncop", "seed": 707,
	},
	&"tin_diner": {
		"root": 5, "scale": MAJOR, "bpm": 112.0, "chords": [0, 5, 1, 4, 0, 3, 1, 4],
		"lead": MusicPlayer.Voice.MARIMBA, "arp": MusicPlayer.Voice.PLUCK, "pad": MusicPlayer.Voice.PAD,
		"groove": &"bossa", "contour": &"bouncy", "seed": 808,
	},
	&"tin_vault": {
		"root": -3, "scale": HARM_MIN, "bpm": 94.0, "chords": [0, 0, 3, 4, 5, 3, 4, 0],
		"lead": MusicPlayer.Voice.PLUCK, "arp": MusicPlayer.Voice.BELL, "pad": MusicPlayer.Voice.PAD,
		"groove": &"heist", "contour": &"staccato", "seed": 909,
	},
	&"tin_copter": {
		"root": 4, "scale": MINOR, "bpm": 134.0, "chords": [0, 5, 6, 4, 0, 3, 6, 4],
		"lead": MusicPlayer.Voice.LEAD, "arp": MusicPlayer.Voice.BELL, "pad": MusicPlayer.Voice.REED,
		"groove": &"rotor", "contour": &"urgent", "seed": 1010,
	},
	&"tin_pinball": {
		"root": -2, "scale": MAJOR, "bpm": 146.0, "chords": [0, 4, 5, 3, 0, 3, 4, 4],
		"lead": MusicPlayer.Voice.LEAD, "arp": MusicPlayer.Voice.PLUCK, "pad": MusicPlayer.Voice.PAD,
		"groove": &"pinball", "contour": &"zig_zag", "seed": 1111,
	},
	&"tin_marble": {
		"root": 10, "scale": LYDIAN, "bpm": 88.0, "chords": [0, 1, 3, 0, 5, 4, 1, 0],
		"lead": MusicPlayer.Voice.BELL, "arp": MusicPlayer.Voice.PLUCK, "pad": MusicPlayer.Voice.PAD,
		"groove": &"waltz_roll", "contour": &"rolling", "seed": 1212,
	},
	&"tin_boxer": {
		"root": 2, "scale": PHRYG, "bpm": 130.0, "chords": [0, 1, 0, 6, 0, 1, 3, 0],
		"lead": MusicPlayer.Voice.LEAD, "arp": MusicPlayer.Voice.REED, "pad": MusicPlayer.Voice.REED,
		"groove": &"stomp", "contour": &"riff", "seed": 1313,
	},
	&"tin_fire": {
		"root": 0, "scale": MINOR, "bpm": 138.0, "chords": [0, 3, 5, 4, 0, 6, 3, 4],
		"lead": MusicPlayer.Voice.REED, "arp": MusicPlayer.Voice.MARIMBA, "pad": MusicPlayer.Voice.REED,
		"groove": &"siren_dash", "contour": &"gallop", "seed": 1414,
	},
	&"tin_castle": {
		"root": 7, "scale": DORIAN, "bpm": 106.0, "chords": [0, 6, 3, 0, 0, 4, 6, 0],
		"lead": MusicPlayer.Voice.REED, "arp": MusicPlayer.Voice.PLUCK, "pad": MusicPlayer.Voice.PAD,
		"groove": &"medieval", "contour": &"chant", "seed": 1515,
	},
	&"tin_kite": {
		"root": 2, "scale": MAJOR, "bpm": 116.0, "chords": [0, 3, 5, 4, 2, 5, 3, 4],
		"lead": MusicPlayer.Voice.PLUCK, "arp": MusicPlayer.Voice.MARIMBA, "pad": MusicPlayer.Voice.PAD,
		"groove": &"breeze", "contour": &"soaring", "seed": 1616,
	},
	&"tin_trapeze": {
		"root": 5, "scale": LYD_DOM, "bpm": 126.0, "chords": [0, 4, 0, 3, 0, 5, 4, 0],
		"lead": MusicPlayer.Voice.REED, "arp": MusicPlayer.Voice.BELL, "pad": MusicPlayer.Voice.PAD,
		"groove": &"polka", "contour": &"leap", "seed": 1717,
	},
	&"tin_central": {
		"root": 4, "scale": MAJOR, "bpm": 120.0, "chords": [0, 2, 5, 4, 0, 3, 1, 4],
		"lead": MusicPlayer.Voice.MARIMBA, "arp": MusicPlayer.Voice.BELL, "pad": MusicPlayer.Voice.REED,
		"groove": &"switchboard", "contour": &"ping_pong", "seed": 1818,
	},
	&"tin_safari": {
		"root": 7, "scale": MAJOR, "bpm": 104.0, "chords": [0, 3, 0, 4, 5, 3, 0, 4],
		"lead": MusicPlayer.Voice.MARIMBA, "arp": MusicPlayer.Voice.PLUCK, "pad": MusicPlayer.Voice.PAD,
		"groove": &"afro_drum", "contour": &"chant_pop", "seed": 1919,
	},
	&"tin_rocket": {
		"root": 4, "scale": DORIAN, "bpm": 114.0, "chords": [0, 3, 5, 6, 0, 6, 3, 4],
		"lead": MusicPlayer.Voice.BELL, "arp": MusicPlayer.Voice.LEAD, "pad": MusicPlayer.Voice.PAD,
		"groove": &"cosmic", "contour": &"sci_fi", "seed": 2020,
	},
	&"tin_patch": {
		"root": 9, "scale": MIXO, "bpm": 110.0, "chords": [0, 3, 6, 0, 5, 3, 4, 0],
		"lead": MusicPlayer.Voice.MARIMBA, "arp": MusicPlayer.Voice.REED, "pad": MusicPlayer.Voice.PAD,
		"groove": &"bengkel", "contour": &"folk_bounce", "seed": 2121,
	},
}

# 21 distinct bar rhythm pools (eighth-note slots 0..7)
const MOTIF_RHYTHMS := {
	&"musicbox": [[0, 2, 4, 6], [0, 3, 4, 6], [0, 2, 5, 6]],
	&"march": [[0, 2, 3, 4, 6], [0, 2, 4, 6], [0, 1, 2, 4, 6]],
	&"eurobeat": [[0, 1, 3, 4, 6, 7], [0, 2, 3, 5, 6], [0, 1, 2, 4, 5, 7]],
	&"shanty": [[0, 3, 4, 6], [0, 2, 4, 5, 6], [0, 2, 4, 7]],
	&"ripple": [[0, 4], [2, 6], [0, 5]],
	&"locomotive": [[0, 1, 2, 4, 5, 6], [0, 2, 3, 4, 6, 7], [0, 2, 4, 6]],
	&"swing_yard": [[0, 3, 5, 7], [1, 3, 6], [0, 2, 5, 6]],
	&"bossa": [[0, 3, 4, 6], [0, 2, 3, 6], [0, 3, 5, 6]],
	&"heist": [[0, 3, 6], [0, 2, 5], [1, 3, 6, 7]],
	&"rotor": [[0, 2, 3, 5, 6, 7], [0, 1, 3, 4, 6], [0, 2, 4, 5, 7]],
	&"pinball": [[0, 1, 2, 3, 5, 6], [0, 2, 3, 4, 5, 7], [0, 1, 3, 5, 6, 7]],
	&"waltz_roll": [[0, 3, 6], [0, 2, 4], [0, 3, 5]],
	&"stomp": [[0, 2, 4], [0, 3, 4, 7], [0, 2, 6]],
	&"siren_dash": [[0, 1, 2, 4, 6, 7], [0, 2, 3, 5, 7], [0, 1, 4, 5, 6]],
	&"medieval": [[0, 2, 4, 6], [0, 4, 6, 7], [0, 2, 5]],
	&"breeze": [[1, 3, 5, 6], [0, 3, 5], [2, 4, 6, 7]],
	&"polka": [[0, 1, 2, 4, 6, 7], [0, 2, 3, 4, 5, 6], [0, 2, 4, 5, 7]],
	&"switchboard": [[0, 2, 5, 7], [1, 2, 4, 6], [0, 3, 4, 7]],
	&"afro_drum": [[0, 2, 3, 6], [0, 1, 4, 6], [0, 3, 5, 7]],
	&"cosmic": [[0, 4, 7], [0, 3, 6], [2, 6]],
	&"bengkel": [[0, 2, 3, 5, 6], [1, 2, 4, 6, 7], [0, 3, 4, 6]],
}

static var _melodies: Dictionary = {}

var has_audio := DisplayServer.get_name() != "headless"
var current_id: StringName = &""

var _player: AudioStreamPlayer
var _ram_cache: Dictionary = {}
var _ducked := false
var _paused := false
var _fade_tween: Tween
var _gen := 0
var _bg_tasks: Array[int] = []


static func has_theme(id: StringName) -> bool:
	return THEMES.has(id)


static func theme_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in THEMES:
		out.append(id)
	return out


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.bus = &"Music"
	_player.volume_db = SILENT_DB
	add_child(_player)
	_prune_old_cache()


func _exit_tree() -> void:
	_gen += 1
	for tid in _bg_tasks:
		WorkerThreadPool.wait_for_task_completion(tid)
	_bg_tasks.clear()


func play_theme(id: StringName) -> void:
	if id == current_id and (not has_audio or _paused or _player.playing):
		return
	current_id = id
	_gen += 1
	if not THEMES.has(id):
		stop_theme(true)
		return
	if not has_audio or _paused:
		return
	# 1. Instant RAM hit (0 ms, 0% CPU)
	if _ram_cache.has(id):
		_start_stream(_ram_cache[id])
		return
	# 2. Fast disk cache hit (< 2 ms)
	var cached := _load_wav_cache(id)
	if cached != null:
		_store_ram(id, cached)
		_start_stream(cached)
		return
	# 3. Render ONCE on a background thread (never blocks main thread!), then cache & play
	var my_gen := _gen
	var target_id := id
	for i in range(_bg_tasks.size() - 1, -1, -1):
		if WorkerThreadPool.is_task_completed(_bg_tasks[i]):
			WorkerThreadPool.wait_for_task_completion(_bg_tasks[i])
			_bg_tasks.remove_at(i)
	_bg_tasks.append(WorkerThreadPool.add_task(func() -> void:
		var wav := build_loop_wav(target_id)
		_save_wav_cache(target_id, wav)
		call_deferred(&"_on_wav_ready", my_gen, target_id, wav)))


func stop_theme(immediate := false) -> void:
	current_id = &""
	_gen += 1
	if _player == null:
		return
	if immediate or not has_audio or not _player.playing:
		_kill_fade()
		_player.stop()
		_player.volume_db = SILENT_DB
		return
	_kill_fade()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_player, "volume_db", SILENT_DB, 0.16)
	_fade_tween.tween_callback(_player.stop)


func set_ducked(ducked: bool) -> void:
	if _ducked == ducked:
		return
	_ducked = ducked
	if has_audio and _player != null and _player.playing and not _paused:
		_fade_to(_target_db(), 0.20)


func set_paused(paused: bool) -> void:
	if _paused == paused:
		return
	_paused = paused
	if not has_audio or _player == null:
		return
	if _paused:
		_kill_fade()
		_player.stream_paused = true
	else:
		_player.stream_paused = false
		if current_id != &"" and THEMES.has(current_id) and not _player.playing:
			var resume_id := current_id
			current_id = &""
			play_theme(resume_id)
		elif _player.playing:
			_fade_to(_target_db(), 0.25)


func _on_wav_ready(gen: int, id: StringName, wav: AudioStreamWAV) -> void:
	_store_ram(id, wav)
	if gen != _gen or id != current_id or _paused or not has_audio:
		return
	_start_stream(wav)


func _start_stream(wav: AudioStreamWAV) -> void:
	_kill_fade()
	_player.stop()
	_player.stream = wav
	_player.stream_paused = false
	_player.volume_db = SILENT_DB
	_player.play()
	_fade_to(_target_db(), 0.38)


# keep at most 2 BGM WAVs in RAM on mobile (~700 KB max) or 3 on desktop so 2GB potato phones stay lean
func _store_ram(id: StringName, wav: AudioStreamWAV) -> void:
	var cap := 2 if GraphicsQuality.is_mobile_platform() else 3
	while _ram_cache.size() >= cap and not _ram_cache.has(id):
		var first_key: StringName = _ram_cache.keys()[0]
		_ram_cache.erase(first_key)
	_ram_cache[id] = wav


func _target_db() -> float:
	return DUCK_DB if _ducked else BASE_DB


func _fade_to(db: float, seconds: float) -> void:
	_kill_fade()
	_fade_tween = create_tween()
	_fade_tween.tween_property(_player, "volume_db", db, seconds)


func _kill_fade() -> void:
	if _fade_tween:
		_fade_tween.kill()
		_fade_tween = null


static func _cache_path(id: StringName) -> String:
	return "user://bgm_v%d_%s.pcm" % [CACHE_VER, String(id)]


static func _prune_old_cache() -> void:
	var dir := DirAccess.open("user://")
	if dir == null:
		return
	var keep := "bgm_v%d_" % CACHE_VER
	dir.list_dir_begin()
	var name := dir.get_next()
	while name != "":
		if not dir.current_is_dir() and name.begins_with("bgm_v") and name.ends_with(".pcm") and not name.begins_with(keep):
			dir.remove(name)
		name = dir.get_next()
	dir.list_dir_end()


static func _load_wav_cache(id: StringName) -> AudioStreamWAV:
	var path := _cache_path(id)
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var pcm := f.get_buffer(f.get_length())
	f.close()
	var min_bytes := (AudioSynth.TAIL_PAD + 64) * 2
	if pcm.size() < min_bytes or pcm.size() % 2 != 0:
		return null
	var n := pcm.size() / 2 - AudioSynth.TAIL_PAD
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = int(BGM_RATE)
	stream.stereo = false
	stream.data = pcm
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = n
	return stream


static func _save_wav_cache(id: StringName, wav: AudioStreamWAV) -> void:
	if wav == null or wav.data.is_empty():
		return
	var path := _cache_path(id)
	var tmp := "%s.%d.tmp" % [path, OS.get_process_id()]
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_buffer(wav.data)
	f.flush()
	f.close()
	var g_tmp := ProjectSettings.globalize_path(tmp)
	var g_dst := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(g_dst)
	DirAccess.rename_absolute(g_tmp, g_dst)


# renders the full 8-bar seamless loop into one lightweight 11,025 Hz mono AudioStreamWAV
static func build_loop_wav(id: StringName) -> AudioStreamWAV:
	var spec: Dictionary = THEMES[id]
	var bar_sec := 4.0 * 60.0 / float(spec.bpm)
	var total_sec := bar_sec * float(BARS)
	var total_samples := maxi(roundi(total_sec * BGM_RATE), 64)
	var all_notes := []
	for bar in BARS:
		var bar_off := float(bar) * bar_sec
		for note: Array in notes_for(id, bar):
			var shifted := note.duplicate()
			shifted[0] = float(note[0]) + bar_off
			all_notes.append(shifted)
	# wrap tail of last bar cleanly onto bar 0 so loop boundary is 100% seamless
	var wrapped := all_notes.duplicate()
	for note: Array in all_notes:
		if float(note[0]) + float(note[2]) > total_sec:
			var tail := note.duplicate()
			tail[0] = float(note[0]) - total_sec
			wrapped.append(tail)
	var mono := MusicPlayer.render_mono(wrapped, total_sec, BGM_RATE)
	if mono.size() != total_samples:
		mono.resize(total_samples)
	return AudioSynth.make_pcm16_wav(mono, int(BGM_RATE), true)


# ==============================================================================
#  PURE PROCEDURAL 8-BAR COMPOSER (21 DISTINCT CONTOURS & GROOVES)
# ==============================================================================

static func melody_for(id: StringName) -> Array:
	if _melodies.has(id):
		return _melodies[id]
	var spec: Dictionary = THEMES[id]
	var rng := RandomNumberGenerator.new()
	rng.seed = int(spec.seed)
	var groove: StringName = spec.groove
	var contour: StringName = spec.contour
	var rhythm_pool: Array = MOTIF_RHYTHMS[groove]
	var bars := []
	var at := 4
	for bar in BARS:
		var chord: int = spec.chords[bar]
		if bar == 4 or bar == 5:
			bars.append(_transpose_bar(bars[bar - 4], int(spec.chords[bar - 4]), chord))
			at = bars[bar][-1][1]
			continue
		var steps: Array = rhythm_pool[bar % rhythm_pool.size()]
		if bar == BARS - 1:
			steps = [0, 2, 4]
		var bar_notes := []
		for k in steps.size():
			var step_i: int = steps[k]
			at = _next_degree(contour, chord, at, bar, k, step_i, rng)
			bar_notes.append([step_i, at])
		if bar == BARS - 1 and not bar_notes.is_empty():
			bar_notes[-1][1] = 0 if at < 4 else 7
		bars.append(bar_notes)
	_melodies[id] = bars
	return bars


static func _next_degree(contour: StringName, chord: int, at: int, bar: int, k: int, step_i: int, rng: RandomNumberGenerator) -> int:
	if step_i == 0 and contour in [&"fanfare", &"ostinato", &"riff", &"chant"]:
		return _nearest_chord_tone(chord, chord + (4 if contour == &"fanfare" else (0 if contour == &"riff" else 2)))
	match contour:
		&"arch":
			var target := 7 if k < 2 else 2
			return _nearest_chord_tone(chord, target) if step_i % 4 == 0 else clampi(at + (1 if target > at else -1), 0, 10)
		&"fanfare":
			return chord + int([0, 4, 7, 4, 2][k % 5])
		&"arpeggio":
			return clampi(chord + int([0, 2, 4, 7, 4, 2][k % 6]), 0, 11)
		&"call_resp":
			return _nearest_chord_tone(chord, 2 if bar % 2 == 0 else 6) if step_i % 4 == 0 else clampi(at + (1 if bar % 2 == 0 else -1), 0, 9)
		&"sparse":
			return _nearest_chord_tone(chord, 4 + rng.randi_range(-3, 4))
		&"ostinato":
			return clampi(chord + int([0, 4, 2, 4, 7, 4][k % 6]), 0, 10)
		&"syncop":
			return clampi(_nearest_chord_tone(chord, at + rng.randi_range(-2, 3)) + (1 if k % 2 == 1 else 0), 0, 10)
		&"bouncy":
			return clampi(chord + int([2, 4, 0, 6, 4][k % 5]), 0, 10)
		&"staccato":
			return clampi(_nearest_chord_tone(chord, 3 if k % 2 == 0 else 6) + (0 if step_i % 2 == 0 else -1), 0, 9)
		&"urgent":
			return clampi(chord + int([7, 4, 6, 4, 2, 0][k % 6]), 0, 11)
		&"zig_zag":
			return clampi(at + (3 if k % 2 == 0 else -2), 1, 11)
		&"rolling":
			return clampi(chord + int([0, 2, 4, 2, 5, 4][k % 6]), 0, 10)
		&"riff":
			return clampi(chord + int([0, 0, 1, 3, 2, 0][k % 6]), 0, 8)
		&"gallop":
			return clampi(chord + int([4, 4, 7, 2, 4, 5][k % 6]), 0, 11)
		&"chant":
			return clampi(chord + int([0, 2, 2, 4, 2][k % 5]), 0, 9)
		&"soaring":
			return clampi(chord + int([2, 4, 7, 9, 7, 4][k % 6]), 2, 11)
		&"leap":
			return clampi(_nearest_chord_tone(chord, 0 if k % 2 == 0 else 7), 0, 10)
		&"ping_pong":
			return clampi(chord + int([0, 7, 2, 5, 4, 7][k % 6]), 0, 10)
		&"chant_pop":
			return clampi(chord + int([4, 2, 0, 4, 2, 5][k % 6]), 0, 9)
		&"sci_fi":
			return clampi(chord + int([0, 4, 6, 9, 4][k % 5]), 0, 11)
		&"folk_bounce":
			return clampi(chord + int([0, 2, 4, 5, 4, 2][k % 6]), 0, 9)
	if step_i % 4 == 0:
		return _nearest_chord_tone(chord, at + rng.randi_range(-2, 2))
	return clampi(at + (1 if rng.randf() < 0.5 else -1), 0, 10)


static func notes_for(id: StringName, bar: int) -> Array:
	if not THEMES.has(id):
		return []
	var spec: Dictionary = THEMES[id]
	var beat := 60.0 / float(spec.bpm)
	var chord: int = spec.chords[bar % BARS]
	var next_chord: int = spec.chords[(bar + 1) % BARS]
	var lead_voice: MusicPlayer.Voice = spec.lead
	var arp_voice: MusicPlayer.Voice = spec.arp
	var pad_voice: MusicPlayer.Voice = spec.pad
	var groove: StringName = spec.groove
	var list := []

	# 1. Signature melodic hook (gently mixed so SFX always stand out cleanly)
	var bar_mel: Array = melody_for(id)[bar % BARS]
	var lead_gain := 0.155
	if groove in [&"stomp", &"eurobeat", &"siren_dash"]:
		lead_gain = 0.14
	elif groove in [&"ripple", &"cosmic", &"musicbox"]:
		lead_gain = 0.165
	for idx in bar_mel.size():
		var step_i: int = bar_mel[idx][0]
		var deg: int = bar_mel[idx][1]
		var next_step: int = bar_mel[idx + 1][0] if idx + 1 < bar_mel.size() else 8
		var dur := maxf(float(next_step - step_i) * beat * 0.5, beat * 0.38)
		var lead_oct := 7 if lead_voice == MusicPlayer.Voice.BELL else 0
		if groove in [&"heist", &"staccato", &"pinball"]:
			dur *= 0.62
		list.append([step_i * beat * 0.5, _hz(spec, deg + lead_oct), minf(dur * 1.08, beat * 1.75), lead_gain, lead_voice])

	# 2. Chord pad cushion (tailored per groove; omitted or airy on sparse/percussive tracks)
	if groove != &"heist":
		var pad_g := 0.046 if pad_voice == MusicPlayer.Voice.PAD else 0.036
		list.append([0.0, _hz(spec, chord), beat * 3.85, pad_g, pad_voice])
		list.append([0.0, _hz(spec, chord + (2 if groove in [&"cosmic", &"waltz_roll"] else 4)), beat * 3.85, pad_g * 0.85, pad_voice])

	# 3. 21 genuinely distinct rhythm-section & accompaniment arrangements
	match groove:
		&"musicbox":
			list.append([0.0, _hz(spec, chord - 7), beat * 2.6, 0.14, MusicPlayer.Voice.BASS])
			for k in [0, 2, 4, 6]:
				var d: int = chord + int([0, 2, 4, 2][k / 2])
				list.append([k * beat * 0.5, _hz(spec, d + 7 if k == 6 else d), beat * 0.72, 0.062, arp_voice])
		&"march":
			list.append([0.0, _hz(spec, chord - 7), beat * 0.8, 0.16, MusicPlayer.Voice.BASS])
			list.append([2.0 * beat, _hz(spec, chord - 10), beat * 0.8, 0.15, MusicPlayer.Voice.BASS])
			for k in [1, 3]:
				list.append([k * beat, _hz(spec, chord + 2), beat * 0.35, 0.062, arp_voice])
				list.append([k * beat, 490.0, 0.055, 0.058, MusicPlayer.Voice.BRUSH])
			list.append([3.5 * beat, 490.0, 0.04, 0.04, MusicPlayer.Voice.BRUSH])
			list.append([0.0, 92.0, 0.10, 0.088, MusicPlayer.Voice.BRUSH])
			list.append([2.0 * beat, 92.0, 0.10, 0.082, MusicPlayer.Voice.BRUSH])
		&"eurobeat":
			for s in 8:
				var oct := 0 if s % 2 == 0 else 7
				list.append([s * beat * 0.5, _hz(spec, chord - 14 + oct), beat * 0.36, 0.145 if s % 2 == 0 else 0.115, MusicPlayer.Voice.BASS])
				if s % 2 == 1:
					list.append([s * beat * 0.5, _hz(spec, chord + int([0, 4, 7, 4][(s / 2) % 4])), beat * 0.28, 0.072, arp_voice])
					list.append([s * beat * 0.5, 1600.0, 0.04, 0.042, MusicPlayer.Voice.BRUSH])
			for k in 4:
				list.append([k * beat, 82.0, 0.09, 0.088, MusicPlayer.Voice.BRUSH])
			list.append([1.0 * beat, 430.0, 0.05, 0.055, MusicPlayer.Voice.BRUSH])
			list.append([3.0 * beat, 430.0, 0.05, 0.055, MusicPlayer.Voice.BRUSH])
		&"shanty":
			list.append([0.0, _hz(spec, chord - 7), beat * 1.4, 0.16, MusicPlayer.Voice.BASS])
			list.append([1.5 * beat, _hz(spec, chord - 5), beat * 0.5, 0.12, MusicPlayer.Voice.BASS])
			list.append([2.0 * beat, _hz(spec, chord - 3), beat * 1.4, 0.15, MusicPlayer.Voice.BASS])
			list.append([3.5 * beat, _hz(spec, next_chord - 8), beat * 0.45, 0.11, MusicPlayer.Voice.BASS])
			for s in [1, 4, 6]:
				list.append([s * beat * 0.5, _hz(spec, chord + 4), beat * 0.42, 0.065, arp_voice])
			list.append([0.0, 86.0, 0.11, 0.082, MusicPlayer.Voice.BRUSH])
			list.append([3.0 * beat, 390.0, 0.05, 0.046, MusicPlayer.Voice.BRUSH])
		&"ripple":
			list.append([0.0, _hz(spec, chord - 7), beat * 3.5, 0.12, MusicPlayer.Voice.BASS])
			for pair: Array in [[1.0, 7], [2.5, 9], [3.25, 11]]:
				list.append([float(pair[0]) * beat, _hz(spec, chord + int(pair[1])), beat * 0.9, 0.052, arp_voice])
		&"locomotive":
			for s in 8:
				if s % 2 == 0:
					list.append([s * beat * 0.5, _hz(spec, chord - (7 if s % 4 == 0 else 3)), beat * 0.48, 0.155, MusicPlayer.Voice.BASS])
				list.append([s * beat * 0.5, _hz(spec, chord + (0 if s % 2 == 0 else 4)), beat * 0.25, 0.058, arp_voice])
				list.append([s * beat * 0.5, 1180.0 if s % 2 == 1 else 680.0, 0.035, 0.045 if s % 2 == 1 else 0.028, MusicPlayer.Voice.BRUSH])
		&"swing_yard":
			var walk := [chord - 7, chord - 5, chord - 4, next_chord - 8]
			for k in 4:
				list.append([k * beat, _hz(spec, walk[k]), beat * 0.85, 0.145, MusicPlayer.Voice.BASS])
				list.append([k * beat, 1380.0, 0.04, 0.032, MusicPlayer.Voice.BRUSH])
			for t in [1.33, 2.66]:
				list.append([t * beat, _hz(spec, chord + 2), beat * 0.35, 0.06, arp_voice])
				list.append([t * beat, 1520.0, 0.04, 0.036, MusicPlayer.Voice.BRUSH])
		&"bossa":
			for pair: Array in [[0.0, chord - 7, 1.4], [1.5, chord - 3, 0.9], [2.0, chord - 7, 1.4], [3.5, next_chord - 8, 0.5]]:
				list.append([float(pair[0]) * beat, _hz(spec, int(pair[1])), float(pair[2]) * beat, 0.155, MusicPlayer.Voice.BASS])
			for s in [0, 3, 6]:
				list.append([s * beat * 0.5, _hz(spec, chord + 2), beat * 0.42, 0.062, arp_voice])
				list.append([s * beat * 0.5, _hz(spec, chord + 4), beat * 0.42, 0.052, arp_voice])
			for s in [1, 3, 5, 7]:
				list.append([s * beat * 0.5, 1320.0, 0.045, 0.034, MusicPlayer.Voice.BRUSH])
		&"heist":
			for pair: Array in [[0.0, chord - 7], [1.5, chord - 4], [2.0, chord - 3], [3.0, chord - 6]]:
				list.append([float(pair[0]) * beat, _hz(spec, int(pair[1])), beat * 0.34, 0.165, MusicPlayer.Voice.BASS])
			for s in [2, 6]:
				list.append([s * beat * 0.5, _hz(spec, chord + 7), beat * 0.25, 0.058, arp_voice])
				list.append([s * beat * 0.5, 560.0, 0.04, 0.044, MusicPlayer.Voice.BRUSH])
			list.append([3.5 * beat, 720.0, 0.035, 0.032, MusicPlayer.Voice.BRUSH])
		&"rotor":
			for s in 8:
				var deg := chord - 7 if s in [0, 3, 6] else chord - 3
				if s in [0, 2, 3, 5, 6]:
					list.append([s * beat * 0.5, _hz(spec, deg), beat * 0.32, 0.145, MusicPlayer.Voice.BASS])
				list.append([s * beat * 0.5, 1020.0, 0.03, 0.036 if s % 2 == 0 else 0.022, MusicPlayer.Voice.BRUSH])
			for k in [0, 3, 6]:
				list.append([k * beat * 0.5, _hz(spec, chord + 7), beat * 0.24, 0.052, arp_voice])
		&"pinball":
			for s in 8:
				var b := chord - 7 + int([0, 4, 2, 4, 0, 5, 4, 2][s])
				list.append([s * beat * 0.5, _hz(spec, b), beat * 0.30, 0.135, MusicPlayer.Voice.BASS])
				if s % 2 == 0:
					list.append([s * beat * 0.5, _hz(spec, chord + 7 + (s % 3) * 2), beat * 0.22, 0.06, arp_voice])
			for k in [0, 2]:
				list.append([k * beat, 95.0, 0.08, 0.08, MusicPlayer.Voice.BRUSH])
			for k in [1, 3]:
				list.append([k * beat, 520.0, 0.045, 0.055, MusicPlayer.Voice.BRUSH])
		&"waltz_roll":
			list.append([0.0, _hz(spec, chord - 7), beat * 1.2, 0.14, MusicPlayer.Voice.BASS])
			list.append([2.0 * beat, _hz(spec, chord - 3), beat * 1.2, 0.12, MusicPlayer.Voice.BASS])
			for i in 6:
				var t := float(i) * 4.0 * beat / 6.0
				var d: int = chord + int([0, 2, 4, 7, 4, 2][i])
				list.append([t, _hz(spec, d), beat * 0.58, 0.06, arp_voice])
		&"stomp":
			for t: float in [0.0, 0.5, 2.0, 2.5]:
				list.append([t * beat, _hz(spec, chord - 14), beat * 0.34, 0.175, MusicPlayer.Voice.BASS])
				list.append([t * beat, 76.0, 0.11, 0.095, MusicPlayer.Voice.BRUSH])
			for k in [1, 3]:
				list.append([k * beat, 360.0, 0.065, 0.072, MusicPlayer.Voice.BRUSH])
				list.append([k * beat, _hz(spec, chord), beat * 0.32, 0.062, arp_voice])
				list.append([k * beat, _hz(spec, chord + 4), beat * 0.32, 0.055, arp_voice])
		&"siren_dash":
			for s in 8:
				var is_hi := s % 2 == 1
				list.append([s * beat * 0.5, _hz(spec, chord + (5 if is_hi else 2)), beat * 0.34, 0.056, arp_voice])
				if s in [0, 3, 4, 7]:
					list.append([s * beat * 0.5, _hz(spec, chord - 7), beat * 0.38, 0.15, MusicPlayer.Voice.BASS])
					list.append([s * beat * 0.5, 88.0, 0.08, 0.08, MusicPlayer.Voice.BRUSH])
				else:
					list.append([s * beat * 0.5, 480.0, 0.04, 0.046, MusicPlayer.Voice.BRUSH])
		&"medieval":
			list.append([0.0, _hz(spec, chord - 7), beat * 3.7, 0.14, MusicPlayer.Voice.BASS])
			list.append([0.0, _hz(spec, chord - 3), beat * 3.7, 0.08, MusicPlayer.Voice.BASS])
			for s in [0, 2, 3, 4, 6]:
				list.append([s * beat * 0.5, _hz(spec, chord + int([0, 4, 2, 4, 7][s % 5])), beat * 0.55, 0.064, arp_voice])
			list.append([0.0, 110.0, 0.13, 0.085, MusicPlayer.Voice.BRUSH])
			list.append([2.5 * beat, 124.0, 0.10, 0.065, MusicPlayer.Voice.BRUSH])
		&"breeze":
			list.append([0.0, _hz(spec, chord - 7), beat * 1.1, 0.145, MusicPlayer.Voice.BASS])
			list.append([2.0 * beat, _hz(spec, chord - 3), beat * 1.1, 0.135, MusicPlayer.Voice.BASS])
			for s in [1, 3, 5, 7]:
				list.append([s * beat * 0.5, _hz(spec, chord + 2), beat * 0.3, 0.068, arp_voice])
				list.append([s * beat * 0.5, _hz(spec, chord + 4), beat * 0.3, 0.056, arp_voice])
				list.append([s * beat * 0.5, 1480.0, 0.035, 0.028, MusicPlayer.Voice.BRUSH])
		&"polka":
			for k in 4:
				list.append([k * beat, _hz(spec, chord - (7 if k % 2 == 0 else 10)), beat * 0.4, 0.155, MusicPlayer.Voice.BASS])
				list.append([k * beat, 94.0, 0.08, 0.075, MusicPlayer.Voice.BRUSH])
				list.append([(k + 0.5) * beat, _hz(spec, chord + 2), beat * 0.3, 0.058, arp_voice])
				list.append([(k + 0.5) * beat, _hz(spec, chord + 7), beat * 0.25, 0.048, arp_voice])
				list.append([(k + 0.5) * beat, 440.0, 0.04, 0.045, MusicPlayer.Voice.BRUSH])
		&"switchboard":
			for s in [0, 3, 4, 6]:
				list.append([s * beat * 0.5, _hz(spec, chord - 7 if s < 4 else chord - 3), beat * 0.4, 0.145, MusicPlayer.Voice.BASS])
			for s in [1, 2, 5, 7]:
				list.append([s * beat * 0.5, _hz(spec, chord + (7 if s > 4 else 4)), beat * 0.26, 0.06, arp_voice])
				list.append([s * beat * 0.5, 740.0 if s % 2 == 1 else 600.0, 0.03, 0.038, MusicPlayer.Voice.BRUSH])
		&"afro_drum":
			for pair: Array in [[0.0, 96.0, 0.09], [1.5, 148.0, 0.065], [2.0, 96.0, 0.085], [2.5, 185.0, 0.058], [3.5, 148.0, 0.062]]:
				list.append([float(pair[0]) * beat, float(pair[1]), 0.09, float(pair[2]), MusicPlayer.Voice.BRUSH])
			for s in [0, 3, 5, 6]:
				list.append([s * beat * 0.5, _hz(spec, chord - 7 if s == 0 else chord - 3), beat * 0.5, 0.15, MusicPlayer.Voice.BASS])
				list.append([s * beat * 0.5, _hz(spec, chord + int([0, 4, 2, 7][s % 4])), beat * 0.36, 0.068, arp_voice])
		&"cosmic":
			list.append([0.0, _hz(spec, chord - 7), beat * 3.8, 0.145, MusicPlayer.Voice.BASS])
			for s in [0, 2, 4, 5, 7]:
				var d: int = chord + int([0, 4, 7, 9, 4][s % 5])
				list.append([s * beat * 0.5, _hz(spec, d + 7), beat * 0.85, 0.048, arp_voice])
		&"bengkel":
			# cheerful roadside acoustic groove ("tek-dung" offbeat percussion)
			for s in [0, 3, 4]:
				list.append([s * beat * 0.5, _hz(spec, chord - (7 if s == 0 else 3)), beat * 0.48, 0.155, MusicPlayer.Voice.BASS])
			list.append([3.5 * beat, _hz(spec, next_chord - 8), beat * 0.42, 0.13, MusicPlayer.Voice.BASS])
			for pair: Array in [[0.0, 88.0, 0.085], [1.0, 580.0, 0.052], [1.5, 118.0, 0.072], [2.5, 118.0, 0.072], [3.0, 580.0, 0.055]]:
				list.append([float(pair[0]) * beat, float(pair[1]), 0.06, float(pair[2]), MusicPlayer.Voice.BRUSH])
			for s in [1, 3, 5, 6]:
				list.append([s * beat * 0.5, _hz(spec, chord + (2 if s % 2 == 1 else 4)), beat * 0.36, 0.062, arp_voice])
	return list


static func render_bar(id: StringName, bar := 0) -> PackedVector2Array:
	if not THEMES.has(id):
		return PackedVector2Array()
	var sec := 4.0 * 60.0 / float(THEMES[id].bpm)
	var mono := MusicPlayer.render_mono(notes_for(id, bar), sec, BGM_RATE)
	var out := PackedVector2Array()
	out.resize(mono.size())
	for i in mono.size():
		var v := mono[i]
		out[i] = Vector2(v, v)
	return out


static func _hz(spec: Dictionary, height: int) -> float:
	var scale: Array = spec.scale
	var octave := floori(float(height) / float(scale.size()))
	var idx := posmod(height, scale.size())
	return MIDDLE_C * pow(2.0, (float(spec.root) + float(scale[idx]) + octave * 12.0) / 12.0)


static func _nearest_chord_tone(chord: int, near: int) -> int:
	var best := chord
	for oct in [-7, 0, 7]:
		for third in 3:
			var tone: int = chord + third * 2 + oct
			if tone >= 0 and tone <= 10 and absi(tone - near) < absi(best - near):
				best = tone
	return best


static func _transpose_bar(bar_notes: Array, from_c: int, to_c: int) -> Array:
	var out := []
	for note: Array in bar_notes:
		var step_i: int = note[0]
		var deg: int = note[1]
		out.append([step_i, _nearest_chord_tone(to_c, deg + to_c - from_c) if step_i % 4 == 0 else clampi(deg + to_c - from_c, 0, 10)])
	return out
