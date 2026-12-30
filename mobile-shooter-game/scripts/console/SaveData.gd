class_name SaveData
extends RefCounted

signal recorded

const PROGRESS := "progress"
const BEST := "best"
const DIFFICULTY := "difficulty"
const SETTINGS := "settings"
const SHOP := "shop"

var path: String
# high score per cartridge
var best: Dictionary = {}
# remembered difficulty per cartridge
var difficulties: Dictionary = {}
var meta_currency := 0
var muted := false
var music_muted := false
var skin := 0
var language: StringName = Loc.system_language()
var quality: GraphicsQuality.Preset = GraphicsQuality.DEFAULT
var notifications_enabled := true
var notification_prompted := false
# seconds the player hears everything late, measured in Tin Beat
var lag := 0.0
# what the store said last, see Shop
var is_owned := false
# where the shelf opens
var last_played := &""
var recovered_from_backup := false


func _init(save_path := "user://save.cfg") -> void:
	path = save_path
	if _load_file(path):
		return
	var bak_path := backup_path()
	if FileAccess.file_exists(bak_path) and _load_file(bak_path):
		recovered_from_backup = true
		write()


func backup_path() -> String:
	return path + ".bak"


func best_of(id: StringName) -> int:
	return best.get(id, 0)


func difficulty_of(id: StringName) -> Difficulty.Level:
	return Difficulty.clamp_level(int(difficulties.get(id, Difficulty.DEFAULT)))


func set_difficulty(id: StringName, level: Difficulty.Level) -> void:
	difficulties[id] = Difficulty.clamp_level(level)
	write()


func record(id: StringName, score: int) -> bool:
	var clean_score := maxi(score, 0)
	var is_best := clean_score > best_of(id)
	best[id] = maxi(best_of(id), clean_score)
	write()
	recorded.emit()
	return is_best


# 4-step atomic save: write temp -> read back & verify -> backup valid primary -> replace primary
func write() -> bool:
	var file := _build_config()
	var tmp_path := "%s.%d.tmp" % [path, OS.get_process_id()]
	var err := file.save(tmp_path)
	if err != OK:
		push_warning("save temp failed: %s" % error_string(err))
		_remove_if_exists(tmp_path)
		return false

	# verify the written temp file before trusting it
	var verify := ConfigFile.new()
	if verify.load(tmp_path) != OK or not _is_valid_config(verify, true):
		push_warning("save verification failed for %s" % tmp_path)
		_remove_if_exists(tmp_path)
		return false

	# back up the existing primary file only if it is itself valid
	if FileAccess.file_exists(path) and _can_load_valid(path):
		var bak_path := backup_path()
		var bak_tmp := "%s.%d.tmp" % [bak_path, OS.get_process_id()]
		var g_src := ProjectSettings.globalize_path(path)
		var g_bak_tmp := ProjectSettings.globalize_path(bak_tmp)
		var g_bak := ProjectSettings.globalize_path(bak_path)
		if DirAccess.copy_absolute(g_src, g_bak_tmp) == OK:
			_replace_file(g_bak_tmp, g_bak)
		else:
			_remove_if_exists(bak_tmp)

	var g_tmp := ProjectSettings.globalize_path(tmp_path)
	var g_dst := ProjectSettings.globalize_path(path)
	if not _replace_file(g_tmp, g_dst):
		push_warning("save rename failed: %s -> %s" % [tmp_path, path])
		_remove_if_exists(tmp_path)
		return false
	return true


