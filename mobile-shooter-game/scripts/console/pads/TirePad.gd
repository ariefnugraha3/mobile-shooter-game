class_name TirePad
extends ControlPad

# roadside tire repair deck: WRENCH (bolts), PATCH (timing press), PUMP (hold PSI)
# with backlit active button halos, spotlight dimming on inactive buttons, bouncing
# directional chevrons, live action badges (TAP/HOLD/RELEASE/NOW), and stage LEDs

enum Light { OFF, ACTIVE, DONE }
enum Cue { NONE, PRESS, TIMING_WAIT, TIMING_NOW, HOLD, RELEASE, WAIT_COOLDOWN, SIMON_WATCH, SIMON_INPUT }

const ROUND_RADIUS := 62.0
const PEDAL_SIZE := Vector2(158.0, 128.0)
const WRONG_FLASH_TIME := 0.30

const COL_AMBER := Color("ffb830")
const COL_AMBER_HI := Color("ffe680")
const COL_GREEN := Color("5fd968")
const COL_GREEN_HI := Color("a8ffae")
const COL_RED := Color("ff4c3b")
const COL_SIMON: Array[Color] = [Color("ff5244"), Color("5fd968"), Color("4aa8e0")]

var wrench := PadButton.round_button("", ROUND_RADIUS)
var patch := PadButton.pedal(PEDAL_SIZE)
var pump := PadButton.round_button("", ROUND_RADIUS)

var _marks: Array[ToolMark] = []
var _halo := HaloLayer.new()
var _lamps := Lamps.new()
var _badges: Array[Label] = []
var _lights: Array[Light] = [Light.OFF, Light.OFF, Light.OFF]
var _cue := Cue.NONE
var _guide_cols: Array[int] = []
var _guide_tag := ""
var _simon_colors := false
var _wrong_col := -1
var _wrong_left := 0.0
var _pulse := 0.0
var _redraw_acc := 0.0
var _skin: Dictionary = {}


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


# glowing ring backlight rendered directly behind the physical buttons (zero per-frame allocs)
class HaloLayer extends Control:
	var owner_pad: TirePad
	var _box := StyleBoxFlat.new()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		if owner_pad == null:
			return
		var pulse := 0.5 + 0.5 * sin(owner_pad._pulse * 9.5)
		var btns: Array[PadButton] = [owner_pad.wrench, owner_pad.patch, owner_pad.pump]
		for i in 3:
			var is_wrong := owner_pad._wrong_left > 0.0 and owner_pad._wrong_col == i
			var is_target := i in owner_pad._guide_cols
			if not is_target and not is_wrong:
				continue
			var col := COL_RED if is_wrong else owner_pad._cue_color(i, pulse)
			var strength := (owner_pad._wrong_left / WRONG_FLASH_TIME) if is_wrong else (0.72 + 0.28 * pulse)
			var btn := btns[i]
			if i == 1:
				var rect := btn.get_rect()
				for k in 3:
					var pad_px := 12.0 if k == 0 else (7.0 if k == 1 else 3.5)
					var alpha := 0.20 if k == 0 else (0.44 if k == 1 else 0.92)
					_box.bg_color = Color(col, alpha * strength)
					_box.set_corner_radius_all(int(22.0 + pad_px))
					draw_style_box(_box, rect.grow(pad_px))
			else:
				var c := btn.get_rect().get_center()
				var well_r := ROUND_RADIUS + 7.0
				draw_circle(c, well_r + 12.0 + pulse * 3.0, Color(col, 0.22 * strength), true, -1.0, false)
				draw_circle(c, well_r + 7.0 + pulse * 1.5, Color(col, 0.48 * strength), true, -1.0, false)
				draw_arc(c, well_r + 3.0, 0.0, TAU, 24, Color(col, 0.95 * strength), 5.0, true)


