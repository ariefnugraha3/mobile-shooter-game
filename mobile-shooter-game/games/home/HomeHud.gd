class_name HomeHud
extends GameHud

# the menu needs a moment to know its height
signal resized

const LOGO_STEP := 0.16
const PADDING := 8.0
const SETTINGS_CARD_SIZE := Vector2(264, 286)
const SPEAKER := ["...#.....", "..##..#..", "####...#.", "####.#.#.", "####.#.#.", "####.#.#.", "####...#.", "..##..#..", "...#....."]
const SILENT := ["...#.....", "..##.....", "####.#..#", "####.#..#", "####..##.", "####..##.", "####.#..#", "..##.#..#", "...#....."]

var _title: Label
var _best: Label
var _controls: Label
var _count: Label
var _menu: VBoxContainer
var _back: ColorRect
var _rows: RowMarks
var _speaker: Icon
var _splash: ColorRect
var _play: TapButton
var _no_ads: TapButton

# settings modal (list, remove ads confirmation, credits)
var _settings_dim: ColorRect
var _settings_card: PanelContainer
var _settings_header: Label
var _settings_list: VBoxContainer
var _settings_rows: Array[Dictionary] = []
var _settings_nav: Label
var _ads_box: VBoxContainer
var _ads_desc: Label
var _ads_note: Label
var _ads_buy: TapButton
var _ads_restore: TapButton
var _ads_back: TapButton
var _credits_box: VBoxContainer
var _credits_body: Label
var _credits_back: TapButton

@onready var _home: Home = owner


# small picture on a button
class Icon extends Control:
	const DOT := 2

	var rows: Array = []:
		set(value):
			rows = value
			queue_redraw()
	# the right half, for things in two colours
	var other := UiStyle.INK

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var wide: int = rows[0].length()
		# the lower edge of a button is thicker
		var from := ((size - Vector2(wide, rows.size()) * DOT) * 0.5 - Vector2(0, 1)).floor()
		for y in rows.size():
			for x in wide:
				if rows[y][x] == "#":
					draw_rect(Rect2(from + Vector2(x, y) * DOT, Vector2.ONE * DOT), UiStyle.INK if x <= wide / 2 else other)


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
	var name_label := UiStyle.label("TINBOX", 2, UiStyle.AMBER)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip.add_child(name_label)
	_no_ads = UiStyle.button("NO ADS", 2)
	_no_ads.touch_margin = 6.0
	for state: String in ["normal", "hover", "pressed"]:
		_no_ads.add_theme_stylebox_override(state, UiStyle.padded(UiStyle.block(UiStyle.AMBER, UiStyle.AMBER.darkened(0.45)), 7, 1))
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
	_menu.add_child(_title)
	_best = UiStyle.label("", 2)
	_menu.add_child(_best)
	_controls = UiStyle.label("", 2, UiStyle.INK_DIM)
	_menu.add_child(_controls)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(row)
	_speaker = _add_icon(row, _toggle_sound)
	_play = _add_action(row, "PLAY", _home.launch)
	_refresh_sound()
	_menu.visible = true
	_menu.resized.connect(_fit)
	_build_settings()
	_home.picked.connect(_show_game)
	_home.settings_changed.connect(_refresh_settings)
	_console.shop.changed.connect(_on_shop_or_lang_changed)
	_console.shop.refused.connect(func(text: String) -> void:
		_ads_note.text = text if PixelFont.supports(text) else "")
	_console.language_changed.connect(_on_shop_or_lang_changed)
	_home.booted.connect(_end_splash)
	_fit()
	_refresh_settings()
	_make_splash()


# picture rows between the strip and the menu
func free_space() -> Vector2:
	return Vector2(STRIP_HEIGHT, _console.picture.size.y - _menu_height())


func toggle_sound() -> void:
	_toggle_sound()


func _process(_delta: float) -> void:
	_splash.visible = _home.is_booting
	_rows.visible = _home.can_scroll() and not _home.is_settings_open
	_rows.show_row(_home.index / Shelf.COLUMNS, Shelf.rows(Home.games.size()))
	var free := free_space()
	_rows.position = Vector2(_console.picture.size.x - 10.0, floorf((free.y - free.x) * 0.5))
	if _home.settings_page == Home.SettingsPage.REMOVE_ADS:
		var waiting := _console.shop.is_waiting
		_ads_buy.text = Loc.t(&"one_moment") if waiting else _buy_tag()
		_ads_buy.disabled = waiting
		_ads_restore.disabled = waiting


func _menu_height() -> float:
	return _menu.get_combined_minimum_size().y + PADDING * 2.0


func _fit() -> void:
	_back.offset_top = -_menu_height()
	resized.emit()


