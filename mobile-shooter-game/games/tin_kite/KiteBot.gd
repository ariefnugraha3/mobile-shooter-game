class_name KiteBot
extends RefCounted

# picks a kite, flies across its line and pulls, looks out for warnings and fetches what falls.
# plays behind the title and in tests

# seconds until it notices what a rival is up to
var reflex := 0.3
# how far off its nose may point, in radians
var slack := 0.35
# strokes a second
var pace := 2.0
# how often it keeps pulling although the other one has begun to
var nerve := 0.3
var lapse := 0.05

# what the thumb does in this step
var is_held := false
var pulled := 0.0

var _wait := 0.0
var _stroke := 0.0
var _flees := 0.0
var _seen: Dictionary = {}
var _is_steady := false


func reset() -> void:
	is_held = false
	pulled = 0.0
	_wait = 0.0
	_stroke = 0.0
	_flees = 0.0
	_seen.clear()
	_is_steady = false


func think(duel: KiteDuel, delta: float) -> void:
	pulled = 0.0
	_flees -= delta
	_wait -= delta
	if _wait > 0.0:
		is_held = false
		return
	if randf() < lapse * delta:
		_wait = randf_range(0.5, 1.2)
	var mine := duel.mine
	var goal := _choose(duel, delta)
	if mine.at.y < KiteDuel.FLOOR + 1.1:
		goal = Vector2(mine.at.x * 0.7, KiteDuel.FLOOR + 4.0)
	var to_goal := goal - mine.at
	var off := absf(angle_difference(mine.nose, atan2(to_goal.x, to_goal.y)))
	_is_steady = off < slack * (1.8 if _is_steady else 1.0)
	var is_rubbing := _flees <= 0.0 and duel.rivals.any(func(rival: KiteDuel.Kite) -> bool: return rival.touch != Vector2.INF)
	is_held = _is_steady or (is_rubbing and mine.at.y > KiteDuel.FLOOR + 2.0)
	if not is_held or (to_goal.length() < 0.35 and not is_rubbing):
		return
	# down, and up again to take a new grip
	_stroke = fposmod(_stroke + pace * 1.25 * delta, 1.25)
	if _stroke < 1.0:
		pulled = pace * 1.25 * delta
	else:
		is_held = false


func _choose(duel: KiteDuel, delta: float) -> Vector2:
	var mine := duel.mine
	var best: KiteDuel.Kite = null
	for rival in duel.rivals:
		if rival.mood == KiteDuel.Mood.FALLING:
			if rival.at.y > KiteDuel.FLOOR + 0.6 and rival.at.distance_to(mine.at) < 4.5:
				return rival.at + Vector2(0, -0.6)
			continue
		if rival.mood in [KiteDuel.Mood.WARN, KiteDuel.Mood.PULL] and rival.touch != Vector2.INF:
			_seen[rival.number] = float(_seen.get(rival.number, 0.0)) + delta
			if _seen[rival.number] > reflex and _seen[rival.number] - delta <= reflex and randf() > nerve:
				_flees = 1.3
		else:
			_seen.erase(rival.number)
		if rival.mood != KiteDuel.Mood.ARRIVE and (best == null or rival.wear > best.wear or rival.mood == KiteDuel.Mood.REST):
			best = rival
	if best == null:
		return Vector2(0.0, 6.5)
	var side := signf(best.home)
	if _flees > 0.0:
		return Vector2(-side * 2.6, 7.0)
	var on_line := best.hand.lerp(best.at, 0.7)
	return Vector2(clampf(on_line.x + side * 1.2, -KiteDuel.WIDTH, KiteDuel.WIDTH), clampf(on_line.y + 1.0, 5.0, KiteDuel.CEILING - 0.3))
