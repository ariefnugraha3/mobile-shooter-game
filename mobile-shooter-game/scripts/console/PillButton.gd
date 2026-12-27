class_name PillButton
extends TapButton

var _cap := Panel.new()
var _tween: Tween


func _ready() -> void:
	touch_margin = 14.0
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_cap.size = size
	_cap.position = Vector2.ZERO
	_cap.pivot_offset = _cap.size * 0.5
	_cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cap)
	tapped.connect(_bounce)


func paint(color: Color) -> void:
	var radius := int(roundf(size.y * 0.5))
	var style := UiStyle.box(color, radius)
	style.corner_detail = 12
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 4
	style.shadow_offset = Vector2(1, 2)
	_cap.add_theme_stylebox_override("panel", style)


func _bounce() -> void:
	if _tween:
		_tween.kill()
	_cap.scale = Vector2(0.9, 0.8)
	_tween = create_tween()
	_tween.tween_property(_cap, "scale", Vector2.ONE, 0.16)
