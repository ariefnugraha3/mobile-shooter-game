class_name Offer
extends ColorRect

# what the special games cost and what else comes with them. lies over whatever is in the picture

signal closed

var _shop: Shop
var _column: VBoxContainer
var _buy: TapButton
var _restore: TapButton
var _note: Label


func _init(shop: Shop) -> void:
	_shop = shop
	color = Color(0.06, 0.07, 0.09, 0.9)
	visible = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_column = VBoxContainer.new()
	_column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_column.alignment = BoxContainer.ALIGNMENT_CENTER
	_column.add_theme_constant_override("separation", 6)
	add_child(_column)
	_column.add_child(UiStyle.label("THE WHOLE BOX", 3, UiStyle.AMBER))
	_column.add_child(UiStyle.label("%d SPECIAL GAMES" % Cartridges.special().size(), 2))
	var names := GridContainer.new()
	names.columns = 2
	names.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	names.add_theme_constant_override("h_separation", 14)
	names.add_theme_constant_override("v_separation", 3)
	names.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(names)
	for game in Cartridges.special():
		names.add_child(UiStyle.label(game.title, 2, UiStyle.INK_DIM))
	_column.add_child(UiStyle.label("AND NO MORE ADS.\nPAID ONCE, YOURS FOR GOOD", 2))
	_note = UiStyle.label("", 2, UiStyle.RED)
	_column.add_child(_note)
	_buy = _button("", 3, Vector2(210, 38), UiStyle.AMBER, UiStyle.BEZEL, _shop.buy)
	_restore = _button("RESTORE PURCHASE", 2, Vector2(210, 27), UiStyle.KNOB, UiStyle.INK, _shop.restore)
	_button("NOT NOW", 2, Vector2(210, 27), UiStyle.KNOB, UiStyle.INK, close)
	_shop.changed.connect(_refresh)
	_shop.refused.connect(func(text: String) -> void: _note.text = text if PixelFont.supports(text) else "")


func open() -> void:
	_note.text = ""
	_refresh()
	visible = true


func close() -> void:
	if visible:
		visible = false
		closed.emit()


func _process(_delta: float) -> void:
	if not visible:
		return
	_buy.text = "ONE MOMENT" if _shop.is_waiting else _price_tag()
	_buy.disabled = _shop.is_waiting
	_restore.disabled = _shop.is_waiting


func _refresh() -> void:
	if _shop.is_owned:
		close()


# the store's own window shows the price as well, so one in letters the font lacks is left out
func _price_tag() -> String:
	var text := _shop.price.replace("\u00a0", " ").replace("\u202f", " ")
	return "BUY  %s" % text if text != "" and PixelFont.supports(text) else "BUY"


func _button(text: String, scale: int, least: Vector2, face: Color, ink: Color, action: Callable) -> TapButton:
	var button := UiStyle.button(text, scale, face, ink)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.custom_minimum_size = least
	button.touch_margin = 3.0
	button.tapped.connect(action)
	_column.add_child(button)
	return button