func _add_icon(row: HBoxContainer, action: Callable) -> Icon:
	var button := _add_small_button(row, "", action)
	button.custom_minimum_size = Vector2(44, 38)
	var icon := Icon.new()
	button.add_child(icon)
	return icon


func _refresh_sound() -> void:
	_speaker.rows = SILENT if _console.save.muted else SPEAKER


func _show_game(index: int) -> void:
	var game := Home.games[index]
	_title.text = game.title
	var is_locked := _home.is_locked(game)
	_best.text = Loc.t(&"special_game") if is_locked else Loc.t(&"best_fmt") % _console.save.best_of(game.id)
	_best.add_theme_color_override("font_color", UiStyle.AMBER if game.has("is_special") else UiStyle.INK)
	# it plays its demo until it is paid for
	_play.text = Loc.t(&"watch") if is_locked else Loc.t(&"play")
	_no_ads.text = Loc.t(&"no_ads")
	_no_ads.visible = not _console.shop.is_owned
	var ctrl_key := StringName("ctrl_%s" % String(game.id))
	_controls.text = Loc.t(ctrl_key) if Loc.STRINGS.has(ctrl_key) else game.controls
	_count.text = "%d/%d" % [index + 1, Home.games.size()]


func _on_shop_or_lang_changed() -> void:
	_show_game(_home.index)
	_refresh_settings()


func _build_settings() -> void:
	_settings_dim = ColorRect.new()
	_settings_dim.color = Color(0.06, 0.07, 0.09, 0.90)
	_settings_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_dim.visible = false
	_overlay.add_child(_settings_dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_settings_dim.add_child(center)

	_settings_card = PanelContainer.new()
	_settings_card.custom_minimum_size = SETTINGS_CARD_SIZE
	_settings_card.add_theme_stylebox_override("panel", UiStyle.padded(UiStyle.block(UiStyle.BODY, UiStyle.AMBER, 2, 2), 9, 8))
	center.add_child(_settings_card)

	var root_col := VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 6)
	root_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_settings_card.add_child(root_col)

	_settings_header = UiStyle.label("", 2, UiStyle.AMBER)
	_settings_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_col.add_child(_settings_header)

	var rule := ColorRect.new()
	rule.color = UiStyle.EDGE
	rule.custom_minimum_size = Vector2(0, 2)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_col.add_child(rule)

	# page 1: 5 settings rows
	_settings_list = VBoxContainer.new()
	_settings_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_settings_list.add_theme_constant_override("separation", 5)
	_settings_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_col.add_child(_settings_list)

	for i in Home.SETTINGS_COUNT:
		var btn := UiStyle.button("", 2, UiStyle.KNOB, UiStyle.INK)
		btn.custom_minimum_size = Vector2(240, 30)
		btn.touch_margin = 2.0
		btn.tapped.connect(_home.select_setting.bind(i))
		var row := HBoxContainer.new()
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 8.0
		row.offset_right = -8.0
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(row)
		var name_lbl := UiStyle.label("", 2, UiStyle.INK)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_lbl)
		var val_lbl := UiStyle.label("", 2, UiStyle.AMBER)
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(val_lbl)
		_settings_list.add_child(btn)
		_settings_rows.append({"button": btn, "name": name_lbl, "value": val_lbl})

	_add_spacer(_settings_list)
	_settings_nav = UiStyle.label("", 1, UiStyle.INK_DIM)
	_settings_list.add_child(_settings_nav)

	# page 2: remove ads confirmation
	_ads_box = VBoxContainer.new()
	_ads_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_ads_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_ads_box.add_theme_constant_override("separation", 7)
	_ads_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_col.add_child(_ads_box)
	_ads_desc = UiStyle.label("", 2, UiStyle.INK)
	_ads_box.add_child(_ads_desc)
	_ads_note = UiStyle.label("", 2, UiStyle.RED)
	_ads_box.add_child(_ads_note)
	_ads_buy = _settings_btn(210.0, 36.0, UiStyle.AMBER, UiStyle.BEZEL, _home.settings_ok)
	_ads_restore = _settings_btn(210.0, 27.0, UiStyle.KNOB, UiStyle.INK, _console.shop.restore)
	_ads_back = _settings_btn(210.0, 27.0, UiStyle.KNOB, UiStyle.INK, _home.settings_back)
	for b: TapButton in [_ads_buy, _ads_restore, _ads_back]:
		_ads_box.add_child(b)

	# page 3: credits
	_credits_box = VBoxContainer.new()
	_credits_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_credits_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_credits_box.add_theme_constant_override("separation", 8)
	_credits_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_col.add_child(_credits_box)
	_credits_body = UiStyle.label("", 2, UiStyle.INK)
	_credits_box.add_child(_credits_body)
	_add_spacer(_credits_box)
	_credits_back = _settings_btn(160.0, 27.0, UiStyle.AMBER, UiStyle.BEZEL, _home.settings_back)
	_credits_box.add_child(_credits_back)


