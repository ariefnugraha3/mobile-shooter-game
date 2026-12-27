class_name GameGuide
extends ColorRect

# two-page ps1 manual card shown over a cartridge when the player taps HOW TO PLAY

signal closed

const CARD_SIZE := Vector2(264, 294)

var _console: Console
var _pages: Array[Dictionary] = []
var _page := 0
var _lang := &"en"

var _card: PanelContainer
var _title: Label
var _counter: Label
var _top_title: Label
var _top_body: Label
var _bot_title: Label
var _bot_body: Label
var _left_btn: TapButton
var _right_btn: TapButton


func _init(console: Console) -> void:
	_console = console
	color = Color(0.06, 0.07, 0.09, 0.92)
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = CARD_SIZE
	_card.add_theme_stylebox_override("panel", UiStyle.padded(UiStyle.block(UiStyle.BODY, UiStyle.AMBER, 2, 2), 9, 8))
	center.add_child(_card)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(column)

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(header)
	_title = UiStyle.label("", 2, UiStyle.AMBER)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_title)
	_counter = UiStyle.label("", 2, UiStyle.INK_DIM)
	_counter.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	header.add_child(_counter)

	var rule := ColorRect.new()
	rule.color = UiStyle.EDGE
	rule.custom_minimum_size = Vector2(0, 2)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(rule)

	_top_title = _heading()
	column.add_child(_top_title)
	_top_body = _body()
	column.add_child(_top_body)

	var mid_gap := Control.new()
	mid_gap.custom_minimum_size = Vector2(0, 2)
	mid_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(mid_gap)

	_bot_title = _heading()
	column.add_child(_bot_title)
	_bot_body = _body()
	column.add_child(_bot_body)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(spacer)

	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("separation", 8)
	nav.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(nav)
	_left_btn = _nav_button(112.0, UiStyle.KNOB, UiStyle.INK, _on_left)
	_right_btn = _nav_button(112.0, UiStyle.AMBER, UiStyle.BEZEL, _on_right)
	nav.add_child(_left_btn)
	nav.add_child(_right_btn)


func open(id: StringName, is_mobile := OS.has_feature("mobile"), lang := Loc.current) -> void:
	_lang = lang
	_pages = GameGuides.pages(id, is_mobile, _lang)
	if _pages.is_empty():
		return
	_title.text = Cartridges.find(id).title
	_page = 0
	_render()
	visible = true


func close() -> void:
	if not visible:
		return
	visible = false
	_console.audio.play(&"move")
	closed.emit()


func set_page(index: int) -> void:
	if _pages.is_empty():
		return
	var clamped := clampi(index, 0, _pages.size() - 1)
	if clamped == _page:
		return
	_page = clamped
	_console.audio.play(&"move")
	_render()


func step_page(dir: int) -> void:
	if _pages.size() <= 1:
		return
	set_page(posmod(_page + dir, _pages.size()))


func confirm() -> void:
	if not visible:
		return
	_on_right()


func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match (event as InputEventKey).physical_keycode:
		KEY_ESCAPE, KEY_BACKSPACE:
			close()
		KEY_LEFT, KEY_A, KEY_UP, KEY_W:
			set_page(_page - 1)
		KEY_RIGHT, KEY_D, KEY_DOWN, KEY_S:
			set_page(_page + 1)
		KEY_ENTER, KEY_SPACE:
			if _page < _pages.size() - 1:
				set_page(_page + 1)
			else:
				close()
	get_viewport().set_input_as_handled()


func _on_left() -> void:
	if _page == 0:
		close()
	else:
		set_page(_page - 1)


func _on_right() -> void:
	if _page < _pages.size() - 1:
		set_page(_page + 1)
	else:
		close()


func _render() -> void:
	var prev_lang := Loc.current
	Loc.current = _lang
	var data := _pages[_page]
	_counter.text = "%d/%d" % [_page + 1, _pages.size()]
	_top_title.text = data.top_title
	_top_body.text = data.top_body
	_bot_title.text = data.bot_title
	_bot_title.add_theme_color_override("font_color", data.bot_color)
	_bot_body.text = data.bot_body
	_left_btn.text = Loc.t(&"guide_close") if _page == 0 else Loc.t(&"guide_prev")
	_right_btn.text = Loc.t(&"guide_next") if _page < _pages.size() - 1 else Loc.t(&"guide_done")
	UiStyle.set_focused(_right_btn, true)
	Loc.current = prev_lang


func _heading() -> Label:
	var label := UiStyle.label("", 2, UiStyle.AMBER)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return label


func _body() -> Label:
	var label := UiStyle.label("", 2, UiStyle.INK)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return label


func _nav_button(width: float, face: Color, ink: Color, action: Callable) -> TapButton:
	var button := UiStyle.button("", 2, face, ink)
	button.custom_minimum_size = Vector2(width, 27)
	button.touch_margin = 3.0
	button.tapped.connect(action)
	return button
