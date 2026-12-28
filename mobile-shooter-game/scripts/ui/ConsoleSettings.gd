class_name ConsoleSettings
extends ColorRect

# global ps1 settings modal opened from the top-right SETTINGS pill anywhere in the console
# (Home shelf or inside any minigame — automatically pauses gameplay and offers EJECT GAME)

signal closed
signal changed

enum Page { NONE, LIST, REMOVE_ADS, PRIVACY, CREDITS }

const HOME_COUNT := 9
const GAME_COUNT := 10
const CREDITS_PAGES := 4
const CARD_SIZE := Vector2(264, 316)

var page := Page.NONE
var selected := 0
var credits_page := 0
var in_game := false

var _console: Console
var _card: PanelContainer
var _header: Label
var _list: VBoxContainer
var _rows: Array[Dictionary] = []
var _nav: Label

var _ads_box: VBoxContainer
var _ads_desc: Label
var _ads_note: Label
var _ads_buy: TapButton
var _ads_restore: TapButton
var _ads_back: TapButton
var _ads_index := 0

var _privacy_box: VBoxContainer
var _privacy_body: Label
var _privacy_note: Label
var _privacy_open: TapButton
var _privacy_back: TapButton

var _credits_box: VBoxContainer
var _credits_body: Label
var _credits_counter: Label
var _credits_prev: TapButton
var _credits_next: TapButton


func _init(console: Console) -> void:
	_console = console
	color = Color(0.06, 0.07, 0.09, 0.90)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = CARD_SIZE
	_card.add_theme_stylebox_override("panel", UiStyle.padded(UiStyle.block(UiStyle.BODY, UiStyle.AMBER, 2, 2), 8, 6))
	center.add_child(_card)

	var root_col := VBoxContainer.new()
	root_col.add_theme_constant_override("separation", 3)
	root_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(root_col)

	_header = UiStyle.label("", 2, UiStyle.AMBER)
	_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root_col.add_child(_header)

	var rule := ColorRect.new()
	rule.color = UiStyle.EDGE
	rule.custom_minimum_size = Vector2(0, 2)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_col.add_child(rule)

	# page 1: 9 global settings rows + optional 10th row (EJECT GAME) when opened inside a minigame
	_list = VBoxContainer.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 2)
	_list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_col.add_child(_list)

	for i in GAME_COUNT:
		var btn := UiStyle.button("", 2, UiStyle.KNOB, UiStyle.INK)
		btn.custom_minimum_size = Vector2(240, 21)
		btn.touch_margin = 2.0
		btn.tapped.connect(select_row.bind(i))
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
		_list.add_child(btn)
		_rows.append({"button": btn, "name": name_lbl, "value": val_lbl})

	var list_spacer := Control.new()
	list_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.add_child(list_spacer)
	_nav = UiStyle.label("", 1, UiStyle.INK_DIM)
	_list.add_child(_nav)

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
	_ads_buy = _action_btn(210.0, 36.0, UiStyle.AMBER, UiStyle.BEZEL, func() -> void:
		if not _console.shop.is_owned:
			_console.shop.buy())
	_ads_restore = _action_btn(210.0, 27.0, UiStyle.KNOB, UiStyle.INK, _console.shop.restore)
	_ads_back = _action_btn(210.0, 27.0, UiStyle.KNOB, UiStyle.INK, back)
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
	var priv_spacer := Control.new()
	priv_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	priv_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_privacy_box.add_child(priv_spacer)
	_privacy_note = UiStyle.label("", 1, UiStyle.INK_DIM)
	_privacy_box.add_child(_privacy_note)
	_privacy_open = _action_btn(190.0, 27.0, UiStyle.AMBER, UiStyle.BEZEL, open_privacy_url)
	_privacy_box.add_child(_privacy_open)
	_privacy_back = _action_btn(190.0, 27.0, UiStyle.KNOB, UiStyle.INK, back)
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
	var cred_spacer := Control.new()
	cred_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cred_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_credits_box.add_child(cred_spacer)
	var credits_nav := HBoxContainer.new()
	credits_nav.add_theme_constant_override("separation", 4)
	credits_nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_credits_box.add_child(credits_nav)
	_credits_prev = _compact_btn(76.0, 26.0, UiStyle.KNOB, UiStyle.INK, _on_credits_prev)
	credits_nav.add_child(_credits_prev)
	_credits_counter = UiStyle.label("1/4", 2, UiStyle.INK_DIM)
	_credits_counter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	credits_nav.add_child(_credits_counter)
	_credits_next = _compact_btn(76.0, 26.0, UiStyle.AMBER, UiStyle.BEZEL, confirm)
	credits_nav.add_child(_credits_next)

	_console.shop.changed.connect(_on_shop_changed)
	_console.shop.refused.connect(func(text: String) -> void:
		_ads_note.text = text if PixelFont.supports(text) else "")
	_console.language_changed.connect(refresh)
	_console.quality_changed.connect(func(_p: GraphicsQuality.Preset) -> void: refresh())


