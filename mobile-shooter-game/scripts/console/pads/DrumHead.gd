class_name DrumHead
extends ColorRect

# a drum on the deck with its sign on the skin

signal struck

enum Sign { ROUND, SQUARE, POINT, CORNER }

const SIZE := 166.0
const FADE := 7.0
const REACH := 36.0

const DrumShader := preload("res://shaders/drum.gdshader")

var key: Key

var _push := 0.0
var _was_down := false
var _mark: Mark


class Mark extends Control:
	var sign_kind: Sign
	var color: Color

	func _init(kind: Sign, tone: Color) -> void:
		sign_kind = kind
		color = tone
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var middle := size * 0.5
		match sign_kind:
			Sign.ROUND:
				draw_circle(middle, REACH * 0.8, color, true, -1.0, true)
			Sign.SQUARE:
				draw_rect(Rect2(middle - Vector2.ONE * REACH * 0.72, Vector2.ONE * REACH * 1.44), color)
			Sign.POINT:
				_points(middle + Vector2(0, REACH * 0.18), 3, REACH, -PI * 0.5)
			_:
				_points(middle, 4, REACH, 0.0)

	func _points(at: Vector2, count: int, reach: float, turn: float) -> void:
		var points := PackedVector2Array()
		for i in count:
			points.append(at + Vector2.from_angle(turn + TAU * i / count) * reach)
		draw_colored_polygon(points, color)


func _init(kind := Sign.ROUND, tone := Color.WHITE, shortcut := KEY_NONE) -> void:
	key = shortcut
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2.ONE * SIZE
	pivot_offset = size * 0.5
	material = MaterialFactory.shader(DrumShader, {&"size": SIZE, &"color": tone})
	_mark = Mark.new(kind, tone)
	_mark.pivot_offset = size * 0.5
	add_child(_mark)


func _process(delta: float) -> void:
	var is_down := Input.is_physical_key_pressed(key)
	if is_down and not _was_down:
		strike()
	_was_down = is_down
	if _push > 0.0:
		_push = maxf(_push - delta * FADE, 0.0)
		_bend()


func paint(shell: Color) -> void:
	(material as ShaderMaterial).set_shader_parameter(&"shell", shell)


func strike() -> void:
	_push = 1.0
	_bend()
	struck.emit()


func _bend() -> void:
	(material as ShaderMaterial).set_shader_parameter(&"push", _push)
	_mark.scale = Vector2.ONE * (1.0 - _push * 0.1)
