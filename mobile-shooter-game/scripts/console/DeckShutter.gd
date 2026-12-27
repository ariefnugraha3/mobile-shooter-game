class_name DeckShutter
extends Control

# twin moulded-plastic mechanical shutter doors that close over the control bay during a
# cartridge swap, hide the swap and shader warm-up, then slide open for the new pad

signal opened

enum Led { OFF, BUSY, READY }

const OVERHANG := 8.0
const CLOSE_TIME := 0.17
const IMPACT_TIME := 0.05
const SHIFT_TIME := 0.11
const UNLATCH_TIME := 0.03
const OPEN_TIME := 0.19
const TRACK_HEIGHT := 5.0
const SHADOW_WIDTH := 18.0

const ShutterShader := preload("res://shaders/shutter.gdshader")

# 0.0 = locked closed, 1.0 = fully retracted into the shell sides
var openness := 1.0
var is_closed: bool:
	get:
		return visible and openness <= 0.02

var _frame := Frame.new()
var _left := BakedRect.new()
var _right := BakedRect.new()
var _led := Indicator.new()
var _tween: Tween
var _shudder_tween: Tween
var _rail_alpha := 0.0
var _bay_alpha := 0.0
var _jolt := 0.0
var _shudder := Vector2.ZERO
var _led_state := Led.OFF
var _led_pulse := 0.0


class Frame extends Control:
	var shutter: DeckShutter

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w < 2.0 or h < 2.0:
			return
		# recessed bay cavity shade visible behind the parting doors
		if shutter._bay_alpha > 0.005 and shutter.openness > 0.005:
			var cavity := shutter._bay_alpha * clampf(shutter.openness * 1.4, 0.0, 1.0)
			draw_rect(Rect2(0.0, TRACK_HEIGHT, w, h - TRACK_HEIGHT * 2.0), Color(0.03, 0.035, 0.05, 0.36 * cavity))
			# soft contour-exact cast drop shadow falling from each sliding door onto the recessed pad beneath
			var left_seam := shutter._left.position.x + shutter._left.size.x - OVERHANG
			var right_seam := shutter._right.position.x + OVERHANG
			var cast_a := 0.40 * shutter._bay_alpha * smoothstep(0.0, 0.08, shutter.openness)
			if cast_a > 0.005:
				_draw_door_shadow(left_seam, 1.0, h, cast_a)
				_draw_door_shadow(right_seam, -1.0, h, cast_a)

		# top & bottom guide rails and side housing pockets
		if shutter._rail_alpha > 0.005:
			var ra := shutter._rail_alpha
			var channel := Color(0.05, 0.055, 0.07, 0.85 * ra)
			var steel := Color(0.58, 0.61, 0.66, 0.5 * ra)
			var highlight := Color(1.0, 1.0, 1.0, 0.18 * ra)
			# top guide channel
			draw_rect(Rect2(0.0, 0.0, w, TRACK_HEIGHT), channel)
			draw_rect(Rect2(10.0, 2.0, w - 20.0, 1.5), steel)
			draw_rect(Rect2(0.0, TRACK_HEIGHT, w, 1.5), highlight)
			# bottom guide channel
			draw_rect(Rect2(0.0, h - TRACK_HEIGHT, w, TRACK_HEIGHT), channel)
			draw_rect(Rect2(10.0, h - 3.5, w - 20.0, 1.5), steel)
			draw_rect(Rect2(0.0, h - TRACK_HEIGHT - 1.5, w, 1.5), Color(0.0, 0.0, 0.0, 0.22 * ra))
			# side slots where the shutters retract into the shell
			draw_rect(Rect2(0.0, 0.0, 4.0, h), Color(0.03, 0.035, 0.045, 0.8 * ra))
			draw_rect(Rect2(w - 4.0, 0.0, 4.0, h), Color(0.03, 0.035, 0.045, 0.8 * ra))

	# shadows follow the stepped interlocking seam profile so no straight vertical artefact appears
	func _draw_door_shadow(seam_x: float, dir: float, h: float, alpha: float) -> void:
		var y0 := TRACK_HEIGHT
		var y1 := h * 0.32
		var y2 := h * 0.38
		var y3 := h * 0.62
		var y4 := h * 0.68
		var y5 := h - TRACK_HEIGHT
		var edge := PackedVector2Array([
			Vector2(seam_x + 5.0, y0), Vector2(seam_x + 5.0, y1),
			Vector2(seam_x - 5.0, y2), Vector2(seam_x - 5.0, y3),
			Vector2(seam_x + 5.0, y4), Vector2(seam_x + 5.0, y5),
		])
		var steps := 6
		for i in steps:
			var t0 := float(i) / steps
			var t1 := float(i + 1) / steps
			var o0 := (t0 * SHADOW_WIDTH - 2.0) * dir
			var o1 := (t1 * SHADOW_WIDTH) * dir
			var a := alpha * (1.0 - t0) * (1.0 - t0) * 0.65
			var poly := PackedVector2Array()
			for pt in edge:
				poly.append(Vector2(pt.x + o0, pt.y))
			for j in range(edge.size() - 1, -1, -1):
				poly.append(Vector2(edge[j].x + o1, edge[j].y))
			draw_colored_polygon(poly, Color(0.0, 0.0, 0.0, a))


