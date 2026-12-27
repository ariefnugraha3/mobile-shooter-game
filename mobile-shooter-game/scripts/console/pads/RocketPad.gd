class_name RocketPad
extends ControlPad

# the instruments of a rocket: five controls of five kinds side by side. a touch anywhere in a
# column works the control in it, a lamp above tells how its gauge is doing

signal pulled

enum Light { OFF, GOOD, SOSO, BAD, COMING }

const COLUMNS := 5
const NOTCHES := 10
const NAMES := ["THRUST", "HEAT", "TILT", "AIR", "STEAM"]
const SIZES := [1.0, 0.61, 0.8, 0.96, 0.98]
const LIGHTS := {
	Light.OFF: Color("25282c"), Light.GOOD: Color("6cf06a"), Light.SOSO: Color("ffc83c"), Light.BAD: Color("ff4a30"), Light.COMING: Color("ff4a30"),
}
const NAME_Y := 58.0
const MIDDLE_Y := 180.0
const USUAL_HEIGHT := 290.0

var lever := NotchLever.new(NOTCHES, 124.0)
var dial := DialKnob.new()
var toggle := FlipSwitch.new()
var pump := PadButton.round_button("", 54.0)
var cord := PullCord.new()

var _names: Array[Label] = []
var _lights: Array[Light] = []
var _lamps := Lamps.new()
var _were_down := {}
var _was_pulled := false
var _blink_on := false
# how much further down everything sits on a tall deck
var _drop := 0.0


class Lamps extends Control:
	var pad: RocketPad

	func _draw() -> void:
		var is_on := pad._blink_on
		for i in COLUMNS:
			var light := pad._lights[i]
			var is_blinking := light == Light.BAD or light == Light.COMING
			var color: Color = LIGHTS[light] if is_on or not is_blinking else LIGHTS[Light.OFF]
			var at := pad.lamp_at(i)
			if color != LIGHTS[Light.OFF]:
				draw_circle(at, 17.0, Color(color, 0.3), true, -1.0, true)
			draw_circle(at, 11.0, Color("101116"), true, -1.0, true)
			draw_circle(at, 8.5, color, true, -1.0, true)
			draw_circle(at + Vector2(-2.6, -3.0), 2.4, color.lightened(0.6), true, -1.0, true)


func _init() -> void:
	super()
	takes_corner = true
	pump.keys = [KEY_SPACE]
	var controls: Array[Control] = [lever, dial, toggle, pump, cord]
	for i in COLUMNS:
		# parts are scaled when cartridges change, so what is inside keeps a scale of its own
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.size = controls[i].size * SIZES[i]
		holder.pivot_offset = holder.size * 0.5
		controls[i].pivot_offset = Vector2.ZERO
		controls[i].scale = Vector2.ONE * SIZES[i]
		holder.add_child(controls[i])
		add_child(holder)
		parts.append(holder)
		var label := ControlPad.print_label(NAMES[i], 16)
		label.size.x = 130.0
		add_child(label)
		_names.append(label)
		_lights.append(Light.OFF)
	_lamps.pad = self
	_lamps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lamps)
	resized.connect(_arrange)


func _process(_delta: float) -> void:
	var up := Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)
	var down := Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)
	lever.notch += int(_is_new(KEY_W) or _is_new(KEY_UP)) - int(_is_new(KEY_S) or _is_new(KEY_DOWN))
	lever.set_key_state(int(up) - int(down))
	if _is_new(KEY_F):
		toggle.flip()
	if cord.is_pulled and not _was_pulled:
		pulled.emit()
	_was_pulled = cord.is_pulled
	var has_blink := false
	for light in _lights:
		if light >= Light.BAD:
			has_blink = true
			break
	if has_blink:
		var next_blink := fmod(Time.get_ticks_msec() * 0.001, 0.3) < 0.17
		if next_blink != _blink_on:
			_blink_on = next_blink
			_lamps.queue_redraw()


func paint(skin: Dictionary) -> void:
	var accent: Color = skin.fire if skin.fire.get_luminance() > 0.24 else skin.right
	lever.paint(skin.left, skin.move)
	dial.paint(skin.left, skin.move, skin.print_side)
	toggle.paint(skin.mid, accent)
	pump.paint(accent if accent != skin.right else Color("f2b632"), skin.print_side)
	cord.paint(skin.fire)
	for label in _names:
		label.add_theme_color_override("font_color", skin.print_side)


func reset() -> void:
	lever.release()
	dial.release()
	dial.take()
	pump.release()
	cord.release()


func show_light(column: int, light: Light) -> void:
	if _lights[column] != light:
		_lights[column] = light
		_lamps.queue_redraw()


func lamp_at(column: int) -> Vector2:
	return Vector2(middle(column) - _names[column].get_minimum_size().x * 0.5 - 8.0, NAME_Y + _drop)


func middle(column: int) -> float:
	return size.x * (column + 0.5) / COLUMNS


func press(index: int, at: Vector2) -> void:
	var column := clampi(int(at.x / size.x * COLUMNS), 0, COLUMNS - 1)
	match column:
		0:
			if lever.touch_index < 0:
				lever.press(index, (at.y - parts[0].position.y) / SIZES[0])
		1:
			if dial.touch_index < 0:
				dial.press(index, _on_dial(at))
		2:
			toggle.flip()
		3:
			pump.hold(index, true)
		4:
			if cord.touch_index < 0:
				cord.press(index, at.y)


func drag(index: int, at: Vector2) -> void:
	if lever.touch_index == index:
		lever.drag((at.y - parts[0].position.y) / SIZES[0])
	elif dial.touch_index == index:
		dial.drag(_on_dial(at))
	elif cord.touch_index == index:
		cord.drag(at.y)


func lift(index: int) -> void:
	pump.hold(index, false)
	for control: Control in [lever, dial, cord]:
		if control.touch_index == index:
			control.release()


func _on_dial(at: Vector2) -> Vector2:
	return (at - parts[1].position) / SIZES[1]


func _is_new(key: Key) -> bool:
	var is_down := Input.is_physical_key_pressed(key)
	var was_down: bool = _were_down.get(key, false)
	_were_down[key] = is_down
	return is_down and not was_down


func _arrange() -> void:
	_drop = maxf(size.y - USUAL_HEIGHT, 0.0) * 0.4
	for i in COLUMNS:
		parts[i].position = Vector2(middle(i), MIDDLE_Y + _drop) - parts[i].size * 0.5
		_names[i].position = Vector2(middle(i) - 65.0 + 11.0, NAME_Y + _drop - _names[i].get_minimum_size().y * 0.5)
	# hangs from its name, there is room below to pull it
	parts[4].position.y = NAME_Y + _drop + 12.0
	_lamps.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lamps.queue_redraw()
