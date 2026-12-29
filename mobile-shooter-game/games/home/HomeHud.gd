class_name HomeHud
extends GameHud

# the menu needs a moment to know its height
signal resized

const LOGO_STEP := 0.07
const PADDING := 8.0

var _title: Label
var _best: Label
var _controls: Label
var _count: Label
var _menu: VBoxContainer
var _back: ColorRect
var _rows: RowMarks
var _splash: ColorRect
var _no_ads: TapButton

@onready var _home: Home = owner


# one mark per board while there are more than the picture shows
class RowMarks extends Control:
	const MARK := Vector2(5, 5)
	const STEP := 10

	var row := 0
	var count := 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func show_row(to: int, of: int) -> void:
		if to != row or of != count:
			row = to
			count = of
			queue_redraw()

	func _draw() -> void:
		var from := (Vector2(0, -count * STEP) * 0.5).floor()
		draw_rect(Rect2(from - Vector2(3, 3), Vector2(MARK.x + 6, count * STEP + 1)), UiStyle.BEZEL)
		for i in count:
			draw_rect(Rect2(from + Vector2(0, i * STEP), MARK), UiStyle.AMBER if i == row else UiStyle.EDGE)


func _ready() -> void:
	var strip := _make_strip()
	strip.add_theme_constant_override("separation", 5)
	var brand_col := _column(strip)
	brand_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var name_top := UiStyle.label("ONEBOXX", 1, UiStyle.AMBER)
	name_top.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	brand_col.add_child(name_top)
	var name_bot := UiStyle.label("MANYGAMES", 1, UiStyle.INK)
	name_bot.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	brand_col.add_child(name_bot)
	_no_ads = UiStyle.button(Loc.t(&"no_ads"), 2)
	_no_ads.touch_margin = 6.0
	_style_no_ads()
	_no_ads.tapped.connect(_console.show_offer)
	strip.add_child(_no_ads)
	_count = UiStyle.label("", 2, UiStyle.INK_DIM)
	strip.add_child(_count)

	_make_overlay()
	_rows = RowMarks.new()
	_overlay.add_child(_rows)
	_back = ColorRect.new()
	_back.color = UiStyle.BEZEL
	_back.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_back)
	var edge := ColorRect.new()
	edge.color = UiStyle.EDGE
	edge.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	edge.offset_bottom = 2.0
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.add_child(edge)

	_menu = _add_panel(&"shelf")
	_menu.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_menu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_menu.offset_bottom = -PADDING
	_menu.add_theme_constant_override("separation", 5)
	_title = UiStyle.label("", 4, UiStyle.AMBER)
	_title.custom_minimum_size.y = PixelFont.SIZE * 4
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_menu.add_child(_title)
	_best = UiStyle.label("", 2)
	_menu.add_child(_best)
	_controls = UiStyle.label("", 2, UiStyle.INK_DIM)
	_menu.add_child(_controls)
	_menu.visible = true
	_menu.resized.connect(_fit)
	_home.picked.connect(_show_game)
	_console.shop.changed.connect(_on_shop_or_lang_changed)
	_console.language_changed.connect(_on_shop_or_lang_changed)
	_home.booted.connect(_end_splash)
	_fit()
	_make_splash()


# picture rows between the strip and the menu
func free_space() -> Vector2:
	return Vector2(STRIP_HEIGHT, _console.picture.size.y - _menu_height())


func toggle_sound() -> void:
	_toggle_sound()


func _process(_delta: float) -> void:
	if _splash.visible != _home.is_booting:
		_splash.visible = _home.is_booting
	var show_rows := _home.can_scroll() and not _home.is_settings_open
	if _rows.visible != show_rows:
		_rows.visible = show_rows
	if show_rows:
		_rows.show_row(_home.index / Shelf.COLUMNS, Shelf.rows(Home.games.size()))
		var free := free_space()
		var next_pos := Vector2(_console.picture.size.x - 10.0, floorf((free.y - free.x) * 0.5))
		if _rows.position != next_pos:
			_rows.position = next_pos


func _menu_height() -> float:
	return _menu.get_combined_minimum_size().y + PADDING * 2.0


func _fit() -> void:
	_back.offset_top = -_menu_height()
	resized.emit()


static func title_scale(text: String) -> int:
	var font := PixelFont.get_font()
	return 4 if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, PixelFont.SIZE * 4).x <= PsxScreen.HUD_SIZE.x else 3


func _show_game(index: int) -> void:
	var game := Home.games[index]
	var scale := title_scale(game.title)
	_title.text = game.title
	_title.add_theme_font_size_override("font_size", PixelFont.SIZE * scale)
	_title.add_theme_constant_override("shadow_offset_x", scale)
	_title.add_theme_constant_override("shadow_offset_y", scale)
	_best.text = Loc.t(&"best_fmt") % _console.save.best_of(game.id)
	_best.add_theme_color_override("font_color", UiStyle.INK)
	_no_ads.text = Loc.t(&"no_ads")
	_style_no_ads()
	_no_ads.visible = not _console.shop.is_owned
	var ctrl_key := StringName("ctrl_%s" % String(game.id))
	_controls.text = Loc.t(ctrl_key) if Loc.STRINGS.has(ctrl_key) else game.controls
	_count.text = "%d/%d" % [index + 1, Home.games.size()]


func _style_no_ads() -> void:
	var font := PixelFont.get_font()
	var text_w := font.get_string_size(_no_ads.text, HORIZONTAL_ALIGNMENT_LEFT, -1, PixelFont.SIZE * 2).x
	var scale := 2 if text_w <= 136.0 else 1
	_no_ads.add_theme_font_size_override("font_size", PixelFont.SIZE * scale)
	var pad_y := 1 if scale == 2 else 3
	for state: String in ["normal", "hover", "pressed"]:
		_no_ads.add_theme_stylebox_override(state, UiStyle.padded(UiStyle.block(UiStyle.AMBER, UiStyle.AMBER.darkened(0.45)), 5, pad_y))


func _on_shop_or_lang_changed() -> void:
	_show_game(_home.index)


# the letters drop in one by one
func _make_splash() -> void:
	_splash = ColorRect.new()
	_splash.color = UiStyle.BEZEL
	_splash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_splash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_splash)
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 6)
	stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_splash.add_child(stack)
	var all_letters: Array = []
	for line: Array in [["ONEBOXX", 5, UiStyle.AMBER], ["MANYGAMES", 4, UiStyle.INK]]:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 0)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stack.add_child(row)
		var word: String = line[0]
		for i in word.length():
			var letter := UiStyle.label(word[i], line[1], line[2])
			letter.modulate.a = 0.0
			row.add_child(letter)
			all_letters.append(letter)
	_home.booting.connect(_drop_letters.bind(all_letters))


func _drop_letters(letters: Array) -> void:
	var tween := create_tween().set_parallel()
	for i in letters.size():
		tween.tween_property(letters[i], "modulate:a", 1.0, 0.01).set_delay(0.15 + i * LOGO_STEP)


func _end_splash() -> void:
	_splash.visible = false
