class_name DrumHead
extends ColorRect

# a drum on the deck with its sign on the skin

signal struck

enum Sign { STAR, BARS, CHEVRON, BOWTIE }

const SIZE := 174.0
const FADE := 7.0
const REACH := 40.0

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
			Sign.STAR:
				var center := middle + Vector2(0, REACH * 0.06)
				for i in 5:
					var a := -PI * 0.5 + TAU * i / 5.0
					var mid := a + PI / 5.0
					var next := a + TAU / 5.0
					var outer_a := center + Vector2.from_angle(a) * REACH
					var inner := center + Vector2.from_angle(mid) * (REACH * 0.44)
					var outer_b := center + Vector2.from_angle(next) * REACH
					draw_colored_polygon(PackedVector2Array([center, outer_a, inner]), color)
					draw_colored_polygon(PackedVector2Array([center, inner, outer_b]), color)
			Sign.BARS:
				var wide := REACH * 1.62
				var tall := REACH * 0.46
				var gap := REACH * 0.44
				for side: float in [-1.0, 1.0]:
					draw_rect(Rect2(middle + Vector2(-wide * 0.5, side * gap - tall * 0.5), Vector2(wide, tall)), color)
			Sign.CHEVRON:
				var top := middle + Vector2(0, -REACH * 0.72)
				var inner_top := middle + Vector2(0, -REACH * 0.22)
				var span := REACH * 0.88
				var outer_y := middle.y + REACH * 0.24
				var inner_y := middle.y + REACH * 0.74
				draw_colored_polygon(PackedVector2Array([
					top, inner_top, Vector2(middle.x - span, inner_y), Vector2(middle.x - span, outer_y)]), color)
				draw_colored_polygon(PackedVector2Array([
					top, Vector2(middle.x + span, outer_y), Vector2(middle.x + span, inner_y), inner_top]), color)
			_:
				var half_x := REACH * 0.88
				var half_y := REACH * 0.62
				draw_colored_polygon(PackedVector2Array([
					middle + Vector2(-half_x, -half_y), middle, middle + Vector2(-half_x, half_y)]), color)
				draw_colored_polygon(PackedVector2Array([
					middle + Vector2(half_x, -half_y), middle + Vector2(half_x, half_y), middle]), color)
				draw_circle(middle, REACH * 0.24, color, true, -1.0, true)


func _init(kind := Sign.STAR, tone := Color.WHITE, shortcut := KEY_NONE) -> void:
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
