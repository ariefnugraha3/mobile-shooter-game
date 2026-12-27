class_name ButtonPad
extends ControlPad

# cross on the left; on the right either one big START button (game shelf) or OK + BACK (settings)

enum Mode { SHELF, SETTINGS }

const START_RADIUS := 90.0
const ACTION_RADIUS := 56.0

var mode := Mode.SHELF
var cross := DirectionPad.new()
var start := PadButton.round_button("START", START_RADIUS, 31)
var ok := PadButton.round_button("OK", ACTION_RADIUS, 28)
var back := PadButton.round_button("BACK", ACTION_RADIUS, 22)

var _mode_tween: Tween


func _init() -> void:
	super()
	for button: Control in [cross, start, ok, back]:
		add_child(button)
	set_mode(Mode.SHELF, false)
	resized.connect(_arrange)


func set_mode(next: Mode, animate := true) -> void:
	var changed := next != mode
	mode = next
	reset()
	var is_shelf := mode == Mode.SHELF
	start.keys.assign([KEY_ENTER, KEY_SPACE, KEY_Z] if is_shelf else [])
	ok.keys.assign([] if is_shelf else [KEY_ENTER, KEY_SPACE, KEY_Z])
	back.keys.assign([] if is_shelf else [KEY_X, KEY_BACKSPACE, KEY_ESCAPE])
	parts.assign([cross, start] if is_shelf else [cross, ok, back])

	if _mode_tween:
		_mode_tween.kill()
	var leaving: Array[Control] = []
	leaving.assign([ok, back] if is_shelf else [start])
	var entering: Array[Control] = []
	entering.assign([start] if is_shelf else [ok, back])
	for btn in [start, ok, back]:
		if btn.size != Vector2.ZERO:
			btn.pivot_offset = btn.size * 0.5
	if not animate or not changed or not is_inside_tree():
		for btn in leaving:
			btn.visible = false
			btn.scale = Vector2.ONE
			btn.modulate = Color.WHITE
		for btn in entering:
			btn.visible = true
			btn.scale = Vector2.ONE
			btn.modulate = Color.WHITE
		return

	_mode_tween = create_tween()
	for i in leaving.size():
		var btn := leaving[i]
		if i == 0:
			_mode_tween.tween_property(btn, "scale", Vector2(0.72, 0.72), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		else:
			_mode_tween.parallel().tween_property(btn, "scale", Vector2(0.72, 0.72), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_mode_tween.parallel().tween_property(btn, "modulate:a", 0.0, 0.08)
	_mode_tween.tween_callback(func() -> void:
		for btn in leaving:
			btn.visible = false
			btn.scale = Vector2.ONE
			btn.modulate = Color.WHITE
		for btn in entering:
			btn.visible = true
			btn.scale = Vector2(0.72, 0.72)
			btn.modulate = Color(1, 1, 1, 0))
	for i in entering.size():
		var btn := entering[i]
		if i == 0:
			_mode_tween.tween_property(btn, "scale", Vector2(1.04, 1.04), 0.11).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		else:
			_mode_tween.parallel().tween_property(btn, "scale", Vector2(1.04, 1.04), 0.11).set_delay(i * 0.03).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_mode_tween.parallel().tween_property(btn, "modulate:a", 1.0, 0.09).set_delay(i * 0.03)
	for i in entering.size():
		var btn := entering[i]
		if i == 0:
			_mode_tween.tween_property(btn, "scale", Vector2.ONE, 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		else:
			_mode_tween.parallel().tween_property(btn, "scale", Vector2.ONE, 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func paint(skin: Dictionary) -> void:
	cross.paint(skin.left, skin.move)
	for button: PadButton in [start, ok, back]:
		button.paint(skin.fire, skin.print_side)


func reset() -> void:
	cross.release()
	start.release()
	ok.release()
	back.release()


func press(index: int, at: Vector2) -> void:
	if at.x < size.x * 0.5:
		if cross.touch_index < 0:
			cross.press(index, at - cross.position)
	elif mode == Mode.SHELF:
		start.hold(index, true)
	else:
		_nearest_action(at).hold(index, true)


func drag(index: int, at: Vector2) -> void:
	if cross.touch_index == index:
		cross.press(index, at - cross.position)


func lift(index: int) -> void:
	if cross.touch_index == index:
		cross.release()
	start.hold(index, false)
	ok.hold(index, false)
	back.hold(index, false)


func _nearest_action(at: Vector2) -> PadButton:
	return ok if at.distance_to(ok.get_rect().get_center()) < at.distance_to(back.get_rect().get_center()) else back


func _arrange() -> void:
	var middle := Vector2(left_x(0.25), size.y * 0.5 + 12.0)
	cross.position = middle - cross.size * 0.5
	var rx := right_x(0.75)
	start.position = Vector2(rx, size.y * 0.5 + 12.0) - start.size * 0.5
	var right_mid := Vector2(rx, size.y * 0.5 + 12.0)
	ok.position = right_mid + Vector2(64, -26) - ok.size * 0.5
	back.position = right_mid + Vector2(-64, 28) - back.size * 0.5
