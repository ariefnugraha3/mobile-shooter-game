class_name KitePad
extends ControlPad

# left and right steer buttons on the left, one big PULL button on the right to fly fast and cut

const STEER_RADIUS := 64.0
const PULL_RADIUS := 86.0
const SPLIT := 0.54

var left := PadButton.round_button("", STEER_RADIUS)
var right := PadButton.round_button("", STEER_RADIUS)
var pull := PadButton.round_button("PULL", PULL_RADIUS, 26)

var _arrows: Array[ArrowMark] = []
var _steer_caption := ControlPad.print_label("STEER")
var _steer_touches: Dictionary = {}


class ArrowMark extends Control:
	var side := -1.0
	var color := Color.WHITE:
		set(value):
			if color != value:
				color = value
				queue_redraw()

	func _init(which: float) -> void:
		side = which
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var mid := size * 0.5
		var tip := mid + Vector2(side * 24.0, 0.0)
		var top := mid + Vector2(-side * 16.0, -22.0)
		var bot := mid + Vector2(-side * 16.0, 22.0)
		draw_colored_polygon(PackedVector2Array([tip, top, bot]), color)


func _init() -> void:
	super()
	left.keys = [KEY_LEFT, KEY_A]
	right.keys = [KEY_RIGHT, KEY_D]
	pull.keys = [KEY_SPACE, KEY_UP, KEY_W, KEY_DOWN, KEY_S]
	pull.set_caption("FLY")
	for entry: Array in [[left, -1.0], [right, 1.0]]:
		var mark := ArrowMark.new(entry[1])
		entry[0].add_child(mark)
		_arrows.append(mark)
	_steer_caption.size.x = 220.0
	add_child(_steer_caption)
	parts = [left, right, pull]
	for part in parts:
		add_child(part)
	resized.connect(_arrange)


func paint(skin: Dictionary) -> void:
	left.paint(skin.move, skin.print_side)
	right.paint(skin.move, skin.print_side)
	var fire_color: Color = skin.fire if skin.fire.get_luminance() > 0.24 else skin.right
	pull.paint(fire_color, skin.print_side)
	_arrows[0].color = PadButton.ink_on(skin.move)
	_arrows[1].color = PadButton.ink_on(skin.move)
	_steer_caption.add_theme_color_override("font_color", skin.print_side)


func reset() -> void:
	_steer_touches.clear()
	left.release()
	right.release()
	pull.release()


func steer() -> float:
	return float(right.is_held) - float(left.is_held)


func is_pulling() -> bool:
	return pull.is_held


func press(index: int, at: Vector2) -> void:
	if at.x < size.x * SPLIT:
		_steer_touches[index] = true
		_apply_steer(index, at.x)
	else:
		pull.hold(index, true)


func drag(index: int, at: Vector2) -> void:
	if _steer_touches.has(index):
		_apply_steer(index, at.x)


func lift(index: int) -> void:
	_steer_touches.erase(index)
	left.hold(index, false)
	right.hold(index, false)
	pull.hold(index, false)


func _apply_steer(index: int, x: float) -> void:
	var mid_x := (left.position.x + left.size.x * 0.5 + right.position.x + right.size.x * 0.5) * 0.5
	left.hold(index, x < mid_x)
	right.hold(index, x >= mid_x)


func _arrange() -> void:
	var cy := size.y * 0.5 + 8.0
	var lx := left_x(0.15)
	var rx := left_x(0.39)
	left.position = Vector2(lx, cy) - left.size * 0.5
	right.position = Vector2(rx, cy) - right.size * 0.5
	pull.position = Vector2(right_x(0.75), cy) - pull.size * 0.5
	_steer_caption.position = Vector2((lx + rx) * 0.5 - _steer_caption.size.x * 0.5, left.position.y + left.size.y - 10.0)
