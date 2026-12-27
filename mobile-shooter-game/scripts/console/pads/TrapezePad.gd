class_name TrapezePad
extends ControlPad

# a bar to hang on to. a thumb anywhere on the deck holds it

const SIDE_PRINT := 240.0

var grip := GripBar.new()

var _prints: Array[Label] = [ControlPad.print_label("SLIDE TO SWING"), ControlPad.print_label("LET GO TO FLY")]


func _init() -> void:
	super()
	parts = [grip]
	for label in _prints:
		label.size.x = SIDE_PRINT
		add_child(label)
	add_child(grip)
	resized.connect(_arrange)


func paint(skin: Dictionary) -> void:
	grip.paint(skin.mid, skin.fire if skin.fire.get_luminance() > 0.24 else skin.right)
	for label in _prints:
		label.add_theme_color_override("font_color", skin.print_side)


func reset() -> void:
	grip.release()


func press(index: int, at: Vector2) -> void:
	if grip.touch_index < 0:
		grip.press(index, at.x)


func drag(index: int, at: Vector2) -> void:
	if grip.touch_index == index:
		grip.drag(at.x)


func lift(index: int) -> void:
	if grip.touch_index == index:
		grip.release()


func _arrange() -> void:
	grip.position = Vector2((size.x - grip.size.x) * 0.5, 46.0 + maxf(size.y - 46.0 - 44.0 - grip.size.y, 0.0) * 0.5)
	var spread := minf(size.x, PHONE_WIDTH) * 0.19
	_prints[0].position = Vector2(size.x * 0.5 - spread - SIDE_PRINT * 0.5, grip.position.y + grip.size.y + 8.0)
	_prints[1].position = Vector2(size.x * 0.5 + spread - SIDE_PRINT * 0.5, grip.position.y + grip.size.y + 8.0)