func is_open() -> bool:
	return visible and page != Page.NONE


func row_count() -> int:
	return GAME_COUNT if in_game else HOME_COUNT


func open(from_game := false) -> void:
	in_game = from_game
	page = Page.LIST
	selected = 0
	credits_page = 0
	_ads_index = 0
	_ads_note.text = ""
	visible = true
	_console.audio.play(&"latch", 1.15)
	refresh()
	changed.emit()


func close() -> void:
	if not visible and page == Page.NONE:
		return
	page = Page.NONE
	visible = false
	_console.audio.play(&"latch", 0.9)
	changed.emit()
	closed.emit()


func move(dir: Vector2i) -> void:
	if not visible or dir == Vector2i.ZERO:
		return
	match page:
		Page.LIST:
			if dir.y != 0:
				selected = posmod(selected + dir.y, row_count())
				_console.audio.play(&"move")
				refresh()
				changed.emit()
			elif dir.x != 0 and selected in [0, 1, 2, 6, 7, 8]:
				confirm()
		Page.REMOVE_ADS:
			var step := dir.y if dir.y != 0 else dir.x
			_ads_index = posmod(_ads_index + step, 3)
			_console.audio.play(&"move")
			refresh()
		Page.CREDITS:
			var step := dir.x if dir.x != 0 else dir.y
			step_credits(step)


func select_row(row: int) -> void:
	if page != Page.LIST:
		return
	selected = clampi(row, 0, row_count() - 1)
	confirm()


func confirm() -> void:
	if not visible:
		return
	match page:
		Page.LIST:
			match selected:
				0:
					_console.toggle_mute()
					_console.audio.play(&"move")
					refresh()
					changed.emit()
				1:
					(_console.owner as ConsoleLayout).next_skin()
					refresh()
					changed.emit()
				2:
					_console.next_language()
					_console.audio.play(&"move")
					refresh()
					changed.emit()
				3:
					if _console.shop.is_owned:
						_console.audio.play(&"move")
						return
					page = Page.REMOVE_ADS
					_ads_index = 0
					_console.audio.play(&"move")
					refresh()
					changed.emit()
				4:
					page = Page.PRIVACY
					_console.audio.play(&"move")
					refresh()
					changed.emit()
				5:
					credits_page = 0
					page = Page.CREDITS
					_console.audio.play(&"move")
					refresh()
					changed.emit()
				6:
					_console.next_quality()
					_console.audio.play(&"move")
					refresh()
					changed.emit()
				7:
					_console.toggle_notifications()
					_console.audio.play(&"move")
					refresh()
					changed.emit()
				8:
					_console.toggle_music()
					_console.audio.play(&"move")
					refresh()
					changed.emit()
				9:
					if in_game:
						_console.eject_from_settings()
		Page.REMOVE_ADS:
			var btn: TapButton = [_ads_buy, _ads_restore, _ads_back][_ads_index]
			if not btn.disabled:
				btn.tapped.emit()
		Page.PRIVACY:
			if ShopConfig.PRIVACY_URL != "":
				open_privacy_url()
			else:
				page = Page.LIST
				_console.audio.play(&"move")
				refresh()
				changed.emit()
		Page.CREDITS:
			if credits_page < CREDITS_PAGES - 1:
				step_credits(1)
			else:
				page = Page.LIST
				_console.audio.play(&"move")
				refresh()
				changed.emit()


func back() -> void:
	if not visible:
		return
	match page:
		Page.REMOVE_ADS, Page.PRIVACY, Page.CREDITS:
			page = Page.LIST
			_console.audio.play(&"move")
			refresh()
			changed.emit()
		Page.LIST:
			close()


