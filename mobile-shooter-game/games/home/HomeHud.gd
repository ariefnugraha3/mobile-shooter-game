class_name HomeHud
extends GameHud

# the menu needs a moment to know its height
signal resized

const LOGO_STEP := 0.07
const PADDING := 8.0
const SETTINGS_CARD_SIZE := Vector2(264, 294)

var _title: Label
var _best: Label
var _controls: Label
var _count: Label
var _menu: VBoxContainer
var _back: ColorRect
var _rows: RowMarks
var _splash: ColorRect
var _no_ads: TapButton

# settings modal (list, remove ads confirmation, privacy, credits & licenses)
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
var _privacy_box: VBoxContainer
var _privacy_body: Label
var _privacy_note: Label
var _privacy_open: TapButton
var _privacy_back: TapButton
var _credits_box: VBoxContainer
var _credits_body: Label
var _credits_prev: TapButton
var _credits_counter: Label
var _credits_next: TapButton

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
	_no_ads = UiStyle.button("NO ADS", 2)
	_no_ads.touch_margin = 6.0
	for state: String in ["normal", "hover", "pressed"]:
		_no_ads.add_theme_stylebox_override(state, UiStyle.padded(UiStyle.block(UiStyle.AMBER, UiStyle.AMBER.darkened(0.45)), 5, 1))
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
	if _home.settings_page == Home.SettingsPage.REMOVE_ADS:
		var waiting := _console.shop.is_waiting
		var label := Loc.t(&"one_moment") if waiting else _buy_tag()
		if _ads_buy.text != label:
			_ads_buy.text = label
		if _ads_buy.disabled != waiting:
			_ads_buy.disabled = waiting
		if _ads_restore.disabled != waiting:
			_ads_restore.disabled = waiting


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
	var is_locked := _home.is_locked(game)
	_best.text = Loc.t(&"special_game") if is_locked else Loc.t(&"best_fmt") % _console.save.best_of(game.id)
	_best.add_theme_color_override("font_color", UiStyle.AMBER if game.has("is_special") else UiStyle.INK)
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

	# page 1: 7 settings rows
	_settings_list = VBoxContainer.new()
	_settings_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_settings_list.add_theme_constant_override("separation", 3)
	_settings_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_col.add_child(_settings_list)

	for i in Home.SETTINGS_COUNT:
		var btn := UiStyle.button("", 2, UiStyle.KNOB, UiStyle.INK)
		btn.custom_minimum_size = Vector2(240, 25)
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

	# page 3: privacy policy
	_privacy_box = VBoxContainer.new()
	_privacy_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_privacy_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_privacy_box.add_theme_constant_override("separation", 6)
	_privacy_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_col.add_child(_privacy_box)
	_privacy_body = UiStyle.label("", 1, UiStyle.INK)
	_privacy_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_privacy_box.add_child(_privacy_body)
	_add_spacer(_privacy_box)
	_privacy_note = UiStyle.label("", 1, UiStyle.INK_DIM)
	_privacy_box.add_child(_privacy_note)
	_privacy_open = _settings_btn(190.0, 27.0, UiStyle.AMBER, UiStyle.BEZEL, _home.open_privacy_url)
	_privacy_box.add_child(_privacy_open)
	_privacy_back = _settings_btn(190.0, 27.0, UiStyle.KNOB, UiStyle.INK, _home.settings_back)
	_privacy_box.add_child(_privacy_back)

	# page 4: credits & open-source licenses (paginated)
	_credits_box = VBoxContainer.new()
	_credits_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_credits_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_credits_box.add_theme_constant_override("separation", 6)
	_credits_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_col.add_child(_credits_box)
	_credits_body = UiStyle.label("", 2, UiStyle.INK)
	_credits_box.add_child(_credits_body)
	_add_spacer(_credits_box)
	var credits_nav := HBoxContainer.new()
	credits_nav.add_theme_constant_override("separation", 4)
	credits_nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_credits_box.add_child(credits_nav)
	_credits_prev = _compact_btn(76.0, 26.0, UiStyle.KNOB, UiStyle.INK, _on_credits_prev)
	credits_nav.add_child(_credits_prev)
	_credits_counter = UiStyle.label("1/4", 2, UiStyle.INK_DIM)
	_credits_counter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	credits_nav.add_child(_credits_counter)
	_credits_next = _compact_btn(76.0, 26.0, UiStyle.AMBER, UiStyle.BEZEL, _home.settings_ok)
	credits_nav.add_child(_credits_next)


