class_name DifficultyPicker
extends ColorRect

# ps1 modal card shown when starting a game so the player picks Easy, Medium, or Hard

signal picked(level: Difficulty.Level)
signal cancelled

const CARD_SIZE := Vector2(246, 262)

var _console: Console
var _selected: Difficulty.Level = Difficulty.DEFAULT
var _lang := &"en"

var _card: PanelContainer
var _title: Label
var _subtitle: Label
var _buttons: Array[TapButton] = []
var _desc: Label
var _back_btn: TapButton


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
	_card.add_theme_stylebox_override("panel", UiStyle.padded(UiStyle.block(UiStyle.BODY, UiStyle.AMBER, 2, 2), 10, 8))
	center.add_child(_card)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card.add_child(column)

	_title = UiStyle.label("", 2, UiStyle.AMBER)
	column.add_child(_title)

	_subtitle = UiStyle.label("", 2, UiStyle.INK_DIM)
	column.add_child(_subtitle)

	var rule := ColorRect.new()
	rule.color = UiStyle.EDGE
	rule.custom_minimum_size = Vector2(0, 2)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(rule)

	for level in Difficulty.ALL:
		var btn := UiStyle.button("", 3, Difficulty.color(level), Difficulty.ink(level))
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn.custom_minimum_size = Vector2(204, 38)
		btn.touch_margin = 3.0
		btn.tapped.connect(select.bind(level))
		column.add_child(btn)
		_buttons.append(btn)

	_desc = UiStyle.label("", 1, UiStyle.INK_DIM)
	column.add_child(_desc)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(spacer)

	_back_btn = UiStyle.button("", 2, UiStyle.KNOB, UiStyle.INK)
	_back_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_back_btn.custom_minimum_size = Vector2(130, 27)
	_back_btn.touch_margin = 3.0
	_back_btn.tapped.connect(close)
	column.add_child(_back_btn)


func open(id: StringName, current: Difficulty.Level, lang := Loc.current) -> void:
	_lang = lang
	_selected = Difficulty.clamp_level(current)
	_title.text = Cartridges.find(id).title
	_render()
	visible = true


func close() -> void:
	if not visible:
		return
	visible = false
	_console.audio.play(&"move")
	cancelled.emit()


func select(level: Difficulty.Level) -> void:
	if not visible:
		return
	_selected = Difficulty.clamp_level(level)
	visible = false
	_console.audio.play(&"upgrade")
	picked.emit(_selected)


func confirm() -> void:
	select(_selected)


func move(step: int) -> void:
	if not visible:
		return
	var next := Difficulty.clamp_level(posmod(int(_selected) + step, Difficulty.ALL.size()))
	if next == _selected:
		return
	_selected = next
	_console.audio.play(&"move")
	_render()


func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	match (event as InputEventKey).physical_keycode:
		KEY_ESCAPE, KEY_BACKSPACE:
			close()
		KEY_UP, KEY_W, KEY_LEFT, KEY_A:
			move(-1)
		KEY_DOWN, KEY_S, KEY_RIGHT, KEY_D:
			move(1)
		KEY_ENTER, KEY_SPACE:
			confirm()
		KEY_1:
			select(Difficulty.Level.EASY)
		KEY_2:
			select(Difficulty.Level.MEDIUM)
		KEY_3:
			select(Difficulty.Level.HARD)
	get_viewport().set_input_as_handled()


func _render() -> void:
	var prev_lang := Loc.current
	Loc.current = _lang
	_subtitle.text = Loc.t(&"select_difficulty")
	for i in Difficulty.ALL.size():
		var level := Difficulty.ALL[i]
		var btn := _buttons[i]
		var text := Difficulty.label(level)
		var is_current := level == _selected
		btn.text = "> %s <" % text if is_current else text
		var face := Difficulty.color(level)
		var edge := UiStyle.INK if is_current else face.darkened(0.45)
		var thick := 2 if is_current else 1
		btn.add_theme_stylebox_override("normal", UiStyle.padded(UiStyle.block(face, edge, thick, 2), 10, 5))
		btn.add_theme_stylebox_override("hover", UiStyle.padded(UiStyle.block(face.lightened(0.14), edge, thick, 2), 10, 5))
		btn.add_theme_stylebox_override("pressed", UiStyle.padded(UiStyle.block(face.darkened(0.14), edge, thick), 10, 5))
	_desc.text = Difficulty.desc(_selected)
	_back_btn.text = Loc.t(&"back")
	Loc.current = prev_lang
