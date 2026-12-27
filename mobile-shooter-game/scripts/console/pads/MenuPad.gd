class_name MenuPad
extends ControlPad

# tactile menu controller shown whenever a minigame menu or modal is open:
# UP / DOWN rocker buttons on the left, OK and CANCEL / BATAL buttons on the right

signal stepped(dir: int)

const NAV_WIDTH := 142.0
const NAV_HEIGHT := 92.0
const NAV_GAP := 12.0
const ACTION_RADIUS := 56.0
const REPEAT_AFTER := 0.38
const REPEAT_EVERY := 0.14

var up := PadButton.pedal(Vector2(NAV_WIDTH, NAV_HEIGHT))
var down := PadButton.pedal(Vector2(NAV_WIDTH, NAV_HEIGHT))
var ok := PadButton.round_button("OK", ACTION_RADIUS, 28)
var cancel := PadButton.round_button("CANCEL", ACTION_RADIUS, 19)

var _up_mark := ArrowMark.new(Vector2.UP)
var _down_mark := ArrowMark.new(Vector2.DOWN)
var _nav_touch := -1
var _nav_dir := 0
var _held_time := 0.0


class ArrowMark extends Control:
	var dir := Vector2.UP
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
		var tip := mid + dir * 21.0
		var back := mid - dir * 15.0
		var side := Vector2(-dir.y, dir.x) * 26.0
		draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), color)


func _init() -> void:
	super()
	up.add_child(_up_mark)
	down.add_child(_down_mark)
	parts = [up, down, ok, cancel]
	for part: Control in parts:
		add_child(part)
	resized.connect(_arrange)


func _process(delta: float) -> void:
	if _nav_dir == 0:
		_held_time = 0.0
		return
	_held_time += delta
	if _held_time > REPEAT_AFTER:
		_held_time -= REPEAT_EVERY
		stepped.emit(_nav_dir)


func paint(skin: Dictionary) -> void:
	var nav_ink := PadButton.ink_on(skin.move)
	up.paint(skin.move, skin.left)
	down.paint(skin.move, skin.left)
	_up_mark.color = nav_ink
	_down_mark.color = nav_ink
	ok.paint(skin.fire, skin.print_side)
	cancel.paint(skin.fire, skin.print_side)


func reset() -> void:
	_nav_touch = -1
	_nav_dir = 0
	_held_time = 0.0
	up.release()
	down.release()
	ok.release()
	cancel.release()


func press(index: int, at: Vector2) -> void:
	if at.x < size.x * 0.5:
		if _nav_touch < 0:
			_nav_touch = index
			_set_nav_dir(-1 if at.y < _nav_mid_y() else 1)
	else:
		_nearest_action(at).hold(index, true)


func drag(index: int, at: Vector2) -> void:
	if index == _nav_touch:
		var next_dir := -1 if at.y < _nav_mid_y() else 1
		if next_dir != _nav_dir:
			_set_nav_dir(next_dir)


func lift(index: int) -> void:
	if index == _nav_touch:
		_nav_touch = -1
		_nav_dir = 0
		_held_time = 0.0
		up.hold(index, false)
		down.hold(index, false)
	ok.hold(index, false)
	cancel.hold(index, false)


func _set_nav_dir(dir: int) -> void:
	_nav_dir = dir
	_held_time = 0.0
	up.hold(_nav_touch, dir < 0)
	down.hold(_nav_touch, dir > 0)
	if dir != 0:
		stepped.emit(dir)


func _nav_mid_y() -> float:
	return (up.position.y + up.size.y + down.position.y) * 0.5


func _nearest_action(at: Vector2) -> PadButton:
	return ok if at.distance_to(ok.get_rect().get_center()) < at.distance_to(cancel.get_rect().get_center()) else cancel


func _arrange() -> void:
	var lx := left_x(0.25)
	var mid_y := size.y * 0.5 + 12.0
	var total_h := NAV_HEIGHT * 2.0 + NAV_GAP
	var top_y := mid_y - total_h * 0.5
	up.position = Vector2(lx - NAV_WIDTH * 0.5, top_y)
	down.position = Vector2(lx - NAV_WIDTH * 0.5, top_y + NAV_HEIGHT + NAV_GAP)

	var rx := right_x(0.75)
	var right_mid := Vector2(rx, mid_y)
	ok.position = right_mid + Vector2(64, -26) - ok.size * 0.5
	cancel.position = right_mid + Vector2(-64, 28) - cancel.size * 0.5
