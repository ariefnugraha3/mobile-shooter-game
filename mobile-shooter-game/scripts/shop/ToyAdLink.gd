class_name ToyAdLink
extends AdLink

# a billboard in place of an ad, only ever used in debug builds

signal closed

const SECONDS := 3

var _picture: SubViewport


func _init(picture: SubViewport) -> void:
	_picture = picture


func is_ready() -> bool:
	return true


func show_ad() -> void:
	var board := ColorRect.new()
	board.color = Color("5b6a94")
	board.set_anchors_preset(Control.PRESET_FULL_RECT)
	_picture.add_child(board)
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 12)
	board.add_child(column)
	column.add_child(UiStyle.label("AD", 7, UiStyle.AMBER))
	column.add_child(UiStyle.label("A REAL ONE COMES HERE\nON THE PHONE", 2))
	var button := UiStyle.button("", 3)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.custom_minimum_size = Vector2(150, 38)
	button.disabled = true
	column.add_child(button)
	button.tapped.connect(closed.emit)
	for i in SECONDS:
		button.text = "WAIT %d" % (SECONDS - i)
		await get_tree().create_timer(1.0).timeout
	button.text = "CLOSE"
	button.disabled = false
	await closed
	board.queue_free()
