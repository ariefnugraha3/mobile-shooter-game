class_name GuardSlide
extends SlideLever

# a slide with three places. jumps to the one that is touched and can be dragged on from there

signal moved

const KEYS := [[KEY_A], [KEY_S, KEY_DOWN], [KEY_D]]

var place := 0


func _process(delta: float) -> void:
	for i in 3:
		if touch_index < 0 and KEYS[i].any(func(key: Key) -> bool: return Input.is_physical_key_pressed(key)):
			_go(i - 1)
	if touch_index < 0:
		value = lerpf(value, place, 1.0 - exp(-delta * 26.0))
	var target := float(touch_index >= 0)
	if _push != target:
		_push = move_toward(_push, target, delta * PUSH_SPEED)
		(_grip.material as ShaderMaterial).set_shader_parameter(&"push", _push)


func press(index: int, x: float) -> void:
	touch_index = index
	drag(x)


func drag(x: float) -> void:
	value = (x - size.x * 0.5) / TRAVEL
	_go(roundi(value))


func _go(to: int) -> void:
	if to != place:
		place = to
		moved.emit()
