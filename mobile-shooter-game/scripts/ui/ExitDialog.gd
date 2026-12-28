class_name ExitDialog
extends ColorRect

# blocking ps1 confirmation dialog shown on Android/Desktop back from the home shelf

signal confirmed
signal cancelled

const CARD_SIZE := Vector2(236, 174)

var _console: Console
var _lang := &"en"
var _card: PanelContainer
var _title: Label
var _body: Label
var _cancel_btn: TapButton
var _confirm_btn: TapButton
var _selected := 0


func _init(console: Console) -> void:
	_console = console
	color = Color(0.06, 0.07, 0.09, 0.92)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = CARD_SIZE
	_card.add_theme_stylebox_override("panel", UiStyle.padded(UiStyle.block(UiStyle.BODY, UiStyle.AMBER, 2, 2), 10, 10))
	center.add_child(_card)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(column)

	_title = UiStyle.label("", 3, UiStyle.AMBER)
	column.add_child(_title)

	var rule := ColorRect.new()
	rule.color = UiStyle.EDGE
	rule.custom_minimum_size = Vector2(0, 2)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(rule)

	_body = UiStyle.label("", 2, UiStyle.INK)
	column.add_child(_body)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(spacer)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 8)
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(buttons)

	_cancel_btn = UiStyle.button("", 2, UiStyle.AMBER, UiStyle.BEZEL)
	_cancel_btn.custom_minimum_size = Vector2(98, 32)
	_cancel_btn.touch_margin = 4.0
	_cancel_btn.tapped.connect(close)
	buttons.add_child(_cancel_btn)

	_confirm_btn = UiStyle.button("", 2, UiStyle.RED, UiStyle.INK)
	_confirm_btn.custom_minimum_size = Vector2(98, 32)
	_confirm_btn.touch_margin = 4.0
	_confirm_btn.tapped.connect(confirm)
	buttons.add_child(_confirm_btn)

	_render()


func open(lang := Loc.current) -> void:
	_lang = lang
	_selected = 0
	_render()
	_refresh_focus()
	visible = true


func close() -> void:
	if not visible:
		return
	visible = false
	_console.audio.play(&"move")
	cancelled.emit()


func confirm() -> void:
	if not visible:
		return
	visible = false
	confirmed.emit()


func move(step: int) -> void:
	if not visible:
		return
	_selected = posmod(_selected + step, 2)
	_console.audio.play(&"move")
	_refresh_focus()


# LEFT always targets STAY (0), RIGHT always targets EXIT (1) without accidentally wrapping onto EXIT
func select_side(dir_x: int) -> void:
	if not visible or dir_x == 0:
		return
	var next := clampi(_selected + signi(dir_x), 0, 1)
	if next == _selected:
		return
	_selected = next
	_console.audio.play(&"move")
	_refresh_focus()


func activate() -> void:
	if not visible:
		return
	if _selected == 0:
		close()
	else:
		confirm()


func _refresh_focus() -> void:
	UiStyle.set_focused(_cancel_btn, _selected == 0)
	UiStyle.set_focused(_confirm_btn, _selected == 1)


# block all pointer/touch events outside the buttons from leaking to Splash or Home underneath
func _gui_input(event: InputEvent) -> void:
	if visible and (event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouse):
		accept_event()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		if event.pressed and not event.echo:
			match (event as InputEventKey).physical_keycode:
				KEY_ESCAPE, KEY_BACKSPACE, KEY_BACK:
					close()
				KEY_UP, KEY_W:
					move(-1)
				KEY_DOWN, KEY_S:
					move(1)
				KEY_LEFT, KEY_A:
					select_side(-1)
				KEY_RIGHT, KEY_D:
					select_side(1)
				KEY_ENTER, KEY_SPACE:
					activate()
		get_viewport().set_input_as_handled()


func _render() -> void:
	var prev_lang := Loc.current
	Loc.current = _lang
	_title.text = Loc.t(&"exit_title")
	_body.text = Loc.t(&"exit_body")
	_cancel_btn.text = Loc.t(&"exit_cancel")
	_confirm_btn.text = Loc.t(&"exit_confirm")
	Loc.current = prev_lang
