class_name JackPad
extends ControlPad

# a switchboard: two rows of four holes and cords to put into them. a cord is drawn from one hole
# to another, or both are tapped one after the other. a tap on a cord pulls it out

signal joined(from: int, to: int)
signal pulled(jack: int)

enum Lamp { OFF, RINGING, URGENT, TALKING, DONE }

const COUNT := 8
const COLUMNS := 4
const GAP := Vector2(140, 120)
const AREA := Vector2(134, 114)
# how far from a hole a thumb still means it
const NEAR := 96.0
const COLORS: Array[Color] = [Color("dc4a38"), Color("3f86d8"), Color("f0bc34"), Color("46ab5c")]
const KEYS := [KEY_1, KEY_2, KEY_3, KEY_4, KEY_Q, KEY_W, KEY_E, KEY_R]
const LIGHTS := {
	Lamp.OFF: Color.BLACK, Lamp.RINGING: Color("ffc83c"), Lamp.URGENT: Color("ff5a38"), Lamp.TALKING: Color("6cf06a"), Lamp.DONE: Color("ff5a38"),
}

const JackShader := preload("res://shaders/jack.gdshader")

# the cord that would be taken next, -1 if all are in use
var next_cord := 0
# the hole a cord was started at, -1 is none
var chosen := -1

var _jacks: Array[ColorRect] = []
var _cords: Array[int] = []
var _lamps: Array[Lamp] = []
var _finger := -1
var _at := Vector2.ZERO
var _was_chosen := false
var _wires := Wires.new()
var _time := 0.0
var _were_down: Array[bool] = []


class Wires extends Control:
	var pad: JackPad

	func _draw() -> void:
		for cord in COLORS.size():
			var ends: Array[Vector2] = []
			for i in COUNT:
				if pad._cords[i] == cord:
					ends.append(pad.middle(i))
			if ends.size() == 2:
				_wire(ends[0], ends[1], COLORS[cord])
		if pad.chosen < 0:
			return
		var color := COLORS[pad.next_cord] if pad.next_cord >= 0 else Color("8a8f96")
		if pad._finger >= 0 and pad._at.distance_to(pad.middle(pad.chosen)) > 30.0:
			var over := pad.nearest(pad._at)
			_wire(pad.middle(pad.chosen), pad._at if over < 0 or over == pad.chosen else pad.middle(over), color)
		else:
			_plug(pad.middle(pad.chosen), color)

	func _wire(from: Vector2, to: Vector2, color: Color) -> void:
		var points := PackedVector2Array()
		var sag := Vector2(0, 26.0 + from.distance_to(to) * 0.1)
		for i in 17:
			var t := i / 16.0
			points.append(from.lerp(to, t) + sag * 4.0 * t * (1.0 - t))
		draw_polyline(_moved(points, Vector2(3, 8)), Color(0, 0, 0, 0.32), 15.0, true)
		draw_polyline(points, color.darkened(0.5), 16.0, true)
		draw_polyline(points, color, 11.0, true)
		draw_polyline(_moved(points, Vector2(-1.5, -2.5)), color.lightened(0.5), 3.0, true)
		_plug(from, color)
		_plug(to, color)

	func _plug(at: Vector2, color: Color) -> void:
		draw_circle(at + Vector2(3, 7), 27.0, Color(0, 0, 0, 0.35), true, -1.0, true)
		draw_circle(at, 26.0, color.darkened(0.45), true, -1.0, true)
		draw_circle(at + Vector2(-0.7, -1.4), 22.5, color, true, -1.0, true)
		draw_circle(at, 13.0, color.darkened(0.22), true, -1.0, true)
		draw_circle(at + Vector2(-8, -12), 4.0, color.lightened(0.65), true, -1.0, true)

	func _moved(points: PackedVector2Array, by: Vector2) -> PackedVector2Array:
		return Transform2D(0.0, by) * points


