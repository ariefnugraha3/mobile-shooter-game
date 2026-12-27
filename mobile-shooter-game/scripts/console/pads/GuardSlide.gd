class_name GuardSlide
extends Control

# three tactile guard buttons (left / center / right) with a lit lane indicator above

signal moved

const KEYS := [[KEY_A], [KEY_S, KEY_DOWN], [KEY_D]]
const TOTAL_SIZE := Vector2(288, 138)
const BUTTON_SIZE := Vector2(90, 114)
const BUTTON_GAP := 9.0
const BUTTON_Y := 22.0
const BAR_HEIGHT := 14.0

var touch_index := -1
var place := 0
var value := 0.0

var _buttons: Array[PadButton] = []
var _marks: Array[LaneMark] = []
var _bar := LaneBar.new()


class LaneMark extends Control:
	var kind := 0
	var color := Color.WHITE:
		set(v):
			if color != v:
				color = v
				queue_redraw()

	func _init(lane: int) -> void:
		kind = lane
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var mid := size * 0.5
		if kind == 0:
			draw_circle(mid, 17.0, color, true, -1.0, true)
		else:
			var dir := Vector2(float(kind), 0.0)
			var tip := mid + dir * 20.0
			var back := mid - dir * 14.0
			var side := Vector2(0.0, 22.0)
			draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), color)


class LaneBar extends Control:
	var owner_guard: GuardSlide

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var active := (owner_guard.place + 1) if owner_guard else 1
		var w := (size.x - 16.0) / 3.0
		var r := size.y * 0.5
		for i in 3:
			var x := i * (w + 8.0)
			var tone := Color("f2b632") if i == active else Color("171920")
			draw_rect(Rect2(x + r, 0.0, w - r * 2.0, size.y), tone)
			draw_circle(Vector2(x + r, r), r, tone)
			draw_circle(Vector2(x + w - r, r), r, tone)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = TOTAL_SIZE
	_bar.owner_guard = self
	_bar.position = Vector2(4.0, 0.0)
	_bar.size = Vector2(size.x - 8.0, BAR_HEIGHT)
	add_child(_bar)
	for i in 3:
		var btn := PadButton.pedal(BUTTON_SIZE)
		btn.position = Vector2(i * (BUTTON_SIZE.x + BUTTON_GAP), BUTTON_Y)
		var mark := LaneMark.new(i - 1)
		btn.add_child(mark)
		add_child(btn)
		_buttons.append(btn)
		_marks.append(mark)


func _process(_delta: float) -> void:
	for i in 3:
		var key_down := _is_lane_key_down(i)
		if touch_index < 0 and key_down:
			_go(i - 1)
		_buttons[i].hold(PadButton.KEYBOARD, (touch_index >= 0 and place == i - 1) or key_down)


static func _is_lane_key_down(lane: int) -> bool:
	for key: Key in KEYS[lane]:
		if Input.is_physical_key_pressed(key):
			return true
	return false


func paint(shell: Color, grip: Color) -> void:
	var ink := PadButton.ink_on(grip)
	for i in 3:
		_buttons[i].paint(grip, shell)
		_marks[i].color = ink
	_bar.queue_redraw()


func press(index: int, x: float) -> void:
	touch_index = index
	drag(x)


func drag(x: float) -> void:
	var lane := clampi(int(x / size.x * 3.0), 0, 2) - 1
	_go(lane)


func release() -> void:
	touch_index = -1
	for btn in _buttons:
		btn.release()


func _go(to: int) -> void:
	value = float(to)
	if to != place:
		place = to
		_bar.queue_redraw()
		moved.emit()
