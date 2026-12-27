class_name NotchLever
extends Control

# upright directional buttons with a vertical level bar alongside.
# stepped kind (notches > 0): UP and DOWN buttons click through levels and stay there.
# spring kind (notches == 0): one big HOLD button charges value 0..1 and springs back on release.

const SLOT := Vector2(128, 206)
const TRAVEL := 66.0
const BAR_WIDTH := 18.0
const BAR_GAP := 8.0
const BTN_GAP := 8.0
const SPRING_SPEED := 7.0
const EASE := 28.0
const REPEAT_DELAY := 0.14

var touch_index := -1
var gear := 1.0
# 0 for the spring hold-button kind
var notches := 0
var direct_hold := false
var hold_start := 0.05
var hold_speed := 0.90
# optional safe threshold (0..1) drawn as a white tick on spring meters (green below, red above)
var safe_limit := 0.0:
	set(v):
		if not is_equal_approx(safe_limit, v):
			safe_limit = clampf(v, 0.0, 1.0)
			if _meter:
				_meter.queue_redraw()
var notch: int:
	get:
		return roundi(value * notches) if notches > 0 else 0
	set(to):
		if notches > 0:
			value = clampf(float(to) / notches, 0.0, 1.0)
# 0 to 1
var value := 0.0

var _shown := 0.0
var _dir := 0
var _repeat_left := 0.0
var _key_dir := 0
var _key_hold := false
var _up_btn: PadButton
var _down_btn: PadButton
var _up_mark: ArrowMark
var _down_mark: ArrowMark
var _meter := Meter.new()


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
		var tip := mid + dir * 20.0
		var back := mid - dir * 14.0
		var side := Vector2(-dir.y, dir.x) * 24.0
		draw_colored_polygon(PackedVector2Array([tip, back + side, back - side]), color)


class Meter extends Control:
	var owner_lever: NotchLever

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := size.x * 0.5
		# recessed rounded vertical track
		draw_rect(Rect2(0.0, r, size.x, size.y - r * 2.0), Color("14161c"))
		draw_circle(Vector2(r, r), r, Color("14161c"), true, -1.0, true)
		draw_circle(Vector2(r, size.y - r), r, Color("14161c"), true, -1.0, true)
		if owner_lever == null:
			return
		var ratio := clampf(owner_lever._shown, 0.0, 1.0)
		var inner_h := size.y - 8.0
		var fill_h := inner_h * ratio
		if fill_h > 1.0:
			var tone := Color("f2b632")
			if owner_lever.notches == 0:
				if owner_lever.safe_limit > 0.0:
					if ratio > owner_lever.safe_limit * 1.05:
						tone = Color("ff4d36")
					elif ratio > owner_lever.safe_limit * 0.85:
						tone = Color("f2b632")
					else:
						tone = Color("5cd666")
				else:
					tone = Color("f2b632").lerp(Color("ff5238"), smoothstep(0.45, 0.95, ratio))
			var y := 4.0 + inner_h - fill_h if owner_lever.notches > 0 else 4.0
			draw_rect(Rect2(3.0, y, size.x - 6.0, fill_h), tone)
		if owner_lever.notches == 0 and owner_lever.safe_limit > 0.0:
			var sy := 4.0 + inner_h * owner_lever.safe_limit
			draw_rect(Rect2(1.0, sy - 1.5, size.x - 2.0, 3.0), Color("efe6ce"))
		if owner_lever.notches > 0:
			for i in range(1, owner_lever.notches):
				var ty := 4.0 + inner_h * (1.0 - float(i) / owner_lever.notches)
				var is_mid := owner_lever.notches % 2 == 0 and i == owner_lever.notches / 2
				draw_rect(Rect2(2.0, ty - (1.5 if is_mid else 1.0), size.x - 4.0, 3.0 if is_mid else 2.0),
						Color("efe6ce") if is_mid else Color("2b2e38"))