func _init() -> void:
	super()
	takes_corner = true
	takes_right_corner = true
	for i in COUNT:
		var jack := ColorRect.new()
		jack.size = AREA
		jack.pivot_offset = AREA * 0.5
		jack.mouse_filter = Control.MOUSE_FILTER_IGNORE
		jack.material = MaterialFactory.shader(JackShader, {&"size": AREA})
		add_child(jack)
		_jacks.append(jack)
		parts.append(jack)
		_cords.append(-1)
		_lamps.append(Lamp.OFF)
		_were_down.append(false)
	_wires.pad = self
	_wires.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_wires)
	_wires.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(_arrange)


func _process(delta: float) -> void:
	_time += delta
	for i in COUNT:
		var is_down := Input.is_physical_key_pressed(KEYS[i])
		if is_down and not _were_down[i]:
			_choose(i)
		_were_down[i] = is_down
		var glow := 0.0
		match _lamps[i]:
			Lamp.RINGING:
				glow = 1.0 if fmod(_time, 0.7) < 0.45 else 0.35
			Lamp.URGENT, Lamp.DONE:
				glow = 1.0 if fmod(_time, 0.36) < 0.2 else 0.3
			Lamp.TALKING:
				glow = 1.0
		_tint(i, &"glow", glow)


func paint(skin: Dictionary) -> void:
	for i in COUNT:
		_tint(i, &"plate", skin.left if i % COLUMNS < 2 else skin.right)


func reset() -> void:
	_finger = -1
	_mark(-1)


# what is in a hole, and how it is lit
func show_jack(jack: int, cord: int, lamp: Lamp) -> void:
	if _lamps[jack] != lamp:
		_lamps[jack] = lamp
		_tint(jack, &"lamp", LIGHTS[lamp])
	if _cords[jack] != cord:
		_cords[jack] = cord
		if cord >= 0 and chosen == jack:
			_mark(-1)
		_wires.queue_redraw()


func middle(jack: int) -> Vector2:
	var col := jack % COLUMNS
	var anchor := left_x(0.5) if col < 2 else right_x(0.5)
	return Vector2(anchor + (col - (COLUMNS - 1) * 0.5) * GAP.x, size.y - 12.0 - AREA.y * 0.5 - (1 - jack / COLUMNS) * GAP.y)


# -1 if it is too far from all of them
func nearest(at: Vector2) -> int:
	var best := -1
	for i in COUNT:
		var far := at.distance_to(middle(i))
		if far < NEAR and (best < 0 or far < at.distance_to(middle(best))):
			best = i
	return best


func press(index: int, at: Vector2) -> void:
	var jack := nearest(at)
	if jack < 0:
		return
	if _finger >= 0:
		# a second thumb may point out the other end
		if jack != chosen:
			_choose(jack)
		return
	_was_chosen = chosen == jack
	if _was_chosen or not _choose(jack):
		_finger = index
		_at = at


func drag(index: int, at: Vector2) -> void:
	if index == _finger:
		_at = at
		_wires.queue_redraw()


func lift(index: int) -> void:
	if index != _finger:
		return
	_finger = -1
	if chosen < 0:
		return
	var jack := nearest(_at)
	if jack == chosen:
		if _was_chosen:
			_mark(-1)
	elif jack >= 0 and _cords[jack] < 0:
		_choose(jack)
	else:
		_mark(-1)
	_wires.queue_redraw()


# true if that was all, false if a cord starts here
func _choose(jack: int) -> bool:
	if _cords[jack] >= 0:
		pulled.emit(jack)
		return true
	if chosen >= 0 and chosen != jack:
		var from := chosen
		_mark(-1)
		joined.emit(from, jack)
		return true
	_mark(jack)
	return false


func _mark(jack: int) -> void:
	if chosen >= 0:
		_tint(chosen, &"chosen", 0.0)
	chosen = jack
	if chosen >= 0:
		_tint(chosen, &"chosen", 1.0)
	_wires.queue_redraw()


func _tint(jack: int, key: StringName, value: Variant) -> void:
	(_jacks[jack].material as ShaderMaterial).set_shader_parameter(key, value)


func _arrange() -> void:
	for i in COUNT:
		_jacks[i].position = middle(i) - AREA * 0.5
	_wires.queue_redraw()