class Indicator extends Control:
	var shutter: DeckShutter

	func _draw() -> void:
		if shutter._led_state == Led.OFF:
			return
		# mounted right on the right door's protruding centre latch tongue
		var center := Vector2(shutter._right.position.x + OVERHANG + 4.0, shutter.size.y * 0.5 + shutter._shudder.y)
		var color := Color("25282c")
		var glow := 0.0
		if shutter._led_state == Led.BUSY:
			var pulse := 0.65 + 0.35 * sin(shutter._led_pulse * 18.0)
			color = Color("ffb830").lerp(Color("ff7a20"), 1.0 - pulse)
			glow = 0.32 * pulse
		elif shutter._led_state == Led.READY:
			color = Color("64ef6a")
			glow = 0.42
		if glow > 0.0:
			draw_circle(center, 14.0, Color(color, glow), true, -1.0, true)
		draw_circle(center, 8.0, Color(0.06, 0.065, 0.08, 0.92), true, -1.0, true)
		draw_circle(center, 5.4, color, true, -1.0, true)
		draw_circle(center + Vector2(-1.6, -1.8), 1.7, color.lightened(0.65), true, -1.0, true)


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	set_process(false)

	_frame.shutter = self
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_frame)

	for entry: Array in [[_left, -1.0], [_right, 1.0]]:
		var door: BakedRect = entry[0]
		door.shader = ShutterShader
		door.mouse_filter = Control.MOUSE_FILTER_IGNORE
		door.set_uniforms({&"side": entry[1]})
		add_child(door)

	_led.shutter = self
	_led.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_led.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_led)

	resized.connect(_arrange)
	_arrange()


func _process(delta: float) -> void:
	if _led_state == Led.BUSY:
		_led_pulse += delta
		_led.queue_redraw()


func paint(skin: Dictionary) -> void:
	_left.set_uniforms({&"color": skin.left, &"gloss": skin.gloss})
	_right.set_uniforms({&"color": skin.right, &"gloss": skin.gloss})


# slides both doors shut and locks them at the centre seam
func close(audio: AudioSynth) -> void:
	_kill_tweens()
	_arrange()
	visible = true
	set_process(true)
	_led_state = Led.BUSY
	_led_pulse = 0.0
	openness = 1.0
	_rail_alpha = 0.0
	_bay_alpha = 0.0
	_jolt = 0.0
	_shudder = Vector2.ZERO
	_apply_pose()

	_tween = create_tween()
	_tween.tween_method(_set_openness, 1.0, 0.0, CLOSE_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.parallel().tween_method(_set_rail_alpha, 0.0, 1.0, 0.07)
	_tween.parallel().tween_method(_set_bay_alpha, 0.0, 1.0, 0.12)
	_tween.tween_callback(func() -> void: audio.play(&"latch", 0.85))
	# tiny physical rebound as the interlocking teeth slam home
	_tween.tween_method(_set_jolt, 0.0, 2.8, IMPACT_TIME * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_set_jolt, 2.8, 0.0, IMPACT_TIME * 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _tween.finished


# mechanical gear-shift vibration while the next module moves into place behind the closed doors
func shift(audio: AudioSynth) -> void:
	if _shudder_tween:
		_shudder_tween.kill()
	audio.play(&"servo")
	_shudder_tween = create_tween()
	var step := SHIFT_TIME / 4.0
	var prev := _shudder
	for offset: Vector2 in [Vector2(2.0, 1.0), Vector2(-2.0, -0.8), Vector2(1.2, 0.5), Vector2.ZERO]:
		_shudder_tween.tween_method(_set_shudder, prev, offset, step)
		prev = offset


# unlocks the latch (green flash) and retracts both shutter doors back into the console shell
func open(audio: AudioSynth) -> void:
	_kill_tweens()
	_shudder = Vector2.ZERO
	_jolt = 0.0
	_led_state = Led.READY
	_apply_pose()
	audio.play(&"latch", 1.25)

	_tween = create_tween()
	# crisp unlatch kick before the doors pull apart
	_tween.tween_method(_set_openness, openness, 0.04, UNLATCH_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_set_openness, 0.04, 1.0, OPEN_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_method(_set_bay_alpha, _bay_alpha, 0.0, OPEN_TIME * 0.9)
	_tween.parallel().tween_method(_set_rail_alpha, _rail_alpha, 0.0, 0.09).set_delay(OPEN_TIME * 0.55)
	await _tween.finished

	_led_state = Led.OFF
	visible = false
	set_process(false)
	opened.emit()


func _arrange() -> void:
	if size.x < 2.0 or size.y < 2.0:
		return
	var door_size := Vector2(size.x * 0.5 + OVERHANG, size.y)
	_left.size = door_size
	_right.size = door_size
	_apply_pose()


func _apply_pose() -> void:
	var travel := size.x * 0.5 + OVERHANG + 4.0
	_left.position = Vector2(-openness * travel + _shudder.x - _jolt, _shudder.y)
	_right.position = Vector2(size.x - _right.size.x + openness * travel + _shudder.x + _jolt, _shudder.y)
	_frame.queue_redraw()
	_led.queue_redraw()


func _set_openness(value: float) -> void:
	openness = value
	_apply_pose()


func _set_rail_alpha(value: float) -> void:
	_rail_alpha = value
	_frame.queue_redraw()


func _set_bay_alpha(value: float) -> void:
	_bay_alpha = value
	_frame.queue_redraw()


func _set_jolt(value: float) -> void:
	_jolt = value
	_apply_pose()


func _set_shudder(value: Vector2) -> void:
	_shudder = value
	_apply_pose()


func _kill_tweens() -> void:
	if _tween:
		_tween.kill()
	if _shudder_tween:
		_shudder_tween.kill()
