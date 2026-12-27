class_name KitchenPad
extends ControlPad

# a key with a picture for each of the six parts, and the bell that serves

signal chosen(part: Parts.Kind)

const COLUMNS := 3
const KEYS := [KEY_Q, KEY_W, KEY_E, KEY_A, KEY_S, KEY_D]
const EDGE := 22.0
const GAP := 10.0
const TOP := 52.0
const BOTTOM := 14.0
const KEY_WIDTH := 148.0
const KEY_HEIGHT := Vector2(96.0, 136.0)

var keys: Array[PartKey] = []
var bell := BellButton.new()


func _init() -> void:
	super()
	takes_corner = true
	for i in Parts.Kind.size():
		var one := PartKey.new(i, KEYS[i])
		one.tapped.connect(func() -> void: chosen.emit(one.part))
		keys.append(one)
		parts.append(one)
		add_child(one)
	parts.append(bell)
	add_child(bell)
	resized.connect(_arrange)


func paint(skin: Dictionary) -> void:
	for one in keys:
		one.paint(skin.left)
	bell.paint(skin.right, skin.fire, skin.print_side)


func reset() -> void:
	for one in keys:
		one.release()
	bell.release()


# the whole deck is taken, a finger between two keys gets the nearer one
func press(index: int, at: Vector2) -> void:
	if at.x > keys[2].position.x + keys[2].size.x + EDGE:
		bell.hold(index, true)
		return
	var nearest := keys[0]
	for one in keys:
		if _off(one, at) < _off(nearest, at):
			nearest = one
	nearest.hold(index, true)


func lift(index: int) -> void:
	for one in keys:
		one.hold(index, false)
	bell.hold(index, false)


func _off(one: Control, at: Vector2) -> float:
	return (at - one.position - one.size * 0.5).abs().dot(Vector2(1.0 / one.size.x, 1.0 / one.size.y))


func _arrange() -> void:
	var tall := clampf((size.y - TOP - BOTTOM - GAP) * 0.5, KEY_HEIGHT.x, KEY_HEIGHT.y)
	var from := TOP + maxf(size.y - TOP - BOTTOM - GAP - tall * 2.0, 0.0) * 0.5
	for i in keys.size():
		keys[i].fit(Vector2(KEY_WIDTH, tall))
		keys[i].position = Vector2(EDGE + (i % COLUMNS) * (KEY_WIDTH + GAP), from + (i / COLUMNS) * (tall + GAP))
	var left := EDGE + COLUMNS * (KEY_WIDTH + GAP) - GAP
	var bell_x := maxf((left + size.x) * 0.5, size.x - (PHONE_WIDTH - left) * 0.5)
	bell.position = Vector2(bell_x, from + tall + GAP * 0.5 - 8.0) - bell.size * 0.5