func _init(notch_count: int, total_width := 148.0) -> void:
	notches = notch_count
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(total_width, SLOT.y)
	_meter.owner_lever = self
	_meter.position = Vector2(0.0, 4.0)
	_meter.size = Vector2(BAR_WIDTH, size.y - 8.0)
	add_child(_meter)

	var btn_x := BAR_WIDTH + BAR_GAP
	var btn_w := size.x - btn_x
	if notches > 0:
		var btn_h := (size.y - 6.0 - BTN_GAP) * 0.5
		_up_btn = PadButton.pedal(Vector2(btn_w, btn_h))
		_up_btn.position = Vector2(btn_x, 3.0)
		_up_mark = ArrowMark.new(Vector2.UP)
		_up_btn.add_child(_up_mark)
		add_child(_up_btn)

		_down_btn = PadButton.pedal(Vector2(btn_w, btn_h))
		_down_btn.position = Vector2(btn_x, 3.0 + btn_h + BTN_GAP)
		_down_mark = ArrowMark.new(Vector2.DOWN)
		_down_btn.add_child(_down_mark)
		add_child(_down_btn)
	else:
		_down_btn = PadButton.pedal(Vector2(btn_w, size.y - 6.0))
		_down_btn.position = Vector2(btn_x, 3.0)
		_down_mark = ArrowMark.new(Vector2.DOWN)
		_down_btn.add_child(_down_mark)
		add_child(_down_btn)


func _process(delta: float) -> void:
	if notches > 0:
		if not direct_hold and touch_index >= 0 and _dir != 0:
			_repeat_left -= delta
			if _repeat_left <= 0.0:
				notch += _dir
				_repeat_left = _repeat_rate()
		_up_btn.hold(PadButton.KEYBOARD, (touch_index >= 0 and _dir > 0) or _key_dir > 0)
		_down_btn.hold(PadButton.KEYBOARD, (touch_index >= 0 and _dir < 0) or _key_dir < 0)
	else:
		if touch_index >= 0:
			value = clampf(maxf(value, hold_start) + delta * hold_speed, 0.0, 1.0)
		elif not _key_hold:
			value = move_toward(value, 0.0, delta * SPRING_SPEED)
		_down_btn.hold(PadButton.KEYBOARD, touch_index >= 0 or _key_hold)
	var target := float(notch) / notches if notches > 0 else value
	if _shown != target:
		if direct_hold:
			_shown = target
		else:
			_shown = lerpf(_shown, target, 1.0 - exp(-delta * EASE))
			if absf(_shown - target) < 0.002:
				_shown = target
		_meter.queue_redraw()


func active_dir() -> int:
	return _dir if touch_index >= 0 else _key_dir


func snap_notch(to: int) -> void:
	if notches <= 0:
		return
	var next_val := clampf(float(to) / notches, 0.0, 1.0)
	var changed := not is_equal_approx(value, next_val) or not is_equal_approx(_shown, next_val)
	value = next_val
	_shown = next_val
	if changed:
		_meter.queue_redraw()


func set_key_state(dir: int, held := false) -> void:
	_key_dir = dir
	_key_hold = held


func paint(shell: Color, grip: Color) -> void:
	var ink := PadButton.ink_on(grip)
	if _up_btn:
		_up_btn.paint(grip, shell)
		_up_mark.color = ink
	_down_btn.paint(grip, shell)
	_down_mark.color = ink
	_meter.queue_redraw()


# y is measured in local coordinates of this control
func press(index: int, y: float) -> void:
	touch_index = index
	if notches > 0:
		_dir = 1 if y < size.y * 0.5 else -1
		if not direct_hold:
			notch += _dir
			_repeat_left = REPEAT_DELAY
	else:
		value = maxf(value, hold_start)


func drag(y: float) -> void:
	if notches <= 0:
		return
	var next := 1 if y < size.y * 0.5 else -1
	if next != _dir:
		_dir = next
		if not direct_hold:
			notch += _dir
			_repeat_left = REPEAT_DELAY


func release() -> void:
	touch_index = -1
	_dir = 0
	_repeat_left = 0.0
	if _up_btn:
		_up_btn.release()
	_down_btn.release()
	if notches > 0:
		value = float(notch) / notches


func _repeat_rate() -> float:
	return 0.085 if notches >= 8 else 0.13
