class_name SlingPad
extends ControlPad

# a slingshot to pull and let go, and a key for each kind of load

signal chosen(load: Siege.Load)

const WORDS := ["BOULDER", "PEBBLES", "FIRE POT"]
const KEYS := [KEY_1, KEY_2, KEY_3]
const EDGE := 20.0
const TOP := 46.0
const BOTTOM := 12.0
const GAP := 5.0
const KEY_WIDTH := 224.0
const BESIDE := 10.0

var sling := SlingShot.new()
var keys: Array[LoadKey] = []

var _caption := ControlPad.print_label("PULL\nLET GO")


func _init() -> void:
	super()
	takes_corner = true
	for i in WORDS.size():
		var one := LoadKey.new(i, WORDS[i], KEYS[i])
		one.tapped.connect(func() -> void: chosen.emit(i as Siege.Load))
		keys.append(one)
		parts.append(one)
		add_child(one)
	parts.append(sling)
	add_child(sling)
	_caption.size.x = 90.0
	_caption.position = Vector2(SlingShot.AREA.x, 74.0)
	sling.add_child(_caption)
	resized.connect(_arrange)


func paint(skin: Dictionary) -> void:
	for one in keys:
		one.paint(skin.left)
	sling.paint(skin.mid, skin.fire)
	_caption.add_theme_color_override("font_color", skin.print_side)


func reset() -> void:
	for one in keys:
		one.release()
	sling.release()


func show_choice(load: Siege.Load) -> void:
	for i in keys.size():
		keys[i].is_chosen = i == load


# the whole deck is taken, a thumb between two keys gets the nearer one
func press(index: int, at: Vector2) -> void:
	if at.x > EDGE + KEY_WIDTH + BESIDE * 0.5:
		if sling.touch_index < 0:
			sling.press(index, at - sling.position)
		return
	var nearest := keys[0]
	for one in keys:
		if absf(at.y - one.position.y - one.size.y * 0.5) < absf(at.y - nearest.position.y - nearest.size.y * 0.5):
			nearest = one
	nearest.hold(index, true)


func drag(index: int, at: Vector2) -> void:
	if sling.touch_index == index:
		sling.drag(at - sling.position)


func lift(index: int) -> void:
	for one in keys:
		one.hold(index, false)
	if sling.touch_index == index:
		sling.lift()


func _arrange() -> void:
	var tall := clampf((size.y - TOP - BOTTOM - GAP * 2.0) / 3.0, 56.0, 84.0)
	var from := TOP + maxf(size.y - TOP - BOTTOM - GAP * 2.0 - tall * 3.0, 0.0) * 0.5
	for i in keys.size():
		keys[i].fit(Vector2(KEY_WIDTH, tall))
		keys[i].position = Vector2(EDGE, from + i * (tall + GAP))
	# on wide tablets the sling hugs the right edge and its caption tucks beside it
	var left := EDGE + KEY_WIDTH + BESIDE
	var wide := size.x >= left + 96.0 + sling.size.x + EDGE
	var y := (TOP + size.y - BOTTOM) * 0.5 - sling.size.y * 0.5
	if wide:
		sling.position = Vector2(size.x - EDGE - sling.size.x, y)
		_caption.position = Vector2(-96.0, 74.0)
	else:
		sling.position = Vector2(left + maxf(size.x - 90.0 - left - sling.size.x, 0.0) * 0.6, y)
		_caption.position = Vector2(SlingShot.AREA.x, 74.0)
	if takes_right_corner != wide:
		takes_right_corner = wide
		corners_changed.emit()
