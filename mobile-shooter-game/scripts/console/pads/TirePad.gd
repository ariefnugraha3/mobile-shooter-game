class_name TirePad
extends ControlPad

# roadside tire repair deck: WRENCH (bolts), PATCH (timing press), PUMP (hold PSI) with stage LEDs

enum Light { OFF, ACTIVE, DONE }

const ROUND_RADIUS := 62.0
const PEDAL_SIZE := Vector2(158.0, 128.0)

var wrench := PadButton.round_button("", ROUND_RADIUS)
var patch := PadButton.pedal(PEDAL_SIZE)
var pump := PadButton.round_button("", ROUND_RADIUS)

var _marks: Array[ToolMark] = []
var _lamps := Lamps.new()
var _lights: Array[Light] = [Light.OFF, Light.OFF, Light.OFF]
var _pulse := 0.0


# simple stamped tool symbols: 0 = cross wrench, 1 = rubber patch press, 2 = T-handle air pump
class ToolMark extends Control:
	var kind := 0
	var color := Color.WHITE:
		set(v):
			if color != v:
				color = v
				queue_redraw()

	func _init(which: int) -> void:
		kind = which
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var m := size * 0.5
		match kind:
			0:
				# lug cross-wrench
				draw_rect(Rect2(m + Vector2(-28, -6), Vector2(56, 12)), color)
				draw_rect(Rect2(m + Vector2(-6, -28), Vector2(12, 56)), color)
				draw_circle(m + Vector2(-28, 0), 9.0, color, true, -1.0, true)
				draw_circle(m + Vector2(28, 0), 9.0, color, true, -1.0, true)
				draw_circle(m + Vector2(0, -28), 9.0, color, true, -1.0, true)
				draw_circle(m + Vector2(0, 28), 9.0, color, true, -1.0, true)
				draw_circle(m, 7.0, color.darkened(0.35), true, -1.0, true)
			1:
				# vulcanizing patch press: target bar + diamond patch
				draw_rect(Rect2(m + Vector2(-36, -16), Vector2(72, 32)), color)
				draw_rect(Rect2(m + Vector2(-26, -8), Vector2(52, 16)), color.darkened(0.45))
				var tri := PackedVector2Array([
					m + Vector2(0, -28), m + Vector2(10, -14), m + Vector2(-10, -14),
				])
				draw_colored_polygon(tri, color)
				draw_rect(Rect2(m + Vector2(-6, -10), Vector2(12, 20)), color)
			2:
				# floor air pump: T-handle, shaft, cylinder base
				draw_rect(Rect2(m + Vector2(-24, -30), Vector2(48, 10)), color)
				draw_rect(Rect2(m + Vector2(-5, -22), Vector2(10, 20)), color)
				draw_rect(Rect2(m + Vector2(-13, -4), Vector2(26, 28)), color)
				draw_rect(Rect2(m + Vector2(-24, 22), Vector2(48, 9)), color)


class Lamps extends Control:
	var owner_pad: TirePad

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		if owner_pad == null:
			return
		var pulse := 0.72 + 0.28 * sin(owner_pad._pulse * 8.0)
		for i in 3:
			var center := owner_pad.lamp_at(i)
			var state := owner_pad._lights[i]
			var color := Color("25282c")
			var glow := 0.0
			if state == Light.ACTIVE:
				color = Color("ffb830").lerp(Color("ffe078"), pulse * 0.4)
				glow = 0.34 * pulse
			elif state == Light.DONE:
				color = Color("5fd968")
				glow = 0.22
			if glow > 0.0:
				draw_circle(center, 13.0, Color(color, glow), true, -1.0, true)
			draw_circle(center, 8.0, Color(0.08, 0.09, 0.11, 0.9), true, -1.0, true)
			draw_circle(center, 5.2, color, true, -1.0, true)


func _init() -> void:
	super()
	wrench.keys = [KEY_A, KEY_LEFT, KEY_J]
	patch.keys = [KEY_S, KEY_DOWN, KEY_SPACE, KEY_K]
	pump.keys = [KEY_D, KEY_RIGHT, KEY_L]
	wrench.set_caption("WRENCH")
	patch.set_caption("PATCH")
	pump.set_caption("PUMP")
	var btns: Array[PadButton] = [wrench, patch, pump]
	for i in btns.size():
		var mark := ToolMark.new(i)
		btns[i].add_child(mark)
		_marks.append(mark)
	_lamps.owner_pad = self
	add_child(_lamps)
	parts = [wrench, patch, pump]
	for part in parts:
		add_child(part)
	resized.connect(_arrange)


func _process(delta: float) -> void:
	if Light.ACTIVE in _lights:
		_pulse += delta
		_lamps.queue_redraw()


func set_stage(stage_index: int) -> void:
	var states: Array[int] = [0, 0, 0]
	if stage_index >= 0:
		for i in 3:
			if i < stage_index:
				states[i] = Light.DONE
			elif i == stage_index:
				states[i] = Light.ACTIVE
	set_lights(states)


func set_lights(states: Array) -> void:
	var changed := false
	for i in 3:
		var next: Light = Light.OFF
		if i < states.size():
			next = clampi(int(states[i]), 0, 2) as Light
		if _lights[i] != next:
			_lights[i] = next
			changed = true
	if changed:
		_lamps.queue_redraw()


func lamp_at(column: int) -> Vector2:
	var btn: PadButton = [wrench, patch, pump][column]
	return Vector2(btn.position.x + btn.size.x * 0.5, minf(wrench.position.y, patch.position.y) - 16.0)


func paint(skin: Dictionary) -> void:
	wrench.paint(skin.move, skin.print_side)
	patch.paint(skin.fire, skin.print_mid if skin.grip < 0.5 else skin.print_side)
	pump.paint(skin.fire, skin.print_side)
	_marks[0].color = PadButton.ink_on(skin.move)
	_marks[1].color = PadButton.ink_on(skin.fire)
	_marks[2].color = PadButton.ink_on(skin.fire)
	_lamps.queue_redraw()


func reset() -> void:
	wrench.release()
	patch.release()
	pump.release()


func press(index: int, at: Vector2) -> void:
	_nearest_button(at).hold(index, true)


func lift(index: int) -> void:
	wrench.hold(index, false)
	patch.hold(index, false)
	pump.hold(index, false)


func _nearest_button(at: Vector2) -> PadButton:
	var best: PadButton = wrench
	var best_d := INF
	for btn: PadButton in [wrench, patch, pump]:
		var d := at.distance_to(btn.get_rect().get_center())
		if d < best_d:
			best_d = d
			best = btn
	return best


func _arrange() -> void:
	var mid_y := size.y * 0.5 + 18.0
	wrench.position = Vector2(left_x(0.18), mid_y) - wrench.size * 0.5
	patch.position = Vector2(size.x * 0.5, mid_y) - patch.size * 0.5
	pump.position = Vector2(right_x(0.82), mid_y) - pump.size * 0.5
	_lamps.queue_redraw()
