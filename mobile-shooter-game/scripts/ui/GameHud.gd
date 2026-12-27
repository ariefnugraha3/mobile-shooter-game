class_name GameHud
extends Node

# what every game's hud is made of: status strip, menu panels, banner.
# measured in pixels of the ps1 picture, about 350 across

const STRIP_HEIGHT := 26

var _overlay: Control
var _dim: ColorRect
var _panels: Dictionary = {}
var _banner: Label
var _banner_tween: Tween
var _sound_buttons: Array[TapButton] = []
var _diff_label: Label

@onready var _console: Console = (owner as Cartridge).console
@onready var _hud: Control = %Hud


static func set_label(label: Label, text: String) -> void:
	if label.text != text:
		label.text = text


static func set_label_color(label: Label, color: Color) -> void:
	if not label.has_theme_color_override("font_color") or label.get_theme_color("font_color") != color:
		label.add_theme_color_override("font_color", color)


func _make_strip() -> HBoxContainer:
	var back := ColorRect.new()
	back.color = UiStyle.BEZEL
	back.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	back.offset_bottom = STRIP_HEIGHT
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(back)

	var strip := HBoxContainer.new()
	strip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	strip.offset_left = 2.0
	strip.offset_right = -1.0
	strip.offset_bottom = -2.0
	strip.add_theme_constant_override("separation", 7)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_child(strip)
	return strip


func _column(parent: Control) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 0)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(column)
	return column


# everything below the strip
func _make_overlay() -> void:
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.offset_top = STRIP_HEIGHT
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_overlay)


# darkens the game behind the panels, which come after it
func _make_dim() -> void:
	_dim = ColorRect.new()
	_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_dim)


func _make_banner() -> void:
	_banner = UiStyle.label("", 4, UiStyle.AMBER)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_banner.offset_top = 48.0
	_banner.modulate.a = 0.0
	_overlay.add_child(_banner)


func _show_banner(text: String) -> void:
	_banner.text = text
	if _banner_tween:
		_banner_tween.kill()
	_banner.modulate.a = 1.0
	_banner_tween = create_tween()
	_banner_tween.tween_interval(0.7)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.5)


func _add_panel(id: StringName) -> VBoxContainer:
	var panel := VBoxContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_theme_constant_override("separation", 10)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.visible = false
	_overlay.add_child(panel)
	_panels[id] = panel
	if id == &"pause":
		_diff_label = UiStyle.label("", 2, UiStyle.AMBER)
		panel.add_child(_diff_label)
		panel.visibility_changed.connect(_refresh_difficulty)
		_refresh_difficulty()
	return panel


# pushes what follows to the lower edge
func _add_spacer(panel: BoxContainer) -> void:
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(spacer)


func _add_action(panel: BoxContainer, text: String, action: Callable) -> TapButton:
	var label := Loc.action_label(text)
	var button := UiStyle.button(label, 3)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.custom_minimum_size = Vector2(150, 38)
	button.touch_margin = 4.0
	if text == "START" or text == "RESTART":
		button.tapped.connect(_console.begin_with_difficulty.bind(action))
	else:
		button.tapped.connect(_console.begin.bind(action))
	panel.add_child(button)
	if not _console.may_play((owner as Cartridge).id):
		button.text = Loc.t(&"unlock")
		_console.shop.changed.connect(func() -> void:
			if _console.shop.is_owned:
				button.text = Loc.action_label(text))
	return button


func _add_small_button(panel: BoxContainer, text: String, action: Callable) -> TapButton:
	var button := UiStyle.button(text, 2, UiStyle.KNOB, UiStyle.INK)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.custom_minimum_size = Vector2(150, 27)
	button.touch_margin = 3.0
	button.tapped.connect(action)
	panel.add_child(button)
	return button


func _add_guide_button(panel: BoxContainer) -> TapButton:
	var button := _add_small_button(panel, Loc.t(&"how_to_play"), _open_guide)
	# slightly tighter side padding keeps the label aligned with START's 150 px width
	for state: String in ["normal", "hover", "pressed"]:
		var style: StyleBoxFlat = button.get_theme_stylebox(state).duplicate()
		style.content_margin_left = 10.0
		style.content_margin_right = 10.0
		button.add_theme_stylebox_override(state, style)
	return button


# places SOUND and EJECT side by side so the title menu fits HOW TO PLAY cleanly
func _add_menu_footer(panel: BoxContainer) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)
	_add_sound_button(row).custom_minimum_size.x = 136.0
	_add_eject_button(row).custom_minimum_size.x = 96.0
	return row


func _add_sound_button(panel: BoxContainer) -> TapButton:
	var button := _add_small_button(panel, "", _toggle_sound)
	_sound_buttons.append(button)
	_refresh_sound()
	return button


# every game has a way back to the shelf
func _add_eject_button(panel: BoxContainer) -> TapButton:
	return _add_small_button(panel, Loc.t(&"eject"), _console.eject)


func _open_guide() -> void:
	_console.show_guide((owner as Cartridge).id)


func _toggle_sound() -> void:
	_console.toggle_mute()
	_refresh_sound()


func _refresh_sound() -> void:
	for button in _sound_buttons:
		button.text = Loc.t(&"sound_off") if _console.save.muted else Loc.t(&"sound_on")


func _refresh_difficulty() -> void:
	if _diff_label == null:
		return
	var level := (owner as Cartridge).difficulty
	_diff_label.text = Loc.t(&"diff_badge_fmt") % Difficulty.label(level)
	_diff_label.add_theme_color_override("font_color", Difficulty.color(level))