# foreground LED strip, action pill backing, and bouncing pointer chevron above each button
class Lamps extends Control:
	var owner_pad: TirePad
	var _pill_bg := StyleBoxFlat.new()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_pill_bg.bg_color = Color(0.08, 0.09, 0.12, 0.94)
		_pill_bg.set_border_width_all(2)
		_pill_bg.set_corner_radius_all(7)

	func _draw() -> void:
		if owner_pad == null:
			return
		var pulse := 0.5 + 0.5 * sin(owner_pad._pulse * 9.5)
		var bounce := sin(owner_pad._pulse * 11.0) * 3.5
		for i in 3:
			var center := owner_pad.lamp_at(i)
			var state := owner_pad._lights[i]
			var is_target := i in owner_pad._guide_cols
			var is_wrong := owner_pad._wrong_left > 0.0 and owner_pad._wrong_col == i
			var show_pill := is_target and owner_pad._guide_tag != ""

			if show_pill:
				var col := owner_pad._cue_color(i, pulse)
				var is_release := owner_pad._cue == Cue.RELEASE
				var pill_w := clampf(float(owner_pad._guide_tag.length()) * 11.5 + 22.0, 68.0, 128.0)
				var pill_h := 22.0
				var pill_rect := Rect2(center.x - pill_w * 0.5, center.y - pill_h * 0.5, pill_w, pill_h)
				_pill_bg.border_color = col
				draw_style_box(_pill_bg, pill_rect)

				# bouncing directional pointer chevron between the pill and the button rim
				var tip_y := pill_rect.end.y + 11.0 + (-absf(bounce) if is_release else absf(bounce))
				var base_y := tip_y - 9.0 if not is_release else tip_y + 9.0
				var tri := PackedVector2Array([
					Vector2(center.x, tip_y),
					Vector2(center.x - 10.0, base_y),
					Vector2(center.x + 10.0, base_y),
				])
				var outline := PackedVector2Array([
					Vector2(center.x, tip_y + (2.5 if not is_release else -2.5)),
					Vector2(center.x - 13.0, base_y + (-1.5 if not is_release else 1.5)),
					Vector2(center.x + 13.0, base_y + (-1.5 if not is_release else 1.5)),
				])
				draw_colored_polygon(outline, Color(0.07, 0.08, 0.10, 0.92))
				draw_colored_polygon(tri, col)
			else:
				var color := Color("25282c")
				var glow := 0.0
				if is_wrong:
					color = COL_RED
					glow = 0.45 * (owner_pad._wrong_left / WRONG_FLASH_TIME)
				elif state == Light.ACTIVE:
					color = owner_pad._cue_color(i, pulse)
					glow = 0.36 * (0.72 + 0.28 * pulse)
				elif state == Light.DONE:
					color = COL_GREEN
					glow = 0.24
				if glow > 0.0:
					draw_circle(center, 14.0, Color(color, glow), true, -1.0, true)
				draw_circle(center, 9.0, Color(0.08, 0.09, 0.11, 0.92), true, -1.0, true)
				draw_circle(center, 6.0, color, true, -1.0, true)
				if state == Light.DONE:
					# tiny bright specular pip inside completed green LED
					draw_circle(center + Vector2(-1.5, -1.5), 1.8, Color(0.95, 1.0, 0.95, 0.9), true, -1.0, true)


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
	_halo.owner_pad = self
	add_child(_halo)
	parts = [wrench, patch, pump]
	for part in parts:
		add_child(part)
	_lamps.owner_pad = self
	add_child(_lamps)
	for i in 3:
		var lbl := ControlPad.print_label("", 13)
		lbl.size = Vector2(128.0, 22.0)
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.visible = false
		_lamps.add_child(lbl)
		_badges.append(lbl)
	resized.connect(_arrange)


func _process(delta: float) -> void:
	var dirty := false
	if _wrong_left > 0.0:
		_wrong_left = maxf(_wrong_left - delta, 0.0)
		dirty = true
	if Light.ACTIVE in _lights or not _guide_cols.is_empty():
		_pulse += delta
		_redraw_acc += delta
		if _redraw_acc >= 0.05:
			_redraw_acc = 0.0
			dirty = true
	if dirty:
		_halo.queue_redraw()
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
	if stage_index < 0:
		clear_guide()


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
		_sync_button_focus()
		_halo.queue_redraw()
		_lamps.queue_redraw()


