class_name Offer
extends ColorRect

# what the special games cost and what else comes with them. lies over whatever is in the picture

signal closed

var _shop: Shop
var _column: VBoxContainer
var _heading: Label
var _sub: Label
var _footer: Label
var _buy: TapButton
var _restore: TapButton
var _cancel: TapButton
var _note: Label
var _selected := 0


func _init(shop: Shop) -> void:
	_shop = shop
	color = Color(0.06, 0.07, 0.09, 0.9)
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_column = VBoxContainer.new()
	_column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_column.alignment = BoxContainer.ALIGNMENT_CENTER
	_column.add_theme_constant_override("separation", 4)
	add_child(_column)
	_heading = UiStyle.label("", 3, UiStyle.AMBER)
	_column.add_child(_heading)
	_sub = UiStyle.label("", 2)
	_column.add_child(_sub)
	var names := VBoxContainer.new()
	names.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	names.add_theme_constant_override("separation", 0)
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(names)
	for game in Cartridges.special():
		names.add_child(UiStyle.label(game.title, 2, UiStyle.INK_DIM))
	_footer = UiStyle.label("", 2)
	_column.add_child(_footer)
	_note = UiStyle.label("", 2, UiStyle.RED)
	_column.add_child(_note)
	_buy = _button("", 3, Vector2(210, 38), UiStyle.AMBER, UiStyle.BEZEL, _shop.buy)
	_restore = _button("", 2, Vector2(210, 27), UiStyle.KNOB, UiStyle.INK, _shop.restore)
	_cancel = _button("", 2, Vector2(210, 27), UiStyle.KNOB, UiStyle.INK, close)
	_shop.changed.connect(_refresh)
	_shop.refused.connect(func(text: String) -> void: _note.text = text if PixelFont.supports(text) else "")
	_localize()


func open() -> void:
	_note.text = ""
	_selected = 0
	_localize()
	_refresh()
	_refresh_focus()
	visible = true


func close() -> void:
	if visible:
		visible = false
		closed.emit()


func move(step: int) -> void:
	if not visible:
		return
	_selected = posmod(_selected + step, 3)
	_refresh_focus()


func confirm() -> void:
	if not visible:
		return
	var btn: TapButton = [_buy, _restore, _cancel][_selected]
	if not btn.disabled:
		btn.tapped.emit()


func _refresh_focus() -> void:
	var buttons: Array[TapButton] = [_buy, _restore, _cancel]
	for i in buttons.size():
		UiStyle.set_focused(buttons[i], i == _selected)


func _process(_delta: float) -> void:
	if not visible:
		return
	var next_text := Loc.t(&"one_moment") if _shop.is_waiting else _price_tag()
	if _buy.text != next_text:
		_buy.text = next_text
	if _buy.disabled != _shop.is_waiting:
		_buy.disabled = _shop.is_waiting
	if _restore.disabled != _shop.is_waiting:
		_restore.disabled = _shop.is_waiting


func _refresh() -> void:
	if _shop.is_owned:
		close()


func _localize() -> void:
	_heading.text = Loc.t(&"whole_box")
	_sub.text = Loc.t(&"special_count") % Cartridges.special().size()
	_footer.text = Loc.t(&"offer_footer")
	_restore.text = Loc.t(&"restore")
	_cancel.text = Loc.t(&"not_now")
	_buy.text = _price_tag()


# the store's own window shows the price as well, so one in letters the font lacks is left out
func _price_tag() -> String:
	var text := _shop.price.replace("\u00a0", " ").replace("\u202f", " ")
	var verb := Loc.t(&"buy_short")
	return "%s  %s" % [verb, text] if text != "" and PixelFont.supports(text) else verb


func _button(text: String, scale: int, least: Vector2, face: Color, ink: Color, action: Callable) -> TapButton:
	var button := UiStyle.button(text, scale, face, ink)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.custom_minimum_size = least
	button.touch_margin = 3.0
	button.tapped.connect(action)
	_column.add_child(button)
	return button
