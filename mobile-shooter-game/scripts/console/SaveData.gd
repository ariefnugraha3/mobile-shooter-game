class_name SaveData
extends RefCounted

signal recorded

const PROGRESS := "progress"
const BEST := "best"
const SETTINGS := "settings"
const SHOP := "shop"

var path: String
# high score per cartridge
var best: Dictionary = {}
var meta_currency := 0
var muted := false
var skin := 0
var language: StringName = &"en"
# seconds the player hears everything late, measured in Tin Beat
var lag := 0.0
# what the store said last, see Shop
var is_owned := false
# where the shelf opens
var last_played := &""


func _init(save_path := "user://save.cfg") -> void:
	path = save_path
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return
	# from when Tin Platoon was the only game
	if file.has_section_key(PROGRESS, "high_score"):
		best[&"tin_platoon"] = int(file.get_value(PROGRESS, "high_score"))
	if file.has_section(BEST):
		for id in file.get_section_keys(BEST):
			best[StringName(id)] = int(file.get_value(BEST, id))
	meta_currency = int(file.get_value(PROGRESS, "meta_currency", 0))
	muted = bool(file.get_value(SETTINGS, "muted", false))
	skin = int(file.get_value(SETTINGS, "skin", 0))
	var saved_lang := StringName(file.get_value(SETTINGS, "language", "en"))
	language = saved_lang if saved_lang in Loc.LANGUAGES else &"en"
	lag = float(file.get_value(SETTINGS, "lag", 0.0))
	is_owned = bool(file.get_value(SHOP, "is_owned", false))
	last_played = StringName(file.get_value(SETTINGS, "last_played", ""))


func best_of(id: StringName) -> int:
	return best.get(id, 0)


func record(id: StringName, score: int) -> bool:
	var is_best := score > best_of(id)
	best[id] = maxi(best_of(id), score)
	write()
	recorded.emit()
	return is_best


func write() -> void:
	var file := ConfigFile.new()
	for id: StringName in best:
		file.set_value(BEST, id, best[id])
	file.set_value(PROGRESS, "meta_currency", meta_currency)
	file.set_value(SETTINGS, "muted", muted)
	file.set_value(SETTINGS, "skin", skin)
	file.set_value(SETTINGS, "language", String(language))
	file.set_value(SETTINGS, "lag", lag)
	file.set_value(SETTINGS, "last_played", String(last_played))
	file.set_value(SHOP, "is_owned", is_owned)
	var err := file.save(path)
	if err != OK:
		push_warning("save failed: %s" % error_string(err))