func _build_config() -> ConfigFile:
	var file := ConfigFile.new()
	for id: StringName in best:
		file.set_value(BEST, id, maxi(int(best[id]), 0))
	for id: StringName in difficulties:
		file.set_value(DIFFICULTY, id, int(Difficulty.clamp_level(int(difficulties[id]))))
	file.set_value(PROGRESS, "meta_currency", maxi(meta_currency, 0))
	file.set_value(SETTINGS, "muted", bool(muted))
	file.set_value(SETTINGS, "music_muted", bool(music_muted))
	file.set_value(SETTINGS, "skin", maxi(skin, 0))
	var clean_lang := language if language in Loc.LANGUAGES else &"en"
	file.set_value(SETTINGS, "language", String(clean_lang))
	file.set_value(SETTINGS, "quality", int(GraphicsQuality.clamp_preset(int(quality))))
	file.set_value(SETTINGS, "notifications_enabled", bool(notifications_enabled))
	file.set_value(SETTINGS, "notification_prompted", bool(notification_prompted))
	var clean_lag := lag if is_finite(lag) else 0.0
	file.set_value(SETTINGS, "lag", clampf(clean_lag, -1.0, 1.0))
	file.set_value(SETTINGS, "last_played", String(last_played))
	file.set_value(SHOP, "is_owned", bool(is_owned))
	return file


func _load_file(file_path: String) -> bool:
	if not FileAccess.file_exists(file_path):
		return false
	var file := ConfigFile.new()
	if file.load(file_path) != OK or not _is_valid_config(file, false):
		return false
	_apply_config(file)
	return true


func _apply_config(file: ConfigFile) -> void:
	best.clear()
	difficulties.clear()
	# from when Tin Platoon was the only game
	if file.has_section_key(PROGRESS, "high_score"):
		best[&"tin_platoon"] = maxi(int(file.get_value(PROGRESS, "high_score")), 0)
	if file.has_section(BEST):
		for id in file.get_section_keys(BEST):
			best[StringName(id)] = maxi(int(file.get_value(BEST, id)), 0)
	if file.has_section(DIFFICULTY):
		for id in file.get_section_keys(DIFFICULTY):
			difficulties[StringName(id)] = Difficulty.clamp_level(int(file.get_value(DIFFICULTY, id)))
	meta_currency = maxi(int(file.get_value(PROGRESS, "meta_currency", 0)), 0)
	muted = bool(file.get_value(SETTINGS, "muted", false))
	music_muted = bool(file.get_value(SETTINGS, "music_muted", false))
	skin = maxi(int(file.get_value(SETTINGS, "skin", 0)), 0)
	var default_lang := Loc.system_language()
	var saved_lang := StringName(file.get_value(SETTINGS, "language", String(default_lang)))
	language = saved_lang if saved_lang in Loc.LANGUAGES else default_lang
	quality = GraphicsQuality.clamp_preset(int(file.get_value(SETTINGS, "quality", int(GraphicsQuality.DEFAULT))))
	notifications_enabled = bool(file.get_value(SETTINGS, "notifications_enabled", true))
	notification_prompted = bool(file.get_value(SETTINGS, "notification_prompted", false))
	var raw_lag := float(file.get_value(SETTINGS, "lag", 0.0))
	lag = clampf(raw_lag, -1.0, 1.0) if is_finite(raw_lag) else 0.0
	is_owned = bool(file.get_value(SHOP, "is_owned", false))
	last_played = StringName(file.get_value(SETTINGS, "last_played", ""))


func _can_load_valid(file_path: String) -> bool:
	var file := ConfigFile.new()
	return file.load(file_path) == OK and _is_valid_config(file, false)


static func _is_valid_config(file: ConfigFile, strict: bool) -> bool:
	if strict:
		if not file.has_section(SETTINGS) or not file.has_section(PROGRESS):
			return false
		if not file.has_section_key(SETTINGS, "muted") or not file.has_section_key(SETTINGS, "language"):
			return false
	elif not file.has_section(SETTINGS) and not file.has_section_key(PROGRESS, "high_score") and not file.has_section(BEST):
		return false
	if file.has_section_key(SETTINGS, "lag"):
		var raw: Variant = file.get_value(SETTINGS, "lag")
		if (raw is float or raw is int) and not is_finite(float(raw)):
			return false
	return true


static func _replace_file(global_src: String, global_dst: String) -> bool:
	if DirAccess.rename_absolute(global_src, global_dst) == OK:
		return true
	if FileAccess.file_exists(global_dst):
		DirAccess.remove_absolute(global_dst)
		return DirAccess.rename_absolute(global_src, global_dst) == OK
	return false


static func _remove_if_exists(file_path: String) -> void:
	if FileAccess.file_exists(file_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(file_path))
