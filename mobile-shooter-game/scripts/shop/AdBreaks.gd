class_name AdBreaks
extends RefCounted

# shows an interstitial ad in three cases (two placements):
# - placement &"eject" (close-mini-game):
#   1. immediately on eject once active play time in the cartridge reaches EJECT_MIN_PLAY (60s)
#   2. immediately on eject after EJECT_AD_COUNT (3) played sessions under 60s (same or different games)
# - placement &"game_over" (game-over-three-times):
#   3. immediately on every GAME_OVER_AD_COUNT-th (3rd) game over (across minigames)
# whenever an ad is shown, all counters reset so two ads never fire back-to-back

const EJECT_MIN_PLAY := 60.0
const EJECT_AD_COUNT := 3
const GAME_OVER_AD_COUNT := 3

var play_time := 0.0
var short_ejects := 0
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
	return play_time >= EJECT_MIN_PLAY or _pending_game_over_ad or (play_time > 0.0 and short_ejects + 1 >= EJECT_AD_COUNT)


func is_game_over_ad_pending() -> bool:
	return _pending_game_over_ad


# asked whenever the player ejects a minigame back to the shelf; always resets the session timer
func take_eject(is_ready: bool) -> bool:
	var played := play_time > 0.0
	var hit_time := play_time >= EJECT_MIN_PLAY
	var hit_count := played and not hit_time and short_ejects + 1 >= EJECT_AD_COUNT
	var should_trigger := hit_time or hit_count or _pending_game_over_ad
	play_time = 0.0
	if should_trigger:
		short_ejects = 0
		game_overs = 0
		_pending_game_over_ad = false
		return is_ready
	if played:
		short_ejects += 1
	return false


# asked once the game-over menu is ready to show after the Nth game over
func take_game_over(is_ready: bool) -> bool:
	if not _pending_game_over_ad:
		return false
	_pending_game_over_ad = false
	game_overs = 0
	if is_ready:
		play_time = 0.0
		short_ejects = 0
		return true
	return false