func step_credits(by: int) -> void:
	if page != Page.CREDITS:
		return
	var next := clampi(credits_page + by, 0, CREDITS_PAGES - 1)
	if next == credits_page:
		return
	credits_page = next
	_console.audio.play(&"move")
	refresh()
	changed.emit()


func open_privacy_url() -> void:
	if ShopConfig.PRIVACY_URL == "":
		return
	_console.audio.play(&"move")
	OS.shell_open(ShopConfig.PRIVACY_URL)


func refresh() -> void:
	if not visible or page == Page.NONE:
		return
	_list.visible = page == Page.LIST
	_ads_box.visible = page == Page.REMOVE_ADS
	_privacy_box.visible = page == Page.PRIVACY
	_credits_box.visible = page == Page.CREDITS

	match page:
		Page.LIST:
			_header.text = Loc.t(&"settings_title")
			_ads_note.text = ""
			var entries := [
				[Loc.t(&"setting_sound"), Loc.t(&"off") if _console.save.muted else Loc.t(&"on")],
				[Loc.t(&"setting_skin"), ConsoleSkins.at(_console.save.skin).name],
				[Loc.t(&"setting_language"), Loc.language_name()],
				[Loc.t(&"setting_remove_ads"), Loc.t(&"owned") if _console.shop.is_owned else Loc.t(&"buy_short")],
				[Loc.t(&"setting_privacy"), ">"],
				[Loc.t(&"setting_credits"), ">"],
				[Loc.t(&"setting_quality"), Loc.t(GraphicsQuality.label_key(_console.save.quality))],
				[Loc.t(&"setting_reminder"), Loc.t(&"on") if _console.save.notifications_enabled else Loc.t(&"off")],
				[Loc.t(&"setting_music"), Loc.t(&"off") if _console.save.music_muted else Loc.t(&"on")],
				[Loc.t(&"setting_eject"), ">"],
			]
			var count := row_count()
			for i in _rows.size():
				var row: Dictionary = _rows[i]
				var btn: TapButton = row.button
				btn.visible = i < count
				if not btn.visible:
					continue
				var is_eject := i == 9
				var chosen := i == selected
				var face := (UiStyle.RED if is_eject else UiStyle.AMBER) if chosen else (UiStyle.RED.darkened(0.45) if is_eject else UiStyle.KNOB)
				var edge := (UiStyle.INK if chosen else UiStyle.RED.darkened(0.6)) if is_eject else (UiStyle.AMBER.darkened(0.45) if chosen else UiStyle.EDGE)
				btn.add_theme_stylebox_override("normal", UiStyle.block(face, edge, 2 if chosen else 1, 2))
				btn.add_theme_stylebox_override("hover", UiStyle.block(face.lightened(0.1), edge, 2 if chosen else 1, 2))
				btn.add_theme_stylebox_override("pressed", UiStyle.block(face.darkened(0.1), edge, 2 if chosen else 1))
				var name_lbl: Label = row.name
				var val_lbl: Label = row.value
				name_lbl.text = entries[i][0]
				val_lbl.text = entries[i][1]
				var name_col := (UiStyle.INK if is_eject else UiStyle.BEZEL) if chosen else UiStyle.INK
				var val_col := (UiStyle.INK if is_eject else UiStyle.BEZEL) if chosen else (UiStyle.INK if is_eject else UiStyle.AMBER)
				name_lbl.add_theme_color_override("font_color", name_col)
				val_lbl.add_theme_color_override("font_color", val_col)
				name_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.0 if (chosen and not is_eject) else 0.85))
				val_lbl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.0 if (chosen and not is_eject) else 0.85))
			_nav.text = Loc.t(&"settings_nav")
		Page.REMOVE_ADS:
			_header.text = Loc.t(&"setting_remove_ads")
			_ads_desc.text = Loc.t(&"remove_ads_desc") % Cartridges.special().size()
			_ads_buy.text = _buy_tag()
			_ads_restore.text = Loc.t(&"restore")
			_ads_back.text = Loc.t(&"back")
			var btns: Array[TapButton] = [_ads_buy, _ads_restore, _ads_back]
			for i in btns.size():
				UiStyle.set_focused(btns[i], i == _ads_index)
		Page.PRIVACY:
			_header.text = Loc.t(&"privacy_title")
			_privacy_body.text = Loc.t(&"privacy_body")
			var has_url := ShopConfig.PRIVACY_URL != ""
			_privacy_open.visible = has_url
			_privacy_open.text = Loc.t(&"privacy_open")
			_privacy_note.visible = not has_url
			_privacy_note.text = Loc.t(&"privacy_pending")
			_privacy_back.text = Loc.t(&"back")
		Page.CREDITS:
			var titles: Array[StringName] = [
				&"credits_page_0_title", &"credits_page_1_title",
				&"credits_page_2_title", &"credits_page_3_title",
			]
			var bodies: Array[StringName] = [
				&"credits_body", &"license_godot_1",
				&"license_godot_2", &"license_third_party",
			]
			var text_scale := 2 if credits_page == 0 else 1
			_header.text = Loc.t(titles[credits_page])
			_credits_body.text = Loc.t(bodies[credits_page])
			_credits_body.add_theme_font_size_override("font_size", PixelFont.SIZE * text_scale)
			_credits_body.add_theme_constant_override("line_spacing", text_scale * 2)
			_credits_body.add_theme_constant_override("shadow_offset_x", text_scale)
			_credits_body.add_theme_constant_override("shadow_offset_y", text_scale)
			_credits_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if credits_page == 0 else HORIZONTAL_ALIGNMENT_LEFT
			_credits_prev.text = Loc.t(&"back") if credits_page == 0 else Loc.t(&"guide_prev")
			_credits_counter.text = "%d/%d" % [credits_page + 1, CREDITS_PAGES]
			_credits_next.text = Loc.t(&"guide_next") if credits_page < CREDITS_PAGES - 1 else Loc.t(&"guide_done")