func _settings_btn(w: float, h: float, face: Color, ink: Color, action: Callable) -> TapButton:
	var btn := UiStyle.button("", 2, face, ink)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.custom_minimum_size = Vector2(w, h)
	btn.touch_margin = 3.0
	btn.tapped.connect(action)
	return btn


func _compact_btn(w: float, h: float, face: Color, ink: Color, action: Callable) -> TapButton:
	var btn := _settings_btn(w, h, face, ink, action)
	btn.add_theme_stylebox_override("normal", UiStyle.padded(UiStyle.block(face, face.darkened(0.45), 1, 2), 6, 4))
	btn.add_theme_stylebox_override("hover", UiStyle.padded(UiStyle.block(face.lightened(0.15), face.darkened(0.45), 1, 2), 6, 4))
	btn.add_theme_stylebox_override("pressed", UiStyle.padded(UiStyle.block(face.darkened(0.15), face.darkened(0.45), 1), 6, 4))
	return btn


func _refresh_settings() -> void:
	var page := _home.settings_page
	_settings_dim.visible = page != Home.SettingsPage.NONE
	if not _settings_dim.visible:
		return
	_settings_list.visible = page == Home.SettingsPage.LIST
	_ads_box.visible = page == Home.SettingsPage.REMOVE_ADS
	_privacy_box.visible = page == Home.SettingsPage.PRIVACY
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
				[Loc.t(&"setting_privacy"), ">"],
				[Loc.t(&"setting_credits"), ">"],
				[Loc.t(&"setting_quality"), Loc.t(GraphicsQuality.label_key(_console.save.quality))],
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
		Home.SettingsPage.PRIVACY:
			_settings_header.text = Loc.t(&"privacy_title")
			_privacy_body.text = Loc.t(&"privacy_body")
			var has_url := ShopConfig.PRIVACY_URL != ""
			_privacy_open.visible = has_url
			_privacy_open.text = Loc.t(&"privacy_open")
			_privacy_note.visible = not has_url
			_privacy_note.text = Loc.t(&"privacy_pending")
			_privacy_back.text = Loc.t(&"back")
		Home.SettingsPage.CREDITS:
			var sub := _home.credits_page
			var titles: Array[StringName] = [
				&"credits_page_0_title", &"credits_page_1_title",
				&"credits_page_2_title", &"credits_page_3_title",
			]
			var bodies: Array[StringName] = [
				&"credits_body", &"license_godot_1",
				&"license_godot_2", &"license_third_party",
			]
			var text_scale := 2 if sub == 0 else 1
			_settings_header.text = Loc.t(titles[sub])
			_credits_body.text = Loc.t(bodies[sub])
			_credits_body.add_theme_font_size_override("font_size", PixelFont.SIZE * text_scale)
			_credits_body.add_theme_constant_override("line_spacing", text_scale * 2)
			_credits_body.add_theme_constant_override("shadow_offset_x", text_scale)
			_credits_body.add_theme_constant_override("shadow_offset_y", text_scale)
			_credits_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if sub == 0 else HORIZONTAL_ALIGNMENT_LEFT
			_credits_prev.text = Loc.t(&"back") if sub == 0 else Loc.t(&"guide_prev")
			_credits_counter.text = "%d/%d" % [sub + 1, Home.CREDITS_PAGES]
			_credits_next.text = Loc.t(&"guide_next") if sub < Home.CREDITS_PAGES - 1 else Loc.t(&"guide_done")


func _on_credits_prev() -> void:
	if _home.credits_page == 0:
		_home.settings_back()
	else:
		_home.step_credits(-1)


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
