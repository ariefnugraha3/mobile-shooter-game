class_name KitePad
extends ControlPad

# the string of a kite. a thumb anywhere on the deck takes hold of it

const SIDE_PRINT := 190.0

var reel := LineReel.new()

var _prints: Array[Label] = [ControlPad.print_label("PULL\nTO FLY"), ControlPad.print_label("LET GO\nTO TURN")]


func _init() -> void:
	super()
	parts = [reel]
	for label in _prints:
		label.size.x = SIDE_PRINT
		add_child(label)
	add_child(reel)
	resized.connect(_arrange)


func paint(skin: Dictionary) -> void:
	reel.paint(skin.mid, skin.fire if skin.fire.get_luminance() > 0.24 else skin.right)
	for label in _prints:
		label.add_theme_color_override("font_color", skin.print_side)


func reset() -> void:
	reel.release()


func press(index: int, at: Vector2) -> void:
	if reel.touch_index < 0:
		reel.press(index, at - reel.position)


func drag(index: int, at: Vector2) -> void:
	if reel.touch_index == index:
		reel.drag(at - reel.position)


func lift(index: int) -> void:
	if reel.touch_index == index:
		reel.let_go()


func _arrange() -> void:
	reel.position = Vector2((size.x - reel.size.x) * 0.5, size.y - reel.size.y - 10.0)
	_prints[0].position = Vector2(left_x(0.16) - SIDE_PRINT * 0.5, size.y * 0.5 - 16.0)
	_prints[1].position = Vector2(right_x(0.84) - SIDE_PRINT * 0.5, size.y * 0.5 - 16.0)