func _process(_delta: float) -> void:
	if not visible or page != Page.REMOVE_ADS:
		return
	var waiting := _console.shop.is_waiting
	var label := Loc.t(&"one_moment") if waiting else _buy_tag()
	if _ads_buy.text != label:
		_ads_buy.text = label
	if _ads_buy.disabled != waiting:
		_ads_buy.disabled = waiting
	if _ads_restore.disabled != waiting:
		_ads_restore.disabled = waiting


func _gui_input(event: InputEvent) -> void:
	if visible and (event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouse):
		accept_event()


func _input(event: InputEvent) -> void:
	if not visible or _console._exit_dialog.visible:
		return
	if event is InputEventKey:
		if event.pressed and not event.echo:
			match (event as InputEventKey).physical_keycode:
				KEY_ESCAPE, KEY_BACKSPACE, KEY_BACK:
					back()
				KEY_UP, KEY_W:
					move(Vector2i.UP)
				KEY_DOWN, KEY_S:
					move(Vector2i.DOWN)
				KEY_LEFT, KEY_A:
					move(Vector2i.LEFT)
				KEY_RIGHT, KEY_D:
					move(Vector2i.RIGHT)
				KEY_ENTER, KEY_SPACE:
					confirm()
		get_viewport().set_input_as_handled()


func _on_shop_changed() -> void:
	if page == Page.REMOVE_ADS and _console.shop.is_owned:
		page = Page.LIST
		changed.emit()
	refresh()


func _on_credits_prev() -> void:
	if credits_page == 0:
		back()
	else:
		step_credits(-1)


func _buy_tag() -> String:
	var text := _console.shop.price.replace("\u00a0", " ").replace("\u202f", " ")
	var verb := Loc.t(&"buy_short")
	return "%s  %s" % [verb, text] if text != "" and PixelFont.supports(text) else verb


func _action_btn(w: float, h: float, face: Color, ink: Color, action: Callable) -> TapButton:
	var btn := UiStyle.button("", 2, face, ink)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.custom_minimum_size = Vector2(w, h)
	btn.touch_margin = 3.0
	btn.tapped.connect(action)
	return btn


func _compact_btn(w: float, h: float, face: Color, ink: Color, action: Callable) -> TapButton:
	var btn := _action_btn(w, h, face, ink, action)
	btn.add_theme_stylebox_override("normal", UiStyle.padded(UiStyle.block(face, face.darkened(0.45), 1, 2), 6, 4))
	btn.add_theme_stylebox_override("hover", UiStyle.padded(UiStyle.block(face.lightened(0.15), face.darkened(0.45), 1, 2), 6, 4))
	btn.add_theme_stylebox_override("pressed", UiStyle.padded(UiStyle.block(face.darkened(0.15), face.darkened(0.45), 1), 6, 4))
	return btn
