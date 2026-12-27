class_name SlideLever
extends Control

# horizontal left/right directional buttons with a live position meter above them.
# stays where it is left, like a crane trolley or hose aim control

const RAIL := Vector2(304, 152)
const TRAVEL := 100.0
const GAUGE_HEIGHT := 16.0
const BUTTON_SIZE := Vector2(146, 124)
const BUTTON_GAP := 12.0
const BUTTON_Y := 24.0
const TAP_STEP := 0.04
const START_SPEED := 0.85
const MAX_SPEED := 2.4
const ACCEL := 5.5

var touch_index := -1
# -1 full left, 1 full right
var value := 0.0:
	set(to):
		var clamped := clampf(to, -1.0, 1.0)
		if clamped != value:
			value = clamped
			if _gauge:
				_gauge.queue_redraw()

var _dir := 0.0
var _speed := 0.0
var _left := PadButton.pedal(BUTTON_SIZE)
var _right := PadButton.pedal(BUTTON_SIZE)
var _left_mark := ArrowMark.new(Vector2.LEFT)
var _right_mark := ArrowMark.new(Vector2.RIGHT)
var _gauge := Gauge.new()


class ArrowMark extends Control:
	var dir := Vector2.LEFT
	var color := Color.WHITE:
		set(v):
			if color != v:
				color = v
				queue_redraw()

	func _init(way: Vector2) -> void:
		dir = way
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var mid := size * 0.5
		var tip := mid + dir * 24.0
		var back := mid - dir * 18.0
		var side := Vector2(-dir.y, dir.x) * 26.0
		draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), color)


class Gauge extends Control:
	var owner_lever: SlideLever
	var accent := Color("f2b632")

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		var r := size.y * 0.5
		# recessed rounded track
		draw_rect(Rect2(r, 0, size.x - r * 2.0, size.y), Color("14161c"))
		draw_circle(Vector2(r, r), r, Color("14161c"), true, -1.0, true)
		draw_circle(Vector2(size.x - r, r), r, Color("14161c"), true, -1.0, true)
		# center tick
		var cx := size.x * 0.5
		draw_rect(Rect2(cx - 1.5, 2.0, 3.0, size.y - 4.0), Color("464a56"))
		# position marker pill
		var val := owner_lever.value if owner_lever else 0.0
		var pad := 16.0
		var x := lerpf(pad, size.x - pad, (val + 1.0) * 0.5)
		draw_rect(Rect2(x - 10.0, 3.0, 20.0, size.y - 6.0), accent)
		draw_circle(Vector2(x - 10.0, r), (size.y - 6.0) * 0.5, accent, true, -1.0, true)
		draw_circle(Vector2(x + 10.0, r), (size.y - 6.0) * 0.5, accent, true, -1.0, true)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = RAIL
	_gauge.owner_lever = self
	_gauge.position = Vector2(6.0, 0.0)
	_gauge.size = Vector2(size.x - 12.0, GAUGE_HEIGHT)
	add_child(_gauge)
	_left.position = Vector2(0.0, BUTTON_Y)
	_right.position = Vector2(BUTTON_SIZE.x + BUTTON_GAP, BUTTON_Y)
	_left.add_child(_left_mark)
	_right.add_child(_right_mark)
	add_child(_left)
	add_child(_right)
	value = 0.0


func _process(delta: float) -> void:
	var key_dir := ControlPad.axis(KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT) if touch_index < 0 else 0.0
	var active := _dir if touch_index >= 0 else key_dir
	_left.hold(PadButton.KEYBOARD, active < 0.0)
	_right.hold(PadButton.KEYBOARD, active > 0.0)
	_speed = minf(maxf(_speed, START_SPEED) + delta * ACCEL, MAX_SPEED) if active != 0.0 else 0.0
	if active != 0.0:
		value += active * _speed * delta


func paint(shell: Color, grip: Color) -> void:
	_left.paint(grip, shell)
	_right.paint(grip, shell)
	var ink := PadButton.ink_on(grip)
	_left_mark.color = ink
	_right_mark.color = ink
	_gauge.queue_redraw()


# x is measured in local coordinates of this control
func press(index: int, x: float) -> void:
	touch_index = index
	var next_dir := -1.0 if x < size.x * 0.5 else 1.0
	_dir = next_dir
	_speed = START_SPEED
	value += next_dir * TAP_STEP


func drag(x: float) -> void:
	var next_dir := -1.0 if x < size.x * 0.5 else 1.0
	if next_dir != _dir:
		_dir = next_dir
		_speed = START_SPEED


func release() -> void:
	touch_index = -1
	_dir = 0.0
	_speed = 0.0
	_left.release()
	_right.release()
