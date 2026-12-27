class_name BallPad
extends ControlPad

# one big ball to roll. a thumb anywhere on the deck gets hold of it

const SIDE_PRINT := 150.0

var ball := TrackBall.new()

var _prints: Array[Label] = [ControlPad.print_label("SWIPE\nTO ROLL"), ControlPad.print_label("HOLD\nTO BRAKE")]


func _init() -> void:
	super()
	parts = [ball]
	for label in _prints:
		label.size.x = SIDE_PRINT
		add_child(label)
	add_child(ball)
	resized.connect(_arrange)


func paint(skin: Dictionary) -> void:
	ball.paint(skin.mid, skin.fire)
	_prints[0].add_theme_color_override("font_color", skin.print_side)
	_prints[1].add_theme_color_override("font_color", skin.print_side)


func reset() -> void:
	ball.stop()


func press(index: int, at: Vector2) -> void:
	if not ball.is_held:
		ball.press(index, at)


func drag(index: int, at: Vector2) -> void:
	if ball.touch_index == index:
		ball.drag(at)


func lift(index: int) -> void:
	if ball.touch_index == index:
		ball.release()


func _arrange() -> void:
	ball.position = Vector2((size.x - ball.size.x) * 0.5, size.y * 0.5 - ball.size.y * 0.5 + 20.0)
	_prints[0].position = Vector2(left_x(0.17) - SIDE_PRINT * 0.5, size.y * 0.5 - 12.0)
	_prints[1].position = Vector2(right_x(0.83) - SIDE_PRINT * 0.5, size.y * 0.5 - 12.0)
