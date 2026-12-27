class_name TouchStick
extends Control

const RADIUS := 108.0
const CAP_RADIUS := 68.0
const CAP_SHADOW := 22.0
const CAP_TRAVEL := 46.0

const CapShader := preload("res://shaders/stick_cap.gdshader")
const SocketShader := preload("res://shaders/socket.gdshader")

var has_arrows := true
# -1 hugs the left edge on wide tablets, 1 hugs the right edge, 0 stays centered
var side := 0

var touch_index := -1
var value := Vector2.ZERO

# where the thumb landed, the drawn socket never moves
var _center := Vector2.ZERO

var _socket := BakedRect.new()
var _cap := ColorRect.new()
var _caption: Label


func _init(caption := "") -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_socket.shader = SocketShader
	_socket.size = Vector2.ONE * RADIUS * 2.0
	_cap.size = Vector2.ONE * (CAP_RADIUS + CAP_SHADOW) * 2.0
	_cap.material = MaterialFactory.shader(CapShader, {&"size": _cap.size.x, &"radius": CAP_RADIUS})
	_caption = ControlPad.print_label(caption)
	for part: Control in [_socket, _cap, _caption]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(part)
	resized.connect(release)


func paint(shell: Color, cap: Color, ink: Color) -> void:
	_socket.set_uniforms({&"shell": shell, &"arrows": has_arrows})
	(_cap.material as ShaderMaterial).set_shader_parameter(&"color", cap)
	_caption.add_theme_color_override("font_color", ink)


func press(index: int, at: Vector2) -> void:
	touch_index = index
	# starts neutral under the thumb, only a touch right at a screen edge is nudged
	# inwards to leave room for the stroke
	var margin := RADIUS * 0.45
	_center = at.clamp(Vector2(margin, 0.0), size - Vector2(margin, margin))
	drag(at)


func drag(at: Vector2) -> void:
	# past full tilt the centre trails the thumb, so reversing is always one short stroke
	_center = at - (at - _center).limit_length(RADIUS)
	value = (at - _center) / RADIUS
	_layout()


func release() -> void:
	touch_index = -1
	value = Vector2.ZERO
	_layout()


func retract_pivot() -> Vector2:
	return _home()


func _home() -> Vector2:
	var reach := ControlPad.PHONE_WIDTH * 0.25
	var x := size.x * 0.5
	if side < 0:
		x = minf(x, reach)
	elif side > 0:
		x = maxf(x, size.x - reach)
	# a little low, START sits above
	return Vector2(x, size.y * 0.5 + 12.0)


func _layout() -> void:
	var home := _home()
	_socket.position = home - _socket.size * 0.5
	_cap.position = home + value * CAP_TRAVEL - _cap.size * 0.5
	(_cap.material as ShaderMaterial).set_shader_parameter(&"push", value.length())
	_caption.size.x = minf(size.x, ControlPad.PHONE_WIDTH * 0.5)
	_caption.position = Vector2(home.x - _caption.size.x * 0.5, home.y + RADIUS + 2.0)
