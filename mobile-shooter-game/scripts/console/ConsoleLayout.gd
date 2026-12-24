class_name ConsoleLayout
extends Control

const EDGE := 9
const BRAND_HALF_WIDTH := 170.0
# on a two-tone shell the seam runs between the halves
const BRAND := ["TIN", "BOX"]
const MAX_RENDER_SCALE := 1.5

var skin: Dictionary

@onready var _console: Console = %Console


func _ready() -> void:
	# glass lens, one corner rounder than the rest
	var lens := UiStyle.padded(UiStyle.box(UiStyle.BEZEL, 20, 2, Color("33353c")), 9, 8)
	lens.corner_radius_bottom_right = 36
	lens.content_margin_bottom = 10
	lens.shadow_color = Color(0, 0, 0, 0.35)
	lens.shadow_size = 5
	%ScreenBezel.add_theme_stylebox_override("panel", lens)

	%Brand.text = "".join(BRAND)
	%Brand.add_theme_font_override("font", UiStyle.print_font(0.22, 2))
	for pill: PillButton in [%StartPill, %SelectPill]:
		var print_label: Label = pill.get_node("Print")
		print_label.add_theme_font_override("font", UiStyle.print_font(0.0, 1))
	%StartPill.tapped.connect(_console.press_start)
	%SelectPill.tapped.connect(next_skin)
	_console.pad_changed.connect(func() -> void: _console.pad.paint(skin))
	apply_skin(_console.save.skin)

	%SubViewportContainer.material.set_shader_parameter(&"hurt_top", float(GameHud.STRIP_HEIGHT))
	get_viewport().size_changed.connect(_apply_safe_area)
	_apply_safe_area()


func next_skin() -> void:
	_console.save.skin = posmod(_console.save.skin + 1, ConsoleSkins.ALL.size())
	_console.save.write()
	_console.audio.play(&"move")
	apply_skin(_console.save.skin)


func apply_skin(index: int) -> void:
	skin = ConsoleSkins.at(index)
	$Body.set_uniforms({
		&"left_color": skin.left, &"mid_color": skin.mid, &"right_color": skin.right,
		&"grip": skin.grip, &"gloss": skin.gloss})
	_console.pad.paint(skin)
	%Brand.add_theme_color_override("font_color", skin.print_mid)
	var shift := 0.0
	if skin.grip >= 0.5:
		var font: Font = %Brand.get_theme_font("font")
		var widths: Array = BRAND.map(func(word: String) -> float:
			return font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, %Brand.get_theme_font_size("font_size")).x)
		shift = (widths[1] - widths[0]) * 0.5
	%Brand.offset_left = -BRAND_HALF_WIDTH + shift
	%Brand.offset_right = BRAND_HALF_WIDTH + shift
	for pill: PillButton in [%StartPill, %SelectPill]:
		pill.paint(skin.pill)
		pill.get_node("Print").add_theme_color_override("font_color", skin.print_mid)


# device pixels per canvas pixel, capped to keep baked textures small
static func render_scale(item: CanvasItem) -> float:
	return clampf(PsxScreen.window_ratio(item), 0.5, MAX_RENDER_SCALE)


func _apply_safe_area() -> void:
	var margins := [0.0, 0.0, 0.0, 0.0]
	var window := Vector2(DisplayServer.window_get_size())
	if OS.has_feature("mobile") and window.x > 0.0 and window.y > 0.0:
		var safe := Rect2(DisplayServer.get_display_safe_area())
		var to_canvas := get_viewport_rect().size / window
		margins = [
			safe.position.x * to_canvas.x,
			safe.position.y * to_canvas.y,
			(window.x - safe.end.x) * to_canvas.x,
			(window.y - safe.end.y) * to_canvas.y,
		]
	var sides := ["margin_left", "margin_top", "margin_right", "margin_bottom"]
	for i in 4:
		%SafeArea.add_theme_constant_override(sides[i], EDGE + int(maxf(margins[i], 0.0)))
