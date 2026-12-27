class_name TrapezePad
extends ControlPad

# one big button to jump off the bar and grab the next one; tapping anywhere on the deck presses it

const BUTTON_RADIUS := 88.0

var action := PadButton.round_button("JUMP", BUTTON_RADIUS, 30)

var _is_flying := false


func _init() -> void:
	super()
	action.keys = [KEY_SPACE, KEY_UP, KEY_W]
	action.set_caption("TAP ON GREEN")
	parts = [action]
	add_child(action)
	resized.connect(_arrange)


func paint(skin: Dictionary) -> void:
	var face: Color = skin.fire if skin.fire.get_luminance() > 0.24 else skin.right
	action.paint(face, skin.print_mid if skin.grip < 0.5 else skin.print_side)


func set_flying(flying: bool) -> void:
	if _is_flying == flying:
		return
	_is_flying = flying
	ControlPad.set_print_text(action._letter, "GRAB" if flying else "JUMP")
	action.set_caption("TAP TO CATCH" if flying else "TAP ON GREEN")


func is_held() -> bool:
	return action.is_held


func reset() -> void:
	action.release()
	set_flying(false)


func press(index: int, _at: Vector2) -> void:
	action.hold(index, true)


func lift(index: int) -> void:
	action.hold(index, false)


func _arrange() -> void:
	action.position = Vector2((size.x - action.size.x) * 0.5, size.y * 0.5 + 14.0 - action.size.y * 0.5)
	if action._caption:
		action._caption.size.x = 240.0
		action._caption.position = Vector2((action.size.x - 240.0) * 0.5, action.size.y - 10.0)
