class_name AdBreaks
extends RefCounted

# shows an interstitial ad in two cases:
# 1. immediately on eject once active play time in the cartridge reaches EJECT_MIN_PLAY seconds
# 2. immediately on every GAME_OVER_AD_COUNT-th game over (across minigames)
# whenever an ad is shown, both counters reset so two ads never fire back-to-back

const EJECT_MIN_PLAY := 25.0
const GAME_OVER_AD_COUNT := 3

var play_time := 0.0
var game_overs := 0
var _pending_game_over_ad := false


func reset_play_time() -> void:
	play_time = 0.0


func add_play_time(delta: float) -> void:
	if delta > 0.0 and is_finite(delta):
		play_time += minf(delta, 0.25)


func record_game_over() -> void:
	game_overs += 1
	if game_overs >= GAME_OVER_AD_COUNT:
		_pending_game_over_ad = true


func can_show_on_eject() -> bool:
	return play_time >= EJECT_MIN_PLAY or _pending_game_over_ad


func is_game_over_ad_pending() -> bool:
	return _pending_game_over_ad


# asked whenever the player ejects a minigame back to the shelf; always resets the session timer
func take_eject(is_ready: bool) -> bool:
	var is_due := is_ready and can_show_on_eject()
	play_time = 0.0
	if is_due:
		game_overs = 0
		_pending_game_over_ad = false
	elif _pending_game_over_ad:
		game_overs = 0
		_pending_game_over_ad = false
	return is_due


# asked once the game-over menu is ready to show after the Nth game over
func take_game_over(is_ready: bool) -> bool:
	if not _pending_game_over_ad:
		return false
	_pending_game_over_ad = false
	game_overs = 0
	if is_ready:
		play_time = 0.0
		return true
	return false
