class_name TwinStickPad
extends ControlPad

var left := TouchStick.new("MOVE")
var right := TouchStick.new("AIM / FIRE")


func _init() -> void:
	super()
	left.side = -1
	right.side = 1
	right.has_arrows = false
	for stick: TouchStick in [left, right]:
		stick.anchor_left = 0.0 if stick == left else 0.5
		stick.anchor_right = stick.anchor_left + 0.5
		stick.anchor_bottom = 1.0
		add_child(stick)
	parts = [left, right]


func paint(skin: Dictionary) -> void:
	left.paint(skin.left, skin.move, skin.print_side)
	right.paint(skin.right, skin.fire, skin.print_side)


func reset() -> void:
	left.release()
	right.release()


func press(index: int, at: Vector2) -> void:
	for stick: TouchStick in [left, right]:
		if stick.touch_index < 0 and stick.get_rect().has_point(at):
			stick.press(index, at - stick.position)


func drag(index: int, at: Vector2) -> void:
	for stick: TouchStick in [left, right]:
		if stick.touch_index == index:
			stick.drag(at - stick.position)


func lift(index: int) -> void:
	for stick: TouchStick in [left, right]:
		if stick.touch_index == index:
			stick.release()
