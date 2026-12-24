class_name SwitchPad
extends ControlPad

# the lever frame of a signal box: four toggles in a row, in the same order as the switches in the
# picture. a tap anywhere in its quarter of the deck throws one

const COUNT := 4
const KEYS := [[KEY_1, KEY_D], [KEY_2, KEY_F], [KEY_3, KEY_J], [KEY_4, KEY_K]]
const NUMBER_GAP := 2.0

var switches: Array[FlipSwitch] = []

var _numbers: Array[Label] = []
var _were_down: Array[bool] = []


func _init() -> void:
	super()
	for i in COUNT:
		var one := FlipSwitch.new()
		add_child(one)
		switches.append(one)
		parts.append(one)
		var number := ControlPad.print_label(str(i + 1), 34)
		number.size.x = one.size.x
		number.position.y = one.size.y + NUMBER_GAP
		one.add_child(number)
		_numbers.append(number)
		_were_down.append(false)
	resized.connect(_arrange)


func _process(_delta: float) -> void:
	for i in COUNT:
		var is_down: bool = KEYS[i].any(func(key: Key) -> bool: return Input.is_physical_key_pressed(key))
		if is_down and not _were_down[i]:
			switches[i].flip()
		_were_down[i] = is_down


# how the levers lie, 1 is to the right
func sides() -> Array[int]:
	var list: Array[int] = []
	for one in switches:
		list.append(one.side)
	return list


func paint(skin: Dictionary) -> void:
	for i in COUNT:
		switches[i].paint(skin.left if i < 2 else skin.right, skin.move if i < 2 else skin.fire)
		_numbers[i].add_theme_color_override("font_color", skin.print_side)


func press(_index: int, at: Vector2) -> void:
	switches[clampi(int(at.x / size.x * COUNT), 0, COUNT - 1)].flip()


func _arrange() -> void:
	for i in COUNT:
		switches[i].position = Vector2(size.x * (i + 0.5) / COUNT, size.y * 0.5 - 6.0) - switches[i].size * 0.5