func set_guide(cue: Cue, cols: Array[int], tag: String, simon_colors := false) -> void:
	var same := _cue == cue and _guide_cols == cols and _guide_tag == tag and _simon_colors == simon_colors
	if same:
		return
	_cue = cue
	_guide_cols = cols.duplicate()
	_guide_tag = tag
	_simon_colors = simon_colors
	_sync_button_focus()
	_sync_badges()
	_halo.queue_redraw()
	_lamps.queue_redraw()


func clear_guide() -> void:
	_wrong_col = -1
	_wrong_left = 0.0
	set_guide(Cue.NONE, [], "", false)


func flash_wrong(column: int) -> void:
	if column < 0 or column > 2:
		return
	_wrong_col = column
	_wrong_left = WRONG_FLASH_TIME
	_halo.queue_redraw()
	_lamps.queue_redraw()


func lamp_at(column: int) -> Vector2:
	var btn: PadButton = [wrench, patch, pump][column]
	return Vector2(btn.position.x + btn.size.x * 0.5, minf(wrench.position.y, patch.position.y) - 16.0)


func paint(skin: Dictionary) -> void:
	_skin = skin
	wrench.paint(skin.move, skin.print_side)
	var mid_ink: Color = skin.print_mid if (skin.grip < 0.5 and size.x <= PHONE_WIDTH) else skin.print_side
	patch.paint(skin.fire, mid_ink)
	pump.paint(skin.fire, skin.print_side)
	_marks[0].color = PadButton.ink_on(skin.move)
	_marks[1].color = PadButton.ink_on(skin.fire)
	_marks[2].color = PadButton.ink_on(skin.fire)
	_halo.queue_redraw()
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


func _cue_color(col: int, pulse := 0.5) -> Color:
	if _simon_colors:
		var base := COL_SIMON[clampi(col, 0, 2)]
		return base.lightened(0.22 * pulse)
	match _cue:
		Cue.RELEASE, Cue.TIMING_NOW:
			return COL_GREEN.lerp(COL_GREEN_HI, pulse * 0.45)
		Cue.WAIT_COOLDOWN:
			return COL_RED
		_:
			return COL_AMBER.lerp(COL_AMBER_HI, pulse * 0.45)


func _sync_button_focus() -> void:
	var btns: Array[PadButton] = [wrench, patch, pump]
	var has_focus := not _guide_cols.is_empty() or _cue == Cue.WAIT_COOLDOWN
	for i in 3:
		if not has_focus:
			btns[i].modulate = Color.WHITE
		elif i in _guide_cols:
			btns[i].modulate = Color(1.06, 1.05, 1.02, 1.0)
		elif _lights[i] == Light.DONE:
			btns[i].modulate = Color(0.68, 0.78, 0.70, 0.94)
		else:
			btns[i].modulate = Color(0.54, 0.55, 0.60, 0.90)


func _sync_badges() -> void:
	for i in 3:
		var lbl := _badges[i]
		var active := i in _guide_cols and _guide_tag != ""
		lbl.visible = active
		if not active:
			continue
		lbl.text = _guide_tag
		lbl.add_theme_color_override("font_color", _cue_color(i, 0.8))
		var center := lamp_at(i)
		lbl.position = Vector2(center.x - lbl.size.x * 0.5, center.y - lbl.size.y * 0.5)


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
	var patch_x := size.x * 0.5
	if size.x > PHONE_WIDTH:
		# on wide tablets, group PATCH neatly beside PUMP in the right-hand thumb cluster
		var wide_t := clampf((size.x - PHONE_WIDTH) / 140.0, 0.0, 1.0)
		patch_x = lerpf(size.x * 0.5, right_x(0.54), wide_t)
	wrench.position = Vector2(left_x(0.18), mid_y) - wrench.size * 0.5
	patch.position = Vector2(patch_x, mid_y) - patch.size * 0.5
	pump.position = Vector2(right_x(0.82), mid_y) - pump.size * 0.5
	if not _skin.is_empty():
		var mid_ink: Color = _skin.print_mid if (_skin.grip < 0.5 and size.x <= PHONE_WIDTH) else _skin.print_side
		patch.paint(_skin.fire, mid_ink)
	_sync_badges()
	_halo.queue_redraw()
	_lamps.queue_redraw()
