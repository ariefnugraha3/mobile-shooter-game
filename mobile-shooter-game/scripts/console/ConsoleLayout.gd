class_name ConsoleLayout
extends Control

const EDGE := 9
const BRAND_HALF_WIDTH := 170.0
# on a two-tone shell the seam runs between the halves
const BRAND := ["ONEBOXX ", "MANYGAMES"]
const MAX_RENDER_SCALE := 1.5

var skin: Dictionary

@onready var _console: Console = %Console


func _ready() -> void:
	# symmetric dark glass lens around the screen
	var lens := UiStyle.padded(UiStyle.box(UiStyle.BEZEL, 20, 2, Color("33353c")), 9, 8)
	lens.content_margin_bottom = 10
	lens.shadow_color = Color(0, 0, 0, 0.35)
	lens.shadow_size = 5
	%ScreenBezel.add_theme_stylebox_override("panel", lens)

	%Brand.text = "".join(BRAND)
	%Brand.add_theme_font_override("font", UiStyle.print_font(0.08, 2))
	var start_print: Label = %StartPill.get_node("Print")
	start_print.add_theme_font_override("font", UiStyle.print_font(0.0, 1))
	%StartPill.tapped.connect(_console.press_start)
	_console.pad_changed.connect(func() -> void:
		_console.pad.paint(skin)
		if _console.menu_pad != null:
			_console.menu_pad.paint(skin))
	_console.cartridge_changed.connect(func(_id: StringName) -> void: _refresh_pill())
	_console.language_changed.connect(_refresh_pill)
	_console.quality_changed.connect(_on_quality_changed)
	apply_skin(_console.save.skin)
	_refresh_pill()

	%SubViewportContainer.material.set_shader_parameter(&"hurt_top", float(GameHud.STRIP_HEIGHT))
	get_viewport().size_changed.connect(_apply_safe_area)
	%ControlDeck.resized.connect(_arrange_pill)
	_apply_safe_area()
	_arrange_pill()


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
	%DeckShutter.paint(skin)
	_console.pad.paint(skin)
	if _console.menu_pad != null:
		_console.menu_pad.paint(skin)
	%Brand.add_theme_color_override("font_color", skin.print_mid)
	var shift := 0.0
	if skin.grip >= 0.5:
		var font: Font = %Brand.get_theme_font("font")
		var widths: Array = BRAND.map(func(word: String) -> float:
			return font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, %Brand.get_theme_font_size("font_size")).x)
		shift = (widths[1] - widths[0]) * 0.5
	%Brand.offset_left = -BRAND_HALF_WIDTH + shift
	%Brand.offset_right = BRAND_HALF_WIDTH + shift
	%StartPill.paint(skin.pill)
	%StartPill.get_node("Print").add_theme_color_override("font_color", skin.print_mid)


func _refresh_pill() -> void:
	var is_home := _console.cartridge == null or _console.cartridge.id == Cartridges.HOME
	(%StartPill.get_node("Print") as Label).text = Loc.t(&"pill_settings") if is_home else Loc.t(&"pill_start")


func _arrange_pill() -> void:
	var width: float = %ControlDeck.size.x
	if width <= 0.0:
		return
	var right_x := ControlPad.edge_right(width, 0.75)
	%StartPill.anchor_left = 0.0
	%StartPill.anchor_right = 0.0
	%StartPill.offset_left = right_x - 48.0
	%StartPill.offset_right = right_x + 40.0


# device pixels per canvas pixel, capped by active quality preset to keep baked textures light
static func render_scale(item: CanvasItem) -> float:
	var cap := minf(MAX_RENDER_SCALE, GraphicsQuality.active_baked_scale_cap())
	return clampf(PsxScreen.window_ratio(item), 0.5, cap)


func _on_quality_changed(_preset: GraphicsQuality.Preset) -> void:
	for node in find_children("*", "BakedRect", true, false):
		(node as BakedRect).rebake()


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
