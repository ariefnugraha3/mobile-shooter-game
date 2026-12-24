class_name SafariBot
extends RefCounted

# looks for the animal on the card, zooms in and waits for the moment. plays behind the title and
# in tests

# seconds until it reacts, and how far beside it aims, in halves of the photo
var reflex := 0.3
var shiver := 0.18
# how fast it turns the camera, in halves of the photo a second
var pace := 2.2
# how much of the photo it wants to fill
var room := 0.62
# how often it presses too early
var haste := 0.05
var lapse := 0.02

# what the hands do in this step
var by := Vector2.ZERO
var zoom := 0.0
var presses := false

var _target: Safari.Animal
var _noise := Vector2.ZERO
var _noise_left := 0.0
var _wait := 0.0
var _seen := 0.0
var _rest := 0.0


func reset() -> void:
	_target = null
	_wait = 0.5
	_seen = 0.0
	_rest = 0.0
	zoom = 0.0


func think(safari: Safari, delta: float) -> void:
	by = Vector2.ZERO
	presses = false
	_rest -= delta
	_noise_left -= delta
	if _noise_left <= 0.0:
		_noise_left = randf_range(0.4, 0.9)
		_noise = Vector2(randfn(0.0, shiver), randfn(0.0, shiver))
	if randf() < lapse * delta:
		_wait += randf_range(0.8, 2.0)
	_wait -= delta
	if _wait > 0.0:
		return
	if not safari.has_card():
		_target = null
		zoom = move_toward(zoom, 0.0, delta)
		return
	if _target == null or not _target in safari.herd or _target.kind != safari.wish:
		_target = _find(safari)
		_wait = reflex * 1.5
		_seen = 0.0
		return
	var off := safari.offset(_target) + _noise
	by = off.limit_length(pace * delta) if off.length() > 0.05 else Vector2.ZERO
	# zooms once it is about in the middle
	var wanted := safari.fill(_target) * safari.half() / room
	var goal := clampf(inverse_lerp(Safari.WIDE, Safari.TELE, wanted), 0.0, 1.0)
	if off.length() < 1.0:
		zoom = move_toward(zoom, goal, delta * 0.9)
	elif off.length() > 2.0:
		zoom = move_toward(zoom, 0.0, delta * 1.2)
	var is_moment := safari.wish_act == Safari.Act.ANY or (_target.mood == Safari.Mood.ACT and _target.act == safari.wish_act)
	if _target.mood == Safari.Mood.WIND and randf() < haste * delta:
		is_moment = true
		_seen = reflex
	_seen = _seen + delta if is_moment else 0.0
	if _seen >= reflex and _rest <= 0.0 and off.length() < 0.42 and absf(zoom - goal) < 0.25:
		presses = true
		_rest = 0.9
		_seen = 0.0


# the nearest one, unless another is about to do it
func _find(safari: Safari) -> Safari.Animal:
	var best: Safari.Animal = null
	for one in safari.herd:
		if one.kind == safari.wish and (best == null or absf(safari.offset(one).x) < absf(safari.offset(best).x)):
			best = one
	return best
