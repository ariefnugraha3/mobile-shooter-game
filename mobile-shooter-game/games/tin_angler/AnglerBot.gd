class_name AnglerBot
extends RefCounted

# fishes like a person: it sees what the fish does a moment late and then turns or stops.
# plays behind the title screen and in tests

# seconds until it reacts, how far casts miss, tension it dares to reel at, turns per second
var reflex := 0.25
var miss := 0.6
var nerve := 0.72
var pace := 2.4
# how often it strikes at a leaping fish
var wit := 0.7
# how often it notices a change much too late
var lapse := 0.1

# its two hands
var crank := 0.0
var is_pressing := false

var _target := Vector2(0, -9)
var _phase := -1
var _wait := 0.0
var _seen := Tussle.Mood.RESTING
var _notice := 0.0
var _news := Tussle.Mood.RESTING
var _will_yank := false


func play(game: TinAngler, delta: float) -> void:
	if game.phase != _phase:
		_phase = game.phase
		_wait = reflex * randf_range(0.8, 1.4)
		is_pressing = false
		crank = 0.0
		_seen = Tussle.Mood.RESTING
		_news = _seen
		if game.phase == TinAngler.Phase.AIMING:
			_pick(game)
	_wait -= delta
	match game.phase:
		TinAngler.Phase.AIMING:
			_cast(game)
		TinAngler.Phase.BITING:
			is_pressing = _wait <= 0.0
		TinAngler.Phase.FIGHTING:
			_fight(game, delta)
		TinAngler.Phase.SAILING:
			crank = pace


func _pick(game: TinAngler) -> void:
	var best := -INF
	_wait = 0.3 + reflex
	for one in game.shoal:
		if not one.is_swimming or one.mode != TinFish.Mode.ROAMING:
			continue
		var way := one.spot() - TinAngler.BOW
		var worth := one.points() / 100.0 - way.length() * 0.12 + randf()
		if worth > best:
			best = worth
			_target = way * (1.0 - 1.6 / way.length()) + Vector2(randf_range(-miss, miss), randf_range(-miss, miss))


func _cast(game: TinAngler) -> void:
	var off := clampf(atan2(_target.x, -_target.y), -TinAngler.AIM_LIMIT, TinAngler.AIM_LIMIT) - game.aim
	crank = clampf(off * 14.0, -pace, pace)
	if is_pressing:
		var far := inverse_lerp(TinAngler.CAST_NEAR, TinAngler.CAST_FAR, _target.length())
		is_pressing = game.power < clampf(far, 0.02, 0.97)
	elif _wait <= 0.0 and absf(off) < 0.05:
		is_pressing = true


func _fight(game: TinAngler, delta: float) -> void:
	if game.tussle.mood != _news:
		# a run that follows the warning is no news
		if not (_news == Tussle.Mood.WINDING and game.tussle.mood == Tussle.Mood.RUNNING):
			_notice = reflex * randf_range(0.8, 1.3) + (randf_range(0.4, 0.9) if randf() < lapse else 0.0)
		_news = game.tussle.mood
	_notice -= delta
	if _notice <= 0.0 and _seen != _news:
		_seen = _news
		_will_yank = _seen == Tussle.Mood.LEAPING and randf() < wit
	is_pressing = _will_yank and _seen == Tussle.Mood.LEAPING
	if _seen == Tussle.Mood.RESTING or _seen == Tussle.Mood.LEAPING:
		crank = pace * clampf((nerve - game.tussle.tension) * 6.0, 0.15, 1.0)
	else:
		crank = -pace * 0.8 if game.tussle.tension > nerve + 0.06 else 0.0
