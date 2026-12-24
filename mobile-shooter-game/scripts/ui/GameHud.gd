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

@onready var _console: Console = (owner as Cartridge).console
@onready var _hud: Control = %Hud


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
	return panel


# pushes what follows to the lower edge
func _add_spacer(panel: BoxContainer) -> void:
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(spacer)


func _add_action(panel: BoxContainer, text: String, action: Callable) -> TapButton:
	var button := UiStyle.button(text, 3)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.custom_minimum_size = Vector2(150, 38)
	button.touch_margin = 4.0
	button.tapped.connect(_console.begin.bind(action))
	panel.add_child(button)
	if not _console.may_play((owner as Cartridge).id):
		button.text = "UNLOCK"
		_console.shop.changed.connect(func() -> void:
			if _console.shop.is_owned:
				button.text = text)
	return button


func _add_small_button(panel: BoxContainer, text: String, action: Callable) -> TapButton:
	var button := UiStyle.button(text, 2, UiStyle.KNOB, UiStyle.INK)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.custom_minimum_size = Vector2(150, 27)
	button.touch_margin = 3.0
	button.tapped.connect(action)
	panel.add_child(button)
	return button


func _add_sound_button(panel: BoxContainer) -> TapButton:
	var button := _add_small_button(panel, "", _toggle_sound)
	_sound_buttons.append(button)
	_refresh_sound()
	return button


# every game has a way back to the shelf
func _add_eject_button(panel: BoxContainer) -> TapButton:
	return _add_small_button(panel, "EJECT", _console.eject)


func _toggle_sound() -> void:
	_console.toggle_mute()
	_refresh_sound()


func _refresh_sound() -> void:
	for button in _sound_buttons:
		button.text = "SOUND OFF" if _console.save.muted else "SOUND ON"
