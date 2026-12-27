class_name KiteBot
extends RefCounted

# steers toward a rival string, holds pull to slice it, and scoops falling kites.
# plays behind the title and in tests

var reflex := 0.25
var slack := 0.28
var nerve := 0.35
var lapse := 0.04

var steer := 0.0
var is_pulling := false

var _wait := 0.0
var _flees := 0.0
var _seen: Dictionary = {}


func reset() -> void:
	steer = 0.0
	is_pulling = false
	_wait = 0.0
	_flees = 0.0
	_seen.clear()


func think(duel: KiteDuel, delta: float) -> void:
	_flees -= delta
	_wait -= delta
	if _wait > 0.0:
		steer = 0.0
		is_pulling = false
		return
	if randf() < lapse * delta:
		_wait = randf_range(0.4, 0.9)
	var mine := duel.mine
	var goal := _choose(duel, delta)
	if mine.at.y < KiteDuel.FLOOR + 1.1:
		goal = Vector2(mine.at.x * 0.7, KiteDuel.FLOOR + 4.0)
	var to_goal := goal - mine.at
	var diff := angle_difference(mine.nose, atan2(to_goal.x, to_goal.y))
	steer = clampf(diff / 0.35, -1.0, 1.0) if absf(diff) > 0.08 else 0.0
	var is_rubbing := _flees <= 0.0 and duel.rivals.any(func(rival: KiteDuel.Kite) -> bool: return rival.touch != Vector2.INF)
	is_pulling = is_rubbing or (absf(diff) < slack * 2.2 and to_goal.length() > 0.5)


func _choose(duel: KiteDuel, delta: float) -> Vector2:
	var mine := duel.mine
	var best: KiteDuel.Kite = null
	for rival in duel.rivals:
		if rival.mood == KiteDuel.Mood.FALLING:
			if rival.at.y > KiteDuel.FLOOR + 0.5 and rival.at.distance_to(mine.at) < 5.2:
				return rival.at + Vector2(0, -0.4)
			continue
		if rival.mood in [KiteDuel.Mood.WARN, KiteDuel.Mood.PULL] and rival.touch != Vector2.INF:
			_seen[rival.number] = float(_seen.get(rival.number, 0.0)) + delta
			if _seen[rival.number] > reflex and _seen[rival.number] - delta <= reflex and randf() > nerve:
				_flees = 1.1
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