func _settings_btn(w: float, h: float, face: Color, ink: Color, action: Callable) -> TapButton:
	var btn := UiStyle.button("", 2, face, ink)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.custom_minimum_size = Vector2(w, h)
	btn.touch_margin = 3.0
	btn.tapped.connect(action)
	return btn


func _refresh_settings() -> void:
	var page := _home.settings_page
	_settings_dim.visible = page != Home.SettingsPage.NONE
	if not _settings_dim.visible:
		return
	_settings_list.visible = page == Home.SettingsPage.LIST
	_ads_box.visible = page == Home.SettingsPage.REMOVE_ADS
	_credits_box.visible = page == Home.SettingsPage.CREDITS

	match page:
		Home.SettingsPage.LIST:
			_settings_header.text = Loc.t(&"settings_title")
			_ads_note.text = ""
			var entries := [
				[Loc.t(&"setting_sound"), Loc.t(&"off") if _console.save.muted else Loc.t(&"on")],
				[Loc.t(&"setting_skin"), ConsoleSkins.at(_console.save.skin).name],
				[Loc.t(&"setting_language"), Loc.language_name()],
				[Loc.t(&"setting_remove_ads"), Loc.t(&"owned") if _console.shop.is_owned else Loc.t(&"buy_short")],
				[Loc.t(&"setting_credits"), ">"],
			]
			for i in _settings_rows.size():
				var row: Dictionary = _settings_rows[i]
				var chosen := i == _home.settings_index
				var btn: TapButton = row.button
				var face := UiStyle.AMBER if chosen else UiStyle.KNOB
				var edge := UiStyle.AMBER.darkened(0.45) if chosen else UiStyle.EDGE
				btn.add_theme_stylebox_override("normal", UiStyle.block(face, edge, 2 if chosen else 1, 2))
				btn.add_theme_stylebox_override("hover", UiStyle.block(face.lightened(0.1), edge, 2 if chosen else 1, 2))
				btn.add_theme_stylebox_override("pressed", UiStyle.block(face.darkened(0.1), edge, 2 if chosen else 1))
				var name_lbl: Label = row.name
				var val_lbl: Label = row.value
				name_lbl.text = entries[i][0]
				val_lbl.text = entries[i][1]
				var name_col := UiStyle.BEZEL if chosen else UiStyle.INK
				var val_col := UiStyle.BEZEL if chosen else UiStyle.AMBER
				name_lbl.add_theme_color_override("font_color", name_col)
				val_lbl.add_theme_color_override("font_color", val_col)
				name_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.0 if chosen else 0.85))
				val_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.0 if chosen else 0.85))
			_settings_nav.text = Loc.t(&"settings_nav")
		Home.SettingsPage.REMOVE_ADS:
			_settings_header.text = Loc.t(&"setting_remove_ads")
			_ads_desc.text = Loc.t(&"remove_ads_desc") % Cartridges.special().size()
			_ads_buy.text = _buy_tag()
			_ads_restore.text = Loc.t(&"restore")
			_ads_back.text = Loc.t(&"back")
		Home.SettingsPage.CREDITS:
			_settings_header.text = Loc.t(&"setting_credits")
			_credits_body.text = Loc.t(&"credits_body")
			_credits_back.text = Loc.t(&"back")


func _buy_tag() -> String:
	var text := _console.shop.price.replace("\u00a0", " ").replace("\u202f", " ")
	var verb := Loc.t(&"buy_short")
	return "%s  %s" % [verb, text] if text != "" and PixelFont.supports(text) else verb


# the letters drop in one by one
func _make_splash() -> void:
	_splash = ColorRect.new()
	_splash.color = UiStyle.BEZEL
	_splash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_splash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_splash)
	var letters := HBoxContainer.new()
	letters.alignment = BoxContainer.ALIGNMENT_CENTER
	letters.add_theme_constant_override("separation", 0)
	letters.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	letters.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_splash.add_child(letters)
	for i in 6:
		var letter := UiStyle.label("TINBOX"[i], 7, UiStyle.INK if i < 3 else UiStyle.AMBER)
		letter.modulate.a = 0.0
		letters.add_child(letter)
	_home.booting.connect(_drop_letters.bind(letters.get_children()))


func _drop_letters(letters: Array) -> void:
	var tween := create_tween().set_parallel()
	for i in letters.size():
		tween.tween_property(letters[i], "modulate:a", 1.0, 0.01).set_delay(0.15 + i * LOGO_STEP)


func _end_splash() -> void:
	_splash.visible = false
