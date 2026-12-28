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
var _active_menu: StringName = &""
var _menu_buttons: Array[TapButton] = []
var _menu_index := 0

@onready var _console: Console = (owner as Cartridge).console
@onready var _hud: Control = %Hud


static func set_label(label: Label, text: String) -> void:
	if label.text != text:
		label.text = text


static func set_label_color(label: Label, color: Color) -> void:
	if not label.has_theme_color_override("font_color") or label.get_theme_color("font_color") != color:
		label.add_theme_color_override("font_color", color)


# pins a control to a corner or edge with matching grow directions and exact minimum-size offsets
static func pin(control: Control, preset: Control.LayoutPreset, margin := 0.0) -> void:
	var sz := control.get_combined_minimum_size()
	if sz.x > 0.0 or sz.y > 0.0:
		control.size = sz
	control.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_KEEP_SIZE, int(margin))
	match preset:
		Control.PRESET_TOP_RIGHT, Control.PRESET_BOTTOM_RIGHT, Control.PRESET_CENTER_RIGHT:
			control.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		Control.PRESET_CENTER_TOP, Control.PRESET_CENTER_BOTTOM, Control.PRESET_CENTER:
			control.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_:
			control.grow_horizontal = Control.GROW_DIRECTION_END
	match preset:
		Control.PRESET_BOTTOM_LEFT, Control.PRESET_BOTTOM_RIGHT, Control.PRESET_CENTER_BOTTOM, Control.PRESET_BOTTOM_WIDE:
			control.grow_vertical = Control.GROW_DIRECTION_BEGIN
		Control.PRESET_CENTER_LEFT, Control.PRESET_CENTER_RIGHT, Control.PRESET_CENTER:
			control.grow_vertical = Control.GROW_DIRECTION_BOTH
		_:
			control.grow_vertical = Control.GROW_DIRECTION_END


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
	if _console != null:
		_console.register_hud(self)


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
	if id != &"shelf" and id != &"sync":
		panel.visibility_changed.connect(_on_panel_visibility_changed.bind(id))
	if id == &"pause":
		_diff_label = UiStyle.label("", 2, UiStyle.AMBER)
		panel.add_child(_diff_label)
		panel.visibility_changed.connect(_refresh_difficulty)
		_refresh_difficulty()
	return panel


func has_active_menu() -> bool:
	return _active_menu != &""


func active_menu() -> StringName:
	return _active_menu


func menu_index() -> int:
	return _menu_index


func menu_buttons() -> Array[TapButton]:
	return _menu_buttons


func menu_step(dir: int) -> void:
	if _active_menu == &"":
		return
	_refresh_menu_buttons()
	if _menu_buttons.is_empty():
		return
	_menu_index = posmod(_menu_index + dir, _menu_buttons.size())
	if _console != null:
		_console.audio.play(&"move")
	_refresh_menu_focus()


func menu_confirm() -> void:
	if _active_menu == &"":
		return
	_refresh_menu_buttons()
	if _menu_buttons.is_empty():
		return
	_menu_index = clampi(_menu_index, 0, _menu_buttons.size() - 1)
	_menu_buttons[_menu_index].tapped.emit()


func menu_cancel() -> void:
	match _active_menu:
		&"pause":
			if owner != null and owner.has_method(&"set_paused"):
				owner.call(&"set_paused", false)
		&"menu", &"over":
			if _console != null:
				_console.eject()
		&"draft":
			pass


func _on_panel_visibility_changed(_id: StringName) -> void:
	var next := _find_active_menu()
	if next != _active_menu:
		for btn in _menu_buttons:
			if is_instance_valid(btn):
				UiStyle.set_focused(btn, false)
		_active_menu = next
		_menu_index = 0
	_refresh_menu_buttons()
	_refresh_menu_focus()
	if _console != null:
		_console.sync_menu_pad()


func _find_active_menu() -> StringName:
	for id: StringName in [&"pause", &"draft", &"over", &"menu"]:
		if _panels.has(id) and (_panels[id] as Control).visible:
			return id
	for id: StringName in _panels:
		if id != &"shelf" and id != &"sync" and (_panels[id] as Control).visible:
			return id
	return &""


func _refresh_menu_buttons() -> void:
	_menu_buttons.clear()
	if _active_menu == &"" or not _panels.has(_active_menu):
		return
	_collect_buttons(_panels[_active_menu], _menu_buttons)
	if not _menu_buttons.is_empty():
		_menu_index = clampi(_menu_index, 0, _menu_buttons.size() - 1)


func _collect_buttons(node: Node, out: Array[TapButton]) -> void:
	for child in node.get_children():
		if child is TapButton:
			var btn := child as TapButton
			if btn.visible and not btn.disabled:
				out.append(btn)
		elif child is Control and (child as Control).visible:
			_collect_buttons(child, out)


func _refresh_menu_focus() -> void:
	for i in _menu_buttons.size():
		UiStyle.set_focused(_menu_buttons[i], i == _menu_index)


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
	if _sound_buttons.is_empty() and not _console.sound_changed.is_connected(_refresh_sound):
		_console.sound_changed.connect(_refresh_sound)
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
