class_name TorchGlow
extends Control

# light at the edge from which the watchman comes, before he is in the picture

const STEPS := 5
const STEP := 5
const TONE := Color(1.0, 0.93, 0.55)

var _side := 0
var _strength := 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


# side -1 is the left edge
func show_glow(side: float, strength: float) -> void:
	var next := roundi(clampf(strength, 0.0, 1.0) * 8.0)
	if next != _strength or int(side) != _side:
		_side = int(side)
		_strength = next
		queue_redraw()


func _draw() -> void:
	if _strength == 0:
		return
	for i in STEPS:
		var color := Color(TONE, 0.6 * _strength / 8.0 * (1.0 - float(i) / STEPS))
		var x: float = i * STEP if _side < 0 else size.x - (i + 1) * STEP
		draw_rect(Rect2(x, 0, STEP, size.y), color)
