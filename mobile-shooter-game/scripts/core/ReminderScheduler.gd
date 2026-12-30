class_name ReminderScheduler
extends RefCounted

# schedules a local Android notification 12 hours after the player leaves the game,
# and cancels it immediately when the player returns. bridges to the native
# OneBoxxNotify Godot v2 Android plugin when running on Android, and supports a
# fake plugin backend for headless tests.

const SINGLETON := "OneBoxxNotify"
const DELAY_HOURS := 12
const DELAY_SECONDS := DELAY_HOURS * 3600
const APP_TITLE := "ONEBOXX MANYGAMES"

const MESSAGES := {
	&"en": [
		"Ready for a quick break? 21 pocket games are waiting in ONEBOXX!",
		"It's been 12 hours! Jump back in and beat your high score!",
		"Your pocket console misses you! Pick a cartridge and play a round!",
	],
	&"id": [
		"Kangen main? 21 game saku di ONEBOXX siap dimainkan lagi!",
		"Sudah 12 jam nih! Yuk santai sebentar dan pecahkan rekor barumu!",
		"Konsol sakumu menunggu! Pilih satu game dan main sejenak yuk!",
	],
	&"es": [
		"¿Listo para una pausa? ¡21 minijuegos te esperan en ONEBOXX!",
		"¡Han pasado 12 horas! Vuelve y supera tu récord.",
		"¡Tu consola portátil te espera! Elige un juego y juega una ronda.",
	],
	&"pt": [
		"Bora uma pausa rápida? 21 minijogos esperam por você no ONEBOXX!",
		"Já se passaram 12 horas! Volte e bata seu recorde!",
		"Seu console de bolso está esperando! Escolha um jogo agora.",
	],
	&"ru": [
		"Пора сделать перерыв? 21 мини-игра ждёт тебя в ONEBOXX!",
		"Прошло 12 часов! Возвращайся и побей свой рекорд!",
		"Твоя карманная консоль скучает! Выбери игру и сыграй раунд!",
	],
	&"zh": [
		"休息一下吗？ONEBOXX 的 21 款小游戏等你来玩！",
		"已经 12 小时啦！回来刷新你的最高分吧！",
		"掌机想你了！挑一款卡带来一局吧！",
	],
	&"ja": [
		"ちょっと一息？ONEBOXX の 21 ゲームが待っています！",
		"12時間たちました！ハイスコア更新に挑戦しよう！",
		"ポケット機が待っています！好きなゲームをひと遊び！",
	],
	&"fr": [
		"Une petite pause ? 21 mini-jeux t'attendent dans ONEBOXX !",
		"12 heures déjà ! Reviens battre ton record !",
		"Ta console de poche t'attend ! Choisis un jeu et lance-toi !",
	],
	&"de": [
		"Zeit für eine Pause? 21 Minispiele warten in ONEBOXX!",
		"12 Stunden vorbei! Komm zurück und knack deinen Rekord!",
		"Deine Taschenkonsole wartet! Schnapp dir ein Spiel!",
	],
}

const GAME_MSG := {
	&"en": "Ready for another round of %s? Come beat your best score!",
	&"id": "Yuk lanjut main %s! Rekor barumu sudah menunggu!",
	&"es": "¿Otra ronda de %s? ¡Ven a superar tu mejor puntuación!",
	&"pt": "Mais uma rodada de %s? Venha bater seu recorde!",
	&"ru": "Ещё раунд в %s? Побей свой лучший результат!",
	&"zh": "再来一局 %s 吗？刷新你的最高分吧！",
	&"ja": "%s をもう一勝負？自己ベストを更新しよう！",
	&"fr": "Une autre partie de %s ? Viens battre ton record !",
	&"de": "Noch eine Runde %s? Schlag deinen Highscore!",
}

var enabled := true
var permission_asked := false
var scheduled_count := 0
var cancelled_count := 0
var last_delay_seconds := 0
var last_title := ""
var last_body := ""

var _plugin: Object = null
var _plugin_checked := false
var _rotation := 0


func set_plugin_for_test(fake: Object) -> void:
	_plugin = fake
	_plugin_checked = true


func is_available() -> bool:
	return _get_plugin() != null


func has_permission() -> bool:
	var plugin := _get_plugin()
	if plugin == null or not plugin.has_method("hasPermission"):
		return true
	return bool(plugin.call("hasPermission"))


# asks Android 13+ POST_NOTIFICATIONS runtime permission politely once
func maybe_request_permission() -> bool:
	if not enabled or permission_asked:
		return false
	var plugin := _get_plugin()
	if plugin == null:
		return false
	if has_permission():
		permission_asked = true
		return false
	permission_asked = true
	if plugin.has_method("requestPermission"):
		plugin.call("requestPermission")
	return true


func on_app_active() -> void:
	cancel()


func on_app_background(lang: StringName, last_game_title := "", message_index := -1) -> bool:
	if not enabled:
		cancel()
		return false
	var title := APP_TITLE
	var body := pick_message(lang, last_game_title, message_index)
	last_title = title
	last_body = body
	last_delay_seconds = DELAY_SECONDS
	scheduled_count += 1
	var plugin := _get_plugin()
	if plugin != null and plugin.has_method("scheduleReminder"):
		plugin.call("scheduleReminder", DELAY_SECONDS, title, body)
	return true


func cancel() -> void:
	cancelled_count += 1
	last_delay_seconds = 0
	var plugin := _get_plugin()
	if plugin != null and plugin.has_method("cancelReminder"):
		plugin.call("cancelReminder")


func set_enabled(value: bool) -> bool:
	enabled = value
	if not enabled:
		cancel()
		return false
	# re-enabling explicitly in Settings may re-trigger the OS permission check if not granted yet
	permission_asked = false
	return maybe_request_permission()


func pick_message(lang: StringName, last_game_title := "", message_index := -1) -> String:
	var pool: Array[String] = []
	var base: Array = MESSAGES.get(lang, MESSAGES[&"en"])
	for line: String in base:
		pool.append(line)
	if last_game_title != "":
		var fmt: String = GAME_MSG.get(lang, GAME_MSG[&"en"])
		pool.append(fmt % last_game_title)
	var idx: int
	if message_index >= 0:
		idx = posmod(message_index, pool.size())
	else:
		var seed_idx := int(Time.get_unix_time_from_system()) + _rotation
		_rotation += 1
		idx = posmod(seed_idx, pool.size())
	return pool[idx]


func _get_plugin() -> Object:
	if _plugin != null:
		return _plugin
	if not _plugin_checked:
		_plugin_checked = true
		if Engine.has_singleton(SINGLETON):
			_plugin = Engine.get_singleton(SINGLETON)
	return _plugin
