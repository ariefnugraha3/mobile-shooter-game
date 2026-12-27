class_name ControlPad
extends Control

# the controls on the deck. every cartridge brings the set that fits its game.
# touches are read directly because only the first finger is emulated as a mouse

signal corners_changed

const MOUSE := 1000
const PHONE_WIDTH := 702.0
const LEAVE_TIME := 0.16
const RISE_TIME := 0.16
const LOCK_TIME := 0.055
const MAX_STAGGER := 0.08
const RETRACT_DROP := 22.0
const SEAT_OVERSHOOT := -2.5
const RETRACT_SCALE := Vector2(0.78, 0.78)
const SEAT_SCALE := Vector2(1.035, 1.035)
const RETRACT_TINT := Color(0.52, 0.52, 0.56)

# SELECT and START reach into the deck, touches on them are theirs
var pills: Array[PillButton] = []
# what retracts into and rises out of the deck bay when cartridges change
var parts: Array[Control] = []
# the lower corners are needed for keys or controls, so the speaker holes there stay away
var takes_corner := false
var takes_right_corner := false

var _tween: Tween
var _part_tweens: Array[Tween] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _enter_tree() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func paint(_skin: Dictionary) -> void:
	pass


# lets go of everything
func reset() -> void:
	pass


# at is measured on the pad
func press(_index: int, _at: Vector2) -> void:
	pass


func drag(_index: int, _at: Vector2) -> void:
	pass


func lift(_index: int) -> void:
	pass


# lowers the whole module into the recessed bay while the shutter doors close over it
func leave() -> void:
	set_process_input(false)
	reset()
	_kill_tweens()
	_center_pivots()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "position:y", RETRACT_DROP, LEAVE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(self, "modulate", RETRACT_TINT, LEAVE_TIME * 0.85)
	var step := _stagger(0.025)
	for i in parts.size():
		var duration := maxf(LEAVE_TIME - i * step * 0.4, 0.08)
		_tween.tween_property(parts[i], "scale", RETRACT_SCALE, duration) \
				.set_delay(i * step).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


# parks a newly plugged-in pad deep inside the bay while the shutters are still closed
func prepare_enter() -> void:
	set_process_input(false)
	_kill_tweens()
	_center_pivots()
	position = Vector2(0.0, RETRACT_DROP)
	modulate = RETRACT_TINT
	for part in parts:
		part.scale = RETRACT_SCALE


# elevates the module out of the bay and snaps each control flush into place
func enter() -> void:
	_kill_tweens()
	_center_pivots()
	_tween = create_tween()
	_tween.tween_property(self, "position:y", SEAT_OVERSHOOT, RISE_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(self, "modulate", Color.WHITE, RISE_TIME * 0.8)
	_tween.tween_property(self, "position:y", 0.0, LOCK_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	var step := _stagger(0.03)
	for i in parts.size():
		var part := parts[i]
		part.scale = RETRACT_SCALE
		var pt := create_tween()
		if i > 0:
			pt.tween_interval(i * step)
		pt.tween_property(part, "scale", SEAT_SCALE, RISE_TIME * 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		pt.tween_property(part, "scale", Vector2.ONE, LOCK_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_part_tweens.append(pt)
	if not _part_tweens.is_empty() and _part_tweens[-1].is_running():
		await _part_tweens[-1].finished
	if _tween != null and _tween.is_running():
		await _tween.finished
	position = Vector2.ZERO
	modulate = Color.WHITE
	for part in parts:
		part.scale = Vector2.ONE
	set_process_input(true)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_touch(event.index, event.position, event.pressed and not event.canceled)
	elif event is InputEventScreenDrag:
		drag(event.index, event.position - global_position)
	elif event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_touch(MOUSE, event.position, event.pressed)
		elif event is InputEventMouseMotion:
			drag(MOUSE, event.position - global_position)


func _touch(index: int, at: Vector2, pressed: bool) -> void:
	if not pressed:
		lift(index)
	elif get_global_rect().has_point(at) and not pills.any(func(pill: PillButton) -> bool: return pill.covers(at)):
		press(index, at - global_position)


func _center_pivots() -> void:
	for part in parts:
		if part.has_method(&"retract_pivot"):
			part.pivot_offset = part.call(&"retract_pivot")
		elif part.size != Vector2.ZERO:
			part.pivot_offset = part.size * 0.5


func _stagger(preferred: float) -> float:
	return minf(preferred, MAX_STAGGER / maxf(parts.size() - 1, 1))


func _kill_tweens() -> void:
	if _tween:
		_tween.kill()
	for pt in _part_tweens:
		if pt:
			pt.kill()
	_part_tweens.clear()


# updates every localized printed label on the pad after a language switch
func relabel() -> void:
	for node in find_children("*", "Label", true, false):
		var label := node as Label
		if label.has_meta(&"pad_key"):
			label.text = Loc.pad_label(String(label.get_meta(&"pad_key")))


# prints on the shell next to a control
static func print_label(text: String, font_size := 17) -> Label:
	var label := Label.new()
	set_print_text(label, text)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", UiStyle.print_font(0.0, 2))
	label.add_theme_font_size_override("font_size", font_size)
	return label


static func set_print_text(label: Label, text: String) -> void:
	label.set_meta(&"pad_key", text)
	label.text = Loc.pad_label(text)


# horizontal anchors: proportional on narrow screens, hugging the outer edges on wide tablets
static func edge_left(width: float, fraction: float) -> float:
	return minf(width, PHONE_WIDTH) * fraction


static func edge_right(width: float, fraction: float) -> float:
	return width - minf(width, PHONE_WIDTH) * (1.0 - fraction)


func left_x(fraction: float) -> float:
	return edge_left(size.x, fraction)


func right_x(fraction: float) -> float:
	return edge_right(size.x, fraction)


static func axis(negative: Key, negative_alt: Key, positive: Key, positive_alt: Key) -> float:
	var result := 0.0
	if Input.is_physical_key_pressed(negative) or Input.is_physical_key_pressed(negative_alt):
		result -= 1.0
	if Input.is_physical_key_pressed(positive) or Input.is_physical_key_pressed(positive_alt):
		result += 1.0
	return result
