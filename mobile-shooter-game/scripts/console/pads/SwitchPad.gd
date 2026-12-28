class_name SwitchPad
extends ControlPad

# the lever frame of a signal box: four toggles in a row, in the same order as the switches in the
# picture. a tap anywhere in its quarter of the deck throws one

const COUNT := 4
const KEYS := [[KEY_1, KEY_D], [KEY_2, KEY_F], [KEY_3, KEY_J], [KEY_4, KEY_K]]
const NUMBER_GAP := 2.0

var switches: Array[FlipSwitch] = []
var active_count := COUNT

var _numbers: Array[Label] = []
var _were_down: Array[bool] = []
var _skin: Dictionary = {}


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
	for i in active_count:
		var is_down := false
		for key: Key in KEYS[i]:
			if Input.is_physical_key_pressed(key):
				is_down = true
				break
		if is_down and not _were_down[i]:
			switches[i].flip()
		_were_down[i] = is_down


func set_active_count(count: int, animate := false) -> void:
	var prev := active_count
	active_count = clampi(count, 1, COUNT)
	for i in COUNT:
		switches[i].visible = i < active_count
	if not _skin.is_empty():
		paint(_skin)
	_arrange()
	if animate and active_count > prev:
		for i in range(prev, active_count):
			var sw := switches[i]
			sw.pivot_offset = sw.size * 0.5
			sw.scale = Vector2(0.2, 0.2)
			var tween := create_tween()
			tween.tween_property(sw, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# how the levers lie, 1 is to the right
func sides() -> Array[int]:
	var list: Array[int] = []
	for one in switches:
		list.append(one.side)
	return list


func paint(skin: Dictionary) -> void:
	_skin = skin
	for i in COUNT:
		var is_center := active_count % 2 == 1 and i == active_count / 2
		var is_right := active_count > 1 and i >= (active_count + 1) / 2
		var shell_color: Color = skin.mid if (is_center and skin.grip >= 0.5) else (skin.right if is_right else skin.left)
		var lever_color: Color = skin.fire if is_right else skin.move
		switches[i].paint(shell_color, lever_color)
		_numbers[i].add_theme_color_override("font_color", skin.print_mid if is_center else skin.print_side)


func press(_index: int, at: Vector2) -> void:
	switches[clampi(int(at.x / size.x * active_count), 0, active_count - 1)].flip()


func _arrange() -> void:
	for i in active_count:
		switches[i].position = Vector2(size.x * (i + 0.5) / active_count, size.y * 0.5 - 6.0) - switches[i].size * 0.5
