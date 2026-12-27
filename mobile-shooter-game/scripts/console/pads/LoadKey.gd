class_name LoadKey
extends Control

# a wide key with a picture and a word on its cap. the chosen one stays halfway down and is lit

signal tapped

const DEPTH := 6.0
const RIM := 6.0
const TRAVEL_SPEED := 12.0
const CREAM := Color("efe8d6")
const INK := Color("33353b")

const TileShader := preload("res://shaders/tile.gdshader")

var key: Key
var is_chosen := false:
	set(value):
		if is_chosen != value:
			is_chosen = value
			_repaint()

var _holders: Dictionary = {}
var _push := 0.0
var _was_down := false
var _shell := Color.WHITE
var _lamp := Color.WHITE
var _well := BakedRect.new()
var _cap := BakedRect.new()
var _art: Picture
var _word := ControlPad.print_label("", 18)


class Picture extends Control:
	var load: Siege.Load

	func _init(what: Siege.Load) -> void:
		load = what
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var middle := Vector2(size.y * 0.62, size.y * 0.5)
		match load:
			Siege.Load.BOULDER:
				_ball(middle, 20.0, Color("8d877c"))
				draw_circle(middle + Vector2(5, 6), 3.5, Color("6d675d"))
				draw_circle(middle + Vector2(-8, 5), 2.5, Color("6d675d"))
			Siege.Load.PEBBLES:
				for at: Vector2 in [Vector2(-13, 9), Vector2(1, 13), Vector2(14, 7), Vector2(-7, -5), Vector2(8, -8), Vector2(-16, -12)]:
					_ball(middle + at, 7.5, Color("d8ae4c"))
			_:
				draw_colored_polygon(PackedVector2Array([middle + Vector2(-9, -9), middle + Vector2(-5, -22), middle + Vector2(0, -15), middle + Vector2(5, -26), middle + Vector2(10, -9)]), Color("f28a2c"))
				_ball(middle + Vector2(0, 7), 15.0, Color("b2572f"))
				draw_rect(Rect2(middle + Vector2(-11, -11), Vector2(22, 6)), LoadKey.INK)

	func _ball(at: Vector2, radius: float, color: Color) -> void:
		draw_circle(at, radius + 2.4, LoadKey.INK, true, -1.0, true)
		draw_circle(at, radius, color, true, -1.0, true)
		draw_circle(at - Vector2(radius, radius) * 0.34, radius * 0.28, color.lightened(0.45), true, -1.0, true)


func _init(load := Siege.Load.BOULDER, word := "", shortcut := KEY_NONE) -> void:
	key = shortcut
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lamp = CastleFactory.LEAD[load]
	for layer: BakedRect in [_well, _cap]:
		layer.shader = TileShader
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(layer)
	_well.set_uniforms({&"is_well": true, &"corner": 16.0})
	_cap.set_uniforms({&"corner": 12.0})
	_art = Picture.new(load)
	_cap.add_child(_art)
	ControlPad.set_print_text(_word, word)
	_word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_word.add_theme_color_override("font_color", INK)
	_cap.add_child(_word)


func _process(delta: float) -> void:
	var is_down := Input.is_physical_key_pressed(key)
	if is_down != _was_down:
		_was_down = is_down
		hold(PadButton.KEYBOARD, is_down)
	var target := 1.0 if not _holders.is_empty() else (0.55 if is_chosen else 0.0)
	if _push != target:
		_push = move_toward(_push, target, delta * TRAVEL_SPEED)
		_sink()


func paint(shell: Color) -> void:
	_shell = shell
	_repaint()


func hold(index: int, held: bool) -> void:
	if held and not _holders.has(index):
		_holders[index] = true
		_push = 1.0
		_sink()
		tapped.emit()
	elif not held:
		_holders.erase(index)


func release() -> void:
	_holders.clear()


# told directly, children don't hear of a new size before they are in the tree
func fit(area: Vector2) -> void:
	size = area
	pivot_offset = size * 0.5
	_well.size = size
	_cap.size = size - Vector2.ONE * RIM * 2.0
	_word.position = Vector2(_cap.size.y * 1.12, 0)
	_word.size = Vector2(_cap.size.x - _word.position.x - 8.0, _cap.size.y)
	_sink()
	_art.queue_redraw()


func _repaint() -> void:
	_well.set_uniforms({&"color": _shell})
	_cap.set_uniforms({&"color": _lamp.lerp(Color("ffd84a"), 0.55) if is_chosen else _shell.lerp(CREAM, 0.8)})


func _sink() -> void:
	_cap.position = Vector2(RIM, RIM - DEPTH * (1.0 - _push))
